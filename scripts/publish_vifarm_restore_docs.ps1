param(
    [string]$HostClone = 'C:\Users\kaito\Downloads\ViFarm_Git',
    [string]$Bundle = (Join-Path $PSScriptRoot 'ViFarm-Restore-Docs-20270101.bundle'),
    [string]$WorkDirectory
)

$ErrorActionPreference = 'Stop'
$env:GH_PROMPT_DISABLED = '1'
$env:GIT_TERMINAL_PROMPT = '0'
$teamRepo = '2212426-create/Vifarm_App'
$personalRepo = 'Trug-Kin/TikTokCloneProject'
$team = "https://github.com/$teamRepo.git"
$personal = "https://github.com/$personalRepo.git"
$integration = 'integration/vifarm-final'
$auth = @('-c', 'credential.helper=', '-c', 'credential.helper=!gh auth git-credential')
$paths = @('README.md', 'docs/BACKUP_AND_RESTORE.md', 'scripts/copy_vifarm_backup.ps1', 'scripts/publish_vifarm_restore_docs.ps1', 'scripts/vifarm_backup_acl.ps1')
$allowedExisting = @{
    'README.md' = @('0f822578e4b5b305a1f4e7a75aa749edd28abab9', 'edad7f79606e2d2604e42ee192d55fd591f622f7', '99d96f9b9522557c527a3fc559ebb5aa64251073', '9a9e6f68c0941c8d4d74527b81c1de36ecc7ca59', '6fc546c2d3e39d6f9a9a5edb65a7613e087e2785')
    'docs/BACKUP_AND_RESTORE.md' = @('251459d64cb9bf43028089b03ff85bf4ce6f4735', 'fafa3f8fa0d7798bb44177fff0d8da63de73b99b', '2a40abf7cf8da6e3dba5c0fcf55e94f0b1102db4', '20fd95aa2d08a84c7d0342c8f27e410cb6c0bff3', '41e54908f3e8e6ecf472aa5d04f6b646bf366088')
    'scripts/copy_vifarm_backup.ps1' = @('ed35bda68cb9bc27aac258d88875c0cbea50ab5a')
    'scripts/publish_vifarm_restore_docs.ps1' = @('3bf4441610d3cb702a1e72b7d185f1ec9188a776', '51b8d5a804166e79f53d8e19891903f164cad7c9')
}

function Invoke-RepoGit {
    param([string]$Repo, [string[]]$Arguments)
    $result = & git -C $Repo @Arguments
    if ($LASTEXITCODE -ne 0) { throw "Git failed while running $($Arguments -join ' ')" }
    $result
}

function Get-PullRequest {
    $json = & gh api "repos/$teamRepo/pulls/31"
    if ($LASTEXITCODE -ne 0) { throw 'Could not verify PR #31 on GitHub.' }
    $json | ConvertFrom-Json
}

function Get-RemoteCommit {
    param([string]$Remote, [string]$Branch, [string]$LocalRef)
    Invoke-RepoGit $hostPath ($auth + @('fetch', '--no-tags', $Remote, "refs/heads/${Branch}:$LocalRef")) | Out-Null
    Invoke-RepoGit $hostPath @('rev-parse', $LocalRef)
}

$hostPath = (Resolve-Path -LiteralPath $HostClone).Path
$bundlePath = (Resolve-Path -LiteralPath $Bundle).Path
$run = [guid]::NewGuid().ToString('N').Substring(0, 12)
$refs = "refs/restore-docs/$run"
$outputRoot = Split-Path -Parent $hostPath
if ($WorkDirectory) {
    $outputRoot = [IO.Path]::GetFullPath($WorkDirectory)
    if (!(Test-Path -LiteralPath $outputRoot -PathType Container)) {
        New-Item -ItemType Directory -Path $outputRoot -ErrorAction Stop | Out-Null
    }
}

Invoke-RepoGit $hostPath @('bundle', 'verify', $bundlePath)
$bundleHeads = @(Invoke-RepoGit $hostPath @('bundle', 'list-heads', $bundlePath))
$payload = @{}
foreach ($variant in 'legacy', 'reorganized') {
    $advertised = '^([0-9a-f]{40})\s+refs/heads/restore-docs/' + $variant + '$'
    $heads = @($bundleHeads | Where-Object { $_ -match $advertised })
    if ($heads.Count -ne 1 -or $heads[0] -notmatch $advertised) { throw "Invalid bundle head: $variant" }
    $payload[$variant] = $Matches[1]
    $localRef = "$refs/$variant"
    Invoke-RepoGit $hostPath @('fetch', '--no-tags', $bundlePath, "refs/heads/restore-docs/${variant}:$localRef") | Out-Null
    $commit = Invoke-RepoGit $hostPath @('rev-parse', $localRef)
    $parents = Invoke-RepoGit $hostPath @('show', '-s', '--format=%P', $commit)
    $listed = @(Invoke-RepoGit $hostPath @('ls-tree', '-r', '--name-only', $commit))
    if ($commit -ne $payload[$variant] -or $parents -or @(Compare-Object $paths $listed).Count) {
        throw "Unexpected parents or files in bundle payload: $variant"
    }
}
if ($bundleHeads.Count -ne $payload.Count) { throw 'Unexpected bundle refs.' }

$account = & gh api user --jq .login
if ($LASTEXITCODE -ne 0 -or $account -ne 'Trug-Kin') { throw 'GitHub CLI must use Trug-Kin.' }
$pr = Get-PullRequest
if ($pr.base.ref -ne 'master' -or $pr.base.repo.full_name -ne $teamRepo) { throw 'Unexpected PR #31 base.' }

if ($pr.state -eq 'open') {
    if ($pr.head.repo.full_name -ne $personalRepo -or $pr.head.ref -ne $integration) { throw 'Unexpected PR #31 head.' }
    $branch = $integration
    $base = Get-RemoteCommit $personal $branch "$refs/base"
    if ($base -ne $pr.head.sha) { throw 'PR head changed. Rerun the publisher.' }
    $remoteTip = $base
} elseif ($pr.merged -eq $true) {
    $base = Get-RemoteCommit $team master "$refs/team-master"
    $teamBase = $base
    $branch = 'docs/windows-backup-restore-' + $base.Substring(0, 12)
    $remote = @(Invoke-RepoGit $hostPath ($auth + @('ls-remote', '--heads', $personal, "refs/heads/$branch")))
    $remoteTip = $null
    if ($remote.Count) {
        $remoteTip = Get-RemoteCommit $personal $branch "$refs/existing"
        Invoke-RepoGit $hostPath @('merge-base', '--is-ancestor', $base, $remoteTip)
        $branchChanges = @(Invoke-RepoGit $hostPath @('diff', '--name-only', $base, $remoteTip))
        if (@($branchChanges | Where-Object { $_ -notin $paths }).Count) { throw 'The existing branch contains unrelated changes.' }
        $base = $remoteTip
    }
} else {
    throw 'PR #31 was closed without merging. Review the base before publishing.'
}

$server = @(Invoke-RepoGit $hostPath @('ls-tree', '--name-only', $base, '--', 'services/application-api/src/server.cjs', 'services/application-api/server.cjs'))
switch ($server -join ',') {
    'services/application-api/src/server.cjs' { $reviewed = $payload.reorganized }
    'services/application-api/server.cjs' { $reviewed = $payload.legacy }
    default { throw 'Unexpected Application API layout. Review the documentation against this revision.' }
}

$needsChange = $false
foreach ($path in $paths) {
    $current = Invoke-RepoGit $hostPath @('ls-tree', '--object-only', $base, '--', $path)
    $expected = Invoke-RepoGit $hostPath @('rev-parse', "${reviewed}:$path")
    if ($current -eq $expected) { continue }
    if ($current -and $current -notin $allowedExisting[$path]) { throw "Unreviewed change in $path. Existing content was preserved." }
    $needsChange = $true
}

$tip = $base
if ($needsChange) {
    $worktree = Join-Path $outputRoot "ViFarm-RestoreDocs-Publish-$run"
    Invoke-RepoGit $hostPath @('worktree', 'add', '--detach', $worktree, $base)
    Invoke-RepoGit $worktree (@('restore', "--source=$reviewed", '--staged', '--worktree', '--') + $paths)
    Invoke-RepoGit $worktree @('-c', 'core.whitespace=cr-at-eol', 'diff', '--cached', '--check')
    $staged = @(Invoke-RepoGit $worktree @('diff', '--cached', '--name-only'))
    if (!$staged.Count -or @($staged | Where-Object { $_ -notin $paths }).Count) { throw 'Unexpected staged paths.' }
    Invoke-RepoGit $worktree @('commit', '-m', 'Document Windows setup, backup and restoration')
    $tip = Invoke-RepoGit $worktree @('rev-parse', 'HEAD')
}

if ($remoteTip -ne $tip) {
    if ($pr.state -eq 'open') {
        $currentPr = Get-PullRequest
        if ($currentPr.state -ne 'open' -or $currentPr.head.sha -ne $base) { throw 'PR changed while preparing the commit. Rerun the publisher.' }
    } elseif ((Get-RemoteCommit $team master "$refs/team-before-push") -ne $teamBase) {
        throw 'Team master advanced while preparing the commit. Rerun the publisher.'
    }
    Invoke-RepoGit $hostPath ($auth + @('push', $personal, "${tip}:refs/heads/$branch"))
}

$published = Get-RemoteCommit $personal $branch "$refs/verified"
if ($published -ne $tip) { throw 'The fetched remote tip differs from the prepared commit.' }
foreach ($path in $paths) {
    $expected = Invoke-RepoGit $hostPath @('rev-parse', "${reviewed}:$path")
    $fetched = Invoke-RepoGit $hostPath @('rev-parse', "${published}:$path")
    $web = & gh api "repos/$personalRepo/contents/${path}?ref=$published" --jq .sha
    if ($LASTEXITCODE -ne 0 -or $expected -ne $fetched -or $expected -ne $web) { throw "GitHub verification failed: $path" }
    Write-Output "https://github.com/$personalRepo/blob/$published/$path"
}
if ($pr.state -eq 'open') {
    $updatedPr = Get-PullRequest
    if ($updatedPr.head.sha -ne $tip) { throw 'Push verified. PR #31 head is not yet verified.' }
} else {
    Write-Output "https://github.com/$teamRepo/compare/master...Trug-Kin:$branch"
}

$clone = Join-Path $outputRoot "ViFarm-RestoreDocs-Verified-$run"
Invoke-RepoGit $outputRoot ($auth + @('clone', '--single-branch', '--branch', $branch, $personal, $clone))
if ((Invoke-RepoGit $clone @('rev-parse', 'HEAD')) -ne $tip -or
    (Invoke-RepoGit $clone @('status', '--porcelain')) -or
    !(Test-Path -LiteralPath (Join-Path $clone 'apps/mobile-flutter/lib/main.dart') -PathType Leaf)) {
    throw 'The fresh GitHub clone did not match the published project.'
}
Write-Output "Verified GitHub commit $tip on $branch"
Write-Output "Verified GitHub clone: $clone"
