param([switch]$IncludeRuntime)

# Rebuild only generated GLES3 shader data. Never closes Godot or deletes assets.
$ErrorActionPreference = 'Stop'
$projectRoot = [IO.Path]::GetFullPath((Split-Path -Parent $PSScriptRoot))
$projectFile = Join-Path $projectRoot 'project.godot'
if (-not (Test-Path -LiteralPath $projectFile)) { throw 'project.godot not found.' }
$normalizedRoot = $projectRoot.Replace('\', '/')
$active = @(Get-CimInstance Win32_Process | Where-Object {
    $_.Name -like '*Godot*' -and $_.CommandLine -and
    ($_.CommandLine.Replace('\', '/').IndexOf($normalizedRoot, [StringComparison]::OrdinalIgnoreCase) -ge 0)
})
if ($active.Count -gt 0) {
    throw ('Save and close the Godot editor and local server first. Active process IDs: ' + (($active | ForEach-Object { $_.ProcessId }) -join ', '))
}
$cacheRoots = @([IO.Path]::GetFullPath((Join-Path $projectRoot '.godot')))
if ($IncludeRuntime) {
    if (-not $env:APPDATA) { throw 'APPDATA is unavailable; runtime cache path is unknown.' }
    if ((Get-Content -LiteralPath $projectFile -Raw) -notmatch 'config/name="LBPlayground"') {
        throw 'Runtime cache recovery expects project name LBPlayground.'
    }
    $cacheRoots += [IO.Path]::GetFullPath((Join-Path $env:APPDATA 'Godot\app_userdata\LBPlayground'))
}
foreach ($cacheRoot in $cacheRoots) {
    $cachePath = [IO.Path]::GetFullPath((Join-Path $cacheRoot 'shader_cache'))
    if ((Split-Path -Parent $cachePath) -ne $cacheRoot -or (Split-Path -Leaf $cachePath) -ne 'shader_cache') {
        throw 'Unexpected cache path; no files changed.'
    }
    if (-not (Test-Path -LiteralPath $cachePath)) {
        Write-Output ('No shader cache at ' + $cachePath + '; Godot will create it at the next graphical startup.')
        continue
    }
    foreach ($checkedPath in @($cacheRoot, $cachePath)) {
        $cacheItem = Get-Item -LiteralPath $checkedPath
        if ($cacheItem.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Refusing a linked cache directory.' }
    }
    $backupName = 'shader_cache.backup-' + [DateTime]::UtcNow.ToString('yyyyMMdd-HHmmss-fff')
    $backupPath = Join-Path $cacheRoot $backupName
    if (Test-Path -LiteralPath $backupPath) { throw 'Backup path already exists.' }
    Rename-Item -LiteralPath $cachePath -NewName $backupName
    Write-Output ('CACHE_BACKUP=' + $backupPath)
}
Write-Output 'Start Godot normally to regenerate shader_cache. Keep the backups until startup succeeds.'
