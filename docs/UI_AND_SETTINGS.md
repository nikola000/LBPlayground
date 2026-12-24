# LBTanks — UI, HUD Layout, Settings & Audio

## 1. Settings Persistence (`scripts/settings_store.gd`)
- File: `user://settings.cfg`
- Current schema: **`SETTINGS_SCHEMA_VERSION = 3`** (upgrading from `<3` resets `master_volume` to `0.50` while preserving player preferences).

| Section / Key | Host Variable | Default | Range / Options |
| --- | --- | --- | --- |
| `camera/preset` | `camera_preset_index` | `0` (`OVER-TURRET`) | `CAMERA_PRESETS` |
| `audio/sound_enabled` | `sound_enabled` | `true` | `bool` |
| `audio/master_volume` | `master_volume` | **`0.50` (50%)** | `0.0..1.0` (slider `0%–100%`, step `5%`) |
| `audio/music_volume` | `music_volume` | **`0.40` (40%)** | `0.0..1.0` (`Music` bus, slider `0%–100%`, step `5%`, independent of SFX) |
| `controls/haptic_enabled` | `haptic_enabled` | `true` | `bool` (Android/mobile vibration) |
| `controls/stick_deadzone` | `stick_deadzone` | `0.12` | `0.06..0.25` |
| `controls/scope_stick_fire_only` | `scope_stick_fire_only` | `true` | `true` = `FIRE ONLY` in scope, `false` = `AIM + FIRE` (legacy) |
| `visuals/aim_guide_enabled` | `aim_guide_enabled` | `false` | `bool` |
| `visuals/camera_shake_enabled` | `camera_shake_enabled` | `true` | `bool` |
| `visuals/time_of_day` | `time_of_day_idx` | `0` (`DAY`) | `0=DAY`, `1=SUNSET`, `2=NIGHT` (synced by lobby when connected) |
| `hud/minimap_pos` | `minimap_pos_idx` | **`0` (`TOP-LEFT`)** | `0=TOP-LEFT`, `1=TOP-RIGHT`, `2=BOTTOM` |
| `hud/scale` | `hud_scale` | `1.0` | `0.75..1.30` (slider `75%–130%`) |
| `hud/opacity` | `hud_opacity` | `0.92` | `0.45..1.0` (slider `45%–100%`) |
| `hud/left_handed` | `left_handed_hud` | `false` | `false=RIGHT-HAND`, `true=LEFT-HAND` |
| `hud/custom_offsets` | `hud_custom_offsets` | `{}` | Dictionary of `Vector2` pixel offsets for `dash`, `scope`, `chat`, `minimap`, `drive`, `aim` |
| `hud/custom_scales` | `hud_custom_scales` | `{}` | Dictionary of per-element scale floats (`0.65..1.65`) for `dash`, `scope`, `chat`, `minimap`, `drive`, `aim` |
| `player/name`, `color_idx`, `class_idx` | `player_name`, `preferred_*` | `""`, `-1`, `0` | Player identity |
| `match/powerup_freq` | `preferred_powerup_freq` | `"normal"` | `off`/`low`/`normal`/`high` |
| `dev/dev_mode_enabled` | `dev_mode_enabled` | `false` | Locked behind developer access code (`LB2026`); once unlocked, persists until tapped to lock, enabling `DEBUG OVERLAY` in the `☰` menu and unlocking all 11 modes & 9 tank classes |

---

## 2. HUD Coordinates & Layout (`scripts/hud_builder.gd`, `scripts/settings_store.gd`)
- Base resolution: `1280×720` safe-area container (`hud_safe`).
- **Top-Center:** `scores_panel` (`x=425..855`). (`solo_practice_bar` removed in Sprint 05 P1 so it never overlaps `killer_banner`; bots and tank switching live in Lobby and the `☰` menu.)
- **Top-Right (`hud_menu_btn` + `hud_menu_panel`):** Consolidated into a single `56×56` **`☰`** hamburger button (`-76..-20, top=20..76`) with `chat_button` (`-184..-88, top=22..74`, auto-shifted left when `TOP-RIGHT` minimap is active). Tapping `☰` opens `hud_menu_panel` containing Room Code copy badge (`room_badge_btn`), `GAME LOBBY` (`hud_menu_lobby_btn`), `SETTINGS` (`settings_button`), `DEBUG OVERLAY` (`debug_button`, visible only when DEV mode is unlocked), `SEND REPORT` (`hud_menu_report_btn`), and `LEAVE ROOM` (`disconnect_btn`). Both `hud_menu_btn` and `hud_menu_panel` are explicitly moved after combat HUD controls (`scope_button`, `dash_button`, `chat_button`, sticks, Forge drawer) and before `HudModalBackdropScrim` so Godot 4 GUI hit-testing matches visual `z_index` order (preventing `SETTINGS` from triggering `SCOPE` underneath). `quick_chat_bar` opens centered at top (`offset_left=-290..290, top=148..204`).
- **Circular Action Button (`dash_button`):** `86×86` circular button (`corner_radius=999`, cyan ring border + live radial cooldown `ring_overlay`) positioned in the lower-right combat zone above the Aim/Fire stick (mirrored left in Left-Handed mode), with `scope_button` (`92×46`) tucked cleanly above it. Both remain draggable & resizable in `EDIT HUD`.
- **Minimap (`SettingsStore.apply_hud_layout`):**
  - Default `TOP-LEFT`: `x=20..(20+148*scale), y=188..(188+148*scale)` — dynamically pushed below `TopHudPanel` (`+8px`) so it never overlaps `connection_label` or `shield_bar`, while staying clear above `local_drive` on 720p.
  - `TOP-RIGHT` or `BOTTOM` selectable in *Settings → Display*; `DASH` & `SCOPE` auto-offset below minimap if on the same side.
  - Can be disabled per room by the Lobby Host via `MAP: ON/OFF` (`mmap` snapshot flag); hides both the corner radar and expanded tactical map overlay.
- **Left-Handed Mode:** Swaps `local_drive` ↔ `local_aim` and moves `dash_button` & `scope_button` to the left edge.
- **Interactive HUD Editor (`scripts/hud_layout_editor.gd`):** Opened via `EDIT HUD` in Settings (moves itself to the top of the `hud` tree on open and locks touch sticks). Lets touch or mouse users drag and resize `DASH`, `SCOPE`, `CHAT`, `MINIMAP`, `DRIVE STICK`, and `AIM / FIRE` via their bottom-right `↘` corner grip or top-bar `−` / `+` buttons (`hud_custom_offsets` & `hud_custom_scales`, `65%–165%`), persisted on `SAVE & DONE` and cleared by `RESET` or `RESET HUD`.
- **Touch Controls (`scripts/virtual_stick.gd`):** Independent finger IDs; reset on release outside bounds or focus loss. Each stick uses `touch_guard` (`_is_stick_touch_blocked`) so taps on overlapping HUD drawers/buttons (`forge_drawer`, `quick_chat_bar`, `dash_button`, `scope_button`, `chat_button`, `minimap`, etc.) or any open modal never activate a stick underneath.
  - **Normal mode:** Drive trigger zone `34% × 52%`, Aim+Fire trigger zone `30% × 48%`, visual radius `82px` × scale.
  - **Scope mode:** Keeps full visual `stick_radius` (`82px` × scale). Drive trigger zone compacts to `25% × 42%` (`24px` inset from edges); right stick defaults to a compact fixed `FIRE` button (`~192×192px` at natural thumb position, leaving ~80% of screen open for touch-drag aiming), or `25% × 42%` when *Settings → Gameplay → `SCOPE STICK: AIM + FIRE`* is selected.
- **Main Menu & Shared Mode Picker Modal (`scripts/hud_builder.gd`, `scripts/mobile_menu_builder.gd`, `scripts/menu_controller.gd`):**
  - Both PC Main Menu Match Setup and Mobile `mobile_match_sheet` display a single prominent **Active Mode Card** (mode SVG icon, name, category/min-players, description, and `CHANGE MODE (11) ▸`), keeping the Mobile Match Setup drawer ~468px tall (zero overflow/scrolling needed on 720p landscape phones).
  - Clicking the Active Mode Card, `CHANGE MODE (11) ▸`, or Lobby `MODE: ... ▾` opens the **same shared `mode_picker_modal`** (built inside `_build_modals_and_hud` so it is guaranteed present on both Mobile and PC, ~470px tall so all 11 modes fit without scrolling on 720p phones, with tap-outside-to-close), displaying all **11 modes at once** in 3 clearly labeled rows (`SOLO (4)`, `TEAMS (4)`, `PARTY (3)`), each with its unique `assets/ui/icon_mode_<id>.svg` vector icon.
- **Tank Class Icons, Respawn/Spawn-Swap Bar & Spectator Bar:**
  - Enlarged tank thumbnail icons across Desktop Main Menu (`74×48px`), Mobile Loadout Modal (`78×54px`), and the in-game `respawn_class_bar` (`72×46px` on mobile 5-col grid, `66×42px` on desktop 9-col row).
  - `respawn_class_bar` is hidden in locked-class modes (`evolution`, `forge`, non-`all` `class_rule`), and appears both during death cooldown (`CHOOSE NEXT TANK:`) and at spawn until the player moves `>1.5m` or fires (`SWITCH TANK (MOVE TO LOCK):`).
  - `spectate_bar` sits cleanly above the bottom minimap (`offset_top=-226..-180`) with a dark glass pill displaying `CAM: Name (CLS) • HP [i/n]` and `44px` `< PREV` / `NEXT >` buttons; round-eliminated players (`LTS` / Sudden Death) see `SPECTATING ROUND` instead of a countdown.
- **Fixed-Size Lobby Modal & Shared HUD Modal Scrim (`lobby_panel`, `end_panel`, `leave_confirm_panel`, `leaderboard_panel`):** `lobby_panel` is locked to a consistent `860×560` size with a scrollable player roster and a fixed `38px` team-color slot (`Solo mode — individual tank colors` placeholder in solo modes), with non-applicable buttons dimmed in place. All four `hud_safe` modals share a full-screen `HudModalBackdropScrim` (`MOUSE_FILTER_STOP`) so taps never leak to `minimap` or HUD buttons behind them, and `_is_blocking_ui_open()` automatically locks both touch sticks and blocks minimap/scoreboard expansion whenever any modal is open.
- **Boot Splash (`project.godot`):** `boot_splash/stretch_mode=4` (Keep Aspect Covered) matches the fullscreen loading screen seamlessly without a 16:9→20:9 jump; Android background color unified to `#0d1726`.

---

## 3. Audio & Procedural SFX / Music (`scripts/sound_synth.gd`, `scripts/music_manager.gd`)
- Master bus (`AudioServer` bus `0`) controlled by `sound_enabled` and `master_volume` (`linear_to_db`).
- Dedicated `Music` bus (routed to `Master`) controlled by `music_volume` (default `40%`, `MUSIC` slider placed beside `VOL` in *Settings → Gameplay*) and muted when `SOUND: OFF` or `music_volume == 0`.
- Procedural seamless loops (`0 MB` in APK, `16 kHz` 16-bit mono WAV, `1.2 s` crossfade): `menu` (A minor 88 BPM), `match` (D minor 124 BPM), `intense` (D minor 146 BPM, last `30 s` or sudden death).
- Sound keys: `shoot`, `shoot_2`, `shoot_heavy`, `shoot_sniper`, `shoot_light`, `power_shoot`, `impact`, `impact_2`, `hit`, `kill_confirm`, `boom`, `buff`, `nerf`, `ui_click`, `streak`, `dash`, `engine`.

---

## 6. Unified Match Lobby & Mode Picker (Identical on Phone & PC)
- **Unified Tabbed Match Lobby (`lobby_panel`):** Fixed `900×640` centered modal (`GROW_DIRECTION_END`, `clip_contents = true`) with dirty-checked HUD updates, cached mode icon textures (`lobby_icon_cache`), `≥ 44px` phone touch targets across all header/tab/preset/rule/roster buttons, and `MOUSE_FILTER_PASS` on scrollable roster rows (`lobby_roster_scroll`) so Android finger-drag scrolling works cleanly.
  - **Header:** Room `#CODE • PUBLIC/PRIVATE`, `COPY`, `PUBLIC/PRIVATE` toggle.
  - **Mode Summary Strip:** Mode icon, live summary (`MODE • TIME • TARGET • BOTS`), rule/player-count subtitle, and `CHANGE MODE ▾` button.
  - **3 Tabs:** `PLAYERS (N)` (roster, team colors, `SWAP TEAM`, `FILL BOTS`), `MATCH RULES` (2×2 touch-card grid: independent `TIME LIMIT` slider `OFF / 1m–20m` + `−`/`+` + `ON/OFF` toggle, independent `TARGET` slider per mode + `−`/`+` + `ON/OFF` toggle, `AI BOTS & DIFFICULTY`, `SUDDEN DEATH` & `POWERUPS`), and `ARENA & EXTRAS` (2-col grid: Arena Layout, Sky, Minimap, Repair Pads, Classes, Teams, Friendly Fire).
  - **Persistent Footer:** `READY TO START (x/y)`, `CLASS` (opens the 9-tank `class_picker_modal`), `INVITE`, `LEAVE`.
- **Mode Picker with Live Preview & Confirm (`mode_picker_modal`):** Fixed `960×520` modal shared by both Main Menu and Match Lobby. Left 60% shows all 11 modes grouped by `SOLO` / `TEAMS` / `PARTY` with enlarged `62×62` icons; tapping a card updates the Right 40% **Preview Card** (`68×68` icon, title, category/player badge, How to Play description, and 4 rule chips: Win, Respawn, Prep Phase, Classes). Mode is only committed and modal closed when tapping **`✓ CONFIRM <MODE>`**.
- **Lobby & Post-Match Tank Class Picker (`class_picker_modal`):** Fixed `920×510` 3×3 visual tank picker modal (`z_index = 46`, blocks touch sticks) with `104×72` tank thumbnails, class names, roles, and compact HP/DMG/Range stats for 1-tap selection instead of cycling.
- **In-Game Quick Class Switcher (`respawn_class_bar`):** Unified 5×2 grid (`116×96` cards, `96×64` tank icons) raised above `local_drive` & `local_aim` (`z_index = 15` + child order) so the bottom-left **Ricochet** card is never swallowed by the drive joystick.
- **Touch Button Feel & Main Menu Polish:** `_wire_btn_feel` uses press-down (`0.97`) -> `Vector2.ONE` only (no hover scale-up that gets stuck enlarged on Android touch); `mobile_loadout_sheet` compacted to fit cleanly without shifting left tank stats; Main Menu consolidated to a single `CREATE ROOM` button (host toggles Public/Private inside Lobby).
- **Main Menu Career Profile Badge & Modal (`mobile_menu_builder.gd`, `profile_store.gd`):** Top-right Main Menu header includes a gold-accented `profile_badge_btn` (`K/D X.X • NW • TOP TANK` or `PROFILE • NEW`). Tapping opens the centered `profile_modal` (`700px` sheet) with a 3×2 KPI grid (`TOTAL KILLS`, `DEATHS`, `K/D RATIO`, `WINS / MATCHES`, `BEST STREAK`, `TOTAL DAMAGE`), Top 3 Tanks breakdown, and 2-tap `RESET STATS` confirmation.
- **Expanded Minimap Team Ping Hint (`minimap_overlay.gd`):** In active team modes, tapping the expanded minimap immediately places a team-only tactical ping and closes the map; footer hint switches to `TAP MAP TO PING TEAM | TAP OUTSIDE TO CLOSE`.
- **1-Tap Lobby Presets (`MATCH RULES` tab, Sprint 02 P5):** Compact 3-button preset strip (`CLASSIC`, `TURBO CHAOS`, `HARDCORE`) at the top of the Lobby `MATCH RULES` tab (host-only, disabled for non-host, dirty-checked active highlight via `ModeSystem.detect_lobby_preset`).
- **Mobile Performance & Battery Controls (`Settings → Display`, Sprint 02 P5):** Added 2-column performance row under `TIME OF DAY`:
  - `FPS LIMIT: 60 FPS` / `30 FPS` (`display/fps_limit`, applies `Engine.max_fps` on client builds).
  - `GRAPHICS: HIGH` / `LOW` (`display/graphics_low`, disables directional shadows + world fog via `ArenaVisuals.apply_graphics_quality` and halves smoke puff count on LOW).
- **`SEND REPORT` Diagnostics Button (`Settings → Display` & Hamburger Menu, Sprint 04 P2):** Paired beside `DEV MODE` in a single row (zero extra panel height) and also accessible from the `☰` menu; sends the last `≤ 64 KB` of `DeviceLog` over ENet and displays the returned `R-XXXX` code.
- **Ranks & Skins (Tank Loadout, Lobby, Scoreboard & Kill Feed, Sprint 04 P9):** Compact 3×2 `SKIN` selector below `TANK COLOR` (`Matte`, `Urban Camo`, `Hazard Stripes`, `Carbon`, `Gold Trim`, `LB Yellow`) with live 3D hangar preview, locked hint, and local rank badge (`[RCT]` → `[GEN]`, 10 tiers from XP). Rank tags display next to player names in Match Lobby, Scoreboard, and Kill Feed.
- **Touch Aim Assist & Per-Class Screen Shake (`Settings → Gameplay`, Sprint 04 P7, `scripts/aim_assist.gd`):**
  - `AIM ASSIST: OFF / LOW / MEDIUM` (`controls/aim_assist_mode`, default `LOW` on mobile, `OFF` on PC; paired beside `SCOPE STICK` in one row with zero extra panel height). Client-only touch-stick assist within a `±8°` cone, obeying weapon range, LOS (buildings/terrain), team filter (ignores teammates in team modes and Forge Teams), and cloaked/dead guards; automatically disabled when scope zoom exceeds `50%`. Never modifies mouse/arrow aim or server authority.
  - `SCREEN SHAKE: OFF / LOW / FULL` (`visuals/camera_shake_mode`, migrated cleanly from legacy `visuals/camera_shake_enabled`, kept in sync). Scales recoil/hit/explosion shake per mode (`0 / 0.45 / 1.0`), per tank class (`Scout 0.62×` → `Medium 1.0×` → `Brawler 1.30×` → `Heavy 1.45×` → `Artillery 1.65×`), and by explosion proximity (`28m` / `24m` falloff).
- **Auto-Reconnect Overlay (`hud_builder.gd`):** Centered glass modal (`reconnect_overlay`, `z_index = 60`) displayed above both Main Menu and HUD while auto-reconnecting after a drop or cold-start reopen, showing remaining grace countdown (`Returning to Room #XXXX... (84s)`) and a `CANCEL & MAIN MENU` button.
- **First-Launch Onboarding & Live-Match Tutorial (`scripts/tutorial_controller.gd`, Sprint 04 P10):** On first launch (`meta/onboarding_seen == false`), displays compact `tutorial_offer_panel` (`Quick 30s practice?`, `SKIP` / `TUTORIAL (30s)`), also reopenable anytime from *Settings → Match* beside `HOW TO PLAY`. Launches a **real private FFA room with 1 `EASY` bot** (`pending_room_action = "tutorial"`, `CLASS_SCOUT`, powerups `off`, auto-starts past Lobby via `set_bot_difficulty(0)` + `toggle_lobby_ready`) so physics, aiming, shells, camera, and HUD are 100% identical to real gameplay with zero duplicated simulation code. Overlays a non-blocking pulsing highlight ring/arrow (`TutorialHighlightOverlay`, `MOUSE_FILTER_IGNORE`), a compact top banner (`390px`), 4 action-gated steps driven by real match events (`MOVE → AIM → FIRE → DASH`), `EXIT` button, and a completion card (`RETRY` / `PLAY NOW`). Career Profile stat recording and 90s auto-reconnect session saving are bypassed while `tutorial_active == true`.
- **Garage / Tank Switching Flow (Option C):** The automatic `respawn_class_bar` popup is disabled during active matches so nothing obscures spawn or death. `class_picker_modal` (`GARAGE — SELECT TANK`) now uses preview-then-confirm (`CONFIRM` / `CONFIRM & DEPLOY` / `CANCEL`). Mid-match players can open **Hamburger → `CHANGE TANK`** anytime to queue their next respawn without pressure, or tap **`CHANGE TANK (PAUSE RESPAWN)`** under the Death Recap card (non-LTS) which invokes `set_deploy_hold(true)` so the server pauses their respawn for up to `30s` until they confirm or close.
- **Leave Room Avoid-Rejoin & Cold-Start Reconnect Prompt:** Explicitly leaving a room via `LEAVE ROOM` clears `last_session.cfg`, records `last_left_room_code` for `60s`, and passes `avoid_code` in `request_quick_play` so pressing `PLAY` does not drop the player right back into the same open public room (still joinable via Room Browser or code). On cold start within the `90s` grace window after an unintentional exit/crash, the Main Menu displays a **`RECONNECT TO MATCH?`** prompt (`NO` / `RECONNECT`) with remaining grace time instead of auto-hijacking the menu; in-match network drops still auto-reconnect with `CANCEL & MAIN MENU`.
- **Clean Touch HUD, Circular Scope Icon & Separate Fire Button (`scripts/fire_button.gd`, `scripts/match_hud_builder.gd`, `scripts/settings_store.gd`):**
  - Removed the `MOVE` and `AIM + FIRE` text labels above the virtual sticks for a cleaner combat HUD.
  - Replaced the rectangular `SCOPE` button with a circular `74×74` icon button (`scope_button`, `text = ""`) drawing a procedural sniper-scope reticle icon with golden active glow.
  - Added `FIRE: AIM STICK / SEPARATE BUTTON` (`controls/separate_fire_button`, default `false`) in **Settings → Gameplay**. When enabled outside Scope-FIRE-ONLY mode, the right stick aims only (no firing) and a dedicated circular **`FireButton`** (`92×92`, procedural angled bullet/shell icon, independent multi-touch `touch_index`, movable/resizable in the HUD Layout Editor) handles firing.
- **Sprint 05 P1 — HUD, Minimap, Settings & Icon Cleanup:**
  - Lowered `TOP-LEFT` minimap default Y from `160px` to `188px` (dynamically floored at `TopHudPanel` bottom + `8px`) so `connection_label` and `shield_bar` never overlap.
  - Removed `solo_practice_bar` (`BOTS`, `AI`, `CLASS`) so it never overlaps Death Recap (`killer_banner`); bots and tank switching stay in Lobby and `☰` menu.
  - Renamed Settings tab 0 from `MATCH` to **`GUIDE`** and removed duplicate match controls (`MODE`, `AI BOTS`, `TANK CLASS`, `POWERUPS`, `OPEN MATCH LOBBY`, `LEADERBOARD`), keeping **`TUTORIAL (30s)`**, **`HOW TO PLAY`**, **`TANK DETAILS`**, and **`CHECK FOR UPDATES`** (manual trigger with up-to-date/failure feedback modal).
  - Hidden `CAMERA` (`camera_mode_btn`) and `DEADZONE` (`deadzone_btn`) in *Settings → Gameplay* outside DEV mode (remain visible when `dev_mode_enabled == true`).
  - Removed redundant `HELP` button (`how_to_btn`) from the Main Menu header and replaced `assets/ui/icon_settings.svg` with a mathematically symmetric 8-tooth gear centered at `(32, 32)`.
  - Removed hardcoded mode count from `CHANGE MODE (11) ▸` → **`CHANGE MODE ▸`**.
  - Added `4.0s` auto-clear (`menu_status_clear_timer` / `set_menu_status_transient`) for transient Main Menu status messages (`Disconnected.`, `Left room.`, etc.).
