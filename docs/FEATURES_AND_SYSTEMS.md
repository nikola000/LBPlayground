# LBTanks — Gameplay Features & Combat Systems

## 1. AI Bots & 4 Difficulties (`scripts/bot_ai.gd`)
- Bots live in `players` under negative peer IDs (`-1, -2, ...`, `MAX_BOTS = 4`) and spawn across all **9 tank classes**.
- **Difficulty profiles (`bot_difficulty` `0..3`, default `2 = HARD`):**
  - **0 — EASY:** `aim_rate=1.9`, `wobble=0.16`, `lead=0.0`, `fire_pause=0.45..0.95s`, `los_range=34m`, `throttle=72%`, ignores powerups.
  - **1 — NORMAL:** `aim_rate=3.0`, `wobble=0.095`, `lead=0.22`, `fire_pause=0.14..0.34s`, `los_range=40m`, `throttle=88%`, grabs bubbles.
  - **2 — HARD (legacy baseline):** `aim_rate=4.0`, `wobble=0.055`, `lead=0.42`, no extra fire pause, `los_range=46m`, `throttle=100%`, full objective & bubble logic.
  - **3 — INSANE:** `aim_rate=5.8`, `wobble=0.018`, `lead=0.72`, `los_range=54m`, `throttle=100%`, uses **Dash** to dodge incoming shells or escape at low HP.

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

## 4. Explosive Barrels (`scripts/barrel_system.gd`)
- 6 tactical spots, `r = 0.72m`, blast radius `6.8m`, damage `24–55` with falloff, chain reactions (capped depth 3), `18s` respawn (blocked if a tank stands on the spot).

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
- **Floating Damage & Heal Numbers:** Reliable server RPC `damage_number_event(pos, amount, kind, shooter_id)` projected from 3D into `combat_hud_overlay.gd` (`kind=0` normal white, `1` crit/powered/bounce gold `!`, `2` splash/mine/barrel orange, `3` Engineer heal green `+`).
- **Class-Distinct Shell Visuals & Trails:** Sniper (`class 3`) fires long electric-cyan rail tracers; Artillery (`class 5`) fires heavy orange mortar shells with a visual parabolic arc and a pulsing red ground **landing danger ring** (`visual_arty_rings`) matching its splash radius; Ricochet (`class 6`) fires neon-lime plasma bolts with lime bounce sparks and a metallic `"ricochet"` ping (`combat_event kind=5`).
- **Dash/Ability Ready Feedback:** When `local_dash_cd` finishes while alive, plays a subtle `"ability_ready"` chime and animates a `0.55s` scale/glow pulse on the `DASH` button. (Synthetic buzzing engine loop remains intentionally disabled.)
