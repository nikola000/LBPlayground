# HUD / reliable-state / muzzle deployment - 2026-10-23

User reported the requested matching Windows/Android local match/rematch test was okay, then explicitly authorized deployment with "go ahead". This is user-reported local acceptance, not a new independently instrumented full match. Game revision bf9134f; matching artifacts prepared before authorization.

## Changes on VPS

- Updated 87.106.165.69, terrace-tanks.service, /opt/terrace-tanks/terrace-tanks.x86_64 and terrace-tanks.pck only; preserved authoritative ENet UDP 2456.
- The Linux engine binary is byte-identical to the existing template; copied it into staging and reverified rather than transferring 73 MB unnecessarily. The new pack contains reliable lifecycle state, moving-shot muzzle alignment and compact HUD source.
- Service config, firewall, PM2 and Nginx unchanged. Four existing Node app PIDs 1359778/1359779/1359780/1359781 remained present across the update. Nginx was already failed before deployment and remains untouched.
- Start: 2026-10-23 11:18:31 UTC / 13:18:31 Europe/Belgrade.
- Backup: /opt/terrace-tanks/backup-hud-20261023T111831Z, both prior files preserved before switching.
- Final service active/running, PID 1430313 owns UDP 2456, NRestarts=0, MemoryCurrent=30,015,488 bytes. Short sample, not capacity/endurance validation.
- Live ELF SHA256: d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63.
- Live pack SHA256: df24eadae248bbaab6cf3e2ed659150a70cdf607dafb8c444684f58b01c4d8c7.

## Verification

1. All manifest artifact sizes/hashes matched before connection. Host ED25519 fingerprint matched the previously user-verified SHA256:01mvSW7Ypr/SzlELDadf8gPC5Ei1hI0F2FXISV6y6m8. Strict verification and release-scoped known_hosts used.
2. Actual Linux engine/pack launched for three seconds in an isolated network namespace before changing the live service; PID 1430296 owned UDP 2456 there. Process then terminated cleanly by the probe. Probe runs as root and emitted the known superuser warning; production uses the existing service configuration. No startup marker was emitted, consistent with the previously recorded release logging limitation.
3. Startup checks after replacement verified service/socket ownership and live file hashes. Automatic rollback was prepared for install/start/readiness failure; not needed.
4. Two matching PC source clients against 87.106.165.69: both moved/ack/two/remote/aim=true, ping 34 ms each, failures=[], exit 0. This uses the full Godot engine and matching source, not the exported Windows executable. Exported Windows startup and user-reported local full-match tests are recorded separately.
5. Initial test fixture failed parsing before either client connected: its UTF-8 BOM was decoded using the Windows default encoding while preparing the temporary copy. Corrected the test copy with explicit utf-8-sig; production source/server unchanged. First-failed logs/result retained separately and excluded from acceptance.
6. Physical Xiaomi 2109119DG / Android 14 running the already-installed 0.3.2-hud APK joined ONLINE (VPS); peer 1908563256. Inspected connection, moving/released and FIRE screenshots. Two-player battle state appeared when PC peer joined; separate movement and FIRE touches produced movement/shells.
7. Concurrent PC peer 1577342475 observed phone remote movement, authoritative movement/ack, two players and aim; ping 33 ms, failures=[], exit 0. Recent PID-filtered Android log had no SCRIPT ERROR / Invalid call / RPC error. These are brief ADB-driven physical checks, not simultaneous manual multitouch or full Internet combat acceptance.
8. Final phone diagnostic screenshot: ping 45 ms, sent 1524/ack 1523, both client/server movement axes 0/0, snapshot age 33 ms, three reliable updates, 90 FPS / 11.1 ms. Lifetime max snapshot gap 388 ms and max handler work 5.84 ms remain observations, not a diagnosis; the user explicitly deferred network-gap investigation.
9. Removed exactly the new temporary deployment authorization, preserved other authorized-key lines, verified a fresh login with that key is denied (exit 255), then deleted the temporary private/public key files locally.

## Client files

Matching Windows executable: build/releases/bf9134f-hud/windows/LBTanks.exe.
Matching Android: build/releases/bf9134f-hud/android/LBTanks.apk, 0.3.2-hud, code 6 (already installed).
Choose ONLINE (VPS) or connect to 87.106.165.69:2456. Avoid the older build/PC executable and old APKs, which lack protocol updates.

## Rollback using VPS root console

```sh
systemctl stop terrace-tanks.service
cp -a /opt/terrace-tanks/backup-hud-20261023T111831Z/terrace-tanks.x86_64 /opt/terrace-tanks/terrace-tanks.x86_64
cp -a /opt/terrace-tanks/backup-hud-20261023T111831Z/terrace-tanks.pck /opt/terrace-tanks/terrace-tanks.pck
systemctl start terrace-tanks.service
systemctl is-active terrace-tanks.service
ss -lunp 'sport = :2456'
```

Rollback restores the older join-fix protocol, so use matching older clients if performed. New automated SSH access is no longer available after temporary-key revocation; console/existing administrator access is required.

## Evidence and remaining issues

Local artifacts/logs under build/releases/bf9134f-hud/: deployment.log, final-health-and-key-removal.log, key-revocation-check.log, deployment-result.json, wan-result.json, android-wan-result.json and logs/android-wan-*.png. Remote staging evidence stays under /opt/terrace-tanks/staging-bf9134f-hud/.

Long Internet matches, score/result/rematch acceptance over Internet, multiple-device/capacity testing and release stdout observability remain open. Network-gap work stays deferred. No claim that all lag is resolved. Earlier release-preparation notes describing an unchanged VPS or untested Linux runtime are historical; this report records the actual update and isolated Linux launch.
