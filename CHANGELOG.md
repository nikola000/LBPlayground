# Changelog

## Safe respawn and touch aim-to-fire (2026-10-23)

- Check occupancy for respawn/join/revival; select a free existing spawn.
- Allow overlapping tanks to move apart while preserving normal collision.
- Replace FIRE button with continuous fire while the aim finger is held.
- Stop touch fire on release/focus loss/disconnect; preserve desktop inputs.
- Passed spawn/input/combat/parser and local multiplayer regressions; Android code 7 installed and brief aim/release smoke passed. Server fix not deployed.

## Compact Android HUD (2026-10-23)

- Separate health/match/connection panel from timer and compact two-column scores.
- Add health bar, shield/respawn status and paused solo timer text.
- Hide detailed diagnostics behind DEBUG; preserve visible ping and player count.
- Passed parser, rendered layouts, local solo/two-client/combat and brief physical Android touch checks.
- Installed Android 0.3.2-hud; manual endurance acceptance pending. Network-gap investigation deferred; no VPS deployment.

## Moving-shot muzzle alignment (2026-10-23)

- Start fresh shell visuals and muzzle flashes at the rendered turret barrel, then blend shells into server positions over 0.1 seconds.
- Send shot-owner and shell-age presentation metadata; preserve authoritative collision, damage, speed and cooldown.
- Skip launch replay for older shells and clear cosmetic state on shell removal/disconnect.
- Passed origin regression, combat rules, local movement/network/combat checks and physical Android forward/reverse/turn plus FIRE checks.
- Installed Android 0.3.1-muzzle-fix; user confirmed moving/turning shots now look correct. No VPS deployment.

## UI text and startup marker (2026-10-23)

- Replace misencoded separators in menu, controls, match heading and health/score text with ASCII pipes.
- Rename the startup marker to LBPLAYGROUND_READY and update active test runners/documentation.
- Preserve legacy service/binary paths and historical logs; no VPS update.

## Reliable match state / TANK-006 (2026-10-22)

- Send authoritative health, death/score, respawn, roster, round/result and vote baselines reliably on channel 4.
- Sequence reliable baselines and ordinary snapshots together; reject duplicate/older state without accumulating local score.
- Bind rematch requests to their round and ignore duplicate votes.
- Add round/state/reliable-update diagnostics and snapshot-loss/ordering regression tests.
- Preserve authoritative ENet UDP 2456 and the 30/20/15 Hz physics/input/snapshot rates.
- Passed ten snapshot-loss duels plus two normal duels, ordering, rematch/rejoin and movement regressions.
- Skip closing transports during reliable roster updates; drain test shutdown acknowledgements.
- Matching new client/server builds are required; production deployment and physical acceptance remain pending.

## Core combat verification (2026-10-22)

- Added controlled server-rule checks and real local ENet combat acceptance.
- Audit client/server health and scores, unanimous rematches, reconnect and input delay/loss behavior.
- Added isolated per-run evidence and local CPU/RAM sampling.
- Passed 38 controlled rules and ten real-time loopback duels, including delayed/dropped inputs and rejoin.
- Production gameplay and deployed builds are unchanged by this verification work.

## Join stutter and server presets (2026-10-22)

- Preserve existing position and held input when a second player starts a match; rematches still reset spawns.
- Prepare and reuse tank visuals before connecting; initialize new arrivals at their received pose.
- Default to the VPS, with editable Online and Local/LAN presets.
- Add frame/FPS and snapshot timing diagnostics; cover joins, pool reuse and round transitions.
- Verify real Android at 90 FPS during local/VPS join, movement and firing samples; deploy matching builds with rollback.

## Authorized VPS test deployment (2026-10-22)

- Exported matching Android/Linux v0.2.1 test builds from a frozen source snapshot.
- Backed up and updated only terrace-tanks.service game files on UDP 2456.
- Verified internet input acknowledgement, movement, aim and synchronization with two PC clients and a physical Android phone.
- Recorded backup/rollback paths, logging limitations and temporary SSH-key cleanup.

## Android directional steering (2026-10-22)

- Left stick now chooses map movement direction with automatic hull steering and reverse.
- Preserved keyboard throttle/steering, independent aim and authoritative UDP 2456 RPCs.
- Added before/after directional movement regression and updated keyboard/network harnesses.
- Installed APK on Android 14; verified native address editing, local join, rightward drag and neutral server input on release.
- Added tests/.gdignore to exclude test scripts/screenshots from game export.

## Android LAN connection (2026-10-22)

- Added a scoped, reversible Windows hotspot firewall helper for Godot UDP 2456.
- Verified the Android phone joins, receives snapshots and gets input acknowledgements.


## Android address-field fix (2026-10-22)

- Restored tapping/editing native menu fields with touch-to-mouse emulation.
- Filtered duplicate emulated mouse input inside finger-owned virtual sticks.
- Added select-all, clear button and explicit virtual keyboard support for Server IP.
- Added GUI regression and retained passing joystick/local multiplayer checks.


## Startup cache recovery

- Updated active paths to D:/LB/LBPlayground after folder rename.
- Added reversible project/runtime shader-cache recovery helper and separate manual server logs.
- Confirmed four graphical cache startup passes and short local network regression.
- Recorded user confirmation that movement is calm; physical Android testing remains open.


## Sprint 01 - LBPlayground / LBTanks

- Named the Godot platform LBPlayground and the first game LBTanks.
- Preserved Git baseline and introduced ROADMAP.md, SPRINT_01.md and AGENTS.md.
- Added real five-minute solo acceptance, stale-input and reconnect verification.
- Extended two-client test to verify remote movement and independent turret aim.
- Full local results are in reports/Sprint01_evidence.md; Android/visual gates remain open.


## v0.2 stabilization (2026-10-21)

- Removed shield visibility blinking and enabled authoritative solo practice.
- Hardened physical keyboard actions, finger ownership, outside release and focus reset.
- Added sequenced input acknowledgements, stale-input timeout, ping and HUD diagnostics.
- Defaulted to localhost; added Godot input and two-client ENet test harnesses.
- See STABILIZATION.md for verification and remaining manual checks. No deployment performed.

## v0.2

- Replaced directional network-test input with throttle, steering, world-space aim and held fire.
- Added authoritative tank-vs-world and tank-vs-tank collision and moving shells.
- Added hit points, cooldown, deaths, respawning, spawn protection and 5-kill win logic.
- Added five-minute round clock, end-of-round scoring and unanimous rematch voting.
- Added runtime low-poly tank meshes, independent turrets, shot visuals, hit flashes and generated WAV effects.
- Added two-thumb joystick UI, Android fire button, client scoreboard and camera-follow.
- Same ENet UDP 2456 / headless Godot deployment as v0.1; RPC protocol **incompatible** with v0.1.

## v0.1 (previous)

- Headless multiplayer server and 2-client movement prototype, empirically tested by user.
