# TANK-006 reliable match state

Date: 2026-10-22. Issue branch: sprint02/reliable-match-state.
Baseline: fc7c4f0. Local source changes only; no VPS/ADB/build installation.

## Cause and implementation

At baseline, only combat effects and rematch requests were reliable. Health,
score, roster and match/vote state depended on periodic unreliable snapshots.
The result usually converged, but this did not prove delivery with missing snapshots.

scripts/main.gd now sends a full authoritative state baseline on reliable
channel 4 for joins/leaves, round start/end, damage/death/score, respawn and
accepted rematch votes. Frequent snapshots stay unreliable ordered on channel 2.
Both paths use one increasing server serial and the same client state application;
duplicate or older state cannot overwrite a newer result or rematch. Clients
replace authoritative scores rather than adding kills/deaths from event arrivals.
Existing reliable shoot/impact/explosion effects are unchanged.

Round IDs increment on actual round start. Rematch RPCs include the intended
round, reject stale rounds, and ignore a peer's duplicate vote. Two-player
agreement is still required. Disconnect/rejoin receives a reliable baseline;
connection reset clears client serial and reliable-update counters. Reliable
baselines skip transports already closing during a batch of disconnect signals.

UDP 2456, ENet authority and 30 Hz physics / 20 Hz intent / 15 Hz snapshots remain.
The debug HUD adds round, accepted state serial and reliable-update count.

## Changed files

- scripts/main.gd: reliable baselines, serial filtering, round-tagged votes, HUD.
- tests/lifecycle_ordering.gd: direct cross-channel ordering/duplicate/reset checks.
- tests/lifecycle_client_fixture.gd: test-only discard of all ordinary snapshots,
  duplicate and old-state replay while actual reliable RPCs arrive over ENet.
- tests/combat_client.gd: optional loss fixture, stale/duplicate rematch requests.
- tests/combat_server_fixture.gd: stale-vote assertion; record/check firing cadence
  against simulation time and retain wall-time measurements separately.
- tests/server_selection_checks.gd: add valid serials to synthetic state fixtures.
- tests/solo_client.gd: allow the initial periodic snapshot deadline to start at
  the reliable baseline/reconnect, while retaining the one-second stall check.
- tools/test_combat.py: --snapshot-loss option, existing isolated logs/cleanup.
- README.md, CHANGELOG.md, SPRINT_02.md, ROADMAP.md and this report: behavior,
  reproduction, evidence and acceptance status.

## Commands

Run sequentially with local UDP 2456 free, from D:/LB/LBPlayground:

```powershell
$godotExe = 'C:/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godotExe --headless --path . --editor --import --quit --log-file D:/LB/LBPlayground/tests/lifecycle-parser.log
& $godotExe --headless --path . --script res://tests/lifecycle_ordering.gd --log-file D:/LB/LBPlayground/tests/lifecycle-ordering.log
& $godotExe --headless --path . --script res://tests/server_selection_checks.gd --log-file D:/LB/LBPlayground/tests/lifecycle-selection.log
& $godotExe --headless --path . --script res://tests/combat_rules.gd --log-file D:/LB/LBPlayground/tests/lifecycle-combat-rules.log -- --server
python tools/check_project.py
python tools/test_combat.py --snapshot-loss
python tools/test_combat.py --matches=2 --simultaneous-leave
python tools/test_solo.py --seconds 16 --godot 'C:/Program Files/Godot/Godot_v4.7.2-stable_win64.exe'
python tools/test_local.py 'C:/Program Files/Godot/Godot_v4.7.2-stable_win64.exe'
```

## Diagnostic excluded from acceptance

build/combat-tests/20261022T155837745556Z completed two impaired-input duels,
30 hits, eight respawns and reconnect, with both score audits agreeing.
Lifecycle duplicate/stale checks passed, but the overall run failed the existing
wall-clock firing tolerance. No production cooldown change was made. The fixture
now checks simulation firing time (as it already did for respawn) and retains
wall intervals separately. This failed diagnostic remains preserved.

The next run, build/combat-tests/20261022T160319177559Z, completed all ten
matches, 150 hits and 40 respawns with agreeing scores and successful delivery
checks. It is also excluded from clean acceptance: simultaneous end-of-test
disconnects produced ENet channel 0 and channel 5 send errors. The lifecycle
broadcast attempted a send while another transport was already closing but its
scene disconnect callback had not yet run. The channel 5 backtrace identified
this lifecycle send; the channel 0 error
was engine-internal and had no GDScript backtrace. Reliable baselines now target
only ENet peers in STATE_CONNECTED. The harness also drains final reliable traffic
and normally staggers client shutdown; a separate simultaneous-leave run
exercises closure without the stagger. No errors were hidden or allowlisted.

The first post-fix solo regression flagged "snapshots stalled" on reconnect
before the first periodic snapshot had arrived (297 snapshots and all maneuvers
otherwise passed). Reliable roster state can now arrive first; the fixture's
old check subtracted a zero last_snapshot_ms from total engine uptime. The test
now starts the initial one-second snapshot deadline at the baseline/reconnect
and still checks ordinary snapshot age thereafter. The original result is saved
as tests/solo-lifecycle-first-failed-result.json. No production timing was changed.

## Results

Godot 4.7.2 import/parser, six ordering/reset assertions, server-selection/tank-pool
regression, 38 controlled combat rules and 17 structural checks passed.

Final ten-duel loss run: build/combat-tests/20261022T160906479537Z/result.json.
All three process exit codes are 0, harness_error is null, unexpected_errors is
empty. Production main.gd raw file SHA256:
230e0c63ee87d83c396d00048af753f31cef153b5bb78df0e0bcb28bc917b65a.

- Ten matches, 150 direct hits, 40 respawns, elapsed 256.631 seconds.
- Both clients agree with server HP/scores/winner in all 20 result audits.
- Nine unanimous rematches, first-vote wait, stale-round/duplicate vote checks,
  final disconnect/rejoin and new peer input acknowledgement all pass.
- First five duels have normal intents; last five drop 10% of generated intents
  with 40-120 ms queued delay. Both clients discard 100% of ordinary snapshots.
- Client 1: 3825 discarded snapshots, 210 duplicate and 209 older-state replays;
  client 2: 3833 discarded snapshots, 212 duplicate and 211 older-state replays.
  Both observe reliable results, one-vote state, new rounds, HP 100/66/32/0,
  shells/effects/shield and successful rejoin; failures=[] on both.
- 360 firing intervals: simulation 666.667 ms (30 Hz quantization above 650 ms
  cooldown); wall min/median/max 633/667/708 ms.
- 40 respawns: simulation 2500 ms each; wall min/median/max 2307/2450/2514 ms.
- Local headless Windows server working set 115.36-115.41 MiB, sampled peak
  123.11 MiB, about 3.69% of one core on average. This is a development-engine
  sample, not a VPS/Linux capacity claim.

Normal combat/simultaneous-disconnect run:
build/combat-tests/20261022T161431959151Z/result.json. Two normal duels,
30 hits, eight respawns, one unanimous rematch and final rejoin passed in
51.556 seconds. Both clients schedule closure with the same delay after final
reliable traffic; all three exit codes 0, no unexpected errors/warnings. The
result HUD is explicitly checked by both clients. Production main.gd SHA256
matches the ten-match loss run.

Final solo regression passed: 19.8 seconds including forward/reverse/steering/aim,
297 ordinary snapshots, stale-input stop and new-peer reconnect, failures=[].
Two-client movement regression passed: both moved/ack/two/remote/aim true,
ping 7/9 ms, failures=[]; no unexpected runtime errors/warnings. Evidence:
tests/solo-result.json, tests/solo-client-engine.log, tests/solo-server-engine.log,
tests/client1-engine.log, tests/client2-engine.log, tests/server-engine.log.

git diff --check passed. Existing user export settings, build artifacts and
pre-existing UID deletions were preserved and excluded from this issue commit.

## Remaining limitations

- These are controlled headless Windows loopback duels, not physical Android
  play or a VPS benchmark. Snapshot discarding and replay happen after real ENet
  delivery; no OS packet shaper, reliable-packet loss or internet latency was used.
- Ordinary movement/timer updates still need snapshots. Dropping them all proves
  critical-state delivery; it does not promise usable movement under total loss.
- Reliable baselines may be superseded by a newer authoritative snapshot; older
  events cannot roll state back. They are not a replay/history stream.
- RPC schema changed. New source clients and server must be built together;
  old deployed builds lack these RPCs and a friendly protocol-version handshake
  remains future work. No deployed game files changed.
- Physical combat, camera/readability and mobile-network jitter acceptance remain
  open before release/deployment. Existing VPS stdout logging issue is unchanged.
