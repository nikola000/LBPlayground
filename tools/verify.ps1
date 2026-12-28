param(
    [switch]$Quick
)

$ErrorActionPreference = "Stop"
$godot = "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe"
$root = Split-Path -Parent $PSScriptRoot
Push-Location $root

try {
    Write-Host "=== [1/4] Godot GDScript --check-only ===" -ForegroundColor Cyan
    $failedScripts = @()
    Get-ChildItem scripts\*.gd | ForEach-Object {
        & $godot --headless --path . --check-only --script ("res://scripts/" + $_.Name) 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            $failedScripts += $_.Name
        }
    }
    if ($failedScripts.Count -gt 0) {
        Write-Host ("FAIL: script parse errors in: " + ($failedScripts -join ", ")) -ForegroundColor Red
        exit 1
    }
    Write-Host "PASS: ALL_SCRIPTS_CLEAN" -ForegroundColor Green

    Write-Host "`n=== [2/4] Structural Checks (tools/check_project.py) ===" -ForegroundColor Cyan
    python tools/check_project.py
    if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }

    Write-Host "`n=== [3/4] Headless Unit Tests (rooms, modes, bots, ux, release, device_log, hardening, interp, lag_comp, aim_assist, p8, p9, p10, ui_phone) ===" -ForegroundColor Cyan
    $tests = @(
        @("res://tests/rooms_checks.gd", "--server"),
        @("res://tests/modes_checks.gd", "--server"),
        @("res://tests/bot_checks.gd", "--server"),
        @("res://tests/v04_ux_checks.gd", ""),
        @("res://tests/release_checks.gd", ""),
        @("res://tests/device_log_checks.gd", ""),
        @("res://tests/hardening_checks.gd", ""),
        @("res://tests/interp_checks.gd", ""),
        @("res://tests/lag_comp_checks.gd", ""),
        @("res://tests/aim_assist_checks.gd", ""),
        @("res://tests/p8_checks.gd", ""),
        @("res://tests/p9_checks.gd", ""),
        @("res://tests/p10_checks.gd", ""),
        @("res://tests/ui_phone_checks.gd", "")
    )
    foreach ($t in $tests) {
        $scriptPath = $t[0]
        $arg = $t[1]
        if ($arg -ne "") {
            & $godot --headless --path . --script $scriptPath -- $arg
        } else {
            & $godot --headless --path . --script $scriptPath
        }
        if ($LASTEXITCODE -ne 0) {
            Write-Host "FAIL: $scriptPath" -ForegroundColor Red
            exit $LASTEXITCODE
        }
    }

    if (-not $Quick) {
        Write-Host "`n=== [4/4] Live Local ENet Tests (solo + 2-client) ===" -ForegroundColor Cyan
        python tools/test_solo.py --seconds 16
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
        python tools/test_local.py
        if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
    } else {
        Write-Host "`n=== [4/4] Skipped live ENet tests (-Quick) ===" -ForegroundColor Yellow
    }

    Write-Host "`nALL VERIFY CHECKS PASSED!" -ForegroundColor Green
} finally {
    Pop-Location
}
