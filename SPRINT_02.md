# Sprint 02 - LBTanks v0.3 core combat verification

Authorized by the user after provisional acceptance of the join fix.
Baseline: c1b8267, branch sprint02/core-combat.

Scope: verify existing combat before adding gameplay features. The prior local
stabilization acceptance and join-fix follow-up are in SPRINT_01.md. Remaining
network jitter and release stdout logging stay open; this is not a v0.3 release.

## Acceptance work

- [x] Inspect current server combat, RPCs, map collision and match state.
- [x] Controlled server rules: 38 checks passed (timers use simulated ticks).
- [x] Ten complete controlled 1v1 ENet matches with both clients audited.
- [x] Alternate winners, require two rematch votes and verify reconnect.
- [x] Inject delayed/dropped input; distinguish it from transport packet shaping.
- [x] Record local CPU/RAM and actual shot/respawn timing.
- [x] Audit current reliable-event coverage; snapshot-loss validation remains follow-up.
- [ ] Manual full-match feel/Android acceptance for any gameplay changes.

Initial network failures were traced to test-harness faults: the normal input
loop was enabled after early SceneTree initialization and competed with the
delayed sender; reconnect initially reused an expired startup deadline. An old
diagnostic process also contaminated a shared log. The final harness disables
the sender after startup, resets the reconnect deadline, gives each run its own
output directory, and checks all child exit codes. Prior failed evidence remains
preserved and is excluded from acceptance.

Respawn is checked against simulation time and wall time is recorded separately.
The diagnostic measured 2500 ms simulation time with variable wall-clock timing;
no production combat change was justified by the initial strict wall-time check.

## Reproduce

Run sequentially with UDP 2456 free. No VPS connection or deployment is involved.

```powershell
$godotExe = 'C:/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godotExe --headless --path . --script res://tests/combat_rules.gd --log-file D:/LB/LBPlayground/tests/combat-rules.log -- --server
python tools/test_combat.py
```

The network fixture owns its controlled spawn positions. Clients only send
normal input intents. Test-only audit RPCs are in a separate CombatProbe node
and are excluded from exported games by tests/.gdignore. Five matches use
normal intent timing, five use 10% application-level intent drops and 40-120ms
queued delay. These are not ten free-play matches on physical Android devices.

## Critical-event audit at baseline c1b8267

Existing shoot/impact/death-position combat_event RPCs are reliable. Health,
score, round start/end, timer and vote state are currently in ordered unreliable
snapshots. The result persists until rematch agreement, and controlled tests
audit convergence, but this does not prove every short-lived event survives
snapshot loss. Rich reliable lifecycle/score events remain a follow-up issue.
No physics/input/RPC rate changes or prediction were introduced.

## Original automated pass (fc7c4f0)

Ten controlled loopback duels passed in 256.372 seconds: 150 hits, 40 respawns,
all client/server HP and score views agree, nine unanimous rematches and final
rejoin pass. Last five matches include delayed/dropped intents. No unexpected
runtime errors/warnings; all processes exit 0. Existing solo/movement checks pass.

That verification commit changed no production game code and needed no deployment.
The following TANK-006 issue changes network-state delivery. v0.3 signoff stays
open for physical/manual combat acceptance.
See [full evidence and failed-diagnostic accounting](reports/Sprint02_combat_evidence.md).

## TANK-006 implementation (local delivery pass)

Issue branch: sprint02/reliable-match-state, based on fc7c4f0.
Reliable authoritative baselines cover health/death/score, respawn, roster,
round start/result and rematch votes. Shared state serials reject older snapshots
and duplicate baselines. Round-tagged votes cannot leak into a later result.
Normal movement snapshots remain unreliable and the network rates are unchanged.

Ten loopback duels with every ordinary snapshot discarded passed: 150 hits,
40 respawns, agreeing scores/results, nine unanimous rematches and rejoin.
Duplicate/older state and stale-round votes are covered.
Two normal duels with simultaneous client closure, result-HUD checks and the
final solo/two-client movement regressions also passed without runtime warnings.
Validation and limitations are recorded in
[the TANK-006 evidence](reports/TANK006_reliable_state_evidence.md).
Matching new Android/PC/server exports and physical/manual combat acceptance
remain pending. The deployed join-fix release is unchanged.
