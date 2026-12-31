function Get-ViFarmBackupTrustedSids([string]$OwnerSid) {
    @($OwnerSid, 'S-1-5-18', 'S-1-5-32-544')
}

function Get-ViFarmBackupItem([string]$Path) {
    $item = Get-Item -LiteralPath $Path -Force -ErrorAction Stop
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "Reparse point is not allowed in the backup: $Path"
    }
    $item
}

function Assert-ViFarmBackupAcl {
    param($Acl, [string]$OwnerSid, [string]$Path, [switch]$Root)

    $trusted = @(Get-ViFarmBackupTrustedSids $OwnerSid)
    $owner = $Acl.GetOwner([Security.Principal.SecurityIdentifier]).Value
    if ($owner -ne $OwnerSid) { throw "Unexpected backup owner SID on ${Path}: $owner" }
    if ($Root -and !$Acl.AreAccessRulesProtected) { throw "Backup root must have a protected DACL: $Path" }
    $raw = [Security.AccessControl.RawSecurityDescriptor]::new($Acl.GetSecurityDescriptorBinaryForm(), 0)
    if ($null -eq $raw.DiscretionaryAcl) { throw "Null backup DACL on $Path" }

    $seen = @{}
    foreach ($ace in $raw.DiscretionaryAcl) {
        if ($ace -isnot [Security.AccessControl.CommonAce] -or $ace.IsCallback -or
            $ace.AceQualifier -ne [Security.AccessControl.AceQualifier]::AccessAllowed) {
            throw "Unexpected ACE type on $Path"
        }
        $sid = $ace.SecurityIdentifier.Value
        if ($sid -notin $trusted) { throw "Untrusted backup ACE on $Path (SID $sid, rights $($ace.AccessMask))." }
        $flags = [int]$ace.AceFlags
        if ($seen.ContainsKey($sid) -or $ace.AccessMask -ne 2032127 -or
            ($Root -and $flags -ne 3) -or (!$Root -and $flags -notin 0, 3, 16, 19)) {
            throw "Unexpected backup ACE flags or rights on $Path (SID $sid, flags $flags, rights $($ace.AccessMask))."
        }
        $seen[$sid] = $true
    }
    if ($seen.Count -ne $trusted.Count) { throw "Missing dedicated backup principals on $Path" }
}

function New-ViFarmBackupAcl([Security.Principal.SecurityIdentifier]$Owner) {
    $acl = [Security.AccessControl.DirectorySecurity]::new()
    $acl.SetOwner($Owner)
    $acl.SetAccessRuleProtection($true, $false)
    foreach ($sid in (Get-ViFarmBackupTrustedSids $Owner.Value)) {
        $principal = [Security.Principal.SecurityIdentifier]::new($sid)
        $rule = [Security.AccessControl.FileSystemAccessRule]::new($principal, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow')
        $acl.AddAccessRule($rule)
    }
    $acl
}

function Get-ViFarmBackupReadAceRemoval {
    param($Acl, [string]$OwnerSid, [string]$RemoveSid, [string]$Path, [switch]$Root)

    if ($RemoveSid -in (Get-ViFarmBackupTrustedSids $OwnerSid)) { throw 'Refusing to remove a trusted backup principal.' }
    $raw = [Security.AccessControl.RawSecurityDescriptor]::new($Acl.GetSecurityDescriptorBinaryForm(), 0)
    if ($null -eq $raw.DiscretionaryAcl) { throw "Null backup DACL on $Path" }
    $flags = if ($Root) { 3 } else { 16 }
    if (!$Root -and $Acl.AreAccessRulesProtected) { throw "Expected inherited ACL on $Path" }
    $index = -1
    for ($i = 0; $i -lt $raw.DiscretionaryAcl.Count; $i++) {
        $ace = $raw.DiscretionaryAcl[$i]
        if ($ace -isnot [Security.AccessControl.KnownAce] -or $ace.SecurityIdentifier.Value -ne $RemoveSid) { continue }
        if ($index -ge 0 -or $ace -isnot [Security.AccessControl.CommonAce] -or $ace.IsCallback -or
            $ace.AceQualifier -ne [Security.AccessControl.AceQualifier]::AccessAllowed -or
            $ace.AccessMask -ne 1179817 -or [int]$ace.AceFlags -ne $flags) {
            throw "The ACE for SID $RemoveSid differs from the reviewed read grant on $Path."
        }
        $index = $i
    }
    if ($index -lt 0) { throw "The reviewed read ACE is missing on $Path" }
    $raw.DiscretionaryAcl.RemoveAce($index)
    $bytes = New-Object byte[] $raw.BinaryLength
    $raw.GetBinaryForm($bytes, 0)
    $planned = if ($Root) { [Security.AccessControl.DirectorySecurity]::new() } else { [Security.AccessControl.FileSecurity]::new() }
    $planned.SetSecurityDescriptorBinaryForm($bytes)
    Assert-ViFarmBackupAcl $planned $OwnerSid $Path -Root:$Root
    $planned
}

function Set-ViFarmBackupRootDacl([string]$Path, $Acl) {
    # Persist only the access section. Windows propagates the inheritable DACL to children.
    $access = [Security.AccessControl.DirectorySecurity]::new()
    $access.SetSecurityDescriptorBinaryForm($Acl.GetSecurityDescriptorBinaryForm(), [Security.AccessControl.AccessControlSections]::Access)
    [IO.Directory]::SetAccessControl($Path, $access)
}

function Repair-ViFarmBackupReadGrant {
    param([string]$Path, [string]$OwnerSid, [string]$RemoveSid, [string[]]$FileNames)

    $sections = [Security.AccessControl.AccessControlSections]'Access, Owner, Group'
    $before = Get-Acl -LiteralPath $Path
    $planned = Get-ViFarmBackupReadAceRemoval $before $OwnerSid $RemoveSid $Path -Root
    $entries = @(Get-ChildItem -LiteralPath $Path -Force)
    if (@(Compare-Object $FileNames @($entries.Name)).Count) {
        throw 'Backup entries changed or include unexpected paths. No ACL was written.'
    }
    $descriptors = @{}
    foreach ($entry in $entries) {
        $item = Get-ViFarmBackupItem $entry.FullName
        if ($item.PSIsContainer) { throw 'ACL repair requires the reviewed flat backup layout.' }
        $acl = Get-Acl -LiteralPath $item.FullName
        $null = Get-ViFarmBackupReadAceRemoval $acl $OwnerSid $RemoveSid $item.FullName
        $descriptors[$item.FullName] = $acl.GetSecurityDescriptorSddlForm($sections)
    }
    Write-Output "ACL preflight passed. Removing only inherited-source read ACE $RemoveSid on $Path."
    foreach ($file in $descriptors.Keys) {
        $null = Get-ViFarmBackupItem $file
        if ((Get-Acl -LiteralPath $file).GetSecurityDescriptorSddlForm($sections) -ne $descriptors[$file]) {
            throw 'A child ACL changed after preflight. No ACL was written.'
        }
    }
    $null = Get-ViFarmBackupItem $Path
    if ((Get-Acl -LiteralPath $Path).GetSecurityDescriptorSddlForm($sections) -ne $before.GetSecurityDescriptorSddlForm($sections) -or
        @(Compare-Object $FileNames @((Get-ChildItem -LiteralPath $Path -Force).Name)).Count) {
        throw 'The root ACL or directory contents changed after preflight. No ACL was written.'
    }
    Set-ViFarmBackupRootDacl $Path $planned
    $after = Get-Acl -LiteralPath $Path
    Assert-ViFarmBackupAcl $after $OwnerSid $Path -Root
    if ($after.GetGroup([Security.Principal.SecurityIdentifier]).Value -ne $before.GetGroup([Security.Principal.SecurityIdentifier]).Value) {
        throw 'Backup group changed during ACL verification.'
    }
    foreach ($file in $descriptors.Keys) {
        $child = Get-Acl -LiteralPath $file
        Assert-ViFarmBackupAcl $child $OwnerSid $file
        $previous = [Security.AccessControl.RawSecurityDescriptor]::new($descriptors[$file])
        if ($child.AreAccessRulesProtected -or $child.GetGroup([Security.Principal.SecurityIdentifier]).Value -ne $previous.Group.Value) {
            throw "Backup file group or inheritance changed unexpectedly: $file"
        }
    }
    Write-Output 'Verified the protected root and the inherited ACLs of all backup files.'
}
