param(
    [string]$OutDir = "build\ui-shots"
)

$ErrorActionPreference = "Stop"
$godot = "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe"
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root

try {
    $absOut = if ([System.IO.Path]::IsPathRooted($OutDir)) { $OutDir } else { Join-Path $root $OutDir }
    if (-not (Test-Path $absOut)) {
        New-Item -ItemType Directory -Path $absOut -Force | Out-Null
    }
    Write-Host "Capturing UI screenshots across all phone & PC resolutions into: $absOut" -ForegroundColor Cyan
    & $godot --path . --windowed --resolution 320x180 --script res://tests/ui_phone_checks.gd -- ("--shots-dir=" + $absOut)
    if ($LASTEXITCODE -ne 0) {
        Write-Host "UI phone checks reported failures (exit $LASTEXITCODE) — check screenshots in $absOut" -ForegroundColor Red
        exit $LASTEXITCODE
    }
    $count = (Get-ChildItem -Path $absOut -Recurse -Filter *.png | Measure-Object).Count
    Write-Host "PASS: captured $count screenshots in $absOut" -ForegroundColor Green
} finally {
    Pop-Location
}
