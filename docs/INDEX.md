# LBPlayground / LBTanks — Master Documentation Index

> **Start here before searching the codebase.** Every subsystem, stat table, protocol layout, and ops command is documented in the focused files below.

- **Product:** LBPlayground (platform) / **LBTanks** (3D multiplayer tank game, Godot 4.7.2 / GDScript)
- **Current Version:** `v1.0.43` (`version/code=63`, branch `main`)
- **Repository & Releases:** https://github.com/nikola000/LBPlayground (`releases/latest`)
- **Live Server:** `87.106.165.69:2456` (ENet UDP, 30 Hz authoritative physics, ~15 Hz snapshots)

---

## Quick Routing Table

| If you are working on… | Read this file | Primary code files |
| --- | --- | --- |
| Scripts overview, ENet protocol, snapshot fields, RPCs | [ARCHITECTURE.md](ARCHITECTURE.md) | `scripts/main.gd`, `scripts/room_state.gd` |
| 9 Tank classes, HP, DPS, range, specials, balance | [TANK_CLASSES.md](TANK_CLASSES.md) | `scripts/tank_classes.gd`, `scripts/tank_visuals.gd` |
| 11 Game modes (incl. Tank Forge), mutators, teams, lobby & rooms | [GAME_MODES.md](GAME_MODES.md) | `scripts/mode_system.gd`, `scripts/room_state.gd`, `scripts/upgrade_system.gd` |
| Bots (4 difficulties), Solo Practice, Destructible Cover, Barrels, Bubbles, Scope, Spectator, Auto-Updater | [FEATURES_AND_SYSTEMS.md](FEATURES_AND_SYSTEMS.md) | `scripts/bot_ai.gd`, `scripts/cover_system.gd`, `scripts/barrel_system.gd`, `scripts/bubble_system.gd` |
| UI, HUD layout, Minimap, Touch controls, Settings schema, Audio & SFX | [UI_AND_SETTINGS.md](UI_AND_SETTINGS.md) | `scripts/hud_builder.gd`, `scripts/settings_store.gd`, `scripts/sound_synth.gd`, `scripts/virtual_stick.gd` |
| Map bounds, Labudovo Brdo heightmap, tank colors, Time of Day, VFX & cover visuals | [MAP_AND_VISUALS.md](MAP_AND_VISUALS.md) | `scripts/map_data.gd`, `scripts/arena_visuals.gd`, `scripts/tank_visuals.gd` |
| Pending physical Android tests, known issues, tech debt & future backlog | [BACKLOG_AND_KNOWN_ISSUES.md](BACKLOG_AND_KNOWN_ISSUES.md) | — |
| Sprint 04 plan: phone UI tests, device logs, refactor, netcode interp/lag-comp, aim assist, wrecks/music, ranks/skins, onboarding | [SPRINT_04_PLAN.md](SPRINT_04_PLAN.md) | — |
| Sprint 05 plan: HUD/Settings cleanup, Welcome onboarding & Profile, Lobby presets/bot-kick/teams/close, Sniper cloak & `LB Chrome` skins | [SPRINT_05_PLAN.md](SPRINT_05_PLAN.md) | — |
| Sprint 06 plan: Profile XP bar/milestones/Last-5 history, Post-Match progression & Leaderboard restoration, Off-screen edge indicators & smoke leak fix | [SPRINT_06_PLAN.md](SPRINT_06_PLAN.md) | — |
| Design & engineering decisions ("what & why" log) | [DECISIONS.md](DECISIONS.md) | — |
| Tests, Godot export presets, GitHub Releases, ADB, VPS deploy & rollback | [RELEASE_AND_OPS.md](RELEASE_AND_OPS.md) | `tools/verify.ps1`, `tools/publish_release.ps1`, `tools/test_solo.py`, `tools/test_local.py` |

---

## Project Plans, Rules & Historical Docs

- [AGENTS.md](../AGENTS.md) — Mandatory engineering & deployment rules
- [ROADMAP.md](../ROADMAP.md) & [SPRINT_01.md](../SPRINT_01.md) — Stabilization history & milestones
- [Labudovo_Brdo_Playground_Complete_Development_Plan.md](../Labudovo_Brdo_Playground_Complete_Development_Plan.md) — Full product design plan
- [MAIN_MENU_UI_POLISH_PLAN.md](MAIN_MENU_UI_POLISH_PLAN.md) — Main menu & mobile UI design notes
- [MAP_UPGRADE_PLAN.md](MAP_UPGRADE_PLAN.md) & [REAL_TERRAIN_RESEARCH.md](REAL_TERRAIN_RESEARCH.md) — Map & terrain notes
- `reports/*.md` — Historical test, Android, and VPS deployment evidence

---

## Maintenance Rule
- Record **every new change, feature, balance tweak, or design decision** in the corresponding `docs/*.md` file(s) as part of the same task/commit so this hub stays 100% trustworthy.
- If a new subsystem or topic does not fit cleanly into an existing doc, **create a new focused `docs/<TOPIC>.md` file** and immediately add an entry for it in the Quick Routing Table above.
