param(
    [string]$Version = "",
    [int]$Code = 0,
    [string]$Notes = "",
    [switch]$SkipExport,
    [switch]$SkipPush,
    [switch]$InstallAdb
)

$ErrorActionPreference = "Stop"
$RepoRoot = Split-Path -Parent $PSScriptRoot
Set-Location $RepoRoot

$Godot = "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe"
$Adb = "C:\Users\Bogdan\AppData\Local\Android\Sdk\platform-tools\adb.exe"
$Gh = "gh"
if (-not (Get-Command $Gh -ErrorAction SilentlyContinue)) {
    $DefaultGh = "C:\Program Files\GitHub CLI\gh.exe"
    if (Test-Path $DefaultGh) {
        $Gh = $DefaultGh
    } else {
        throw "GitHub CLI (gh) not found. Install with: winget install --id GitHub.cli"
    }
}

$PresetsPath = Join-Path $RepoRoot "export_presets.cfg"
if (-not (Test-Path $PresetsPath)) {
    throw "export_presets.cfg not found in $RepoRoot"
}

$PresetsText = Get-Content $PresetsPath -Raw
if ([string]::IsNullOrWhiteSpace($Version)) {
    if ($PresetsText -match 'version/name="([^"]+)"') {
        $Version = $Matches[1]
    } else {
        throw "Could not read version/name from export_presets.cfg. Pass -Version e.g. 1.0.15"
    }
}
$Tag = if ($Version.StartsWith("v")) { $Version } else { "v$Version" }
$CleanVer = $Tag.TrimStart("v")

if ($Code -gt 0) {
    $PresetsText = [regex]::Replace($PresetsText, 'version/code=\d+', "version/code=$Code")
    $PresetsText = [regex]::Replace($PresetsText, 'version/name="[^"]+"', "version/name=`"$CleanVer`"")
    Set-Content -Path $PresetsPath -Value $PresetsText -NoNewline
    Write-Host "[Release] Updated export_presets.cfg -> version/code=$Code, version/name=$CleanVer"
}

    $MainGdPath = Join-Path $RepoRoot "scripts\main.gd"
if (Test-Path $MainGdPath) {
    $MainText = Get-Content $MainGdPath -Raw
    $UpdatedMain = [regex]::Replace($MainText, 'const APP_VERSION: String = "[^"]+"', "const APP_VERSION: String = `"$CleanVer`"")
    if ($UpdatedMain -ne $MainText) {
        Set-Content -Path $MainGdPath -Value $UpdatedMain -NoNewline
        Write-Host "[Release] Synced scripts/main.gd APP_VERSION -> $CleanVer"
    }
}

$IndexDocPath = Join-Path $RepoRoot "docs\INDEX.md"
if ($Code -gt 0 -and (Test-Path $IndexDocPath)) {
    $IdxText = Get-Content $IndexDocPath -Raw
    $UpdatedIdx = [regex]::Replace($IdxText, '\*\*Current Version:\*\* `v[^`]+` \(`version/code=\d+`', "**Current Version:** ``$Tag`` (``version/code=$Code``")
    if ($UpdatedIdx -ne $IdxText) {
        Set-Content -Path $IndexDocPath -Value $UpdatedIdx -NoNewline
        Write-Host "[Release] Synced docs/INDEX.md -> $Tag (code=$Code)"
    }
}

$OutDir = Join-Path $RepoRoot "build\releases\$Tag"
New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

$ExePath = Join-Path $OutDir "LBTanks-$Tag-Windows.exe"
$ApkPath = Join-Path $OutDir "LBTanks-$Tag-Android.apk"
$LatestExe = Join-Path $OutDir "LBTanks-latest-Windows.exe"
$LatestApk = Join-Path $OutDir "LBTanks-latest-Android.apk"

if (-not $SkipExport) {
    if (-not (Test-Path $Godot)) {
        throw "Godot binary not found at $Godot"
    }
    Write-Host "[Release] Running Godot --import --quit (refreshing .godot cache)..."
    & $Godot --headless --path $RepoRoot --import --quit
    if ($LASTEXITCODE -ne 0) {
        throw "Godot --import failed (exit $LASTEXITCODE)"
    }
    Write-Host "[Release] Exporting Windows Desktop -> $ExePath"
    & $Godot --headless --path $RepoRoot --export-release "Windows Desktop" $ExePath
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $ExePath)) {
        throw "Windows export failed (exit $LASTEXITCODE)"
    }
    Write-Host "[Release] Exporting Android APK (debug-signed) -> $ApkPath"
    & $Godot --headless --path $RepoRoot --export-debug "LBTanks" $ApkPath
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path $ApkPath)) {
        throw "Android export failed (exit $LASTEXITCODE)"
    }
}

if (-not (Test-Path $ExePath) -or -not (Test-Path $ApkPath)) {
    throw "Missing exported binaries in $OutDir. Run without -SkipExport first."
}
if ((Get-Item $ExePath).Length -lt 30MB) { throw "Windows EXE looks truncated (<30MB): $ExePath" }
if ((Get-Item $ApkPath).Length -lt 30MB) { throw "Android APK looks truncated (<30MB): $ApkPath" }

Copy-Item -Force $ExePath $LatestExe
Copy-Item -Force $ApkPath $LatestApk

$ExeSizeMb = [math]::Round((Get-Item $ExePath).Length / 1MB, 1)
$ApkSizeMb = [math]::Round((Get-Item $ApkPath).Length / 1MB, 1)
Write-Host "[Release] Ready: Windows=$ExeSizeMb MB, Android=$ApkSizeMb MB"

if ($InstallAdb) {
    if (Test-Path $Adb) {
        Write-Host "[Release] Installing APK via ADB..."
        & $Adb install -r $ApkPath
    } else {
        Write-Warning "ADB not found at $Adb; skipping device install."
    }
}

if (-not $SkipPush) {
    & $Gh auth status 2>&1 | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "GitHub CLI is not authenticated. Run once: & `"$Gh`" auth login"
    }

    $Branch = (git branch --show-current).Trim()
    Write-Host "[Release] Pushing branch '$Branch' and tag '$Tag' to origin..."
    git push -u origin $Branch
    if ($LASTEXITCODE -ne 0) { throw "git push branch failed" }

    $TagExists = git tag -l $Tag
    if ([string]::IsNullOrWhiteSpace($TagExists)) {
        git tag -a $Tag -m "LBTanks $Tag"
    }
    git push origin $Tag
    if ($LASTEXITCODE -ne 0) { throw "git push tag failed" }

    if ([string]::IsNullOrWhiteSpace($Notes)) {
        $Notes = "LBTanks / LBPlayground $Tag`n`n### Downloads`n- **Android:** ``LBTanks-$Tag-Android.apk`` (or permanent link ``LBTanks-latest-Android.apk``)`n- **Windows:** ``LBTanks-$Tag-Windows.exe`` (standalone, or permanent link ``LBTanks-latest-Windows.exe``)"
    }

    $prevEap = $ErrorActionPreference
    $ErrorActionPreference = "Continue"
    & $Gh release view $Tag 2>&1 | Out-Null
    $ReleaseExists = ($LASTEXITCODE -eq 0)
    $ErrorActionPreference = $prevEap

    if ($ReleaseExists) {
        Write-Host "[Release] Updating existing GitHub Release $Tag..."
        & $Gh release upload $Tag $ExePath $ApkPath $LatestExe $LatestApk --clobber
        if ($LASTEXITCODE -ne 0) { throw "gh release upload failed" }
        & $Gh release edit $Tag --latest --notes $Notes
    } else {
        Write-Host "[Release] Creating GitHub Release $Tag..."
        & $Gh release create $Tag $ExePath $ApkPath $LatestExe $LatestApk --title "LBTanks $Tag" --notes $Notes --latest
        if ($LASTEXITCODE -ne 0) { throw "gh release create failed" }
    }

    Write-Host "[Release] Verifying permanent in-app auto-updater download URLs..."
    $CheckUrls = @(
        "https://github.com/nikola000/LBPlayground/releases/latest/download/LBTanks-latest-Android.apk",
        "https://github.com/nikola000/LBPlayground/releases/latest/download/LBTanks-latest-Windows.exe"
    )
    foreach ($Url in $CheckUrls) {
        $Resp = Invoke-WebRequest -Uri $Url -Method Head -MaximumRedirection 0 -ErrorAction SilentlyContinue
        $Status = if ($null -ne $Resp) { [int]$Resp.StatusCode } else { 0 }
        if ($Status -ne 302 -and $Status -ne 200) {
            throw "Auto-updater URL check FAILED ($Status): $Url"
        }
        Write-Host "[Release] OK ($Status): $Url"
    }

    Write-Host "[Release] Published! Download latest at:"
    Write-Host "  https://github.com/nikola000/LBPlayground/releases/latest"
}
