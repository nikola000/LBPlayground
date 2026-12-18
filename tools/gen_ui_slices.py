"""Generate crisp, anti-aliased 9-slice UI button/card textures for LBPlayground / LBTanks.

Each texture is rendered at 4x supersampling and downscaled with Lanczos to 96x96
so rounded corners, vertical gradients, 1px top specular bevels, and 2px borders
are mathematically exact with zero rectangle bleed at any aspect ratio.
"""

from pathlib import Path
from PIL import Image, ImageDraw

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "ui" / "slices"
SIZE = 96
SCALE = 4
HI = SIZE * SCALE


def _hex(h: str) -> tuple[int, int, int]:
    h = h.lstrip("#")
    return int(h[0:2], 16), int(h[2:4], 16), int(h[4:6], 16)


def _lerp_rgb(a: tuple[int, int, int], b: tuple[int, int, int], t: float) -> tuple[int, int, int]:
    return (
        int(round(a[0] + (b[0] - a[0]) * t)),
        int(round(a[1] + (b[1] - a[1]) * t)),
        int(round(a[2] + (b[2] - a[2]) * t)),
    )


def make_slice(
    name: str,
    top_hex: str,
    bot_hex: str,
    border_hex: str,
    *,
    radius: int = 11,
    border_w: int = 2,
    alpha: int = 242,
    bevel_boost: float = 0.14,
) -> None:
    top_rgb = _hex(top_hex)
    bot_rgb = _hex(bot_hex)
    border_rgb = _hex(border_hex)

    r_hi = radius * SCALE
    bw_hi = border_w * SCALE

    # Outer rounded rect mask (for border)
    outer_mask = Image.new("L", (HI, HI), 0)
    ImageDraw.Draw(outer_mask).rounded_rectangle(
        [0, 0, HI - 1, HI - 1], radius=r_hi, fill=255
    )

    # Inner rounded rect mask (for gradient fill)
    inner_mask = Image.new("L", (HI, HI), 0)
    inner_r = max(1, r_hi - bw_hi)
    ImageDraw.Draw(inner_mask).rounded_rectangle(
        [bw_hi, bw_hi, HI - 1 - bw_hi, HI - 1 - bw_hi], radius=inner_r, fill=255
    )

    # Vertical gradient fill with subtle 1px top specular highlight & bottom shade
    grad = Image.new("RGBA", (HI, HI), (0, 0, 0, 0))
    px = grad.load()
    inner_top = bw_hi
    inner_bot = HI - 1 - bw_hi
    span = max(1, inner_bot - inner_top)
    bevel_h = max(1, int(round(1.5 * SCALE)))
    for y in range(HI):
        t = min(1.0, max(0.0, (y - inner_top) / span))
        r, g, b = _lerp_rgb(top_rgb, bot_rgb, t)
        # Subtle upper sheen (top 38%)
        if t < 0.38:
            sheen = (1.0 - t / 0.38) * (bevel_boost * 0.45)
            r = min(255, int(round(r + 255 * sheen)))
            g = min(255, int(round(g + 255 * sheen)))
            b = min(255, int(round(b + 255 * sheen)))
        # Crisp 1px top specular bevel inside border
        if inner_top <= y < inner_top + bevel_h:
            r = min(255, int(round(r + 255 * bevel_boost)))
            g = min(255, int(round(g + 255 * bevel_boost)))
            b = min(255, int(round(b + 255 * bevel_boost)))
        # Subtle bottom depth shade (bottom 22%)
        if t > 0.78:
            shade = ((t - 0.78) / 0.22) * 0.14
            r = max(0, int(round(r * (1.0 - shade))))
            g = max(0, int(round(g * (1.0 - shade))))
            b = max(0, int(round(b * (1.0 - shade))))
        for x in range(HI):
            px[x, y] = (r, g, b, alpha)

    # Compose border layer + clipped inner gradient
    canvas = Image.new("RGBA", (HI, HI), (0, 0, 0, 0))
    border_layer = Image.new("RGBA", (HI, HI), (*border_rgb, 255))
    canvas.paste(border_layer, (0, 0), outer_mask)
    canvas.paste(grad, (0, 0), inner_mask)

    out = canvas.resize((SIZE, SIZE), Image.Resampling.LANCZOS)
    OUT_DIR.mkdir(parents=True, exist_ok=True)
    out.save(OUT_DIR / f"{name}.png", format="PNG")


def main() -> None:
    specs = [
        # Primary action buttons
        ("btn_green", "#24a85e", "#146e3b", "#6ef5a8", 11, 2, 248, 0.18),
        ("btn_green_hover", "#2ec26f", "#198548", "#a8ffd0", 11, 2, 252, 0.22),
        ("btn_amber", "#995c16", "#5c3409", "#ffca52", 11, 2, 246, 0.16),
        ("btn_amber_hover", "#b56e1d", "#73420c", "#ffe38f", 11, 2, 252, 0.20),
        ("btn_cyan", "#19618a", "#0d3852", "#5ee8ff", 11, 2, 246, 0.16),
        ("btn_cyan_hover", "#2178a8", "#124869", "#9cf4ff", 11, 2, 252, 0.20),
        # Steel utility buttons (Settings, How To Play, Join Code)
        ("btn_steel", "#1c3148", "#0e1b2a", "#3d6488", 10, 2, 240, 0.12),
        ("btn_steel_hover", "#25405e", "#14263b", "#6bd2ff", 10, 2, 246, 0.16),
        # Selection cards (Tank Class & Game Mode)
        ("card_default", "#162638", "#0c1623", "#2e4d6b", 11, 2, 234, 0.10),
        ("card_hover", "#1d324a", "#101e2f", "#5cc8ff", 11, 2, 242, 0.14),
        ("card_selected", "#4d340d", "#261805", "#ffbe3b", 11, 2, 244, 0.16),
        ("card_selected_hover", "#5e4011", "#301f07", "#ffe07a", 11, 2, 248, 0.20),
        # Compact chips (AI Bots)
        ("chip_default", "#152435", "#0c1622", "#2e4d6b", 9, 2, 236, 0.10),
        ("chip_hover", "#1d3249", "#101e2e", "#5cc8ff", 9, 2, 242, 0.14),
        ("chip_selected", "#17593a", "#0d3622", "#6ef5a8", 9, 2, 246, 0.16),
        ("chip_selected_hover", "#1e6e48", "#11452c", "#a4ffd0", 9, 2, 250, 0.20),
        # Translucent hangar glass panel container for left/right columns
        ("panel_glass", "#0f1c2b", "#08101a", "#2b4a68", 14, 1, 204, 0.08),
    ]
    for name, top_hex, bot_hex, border_hex, radius, bw, alpha, bevel in specs:
        make_slice(
            name,
            top_hex,
            bot_hex,
            border_hex,
            radius=radius,
            border_w=bw,
            alpha=alpha,
            bevel_boost=bevel,
        )
    print(f"Generated {len(specs)} 9-slice UI textures in {OUT_DIR}")


if __name__ == "__main__":
    main()
