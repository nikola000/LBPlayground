# Local Windows hotspot test only. Run as administrator. No VPS changes.
param([switch]$Remove)
$ErrorActionPreference = 'Stop'
$ruleName = 'LBPlayground-LBTanks-Hotspot-UDP2456'
$projectRoot = Split-Path -Parent $PSScriptRoot
$logPath = Join-Path $projectRoot 'tests\lan-firewall-admin.log'
try {
    Start-Transcript -Path $logPath -Force | Out-Null
    $isAdmin = ([Security.Principal.WindowsPrincipal][Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
    if (-not $isAdmin) { throw 'Run this script from PowerShell as administrator.' }
    $existing = Get-NetFirewallRule -Name $ruleName -ErrorAction SilentlyContinue
    if ($Remove) {
        if ($existing) { $existing | Remove-NetFirewallRule }
        Write-Output ('REMOVED_RULE=' + $ruleName)
    } elseif ($existing) {
        $existing | Format-List Name,Enabled,Direction,Action,Profile
        Write-Output 'Existing rule left unchanged.'
    } else {
        $address = Get-NetIPAddress -AddressFamily IPv4 -IPAddress '192.168.137.1' -ErrorAction SilentlyContinue
        if (-not $address -or $address.PrefixLength -ne 24) { throw 'Expected PC hotspot 192.168.137.1/24 is not active; no rule created.' }
        $serverExe = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64.exe'
        if (-not (Test-Path -LiteralPath $serverExe)) { throw 'Expected Godot executable not found.' }
        New-NetFirewallRule -Name $ruleName -DisplayName 'LBPlayground LBTanks hotspot UDP 2456' -Description 'Local Android test only: Godot UDP 2456, PC hotspot 192.168.137.1, remote 192.168.137.0/24.' -Group 'LBPlayground Local Tests' -Direction Inbound -Action Allow -Enabled True -Protocol UDP -LocalPort 2456 -LocalAddress '192.168.137.1' -RemoteAddress '192.168.137.0/24' -Program $serverExe -Profile Any -EdgeTraversalPolicy Block | Format-List Name,Enabled,Direction,Action,Profile
        Write-Output ('CREATED_RULE=' + $ruleName)
    }
    Write-Output 'Other firewall rules and profile states were not changed.'
    Stop-Transcript | Out-Null
    exit 0
} catch {
    Write-Output ('FAILED=' + $_.Exception.Message)
    Stop-Transcript -ErrorAction SilentlyContinue | Out-Null
    exit 1
}
