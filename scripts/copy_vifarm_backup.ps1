param(
    [Parameter(Mandatory)][string]$Destination,
    [string]$Source = 'C:\Users\kaito\AppData\Local\Temp\ViFarm-Backup-20261231',
    [string]$Workspace = 'C:\Users\kaito\Downloads\Vifarm_App-master\Vifarm_App-master',
    [string]$AdminEnvBackup = 'D:\ViFarm-Environments\admin-web.env.local.backup',
    [string]$AndroidDebugKeystore = "$env:USERPROFILE\.android\debug.keystore"
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'vifarm_backup_acl.ps1')
$sourceRoot = (Resolve-Path -LiteralPath $Source).Path
$target = [IO.Path]::GetFullPath($Destination)
if (Test-Path -LiteralPath $target -PathType Leaf) { throw 'Destination is a file.' }
if (!(Test-Path -LiteralPath (Split-Path -Parent $target) -PathType Container)) {
    throw 'Choose an existing parent directory on the backup volume.'
}
foreach ($blockedRoot in @($sourceRoot, $Workspace, $env:TEMP)) {
    $prefix = [IO.Path]::GetFullPath($blockedRoot).TrimEnd('\') + '\'
    if (($target.TrimEnd('\') + '\').StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)) {
        throw 'Choose a durable destination outside the source, workspace and temp directory.'
    }
}

$checksums = Join-Path $sourceRoot 'SHA256SUMS.txt'
$sourceMap = @{
    'admin-web.env.local.backup' = $AdminEnvBackup
    'android-host-debug.keystore' = $AndroidDebugKeystore
}
$resolvedSource = @{}
$files = foreach ($line in Get-Content -LiteralPath $checksums) {
    if ($line -notmatch '^([A-Fa-f0-9]{64})  ([A-Za-z0-9_.-]+)$' -or $Matches[2] -in '.', '..') {
        throw 'Malformed checksum manifest.'
    }
    $name = $Matches[2]
    $hash = $Matches[1]
    $candidate = Join-Path $sourceRoot $name
    if (!(Test-Path -LiteralPath $candidate -PathType Leaf) -and $sourceMap.ContainsKey($name)) {
        $candidate = $sourceMap[$name]
    }
    if (!(Test-Path -LiteralPath $candidate -PathType Leaf)) {
        throw "Required backup source is missing: $name. Expected archive file or explicit source '$candidate'."
    }
    if ((Get-FileHash -LiteralPath $candidate -Algorithm SHA256).Hash -ne $hash) {
        throw "Source checksum mismatch: $name ($candidate)"
    }
    $resolvedSource[$name] = (Resolve-Path -LiteralPath $candidate).Path
    [pscustomobject]@{ Name = $name; Hash = $hash }
}
if (!$files -or 'ViFarm-local-files.zip' -notin $files.Name -or 'ViFarm-Source.bundle' -notin $files.Name) {
    throw 'The local archive and Git bundle are required.'
}

$identity = [Security.Principal.WindowsIdentity]::GetCurrent().User
$existing = Test-Path -LiteralPath $target -PathType Container
if (!$existing) {
    [IO.Directory]::CreateDirectory($target, (New-ViFarmBackupAcl $identity)) | Out-Null
}
$null = Get-ViFarmBackupItem $target
Assert-ViFarmBackupAcl (Get-Acl -LiteralPath $target) $identity.Value $target -Root

foreach ($file in $files) {
    $to = Join-Path $target $file.Name
    if (Test-Path -LiteralPath $to) {
        if ((Get-ViFarmBackupItem $to).PSIsContainer) { throw "The expected backup path is a directory: $to" }
        Assert-ViFarmBackupAcl (Get-Acl -LiteralPath $to) $identity.Value $to
        if ((Get-FileHash -LiteralPath $to -Algorithm SHA256).Hash -ne $file.Hash) {
            throw "Existing destination checksum mismatch. Preserving it and stopping: $($file.Name)"
        }
    } else {
        Copy-Item -LiteralPath $resolvedSource[$file.Name] -Destination $to
        $null = Get-ViFarmBackupItem $to
        Assert-ViFarmBackupAcl (Get-Acl -LiteralPath $to) $identity.Value $to
        if ((Get-FileHash -LiteralPath $to -Algorithm SHA256).Hash -ne $file.Hash) { throw "Copy checksum mismatch: $($file.Name)" }
    }
}
$targetChecksums = Join-Path $target 'SHA256SUMS.txt'
if (!(Test-Path -LiteralPath $targetChecksums)) {
    Copy-Item -LiteralPath $checksums -Destination $targetChecksums
}
if ((Get-ViFarmBackupItem $targetChecksums).PSIsContainer) { throw 'The expected backup manifest path is a directory.' }
Assert-ViFarmBackupAcl (Get-Acl -LiteralPath $targetChecksums) $identity.Value $targetChecksums
if ((Get-FileHash -LiteralPath $targetChecksums -Algorithm SHA256).Hash -ne (Get-FileHash -LiteralPath $checksums -Algorithm SHA256).Hash) {
    throw 'Existing destination SHA256SUMS.txt differs from the source manifest.'
}
Write-Output "Verified and preserved $(@($files).Count) files in $target"
