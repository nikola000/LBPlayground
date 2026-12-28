# LBTanks — Architecture & Network Protocol

## 1. Script Map (`scripts/`)

| File | Responsibility |
| --- | --- |
| `main.gd` | Core entry point (dedicated server & client), ENet setup, 30 Hz physics tick, `@rpc` thin router, shared runtime state (`~3485` lines) |
| `net_session.gd` | Server seat admission, 90s reconnect grace/restore/expiry & removal; client connect/disconnect, session token, cold-start auto-reconnect & room browser actions |
| `room_lobby_controller.gd` | Server room lobby/team/preset/Tank Forge upgrade RPC logic + client lobby slider, tab & team-count handlers |
| `snapshot_client.gd` | Client `receive_snapshot`, `receive_lifecycle`, `apply_state`, `combat_event`, `damage_number_event`, jitter estimation & world visual interpolation (uses `interp_buffer.gd` for remote tanks & shells) |
| `lag_comp.gd` | Sprint 04 P6 server lag compensation: per-room `1 s` tank position history (`lag_hist`), `vt` validation, rewind (`≤ 200 ms`) / shell fast-forward (`≤ 150 ms`) math, rewound target lookup for shell hit tests |
| `interp_buffer.gd` | Pure static tick-based snapshot interpolation buffer (`~1 s` history, adaptive `80–200 ms` delay, microsecond-precision render clock with `3%` slew cap, `150 ms` max extrapolation then hold) |
| `scope_controller.gd` | Local tank 2D prediction/input sending, directional drive intent, mouse/touch aim, UI input/stick blocking, camera follow, wall cutaway & Scope toggle |
| `spectator_controller.gd` | Death/round-elim spectator targeting & cycling, kill feed, center banners, hit markers, directional hit indicators & local career profile tracking |
| `room_state.gd` | Isolated per-room authoritative state (`code`, `is_private`, `host_id`, `players`, `shells`, `mines`, `bubbles`, `barrels`, `covers`, `repair_pads`, `team_count`, `team_colors`, mode state) |
| `room_manager.gd` | Server room state bind/unbind, room code generation, room creation, public room list, smart spawn & round start, and snapshot packing |
| `combat_sim.gd` | Server-authoritative shell firing, projectile stepping/bouncing, AoE splash, tank damage/kills, and respawning |
| `tank_classes.gd` | Single source of truth for all 9 tank classes (stats, scaling, cooldowns, range, thumbnails) |
| `mode_system.gd` | 11 game modes, player-count gating, team balancing, mutators, Supply Drop, MVP awards |
| `bot_ai.gd` | Server-authoritative AI bots (negative IDs `-1..-7`), 4 difficulty profiles, minimap/objective/team-coop tactics, LOS & obstacle/cover avoidance |
| `cover_system.gd` | Server-authoritative destructible cover (crates & barriers, 3 Arena Layout presets `STD/OPEN/CQB`, reset per round, dash-ram & Artillery lob-over) |
| `repair_pad_system.gd` | Optional server-authoritative Repair Pads (2 pads, Lobby toggle `REPAIR: OFF/ON`, pulsed healing up to 36 HP + 10s recharge) |
| `barrel_system.gd` | Server-authoritative explosive barrels (6 spots, AoE chain reactions, 18s respawn) |
| `bubble_system.gd` | Buff & `?` Mystery Nerf powerup bubbles + frequency presets |
| `map_data.gd` | Arena geometry, ground height, obstacle/terrain collision, spawn points |
| `arena_visuals.gd` | 3D arena meshes, Time of Day lighting (`DAY`/`SUNSET`/`NIGHT`), VFX, barrel & cover 3D views |
| `tank_visuals.gd` | 3D tank models, recoil, shield ring, class proportions, building-matched color palette |
| `hud_builder.gd` | Shared UI styling primitives, desktop main menu construction & top-level `_build_modals_and_hud` / `update_hud` orchestrator (`~1074` lines) |
| `mode_picker_ui.gd` | Shared 11-Mode Picker modal (with live preview & confirm) and 1-tap Tank Class Picker modal |
| `lobby_ui_builder.gd` | Unified 3-tab Match Lobby modal (`PLAYERS`, `MATCH RULES`, `ARENA & EXTRAS`), preset strip, sliders & dirty-checked live lobby HUD updates |
| `settings_ui_builder.gd` | Public Rooms browser, 3-tab Settings & DEV-unlock modals, Leave/Leaderboard overlays, How-to-Play, Tank Stats comparison, Update modal, Reconnect & Loading overlays |
| `match_hud_builder.gd` | In-match HUD (HP/shield/reload/dash, top scoreboard & TAB overlay, hamburger menu, Death Recap, respawn class grid, Forge drawer, spectator bar, minimap, sticks, chat), End-of-Round modal, `update_hud`, `update_debug` & safe-area layout |
| `menu_controller.gd` | Main menu loadout/mode/bot/powerup pickers, settings tab switching, and mobile drawer sheet controllers |
| `mobile_menu_builder.gd` | Mobile-optimized menu & modal layout helpers |
| `menu_tank_preview.gd` | Live 3D tank preview behind main menu / class & color pickers |
| `combat_hud_overlay.gd` | 2D overlay: scope optic ring + vertical pitch offset, hitmarker, directional damage arcs, low-HP vignette |
| `minimap_overlay.gd` | Corner radar minimap & tap-to-expand tactical map |
| `virtual_stick.gd` | Multi-touch virtual sticks with independent finger IDs, deadzone & focus-loss reset |
| `settings_store.gd` | `user://settings.cfg` persistence (schema v3), audio bus volume, HUD layout & custom offset application |
| `hud_layout_editor.gd` | Interactive drag-to-reposition HUD editor overlay (touch + mouse) for `DASH`, `SCOPE`, `CHAT`, and `MINIMAP` |
| `update_manager.gd` | GitHub Releases auto-updater (semver check, Android browser APK link, Windows EXE download & self-replace) |
| `sound_synth.gd` | Procedural 16-bit PCM WAV SFX + WAV asset loader (class-specific cannons, kill confirm, engine loop) |
| `leaderboard_store.gd` | Persistent server-side leaderboard & player profile stats |
| `device_log.gd` | Autoload `DeviceLog`: ring buffer (500 lines), rotating `user://logs/lbtanks.log` (2×256 KB), Godot `Logger` error/warning capture, 64 KB report payload builder, server report storage (`user://reports/`, max 200 files) & 60s rate limit |

---

## 2. Authoritative Networking

- **Transport:** ENet UDP port `2456` (`MAX_CLIENTS = 8` per room, `MAX_ROOMS = 8`)
- **Simulation:** `30 Hz` server physics (`_physics_process`); server alone decides movement, collision, shells, cover/barrel hits, damage, score, and match state.
- **Snapshots:** `~15 Hz` unreliable-ordered (`receive_snapshot`) + reliable lifecycle events (`receive_lifecycle`) on join/leave/kill/round/cover/room-setting changes. Every snapshot includes `st` (monotonic server physics tick, `PROTOCOL_VERSION = 9`).
- **Remote Interpolation Buffer (`scripts/interp_buffer.gd`):** Remote tanks and remote shells keep `~1 s` (`30` ticks) of timestamped snapshots and render at `render_tick = server_clock - delay`, where `delay` adapts smoothly (`25 ms/s` slew) to `clamp(1.5 × snap_interval + jitter, 80, 200) ms` and the server-to-local clock offset slews at `≤ 3%` using microsecond precision (`Time.get_ticks_usec() / 1000.0`). On buffer starvation, extrapolates up to `150 ms` then freezes; respawns/teleports (`> 6 u`) restart the buffer cleanly. Local tank stays on local prediction + progressive deadband reconciliation (`< 15 cm` gentle, `> 1.35 m` fast). DEV MODE debug HUD shows `INTERP <N>ms • BUF <D> | extrap <E>/<F> frames`.
- **Lag Compensation (`scripts/lag_comp.gd`, Sprint 04 P6):** Server records every tank `[tick, p, alive]` per physics tick (ring buffer `30` ticks = `1 s`, per room `lag_hist`, bound like `players`). Client sends `vt` = `interp_render_tick` as 6th `submit_input` arg (`-1` = no clock). On receipt `lag_rw = clamp(recv_tick − vt − oneway, 0, 6 ticks)` (`oneway = min(ping/2, 150 ms)`; future/NaN/negative `vt` → `0`, stale → cap). On fire (humans only), each shell stores `rw` and is fast-forwarded by `oneway` via `CombatSim.step_shell` (current walls/cover/barrels → no tunnelling). Shell-vs-tank hit tests use the target position at `server_phys_tick − rw` (null if dead then); walls, cover, barrels and splash always use the current state. Applies to all shells (normal + sniper/rail), because remote tanks are always shown `oneway + interp delay` in the past. Own shell on the client is rendered from snapshots + lead (≤150 ms), which matches the fast-forwarded server shell.
- **Startup Marker:** `LBPLAYGROUND_READY udp=2456 ...`

### Player Snapshot Tuple
- **Full record (26 fields, indices `0..25`):**
  `[0:pos, 1:yaw, 2:turret, 3:hp, 4:kills, 5:deaths, 6:slot, 7:respawn, 8:shield, 9:seq, 10:throttle, 11:steer, 12:fx, 13:fx_t, 14:name, 15:rematch_ready, 16:dmg_dealt, 17:dmg_taken, 18:healed, 19:ping_ms, 20:color_idx, 21:dash_cd, 22:team, 23:lobby_ready, 24:class_idx, 25:acc_pct]`
- **Slim 15 Hz tuple (15 fields):**
  `[0..13]` + `[14:dash_cd]` → client merges into cached 26-field `targets[id]` record.
- **Static room metadata keys carried forward on slim ticks:**
  `mode`, `bots`, `bdiff`, `humans`, `room`, `priv`, `host`, `pfreq`, `mlen`, `crule`, `ff`, `sd`, `tod`, `mmap`, `lay`, `rpad`, `tc`, `tcol`.
- **Static world arrays (on `include_static`):**
  - `b`: active bubbles `[id, pos, kind, mystery]`
  - `br`: active barrels `[id, pos]`
  - `cv`: living destructible covers `[id, pos, kind, hp, max_hp]`
  - `rpads`: active/recharging repair pads `[id, pos, cd_ratio]` (when `rpad == true`)

### Key Client → Server RPCs (`main.gd`)
- **Rooms:** `request_quick_play`, `request_create_room`, `request_join_room`, `request_room_list`, `request_set_room_privacy`
- **Lobby / Host Settings:** `set_game_mode`, `set_bot_count`, `set_bot_difficulty`, `set_powerup_freq`, `set_match_length`, `set_class_rule`, `set_friendly_fire`, `set_sudden_death`, `set_time_of_day`, `set_minimap_enabled`, `set_arena_layout`, `set_repair_pads_enabled`, `set_team_count`, `set_team_color`, `set_player_team`, `kick_player`, `toggle_lobby_ready`, `request_return_to_lobby`
- **Gameplay:** `submit_input`, `request_dash`, `set_player_class`, `set_player_color`, `send_quick_chat`, `request_rematch`, `request_leaderboard`, `submit_client_report` (≤64 KB, 1/60s per peer → `report_result` returns `R-XXXX` code)

### Server Hardening (`scripts/server_hardening.gd`)
- **Per-peer token-bucket rate limits:** `chat`, `ping`, `preset`, `lobby`, `room_req` (`submit_input` stays on `MAX_INPUT_INTERVAL_MS` so gameplay input is never token-bucket dropped).
- **RPC argument validation:** string length bounds (`name`, `code`, `token`, `mode`, `preset`, `rule`) and finite/bounded `Vector2` checks for `request_team_ping`.
- **Per-IP limits:** `MAX_PEERS_PER_IP = 6`, `MAX_ROOMS_PER_IP = 3` (loopback `127.0.0.1` / `::1` exempted for local testing).
- **Active-match AFK transitions:** `90s` no meaningful input → moved to spectator (`afk_spectator = true`, skipped in respawn loop; returns on meaningful input); `+90s` → kicked. Never counts in lobby, prep timer, or death cooldown.
