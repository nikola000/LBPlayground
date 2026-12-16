# Sprint 03 Evidence — Arena, Tank/Shooting VFX, and Buff/Nerf Bubbles (2026-12-16)

Branch `sprint03/arena-vfx-bubbles`, based on `0551f7a`.
Protocol: `PROTOCOL_VERSION = 3` (new RPCs `hello_client` and `protocol_mismatch` placed after all legacy RPCs so old servers' `receive_snapshot` indices stay intact and cleanly trigger the version-mismatch disconnect).

## Summary of changes

- **TANK-007 (`scripts/main.gd`):**
  - `OVER-TURRET` is now the default camera (`preset 0`), with `TOP-DOWN`, `TACTICAL`, and `ANGLED` selectable in `SETTINGS`.
  - Bidirectional `PROTOCOL_VERSION = 3` check (`hello_client`, `protocol_mismatch`, and `"proto"` in snapshots).
- **TANK-008 (`scripts/main.gd`):**
  - Expanded Test Arena from `40×40` to `56×56` (`ARENA_HALF = 28.0`) with 8 safe spawns, 8 symmetric tactical cover bunkers, concrete cross-lanes, gold-framed center plaza, two-tone perimeter walls, and corner pillars.
- **TANK-009 (`scripts/main.gd`):**
  - Detailed low-poly tank geometry (sloped front glacis, track fenders, rear engine grill, twin exhausts, antenna, turret hatch, and recoiling barrel pivot).
  - Shell tracers (with orange glow for `POWER SHOT`), punchier muzzle flash, impact sparks, multi-burst tank destruction explosion, and optional `CAMERA SHAKE` toggle in `SETTINGS` (`user://settings.cfg`).
- **TANK-010 (`scripts/main.gd`, `tests/bubble_checks.gd`):**
  - Server-authoritative Buff & Mystery `?` Nerf bubbles on 5 symmetric spots:
    - 4 side Buff orbs (`REPAIR +35 HP`, `OVERDRIVE 6s`, `POWER SHOT 6s / 50 dmg`, `SHIELD 4s`, 12s respawn).
    - 1 center Mystery `?` orb at `(0, 0)` (14s respawn): grants either a strong Buff or a personal Nerf (`SLOW 4s / 60% speed`, `OVERHEAT 4s / 1.15s cooldown`).
  - Floating/bobbing 3D orbs with rotating rings and `Label3D`, pickup chime/sparks (`combat_event` kind 3), and HUD `effect_label` countdown.

## Automated verification (PASS)

All checks ran locally on Windows with Godot 4.7.2 console:
- Godot parser (`scripts/main.gd`): **PASS** (exit 0).
- `python tools/check_project.py`: **PASS** (17/17 structural checks).
- `tests/input_checks.gd`: **PASS** (`INPUT_TEST failures=[]`).
- `tests/v04_ux_checks.gd`: **PASS** (`V04_UX_TEST failures=[]`, including `OVER-TURRET` default, 4-mode camera cycling, symmetrical `TOP-DOWN` look-ahead, camera-relative stick math, and protocol mismatch disconnect).
- `tests/shell_origin_checks.gd`: **PASS** (`SHELL_ORIGIN moving_spawn_gap=0.0 failures=[]`).
- `tests/bubble_checks.gd -- --server`: **PASS** (`BUBBLE_CHECKS checks=22 failures=[]`, covering all 6 effects, expiry, respawn, center mystery pickup, and death cleanup).
- `tests/combat_rules.gd -- --server`: **PASS** (`COMBAT_RULES checks=38 ... failures=[]`).
- `tests/spawn_safety_checks.gd -- --server`: **PASS** (`SPAWN_SAFETY checks=25 failures=[]`).
- `python tools/test_solo.py --seconds 16`: **PASS** (`SOLO_TEST seconds=19.8 snapshots=296 ... failures=[]`).
- `python tools/test_local.py`: **PASS** (both clients `LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=7 failures=[]`, server `ROUND_START clients=2`).

## Physical Android & RPC compatibility note

- Exported and signed `build/sprint03/release/LBTanks-v042-sprint03.apk` (`0.4.2-sprint03-bubbles`, version code `10`).
- Initial phone test against the live VPS (`374ff78`, old protocol) caught that declaring new RPCs above `receive_snapshot` shifted Godot 4's RPC indices (`Cannot convert argument 1 from Dictionary to int`). Moved `hello_client` and `protocol_mismatch` to the end of `scripts/main.gd`, re-verified locally, re-exported code `10`, and reinstalled on Xiaomi `2109119DG` / Android 14 (`adb install -r` -> `Success`).
- Visual screenshots `build/sprint03/screenshots/01-s03-menu.png` and `02-s03-proto-check.png` confirmed the new `56×56` polished arena renders cleanly on Adreno 642L.
- **VPS is unchanged** (remains on `374ff78`). Live online play with `0.4.2-sprint03-bubbles` requires either a local matching server (`LOCAL / LAN`) or an explicitly authorized VPS deployment with matching Windows/Linux/Android builds.
