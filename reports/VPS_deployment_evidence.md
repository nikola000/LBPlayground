# VPS deployment evidence - 2026-10-22

## Outcome

User authorized deployment with "go ahead" after accepting local Android/PC
movement, synchronization, resume, combat, endurance and outside-stick release.
LBTanks is running on 87.106.165.69, authoritative ENet UDP 2456.
Service name and paths remain terrace-tanks.service and /opt/terrace-tanks.
Other apps and service definitions were not modified. No gameplay source changes
were made during release preparation/deployment.

## Matching artifacts

Frozen source commit: 7a9f729 (game code from 4f571dd).
Engine: Godot 4.7.2.stable.ed1daf0bf.
Release directory: build/releases/7a9f729/.
Source snapshot includes scripts, scenes, audio and the actual project.godot,
including the pre-existing local ETC2/ASTC import option. User export presets
were preserved; isolated presets add Linux dedicated-server export and Android
version code 2, version 0.2.1-local-7a9f729. Android remains a debug-signed test
package org.lbplayground.lbtanks.test, not a store-ready release.

SHA256:
- terrace-tanks.x86_64: `d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63`
- terrace-tanks.pck: `a44f02dae03d8e6b9be173ffc9db7d288925dfe31a6aa1c47e0882cecda8bcb2`
- LBTanks-v0.2.1.apk: `38e5a60189414b56aed0e8e61856162445edc6d2084680238dba928bb2db6f17`

source-manifest.json records every copied source hash. Hashes were checked
before upload and compared with the live VPS files after deployment. ELF/PCK
headers and absence of test resources in the APK were checked. Main-script
parser check passed. Android export signed/verified and exited 0, with the
existing non-fatal missing-project-icon diagnostic (template icons used).
The first import's relative log path caused a Windows directory diagnostic;
subsequent parser/export log paths were absolute.

## SSH and deployment

VPS ED25519 host fingerprint changed from the saved known_hosts entry. The user
verified SHA256:01mvSW7Ypr/SzlELDadf8gPC5Ei1hI0F2FXISV6y6m8 through a trusted
channel. A release-local pinned known_hosts file was used; global host checking
was not disabled or overwritten.

The existing private key was encrypted and its passphrase unavailable. A separate
temporary key was generated and the user added its public key via VPS console.
After successful tests its exact authorization was removed, a fresh SSH login
was confirmed rejected, and its local private/public files were deleted. Existing
keys were preserved. Future administration needs a working login or VPS console.

Only the tank service was restarted. Files were uploaded to
/tmp/lbtanks-7a9f729 and checked with SHA256SUMS.server before replacement.
The initial attempt bound UDP 2456 but did not emit TERRACE_V02_READY into
journald, so the deployment script automatically restored the old files/service.
Restoration was verified by hashes and active service state. The staged export
also produced no startup marker during an isolated network-namespace run.
No definitive cause for absent print output was established.

The retry checked active service, exact PID ownership of UDP 2456, live hashes,
and then mandatory external ENet acceptance instead of relying on stdout alone.
Successful start: 2026-10-22 14:21:45 Europe/Belgrade (12:21:45 UTC).
Final PID: 1422515; active/running; NRestarts=0.
MemoryCurrent=27,963,392 bytes; separate ps sample RSS=77,736 KiB, CPU=0.7%.
Host sample: 341 MiB available RAM and 3.7 GiB disk available. These are short
observations, not a capacity or endurance benchmark.

Backups:
- /opt/terrace-tanks/backup-7a9f729-20261022T121140Z (initial attempt).
- /opt/terrace-tanks/backup-7a9f729-20261022T122144Z (successful retry).

## Internet test results

Temporary harness copies changed only server address to 87.106.165.69;
production game scripts remained identical to the frozen source snapshot.

- Directional movement: PASS; right=13.95, left=14.82, release=true, failures=[].
- Two simultaneous PC clients: PASS on both, moved/ack/two/remote/aim=true,
  failures=[]; ping 34 and 35 ms.
- Physical Android: matching APK installed with adb install -r (Success), native
  field set to 87.106.165.69, connected peer 1900655203, ping 44 ms,
  sent 44 / ack 42, snapshot age 33 ms.
- Physical Android + PC: PASS. One four-second ADB-injected rightward drag on the
  phone while the PC client joined. PC observed remote movement and aim with
  moved/ack/two/remote/aim=true, ping 41 ms, failures=[].
- Phone screenshot while moving: players=2, battle active, client T/S=0.91/-0.00,
  server T/S=0.87/-0.00, sent 807 / ack 805, ping 43 ms.
- Phone screenshot after release: both client/server T/S=0.00/0.00,
  sent 842 / ack 840, ping 34 ms. Remote PC tank visible on phone.
- The first two-client harness attempt failed before connecting due to a BOM
  decoded with the Windows default encoding. Corrected the temporary copy to
  explicit UTF-8 and both clients passed. An ADB status-text decoding error was
  also corrected before completing the phone connection.

Logs: deployment.log, deployment-retry.log, wan-directional.log,
wan-client1.log, wan-client2.log, wan-pc-with-phone.log,
vps-verification.log, final-health-and-key-revocation.log in release directory.
Physical screenshots: tests/android-vps-connected.png, android-vps-moving.png,
android-vps-release.png (ignored local files).

## Rollback through VPS root console

```bash
systemctl stop terrace-tanks
cp -a /opt/terrace-tanks/backup-7a9f729-20261022T122144Z/terrace-tanks.x86_64 /opt/terrace-tanks/terrace-tanks.x86_64
cp -a /opt/terrace-tanks/backup-7a9f729-20261022T122144Z/terrace-tanks.pck /opt/terrace-tanks/terrace-tanks.pck
systemctl start terrace-tanks
systemctl is-active terrace-tanks
```

## Remaining limitations

Internet movement/synchronization smoke tests passed. Full manual internet
combat, long-session stability, packet-loss/mobile-network behavior and capacity
with more than two players have not been accepted. Earlier local intermittent
ENet warnings were not reproduced in the final WAN runs; their cause remains
unestablished. The Linux export's missing startup/game print messages remain
an observability issue; engine/systemd logs and external client checks were used.
Nginx was already failed at preflight and remained failed afterward; it was not
changed. It is separate from the working UDP tank server.

Phone was left in the updated game connected to the VPS. The default server
address remains localhost on a fresh launch; enter the VPS IP manually when needed.
