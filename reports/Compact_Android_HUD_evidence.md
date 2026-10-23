# Compact Android HUD evidence - 2026-10-23

Scope: user continued the proposed HUD cleanup after explicitly deferring network-gap investigation. Branch: ui/compact-android-hud, based on 756c24a.

## Changes

- scripts/main.gd: separate compact health/match/connection panel from timer and two-column scores (kills/5, D = deaths).
- Add a health bar with low-health color, shield text and authoritative respawn countdown. Solo timer says TIMER PAUSED; finished rounds do not promise a pending respawn.
- Keep ping and player count visible; hide detailed diagnostics initially, with DEBUG / HIDE DEBUG button at top right.
- Preserve input/ack, server axes, snapshot age/gaps, frame timing, round and reliable-state counters inside the toggle panel. Skip formatting detailed diagnostics while hidden; measurement counters still run.
- Noninteractive panels and labels ignore pointer events. Touch-stick and FIRE positions, finger ownership and movement behavior are unchanged.
- Server logic, RPCs, authoritative combat and production ENet UDP 2456 / 30-20-15 Hz rates unchanged.
- Preserve existing user edits in project.godot, untracked export_presets.cfg and deleted test UID files.

## Local verification

Godot 4.7.2 stable, Compatibility renderer. Artifacts under build/hud-check/.

- Source parser: --headless --path . --check-only --script res://scripts/main.gd. PASS, no parser warnings/errors (final-parser.log).
- Isolated editor/import: PASS (import.log). Test source differs from production only in PORT=2457, avoiding the user's existing UDP 2456 server.
- tools/test_solo.py --seconds 16 --godot <full engine exe>: PASS, 19.8 seconds, 295 snapshots, forward/reverse/steer/aim, stale-input reset and reconnect; failures=[].
- tools/test_local.py <full engine exe>: PASS, both clients moved/ack/two/remote/aim=true, both ping 7 ms, failures=[].
- tools/test_combat.py --matches 1 --godot <full engine exe>: PASS, 26.0 seconds, 15 hits, 4 respawns, rejoin; both clients observe HP [100,66,32,0], shields, shots and result HUD. No unexpected errors. Run source/build/combat-tests/20261023T104438608573Z/.
- Rendered fixture (source/tests/hud_visual.gd) inspected screenshots for eight-player layout, open/closed diagnostics, respawn and result. Final fixture rerun after timer/respawn wording fixes. Synthetic state fixture, not eight real peers.
- Solo/two-client movement preceded the final timer/respawn wording adjustment; final parser, rendered fixture and one combat match used final source.

## Physical Android smoke test

- Xiaomi 2109119DG, Android 14, 2400x1080 with landscape letterboxing.
- Frozen release-source copy uses real UDP 2456 and versionCode 6 / versionName 0.3.2-hud, package org.lbplayground.lbtanks.test. Root export preset is preserved.
- Export/signature verification PASS, exit 0. Existing exporter message about missing project icon remains; template icon used.
- Installed with adb install -r, opened successfully, selected Local/LAN and joined existing local server at 192.168.137.1:2456; peer 2099184782.
- Captured and inspected android-hud.png, android-debug.png, android-hidden.png: health, score and ping visible, diagnostics initially hidden, tap opens and closes panel.
- ADB-injected touch swipe on left stick visibly moved/turned tank; debug showed nonzero client axes and accepted server axes. Release screenshot shows both axes 0/0.
- Separate held FIRE touch produced visible shells. Phone HUD showed 90 FPS / 11.1 ms in sampled screenshots. No SCRIPT ERROR / Invalid call / RPC error in captured recent PID-filtered log (android-runtime.log).
- These are brief physical-device checks driven through ADB, not a new user-performed multitouch/endurance acceptance. Phone left connected to local solo with DEBUG hidden.

## Artifacts and limitations

APK: build/android/LBTanks-hud.apk
SHA256: 919194cd82a660ab72fc7ae0ff7eda93443e9354818387f67d0fe2468c66c9c6

Full manual Android/PC combat with this HUD, a second Android screen size and long touch-only play remain pending. Network gaps remain unresolved and deliberately deferred; no jitter investigation or claim of lag resolution. No VPS changes or deployment. Old deployed VPS and old PC executable still lack earlier protocol updates; use matching local source/server for this APK.

## User feedback follow-up

User reports the HUD looks fine and feels good. Recorded as visual/feel acceptance,
not proof of a new full-match or endurance session. Matching release artifacts
are now in [release candidate evidence](HUD_release_candidate_evidence.md).
