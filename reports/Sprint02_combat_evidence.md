# Sprint 02 core combat verification - 2026-10-22

## Result and scope

PASS: 38 controlled server-rule checks and ten real-time controlled 1v1 ENet
duels. The network suite completed in 256.372 seconds, with 150 damaging hits,
40 mid-match respawns, nine two-person rematches and a final disconnect/rejoin.
All three processes exited 0 with no unexpected script/runtime warnings/errors.

This verifies the existing production rules; no gameplay code was changed and
no new APK/server deployment was performed. Game script baseline: c1b8267.
Working game script SHA256: c0690315c5d806cab33b5f0d4871e299e78ac7b3698988c9349a949be2e2bf83.
Git diff against the baseline is empty for main.gd, virtual_stick.gd and main.tscn.
The working file uses Windows line endings, so its raw SHA differs from a Git
blob with normalized LF; that is not a gameplay source difference.

v0.3 remains in verification. These are controlled stationary duels in a clear
lane, not ten physical Android free-play matches or an internet endurance test.
The prior join fix has provisional user acceptance. Existing network jitter and
release stdout observability issues remain open.

## What changed

- tests/combat_rules.gd: controlled authoritative-state tests that advance real
  game simulation methods and exercise projectiles/collisions/timers.
- tests/combat_server_fixture.gd and combat_server.gd: dedicated test server using
  production combat and RPCs. The fixture alone moves both spawn points to a
  clear firing lane, alternates the shooter, checks damage/timing/result state,
  compares client audits and validates rematch/rejoin.
- tests/combat_client.gd: real clients send normal sequenced input RPCs, observe
  snapshots, audit scores/health, vote with staggered timing and rejoin.
- tests/combat_probe.gd: separate test-only reliable metadata/audit RPC node.
  Reports are compared with server state; no client hit/position authority is added.
- tools/test_combat.py: sequential isolated runs, bounded startup/test duration,
  process cleanup, per-run logs/results, exit/error checks and local CPU/memory samples.
- SPRINT_02.md and ROADMAP.md: current verification scope, acceptance and follow-up.
- README.md and CHANGELOG.md: reproduction and status; removed the inaccurate
  "acceleration-style" wording. Existing movement applies throttle immediately;
  no acceleration mechanic or other gameplay feature was introduced.

Tests remain under the existing tests/.gdignore and generated evidence under
build/.gdignore. User export presets, project.godot import setting, existing
unrelated UID deletions and other projects/processes were preserved.

## Controlled rules: PASS, 38 checks

Actual production simulation methods verified:

- Held FIRE repeats at the 0.65-second cooldown rounded to a 30 Hz step.
  Observed simulation shot times: 0.033333, 0.700000, 1.366667, 2.033333, 2.700000 s.
- Shell speed 24 units/s (0.8 per 30 Hz step), lifetime expiry and arena impact.
- 100 -> 66 -> 32 -> 0 HP; one kill/death award; 2.5-second simulated respawn;
  score retention; 100 HP and 1.5-second respawn protection.
- Shield prevents projectile damage and then expires.
- Cover blocks shells; a long 0.3-second projectile step does not tunnel through it.
- Cover, arena boundary and living-tank collision block movement; reversing and
  independent turret yaw work in the controlled state.
- Fifth kill ends the match with the correct winner; movement/projectiles stop.
- Highest-score time-limit result and tied-score draw.
- Stale input clears movement, steering and held fire.

Timer-boundary tests advance 9,001 fixed simulation ticks per case. They did
not wait five real minutes per timer case. Direct fixture state setup/internal
method calls are used in this suite; real RPC combat is covered separately below.

## Ten real network duels: PASS

Server and both clients are separate Godot processes using loopback ENet UDP
2456. Only the server fixture sets controlled initial positions. Damage/HP,
projectile motion, respawn, shield, scoring and timers use production code.
Clients send throttle/steer/aim/fire/sequence intents through submit_input.

- Rounds 1-5: normal intent timing.
- Rounds 6-10: 10% of generated intents discarded; surviving intents queued with
  40-120 ms delay before the actual RPC. This is application-level input loss
  and jitter, not OS-level UDP packet shaping or induced snapshot loss.
- Winners alternate between slot 0 and slot 1; every result is a five-kill win.
- Both clients report their HP/kills/deaths/slot views and winner through the
  test-only audit node. The server compares these against its own state.
- Every rematch waits through a one-vote state and starts only after both votes.
- After round ten, one player disconnects and reconnects with a new peer ID.
  Both clients observe active two-player state and matching reset scores; new
  input is acknowledged on the server.
- Both clients observed 100, 66, 32 and 0 HP, replicated projectiles, shield state
  and audio-player creation from reliable combat-event handling. This confirms
  event handling, not subjective audio quality or rendered Android visuals.
- Client summaries: 5,056/5,060 generated intents and 252/251 deliberately
  discarded intents respectively; all client failures=[].

Simulation respawn intervals: 2,500.0 ms in all 40 samples.
Measured wall-clock respawn range: 2,408-2,500 ms, median 2,450 ms.
Measured wall-clock shot intervals: 642-700 ms, median 667 ms.
Wall time and simulation time are recorded separately. Engine scheduling and
catch-up can change wall-clock intervals; tests enforce the stated game-clock
rules and disclose wall-clock measurements rather than claiming exact real-time
minimum intervals under all host loads.

## Local resources

18 samples of the actual Windows headless Godot test-server process:

- Working set: 116.42-116.48 MiB; sampled peak working set 122.79 MiB.
- Average CPU time / elapsed wall time: 3.89% of one core.

These are local Windows development-engine measurements, not a Linux export or
the VPS benchmark. Other editors/games were left running. No production VPS
process was measured, stopped or changed in this task.

## Final regression checks

- Godot main-script parser: PASS.
- Supplemental structural checks: 17 PASS.
- Short solo movement: PASS, 19.8 seconds, 297 snapshots; forward/reverse,
  steering, aim, stale-input timeout and reconnect; failures=[].
- Two local moving clients: both PASS, local and remote movement/aim, input
  acknowledgements, release and two-player match state; ping 7 ms on both.

## Failed diagnostics, retained separately

The first 600-second run failed acceptance and completed only six result phases;
its first five normal matches had matching scores, but the delayed-input phase
was invalid and the suite timed out. It is not counted toward the passing ten.
Instrumentation showed normal mouse-aim/neutral packets still arriving alongside
the custom delayed sender at roughly twice the intended rate. Disabling physics
processing during SceneTree _initialize was too early: startup enabled the normal
callback afterward. Moving that disable into the deferred connection step and
asserting it remains disabled fixed the competing senders.

An initial strict wall-time respawn threshold also failed. Later instrumentation
measured 2,500 ms simulation time, so the harness now validates simulation time
and records wall time separately; no production timer change was justified.
The exact cause of each earlier wall-clock deviation was not established.

The first reconnect diagnostic reused its expired startup deadline while waiting
to reconnect; resetting that deadline fixed the harness failure. A previously
terminated server left a diagnostic client waiting for ENet timeout and writing
to a reused log, producing contaminated output. Only our test processes were
closed and final runs now use unique output directories. The final acceptance
above uses the clean isolated run, not the earlier contaminated single-match output.

Prior artifacts use tests/combat-first-failed-*, combat-sender-failed-* and
combat-rejoin-failed-* prefixes. They are diagnostic evidence, not passing results.

## Reproduce and locate evidence

```powershell
$godotExe = 'C:/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godotExe --headless --path . --script res://tests/combat_rules.gd --log-file D:/LB/LBPlayground/tests/combat-rules.log -- --server
python tools/test_combat.py
& $godotExe --headless --path . --check-only --script res://scripts/main.gd --log-file D:/LB/LBPlayground/tests/combat-main-parser.log
python tools/check_project.py
python tools/test_solo.py --seconds 16
python tools/test_local.py
```

Run sequentially with UDP 2456 free. The harness never connects to the VPS.
A short diagnostic is python tools/test_combat.py --matches=1 --impaired-all.

Final isolated combat evidence:
build/combat-tests/20261022T145850622132Z/result.json
and server-result.json, server-engine.log, client1-engine.log, client2-engine.log
in the same directory. Latest summary: tests/combat-network-result.json.
Controlled rules: tests/combat-rules.log. Movement: tests/solo-result.json and
client1.log/client2.log. Generated logs/results are intentionally not committed.

## Remaining work and next issue

Existing combat_event RPCs reliably carry shoot/impact/death-position effects.
Health, score, round lifecycle, timer and votes remain in ordered unreliable
snapshots. This suite verifies convergence and unanimous restart with delayed
inputs; it does not prove preservation of short-lived state during snapshot loss.
Next issue: TANK-006, reliable match/score lifecycle events with testable delivery
and duplicate handling. Keep the current input/authority/UDP rules intact.

No physical Android test, internet match, artificial snapshot loss, end-to-end
input-feel test under impairment, true transport packet shaping, extended stress
or capacity test was performed here. Input silence is covered by the existing
solo regression, not a measured burst-loss moving duel. Full v0.3 signoff and
release remain open. No production combat bug was reproduced by the final suites.
