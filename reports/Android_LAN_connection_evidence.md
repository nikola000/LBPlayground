# Android hotspot ENet connection recovery

Date: 2026-10-22. Branch: sprint01/android-lan-connectivity.

## Observations before the fix

- Phone: model 2109119DG / lisa, Android 14; Wi-Fi IP 192.168.137.83.
- App visibly contained the correct address, 192.168.137.1, and Connection failed.
- Phone route: direct wlan0 route to 192.168.137.1; ping succeeded 2/2, 0% loss.
- Godot local server PID 17436 was listening on UDP 2456, bound to all addresses.
- Server log had no phone JOIN. Prior local loopback tests had passed.
- Public firewall profile was enabled with BlockInbound; no matching Godot/2456
  allow rule was found. Private profile was already disabled before this task;
  its state was not modified by this fix.

## Fix

Added tools/configure_lan_firewall.ps1 and ran it with explicit administrator/UAC
approval. Created rule LBPlayground-LBTanks-Hotspot-UDP2456:

| Filter | Value |
| --- | --- |
| Direction / action | Inbound / Allow |
| Program | C:/Program Files/Godot/Godot_v4.7.2-stable_win64.exe |
| Protocol / local port | UDP / 2456 |
| Local address | 192.168.137.1 |
| Remote addresses | 192.168.137.0/24 |
| Profiles | Any, restricted by the address/program/port filters above |
| Edge traversal | Block |

Other firewall rules, profile states, VPS and game source were not modified.
The script checks the hotspot address and executable and leaves an existing
same-name rule unchanged. It supports explicit removal using -Remove.
Reference: [Microsoft New-NetFirewallRule](https://learn.microsoft.com/en-us/powershell/module/netsecurity/new-netfirewallrule).

## Actual phone result after the rule

Retried CONNECT by an ADB tap in the already-foreground LBTanks Test app.
Server output:

```text
JOIN peer=1493297327 slot=0 clients=1
```

Observed screenshot tests/android-connected.png:
- SOLO PRACTICE / WAITING (1/8), tank visible, 100 HP.
- CONNECTED peer=1493297327 UDP 2456.
- Ping 44 ms, input sent 43 / acknowledged 42, snapshot age 23 ms.

This verifies physical Android-to-Windows ENet connection, bidirectional snapshots,
and accepted input messages. It does not substitute for manual drive/aim/FIRE
multitouch testing. Phone and existing local server were left connected for the user.

## Reproduce / undo

From an administrator PowerShell, project root:

```powershell
powershell -NoProfile -File tools/configure_lan_firewall.ps1
# Remove only this test rule when no longer needed:
powershell -NoProfile -File tools/configure_lan_firewall.ps1 -Remove
```

For a different hotspot subnet or Godot executable, review/update the script's
explicit filters. This is a local PC test rule, not VPS deployment configuration.
