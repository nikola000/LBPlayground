# Labudovo Brdo: Playground — Complete Development Plan

> **Scope:** Complete implementation roadmap, architecture decisions, Codex working rules, and the first stabilization sprint in one Markdown document. This plan intentionally excludes development-hour estimates, deadlines, and calendar schedules. Gameplay parameters and test acceptance durations remain included where they describe game behavior or verification.

**Status:** Planning document, not a statement that every feature has been implemented or tested. Complete each milestone's exit gate before proceeding.

## Contents

1. Project status, product decisions, and architecture
2. Release milestones v0.2.1 through v1.0
3. Future Playground game modes
4. Development workflow and technical references
5. Codex project rules
6. Sprint 01 issues and acceptance tests

**Project:** Terrace Tanks first, then a shared multi-mode Android playground  
**Baseline:** Godot 4.7.2 / GDScript / Compatibility renderer / Android landscape  
**Network:** ENet over UDP 2456, authoritative Linux dedicated server on Ubuntu 24.04 VPS  
**VPS constraints:** One vCPU, 826 MiB RAM, 1 GiB swap, ~5.1 GB disk free at last check; four existing PM2/Node apps must remain available.  
**Current project:** v0.2; code is not considered verified combat-ready. v0.1 had successful real networking tests. In v0.2, blinking and unresponsive movement were reported. `scripts/main.gd` currently holds most of the app (~33 KiB), and `tools/check_project.py` provides **structural** checks only—not gameplay tests.

## Product decision

**Ship one enjoyable game first**. Terrace Tanks must be a fun, reliable, 2-player online Android game before work expands to other modes. Do not sacrifice game feel, device stability, or map correctness to add a long feature list.

Core priorities:
1. Correctness and responsiveness.
2. Fun arcade tank combat on touchscreens.
3. Recognizable, navigable Yellow residential sector of the real Labudovo Brdo, not a generic arena.
4. Stable dedicated-server play on existing low-resource VPS.
5. A reusable foundation for additional modes after first game is proven.

## Architecture principles

- One Godot codebase, two export presets (Android client, Linux x86_64 dedicated server).
- The server is not a player. It alone decides movement validation, collisions, projectiles, hit results, cooldowns, score and round transitions. Clients send **input intent**, never authoritative positions or hit claims.
- Prefer ENet RPCs: lightweight unreliable/ordered messages for inputs and snapshots; reliable delivery for infrequent critical events. Use distinct channels as appropriate, do not blanket-send everything reliably.
- Keep physics at **30 Hz** and network snapshots near **10–15 Hz** initially; adapt from measured results, not assumptions.
- Optimize for a single room of 2 clients first, then 4, then 8 only when benchmarked. Multiple concurrent rooms require an explicit memory and CPU review.
- Use the existing UDP port 2456; retain open firewall and external firewall checks. Never disrupt PM2/Nginx/SSH.
- Separate logic from visuals/UI and separate map data from imported GLB/3D meshes. Headless server should not load expensive graphical resources unnecessarily.
- For release builds, use a server-client protocol version check; do not mix v0.1 and v0.2 packets.
- Offline LAN/hotspot is a deferred option, not part of v1.0 acceptance.

## Milestone 0 — v0.2.1: Stabilization

**Tasks**
- Preserve the known-working v0.1 ZIP and current v0.2 project in Git before making edits. Inspect all startup errors.
- Reproduce *tank blinking* and input failure locally; determine whether spawn shield logic, match gating, RPC delivery or touch ownership caused them.
- Remove `root.visible` flashing; use a readable shield indicator that never hides the tank, or an unobtrusive outline while debugging.
- Provide a **solo test mode** in which a connected tank can move and aim without another player. Competitive scoring still requires two players.
- Instrument input path: keyboard/stick -> intent -> RPC -> server -> new authoritative position -> client snapshot -> visual representation.
- Test multitouch, dragging outside stick boundaries, joystick release and keyboard input. Instrument `scripts/virtual_stick.gd`.
- Add development overlay (toggleable) with peer ID, server connection, input axes, match state, ping approximation, tick/snapshot cadence.
- Add reproducible local test script/guide: Godot parser/import check, one server, two clients, logs collected.
- Do **not** refactor the entire 33 KiB script until baseline behavior and tests are stable.

**Exit gate**: A solo client drives and aims for 5 minutes with no unexpected blinking; two local clients connect and move independently; mobile sticks work on a physical Android device; Godot outputs no unexpected parse/runtime errors.

## Milestone 1 — v0.3: Verified core combat

**Tasks**
- Verify movement acceleration, steering, reversing, tank-tank/cover collision and independent turret yaw.
- Verify 0.65 s firing cadence, shell position/velocity, cover impact, server hit validation and effect replication.
- Verify 100 HP and 34 damage per direct hit (three hits cause destruction), 2.5 s respawn, 1.5 s spawn protection.
- Verify 5-kill win, 5-minute time-limit result, two-person rematch agreement and disconnect handling.
- Tune controls/camera for readable aiming and combat before adding exotic weapons.
- Add reliable events for death, score, match start/end; use snapshots for frequently changing state.
- Simulate at least some jitter, packet loss and latency; observe input feel, interpolation and stale-input resets. Implement local prediction/reconciliation only if necessary after measurements.
- Create smoke-test scenarios for a headless server and two clients. Existing `tools/check_project.py` is not sufficient.

**Exit gate**: Ten complete 1v1 matches, no stuck movement, scores agree on both clients and server, disconnect/reconnect or graceful rejoin doesn't crash. Measure CPU/RAM while running.

## Milestone 2 — v0.4: Android-first controls and game UX

**Tasks**
- Stable left drive stick / right aim stick / fire button; independent touch IDs, adjustable dead zones, correct aiming direction; do not let UI overlays swallow game touches.
- Experiment with driving models: arcade throttle/steer versus move-direction/tank-auto-turn. Choose after real-device testing.
- Elevated follow camera and/or tactical isometric option; preserve crosshair/shot visibility, manage occlusion.
- Full-screen landscape; scaling for common phone/tablet aspect ratios, safe-area constraints, accessible button sizing.
- Pause/settings overlay, sensitivity and graphics preset, health/score/timer, sound feedback, result and rematch screens.
- Debug and release APK build procedure, keep package ID/signing key consistent.

**Exit gate**: Two real Android devices play a 15-minute match session using touch only; no stuck touches; player can fire and steer reliably; UI remains usable on both screen sizes.

## Milestone 3 — v0.5: Real Yellow-sector map

**Input dependency**: Recover/upload the original `Labudovo Brdo Map Studio v1.0` archive, `assets/map.json`/`base-map.json`, relevant OSM/terrain data, the user's red boundary reference and existing map-conversion tool. Do **not** silently replace missing geographic data with an invented neighborhood.

**Map requirements**
- Preserve the Yellow northern residential group, with **eight** building sections: four upper, four lower; approximate **4 m** terrace difference.
- Correct footprint positions/orientations, streets, roads, paths, retaining walls and stairs. Tank traversal uses plausible roads or intentionally designed ramps, never vertical wall climbing.
- Import meshes/GLB for visual terrain and simple static collision geometry for server/client. Keep source geographic data separately editable.
- Define one compact gameplay sector, hard boundary, balanced spawns, approaches and cover, sufficient navigable sight lines.
- Test high apartment towers obscuring the camera; consider roof transparency/cutaways, camera zoom and target indicators.
- Optimize draw calls, materials and collision shapes; use real-device profiling and an Android Compatibility renderer baseline. Avoid redistributing satellite screenshots as game textures without rights.

**Exit gate**: The eight-building layout matches the source map at useful gameplay scale, no fall-through/blocking bugs, two tanks can drive/spawn/fight from either side, and sustained FPS/memory is acceptable on test devices.

## Milestone 4 — v0.6: Proper online experience

- Home -> Play Online -> lobby -> ready -> match -> results -> rematch/return.
- One active room with join code or private invite first. Do **not** assume multiple simultaneous Godot match processes will fit the VPS.
- Nicknames, lobby player list, ready states, error messages, client/server version compatibility.
- Timeout, disconnect handling and a bounded reconnect window. Leave/rematch flow must not deadlock.
- Input/rpc rate limits, reject invalid movement or fire parameters, cap shells/entities, shield unauthenticated game actions; no client-authoritative scoring.
- Add simple operational monitoring (systemd status, logs, RSS, CPU, active peers, TPS), backups and rollback instructions.
- Prefer DNS hostname later if server IP may change; game UDP still needs its own port.

**Exit gate**: Friends can install the same APK and join from two separate mobile networks with no manual SSH or IP setup; clean client errors if server is unavailable; no regressions to PM2-hosted apps.

## Milestone 5 — v0.8: Fun + audiovisual polish

- Revisit pace: time-to-kill, acceleration, turning, projectile speed, collisions and cover placement.
- Better low-poly tanks, animated tracks/turrets, muzzle flash, projectile trail, impacts, explosions, camera shake (optional), simple sound design.
- Spawn safety, balanced map routes, clear player colors/name markers and off-screen indicators.
- Introduce **only one** variety mechanic once base combat is fun (e.g. a temporary shield or bouncing shells). Avoid simultaneous new systems.
- Short user test with friends; capture confusion, time-to-first-match and repeat-play desire.

**Exit gate**: Play testers understand controls without verbal instruction, report readable combat, and voluntarily rematch several times.

## Milestone 6 — v1.0: Private Android release

- Test 2 players thoroughly, then 4 and optionally 8 if hardware supports it. Collect perf under sustained sessions (30–60 minutes).
- Test network loss, late joins, background/resume, game close, slow device, restart, full and empty lobbies.
- Test Xiaomi Mi 11 Lite 5G NE and the older Galaxy Tab A (Android 8.1) as a **compatibility experiment**, not a guaranteed supported target.
- Verify Android signing, manifest internet permission, install/update path, crash log collection, menu readability, consistent version/build number.
- Verify VPS CPU/RSS/swap and that Node apps remain healthy. Rollback if game degrades service.
- Write `README` for players, private APK distribution flow and versioned release notes.

**Exit gate**: A 30-minute online session completes without server crashes, stuck controls or incorrect scores; repeatable server rollbacks; 2-player capacity proven and higher counts advertised only if measured.

## Deferred Playground roadmap (after Terrace Tanks v1.0)

Order by reuse value:
1. Shared account-free nickname/room/lobby/mode-selection shell.
2. King of the Hill (reuses tanks and map; objective logic only).
3. Four Colors War (zone capture; same tank controller) or a tank team mode.
4. Add a distinct **human character controller** and animations for Infection or Hide & Seek, with camera and controls suited to third-person movement.
5. Prop Hunt / Parkour Tag / Stick Battle only when core movement, map and online sessions support them.
6. Additional Labudovo Brdo sectors (Blue, Red, Green) and eventually the school area and full neighborhood.

The eventual shared architecture should expose mode configuration for playable sector, spawns, movement controller, camera, rules, HUD and scoring. Do not prebuild a large plug-in framework in v0.2.

## Development workflow and evidence rules

- All work happens in Git; tag the known-working v0.1 and stable v0.2 baseline where feasible.
- One small Codex issue per branch. Review diff and test before merging. Avoid one giant prompt to build an entire release without checks.
- Agent reports: root cause, changed files, command lines actually executed, tests passed/failed, remaining manual checks.
- For every change: (a) GDScript syntax/project import, (b) local solo input test, (c) server + two-client multiplayer smoke test, (d) Android physical device check when relevant.
- Never claim gameplay verified from a static resource-name check. Keep real logs for a passing multiplayer scenario.
- Build client and server from the **same commit**, embed/display protocol version and commit ID, deploy with rollback.
- No automatic production VPS updates by Codex unless explicitly authorized, reviewed and accompanied by tested rollback.

## Sources / technical references

- Godot high-level multiplayer and ENet/RPC semantics: https://docs.godotengine.org/en/stable/tutorials/networking/high_level_multiplayer.html
- Godot dedicated server export: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_dedicated_servers.html
- Android export guidance: https://docs.godotengine.org/en/stable/tutorials/export/exporting_for_android.html
- Godot 3D optimization: https://docs.godotengine.org/en/stable/tutorials/performance/optimizing_3d_performance.html

---

## Codex Project Instructions (AGENTS)

You are implementing and debugging an **existing** Godot 4.7.2 / GDScript multiplayer project, not generating a replacement from scratch.

### Project goals
- Native Android-first low-poly 3D multiplayer, 2 players proven first and 8 targeted after benchmarking.
- Godot authoritative headless Linux dedicated server (Ubuntu 24.04, one vCPU, ~826 MiB RAM, 1 GiB swap) at UDP port 2456.
- Continue supporting four unrelated Node/PM2 apps already on the VPS.
- Build first complete game: Terrace Tanks; later extend to Playground modes. Real Yellow sector from Labudovo Brdo map data is essential but is not yet part of the v0.2 project.

### Before editing
1. Read `ROADMAP.md`, `README.md`, `project.godot`, `scripts/main.gd`, `scripts/virtual_stick.gd`, and current scenes. Read the actual contents; do not assume a component exists.
2. Reproduce reported bug or gather instrumentation. Root-cause before large modifications.
3. Make a small implementation plan and use a dedicated Git branch. Preserve a known-working baseline.

### Non-negotiable engineering rules
- Never hide a tank every 200 ms as spawn protection; use a stable visible indicator.
- Single client must be able to test movement/aiming without a second client; real competitive match requires 2+.
- Headless server, not client, decides movement rules, damage, kills, scores and respawns.
- Clients send input intent with validation and rate limits; never accept client hit/position/score authority.
- Use light snapshots/ENet transfer modes appropriately; keep 30 Hz physics initially; measure before increasing rates.
- Android touch: two simultaneous fingers, no stuck joystick after release/out-of-bounds, correct coordinate transformation, no accidental GUI interception.
- Do not overwrite project with generic tank demos or fictional Labudovo Brdo map. Ask for original map ZIP/data when map work becomes necessary.
- Do not install large IDE/server bundles or modify the four existing PM2 apps on the VPS.
- Never deploy code to the VPS without explicit user approval, and never assume the code was manually tested.
- Follow a versioned export/deploy process; client and server from same commit.

### Test sequence for every meaningful change
1. Validate script syntax and Godot import using locally installed Godot executable when available.
2. Run structural check `python tools/check_project.py` **as supplemental only**.
3. Launch headless local server and a solo client; check movement and aim.
4. Launch two local clients and check independent input, synchronized visuals and disconnect/reconnect.
5. If Android controls/UI changed, record what needs manual on-device validation; where ADB is available, collect logs.
6. For server changes, inspect CPU, RSS and logs locally first. Do not benchmark by occupying the production VPS without consent.

### Report after each change
- Root cause and exact changed files.
- Before/after behavior and evidence.
- Commands executed and observed results, distinguishing automated, manual, unavailable and failed tests.
- Known regressions and next recommended single issue.

### Code organization (incrementally, not all at once)
`scripts/main.gd` is currently monolithic. After the v0.2.1 stabilization test gate, extract pieces gradually: networking client/server, match state, tank movement/combat, HUD/mobile input, and map loading. Always maintain a passing network smoke test after extraction.

### First requested issue
Use `SPRINT_01.md` and only tackle items scoped to v0.2.1. Do not add map import, new modes, matchmaking, cosmetic features or VPS deployment during the stability sprint.

---

## Sprint 01 — v0.2.1 Stabilization (Detailed Task List)

**Release:** v0.2.1  
**Goal:** Solo drive works; two local players move and aim independently; no indefinite blinking; Android input actually responds.

### Issue TANK-001 — Reproducible baseline and test harness
- [ ] Check project imports/parses in Godot 4.7.2 without unexpected errors.
- [ ] Capture startup logs for server and client; locate all RPC/match flags.
- [ ] Create script/test guide for headless server and two local client instances.
- [ ] Save Git baseline and note actual commit hash / compatibility version.
- **Accept:** Test steps work on developer PC with logs and no unexplained parser/runtime errors.

### Issue TANK-002 — Solo movement mode
- [ ] Find where movement is tied to `active_match` and two connected peers.
- [ ] Allow movement and turret testing with one peer; do not grant solo competitive wins.
- [ ] Validate keyboard and network input state (throttle, steer, aim, fire).
- [ ] Clamp/sanitize inputs on server and reset stale input on disconnect/timeouts.
- **Accept:** One connected client can steer, reverse and aim for five continuous minutes.

### Issue TANK-003 — Unwanted tank blinking
- [ ] Inspect spawn invulnerability timer and visual visibility logic.
- [ ] Replace repeated `root.visible` toggling with visible shield outline/tint/indicator.
- [ ] Verify actual invulnerability ends on time and that players remain visible.
- **Accept:** Tank stays rendered continuously throughout spawn protection, death and respawn transitions.

### Issue TANK-004 — Phone joystick ownership
- [ ] Reproduce left-stick, right-stick and FIRE simultaneously on Android.
- [ ] Inspect Control sizing and event coordinate conversion in `scripts/virtual_stick.gd`.
- [ ] Check `_gui_input` vs `_input` event routing, finger index ownership and release outside bounds.
- [ ] Verify stick always returns to 0 when released or losing focus.
- **Accept:** At least 20 continuous multi-touch maneuvers and no stuck throttle/aim.

### Issue TANK-005 — Sync debugging overlay
- [ ] Add dev-only overlay for connection state, peer ID, match mode, last controls, snapshot update count, approximate ping.
- [ ] Track distinction between input not generated, input not received, simulation blocked and snapshot not displayed.
- [ ] Keep overlay off by default in release APK.
- **Accept:** A failed movement test can be diagnosed from client/server logs without guessing.

### Sprint signoff — evidence required
- [ ] Godot import / parser check passed (log attached).
- [ ] One server and one client solo movement passed.
- [ ] One server and two clients movement and aiming passed.
- [ ] Android real-device multitouch passed; note model/OS version.
- [ ] No indefinite blinking or stuck movement.
- [ ] `tools/check_project.py` passed, explicitly **not** misrepresented as end-to-end verification.
- [ ] No production VPS deploy before approval.

### Copy/paste first Codex instruction

> Read `AGENTS.md`, `ROADMAP.md` and `SPRINT_01.md`, then inspect the existing Godot 4.7.2 project. Start only with issue TANK-001 and TANK-002. Reproduce why movement is blocked with one client, explain the root cause, make the smallest reversible fix, and run Godot parsing and local server/client checks. Do not add features or deploy. Report modified files, tests actually run, and remaining manual Android checks.

---

## Next Action

Open the existing `terrace_tanks_v02` Godot project in VS Code and give Codex the **Issue TANK-001 and TANK-002** instruction from Sprint 01. Confirm the solo movement fix through a locally running headless server before tackling the remaining sprint issues. Do not deploy to the VPS until the user approves and Android/client–server checks are complete.
