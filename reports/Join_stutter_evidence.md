# Join stutter and server presets - 2026-10-22

Branch: sprint01/join-stutter. Godot 4.7.2 stable.
User reported both a pause/map jump on join and continuing slowdown with two players.

## Confirmed cause and change

When the second player joined, _peer_connected called _start_round, which
replaced every player with spawn state and cleared movement input. The camera
followed that server-authoritative teleport. The controlled before-change run
observed a 9.555-unit discontinuity, two complete join/leave cycles, and failed
"existing player teleported at join". Snapshot gaps were only 117 ms, so this
jump was not caused by a sustained network outage.

scripts/main.gd now starts the initial competitive round with keep_positions=true.
It retains each tank's position, hull/turret direction, held movement/aim/fire,
input sequence and input timestamp. Health, score, cooldown, shield and match
timer still reset. Explicit rematch calls retain the previous full spawn reset.
Removed the duplicate immediate snapshot at that initial round start.

A second possible join cost was allocating meshes/materials/Label3D nodes in
receive_snapshot. Clients now prepare eight slot visuals before connection,
draw their colors and label glyphs behind the menu for three frames, and then
hide unassigned slots. Joins bind an existing slot; leaves/disconnects release
it for reuse. New arrivals start with the received position and rotations.
This moves initialization to startup and keeps eight visuals in memory; the
server does not build or retain any client visual pool.
There was no prior physical FPS baseline, so allocation was a potential hitch
source rather than a separately measured cause of the original slowdown.

The development HUD now includes FPS, frame time/peak, snapshot count, maximum
snapshot gap and maximum snapshot-handler work. Peaks reset on connection;
they are lifetime peaks for that connection, not join-only measurements.

## Server selection

The default address is 87.106.165.69. ONLINE (VPS) restores that address.
LOCAL / LAN selects 127.0.0.1 on Windows or the tested Windows hotspot gateway
192.168.137.1 on Android. The field stays editable for another LAN address.
These are explicit presets; there is no discovery or silent fallback between
separate servers. CONNECT is still pressed by the player. A local server must
be running for local play; existing README startup instructions remain valid.
UDP 2456, ENet authority, input RPC/signatures, snapshot fields and 30/20/15 Hz
physics/input/snapshot rates were preserved.

## Automated and visible checks

- Parser: PASS; no new script warnings/errors in the captured checks.
- Server-selection/visual-pool/round-transition checks: PASS. Verified VPS/local
  values, reuse across three different peer IDs, no pooled node queued for
  deletion after disconnect, preserved initial-round movement/sequence/time,
  fresh competitive stats and unchanged rematch spawn reset.
- Synthetic touch ownership/release and keyboard checks: PASS.
- Supplemental structural checks: 17 PASS.
- Short solo network run: PASS; 19.8 seconds, 297 snapshots, forward/reverse,
  steer/aim, stale-input timeout and reconnect; failures=[]. Not a fresh full
  five-minute run.
- Local two-client network run: PASS on both; movement, input acknowledgement,
  two-player state, remote movement and aim; ping 8 and 7 ms.
- Visible Windows OpenGL menu touch emulation: PASS; editable address and CONNECT
  still work with the new buttons. Ran on NVIDIA GTX 960M Compatibility renderer.
- Final local join regression: PASS; two joins/two leaves, max position step
  0.182 units, max snapshot gap 117 ms, max observer process-frame delta 32.2 ms.
- VPS join regression after deployment: PASS; two joins/two leaves, max position
  step 0.182 units, max snapshot gap 93 ms, max headless process-frame delta 33.3 ms.
- Standalone Windows export startup: PASS, exit 0.

Reproduce local checks from project root, with UDP 2456 free:

```powershell
$godotExe = 'C:/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godotExe --headless --path . --check-only --script res://scripts/main.gd
& $godotExe --headless --path . --script res://tests/server_selection_checks.gd
& $godotExe --headless --path . --script res://tests/input_checks.gd
python tools/check_project.py
python tools/test_join.py
python tools/test_solo.py --seconds 16
python tools/test_local.py
& $godotExe --path . --script res://tests/menu_touch_checks.gd
```

New tests: tests/join_client.gd (moving observer), tests/join_peer.gd (graceful
joining/leaving helper), tools/test_join.py (isolated loopback runner), and
tests/server_selection_checks.gd. The baseline runner flag --baseline selects
before-log filenames, not the old code; baseline logs were captured before editing.
The first baseline attempt could not bind while the earlier task's local server
was running; that specific server was stopped. Another early attempt killed the
helper abruptly and observed delayed ENet disconnects; the helper was changed to
leave gracefully before the accepted before/after runs.

## Physical Android and sustained two-player sampling

Device: Xiaomi 2109119DG/lisa, Android 14. Wireless ADB reconnected to
192.168.137.83:39211. Updated APK install -r returned Success.
Menu screenshot confirms VPS default; tapping LOCAL / LAN joined the local
server; ONLINE (VPS) then joined the deployed internet server.

Phone showed 90 FPS in solo, on arrival and with two players moving/firing.
Android SurfaceFlinger BLAST actual-present timestamps were sampled separately
from Godot's frame delta. Each phase contains 126 valid frame timestamps.

| Server | Phase | Median ms | P95 ms | Max ms |
| --- | --- | ---: | ---: | ---: |
| LAN | solo | 11.102 | 11.109 | 11.150 |
| LAN | arrival | 11.102 | 11.119 | 11.146 |
| LAN | two_players | 11.103 | 11.131 | 11.187 |
| VPS | solo | 11.105 | 11.115 | 11.270 |
| VPS | arrival | 11.104 | 11.115 | 11.119 |
| VPS | two_players_moving | 11.104 | 11.119 | 11.240 |
| VPS | two_players_firing | 11.107 | 11.123 | 11.305 |

LAN PC peer: moved/ack/two/remote/aim=true, ping 7 ms, failures=[].
VPS PC peer: moved/ack/two/remote/aim=true, ping 35 ms, failures=[].
VPS peer test held fire while the phone performed one four-second movement drag
and then one four-second FIRE hold. This is scripted testing on a real phone,
not a full manual simultaneous multi-finger match.

VPS phone screenshots: peer 1620887107, players=2, 90 FPS, ping 43 ms on arrival
and 51 ms while firing. Peak snapshot-handler work rose from 0.70 to 6.09 ms
with firing. Client/server movement returned to zero after release.
The phone HUD recorded a lifetime maximum snapshot gap of 312 ms (LAN 222 ms).
Rendering remained steady, but such network gaps can still make remote motion
hesitate. The source of that jitter has not been established. No claim of zero
packet loss, zero lag or long-duration network reliability is made.

Logs and raw SurfaceFlinger samples are under build/releases/join-fix/.
Screenshots are local ignored tests/android-join-*.png files.

## Builds and VPS update

Frozen source and artifact hashes are in build/releases/join-fix/ manifests.
Android version code 3, name 0.2.1-join-fix, same test package/signing setup.
Android/Linux/Windows export exited 0; Android signed/verified. The existing
non-fatal missing-project-icon diagnostic remains (template icon is used).
User export_presets.cfg and unrelated project.godot import setting were preserved.
Added build/.gdignore to keep generated/nested release projects out of normal
Godot imports and exports, alongside the existing tests/.gdignore.

- LBTanks-join-fix.apk: `6c9662212063de56db7d9a15e4284afa83a56c3eebc4e41a878bda7939dff720`
- LBTanks-join-fix.exe: `bceb2182ed21ab89d7acb722155abc5bf8206664dd6944b3596674a5ef044200`
- terrace-tanks.x86_64: `d9f79ab89b5ae369aeed11c6052d402e8218cd503bf85b4a235f9c30c46a7c63`
- terrace-tanks.pck: `52949a2a467656f7f9e9df94934d78228fd7d1bbc9ae0eb9b50e446de8cc879c`

Installed APK on the phone. Updated build/PC/LBPlayground.exe, console wrapper
and LBPlayground.zip after backing up their prior copies under
build/releases/join-fix/previous-PC-build/.

Only VPS tank binary/pack were replaced; service configuration, PM2 apps,
firewall and Nginx were not modified. New service PID 1423138, active/running,
zero restarts at final verification. MemoryCurrent=28,561,408 bytes; host sample
326 MiB available RAM. Live binary/pack hashes match the release manifest.

VPS backup: /opt/terrace-tanks/backup-join-fix-20261022T132544Z.
Successful restart: 2026-10-22 15:25:45 Europe/Belgrade (13:25:45 UTC).
The release template still emits no TERRACE_V02_READY to journald; readiness was
verified via process/socket/hashes and real ENet tests. Nginx remains in its
pre-existing failed state and was left untouched.

The user added a new temporary deployment public key through the VPS console.
After testing, only that key's authorization was removed; a fresh login was
confirmed rejected and the temporary local key files were deleted. Other keys
were preserved. Administration now again needs an existing working login/console.

Rollback through the VPS root console:

```bash
systemctl stop terrace-tanks
cp -a /opt/terrace-tanks/backup-join-fix-20261022T132544Z/terrace-tanks.x86_64 /opt/terrace-tanks/terrace-tanks.x86_64
cp -a /opt/terrace-tanks/backup-join-fix-20261022T132544Z/terrace-tanks.pck /opt/terrace-tanks/terrace-tanks.pck
systemctl start terrace-tanks
```

## Remaining acceptance

The join teleport is reproduced and fixed. Updated phone rendering stayed at
90 FPS in the short LAN and VPS samples; the original continuing slowdown was
not reproduced in these updated tests. User feel during repeated real matches,
longer sessions, other devices, simultaneous manual move/aim/FIRE and variable
mobile-network conditions remain to be checked. Network jitter and release
stdout observability remain follow-up issues. No new game features were added.
