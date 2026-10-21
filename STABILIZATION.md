# Stabilization ? 2026-10-21

No VPS access, export, upload, or deployment was performed.

## Inspection and diagnosis

Inspected project configuration, the main scene, both game scripts, documentation, structural checker, deployment unit, resource UIDs and WAV import metadata before edits; the existing checker validates the three WAV binaries. `.godot` contains generated imports/editor/shader caches, not game source.

- Blink cause: `_process` toggled tank visibility every 200 ms during the 1.5-second shield. With one player, shield countdown and all movement were frozen because simulation required an active two-player match.
- Keyboard used direct physical-key polling. It now uses explicit InputMap actions bound to physical W/S/A/D/Space; joining releases GUI focus. Arrow aiming remains available.
- Touch relied on GUI delivery for dragging, with only releases tracked globally. Sticks now track the owning finger globally through outside drags/releases, apply a 0.12 dead zone, and reset on focus loss/disconnect. FIRE tracks its own finger, including release outside. Touch-to-mouse emulation is explicitly disabled to avoid duplicate mouse input; desktop mouse stick testing remains supported. Clicking a stick/UI no longer also fires the tank.

## Changed behavior

- `scripts/main.gd`: alive tanks remain visible under protection; HP label adds SHIELD. Damage protection remains authoritative and unchanged in duration.
- One connected player can drive, aim, fire and exercise collision while waiting. Match timer remains paused. The second join resets players and starts the normal match. Solo projectile updates now work outside an active match.
- Authoritative ENet remains UDP 2456, 30 Hz physics, 20 Hz input target, 15 Hz snapshots. Input accumulator preserves its remainder.
- Inputs carry increasing sequence IDs, with server acknowledgements and accepted throttle/steer in snapshots. Older inputs are rejected. Separate ordered-unreliable channels carry input and snapshots. Round/respawn resets preserve sequence ordering.
- Server clears held drive/turn/fire after 500 ms without accepted input. Focus loss sends neutral controls; disconnect clears controls and client telemetry.
- HUD displays connection/peer/UDP port, ping RTT, player count, sent/acknowledged input sequence, local and accepted server throttle/steer, snapshot age, and existing match state.
- Default IP is localhost, connect label is CONNECT TO SERVER. Enter a remote address manually only after local validation.
- `project.godot`, `scripts/virtual_stick.gd`, README and `.gitignore` updated accordingly. `tests/input_checks.gd`, `tests/local_client.gd`, `tools/test_local.py` provide reproducible local checks. Logs go in `tests/*.log` and are ignored.
- Protocol changed: old running servers/clients will not interoperate with this revision. Restart all local instances from the same source when testing.

## Verification

Godot executable: `C:/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe` (4.7.2.stable.official.ed1daf0bf).

- Headless editor import: no GDScript errors. Sandbox prevented saving global editor settings and reading the Windows certificate store; explicit script parser checks subsequently exited 0.
- `--headless --path . --check-only --script res://scripts/main.gd`: PASS.
- Same parser check for `scripts/virtual_stick.gd`: PASS.
- `--headless --path . --script res://tests/input_checks.gd`: PASS, failures=[]. Synthetic touch events cover independent fingers, outside drag/release, third-finger fire and focus reset; injected physical W press/release reaches the InputMap action after buffered events are flushed.
- `python tools/check_project.py`: all 17 structural/resource checks PASS.
- `python tools/test_local.py`: PASS. Real dedicated ENet server on UDP 2456, first client in solo practice, second joining three seconds later. First client uses injected physical W, second uses stick value. Both verify >1 unit of authoritative movement, acknowledged positive throttle, release stopping, two-player active state, live-tank visibility, ping reply, and clean disconnect. Final measured RTTs were 14 ms and 6 ms. Server logged READY, two JOINs, ROUND_START clients=2, and two LEFTs.
- Initial test attempts failed (one protocol mismatch and later incomplete startup); they were not counted as passes. Final harness writes subprocess output to files, bounds the server run, and cleans up only its own processes.

## Remaining checks / limits

- Headless tests inspect server snapshot positions and visibility properties, not rendered frames or a person's real keyboard. Run two visible windows and confirm steering direction, mouse aiming, visual interpolation and remote movement.
- Android hardware/SDK/export was not exercised. Verify actual simultaneous drive/aim/FIRE, OS interruption and resume, scaling and landscape layout on phones.
- Combat kills/respawn, full five-minute/score endings, rematch, reconnect, packet loss and 500 ms stale-input handling still need runtime regression coverage. Existing damage/collision logic was preserved; no client prediction/lag compensation added.
- Windows certificate-store warnings occurred in sandbox runtime runs; they did not prevent loopback ENet. No VPS readiness claim is made.
- Deployment remains blocked on successful manual local movement and synchronization verification.

## Sprint 01 continuation

Project/platform is now LBPlayground; the tank game is LBTanks. The five-minute
solo test and extended two-client remote movement/aim checks passed. See
[SPRINT_01.md](SPRINT_01.md) and [recorded evidence](reports/Sprint01_evidence.md).
Physical Android and visible camera/synchronization checks remain pending.
