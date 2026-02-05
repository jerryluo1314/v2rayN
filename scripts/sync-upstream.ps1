param(
    [string]$UpstreamRemote = "upstream",
    [string]$OriginRemote = "origin",
    [string]$Branch = "",
    [switch]$ForcePush,
    [switch]$SkipCleanCheck
)

$ErrorActionPreference = "Stop"

function Get-DefaultUpstreamBranch([string]$remote) {
    $mainRef = "refs/remotes/$remote/main"
    $masterRef = "refs/remotes/$remote/master"

    if (git show-ref --verify --quiet $mainRef) { return "main" }
    if (git show-ref --verify --quiet $masterRef) { return "master" }

    # Fallback: ask remote HEAD
    $head = git remote show $remote | Select-String "HEAD branch" | ForEach-Object { $_.ToString().Split(':')[-1].Trim() }
    if ($head) { return $head }

    throw "Cannot determine upstream default branch. Please pass -Branch <name>."
}

function Ensure-CleanWorkingTree {
    $status = git status --porcelain
    if ($status) {
        throw "Working tree is not clean. Commit/stash changes or pass -SkipCleanCheck."
    }
}

if (-not $SkipCleanCheck) { Ensure-CleanWorkingTree }

Write-Host "Fetching $UpstreamRemote..." -ForegroundColor Cyan
git fetch $UpstreamRemote

if ([string]::IsNullOrWhiteSpace($Branch)) {
    $Branch = Get-DefaultUpstreamBranch $UpstreamRemote
}

Write-Host "Rebasing current branch onto $UpstreamRemote/$Branch..." -ForegroundColor Cyan
git rebase "$UpstreamRemote/$Branch"

if ($ForcePush) {
    Write-Host "Force pushing to $OriginRemote ($(git rev-parse --abbrev-ref HEAD))..." -ForegroundColor Yellow
    git push -f $OriginRemote HEAD
} else {
    Write-Host "Rebase done. If you want to update your fork, run:" -ForegroundColor Green
    Write-Host "  git push -f $OriginRemote HEAD" -ForegroundColor Green
}
