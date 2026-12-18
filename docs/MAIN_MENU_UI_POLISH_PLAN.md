# LBPlayground / LBTanks — Main Menu UI Polish Plan

> **Branch:** `feat/rooms-system` (or new dedicated branch `fix/main-menu-ui-polish` branched from `feat/rooms-system`)
> **Goal:** Replace the quick AI-mockup imitation with a crisp, cohesive, tactile arcade UI that looks intentionally designed for **LBPlayground / LBTanks** — zero rendering artifacts, real typography, pixel-perfect rounded cards, and clean alignment on both PC (16:9) and Android mobile landscape.

---

## 1. Known Visual Bugs to Fix Immediately

| # | Bug Observed | Root Cause | Concrete Fix |
|---|---|---|---|
| **1** | **Double / ghosted letters on `LBPLAYGROUND`** | `FontVariation.variation_embolden = 1.05` on Godot's fallback font combined with `outline_size = 8` causes overlapping/doubled stroke glyphs. | Bundle a real open-license geometric bold `.ttf` font (e.g., **Rajdhani Bold**, **Exo 2 ExtraBold**, or **Barlow Condensed ExtraBold** from Google Fonts, SIL OFL) in `assets/fonts/` and remove synthetic `variation_embolden` completely. |
| **2** | **Square/rectangular base showing behind rounded cards & buttons** | `GlossFill` (`ColorRect` child inside `Button`) uses UV-space SDF clipping (`abs(UV - 0.5)`), which distorts on non-square controls (wide `PLAY` button vs. square class cards) and bleeds outside/inside `StyleBoxFlat` rounded corners. | Remove `ColorRect` `GlossFill` overlays entirely. Use either: **(a)** clean `StyleBoxTexture` with crisp 9-slice PNG assets (`assets/ui/panel_*.png`), **or (b)** a pixel-accurate `StyleBoxFlat` + `Control.clip_children = CLIP_CHILDREN_AND_DRAW` (or a shader driven by real pixel `size` uniform) so corners are 100% razor-sharp at every aspect ratio. |
| **3** | **`TANK LOADOUT` / `MATCH SETUP` emblem icons misaligned** | `_make_section_banner()` uses manual `position = Vector2(0, -2)` and `offset_left = 20.0` overlay hacks with a UV-skewed shader, causing the badge and text to float awkwardly against the ribbon edge. | Replace with a clean `HBoxContainer` header row (crisp 28–32px icon aligned vertically with bold uppercase title + a clean 2px horizontal accent underline bar underneath — no skewed shader hacks). |
| **4** | **Inconsistent "AI-slop" look** | Mixing an AI-generated background, hand-coded flat SVGs, synthetic emboldened fallback fonts, and UV-distorted gloss shaders creates visual mismatch. | Establish one unified, clean **LBTanks Design System** (below) with consistent stroke weights, palette, spacing, and real in-engine 3D showcase. |

---

## 2. Target Visual Direction (Clean, Cohesive Arcade UI)

- **Typography (Real Bundled Fonts — SIL OFL):**
  - **Display / Headers / Buttons:** `Barlow Condensed ExtraBold` or `Exo 2 ExtraBold` (bold, clean, athletic/arcade feel, crisp at small mobile sizes).
  - **Body / Hints / Inputs:** `Inter SemiBold` or `Barlow Medium` (high readability, zero embolden blur).
  - Never use `variation_embolden > 0` on titles or outlined text.
- **Color Palette (Unified LBTanks Theme):**
  - **Deep Hangar Slate:** `#0b131e` (base), `#132030` (card surface), `#1b2d42` (hover/elevated).
  - **Steel Border:** `#2e4a66` (default), `#5cc8ff` (cyan focus/accent).
  - **LB Gold (Active / Brand):** `#ffbe3b` (border/highlight), `#ffd86b` (selected text), `#3a290c` (selected card tint).
  - **Action Green (`PLAY`):** `#1f9d57` → `#167a42` with `#6ef5a8` crisp 2px border.
  - **Action Amber (`PRIVATE ROOM`):** `#8a5414` → `#633b0c` with `#ffca52` border.
  - **Action Cyan (`ROOMS`):** `#15577a` → `#0e3c57` with `#5ee8ff` border.
- **Surfaces & Depth (Zero Rectangle Bleed):**
  - Use **pixel-perfect `StyleBoxFlat`** (clean `corner_radius = 10`, crisp `border_width = 2`, subtle `shadow_size = 6` dark drop shadow — NO `ColorRect` child hacks), OR author a tiny set of crisp **9-slice `StyleBoxTexture`** button/card templates generated via Python/Pillow at 2× resolution so gradients + top bevels + rounded corners are 100% pixel-exact everywhere.
- **Background & 3D Tank Showcase:**
  - Keep our **real 3D in-game tank** (`scripts/menu_tank_preview.gd`) rotating 360° on the octagonal pedestal.
  - Option A: Keep `assets/hangar_bg.jpg` with a slightly softer dark radial vignette so the 3D tank is the unmistakable focal point.
  - Option B (even cleaner, zero AI art): Render the **real 3D Labudovo Brdo arena** softly blurred/darkened in the background with a clean studio spotlight on the 3D tank pedestal! *(Ask user preference before switching.)*

---

## 3. Step-by-Step Execution Plan (For Next Chat)

### Step 1 — Bundle Real Open-License Fonts
- Download or add `BarlowCondensed-ExtraBold.ttf` (or `Exo2-ExtraBold.ttf`) and `Barlow-SemiBold.ttf` into `assets/fonts/`.
- Replace `_make_bold_font()` in `scripts/hud_builder.gd` with `preload("res://assets/fonts/...")`.
- Remove `_make_title_gradient_shader()` and synthetic `variation_embolden` so `LBPLAYGROUND` renders razor-sharp with zero double letters.

### Step 2 — Replace `GlossFill` Shader Hacks with Clean 9-Slice or Native Rounded Styles
- Remove `_attach_gloss_fill()` and `_make_gloss_shader()` from `scripts/hud_builder.gd` and `scripts/main.gd`.
- Generate clean, anti-aliased 9-slice UI textures (`assets/ui/btn_green.png`, `btn_amber.png`, `btn_cyan.png`, `btn_steel.png`, `card_default.png`, `card_selected.png`) using a reproducible Python Pillow script (`tools/gen_ui_slices.py`) — giving true vertical gradients, 1px top specular bevel, and mathematically perfect rounded corners with **zero rectangle bleed**.
- Wire them via `StyleBoxTexture` (`texture_margin_* = 14`) on buttons and cards.

### Step 3 — Fix Section Headers & Icon Alignment
- Replace `_make_section_banner()` in `scripts/hud_builder.gd` with a clean `VBoxContainer` containing:
  - `HBoxContainer` (26×26 crisp icon + 16px bold uppercase title, `alignment = CENTER` vertically, `separation = 8`)
  - 2px subtle gradient/accent divider bar underneath.
- Verify spacing on both left (`TANK LOADOUT`) and right (`MATCH SETUP`) columns so both columns align horizontally to the exact same top Y baseline.

### Step 4 — Polish Icons & 3D Turntable Framing
- Keep the real 3D-rendered tank class thumbnails (`assets/ui/tank_thumb_*.png`) — re-render with slightly tighter crop & subtle drop shadow if needed.
- Ensure all SVGs (`icon_mode_*.svg`, `icon_settings.svg`, `icon_gamepad.svg`, `icon_play.svg`, `icon_lock.svg`, `icon_rooms.svg`) share uniform stroke weight and consistent visual padding.
- Keep `scripts/menu_tank_preview.gd` clean: crisp 360° drag rotation, no HUD clutter lines if user prefers a cleaner look, and balanced pedestal glow.

### Step 5 — Verify on PC (1280×720) & Mobile Aspect Ratio (2400×1080)
- Run a live Godot capture at **both** `1280x720` (PC) and `2400x1080` (Android landscape) and visually inspect both screenshots for:
  - Zero double letters / font glitches
  - Zero rectangle bleed behind rounded corners
  - Clean icon & header alignment
  - Comfortable thumb-sized touch targets on mobile
- Run full test suite (`tools/check_project.py`, `rooms_checks.gd`, `v04_ux_checks.gd`, `release_checks.gd`, `tools/test_local.py`).

---

## 4. Files Touched by This Plan
- `assets/fonts/` *(new — bundled SIL OFL fonts)*
- `tools/gen_ui_slices.py` *(new — reproducible 9-slice button/card generator)*
- `assets/ui/*.png` *(9-slice UI textures + 3D tank thumbnails)*
- `scripts/hud_builder.gd` *(Main Menu UI builder)*
- `scripts/main.gd` *(`_refresh_class_picker_ui`, `_refresh_menu_mode_ui`, `_refresh_menu_bots_ui`)*
- `scripts/menu_tank_preview.gd` *(3D turntable framing/pedestal)*
