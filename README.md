# LBPlayground / LBTanks v0.2 â€” First Playable Online Battle

This release extends the *working v0.1 ENet connection test* into an arcade tank battle. It retains the same Godot project style, UDP port **2456**, Linux dedicated-server flow, and Android export method, but **changes the RPC/network protocol**. **Update the VPS binary and every Android APK together.**

**Stabilization status (2026-10-22):** Local acceptance and VPS movement/synchronization smoke tests passed. The join-reset fix and VPS/local presets are installed on Android and deployed to the VPS. See [join/performance evidence](reports/Join_stutter_evidence.md) for tests, builds and remaining network jitter limitations; this is still a test release.

## What's new in v0.2

- Server-authoritative arcade controls: W/S for forward/reverse and A/D for steering; Android left stick chooses movement direction with automatic hull steering. Movement constrained by tanks, covers and borders.
- Independent turret aim with mouse, arrow keys, or right thumbstick.
- Hold left mouse/Space on desktop, or the right AIM + FIRE stick on Android, for repeated shells; 0.65-second cooldown.
- Authoritative shell flight and collisions with arena cover and enemy tanks (swept collision with short segments to reduce tunnelling).
- 100 HP; 34 damage per hit; 2.5-second respawn and 1.5-second protection.
- Five-minute matches, first to five kills wins; at time limit, highest kill count wins or tie is a draw.
- Health, kills, deaths, match timer, and simple score readout.
- A rematch vote once the match ends. All connected players must vote to restart.
- Lightweight client-side hit/muzzle flashes and three small procedurally generated sound effects.
- One shared room of up to eight connections (only **two players initially tested in v0.1**; v0.2 capacity not benchmarked).
- Single test arena with six fixed cover obstacles. **Real Labudovo Brdo Yellow-sector map is not imported yet.**

The project/platform is **LBPlayground**; the first game is **LBTanks**. See [ROADMAP.md](ROADMAP.md) and [SPRINT_01.md](SPRINT_01.md) for current work and reproducible tests. The workspace is now `D:\LB\LBPlayground`. Server service paths retain their historical names.

## Connection choice

The default server is `87.106.165.69` on UDP **2456**. Press **CONNECT TO SERVER**.
**ONLINE (VPS)** restores that address. **LOCAL / LAN** selects `127.0.0.1` on
Windows or the tested PC hotspot `192.168.137.1` on Android. A local server must
be running; edit the IP for other LAN setups. The game does not silently switch
between different servers. Updated PC executable/ZIP are in `build/PC/`.

## Controls

| Device | Move forward/back | Steer hull | Aim turret | Fire |
| --- | --- | --- | --- | --- |
| Android | Left stick points in map direction | Automatic; reverses when closer | Right stick | Hold right stick; release to stop |
| Windows desktop | W / S | A / D | Mouse or arrow keys | Left mouse or Space |

Hold the Android left stick toward the desired map direction; release to stop. The hull turns automatically and uses reverse when that needs less rotation. Stick distance controls speed. Keyboard controls retain throttle/steering. See [directional steering evidence](reports/Directional_steering_evidence.md).

The camera follows your tank. One game instance is a player, *not* the host: no mobile phone needs Termux or to host the server.

## Fast Windows local test **before** touching the VPS

1. Unzip this entire archive to a new folder such as `D:\LB\LBPlayground`. **Do not overwrite v0.1.**
2. Open `project.godot` in **Godot 4.7.2 stable** (regular/GDScript edition).
3. Let Godot import its three small WAVs. Run the project once with F6/F5 to catch parser errors.
4. Launch a server from PowerShell in a separate terminal (update the paths):

   ```powershell
   & "C:\Program Files\Godot\Godot_v4.7.2-stable_win64_console.exe" --headless --path "D:\LB\LBPlayground" --log-file "D:\LB\LBPlayground\tests\server-manual.log" -- --server
   ```

5. You should see `LBPLAYGROUND_READY udp=2456 max_clients=8 physics_fps=30`. Open **two** client windows using Godot's `Debug > Run Multiple Instances` (2 instances), or run the project twice with a non-headless Godot executable.
6. Change the IP field in both clients to `127.0.0.1` and click `CONNECT TO SERVER`.
7. Verify steering, independent turret aim, covers blocking movement/shells, three hits killing a tank, respawn, first-to-five match end and two rematch votes. Test one client disconnect/reconnect.
8. Keep Godot's Debugger/Output panel open during testing and fix any errors before exporting.

### Server-only smoke check

While the two clients run, look for `JOIN`, `KILL`, `ROUND_OVER`, `ROUND_START` in the server console. Expect `ROUND_START clients=2` when the second client joins.

## Export Linux dedicated server from Windows

1. Open `Project > Export`. Add **Linux** preset, architecture **x86_64**.
2. Ensure Godot **4.7.2 export templates** are installed.
3. Under export preset resources choose **Export as dedicated server** (or equivalent dedicated-server option for this Godot version). A *normal* Linux export also works if launched with `--headless -- --server`, but includes unnecessary assets and can consume more disk.
4. Export to `build/server/terrace-tanks.x86_64` within a new local build folder. If a `terrace-tanks.pck` appears separately, transfer it too.
5. Use exactly the **same source project revision** to export the Android APK.

## Upgrade your existing Ubuntu 24.04 VPS safely

You already have `terrace-tanks.service`, ~5.1 GB available disk, 1 GiB swap and UDP 2456 in UFW. Your server is **one CPU core / 826 MiB RAM**, also hosting ShapeDuel, Undercover and two other Node services. Do **not** install the Godot editor on the VPS or stop PM2.

### 1. Copy newly exported files to staging

In Windows PowerShell (replace your local paths):

```powershell
scp "D:\LB\LBPlayground\build\server\terrace-tanks.x86_64" root@87.106.165.69:/tmp/terrace-tanks-v02.x86_64
# Only if Linux export produced a separate .pck:
scp "D:\LB\LBPlayground\build\server\terrace-tanks.pck" root@87.106.165.69:/tmp/terrace-tanks-v02.pck
```

### 2. Back up v0.1, replace and start

On Ubuntu (root shell):

```bash
systemctl stop terrace-tanks
mkdir -p /opt/terrace-tanks/backup-v01
cp -a /opt/terrace-tanks/terrace-tanks.x86_64 /opt/terrace-tanks/backup-v01/
if test -e /opt/terrace-tanks/terrace-tanks.pck; then
  cp -a /opt/terrace-tanks/terrace-tanks.pck /opt/terrace-tanks/backup-v01/
fi
install -m 755 /tmp/terrace-tanks-v02.x86_64 /opt/terrace-tanks/terrace-tanks.x86_64
# IMPORTANT: remove any stale v0.1 PCK; re-install v0.2 PCK if exported separately
rm -f /opt/terrace-tanks/terrace-tanks.pck
if test -e /tmp/terrace-tanks-v02.pck; then
  install -m 644 /tmp/terrace-tanks-v02.pck /opt/terrace-tanks/terrace-tanks.pck
fi
systemctl start terrace-tanks
systemctl status terrace-tanks --no-pager
journalctl -u terrace-tanks -n 30 --no-pager
```

**The `rm` here only removes an adjacent PCK after copying it to the backup, and only in the existing game-server directory.** You do not need to touch your PM2-managed games or Nginx.

Expect `LBPLAYGROUND_READY ...`. If you see `TERRACE_SERVER_READY`, you are still running the **old** v0.1 build. If both run simultaneously, one will fail to bind UDP 2456.

### Roll back server to v0.1 if required

```bash
systemctl stop terrace-tanks
cp -a /opt/terrace-tanks/backup-v01/terrace-tanks.x86_64 /opt/terrace-tanks/terrace-tanks.x86_64
rm -f /opt/terrace-tanks/terrace-tanks.pck
if test -e /opt/terrace-tanks/backup-v01/terrace-tanks.pck; then
  cp -a /opt/terrace-tanks/backup-v01/terrace-tanks.pck /opt/terrace-tanks/terrace-tanks.pck
fi
systemctl start terrace-tanks
```

You must also reinstall the previous **v0.1 Android APK** if you roll back, because v0.2 packets are incompatible.

## Export and install the new Android APK

1. `Project > Export > Add > Android`. Install Godot **4.7.2** templates if necessary.
2. Enable **INTERNET** permission in the Android export preset.
3. Use **Landscape** orientation and Compatibility renderer from `project.godot`.
4. If v0.1 is already installed on the phone, use the same package name and signing key to update it. If using a different key, uninstall the old test APK first (you may lose its local app settings). Godot's export configuration stores this information **outside this ZIP** in your local editor settings / export preset.
5. Export a **debug** APK to e.g. `build/android/LBTanks-v02.apk`; install the same APK on both Android phones.
6. After local verification, enter server IP `87.106.165.69` manually. The server must already log `LBPLAYGROUND_READY`.

## Minimal post-deploy resource check

```bash
free -h
swapon --show
systemctl status terrace-tanks --no-pager
journalctl -u terrace-tanks -n 70 --no-pager
ps -eo pid,comm,rss,%cpu --sort=-rss | head -15
ss -lunp | grep ':2456'
```

If memory becomes tight, stop only the `terrace-tanks` service and use the rollback procedure. Swap helps prevent sudden OOM, but does not provide fast physical memory.

## Scope / limitations

- **No authentication, room codes or lobby yet.** All users connecting to UDP 2456 join one shared match; do not widely publish the IP.
- There is no lag compensation or client movement prediction yet. The server simulates at 30 Hz; inputs send at 20 Hz; snapshots are sent at 15 Hz and clients interpolate. Latency will affect responsiveness on mobile internet.
- Server-side tank/cover collision is currently **2D simplified circle-versus-rectangle logic**, not rigidbody physics. The arena is *not* the OSM Labudovo Brdo map. The map can be ported into the same collision model later.
- HUD/art controls are tuned primarily for 1280Ã—720 landscape and are not yet fully configurable.
- Real Android, local two-client combat and VPS memory benchmarks for v0.2 are still required before calling it production-ready.

## Shader cache recovery

If Compatibility rendering reports `_load_from_cache: header != String(shader_file_header)`,
save and close the Godot editor and local server, then run from the project root:

```powershell
powershell -NoProfile -File tools/reset_shader_cache.ps1 -IncludeRuntime
```

The helper refuses to run while a Godot process for this project is active. It renames
`.godot/shader_cache` and, with `-IncludeRuntime`, the LBPlayground user-data
shader cache to timestamped backups beside each. No assets or saved game data
are removed. Start Godot normally
to rebuild it; a headless parser check alone cannot validate GLES3 shader loading.
Keep manual server/client log files separate using `--log-file`.

## Windows hotspot: Android can ping but cannot join

For the verified PC hotspot `192.168.137.1/24`, run from an **administrator**
PowerShell in this project:

```powershell
powershell -NoProfile -File tools/configure_lan_firewall.ps1
```

It permits only the configured Godot executable's inbound UDP 2456 traffic to
`192.168.137.1` from `192.168.137.0/24`. Use that address in the phone's Server IP.
Remove just this test rule later with the same command plus `-Remove`.
See [physical phone connection evidence](reports/Android_LAN_connection_evidence.md).

## Core combat verification (Sprint 02)

The v0.3 verification work is tracked in [SPRINT_02.md](SPRINT_02.md).
With local UDP 2456 free, run these sequentially from the project root:

```powershell
$godotExe = 'C:/Program Files/Godot/Godot_v4.7.2-stable_win64_console.exe'
& $godotExe --headless --path . --script res://tests/combat_rules.gd --log-file D:/LB/LBPlayground/tests/combat-rules.log -- --server
python tools/test_combat.py
```

The first test advances controlled simulation ticks, including five-minute
leader/draw boundaries. The second runs ten real-time, controlled two-client
ENet duels: five normal and five with 10% application-level input drops and
40-120 ms queued delay. It checks both clients' health/score views, rematch
agreement, reconnect and projectile/event replication. It uses server-owned
test spawn positions in a clear lane; clients never set authoritative positions.

Each network run writes isolated logs and a result.json under build/combat-tests/.
The latest summary is also copied to tests/combat-network-result.json.
Use --matches=1 --impaired-all for a short diagnostic. These scripts never
connect to the VPS, and test files are excluded from game exports.

## Reliable match-state verification (TANK-006)

Health, score/death, respawn, roster, match start/result and vote changes now send
full authoritative baselines through reliable channel 4. Frequent movement/timer
snapshots remain ordered unreliable on channel 2. Both carry one server serial;
clients reject older state and duplicate baselines. Rematch votes carry a round ID.
The debug HUD shows the round, accepted state serial and reliable update count.

This changes the RPC contract. Use matching client/server source builds; the
previous VPS/APK/PC exports do not contain this change. Do not connect this source
client to the previous deployed server for acceptance. A version handshake remains
future work; this issue does not add one.

```powershell
& $godotExe --headless --path . --script res://tests/lifecycle_ordering.gd --log-file D:/LB/LBPlayground/tests/lifecycle-ordering.log
python tools/test_combat.py --snapshot-loss
```

The loss fixture discards every ordinary snapshot after ENet delivery, audits
real reliable results on both clients, replays duplicate/older baselines and
checks rematch/rejoin. Last five duels also impair outgoing input intents.
This is application-level impairment, not a UDP shaper or proof of transport
retransmission under internet loss. See reports/TANK006_reliable_state_evidence.md.

## Moving-shot presentation

Fresh shell visuals now begin at the shooter's rendered turret muzzle and blend
into received server positions over 0.1 seconds. Muzzle flashes use that same
rendered pose. This corrects the visible separation caused by smoothed tank
motion and the shell's first snapshot already being farther along its path.
It does not predict hits or change server projectile simulation/cooldown.

Shell snapshots append owner and age; shoot effects include the owner. Use a
restarted matching source server/client and the new Android build to see the
fix. Older shells seen on reconnect stay on their received path. The standalone
regression is tests/shell_origin_checks.gd; full evidence is in
reports/Muzzle_alignment_evidence.md. Android test version: 0.3.1-muzzle-fix,
version code 5. User export presets are unchanged; future manual Android exports
must use version code 5 or higher to update this installed test build.

## Compact Android HUD (2026-10-23)

Health and match status now use a compact panel; timer and scores are separate.
Scores show kills/5 and deaths (D). Tap DEBUG to show or hide connection/input
and performance diagnostics. Ping and player count remain visible. Android
0.3.2-hud (code 6) is installed for local testing; use the matching local server.
See [HUD evidence](reports/Compact_Android_HUD_evidence.md). Network-gap work is
deferred, manual full-match HUD acceptance remains open, and VPS is unchanged.

## Current VPS build (2026-10-23)

The matching bf9134f HUD/reliable-state/muzzle build is now deployed to
87.106.165.69:2456 after user authorization. Use
`build/releases/bf9134f-hud/windows/LBTanks.exe` and Android 0.3.2-hud (code 6),
then select ONLINE (VPS). Older `build/PC` and old APKs lack protocol updates.
Linux startup and Internet PC/phone smoke checks passed; full Internet match
and endurance acceptance remain open. Network-gap investigation stays deferred.
[Evidence and rollback](reports/HUD_VPS_deployment_evidence.md). Earlier
no-deployment statements above describe the preceding local test phase.

## Occupied respawn / aim-to-fire follow-up

Android 0.3.3-aimfire-spawn (code 7) removes FIRE: hold the right AIM + FIRE
stick to aim and shoot; lift the finger to stop. Installed and checked on phone.
The local server fix selects free spawn points and permits existing overlaps
to separate. Matching builds: `build/respawn-fix/release/`. VPS is still on
bf9134f and needs the new server pack before respawn safety works online.
[Tests and limitations](reports/Respawn_and_aim_fire_evidence.md).

## Current respawn-fix deployment

374ff78 is now deployed to 87.106.165.69:2456. Use
`build/respawn-fix/release/windows/LBTanks.exe` and installed Android
0.3.3-aimfire-spawn (code 7). Safe spawn selection and overlap escape are
server-side; Android uses AIM + FIRE while held. Internet movement/control
smoke checks passed; repeat the occupied-spawn case manually online.
[Deployment evidence and rollback](reports/Respawn_VPS_deployment_evidence.md).
The preceding local-only respawn status is historical.
