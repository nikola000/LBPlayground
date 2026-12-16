# Sprint 03 VPS Deployment Evidence — 2026-12-16

Explicitly authorized by user: `"ajmo deploy na vps"`.
Game source commit: `b4f7244` (`sprint03/arena-vfx-bubbles`), `PROTOCOL_VERSION = 3`, Android `0.4.2-sprint03-bubbles` (version code `10`).

## Live VPS state

- Host: `87.106.165.69`, authoritative ENet UDP `2456`, `terrace-tanks.service` and `/opt/terrace-tanks` paths preserved.
- Backup created before switch: `/opt/terrace-tanks/backup-sprint03-20261216T110642Z/` (contains prior `terrace-tanks.x86_64` and `terrace-tanks.pck` from `374ff78`).
- Live engine ELF SHA256: `d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63` (unchanged, verified byte-identical to local export).
- Live pack SHA256: `ce0e1ad18b29ffd2d53bf22f89b66533a74c46b6d2b825456ac5273cb59794a1` (verified before and after install).
- Service status: `active`, `MainPID=1938765`, `NRestarts=0`, `MemoryCurrent=77,955,072` bytes, `UNCONN *:2456` owned by `terrace-tanks.x` PID `1938765`. Available system RAM after restart: `284 MiB` (swap `648 MiB` free).
- Firewall, systemd unit, PM2, and Nginx were not modified.

## Verification

- **Strict host key pinning:** Used pinned ED25519 `known_hosts` matching `SHA256:01mvSW7Ypr/SzlELDadf8gPC5Ei1hI0F2FXISV6y6m8`.
- **WAN PC client test against `87.106.165.69:2456`:** `WAN_TEST moved=true ack=true bubbles=5 proto=3 ping=35 failures=[]` (exit 0).
- **Physical Android 14 (Xiaomi `2109119DG`) live VPS test:** Installed `0.4.2-sprint03-bubbles` (code `10`), connected to `87.106.165.69:2456` (`CLIENT_CONNECTED peer=2118069675`, `66 ms` ping), zero `SCRIPT ERROR` / `Invalid` / `RPC` errors in PID-filtered `logcat`. Screenshot `build/sprint03/screenshots/04-s03-vps-live.png` confirms the `56×56` polished arena, detailed tank, `AimGuide`, green `REPAIR` bubble, orange `POWER` bubble, and golden center `?` bubble live from the VPS.
- **Temporary SSH key revocation:** Removed `lbtanks-sprint03-temp-deploy` from `/root/.ssh/authorized_keys`, confirmed fresh login rejected (`Permission denied`, exit `255`), and deleted local temporary private/public key files.

## Matching client artifacts

- **Android APK:** `build/sprint03/release/LBTanks-v042-sprint03.apk` (`SHA256: ed169b7e1e727731470bffa03553b8d431464d17a2165e34b327dbd5a3000177`, code `10`, already installed on phone).
- **Windows Desktop:** `build/sprint03/release/windows/LBTanks.exe` (`SHA256: 42830d269c4fac366ee7361467e9c46a6397078d2c60ad345aba91ce00ed782b`).
- Older clients (`374ff78` / `0.3.x` / `0.4.0` / `0.4.1`) are incompatible with `PROTOCOL_VERSION = 3` and will be disconnected cleanly.

## Rollback through VPS root console

```sh
systemctl stop terrace-tanks.service
cp -a /opt/terrace-tanks/backup-sprint03-20261216T110642Z/terrace-tanks.x86_64 /opt/terrace-tanks/terrace-tanks.x86_64
cp -a /opt/terrace-tanks/backup-sprint03-20261216T110642Z/terrace-tanks.pck /opt/terrace-tanks/terrace-tanks.pck
systemctl start terrace-tanks.service
systemctl is-active terrace-tanks.service
ss -lunp 'sport = :2456'
```
