# Sprint 01 local evidence - LBPlayground / LBTanks

Date: 2026-10-21. Godot 4.7.2.stable.official.ed1daf0bf. ENet UDP 2456, 30 Hz physics.
Preserved baseline: 3b3ac2e76e50f0c7a7400adcc4af671a63b5e699.
Branch: sprint01/tank-001-002. This report is committed with the tested changes.
No VPS access or deployment was performed.

## Names and compatibility

Godot project/platform: LBPlayground. Tank game: LBTanks.
Updated project configuration, menu/HUD, plan, README and systemd description.
Workspace at the time of this test was D:/LB/terrace_tanks_v02. It has since been renamed to D:/LB/LBPlayground. Existing deployment filenames,
service name and TERRACE_V02_READY marker retain compatibility with documented
operations. Gameplay RPC signature is unchanged from the preserved baseline.
No v0.1 archive was recovered; no claim of preserving/tagging a working v0.1 release.

## Root cause and implementation scope

Earlier movement failure: server simulation required active_match and two peers.
Earlier blinking: spawn-shield visibility flashing, compounded by paused solo timers.
Those fixes already exist in the saved baseline. No movement, combat, camera or
network protocol behavior was changed in this sprint. Added missing durable Git
history, working instructions and acceptance coverage, including reverse, left/right
steering, replicated aim, remote movement, release, stale input and reconnect.

## Commands and observed results

- Godot --headless --path . --editor --quit --log-file tests/import.log: PASS, exit 0.
- Godot --headless --path . --check-only --script res://scripts/main.gd --log-file tests/parser.log: PASS.
- Equivalent --check-only for scripts/virtual_stick.gd: PASS.
- --check-only for tests/solo_client.gd: PASS.
- python tools/check_project.py: all 17 supplemental structural/resource checks PASS.
- Godot --headless --path . --script res://tests/input_checks.gd --log-file tests/input-engine.log: INPUT_TEST failures=[], exit 0.
- python tools/test_solo.py --seconds 16: PASS, 19.8 seconds including timeout/reconnect, 298 snapshots.
- python tools/test_solo.py: PASS, real 300-second maneuver test plus timeout/reconnect, exit 0; full output below.
- python tools/test_local.py: PASS, both client exits 0, server/client logs checked for unexpected warnings/errors; full output below.

Initial solo launch failed because another local process held UDP 2456. Harness
correctly aborted instead of attaching to an unknown server. That process subsequently
exited; no external process was killed. Final passes had no unexpected warnings/errors.
A Windows certificate-store warning is explicitly distinguished from game errors
by the harness, but was not emitted in these final elevated runs.

## Solo output

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

CLIENT_CONNECTED peer=789438376
SOLO_PROGRESS seconds=30 snapshots=452 failures=[]
SOLO_PROGRESS seconds=60 snapshots=897 failures=[]
SOLO_PROGRESS seconds=90 snapshots=1343 failures=[]
SOLO_PROGRESS seconds=120 snapshots=1788 failures=[]
SOLO_PROGRESS seconds=150 snapshots=2235 failures=[]
SOLO_PROGRESS seconds=180 snapshots=2685 failures=[]
SOLO_PROGRESS seconds=210 snapshots=3130 failures=[]
SOLO_PROGRESS seconds=240 snapshots=3574 failures=[]
SOLO_PROGRESS seconds=270 snapshots=4020 failures=[]
CLIENT_CONNECTED peer=357329371
SOLO_TEST seconds=303.8 snapshots=4517 coverage={ "forward": true, "reverse": true, "steer": true, "aim": true } stale=true reconnect=true failures=[]

Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

TERRACE_V02_READY udp=2456 max_clients=8 physics_fps=30
JOIN peer=789438376 slot=0 clients=1
LEFT peer=789438376 clients=0
JOIN peer=357329371 slot=0 clients=1
LEFT peer=357329371 clients=0
```

## Two-client output

```text
Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

BEGIN status=Connecting to 127.0.0.1:2456 ... dedicated=false
CLIENT_CONNECTED peer=1255939969
LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=7 failures=[]

Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

BEGIN status=Connecting to 127.0.0.1:2456 ... dedicated=false
CLIENT_CONNECTED peer=1403666364
LOCAL_TEST moved=true ack=true two=true remote=true aim=true ping=7 failures=[]

Godot Engine v4.7.2.stable.official.ed1daf0bf - https://godotengine.org

TERRACE_V02_READY udp=2456 max_clients=8 physics_fps=30
JOIN peer=1255939969 slot=0 clients=1
JOIN peer=1403666364 slot=1 clients=2
ROUND_START clients=2
LEFT peer=1255939969 clients=1
LEFT peer=1403666364 clients=0
```

## Limits and next issue

The tests use server snapshots and headless visual-node properties, not rendered
frames. They do not establish that the user's camera tremble is resolved. Visible
camera/remote movement checks and physical Android multitouch remain pending.
ADB was not found on PATH; no Android hardware results or performance benchmark
are claimed. Combat lifecycle and network impairment coverage remain later work.
Next issue: TANK-004 physical Android input verification, plus the visible local
camera check before declaring the v0.2.1 stabilization exit gate complete.
