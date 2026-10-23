# UI text and ready-marker fix - 2026-10-23

User reported working local Android/PC play. Their supplied server log records
three five-kill results, rematches and reconnects, without error lines. This is
user-reported physical evidence, separate from automated headless tests.

The four UI strings in scripts/main.gd contained literal misencoded separators
(U+00C2 followed by U+00B7). Replaced all seven separators with ASCII pipes.
Menu subtitle, keyboard help, match heading and HP/score text are affected.
The game script now contains only ASCII characters.

Renamed the server startup marker to LBPLAYGROUND_READY. Updated README,
AGENTS.md and all five active Python startup checks. Historical reports and
frozen old release scripts/logs retain their original marker. The legacy service
and binary paths remain unchanged. No RPC, gameplay, rate or port changes.

Validation:
- Godot 4.7.2 --check-only --script res://scripts/main.gd passed;
  tests/ui-marker-parser.log.
- python tools/check_project.py: all 17 checks passed.
- Existing user server was listening on UDP 2456 and was left running.
- Smoke tests ran on a tracked-file copy in build/ui-marker-check/source with
  only its PORT constant changed to 2457. The production source remains 2456.
- Copy imported with headless Godot editor, then tools/test_solo.py --seconds 16
  and tools/test_local.py using the full Godot executable: both passed.
- Solo: 19.8 seconds, 290 snapshots, forward/reverse/steer/aim, stale-input stop
  and reconnect, failures=[]. Two clients: moved/ack/two/remote/aim true,
  ping 7/7 ms, failures=[]. Both server logs show LBPLAYGROUND_READY udp=2457.
- Logs: build/ui-marker-check/source/tests/solo-result.json and *-engine.log.
- git diff --check passed.

Android artifact: build/android/LBTanks-ui-fix.apk. Exported with the existing
LBTanks debug preset from the actual UDP 2456 source; export/sign/verification
finished successfully (exit 0). Package org.lbplayground.lbtanks.test, version
code 4, version name 0.3.0-tank006, unchanged user signing/preset settings.
Existing nonfatal missing-project-icon diagnostic remains; template icons used.
Export log: tests/ui-fix-export.log. Not installed or visually verified on phone.

APK SHA256: 63ab4f29c9eb47b5597bee48c862c7a5c44ff09835414d0b62fdbde38aa3035b

Restart the local source server to see the renamed marker. Install the new APK
to see corrected Android text; existing installed/exported builds retain old text.
VPS and user export/project settings were not changed by this fix. Pre-existing
project.godot edits and deleted test UID files are excluded from this commit.
