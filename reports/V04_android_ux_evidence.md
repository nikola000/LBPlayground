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

## Physical Android verification (2026-12-15)

- **Device:** Xiaomi `2109119DG`, Android `14` (2400×1080 landscape, Qualcomm Adreno 642L, GL Compatibility).
- **APK:** `build/v04-ux/release/LBTanks-v04-topdown.apk` (`0.4.0-topdown-ux`, version code `8`, 57,607,613 bytes, signed/verified debug export from `abe5cf7`). Root `export_presets.cfg` unchanged.
- **Install & startup:** `adb install -r` returned `Success`. Launched cleanly (PID 16481), connected to live VPS `87.106.165.69:2456` (`CLIENT_CONNECTED peer=781012626`, ~67–77 ms ping). PID-filtered `logcat` showed zero `SCRIPT ERROR`, `Invalid`, or `RPC` errors.
- **Visual inspection (screenshots in `build/v04-ux/screenshots/`):**
  - `01-menu.png`: Menu opens cleanly over the bird's-eye `TOP-DOWN` arena.
  - `02-connected-topdown.png`: Connected HUD renders cleanly with `LBTANKS | FIRST TO 5`, `100 HP`, centered `TIMER PAUSED / YOU 0/5 (0 D)`, top-right `LEAVE SERVER` / `SETTINGS` / `DEBUG`, `MOVE` and `AIM + FIRE` sticks, and golden `AimGuide` sightline from the tank barrel.
  - `03-settings.png`: `SETTINGS` overlay opens centered with `CAMERA: TOP-DOWN`, `SOUND: ON`, `AIM GUIDE: ON`, `DEADZONE: NORMAL (12%)`, and `CLOSE`.
  - `04-tactical.png`: Cycling `CAMERA` switches cleanly to `TACTICAL` view and restores back to `TOP-DOWN`.

## Fair camera follow-up — `0.4.1-fair-camera` (2026-12-16)

- **Symmetrical `TOP-DOWN` + aim look-ahead (`scripts/main.gd`):** Adjusted `TOP-DOWN` offset to `Vector3(0.0, 34.0, 0.8)` (`fov = 60.0`) with smooth `3.5`-unit look-ahead along the turret's aim direction so players at the top and bottom of the arena have equal forward visibility in every direction.
- **New `OVER-TURRET` camera (`scripts/main.gd`):** Positioned behind and above the turret (`back = 10.5`, `height = 8.8`, `look_ahead = 5.0`, `fov = 64.0`), following turret yaw smoothly. Left stick movement is rotated into camera-relative space (`_camera_relative_stick`), right stick / arrow X rotates the turret incrementally (`TURRET_CAM_AIM_SPEED = 2.6 rad/s`), and `_mouse_aim` falls back cleanly to horizontal ray direction when aiming above the horizon.
- **Automated checks (PASS):**
  - Godot parser (`scripts/main.gd`), 17 structural checks, `tests/input_checks.gd`, extended `tests/v04_ux_checks.gd` (4 camera presets, symmetrical North/South look-ahead, `OVER-TURRET` placement, camera-relative stick math), and 38 combat rules (`tests/combat_rules.gd`) all passed with `failures=[]`.
  - `python tools/test_solo.py --seconds 16`: **PASS** (`SOLO_TEST seconds=19.8 snapshots=297 ... failures=[]`).
  - `python tools/test_local.py`: **PASS** (both clients `LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=7 failures=[]`).
- **Build & physical verification (2026-12-16):** Exported and signed `build/v04-ux/release/LBTanks-v04-fair-camera.apk` (`0.4.1-fair-camera`, code `9`, 57,607,613 bytes). Installed on Xiaomi `2109119DG` / Android 14 (`adb install -r` -> `Success`), connected to live VPS `87.106.165.69:2456` (`CLIENT_CONNECTED peer=646836728`, ~68–69 ms ping), zero Godot/script/RPC errors in PID-filtered `logcat`.
  - `05-v041-topdown.png`: Symmetrical `TOP-DOWN` view with aim look-ahead shifted cleanly toward the tank's aim direction across the arena.
  - `06-v041-over-turret.png`: `OVER-TURRET` camera sits cleanly behind and above the turret with the `AimGuide` pointing straight ahead across the entire arena. Phone left connected in `OVER-TURRET` for manual driving/aiming evaluation.

## Limitations and pending manual checks

- **Manual play session (pending):** This was a scripted physical smoke/visual check, not a full 15-minute two-phone touch match. Manual combat feel, `ShieldRing` visibility during live respawn, and two-thumb simultaneous play remain to be tried by hand.
- **No VPS deployment performed:** Server code and RPC schema did not change; VPS remains on `374ff78`.
