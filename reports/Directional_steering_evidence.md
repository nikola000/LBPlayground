# Android directional steering evidence - 2026-10-22

Branch: `sprint01/directional-stick`. Engine: Godot 4.7.2 stable Windows.
Phone: Xiaomi model 2109119DG (lisa), Android 14.

## Cause and change

The old left stick mapped vertical to throttle and horizontal to hull steering.
A rightward stick therefore requested zero throttle and continuous rotation.
The user confirmed release already stopped the tank; the mismatch was steering behavior.

`scripts/main.gd` now converts left-stick map direction and last authoritative
hull yaw to bounded throttle/steer intents. It steers toward that direction,
reduces throttle while turning and reverses when that needs less hull rotation.
Stick strength controls throttle; centered stick sends zero. Keyboard W/S and
A/D still provide throttle/steering; right-stick aim and FIRE remain independent.
The HUD label is MOVE and menu help describes directional steering. Disconnect
text now says Server rather than VPS. Server simulation, RPC format, authority,
UDP 2456 and 30/20/15 Hz physics/input/snapshot rates are unchanged.

`tests/directional_client.gd` verifies real server snapshots for right/left travel,
steering settling and neutral input after release. `--legacy-stick` reproduces
the old mapping over the same RPC as a controlled failing comparison.
`tests/directional_math.gd` covers direction, reverse, strength and zero input.
Solo harness uses keyboard actions for its original throttle/turn scenarios.
Two-client harness starts its scenario after connection/snapshot and accepts
acknowledged reverse throttle. `tests/.gdignore` excludes test assets from Godot
imports/game exports; screenshot import metadata is ignored by Git.

## Commands and results

Run from `D:/LB/LBPlayground` with the Godot console executable. The directional,
solo_client and local_client scripts below attach to the already running local
server on 127.0.0.1:2456. Do not run competing harness servers on that port.

```powershell
$godotExe = 'C:/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godotExe --headless --path . --check-only --script res://scripts/main.gd
& $godotExe --headless --path . --script res://tests/directional_math.gd
& $godotExe --headless --path . --script res://tests/input_checks.gd
python tools/check_project.py
& $godotExe --headless --path . --script res://tests/directional_client.gd -- --legacy-stick
& $godotExe --headless --path . --script res://tests/directional_client.gd
& $godotExe --headless --path . --script res://tests/solo_client.gd -- --seconds=16
# Launch these two simultaneously:
& $godotExe --headless --path . --script res://tests/local_client.gd
& $godotExe --headless --path . --script res://tests/local_client.gd -- --keyboard
& $godotExe --headless --path . --export-debug LBTanks build/android/LBTanks-directional.apk
```

- Parser: PASS. Directional math and synthetic ownership/release input: PASS.
- Supplemental structural checks: 17 PASS.
- Legacy comparison: expected exit 1; right=0.00, left=0.00; steering never settles.
- New mapping: PASS; right=14.24, left=15.34, release=true, failures=[].
- Short solo: PASS; 19.8 seconds total, 294 snapshots; forward/reverse/steer/aim,
  stale timeout and reconnect true; failures=[]. This is not a fresh five-minute run.
- Two clients: PASS; both moved/ack/two/remote/aim=true; ping 17 and 43 ms;
  failures=[]. Logs: tests/directional-client1.log and directional-client2.log.
- Some earlier direct CLI attempts reported ENet Sending failed/connection timeout.
  Final file-logged runs passed; the intermittent warning's cause was not established.
- Android export: exit 0, signed and verified. Existing missing-project-icon error
  is non-fatal; export uses template icons. Custom icon remains unset.

## Physical Android check

ADB reconnected to 192.168.137.83:40807. `adb install -r` returned Success for
org.lbplayground.lbtanks.test. Opened the GodotAppLauncher activity and verified
foreground focus before scripted interaction/screenshots.

Tapped Server IP, entered 192.168.137.1; Android reported mInputShown=true.
Dismissed keyboard and connected successfully to the local PC server.
Screenshot tests/android-directional-connected.png: peer 475315037, one player,
ping 34 ms, sent 266 / ack 265, snapshot age 23 ms.

Performed one ADB-injected four-second rightward drag from (420,908) to (535,908).
Screenshot tests/android-directional-drag.png shows displaced MOVE knob and hull
aligned sideways, changed arena position, client throttle 0.80 / steering -0.00,
server throttle 0.79 / steering -0.00, sent 594 / ack 593, snapshot age 22 ms.
After release, tests/android-directional-release.png shows centered knob,
client/server throttle and steering 0.00, sent 637 / ack 636, ping 11 ms.
Screenshots are local ignored evidence. This is an injected gesture on a physical
phone, not a manual multi-finger play session. Game was left open and connected.

APK: build/android/LBTanks-directional.apk
SHA256: 9bfa0250192037f15a5bc96a63b5bb4e8e28510feace889a96e57f5e7e84423d

## User acceptance follow-up - 2026-10-22

User confirmed "movement is okay now" on the installed directional build.
After being asked to check PC at 127.0.0.1 alongside Android at 192.168.137.1,
independent tank movement/stopping on both screens, and phone movement while
aiming and firing, the user replied "its all fine". Record this as user-reported
PASS for steering feel, phone/PC visual movement synchronization, release and
basic simultaneous move/aim/FIRE. No new instrumented run was performed for
this confirmation; duration, maneuver count and combat outcomes were not specified.

## Combat and resume follow-up - 2026-10-22

After being asked to background/reopen Android without stuck movement, check
three-hit death/respawn, finish a match and test rematch, the user replied
"all works". These functional checks pass by user report. No new instrumented
run or code change accompanied this confirmation.

## Final local acceptance - 2026-10-22

The user was asked for a final five-minute session, at least 20 simultaneous
move/aim/FIRE maneuvers and a drag outside the left stick followed by release.
The reply was "its all working fine". Record the requested checks as
user-reported PASS, completing the current Android/PC local functional checklist.
Duration and maneuver count were not independently measured. This confirmation
is manual acceptance, not a new automated run or code change.

## Remaining limitations

Earlier intermittent ENet warnings remain unexplained; local acceptance does
not establish long-duration or internet reliability.
No VPS deployment or server protocol change performed.
