# Occupied respawn and touch aim-to-fire - 2026-10-23

Branch fix/occupied-respawn, based on 665b57a. User reported tanks getting stuck when one respawns on another, and requested removing the mobile FIRE button in favor of firing while holding the aim stick.

## Cause and changes

- _respawn previously restored the fixed slot spawn without checking living tanks. The movement collision check then rejected all short steps out of the overlap.
- scripts/main.gd now checks the preferred spawn and then other existing spawn points against tanks, cover and arena bounds before reviving. Join and revival when a second player starts a round use the same check. If no point is safe, respawn remains dead and retries; no occupied position is forced. Explicit rematches retain distinct assigned spawns.
- Legacy overlapping tanks may move only toward increasing separation. Normal entry into another tank, cover and boundaries remains blocked. This does not push or teleport the other player.
- Respawn preserves score/sequence, 100 HP, 2.5s respawn timing and 1.5s protection; no visibility blinking.
- Remove FIRE button and its touch state. The right stick is labeled AIM + FIRE and moved toward the right edge to match the left stick's spacing.
- A finger owning the aim stick requests continuous fire using the existing 20 Hz input. Returning to its dead zone keeps firing at the last aim; lifting the owning finger, focus loss, hidden controls or disconnect stops the touch-fire request. Desktop mouse/Space unchanged.
- RPC schema, authoritative combat, ENet UDP 2456 and 30/20/15 Hz rates unchanged. Existing VPS is protocol compatible with the new touch client, but still lacks this spawn fix.

## Tests

All local network tests used a copied source with only PORT=2457, leaving the user's local UDP 2456 server untouched. Production/release retains 2456. Logs under build/respawn-fix/.

- Baseline reproduction: occupied respawn separation 0.0, exact overlapping pair separation 0.0 despite movement; regression fails before fix (before-corrected.log).
- Final 25 server spawn assertions PASS (spawn-final.log): free fallback, eight-tank setup with one free point, movement after respawn, exact/partial overlap escape, no deeper penetration, ordinary collision, join/dead revival, rematch and score/sequence/health/shield preservation. Exact overlap escapes to 3.1200 units after 12 ticks.
- The first new-test run after the implementation left a round-start assertion failing because its fixture never switched active_match off before joining. Corrected that setup, reran baseline and fixed version. Original diagnostic logs remain; not claimed as passes.
- Source Godot parser PASS, no warnings/errors (parser-final.log).
- Updated tests/input_checks.gd PASS: independent thumbs, foreign release, held aim at center, release outside, focus/disconnect reset and keyboard W.
- 38 combat-rule checks PASS on final source (combat-rules-final.log); cooldown remains 0.65 seconds plus tick rounding.
- 17 supplemental structural checks PASS.
- Solo PASS: 19.8s / 292 snapshots, forward/reverse/steer/aim, stale reset and reconnect; failures=[].
- Two clients PASS: moved/ack/two/remote/aim=true, ping 7/7ms, failures=[].
- Two actual loopback combat matches PASS: 51.534s, 30 hits, 8 respawns, unanimous rematch/rejoin, matching HP/score/results; all exits zero/no unexpected errors. Run source/build/combat-tests/20261023T115952551753Z/.

## Builds and physical Android

Matching test artifacts: build/respawn-fix/release/{windows/LBTanks.exe,android/LBTanks.apk,linux/terrace-tanks.x86_64,linux/terrace-tanks.pck}; SHA256/size in release/manifest.json. Frozen main.gd bytes equal current source. Root export_presets.cfg/project.godot and unrelated UID deletions preserved.

- Android 0.3.3-aimfire-spawn, code 7, same package/signing setup. Debug export signed/verified, exit 0. Known missing-project-icon exporter message remains, template icon used.
- Windows/Linux release exports complete. Exported Windows headless startup exit 0. New Linux pack not runtime-tested/deployed in this task.
- ADB initially disconnected, so the first install attempt failed before changing the phone. User re-enabled connectivity; rediscovered connected phone and install -r returned Success.
- Actual Xiaomi 2109119DG, Android 14: inspected new menu/HUD, no FIRE button, right AIM + FIRE stick visible. Joined existing VPS (two players were present), injected a four-second right-stick hold. Held screenshots show repeated shells, release screenshot 2.5 seconds later shows centered stick and no remaining shells. Recent PID-filtered log has no SCRIPT ERROR / Invalid call / RPC error. Phone left connected to existing VPS.
- This checks the new touch client against the previous compatible server; it does not verify safe respawn on the VPS. Spawn safety is covered locally by server regressions and normal multiplayer combat tests, not a new manual camped-spawn match on Android. Physical simultaneous two-thumb/endurance acceptance remains pending.

## Current deployment state

VPS remains on bf9134f from the previous authorized deployment. Updating only the PC executable or APK will not fix server respawn there; the tested server pack must be deployed. No new SSH key/access or VPS changes in this issue. Network-gap investigation remains deferred.

## Authorized deployment follow-up

After user explicitly requested deployment, 374ff78 was deployed to the VPS.
Isolated Linux startup, Internet PC clients and brief phone/PC control checks
passed. Temporary SSH authorization revoked. The standalone exported Linux
regression could not be run through the release template; local spawn checks
remain the deterministic evidence. [Deployment, limits and rollback](Respawn_VPS_deployment_evidence.md).
Earlier server-not-deployed statements describe the preceding local phase.
