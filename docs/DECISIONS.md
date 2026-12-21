# LBTanks — Design & Engineering Decisions Log

> Records **what** was decided and **why**, so future sessions do not accidentally undo intentional choices.

| Date | Topic | Decision | Why |
| --- | --- | --- | --- |
| 2026-10 | Core Networking | Server-authoritative 30 Hz physics, ~15 Hz snapshots, ENet UDP `2456` | Prevents client cheating and keeps mobile bandwidth light |
| 2026-10 | Spawn Protection | Translucent shield ring, **never** flash tank visibility | Flashing visibility caused visual confusion and looked like a render bug |
| 2026-12 | Quick Play vs Rooms | Quick Play always joins/creates public `FFA`; other 9 modes live in Custom/Private rooms | Keeps Quick Play instant and avoids dead queues or uneven team modes with <4 players |
| 2026-12 | Tank Balance & Range | 9 distinct classes; Sniper (`56m`) & Artillery (`50m`) outrange regular tanks (`16–38m`) with scaled DPS/HP | Gives long-range classes clear identity without making them oppressive in duels |
| 2026-12 | Tank Colors | Harmonized 8-color palette matched to Labudovo Brdo buildings | Better visual cohesion with the urban arena while keeping tanks readable |
| 2026-12 | Scope Panning | Vertical scope pan shifts camera & optic reticle only — does **not** alter `local_turret_yaw` | Easier long-range spotting/aiming without breaking flat-plane aiming consistency |
| 2026-12 | Time of Day | Synced at Lobby/Room level by Host (local preview only when disconnected) | All players in a match share identical lighting & visibility |
| 2026-12 | Room Badge & Leave | Room code badge placed left of `LEAVE ROOM` (not under `DASH`) + `LEAVE ROOM?` confirmation dialog | Eliminates overlap with `DASH` and prevents accidental disconnects on mobile |
| 2026-12 | Audio Volume | Master Volume slider in Settings, **default `50%`** (schema v3) | Full 100% was too loud on first launch on phones and PC headsets |
| 2026-12 | AI Bot Difficulties | 4 levels (`EASY / NORMAL / HARD / INSANE`), with original bot mapped to **`HARD`** | Gives beginners an approachable ramp while keeping existing challenge intact + adding an Ace tier |
| 2026-12 | Destructible Cover | 10 crates/barriers per round, **reset only at start of each round** (no mid-round respawn) | Arena dynamically opens up during a match; Artillery can lob over low cover |
| 2026-12 | Default Minimap Pos | Default `TOP-LEFT` (below HP bar), customizable to `TOP-RIGHT` or `BOTTOM` + HUD size/opacity/left-handed | Keeps minimap clear of thumbs and top-center score bar on phones |
| 2026-12 | Documentation Hub | `docs/INDEX.md` + focused `docs/*.md` updated on every change; new topics get a new file + index entry | Avoids burning tokens grepping 5,000-line scripts every session |
| 2026-12 | App Display Name | Renamed Android/Windows app display name from `LBTanks Test` to `LB Tanks` (kept `org.lbplayground.lbtanks.test` package ID) | Clean player-facing name while preserving seamless in-place Android updates |
| 2026-12 | Lobby No-Minimap Rule | Host-authoritative `MAP: ON/OFF` (`mmap`) toggle in Lobby disables corner radar and expanded map for all players in the room | Enables stealth / hardcore matches without radar |
| 2026-12 | Quick Chat Button Placement | Moved `CHAT` to top-right row left of `SETTINGS` (auto-shifting left if `TOP-RIGHT` minimap is active) and centered `quick_chat_bar` at top | Eliminates overlap with the default `TOP-LEFT` minimap across all HUD presets |
| 2026-12 | Adaptive WAN Jitter Smoothing | Added EMA `net_jitter_ms` estimator, `55 ms` burst-dt floor for velocity calculation, adaptive remote/shell lead, and `<15 cm` gentle local reconciliation | Eliminates packet-burst velocity spikes and micro-rubberbanding on mobile 4G/5G without compromising server authority |
| 2026-12 | Modularization & Git Hygiene | Extracted `update_manager.gd` and `menu_controller.gd` from `main.gd` (~454 lines removed); tracked project `.import`/`.uid` files and ignored `docs/*.import` | Keeps `main.gd` maintainable without breaking signal wiring, and keeps Godot 4.7 UID/import metadata clean in git |
| 2026-12 | Combat Juice (Phase A) | Added 2D-projected floating damage/heal numbers (`damage_number_event`), class-distinct shell tracers, Artillery parabolic arc + pulsing ground landing ring, Ricochet bounce sparks/ping, and Dash-ready chime/pulse | Sharp combat readability across all 9 classes with zero 3D font overhead on Android and no extra 15 Hz snapshot payload |
| 2026-12 | Arena Presets & Repair Pads (Phase B) | Added host-authoritative Lobby `ARENA: STD/OPEN/CQB` layout preset and opt-in `REPAIR: OFF/ON` toggle (2 pads, 36 HP burst + 10s CD) | Gives instant tactical map variety and optional contested heal zones without altering default classic rules |
| 2026-12 | 2–4 Teams & Building Colors (Phase C) | Supported 2–4 teams (`tc`) in TDM/Capture with per-team Labudovo Brdo building colors (`ZUTE/PLAVE/CRVENE/ZELENE`, `tcol`), interactive Lobby team picker, Host Kick, and Share Invite | Lets local friend groups form neighborhood building squads (up to 4 teams) and manage rooms cleanly |
| 2026-12 | Drag-to-Reposition HUD Editor (Phase D) | Added `hud_layout_editor.gd` overlay (`EDIT HUD`) storing per-element pixel offsets (`hud_custom_offsets`) in `settings.cfg` | Gives players full ergonomic control on any phone aspect ratio while preserving preset defaults and one-tap reset |
| 2026-12 | Deep Refactor & Regression Tests (Phase E) | Extracted `combat_sim.gd` and `room_manager.gd` from `main.gd` (~393 lines removed) and expanded `tests/release_checks.gd` to 29 assertions covering Phases A–D | Keeps `main.gd` lean and guarantees automated regression coverage on every `verify.ps1` run |
