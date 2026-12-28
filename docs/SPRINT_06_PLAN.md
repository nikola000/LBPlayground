# Sprint 06 Plan — Progression Polish, Leaderboard Restoration & Tactical Combat Juice

**Status:** In Progress (`feat/sprint06-progression-and-juice`, base `v1.0.43` / `code 63`)

## Pre-Sprint Audit (What Already Exists)
Before building, the codebase was audited to avoid duplicating existing systems:
- **Already built:** `ProfileStore` (kills, deaths, K/D, wins/matches, best streak, total damage, top 3 classes), `ProgressionSystem` (10 XP ranks + 6 achievement skins), `LeaderboardStore` + `leaderboard_panel` + RPCs (orphaned when Settings tab was cleaned up in Sprint 05 P1), `end_panel` MVP/DMG/HEALED table, floating damage/heal numbers, crit/shield/low-HP hit markers, rear-hit warning glow, per-class screen shake, low-HP tank engine smoke (`_update_damage_smoke`), burnt tank wrecks, and MultiMesh track marks.
- **Gaps & bugs targeted by Sprint 06:**
  1. `profile_modal` has no XP rank progress bar, no skin unlock progress milestones, and no recent match history.
  2. `leaderboard_panel` has no UI button to open it, and `LeaderboardStore.record_match` only checks teams 1–2 (missing teams 3–4).
  3. `end_panel` does not show match XP earned, rank progress / rank-up, or skin unlock callouts.
  4. Objective/team modes lack off-screen directional edge indicators (flags, VIP, capture/KOTH zone, Boss, Team Pings, wounded allies for Engineers).
  5. `_update_damage_smoke` emits smoke on hidden cloaked enemy tanks, leaking their position.

---

## P1 — Profile XP Bar, Skin Milestones & Last-5 Match History
- **`scripts/profile_store.gd` (`PROFILE_SCHEMA_VERSION = 2`):**
  - Add `recent_matches` array (max 5 entries, newest first): `{mode, class_idx, won, kills, deaths, dmg, xp}`.
  - Extend `record_match_result` (backwards-compatible optional `summary: Dictionary = {}`) to prepend a match record and cap at 5 entries; persist in `user://profile_stats.cfg`.
  - Add `skin_milestone_rows(stats)` helper returning progress `(current, target, unlocked)` for all 5 unlockable skins.
- **`scripts/mobile_menu_builder.gd` & `scripts/spectator_controller.gd`:**
  - Upgrade `profile_modal` with a compact 2-tab toggle (**`OVERVIEW`** | **`HISTORY & GOALS`**), keeping modal height mobile-safe (`≤ 620px`) with `≥ 44px` touch targets.
  - **`OVERVIEW` tab:** Nickname editor + **Rank & XP Progress Bar** (`[RANK] Name • XP / Next XP`) + 3×2 KPI grid + Top 3 Tanks.
  - **`HISTORY & GOALS` tab:** **Last 5 Matches** rows (`WIN`/`LOSS`, Mode, Class, `K/D`, `DMG`, `+XP`) + **Skin Milestones** progress list (`current/target` or `✓ UNLOCKED`).

## P2 — Post-Match Progression Summary & Leaderboard Restoration
- **`scripts/leaderboard_store.gd`:**
  - Fix `record_match` to use `ModeSystem.win_id_to_team(win_id)` so 3-team and 4-team winners receive ranked wins.
- **`scripts/match_hud_builder.gd` & `scripts/spectator_controller.gd`:**
  - Track round-start XP / rank / unlocked skins and compute match XP (`kills*10 + (50 if won) + int(dmg/100)`), rank-up, and newly unlocked skins when a round finishes.
  - Display a compact gold/cyan **Progression Strip** on `end_panel` (`+XX XP • [RANK] (XP/NEXT)` + `RANK UP!` / `SKIN UNLOCKED!` callouts).
  - Add a **`LEADERBOARD`** button to `end_panel` action row and **`☰` Hamburger Menu** (`hud_menu_panel`) when connected so players can open `leaderboard_panel` again.

## P3 — Off-Screen Tactical Edge Indicators & Combat Juice Polish
- **`scripts/combat_hud_overlay.gd`:**
  - Add lightweight 2D **Off-Screen Tactical Edge Indicators** (clamped to safe screen perimeter with directional arrow, color pill, and distance in meters):
    - CTF Flags (friendly/enemy flags when off-screen)
    - VIP (allied VIP / enemy VIP)
    - Capture Zone / KOTH Active Hill
    - Boss / Juggernaut target
    - Active Team Tactical Pings (`minimap_pings` / team pings)
    - Wounded Teammates (`hp <= 45%`) when local player is an **Engineer**
- **`scripts/main.gd`:**
  - Fix `_update_damage_smoke` to skip any tank whose visual `root.visible == false` (prevents leaking cloaked Sniper position).
  - Add a subtle golden-green `kill_flash` edge pulse in `combat_hud_overlay.gd` triggered on local kill confirmation for punchier elimination feedback.

## Exit Gate
- Unit & UI checks added in `tests/release_checks.gd` / `tests/p9_progression_checks.gd`.
- `tools/verify.ps1` passes 100% (`ALL_SCRIPTS_CLEAN`, `check_project.py`, all 14 headless test suites incl. `UI_PHONE_CHECKS` across all 4 resolutions, `SOLO_TEST`, `test_local.py`).
- Docs updated: `docs/INDEX.md`, `docs/UI_AND_SETTINGS.md`, `docs/FEATURES_AND_SYSTEMS.md`, `docs/DECISIONS.md`.
