# Matching HUD release candidate - 2026-10-23

Prepared locally after the user accepted HUD appearance ("it looks fine") and feel ("feels good"), then requested continuation. These comments do not independently confirm a full physical Android/PC combat session.

Game revision: bf9134f. Work branch: release/hud-local-candidate.

## Artifacts

All artifacts are in build/releases/bf9134f-hud/:

- windows/LBTanks.exe: Windows x86_64 release, embedded pack; console wrapper alongside it.
- LBTanks-Windows-bf9134f.zip: executable, wrapper and local-test README.
- android/LBTanks.apk: existing signed Android debug/test build, 0.3.2-hud, code 6, org.lbplayground.lbtanks.test. This is a local test candidate, not a store release.
- linux/terrace-tanks.x86_64 and linux/terrace-tanks.pck: Linux x86_64 dedicated-server release, preserving service filenames.
- source/: frozen source used for Windows/Linux export; runtime main.gd is byte-identical to current project and installed APK source. Preserved user project.godot working-tree export settings are included; no root project/export-preset edits were made. Frozen documentation predates HUD evidence and is not release acceptance evidence.
- source-hashes.json: frozen pre-import source fingerprints.
- manifest.json: platform versions, startup results and SHA256/size for artifacts.
- logs/: imports, exports and Windows startup logs.

Production protocol/rates unchanged: authoritative ENet UDP 2456, physics 30 Hz, input 20 Hz, snapshots 15 Hz.

## New verification in this task

- Source identity: new Windows/Linux main.gd bytes equal current bf9134f main.gd and the source of installed Android code 6.
- Godot import completed successfully.
- Windows and Linux release exports completed; no engine errors in their export logs.
- Exported Windows --headless --quit-after 30: exit 0, no runtime errors in engine log.
- Exported Windows --quit-after 90: exit 0, Compatibility OpenGL 3.3 / NVIDIA GTX 960M, no runtime errors in engine log. This is a brief rendered startup check, not gameplay acceptance.
- Android APK matches the previously installed/tested HUD APK: SHA256 919194cd82a660ab72fc7ae0ff7eda93443e9354818387f67d0fe2468c66c9c6. No reinstall needed.
- Linux executable header is ELF64 / x86_64; external pack has GDPC header. Linux runtime NOT tested: local wsl --list returned usage/exit 1; no usable local Linux runtime established. Nothing installed to change that.
- No new multiplayer test run in this packaging-only task. Existing parser, solo, two-client and one-match combat results are in [HUD evidence](Compact_Android_HUD_evidence.md).

## Next local acceptance

1. Keep the existing matching local Godot server running on UDP 2456.
2. Run build/releases/bf9134f-hud/windows/LBTanks.exe; choose LOCAL / LAN and CONNECT TO SERVER (127.0.0.1).
3. Phone uses installed 0.3.2-hud and the PC LAN/hotspot IP, typically 192.168.137.1. Both clients must show two players and battle state.
4. Play one full match; compare health/score/result on both clients, then vote rematch from both.
5. Check leave/rejoin. Report failures before deployment.

Use this Windows build instead of older build/PC/LBPlayground.exe. Its default online address remains 87.106.165.69, so deliberately select LOCAL / LAN for this test. The deployed VPS is still the older join-fix version and lacks subsequent protocol changes.

## Remaining gates

Full exported-Windows/Android manual combat acceptance, Linux runtime launch, Internet/endurance/capacity testing and release logging remain open. User-deferred network-gap investigation stays unresolved. No VPS access, upload, service restart, SSH-key changes or deployment occurred. Any deployment still requires explicit authorization and matching-build/backup verification.

## Artifact checksums

- windows/LBTanks.console.exe: 2ff60852e7a9d7a4e02279f29f123782c4678b5948f744b7b822d670118599c1 (50176 bytes)
- windows/LBTanks.exe: 194ef8691fa1f57b8336b866972c67945aa36ca854fef425b6c8d549229f499c (109183920 bytes)
- android/LBTanks.apk: 919194cd82a660ab72fc7ae0ff7eda93443e9354818387f67d0fe2468c66c9c6 (57603517 bytes)
- linux/terrace-tanks.pck: df24eadae248bbaab6cf3e2ed659150a70cdf607dafb8c444684f58b01c4d8c7 (56272 bytes)
- linux/terrace-tanks.x86_64: d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63 (73519416 bytes)
- windows/README.txt: 1bae66090082a76a56e04f9e5efc29bef5a13c8cd5a64b8bffc49ba5a3518213 (423 bytes)
- LBTanks-Windows-bf9134f.zip: 5c0b604f6d6f64166b1f67740280158d11667eb493c3537a394c6ab4a3ae7f7c (38092342 bytes)

## Authorized deployment follow-up

User reported the requested local Windows/Android full match/rematch check was
okay, then authorized deployment. The matching release is now live. Linux
isolated startup, two Internet PC clients and phone/PC smoke passed.
See [deployment evidence and rollback](HUD_VPS_deployment_evidence.md).
Earlier no-deployment/Linux-not-tested statements above describe preparation.
