param(
    [switch]$SkipImport,
    [switch]$SkipExport,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

$Godot = "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe"
$SshKey = Join-Path $env:USERPROFILE ".ssh\id_ed25519_ninja_tower"
$VpsHost = "root@87.106.165.69"
$OutDir = Join-Path $RepoRoot "build\linux-server"
$BinPath = Join-Path $OutDir "terrace-tanks.x86_64"
$PckPath = Join-Path $OutDir "terrace-tanks.pck"

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

if (-not $SkipExport) {
    if (-not (Test-Path $Godot)) { throw "Godot binary not found at $Godot" }
    if (-not $SkipImport) {
        Write-Host "[VPS] Running Godot --import --quit..."
        & $Godot --headless --path $RepoRoot --import --quit
        if ($LASTEXITCODE -ne 0) { throw "Godot --import failed (exit $LASTEXITCODE)" }
    }
    Write-Host "[VPS] Exporting Linux Server -> $BinPath"
    & $Godot --headless --path $RepoRoot --export-release "Linux Server" $BinPath
    if ($LASTEXITCODE -ne 0) { throw "Linux Server export failed (exit $LASTEXITCODE)" }
}

if (-not (Test-Path $BinPath) -or -not (Test-Path $PckPath)) {
    throw "Missing Linux Server binaries in $OutDir"
}
if ((Get-Item $BinPath).Length -lt 30MB) { throw "Linux Server binary looks truncated (<30MB): $BinPath" }
if ((Get-Item $PckPath).Length -lt 1MB) { throw "Linux Server .pck looks truncated (<1MB): $PckPath" }

$BinMb = [math]::Round((Get-Item $BinPath).Length / 1MB, 1)
$PckMb = [math]::Round((Get-Item $PckPath).Length / 1MB, 1)
Write-Host "[VPS] Ready: terrace-tanks.x86_64=$BinMb MB, terrace-tanks.pck=$PckMb MB"

if ($DryRun) {
    Write-Host "[VPS] DryRun enabled - skipping upload and service restart."
    exit 0
}

if (-not (Test-Path $SshKey)) { throw "SSH key not found at $SshKey" }

Write-Host "[VPS] Uploading binaries to ${VpsHost}:/tmp/..."
& scp -i $SshKey -o BatchMode=yes $BinPath $PckPath "${VpsHost}:/tmp/"
if ($LASTEXITCODE -ne 0) { throw "scp upload failed (exit $LASTEXITCODE)" }

Write-Host "[VPS] Backing up previous build, swapping atomically, and restarting terrace-tanks.service..."
$RemoteCmd = @(
    "set -e",
    "mkdir -p /opt/terrace-tanks/backup-prev",
    "cp -f /opt/terrace-tanks/terrace-tanks.x86_64 /opt/terrace-tanks/terrace-tanks.pck /opt/terrace-tanks/backup-prev/",
    "mv -f /tmp/terrace-tanks.x86_64 /opt/terrace-tanks/terrace-tanks.x86_64.new",
    "mv -f /tmp/terrace-tanks.pck /opt/terrace-tanks/terrace-tanks.pck.new",
    "chmod +x /opt/terrace-tanks/terrace-tanks.x86_64.new",
    "mv -f /opt/terrace-tanks/terrace-tanks.x86_64.new /opt/terrace-tanks/terrace-tanks.x86_64",
    "mv -f /opt/terrace-tanks/terrace-tanks.pck.new /opt/terrace-tanks/terrace-tanks.pck",
    "systemctl restart terrace-tanks.service",
    "sleep 2",
    "systemctl is-active terrace-tanks.service",
    "ss -ulnp | grep 2456",
    "df -h /"
) -join " && "

& ssh -i $SshKey -o BatchMode=yes $VpsHost $RemoteCmd
if ($LASTEXITCODE -ne 0) { throw "Remote VPS deploy or health check failed (exit $LASTEXITCODE)" }

Write-Host "[VPS] Deploy verified: terrace-tanks.service is active on UDP 2456."
