# LBTanks — 9 Tank Classes & Balance Stats

Source of truth: [scripts/tank_classes.gd](../scripts/tank_classes.gd)

| # | Class | Short | Role | HP | Speed | Reload | Shell DMG | Power DMG | DPS (Base) | Range (`spd × life`) | Shell Spd | Special / Mechanics | Dash CD | Hitbox |
| :-: | --- | :-: | --- | :-: | :-: | :-: | :-: | :-: | :-: | :-: | :-: | --- | :-: | :-: |
| 0 | **MEDIUM** | MED | All-Rounder | 100 | 7.8 | 0.65s | 34 | 50 | 52.3 | 30.0m | 24.0 | Balanced baseline | 4.5s | 1.03 |
| 1 | **SCOUT** | SCT | Fast Flanker | 85 | 9.8 | 0.44s | 26 | 38 | 59.1 | 22.0m | 27.5 | Fast, small hitbox | 3.0s | 0.88 |
| 2 | **HEAVY** | HVY | Armored AoE | 135 | 5.6 | 1.10s | 45 | 62 | 40.9 | 29.0m | 18.5 | `2.1m` splash, slow turret (`2.8 rad/s`) | 7.0s | 1.18 |
| 3 | **SNIPER** | SNP | Rail Marksman | 75 | 6.8 | 1.60s | 48 | 66 | 30.0 | **56.0m** | 38.0 | Ultra-fast rail shell, `3.8 rad/s` turret | 5.5s | 0.94 |
| 4 | **BRAWLER** | BRW | Flak Shotgun | 115 | 7.2 | 1.15s | 18×3 (54) | 24×3 (72) | 47.0 | 16.0m | 20.0 | 3-pellet burst (`8°` spread) | 3.8s | 1.10 |
| 5 | **RICOCHET** | RIC | Bank-Shot | 95 | 8.2 | 0.80s | 30 (+14) | 44 (+14) | 37.5 | 38.0m | 24.5 | Bounces `1×` off walls for `+14 DMG` | 4.2s | 0.98 |
| 6 | **ARTILLERY** | ART | Siege Mortar | 90 | 6.0 | 1.45s | 44 | 60 | 30.3 | **50.0m** | 17.0 | `2.6m` mega-splash, `2.5 rad/s` turret, lobs over low cover | 6.5s | 1.09 |
| 7 | **SAPPER** | SAP | Mine-Layer | 100 | 7.6 | 0.78s | 30 | 44 | 38.5 | 27.0m | 23.0 | Dash drops proximity mine (`45 AoE DMG`) | 5.5s | 1.02 |
| 8 | **ENGINEER** | ENG | Field Medic | 110 | 7.4 | 0.68s | 29 | 42 | 42.6 | 28.0m | 23.5 | Dash emits `+14 HP` repair pulse (self + allies) | 5.5s | 1.05 |

## Notes
- **Curated Core Roster vs DEV Mode (`TankClasses.CORE_CLASSES`):** By default (DEV Mode OFF), all class pickers & cycling expose **6 distinct core classes** (`MEDIUM`, `SCOUT`, `HEAVY`, `SNIPER`, `BRAWLER`, `ENGINEER`) in clean 3×2 grids. Enabling **DEV MODE** in *Settings → Display* unlocks the remaining **3 experimental classes** (`RICOCHET`, `ARTILLERY`, `SAPPER`).
- **Index `0` (`MEDIUM`)** preserves legacy baseline constants for all automated tests.
- **Overdrive / Overheat** multiply reload speed via per-class `overdrive_cd` and `overheat_cd`.
- **Class switching:** Instant in Lobby, during respawn/spawn-shield, and anytime in **Solo Practice** (`humans <= 1`). Otherwise queued as `pending_class_idx` for next respawn.
- **Class SFX mapping (`main.gd::_class_shoot_sound`):**
  - `shoot_heavy`: Heavy, Artillery, Sapper
  - `shoot_sniper`: Sniper, Ricochet
  - `shoot_light`: Scout, Brawler, Engineer
  - `shoot` / `shoot_2`: Medium
