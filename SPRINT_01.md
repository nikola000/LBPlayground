# Sprint 01 - LBPlayground / LBTanks v0.2.1

Scope: complete TANK-001 and TANK-002 verification before expanding features.
Source requirements: [Complete Development Plan](Labudovo_Brdo_Playground_Complete_Development_Plan.md).

## Baseline

- Preserved existing project: `3b3ac2e76e50f0c7a7400adcc4af671a63b5e699`.
- Working branch: `sprint01/tank-001-002`.
- This is a preserved development baseline, not a claim of a stable release.
- No v0.1 archive was recovered in this task; its preservation remains unverified.
- Wire protocol unchanged from that baseline: sequenced input and 12-field player snapshot.
- Protocol handshake/build ID remains future work; do not mix old running clients/servers.

## TANK-001 - Reproducible baseline

- [x] Git baseline and dedicated branch.
- [x] Local test harness and startup logs available.
- [x] Solo harness waits for its own READY log; fails if UDP 2456 is occupied.
- [x] Solo harness rejects unexpected runtime errors and warnings, including server logs.
- [x] Final current-revision parser/import and two-client results recorded below.
- [ ] v0.1 archive recovered/preserved.

## TANK-002 - Solo movement

Root cause was simulation gated by active_match, which required two clients.
The existing fix permits authoritative solo simulation while preserving the paused
competitive timer. This sprint extends acceptance coverage rather than rewriting it.

- [x] Forward/reverse, left/right turn and turret aim checked against server snapshots.
- [x] Input acknowledgement, release, timeout and reconnect included in test harness.
- [x] Solo timer/score stay unchanged; alive tank stays visible; shield expires.
- [x] Full 300-second acceptance run evidence recorded.
- [x] User reports movement is now calm after the camera correction.
- [ ] Full five-minute visible-window session explicitly confirmed.

## Reproduce locally (PowerShell from project root)

```powershell
$godotExe = 'C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe'
& $godotExe --headless --path . --editor --quit --log-file tests/import.log
& $godotExe --headless --path . --check-only --script res://scripts/main.gd --log-file tests/parser.log
& $godotExe --headless --path . --check-only --script res://scripts/virtual_stick.gd --log-file tests/stick-parser.log
python tools/check_project.py
& $godotExe --headless --path . --script res://tests/input_checks.gd --log-file tests/input-engine.log
python tools/test_solo.py --seconds 16
python tools/test_solo.py
python tools/test_local.py
```

Only run one network harness at a time. Stop an existing local test server before
starting another; never silently attach the acceptance test to an unknown server.
The default solo run uses real wall time: 300 seconds plus timeout/reconnect checks.
It writes tests/solo-result.json and tests/solo-*.log. A short run is not five-minute signoff.
The scripts connect only to 127.0.0.1 and clean up only their own child processes.

## Remaining physical/manual gates

- Five minutes of visible keyboard driving: both directions, steering, aim, camera and release.
- Phone plus visible PC: user reported independent movement/stopping and visual synchronization pass (2026-10-22).
- Android: record device/OS, perform at least 20 simultaneous drive/aim/FIRE maneuvers,
  drag outside controls, release, background/resume and check for stuck input.
- Initial baseline had no attached Android device. Follow-up physical Android results are recorded below; the full multitouch acceptance gate remains open.
- TANK-003/TANK-004/TANK-005 remain partially verified. Do not mark v0.2.1 signed off.

## Current run

PASS: Godot import/parser, synthetic input checks and 17 supplemental structural checks.
PASS: 300-second solo acceptance, 303.8 seconds total with timeout/reconnect,
4,517 snapshots, no unexpected game warnings/errors.
PASS: two local clients, both local and remote movement and turret aim, ping 7 ms.
See [recorded output and exact commands](reports/Sprint01_evidence.md).

Local functional acceptance is now complete by automated evidence plus the
user confirmations below. Internet/VPS reliability is not yet verified. No production deployment performed.

## Folder rename and startup follow-up

- Workspace is now `D:/LB/LBPlayground`; Godot and Git open successfully there.
- User confirmed that movement is calm; this is user-reported visual evidence,
  not confirmation of the full Android or five-minute manual session.
- TANK-005 development overlay completion remains pending. Startup cache recovery
  takes priority after the reported GLES3 `_load_from_cache` header error.
- `tools/reset_shader_cache.ps1` backs up only generated shader cache and refuses
  to run while a Godot process for this project is active.

- Cache recovery completed: four real OpenGL startup passes (editor and game,
  each with regenerated and existing cache), no cache/header errors. See
  [cache recovery evidence](reports/Cache_recovery_evidence.md).
- Renamed-folder regression passed: parser, synthetic input, 17 structural checks,
  short solo timeout/reconnect and two-client remote movement/aim.
- Current follow-up branch: `sprint01/cache-recovery`.

## Android address-field regression (2026-10-22)

- Re-enabled touch-to-mouse emulation for native GUI fields; virtual sticks now
  ignore only emulated mouse events while retaining raw finger ownership.
- Real Windows GUI test reproduces failed editing with emulation off and passes
  tap/edit/CONNECT with emulation on. Headless-only GUI results were not accepted.
- Updated APK installed on model 2109119DG, Android 14; physical keyboard and
  multitouch confirmation remains pending.
- See [mobile address input evidence](reports/Mobile_address_input_evidence.md).

## Physical Android LAN connection (2026-10-22)

- [x] Phone model 2109119DG, Android 14, joined Windows ENet server on UDP 2456.
- [x] Verified correct server address, received snapshots and input acknowledgements.
- [x] Resolved hotspot Public-profile inbound blocking with a narrowly scoped rule.
- [x] Manual five-minute touch session and 20 simultaneous drive/aim/FIRE maneuvers accepted by user report (see final acceptance below).
- Evidence: [Android LAN connection](reports/Android_LAN_connection_evidence.md).

## Android directional steering (2026-10-22)

- Branch: `sprint01/directional-stick`. Left stick now points in map direction;
  automatic hull steering sends existing bounded throttle/steer inputs.
- Legacy control reproduction: sideways stick spins with zero translation.
  New control: 14.24 units right and 15.34 left, then stops on release.
- Parser, synthetic input, directional math, short solo timeout/reconnect and
  two-client movement/remote synchronization checks passed.
- Physical Android 14: installed new APK, edited server address using native
  keyboard, joined UDP 2456, dragged right and observed matching server input;
  release returned client/server throttle and steering to zero.
- Follow-up user acceptance covers five-minute touch play, simultaneous
  drive/aim/FIRE, outside-bound release and background/resume. No VPS deployment.
- See [exact results and limits](reports/Directional_steering_evidence.md).

## User local acceptance follow-up (2026-10-22)

- [x] User confirms directional Android movement feels okay.
- [x] User reports phone/PC movement, stopping and visual synchronization are fine.
- [x] Basic phone move/aim/FIRE accepted as part of the requested local check.
- [x] Five-minute visible Android session and 20 simultaneous maneuvers accepted by user report.
- [x] User reports Android background/resume works without stuck movement.
- [x] Android outside-bound drag/release accepted by user report.
- [x] User reports hit/death/respawn, match completion and rematch work.

These are user-reported manual results. The final confirmation below accepts
the requested duration, maneuver count and outside-bound touch release; these
were not independently timed or counted by the automated harness.
VPS deployment has not been requested or performed.

## Combat and resume acceptance (2026-10-22)

After the requested background/reopen, three-hit death/respawn, match completion
and rematch checks, the user replied "all works". These checks are recorded as
user-reported PASS, not a new automated test run. No session duration or repeated
maneuver count was supplied. No deployment authorization was given.

## Final local acceptance (2026-10-22)

The final requested check was a five-minute session with at least 20 simultaneous
move/aim/FIRE maneuvers and dragging outside the left stick before release.
The user replied "its all working fine". Record those requested checks as
user-reported PASS. No fresh instrumented run, independently measured timing
or new code change accompanied this confirmation.

The current Android/PC local functional acceptance checklist is complete.
Earlier baseline notes remain historical: a separate keyboard-only five-minute
session and recovery of the v0.1 archive were not explicitly confirmed.
Intermittent ENet warnings from earlier failed CLI attempts remain unexplained;
the final automated network runs and subsequent manual local play passed.
Next step is preparing matching build artifacts and a controlled VPS test plan.
Actual VPS deployment still requires explicit authorization.

## Authorized VPS deployment (2026-10-22)

User authorized the next phase with "go ahead" after local acceptance. Matching
Android/Linux builds from frozen 7a9f729 source were prepared, server files backed
up and deployed on 87.106.165.69:2456. Two PC internet clients and a physical
Android/PC movement/synchronization smoke test passed. The temporary SSH key was
revoked and deleted afterward. Earlier no-deployment notes above are historical.

Full results, first-attempt automatic rollback, logging limitation, artifact
hashes and rollback commands: [VPS evidence](reports/VPS_deployment_evidence.md).
Full manual internet combat/endurance and capacity testing remain open.

## Join-stutter follow-up (2026-10-22)

- Reproduced a 9.555-unit existing-player teleport when the second peer started
  a match; retained current movement/position during that transition.
- Prepared and reused all eight client tank visuals before connecting.
- Added default VPS and explicit Local/LAN presets, plus FPS/snapshot timing.
- Local and VPS two-cycle join regression now pass with a 0.182-unit max step.
- Physical Android stayed at 90 FPS through local/VPS joins, movement and firing.
- Matching Android/Windows/Linux builds made; phone/PC updated and VPS deployed
  with backup. Temporary SSH access revoked after verification.
- Phone still observed network snapshot jitter (lifetime max 312 ms); longer
  manual Internet play remains required before declaring all lag resolved.
- [Exact changes, evidence and rollback](reports/Join_stutter_evidence.md).
