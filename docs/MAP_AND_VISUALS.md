# LBTanks — Map, Visuals, Colors & VFX

Primary files: [scripts/map_data.gd](../scripts/map_data.gd), [scripts/arena_visuals.gd](../scripts/arena_visuals.gd), [scripts/tank_visuals.gd](../scripts/tank_visuals.gd), [scripts/stylized_materials.gd](../scripts/stylized_materials.gd)

## 1. Labudovo Brdo Arena Data (`maps/`)
- `maps/labudovo_brdo.json` — Buildings, roads, plateaus, ramps, sports pitches (soccer / tennis), candidate spots, and spawn points.
- `maps/labudovo_brdo_height.hmap` / `labudovo_brdo_height.json` — Terrain elevation heightmap queried via `MapData.get_ground_height(map_data, pos)`.
- Collision helpers in `map_data.gd`:
  - `circle_hits_map(map_data, pos, radius)` — buildings & arena bounds
  - `step_blocked(map_data, from_p, to_p)` — ledge / elevation step blocking
  - `projectile_hits_terrain(map_data, pos, shell_y)` — shell vs terrain elevation

## 2. Building-Matched Tank Color Palette (`main.gd::COLORS`)
Harmonized muted-vibrant palette designed to match the Labudovo Brdo architectural tones:
- `0`: `#e0b341` (Warm Ochre Gold)
- `1`: `#4c8ec2` (Slate Cobalt Blue)
- `2`: `#cf5c4e` (Terracotta Red)
- `3`: `#4ea36b` (Park Sage Green)
- `4`: `#d8833b` (Burnt Amber)
- `5`: `#8769b8` (Muted Violet)
- `6`: `#499ea3` (Teal Petrol)
- `7`: `#d5dbd6` (Concrete Light Grey)

## 3. Time of Day Lighting (`arena_visuals.gd::apply_time_of_day`)
- `TIME_OF_DAY_NAMES = ["DAY", "SUNSET", "NIGHT"]`
- Synced at the **lobby/room level** (`tod` in snapshot); disconnected main menu allows local preview.
- Night mode activates tank headlights (`tank_pool` spotlight/headlight nodes).

## 4. Arena Props, Decals & VFX Pools
- **Scorch decals (`scorch_pool`):** 64 pooled ground decals (`1.25–1.55m` on shell impact, `3.4m` on explosion).
- **Tank tread tracks:** Extended lifetime on ground so tank paths remain clearly visible during skirmishes.
- **Explosive barrels (`create_barrel_view`):** Red cylinder + emissive amber hazard band.
- **Destructible cover (`create_cover_view`, `update_cover_damage`):**
  - `kind = 0`: Wooden crate stack (`60 HP`)
  - `kind = 1`: Concrete / sandbag barrier (`120 HP`)
  - 3 visual damage stages (`>66%`, `33%–66%`, `<=33%`).
- **Spawn protection:** Rendered via a translucent **shield ring** — never flash tank visibility.
- **Sniper `CLOAK` ghost effect (`tank_visuals.gd::set_cloak`, `stylized_materials.gd::tank_cloak_ghost_material`, Sprint 05 P4):** Uses a single cached semi-transparent ghost `StandardMaterial3D` (`TRANSPARENCY_ALPHA`, `alpha = 0.35`, subtle `#7b6cff` emissive glow, `SHADOW_CASTING_SETTING_OFF`) for self & teammates while enemies keep `root.visible = false`. Restores exact original per-mesh materials and shadow settings when cloak ends or on respawn (`reset_anim`).
- **Cosmetic Tank Skins (`progression_system.gd`, `stylized_materials.gd`, Sprint 05 P4):** 6 procedural skins (`Matte`, `Urban Camo`, `Hazard Stripes`, `Carbon`, `Gold Trim`, `LB Chrome`) with boosted mobile-readable contrast, per-slot `gun_mat` styling (gun barrel, muzzle brake, and turret ring), strong metallic `Gold Trim` (`metallic ~ 0.86`, `roughness ~ 0.22`, subtle gold emissive), and faction-neutral prestige `LB Chrome` (brushed titanium/chrome + dark asphalt inset panels + silver bevels, replacing `LB Yellow`), while keeping team colors dominant.
