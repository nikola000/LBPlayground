# v0.4 Android UX, Bird's-Eye Camera, and Combat Readability — 2026-12-15

Branch `v04/android-ux-combat-readability`, based on `1120ac9`.

## Scope and changes

Client-only UX and combat readability improvements; RPC protocol, ENet UDP 2456, 30 Hz physics, 20 Hz input, 15 Hz snapshots, and server authority are unchanged (fully compatible with the currently deployed `374ff78` VPS server).

- **Bird's-eye camera presets (`scripts/main.gd`):**
  - Default camera is now `TOP-DOWN` (`offset = Vector3(0, 32.0, 2.2)`, `fov = 58.0`) for unobstructed 360-degree map readability without gimbal lock.
  - Added `TACTICAL` (`Vector3(0, 36.0, 12.0)`, `fov = 62.0`) and `ANGLED` (`Vector3(0, 25.0, 17.0)`, `fov = 63.0`) presets selectable in `SETTINGS`.
- **Combat readability (`scripts/main.gd`):**
  - Added a translucent rotating 3D `ShieldRing` torus around alive tanks during spawn protection (`shield > 0`). Never flashes `root.visible`.
  - Added a turret-mounted `AimGuide` sightline visible only for the local alive player (toggleable in `SETTINGS`).
- **Safe-area HUD and Settings overlay (`scripts/main.gd`, `scripts/virtual_stick.gd`):**
  - Wrapped HUD controls in a viewport-scaled `hud_safe` container driven by `DisplayServer.get_display_safe_area()` and `viewport.size_changed`, and centered the scoreboard panel horizontally for wider Android aspect ratios.
  - Added `SETTINGS` button and centered overlay with `CAMERA`, `SOUND`, `AIM GUIDE`, and `DEADZONE` (`LOW 8%`, `NORMAL 12%`, `HIGH 20%`). Opening `SETTINGS` clears active touch sticks so the tank never keeps moving/firing.
  - Persisted client settings locally in `user://settings.cfg` (skipped on dedicated server).
  - Made `scripts/virtual_stick.gd` deadzone configurable (`set_deadzone`) and synced it with `_directional_drive_intent`.

## Commands and automated results

All checks ran locally on Windows with Godot 4.7.2 console (`C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe`):

- Parser checks (`--headless --path . --check-only --script res://scripts/main.gd` and `res://scripts/virtual_stick.gd`): **PASS** (exit 0).
- `python tools/check_project.py`: **PASS** (17/17 structural checks).
- `tests/input_checks.gd`: **PASS** (`INPUT_TEST failures=[]`).
- `tests/v04_ux_checks.gd`: **PASS** (`V04_UX_TEST failures=[]`) — verifies default `TOP-DOWN` camera and preset cycling, `hud_safe`, shield ring / aim guide visibility rules, settings stick clearing, deadzone propagation, and sound mute toggle.
- `tests/combat_rules.gd -- --server`: **PASS** (`COMBAT_RULES checks=38 ... failures=[]`).
- `python tools/test_solo.py --seconds 16`: **PASS** (`SOLO_TEST seconds=19.8 snapshots=294 coverage={ "forward": true, "reverse": true, "steer": true, "aim": true } stale=true reconnect=true failures=[]`).
- `python tools/test_local.py`: **PASS** (both clients `LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=7 failures=[]`, server `ROUND_START clients=2`).

## Limitations and pending manual checks

- **Physical Android testing (pending):** Needs a new Android APK export (version code 8+) installed on physical Android hardware to confirm notch/safe-area margins, `TOP-DOWN` / `TACTICAL` / `ANGLED` camera comfort, `AimGuide` clarity, and 15-minute touch-only session feel.
- **No VPS deployment performed:** Server code and RPC schema did not change; VPS remains on `374ff78`.
