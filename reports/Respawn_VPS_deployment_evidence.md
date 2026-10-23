# Respawn fix deployment - 2026-10-23

Explicitly authorized by user: "deploy". Game source 374ff78, Android 0.3.3-aimfire-spawn/code 7. Prior local/physical evidence: [spawn and aim-to-fire](Respawn_and_aim_fire_evidence.md).

## Live state

- Host 87.106.165.69, authoritative ENet UDP 2456, terrace-tanks.service and existing /opt/terrace-tanks paths preserved.
- Started 2026-10-23 12:09:31 UTC / 14:09:31 Europe/Belgrade.
- Live PID 1430828 owns UDP 2456; active/running, NRestarts=0, MemoryCurrent=30,068,736 bytes at final sample. This is short deployment observation, not endurance/capacity validation.
- New pack SHA256 018b8ee3003fe45e7911c051cb8e8e89ea7c55f0a879b3d585b9f60d83987f7d.
- Engine ELF SHA256 d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63, identical to previous template. Reused verified engine in staging; uploaded the new pack and deployment script.
- Backup of both prior files: /opt/terrace-tanks/backup-respawn-20261023T120931Z. Rollback restores the previous HUD/reliable-state/muzzle version bf9134f.
- Only tank server files/service were updated. Service configuration, firewall, Nginx and PM2 unchanged. Four other app PIDs 1359778/1359779/1359780/1359781 still present. Nginx's pre-existing failed state remains untouched.

## Verification

- All local artifacts matched manifest size/SHA256; frozen source matched tested main.gd.
- Strict pinned ED25519 host verification matched the previously user-verified fingerprint SHA256:01mvSW7Ypr/SzlELDadf8gPC5Ei1hI0F2FXISV6y6m8.
- Before replacing the live service, the real staged Linux engine/pack bound UDP 2456 in a separate network namespace (probe PID 1430810), then was terminated by the probe. Known root/superuser warning was in this isolated probe only.
- Deployment verified live service/socket ownership and exact hashes. Automatic rollback on installation/startup/readiness failure was prepared; not needed.
- Two matching source PC Internet clients passed moved/ack/two/remote/aim, both ping 34ms, failures=[], exit 0. The external fixture changes only server address and allows at least two players so unrelated public peers do not invalidate it. Uses full Godot, not the exported Windows executable; exported startup was checked in the previous local task.
- Physical Xiaomi 2109119DG / Android 14, already-installed code 7, reconnected after server restart. Inspected connected, moving/released, aim-fire-held and aim-released screenshots. Two-player match state shown during PC join; holding right AIM + FIRE produced shells and releasing stopped them (observed after 2.5s). No FIRE button.
- Concurrent PC peer 859430429 observed authoritative movement, ack, two players, remote phone movement and turret aim; ping 50ms, failures=[], exit 0. Recent Android PID-filtered log has no SCRIPT ERROR / Invalid call / RPC error. Brief scripted physical checks, not manual simultaneous multitouch/endurance acceptance.
- Attempted to run the standalone spawn regression with the exported Linux binary in a separate namespace. First attempt rejected --path because this template disables path overrides (exit 1). Retry without --path never completed the fixture and hit timeout (exit 124). Neither is counted as a regression pass. The actual pack startup/Internet tests pass; 25 spawn assertions ran successfully under the full local Godot engine before export. No live service error/restart resulted from isolated diagnostic attempts.
- Final live hashes/socket/service rechecked. Removed exactly the new temporary authorization, preserved all other key lines, verified new login with that key rejected (exit 255), then deleted temporary private/public key files locally.

## Current behavior and next manual check

The server now avoids occupied respawn/join locations and permits existing overlaps to separate without permitting normal penetration. Normal spawn timing, protection, scores and authority are preserved. Repeat the reported case online: park on the other tank's usual spawn, kill/respawn that tank, verify it appears at a free existing spawn and both can move. That exact manual Internet scenario has not yet been accepted; the deterministic local regression reproduces the old failure and passes the fix.

Phone left connected to the VPS with aim released and diagnostics hidden. Matching Windows executable: build/respawn-fix/release/windows/LBTanks.exe. Android is already installed; no extra APK install needed. RPC schema unchanged, so the prior HUD client remains compatible, though the latest Android client supplies aim-to-fire behavior.

## Rollback through VPS root console

```sh
systemctl stop terrace-tanks.service
cp -a /opt/terrace-tanks/backup-respawn-20261023T120931Z/terrace-tanks.x86_64 /opt/terrace-tanks/terrace-tanks.x86_64
cp -a /opt/terrace-tanks/backup-respawn-20261023T120931Z/terrace-tanks.pck /opt/terrace-tanks/terrace-tanks.pck
systemctl start terrace-tanks.service
systemctl is-active terrace-tanks.service
ss -lunp 'sport = :2456'
```

Temporary SSH access is revoked; use the provider root console or an existing administrator login if rollback is needed.

## Evidence and limits

Local logs/manifests/results are in build/respawn-fix/release/: logs/deployment.log, logs/linux-spawn-regression*.log, logs/final-health-and-key-removal.log, logs/key-revocation-check.log, wan-result.json, phone-pc-result.json, deployment-result.json and logs/android-deploy-*.png. Remote staging evidence: /opt/terrace-tanks/staging-374ff78-respawn/.

Long Internet combat, occupied-spawn manual acceptance and capacity remain open. Release stdout observability remains limited; no new ready marker seen in sampled logs, so service/socket/hash and actual clients verified readiness. User-deferred network-gap investigation remains unresolved. No claim of lag-free operation.
