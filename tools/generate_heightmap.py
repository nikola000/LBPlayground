"""Generate a 16-bit hybrid heightmap + baked AO map for Labudovo Brdo.

Reads maps/labudovo_brdo.json and produces:
  - maps/labudovo_brdo_height.png  (256x384 RGB8: R=hi byte, G=lo byte of 16-bit height; B=baked AO/verge)
  - maps/labudovo_brdo_height.json (metadata: width, height, x_min, x_max, z_min, z_max, min_y, max_y)
  - docs/heightmap_preview.png     (hillshaded visual preview for quick inspection)
"""
from __future__ import annotations

import json
import math
from pathlib import Path

import numpy as np
from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[1]
MAP_JSON = ROOT / "maps" / "labudovo_brdo.json"
OUT_PNG = ROOT / "maps" / "labudovo_brdo_height.png"
OUT_HMAP = ROOT / "maps" / "labudovo_brdo_height.hmap"
OUT_META = ROOT / "maps" / "labudovo_brdo_height.json"
OUT_PREVIEW = ROOT / "docs" / "heightmap_preview.png"

GRID_W = 256
GRID_H = 384
MARGIN = 4.0
MIN_Y = -4.0
MAX_Y = 4.0


def smoothstep(edge0: float, edge1: float, x: np.ndarray) -> np.ndarray:
    t = np.clip((x - edge0) / max(1e-6, edge1 - edge0), 0.0, 1.0)
    return t * t * (3.0 - 2.0 * t)


def value_noise_2d(xs: np.ndarray, zs: np.ndarray, scale: float, seed: int) -> np.ndarray:
    """Deterministic smooth 2D value noise in [-1, 1]."""
    gx = xs / scale
    gz = zs / scale
    ix = np.floor(gx).astype(np.int64)
    iz = np.floor(gz).astype(np.int64)
    fx = gx - ix
    fz = gz - iz
    ux = fx * fx * (3.0 - 2.0 * fx)
    uz = fz * fz * (3.0 - 2.0 * fz)

    def h(x: np.ndarray, z: np.ndarray) -> np.ndarray:
        n = (x * 374761393 + z * 668265263 + seed * 1442695041) & 0x7FFFFFFF
        n = ((n ^ (n >> 13)) * 1274126177) & 0x7FFFFFFF
        return ((n & 0xFFFF).astype(np.float64) / 32767.5) - 1.0

    v00 = h(ix, iz)
    v10 = h(ix + 1, iz)
    v01 = h(ix, iz + 1)
    v11 = h(ix + 1, iz + 1)
    vx0 = v00 + (v10 - v00) * ux
    vx1 = v01 + (v11 - v01) * ux
    return vx0 + (vx1 - vx0) * uz


def rasterize_polygons(
    polys: list[list[list[float]]],
    x_min: float,
    x_max: float,
    z_min: float,
    z_max: float,
    w: int,
    h: int,
) -> np.ndarray:
    """Return boolean mask (H, W) of pixels inside any polygon."""
    img = Image.new("L", (w, h), 0)
    draw = ImageDraw.Draw(img)
    sx = (w - 1) / (x_max - x_min)
    sz = (h - 1) / (z_max - z_min)
    for poly in polys:
        if len(poly) < 3:
            continue
        pts = [((p[0] - x_min) * sx, (p[1] - z_min) * sz) for p in poly]
        draw.polygon(pts, fill=255)
    return np.asarray(img, dtype=np.uint8) > 0


def distance_transform_meters(mask: np.ndarray, dx: float, dz: float) -> np.ndarray:
    """Fast Chamfer-style approximate Euclidean distance (meters) from True pixels in mask."""
    h, w = mask.shape
    inf = 1e6
    dist = np.where(mask, 0.0, inf).astype(np.float32)
    dd = math.hypot(dx, dz)

    # Forward pass
    for r in range(h):
        row = dist[r]
        prev_row = dist[r - 1] if r > 0 else None
        for c in range(w):
            v = row[c]
            if c > 0:
                nv = row[c - 1] + dx
                if nv < v:
                    v = nv
            if prev_row is not None:
                nv = prev_row[c] + dz
                if nv < v:
                    v = nv
                if c > 0:
                    nv = prev_row[c - 1] + dd
                    if nv < v:
                        v = nv
                if c + 1 < w:
                    nv = prev_row[c + 1] + dd
                    if nv < v:
                        v = nv
            row[c] = v

    # Backward pass
    for r in range(h - 1, -1, -1):
        row = dist[r]
        next_row = dist[r + 1] if r + 1 < h else None
        for c in range(w - 1, -1, -1):
            v = row[c]
            if c + 1 < w:
                nv = row[c + 1] + dx
                if nv < v:
                    v = nv
            if next_row is not None:
                nv = next_row[c] + dz
                if nv < v:
                    v = nv
                if c > 0:
                    nv = next_row[c - 1] + dd
                    if nv < v:
                        v = nv
                if c + 1 < w:
                    nv = next_row[c + 1] + dd
                    if nv < v:
                        v = nv
            row[c] = v

    return dist


def dist_to_segments_grid(
    xs: np.ndarray,
    zs: np.ndarray,
    segments: list[tuple[float, float, float, float, float]],
) -> tuple[np.ndarray, np.ndarray]:
    """Compute min signed-edge distance (dist - half_width) and center distance to road segments."""
    edge_dist = np.full(xs.shape, 1e6, dtype=np.float32)
    for ax, az, bx, bz, hw in segments:
        # Bounding box quick skip
        pad = hw + 10.0
        min_x = min(ax, bx) - pad
        max_x = max(ax, bx) + pad
        min_z = min(az, bz) - pad
        max_z = max(az, bz) + pad
        sel = (xs >= min_x) & (xs <= max_x) & (zs >= min_z) & (zs <= max_z)
        if not np.any(sel):
            continue
        px = xs[sel]
        pz = zs[sel]
        vx, vz = bx - ax, bz - az
        l2 = vx * vx + vz * vz
        if l2 < 1e-6:
            d = np.hypot(px - ax, pz - az)
        else:
            t = np.clip(((px - ax) * vx + (pz - az) * vz) / l2, 0.0, 1.0)
            cx = ax + t * vx
            cz = az + t * vz
            d = np.hypot(px - cx, pz - cz)
        edge_dist[sel] = np.minimum(edge_dist[sel], (d - hw).astype(np.float32))
    return edge_dist, np.maximum(edge_dist, 0.0)


def eval_original_hills(xs: np.ndarray, zs: np.ndarray, data: dict) -> np.ndarray:
    """Evaluate real asymmetric Labudovo Brdo topography from the topo map:
    - West ridge (Gocka ulica, x <= -20): stays high & level at ~0.0 m (flush with upper plateaus & inner ring).
    - School & sports pitches: +0.8 m crown rising gently off the ridge.
    - North / East / South semicircular falloff toward 11. krajiske divizije & Serdara Janka Vukotica:
      smoothly descends from 0.0 m (inner ring / upper plateaus) down to -3.4 m at the outer boulevard.
    """
    base_e = float(data.get("base_elevation", -3.4))
    # Asymmetric radial distance from the west-side ridge (x <= -18 stays at 0.0 m on the west,
    # while N, E, and S descend smoothly in a semicircle matching the outer boulevard).
    dx_east = np.maximum(0.0, xs - (-18.0)) / 78.0
    dz_ns = (zs - (-1.0)) / 104.0
    # Combine east + N/S into a smooth semicircular dome anchored to Gocka ulica on the west.
    r_semi = np.hypot(dx_east, dz_ns)
    # Flat high ridge out to r=0.56 (covers Gocka, school, ring street, upper plateaus),
    # then smooth descent to base_e (-3.4 m) by r=0.96 (outer boulevard).
    t_fall = np.clip((r_semi - 0.54) / (0.96 - 0.54), 0.0, 1.0)
    u = 1.0 - t_fall
    ridge_h = base_e + (-base_e) * (u * u * (3.0 - 2.0 * u))

    # Add school crown (+0.8 m) from labudovo_brdo.json box hills
    max_h = np.zeros(xs.shape, dtype=np.float64)
    for hl in data.get("hills", []):
        if str(hl.get("combine", "add")) != "max":
            continue
        cx, cz = float(hl["center"][0]), float(hl["center"][1])
        hval = float(hl["height"])
        dx = np.maximum(0.0, np.abs(xs - cx) - float(hl["flat_rx"]))
        dz = np.maximum(0.0, np.abs(zs - cz) - float(hl["flat_rz"]))
        dist = np.hypot(dx, dz)
        margin = float(hl.get("margin", 5.0))
        us = np.clip(1.0 - dist / max(0.001, margin), 0.0, 1.0)
        contrib = hval * (us * us * (3.0 - 2.0 * us))
        max_h = np.maximum(max_h, contrib)

    return ridge_h + max_h


def main() -> None:
    data = json.loads(MAP_JSON.read_text(encoding="utf-8"))
    hx = float(data["half_x"])
    hz = float(data["half_z"])
    x_min, x_max = -hx - MARGIN, hx + MARGIN
    z_min, z_max = -hz - MARGIN, hz + MARGIN

    x_vals = np.linspace(x_min, x_max, GRID_W, dtype=np.float64)
    z_vals = np.linspace(z_min, z_max, GRID_H, dtype=np.float64)
    xs, zs = np.meshgrid(x_vals, z_vals)  # shape (H, W)
    dx = (x_max - x_min) / (GRID_W - 1)
    dz = (z_max - z_min) / (GRID_H - 1)

    # 1. Macro hillside baseline (central dome + school crown)
    base_h = eval_original_hills(xs, zs, data)

    # 2. Masks & distance fields for key urban features
    building_polys = [b["poly"] for b in data.get("buildings", [])]
    school_polys = [b["poly"] for b in data.get("buildings", []) if b.get("group") == "school"]
    pitch_polys = [a["poly"] for a in data.get("areas", []) if a.get("kind") == "pitch"]
    upper_polys = [p["poly"] for p in data.get("plateaus", []) if p.get("kind") == "upper"]
    lower_polys = [p["poly"] for p in data.get("plateaus", []) if p.get("kind") == "lower"]
    obstacle_polys = [o["poly"] for o in data.get("obstacles", [])]

    bld_mask = rasterize_polygons(building_polys, x_min, x_max, z_min, z_max, GRID_W, GRID_H)
    school_crown_mask = rasterize_polygons(
        school_polys + pitch_polys, x_min, x_max, z_min, z_max, GRID_W, GRID_H
    )
    upper_mask = rasterize_polygons(upper_polys, x_min, x_max, z_min, z_max, GRID_W, GRID_H)
    lower_mask = rasterize_polygons(lower_polys, x_min, x_max, z_min, z_max, GRID_W, GRID_H)
    obs_mask = rasterize_polygons(obstacle_polys, x_min, x_max, z_min, z_max, GRID_W, GRID_H)

    d_bld = distance_transform_meters(bld_mask, dx, dz)
    d_crown = distance_transform_meters(school_crown_mask, dx, dz)
    d_upper = distance_transform_meters(upper_mask, dx, dz)
    d_lower = distance_transform_meters(lower_mask, dx, dz)
    d_obs = distance_transform_meters(obs_mask, dx, dz)

    # Road segments (drivable roads + footpaths separately)
    drive_segs: list[tuple[float, float, float, float, float]] = []
    foot_segs: list[tuple[float, float, float, float, float]] = []
    for rd in data.get("roads", []):
        pts = rd.get("pts", [])
        hw = float(rd.get("width", 2.4)) * 0.5
        kind = str(rd.get("kind", "service"))
        target = drive_segs if kind in ("tertiary", "residential", "service") else foot_segs
        for i in range(len(pts) - 1):
            target.append((pts[i][0], pts[i][1], pts[i + 1][0], pts[i + 1][1], hw))

    d_drive_signed, d_drive = dist_to_segments_grid(xs, zs, drive_segs)
    d_foot_signed, d_foot = dist_to_segments_grid(xs, zs, foot_segs)

    # 3. Organic hillside micro-relief in natural park/green zones
    # Multi-octave rolling noise + gentle Belgrade hillside falloff toward the outer valley
    n_large = value_noise_2d(xs, zs, 26.0, seed=101)
    n_med = value_noise_2d(xs, zs, 11.5, seed=202)
    n_fine = value_noise_2d(xs, zs, 5.2, seed=303)
    # Gentle outer hillside roll (stronger in open park zones, zero on urban structures)
    edge_factor = np.clip((np.hypot(xs / hx, zs / hz) - 0.55) / 0.45, 0.0, 1.0)
    organic = n_large * (0.38 + 0.22 * edge_factor) + n_med * 0.16 + n_fine * 0.045 - 0.35 * edge_factor

    # Mask organic relief cleanly to 0 on flat man-made zones (school crown, roads, plateaus, buildings)
    natural_weight = (
        smoothstep(0.8, 4.5, d_crown)
        * smoothstep(0.6, 3.6, d_drive)
        * smoothstep(0.4, 2.2, d_foot)
        * smoothstep(0.6, 3.2, d_upper)
        * smoothstep(0.6, 3.2, d_lower)
        * smoothstep(0.5, 2.8, d_bld)
    )

    h = base_h + organic * natural_weight
    h = np.minimum(h, 0.86)

    # 4. Crisp yet smooth school crown (+0.80 m) with organic embankment transition
    # Keep the school & sports pitches dead-flat at +0.80 m, while letting the outer embankment
    # roll organically down toward the ring road without ever encroaching on the street.
    crown_lock = 1.0 - smoothstep(0.0, 1.35, d_crown)
    h = h * (1.0 - crown_lock) + 0.80 * crown_lock

    # Soft natural berm around the schoolyard where there is room before the ring road
    embank_zone = (1.0 - smoothstep(1.2, 5.8, d_crown)) * smoothstep(0.5, 3.2, d_drive)
    h = np.maximum(h, base_h + 0.08 * n_med * embank_zone)
    # Re-lock school crown so pitches stay strictly +0.80 m
    h = np.where(d_crown <= 0.65, 0.80, h)

    # 5. Roadbed smoothing: keep drivable roads cleanly graded with gentle shoulders
    road_blend = 1.0 - smoothstep(0.0, 1.8, d_drive)
    # Smooth target elevation for roads follows the macro hillside cleanly from 0.0 down to -3.4
    road_target = np.clip(base_h, -3.4, 0.05)
    h = h * (1.0 - road_blend * 0.88) + road_target * (road_blend * 0.88)
    # Re-lock school building & sports pitches strictly to +0.80 m after road smoothing
    h = np.where(d_crown <= 1.05, 0.80, h)

    # 5b. Smooth landing aprons at the bottom of outer entrance ramps so they meet terrain seamlessly
    for rm in data.get("ramps", []):
        if str(rm.get("id", "")).endswith("_outer"):
            ex, ez = float(rm["end"][0]), float(rm["end"][1])
            y1 = float(rm.get("y1", -3.4))
            d_end = np.hypot(xs - ex, zs - ez)
            apron = 1.0 - smoothstep(2.5, 8.5, d_end)
            h = h * (1.0 - apron) + y1 * apron

    # 6. Bed plateaus cleanly into the continuous terrain mesh (so no grass pokes through lower plateaus
    #    and upper plateau edges sit solidly on the terrain without gaps)
    upper_bed = 1.0 - smoothstep(0.0, 1.1, d_upper)
    lower_bed = 1.0 - smoothstep(0.0, 1.1, d_lower)
    h = h * (1.0 - lower_bed) + (-1.80) * lower_bed
    h = h * (1.0 - upper_bed) + 0.00 * upper_bed

    # 6b. Carve clean ramp beds under all 8 ramps so grass never pokes through ramp decks or curbs
    for rm in data.get("ramps", []):
        sx, sz = float(rm["start"][0]), float(rm["start"][1])
        ex, ez = float(rm["end"][0]), float(rm["end"][1])
        vx, vz = ex - sx, ez - sz
        L = math.hypot(vx, vz)
        if L < 0.1:
            continue
        fx, fz = vx / L, vz / L
        rx, rz = -fz, fx
        hw = float(rm.get("width", 7.6)) * 0.5
        y0, y1 = float(rm["y0"]), float(rm["y1"])
        rel_x = xs - sx
        rel_z = zs - sz
        along = rel_x * fx + rel_z * fz
        across = np.abs(rel_x * rx + rel_z * rz)
        t_rm = np.clip(along / L, 0.0, 1.0)
        ramp_y = y0 + (y1 - y0) * t_rm
        w_along = (1.0 - smoothstep(0.0, 2.2, np.maximum(0.0, -along))) * (1.0 - smoothstep(0.0, 2.5, np.maximum(0.0, along - L)))
        w_across = 1.0 - smoothstep(hw + 0.25, hw + 2.4, across)
        w_rm = w_along * w_across
        h = h * (1.0 - w_rm) + (ramp_y - 0.06) * w_rm

    # 7. Bake Contact Ambient Occlusion + subtle terrain variation into B channel [0..255]
    ao = np.ones_like(h, dtype=np.float64)
    # Soft contact shadows around buildings (darkens ground right next to facades)
    ao *= 0.64 + 0.36 * smoothstep(0.0, 3.0, d_bld)
    # Soft contact shadows around retaining walls / plateau perimeters (both upper and lower)
    ao *= 0.76 + 0.24 * smoothstep(0.0, 2.2, np.abs(d_upper - 0.3))
    ao *= 0.80 + 0.20 * smoothstep(0.0, 2.2, np.abs(d_lower - 0.3))
    ao *= 0.84 + 0.16 * smoothstep(0.0, 1.8, d_obs)
    # Subtle darker soil shoulder right next to road curbs
    verge = (1.0 - smoothstep(0.0, 1.6, d_drive)) * smoothstep(-0.3, 0.3, d_drive_signed)
    ao *= 1.0 - 0.14 * verge
    # Gentle meadow brightness variation
    ao *= np.clip(0.96 + 0.06 * n_med + 0.03 * n_fine, 0.88, 1.04)
    ao = np.clip(ao, 0.45, 1.0)

    # 8. Encode 16-bit height into R (high byte) + G (low byte), AO into B
    h_clamped = np.clip(h, MIN_Y, MAX_Y)
    h_u16 = np.round((h_clamped - MIN_Y) / (MAX_Y - MIN_Y) * 65535.0).astype(np.uint16)
    r_ch = (h_u16 >> 8).astype(np.uint8)
    g_ch = (h_u16 & 0xFF).astype(np.uint8)
    b_ch = np.round(ao * 255.0).astype(np.uint8)

    rgb = np.stack([r_ch, g_ch, b_ch], axis=-1)
    Image.fromarray(rgb).save(OUT_PNG, optimize=True)
    # Also save an identical .hmap copy so Godot's texture importer never converts it to .ctex on export.
    OUT_HMAP.write_bytes(OUT_PNG.read_bytes())

    meta = {
        "image": "res://maps/labudovo_brdo_height.hmap",
        "width": GRID_W,
        "height": GRID_H,
        "x_min": round(x_min, 3),
        "x_max": round(x_max, 3),
        "z_min": round(z_min, 3),
        "z_max": round(z_max, 3),
        "min_y": MIN_Y,
        "max_y": MAX_Y,
    }
    OUT_META.write_text(json.dumps(meta, indent=2) + "\n", encoding="utf-8")

    # 9. Render a hillshaded + contour visual preview for inspection
    gy_grad, gx_grad = np.gradient(h_clamped, dz, dx)
    nx = -gx_grad
    nz = -gy_grad
    ny = np.ones_like(nx)
    nlen = np.sqrt(nx * nx + ny * ny + nz * nz)
    nx /= nlen
    ny /= nlen
    nz /= nlen
    # Sun from NW-top
    lx, ly, lz = -0.45, 0.78, -0.42
    shade = np.clip(nx * lx + ny * ly + nz * lz, 0.25, 1.0)

    # Color ramp: lower green -> upper bright meadow -> school plateau -> gray roads -> dark buildings
    t_h = np.clip((h_clamped - (-2.2)) / 3.2, 0.0, 1.0)
    pr = (62 + t_h * 55) * shade * ao
    pg = (108 + t_h * 68) * shade * ao
    pb = (56 + t_h * 34) * shade * ao

    # Highlight roads, plateaus, pitches, buildings in preview
    in_road = d_drive_signed <= 0.0
    pr = np.where(in_road, 65 * shade, pr)
    pg = np.where(in_road, 72 * shade, pg)
    pb = np.where(in_road, 80 * shade, pb)

    pr = np.where(upper_mask, 165 * shade * ao, pr)
    pg = np.where(upper_mask, 160 * shade * ao, pg)
    pb = np.where(upper_mask, 148 * shade * ao, pb)

    pr = np.where(lower_mask, 132 * shade * ao, pr)
    pg = np.where(lower_mask, 138 * shade * ao, pg)
    pb = np.where(lower_mask, 134 * shade * ao, pb)

    pr = np.where(school_crown_mask, 118 * shade, pr)
    pg = np.where(school_crown_mask, 142 * shade, pg)
    pb = np.where(school_crown_mask, 162 * shade, pb)

    pr = np.where(bld_mask, 210, pr)
    pg = np.where(bld_mask, 215, pg)
    pb = np.where(bld_mask, 222, pb)

    # Subtle 0.25 m contour lines
    contour = np.abs(np.mod(h_clamped + 4.0, 0.25) - 0.125) < 0.012
    pr = np.where(contour & ~bld_mask, pr * 0.85, pr)
    pg = np.where(contour & ~bld_mask, pg * 0.85, pg)
    pb = np.where(contour & ~bld_mask, pb * 0.85, pb)

    prev = np.stack([np.clip(pr, 0, 255), np.clip(pg, 0, 255), np.clip(pb, 0, 255)], axis=-1).astype(np.uint8)
    Image.fromarray(prev).save(OUT_PREVIEW, optimize=True)

    print(
        f"Generated {OUT_PNG.name} ({OUT_PNG.stat().st_size} bytes) "
        f"min={h_clamped.min():.3f}m max={h_clamped.max():.3f}m"
    )


if __name__ == "__main__":
    main()
