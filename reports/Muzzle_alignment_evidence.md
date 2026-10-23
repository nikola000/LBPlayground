# Moving-shot muzzle alignment - 2026-10-23

Issue branch: fix/muzzle-alignment. Baseline: 2b929f6 (game code 957c36f).
User clarified that the apparent mobile lag was a shell appearing detached from
the cannon while moving, rather than confirmed skipped rendering frames.

## Reproduction and fix

The server emits shells at its authoritative tank pose with a 1.34-unit spawn
offset. The client's tank is smoothed, and shell visuals previously first appeared
at their latest received position. In a controlled moving fixture, tank pose
lagged by 0.6 units and the first shell update was another simulation step along
its trajectory: visible initial distance to the rendered barrel tip was
0.84005957841873 units before this fix. Tests/shell_origin_checks.gd intentionally
failed on baseline; tests/shell-origin-before.log preserves the result.

New shell snapshots append owner and simulation age. Shoot effect RPCs include
the owner. Fresh shells (age <=0.20 seconds) with a live known shooter begin at
the rendered turret's barrel cap pose, then use a 0.10-second smooth transition
to authoritative positions. Flash height/position use the same rendered muzzle.
Older projectiles, dead/unknown owners or legacy entries use received positions.
Cosmetic launch data is removed on shell removal and connection reset.

No local hit claims, speculative fire or score changes. Server shell origin,
velocity 24, swept collisions, cooldown 0.65, HP/damage and match rules unchanged.
ENet UDP 2456 and 30/20/15 Hz physics/input/snapshot rates preserved.
The short visual transition can curve toward the authoritative path during turns;
it is not lag compensation or a fix for intermittent snapshot delivery gaps.

Changed: scripts/main.gd, tests/shell_origin_checks.gd, README.md, CHANGELOG.md,
and this evidence report. RPC payloads/metadata require matching restarted
clients/server for the full fix; no VPS files were changed.

## Automated results

- Godot 4.7.2 parser check passed: tests/shell-origin-parser.log.
- Ten focused assertions passed; initial muzzle gap now 0.0. Covered first
  visible frame, convergence, rotated independent turret, old and unknown-owner
  shells, removal and disconnect cleanup: tests/shell-origin-after.log.
- 17 structural checks passed.
- Existing UDP 2456 user server was initially left running. Regression tests
  used build/muzzle-alignment/source, an isolated copy with PORT=2457 only.
  Actual source/release remain UDP 2456. Headless import passed.
- 38 controlled combat rules passed, build/muzzle-alignment/combat-rules.log.
- Solo 19.8 seconds, 296 snapshots, all maneuvers, stale-input stop/reconnect,
  failures=[]. Two clients moved/ack/two/remote/aim true, ping 6/7 ms, failures=[].
- One complete controlled ENet duel: 15 hits, four respawns, agreeing client/server
  HP/score/result, reconnect; 25.984 seconds, all three exits 0, no unexpected
  errors/warnings. This was a targeted network regression, not another ten-duel
  acceptance run. JSON/logs under build/muzzle-alignment/source/tests/ and
  build/muzzle-alignment/source/build/combat-tests/20261023T100901156596Z/.

## Android and manual results

Frozen source build/muzzle-alignment/release-source matches actual main.gd bytes,
with UDP 2456. Copied user preset was versioned only inside the frozen source:
Android code 5, name 0.3.1-muzzle-fix, same package/signing settings. Actual user
export_presets.cfg/project.godot and pre-existing UID deletions are preserved.
APK: build/android/LBTanks-muzzle-fix.apk; export/sign/verification exited 0.
Existing nonfatal missing-project-icon diagnostic uses template icons.
Export log: build/muzzle-alignment/android-export.log.

The IP:port ADB transport disappeared on the first install attempt. The existing
mDNS transport remained connected; retry installed successfully, version verified
with dumpsys package. User restarted the local source server, then the updated
app rejoined 192.168.137.1:2456 in solo practice (peer 1588639024).

Physical Xiaomi lisa/2109119DG: injected W+Space, S+Space and D+Space for 1.6 s
per phase. HUD confirmed accepted axes (1/0, -1/0 and 0/1), visible movement and
shells, FPS 89-90, current frame 11.1 ms, ping 11 ms. Screenshots:
tests/android-muzzle-forward.png, -reverse.png, -turn.png. Runtime capture
 tests/android-muzzle-runtime.log had no script/invalid-call/RPC diagnostics.
This key-injection run is distinct from manual touch acceptance.

User then manually moved/turned with the left stick while holding FIRE and
answered: "Yes, looks correct now" to the muzzle-alignment acceptance question.
That confirms the requested physical touch visual check. It is not a new
long-duration or internet/VPS combat acceptance. The session HUD still had a
256 ms lifetime maximum snapshot gap; this fix does not resolve that separate
intermittent timing issue. Phone left updated and connected to local practice.

APK SHA256: 5cdd48071864a5f9cc33fcea7ffbfa3bf68cc4883c5704008aed099d62963ab2
Main source SHA256: 8eeaf490300e1fd36df682bdb41c8dacb0c5a0146e54be76d4cfe79ac7ea9777
