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
- [ ] Human visible-window movement/camera confirmation.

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
- Two visible local windows: independent movement/aiming and remote visual synchronization.
- Android: record device/OS, perform at least 20 simultaneous drive/aim/FIRE maneuvers,
  drag outside controls, release, background/resume and check for stuck input.
- ADB is not available on PATH in the current environment; no real-device result claimed.
- TANK-003/TANK-004/TANK-005 remain partially verified. Do not mark v0.2.1 signed off.

## Current run

PASS: Godot import/parser, synthetic input checks and 17 supplemental structural checks.
PASS: 300-second solo acceptance, 303.8 seconds total with timeout/reconnect,
4,517 snapshots, no unexpected game warnings/errors.
PASS: two local clients, both local and remote movement and turret aim, ping 7 ms.
See [recorded output and exact commands](reports/Sprint01_evidence.md).

The v0.2.1 milestone remains open pending visible camera/synchronization and
physical Android verification. No production deployment performed.
