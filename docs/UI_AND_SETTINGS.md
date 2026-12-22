# LBTanks — UI, HUD Layout, Settings & Audio

## 1. Settings Persistence (`scripts/settings_store.gd`)
- File: `user://settings.cfg`
- Current schema: **`SETTINGS_SCHEMA_VERSION = 3`** (upgrading from `<3` resets `master_volume` to `0.50` while preserving player preferences).

| Section / Key | Host Variable | Default | Range / Options |
| --- | --- | --- | --- |
| `camera/preset` | `camera_preset_index` | `0` (`OVER-TURRET`) | `CAMERA_PRESETS` |
| `audio/sound_enabled` | `sound_enabled` | `true` | `bool` |
| `audio/master_volume` | `master_volume` | **`0.50` (50%)** | `0.0..1.0` (slider `0%–100%`, step `5%`) |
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
| `hud/custom_offsets` | `hud_custom_offsets` | `{}` | Dictionary of `Vector2` pixel offsets for `dash`, `scope`, `chat`, `minimap` |
| `hud/custom_scales` | `hud_custom_scales` | `{}` | Dictionary of per-element scale floats (`0.65..1.65`) for `dash`, `scope`, `chat`, `minimap` |
| `player/name`, `color_idx`, `class_idx` | `player_name`, `preferred_*` | `""`, `-1`, `0` | Player identity |
| `match/powerup_freq` | `preferred_powerup_freq` | `"normal"` | `off`/`low`/`normal`/`high` |
| `dev/dev_mode_enabled` | `dev_mode_enabled` | `false` | Shows FPS / ping / network debug panel |

---

## 2. HUD Coordinates & Layout (`scripts/hud_builder.gd`, `scripts/settings_store.gd`)
- Base resolution: `1280×720` safe-area container (`hud_safe`).
- **Top-Center:** `scores_panel` (`x=425..855`). Below it when solo: `solo_practice_bar` (`top=104..144`).
- **Top-Right:** `room_badge_btn` (`offset_left=-336..-178, top=20..72`) directly left of `disconnect_btn` (`-168..-20, top=20..72`). Below them (`top=84..136`): `settings_button` (`-190..-20`) and `chat_button` (`-304..-200`, dynamically shifted left of `minimap` when `TOP-RIGHT` minimap is active). `quick_chat_bar` opens centered at top (`offset_left=-290..290, top=148..204`).
- **Minimap (`SettingsStore.apply_hud_layout`):**
  - Default `TOP-LEFT`: `x=20..(20+148*scale), y=160..(160+148*scale)` — clear of HP bar, `chat_button`, and thumbs.
  - `TOP-RIGHT` or `BOTTOM` selectable in *Settings → Display*; `DASH` & `SCOPE` auto-offset below minimap if on the same side.
  - Can be disabled per room by the Lobby Host via `MAP: ON/OFF` (`mmap` snapshot flag); hides both the corner radar and expanded tactical map overlay.
- **Left-Handed Mode:** Swaps `local_drive` ↔ `local_aim` and moves `dash_button` & `scope_button` to the left edge.
- **Interactive HUD Editor (`scripts/hud_layout_editor.gd`):** Opened via `EDIT HUD` in Settings (moves itself to the top of the `hud` tree on open and locks touch sticks). Lets touch or mouse users drag `DASH`, `SCOPE`, `CHAT`, and `MINIMAP` (`hud_custom_offsets`) and resize each element individually via its bottom-right `↘` corner grip or the top-bar `−` / `+` buttons (`hud_custom_scales`, `65%–165%`), persisted on `SAVE & DONE` and cleared by `RESET` or `RESET HUD`.
- **Touch Controls (`scripts/virtual_stick.gd`):** Independent finger IDs; reset on release outside bounds or focus loss. When **Scope** is active, the visual joystick / `FIRE` button keeps its full `stick_radius` (`82px` × scale) while only the floating trigger zone compacts (`22% × 36%`) and insets from screen corners (`28px` X, `24px` Y, centered resting thumb position) so thumbs trigger reliably without hugging phone edges, leaving the upper/center screen open for touch-drag aiming. The aim stick switches to a `FIRE` button (`fire_only_mode`, fires without shifting aim) by default — configurable via *Settings → Gameplay → `SCOPE STICK: FIRE ONLY / AIM + FIRE`*.

---

## 3. Audio & Procedural SFX (`scripts/sound_synth.gd`)
- Master bus (`AudioServer` bus `0`) controlled by `sound_enabled` and `master_volume` (`linear_to_db`).
- Sound keys: `shoot`, `shoot_2`, `shoot_heavy`, `shoot_sniper`, `shoot_light`, `power_shoot`, `impact`, `impact_2`, `hit`, `kill_confirm`, `boom`, `buff`, `nerf`, `ui_click`, `streak`, `dash`, `engine`.
