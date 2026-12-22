<#
.SYNOPSIS
  Unified, foolproof release & deploy pipeline for LB Tanks.
  Always enforces: verification -> version sync -> Godot --import -> Windows/Android exports ->
  4-asset GitHub Release (versioned + -latest- aliases) -> live auto-updater URL check ->
  optional atomic VPS server deploy.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File tools\release.ps1 -Version 1.0.26 -Code 46 -Notes "Release notes..."
  powershell -ExecutionPolicy Bypass -File tools\release.ps1 -Version 1.0.26 -Code 46 -DeployVps -Notes "Release notes..."
#>
param(
    [Parameter(Mandatory = $true)]
    [string]$Version,
    [Parameter(Mandatory = $true)]
    [int]$Code,
    [string]$Notes = "",
    [switch]$DeployVps,
    [switch]$SkipVerify,
    [switch]$InstallAdb,
    [switch]$AllowBranch
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

$Branch = (git branch --show-current).Trim()
if (-not $AllowBranch -and $Branch -ne "main") {
    throw "Refusing to release from branch '$Branch'. Merge to 'main' first (or pass -AllowBranch)."
}

if (-not $SkipVerify) {
    Write-Host "=== [Step 1/4] Running full verification suite (tools\verify.ps1) ==="
    & powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "verify.ps1")
    if ($LASTEXITCODE -ne 0) { throw "verify.ps1 failed (exit $LASTEXITCODE)" }
}

$CleanVer = $Version.TrimStart("v")
$Tag = "v$CleanVer"

Write-Host "=== [Step 2/4] Publishing GitHub Release $Tag (Windows + Android + -latest- aliases + URL check) ==="
$PubArgs = @("-Version", $CleanVer, "-Code", $Code)
if (-not [string]::IsNullOrWhiteSpace($Notes)) { $PubArgs += @("-Notes", $Notes) }
if ($InstallAdb) { $PubArgs += "-InstallAdb" }
& powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "publish_release.ps1") @PubArgs
if ($LASTEXITCODE -ne 0) { throw "publish_release.ps1 failed (exit $LASTEXITCODE)" }

Write-Host "=== [Step 3/4] Committing version bump ($Tag, code $Code) if changed ==="
$Changed = (git status --porcelain -- scripts/main.gd docs/INDEX.md)
if (-not [string]::IsNullOrWhiteSpace($Changed)) {
    git add scripts/main.gd docs/INDEX.md
    git commit -m "Bump version to $Tag (code $Code)"
    if ($LASTEXITCODE -ne 0) { throw "git commit version bump failed" }
    git push origin $Branch
    if ($LASTEXITCODE -ne 0) { throw "git push version bump failed" }
}

if ($DeployVps) {
    Write-Host "=== [Step 4/4] Exporting Linux Server & deploying atomically to VPS ==="
    & powershell -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot "deploy_vps.ps1") -SkipImport
    if ($LASTEXITCODE -ne 0) { throw "deploy_vps.ps1 failed (exit $LASTEXITCODE)" }
} else {
    Write-Host "=== [Step 4/4] Skipping VPS deploy (pass -DeployVps when explicitly authorized) ==="
}

Write-Host "=== RELEASE $Tag COMPLETE ==="
