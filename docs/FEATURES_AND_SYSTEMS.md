# LBTanks — Gameplay Features & Combat Systems

## 1. AI Bots & 4 Difficulties (`scripts/bot_ai.gd`, `scripts/main.gd`)
- Bots live in `players` under negative peer IDs (`-1, -2, ...`, `MAX_BOTS = 7`), spawn across all **9 tank classes**, support per-bot difficulty (`bot_diff` / snapshot `"bdiffs"`), and share the exact server-authoritative ability handler (`_activate_ability`).
- **Difficulty profiles (`bot_difficulty` `0..3`, default `2 = HARD`):**
  - **0 — EASY:** `aim_rate=2.0`, `wobble=0.15`, `lead=0.0`, `fire_pause=0.42..0.85s`, `los_range=34m`, `radar_range=38m`, `throttle=74%`, `obj_weight=0.35`, `coop=0.0`, no abilities/bubbles/hazards.
  - **1 — NORMAL:** `aim_rate=3.2`, `wobble=0.085`, `lead=0.30`, `fire_pause=0.12..0.28s`, `los_range=42m`, `radar_range=75m`, `throttle=90%`, `obj_weight=0.65`, `coop=0.45`, grabs bubbles/repair pads, avoids fire zones/mines, moderate ability use & basic team escort.
  - **2 — HARD (stronger than an average player):** `aim_rate=4.8`, `wobble=0.032`, `lead=0.68` (using real target class speed & bot shell speed), no extra fire pause, `los_range=54m`, full-map minimap hunting (`radar_range=180m`), `throttle=100%`, `obj_weight=0.95`, `coop=0.85`, flanking/crossfire, perpendicular shell dodging, explosive barrel detonation near enemies, class-aware engagement ranges, full class abilities, and 6.5s last-known-position memory.
  - **3 — INSANE:** `aim_rate=6.6`, `wobble=0.012`, `lead=0.90`, `los_range=60m`, `radar_range=220m`, `obj_weight=1.0`, `coop=1.0`, `9.0s` memory, elite competitive aggression & coordination.
- **Minimap Awareness & Stealth Fairness:** When `minimap_enabled=true`, bots hunt enemies across the arena up to `radar_range` using multi-hop `candidate_spots` waypoint routing around buildings; when `minimap_enabled=false`, bots rely on LOS, close audio (`18m`), and last-known-position memory. Bots **strictly respect Sniper CLOAK** (cloaked enemies are invisible to bots beyond `3.5m`).
- **Mode & Team Cooperation:** Bots play every mode objective (CTF flag capture/intercept/return/carrier-escort/base-defense, VIP bodyguard screen/VIP retreat/enemy-VIP hunt, KOTH 5s next-hill pre-rotation, Capture Zone perimeter crossfire, Boss Hunt focus-fire, LTS ring survival, Supply Drop contest, Repair Pads). In team modes, bots avoid clumping, focus-fire targets engaged by teammates, flank for crossfire, hold fire when `friendly_fire=true` and an ally is in the aim line, Engineers actively move to heal wounded allies, and allied bots rally to human teammates' minimap **Team Tactical Pings** (`BotAI.on_team_ping`).

## 2. Solo Practice Bar (`scripts/hud_builder.gd`, `scripts/main.gd`)
- Visible whenever `humans <= 1`, not in lobby, and match not finished.
- Controls: `BOTS: OFF / 1–4`, `AI: EASY..INSANE`, `CLASS: <NAME>` (instant live class swap on server when `human_count <= 1`), plus live telemetry `DMG • DIST(m) • DPS` over a 5s rolling window.

## 3. Destructible Cover & Arena Layouts (`scripts/cover_system.gd`, `scripts/barrel_system.gd`, `scripts/arena_visuals.gd`)
- **3 Lobby Arena Presets (`lay`):** `STD` (10 covers / 6 barrels), `OPEN` (4 sparse covers / 4 barrels for long-range sightlines), and `CQB` (18 dense covers / 8 barrels for tight brawling). All covers **reset at the start of every round**.
- **Repair Pads (`scripts/repair_pad_system.gd`, Lobby toggle `REPAIR: OFF/ON`, default `OFF`):** Places 2 glowing green repair pads on opposite sides of the arena. Standing on an active pad while damaged heals `+12 HP` every `0.6s` (up to `36 HP` burst), then enters a `10s` recharge cooldown.
- **Types:**
  - `KIND_CRATE (0)`: Wooden crate stack — `60 HP`, `r = 1.15m`. Dashing into a damaged crate (`hp <= 40`) smashes through it.
  - `KIND_BARRIER (1)`: Reinforced concrete/sandbag barrier — `120 HP`, `r = 1.32m`.
- **Visual damage stages:** Stage 2 (`>66% HP` intact), Stage 1 (`33%–66% HP` chipped/tilted/darkened), Stage 0 (`<=33% HP` crumbled, top removed).
- **Height rule:** Shells above `ground_y + 1.65m` (e.g. Artillery arcs) fly over low cover. Bot feelers (`bot_ai.gd`) avoid intact covers and drive through cleared gaps.

## 4. Explosive Barrels, Chain Reactions & Fire Zones (`scripts/barrel_system.gd`, `scripts/arena_visuals.gd`)
- 4–8 tactical spots (layout-dependent) plus up to **2 paired companion barrels (`3.8m` apart)** for natural chain reactions. `r = 0.72m`, blast radius `6.8m`, damage `24–55` with falloff, `18s` respawn (blocked if a tank stands on the spot).
- **Staggered Chain Reaction:** Detonating a barrel queues nearby live barrels within `6.8m` on a **`0.18s` fuse** (capped depth 3) instead of instant simultaneous pops.
- **3s Post-Explosion Fire Zone:** Every detonated barrel emits `combat_event kind=8` (non-tank explosion — no tank wreck) and spawns a server-authoritative `3.0s` burning zone (`r = 2.8m`) that ticks `6 DMG` every `0.5s` on unshielded tanks inside, paired with stylized faceted low-poly fire clusters + rising ember cubes + smoke via `combat_event kind=7` (`spawn_fire_zone_vfx`). Destroyed covers emit `combat_event kind=9` spawning short-lived low-poly wood/concrete rubble (`BattlefieldFx.spawn_cover_rubble`) instead of tank wrecks.

## 5. Powerup & Mystery Bubbles (`scripts/bubble_system.gd`)
- Positive buffs: `repair`, `overdrive`, `power`, `shield`. Mystery `?` bubbles can grant buffs or nerfs (`slow`, `overheat`).
- Frequency controlled per room (`pfreq`: `off`, `low`, `normal`, `high`).

## 6. Sniper Scope + Vertical Panning (`scripts/main.gd`, `scripts/combat_hud_overlay.gd`)
- Toggle via `SCOPE` button or RMB / key. Smooth `scope_blend` zoom + 2D optic crosshair.
- `scope_pitch_offset` (`-1.0..1.0`) pans the optic reticle and camera look-ahead up/down **without changing firing yaw** (`local_turret_yaw`):
  - Mobile: vertical touch drag outside sticks, or right aim stick Y in turret camera.
  - PC: mouse Y, `UP`/`DOWN` arrows, or mouse wheel.

## 7. Spectator Camera (`scripts/main.gd`, `scripts/hud_builder.gd`)
- Active when local player `hp <= 0` (eliminated / LTS / respawning) and at least one living tank exists.
- Bottom-center bar: `< PREV | CAM: <NAME> (<CLASS>) | NEXT >` (`_cycle_spectate(-1 / +1)`).

## 8. Quick Chat, Leave Confirmation & Auto-Updater (`scripts/main.gd`, `scripts/update_manager.gd`)
- **Quick Chat:** `quick_chat_bar` (1.8s cooldown, keyboard `1..6` or HUD toggle).
- **Leave Confirmation:** Clicking `LEAVE ROOM` opens centered `LEAVE ROOM?` (`STAY` / `LEAVE ROOM`) dialog.
- **Startup Auto-Updater:** Checks GitHub `releases/latest` against `APP_VERSION` on startup and offers one-click download/update when a newer release exists.

## 9. Combat Juice & Visual/Audio Feedback (`scripts/main.gd`, `scripts/arena_visuals.gd`, `scripts/combat_hud_overlay.gd`, `scripts/sound_synth.gd`)
- **Floating Damage & Heal Numbers:** Reliable server RPC `damage_number_event(pos, amount, kind, shooter_id)` projected from 3D into `combat_hud_overlay.gd` (`kind=0` normal white, `1` crit/powered/bounce gold `!`, `2` splash/mine/barrel/fire orange, `3` Engineer heal green `+`, `4` Energy/Iron Shield cyan, `5` low-HP `<=30%` target critical red-orange `!`).
- **Pro Combat Audio (`scripts/sound_synth.gd`):** Distinct procedural SFX for standard hit (`hit`), Energy/Iron Shield absorption (`hit_shield` electric metallic zing + cyan `SHIELD` marker), crit / low-HP target hit (`hit_crit` resonant double-tone + `CRIT!` / `LOW HP!` marker), punchier `kill_confirm` triad, and rear-hit alert (`rear_warn`).
- **Rear-Hit Warning (`_add_hit_indicator`, `combat_hud_overlay.gd`):** When damaged from `>=115°` behind the turret facing, triggers `rear_warn` SFX, an amber-red bottom-edge warning glow + chevron, and an emphasized directional arc so mobile players immediately know to spin their turret.
- **Class-Distinct Shell Visuals & Trails:** Sniper (`class 3`) fires long electric-cyan rail tracers; Artillery (`class 5`) fires heavy orange mortar shells with a visual parabolic arc and a pulsing red ground **landing danger ring** (`visual_arty_rings`) matching its splash radius; Ricochet (`class 6`) fires neon-lime plasma bolts with lime bounce sparks and a metallic `"ricochet"` ping (`combat_event kind=5`).
- **Dash/Ability Ready Feedback:** When `local_dash_cd` finishes while alive, plays `"ability_ready"` chime (`-6.5 dB`) and animates a `0.55s` scale/glow pulse plus an expanding halo ring around the circular action button. (Synthetic buzzing engine loop remains intentionally disabled.)
- **Off-Screen Tactical Edge Indicators & Kill-Confirm Pulse (`combat_hud_overlay.gd`, `main.gd`):** In active objective/team matches, `CombatHudOverlay` projects off-screen **CTF Flags**, **VIPs**, **Boss/Juggernaut**, **Capture/KOTH Zone**, active **Team Tactical Pings**, and nearest **Wounded Ally (`<=45% HP`)** (when playing Engineer) onto safe screen edges with directional chevrons and distance in meters (`m`). Local kill confirmations trigger a subtle golden-emerald `kill_flash` vignette micro-pulse, and `_update_damage_smoke` skips hidden/cloaked tanks so cloaked Snipers never leak engine smoke.

## 10. Death Recap, Local Career Profile & Team Tactical Ping (`scripts/profile_store.gd`, `scripts/minimap_overlay.gd`, `scripts/combat_sim.gd`)
- **Death Recap Card (`killer_banner`):** `killed_by_event(killer_id, killer_name, killer_class, killing_dmg, killer_hp)` sends the lethal hit damage and the killer's remaining HP to the eliminated player. During the death cooldown, `killer_banner` displays two lines: `ELIMINATED BY <Name> (<CLASS>)` and `<DMG> DMG • <HP> HP LEFT • RESPAWN IN X.Xs` (or `SPECTATING ROUND`).
- **Local Career Profile (`scripts/profile_store.gd`, `user://profile_stats.cfg`):** Persists client-side `total_kills`, `total_deaths`, `matches_played`, `matches_won`, `best_streak`, `total_dmg`, and per-class kills (`class_kills` → favorite tank) with zero login/account overhead. Incrementally tracks live round deltas and records match win/loss once per `round_id`.
- **Team Tactical Ping (`request_team_ping` / `team_ping_event`):** In team modes (`ModeSystem.is_team_active`: TDM, CTF, Capture, VIP, Forge Teams), tapping anywhere on the **expanded minimap** converts the tap to world coordinates (`_mini_to_world`), closes the map, and sends a server-validated ping (`3.0s` per-player anti-spam cooldown) exclusively to teammates (`ModeSystem.is_same_team`). Renders a pulsing double-ring + crosshair on the minimap (`5.0s`), a 3D vertical light beacon + `PING • <NAME>` floating label in the arena (`ArenaVisuals.spawn_team_ping_vfx`), and plays `"team_ping"` radio SFX.
- **1-Tap Lobby Presets (`apply_lobby_preset` RPC, `ModeSystem.LOBBY_PRESETS`):** Single atomic host-validated RPC applies one of 3 curated room presets and resets arena cover/barrels/powerups/repair pads cleanly:
  - **CLASSIC:** `5m` (`normal`), powerups `NORMAL`, minimap `ON`, friendly fire `OFF`, repair pads `OFF`, layout `STD`, sudden death `ON`.
  - **TURBO CHAOS:** `3m`, powerups `HIGH`, minimap `ON`, friendly fire `OFF`, repair pads `ON`, layout `CQB`, sudden death `ON`.
  - **HARDCORE:** `5m`, powerups `OFF`, minimap `OFF`, friendly fire `ON`, repair pads `OFF`, layout `STD`, sudden death `ON`.
- **Mobile Performance & Battery Mode (`SettingsStore` + `ArenaVisuals.apply_graphics_quality`):** Client-only persisted settings (`fps_limit`: `30`/`60`, `graphics_low`: `HIGH`/`LOW`) apply `Engine.max_fps`, toggle `DirectionalLight3D.shadow_enabled` and `Environment.fog_enabled` (preserved across Time-of-Day changes), and halve `spawn_smoke_puffs` particle count on `LOW` for cooler thermals and smoother frame pacing on older Android devices.
- **Session Reconnect & 90s Grace Window (`request_reconnect` / `request_leave_room` / `register_session_token`):**
  - Each client generates and persists a stable `session_token` (`user://settings.cfg`) and writes its active room (`user://last_session.cfg`) on `room_joined`.
  - On unintentional disconnect (app switch, phone call, brief signal drop, app kill), the server preserves the player's full seat in `room.disconnected_seats[token]` for **90 seconds** (`RECONNECT_GRACE_SECONDS = 90.0`) — keeping kills, deaths, damage, team, class, color, Host status, Evolution tier, and Tank Forge upgrades/points intact, and keeping the room open even if 0 humans remain temporarily.
  - Intentional leave (`request_leave_room` RPC flushed before disconnect) removes the player immediately with no grace seat and clears `user://last_session.cfg`.
  - On Android resume (`NOTIFICATION_APPLICATION_FOCUS_IN` / `NOTIFICATION_APPLICATION_RESUMED`) or cold app restart within 90s, the client automatically reconnects via `request_reconnect` with a non-blocking **RECONNECTING...** overlay and a **CANCEL & MAIN MENU** button.

## 11. Device Diagnostics Logging & In-Game Bug Reports (`scripts/device_log.gd`)
- **Autoload `DeviceLog`:** Maintains a 500-line ring buffer and writes rotating logs to `user://logs/lbtanks.log` + `lbtanks.1.log` (`256 KB` × 2). Godot `debug/file_logging/enable_file_logging` is enabled for both PC and Android (`max_log_files=2`).
- **Automatic Capture:** Registers a `Logger` subclass via `OS.add_logger` (non-headless) to record `push_error`, `push_warning`, script errors + backtraces, plus explicit lifecycle events (boot metadata, device/OS/screen, `fps_limit`/`graphics_low`, connect/disconnect/reconnect, room joins, pause/resume, crash notification, and 30s average FPS + ping summaries).
- **One-Tap `SEND REPORT` (Settings → Display & Hamburger Menu):** Sends the latest `≤ 64 KB` UTF-8 log payload over the existing ENet connection (`submit_client_report` RPC, reliable channel 4 — no extra HTTP service). Offline presses save locally and notify the user.
- **Server Safety & Pruning:** Enforces 1 report per 60s per peer, truncates payloads to `64 KB`, stores files in `user://reports/<unix>_<HEX>.log`, prunes oldest files beyond `200` to protect VPS disk space, and replies with a short code (e.g. `R-7F3A`) via `report_result`.
