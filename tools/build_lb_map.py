"""Convert real OpenStreetMap Labudovo Brdo data (data/raw/map.osm) into maps/labudovo_brdo.json.

Covers all four 8-building residential groups around OS 14. oktobar / Gimnazija Patrijarh Pavle
plus the school building, schoolyard, sports pitches, real streets/paths, and real terrace
plateaus (inner 4 buildings = upper plato at street level y=0.0, outer 4 buildings = lower
plato at y=-1.8, connected by drivable ramps, plus gradual +0.8 school hill).
"""
from __future__ import annotations

import json
import math
import xml.etree.ElementTree as ET
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
OSM_PATH = ROOT / "data" / "raw" / "map.osm"
OUT_PATH = ROOT / "maps" / "labudovo_brdo.json"

# Source crop in raw local meters around OSM bounds center, then centered & scaled for gameplay.
RAW_XMIN, RAW_XMAX = -165.0, 95.0
RAW_ZMIN, RAW_ZMAX = -120.0, 290.0
ORIGIN_X = (RAW_XMIN + RAW_XMAX) * 0.5  # -35.0
ORIGIN_Z = (RAW_ZMIN + RAW_ZMAX) * 0.5  # +85.0
SCALE = 0.50

HALF_X = round((RAW_XMAX - RAW_XMIN) * 0.5 * SCALE, 2)  # 65.0
HALF_Z = round((RAW_ZMAX - RAW_ZMIN) * 0.5 * SCALE, 2)  # 102.5

# Explicitly exclude out-of-sector stray way on the southern edge.
EXCLUDE_WAYS = {"392662461"}  # Serdara Janka Vukotica 5

GROUP_BY_STREET_RANGE = {
    "yellow": ("Једанаесте крајишке дивизије", {"57", "59", "61", "63", "65", "67", "69", "71"}),
    "blue": ("Једанаесте крајишке дивизије", {"41", "43", "45", "47", "49", "51", "53", "55"}),
    "red": ("Сердара Јанка Вукотића", {"2", "4", "6", "8", "10", "12", "14", "16"}),
    "green": ("Сердара Јанка Вукотића", {"18", "20", "22", "24", "26", "28", "30", "32"}),
}

# Real Labudovo Brdo 4+4 plateau split:
# In every 8-building group, the 4 buildings closer to the school sit on the UPPER plato (y = 0.0, flush with street),
# and the 4 outer buildings sit on the LOWER plato (y = -1.8, ~1 floor lower).
UPPER_LOWER_HOUSES = {
    "yellow": ({"61", "63", "69", "71"}, {"57", "59", "65", "67"}),
    "blue":   ({"49", "51", "47", "45"}, {"53", "55", "43", "41"}),
    "red":    ({"16", "14", "8", "6"},   {"12", "10", "4", "2"}),
    "green":  ({"22", "24", "30", "32"}, {"18", "20", "26", "28"}),
}


def point_in_poly(px: float, pz: float, poly: list[list[float]]) -> bool:
    inside = False
    n = len(poly)
    j = n - 1
    for i in range(n):
        xi, zi = poly[i]
        xj, zj = poly[j]
        if ((zi > pz) != (zj > pz)) and (px < (xj - xi) * (pz - zi) / ((zj - zi) or 1e-9) + xi):
            inside = not inside
        j = i
    return inside


def dist_point_seg(px: float, pz: float, ax: float, az: float, bx: float, bz: float) -> float:
    vx, vz = bx - ax, bz - az
    wx, wz = px - ax, pz - az
    c1 = vx * wx + vz * wz
    if c1 <= 0.0:
        return math.hypot(px - ax, pz - az)
    c2 = vx * vx + vz * vz
    if c2 <= c1:
        return math.hypot(px - bx, pz - bz)
    t = c1 / c2
    return math.hypot(px - (ax + t * vx), pz - (az + t * vz))


def min_dist_to_building(px: float, pz: float, poly: list[list[float]]) -> float:
    if point_in_poly(px, pz, poly):
        return -1.0
    best = 1e9
    n = len(poly)
    for i in range(n):
        ax, az = poly[i]
        bx, bz = poly[(i + 1) % n]
        best = min(best, dist_point_seg(px, pz, ax, az, bx, bz))
    return best


def find_clear_point(tx: float, tz: float, buildings: list[dict], clearance: float = 3.2) -> list[float]:
    def is_clear(x: float, z: float) -> bool:
        if abs(x) > HALF_X - clearance or abs(z) > HALF_Z - clearance:
            return False
        for b in buildings:
            if min_dist_to_building(x, z, b["poly"]) < clearance:
                return False
        return True

    if is_clear(tx, tz):
        return [round(tx, 2), round(tz, 2)]
    for radius in range(1, 25):
        for step in range(16):
            ang = step * (math.tau / 16.0)
            cx = tx + math.cos(ang) * radius
            cz = tz + math.sin(ang) * radius
            if is_clear(cx, cz):
                return [round(cx, 2), round(cz, 2)]
    raise RuntimeError(f"Could not find clear point near ({tx}, {tz})")


def classify_building(tags: dict[str, str]) -> tuple[str, float]:
    st = tags.get("addr:street", "")
    hn = tags.get("addr:housenumber", "")
    for group_name, (street, nums) in GROUP_BY_STREET_RANGE.items():
        if st == street and hn in nums:
            return group_name, 6.4
    if tags.get("building") == "school":
        return "school", 4.6
    return "other", 3.6


def build_group_plateaus_and_ramps(buildings: list[dict]) -> tuple[list[dict], list[dict]]:
    """Compute exact oriented 4-corner upper/lower plateau polygons and ramps for all 4 clusters."""
    plateaus: list[dict] = []
    ramps: list[dict] = []

    for grp, (upper_nums, lower_nums) in UPPER_LOWER_HOUSES.items():
        up_b = [b for b in buildings if b["group"] == grp and b["label"].split()[-1] in upper_nums]
        lo_b = [b for b in buildings if b["group"] == grp and b["label"].split()[-1] in lower_nums]
        assert len(up_b) == 4 and len(lo_b) == 4, f"Expected 4+4 in {grp}, got {len(up_b)}+{len(lo_b)}"

        # Compute cluster centers and axis pointing from upper-4 center -> lower-4 center.
        def center_of(bs: list[dict]) -> tuple[float, float]:
            pts = [p for b in bs for p in b["poly"]]
            return sum(p[0] for p in pts) / len(pts), sum(p[1] for p in pts) / len(pts)

        ux0, uz0 = center_of(up_b)
        lx0, lz0 = center_of(lo_b)
        dx, dz = lx0 - ux0, lz0 - uz0
        L = math.hypot(dx, dz)
        # fwd points from upper plato toward lower plato; right is perpendicular across the courtyard.
        fx, fz = dx / L, dz / L
        rx, rz = -fz, fx
        ox, oz = (ux0 + lx0) * 0.5, (uz0 + lz0) * 0.5

        def proj(pt: list[float]) -> tuple[float, float]:
            vx, vz = pt[0] - ox, pt[1] - oz
            return vx * fx + vz * fz, vx * rx + vz * rz

        def unproj(along: float, across: float) -> list[float]:
            x = max(-HALF_X + 1.0, min(HALF_X - 1.0, ox + along * fx + across * rx))
            z = max(-HALF_Z + 1.0, min(HALF_Z - 1.0, oz + along * fz + across * rz))
            return [round(x, 2), round(z, 2)]

        up_pts = [proj(p) for b in up_b for p in b["poly"]]
        lo_pts = [proj(p) for b in lo_b for p in b["poly"]]

        # Seam sits cleanly halfway between the furthest upper building vertex and nearest lower building vertex.
        up_max_a = max(p[0] for p in up_pts)
        lo_min_a = min(p[0] for p in lo_pts)
        seam_a = (up_max_a + lo_min_a) * 0.5

        all_across = [p[1] for p in up_pts + lo_pts]
        pad_side = 2.6
        pad_end = 3.2
        min_r = min(all_across) - pad_side
        max_r = max(all_across) + pad_side
        up_min_a = min(p[0] for p in up_pts) - pad_end
        lo_max_a = max(p[0] for p in lo_pts) + pad_end

        upper_poly = [
            unproj(up_min_a, min_r),
            unproj(seam_a, min_r),
            unproj(seam_a, max_r),
            unproj(up_min_a, max_r),
        ]
        lower_poly = [
            unproj(seam_a, min_r),
            unproj(lo_max_a, min_r),
            unproj(lo_max_a, max_r),
            unproj(seam_a, max_r),
        ]

        plateaus.append({
            "id": f"{grp}_upper",
            "group": grp,
            "kind": "upper",
            "poly": upper_poly,
            "elevation": 0.0,
        })
        plateaus.append({
            "id": f"{grp}_lower",
            "group": grp,
            "kind": "lower",
            "poly": lower_poly,
            "elevation": -1.8,
        })

        # Main central ramp right down the middle of the courtyard (across = 0.0), bridging upper -> lower.
        ramp_half_len = 4.6
        ramps.append({
            "id": f"{grp}_ramp_main",
            "start": unproj(seam_a - ramp_half_len, 0.0),
            "end": unproj(seam_a + ramp_half_len, 0.0),
            "width": 7.4,
            "y0": 0.0,
            "y1": -1.8,
        })

        # Outer flank ramp on the far end of the lower plato (across = 0.0) so tanks can enter/exit from the outer road too.
        ramps.append({
            "id": f"{grp}_ramp_outer",
            "start": unproj(lo_max_a + 3.8, 0.0),
            "end": unproj(lo_max_a - 4.2, 0.0),
            "width": 7.0,
            "y0": 0.0,
            "y1": -1.8,
        })

    return plateaus, ramps


def main() -> None:
    tree = ET.parse(OSM_PATH)
    root = tree.getroot()
    b = root.find("bounds")
    assert b is not None
    minlat, minlon, maxlat, maxlon = map(
        float, (b.attrib["minlat"], b.attrib["minlon"], b.attrib["maxlat"], b.attrib["maxlon"])
    )
    clat = (minlat + maxlat) * 0.5
    clon = (minlon + maxlon) * 0.5
    cos_lat = math.cos(math.radians(clat))

    nodes: dict[str, tuple[float, float]] = {}
    for n in root.findall("node"):
        lat = float(n.attrib["lat"])
        lon = float(n.attrib["lon"])
        rx = (lon - clon) * 111320.0 * cos_lat
        rz = -(lat - clat) * 111320.0
        nodes[n.attrib["id"]] = (rx, rz)

    def to_game(rx: float, rz: float) -> list[float]:
        return [round((rx - ORIGIN_X) * SCALE, 2), round((rz - ORIGIN_Z) * SCALE, 2)]

    buildings: list[dict] = []
    areas: list[dict] = []
    roads: list[dict] = []

    for w in root.findall("way"):
        wid = w.attrib["id"]
        if wid in EXCLUDE_WAYS:
            continue
        tags = {t.attrib["k"]: t.attrib["v"] for t in w.findall("tag")}
        raw_pts = [nodes[nd.attrib["ref"]] for nd in w.findall("nd") if nd.attrib["ref"] in nodes]
        if len(raw_pts) < 2:
            continue
        cx = sum(p[0] for p in raw_pts) / len(raw_pts)
        cz = sum(p[1] for p in raw_pts) / len(raw_pts)

        if "building" in tags:
            if not (RAW_XMIN <= cx <= RAW_XMAX and RAW_ZMIN <= cz <= RAW_ZMAX):
                continue
            pts = [to_game(rx, rz) for rx, rz in raw_pts]
            if len(pts) >= 4 and pts[0] == pts[-1]:
                pts = pts[:-1]
            if len(pts) < 3:
                continue
            group_name, height = classify_building(tags)
            xs = [p[0] for p in pts]
            zs = [p[1] for p in pts]
            buildings.append({
                "id": wid,
                "group": group_name,
                "label": f"{tags.get('addr:street', '')} {tags.get('addr:housenumber', '')}".strip(),
                "height": height,
                "poly": pts,
                "aabb": [round(min(xs), 2), round(min(zs), 2), round(max(xs), 2), round(max(zs), 2)],
            })
        elif tags.get("leisure") == "pitch" or tags.get("amenity") == "school":
            if not (RAW_XMIN <= cx <= RAW_XMAX and RAW_ZMIN <= cz <= RAW_ZMAX):
                continue
            pts = [to_game(rx, rz) for rx, rz in raw_pts]
            if len(pts) >= 4 and pts[0] == pts[-1]:
                pts = pts[:-1]
            if len(pts) < 3:
                continue
            kind = "pitch" if tags.get("leisure") == "pitch" else "schoolyard"
            areas.append({
                "id": wid,
                "kind": kind,
                "sport": tags.get("sport", ""),
                "poly": pts,
            })
        elif "highway" in tags:
            htype = tags["highway"]
            if htype not in ("tertiary", "residential", "service", "footway", "path", "steps"):
                continue
            gpts = [to_game(rx, rz) for rx, rz in raw_pts]
            if not any(abs(p[0]) <= HALF_X + 4.0 and abs(p[1]) <= HALF_Z + 4.0 for p in gpts):
                continue
            clipped = [
                [round(max(-HALF_X, min(HALF_X, p[0])), 2), round(max(-HALF_Z, min(HALF_Z, p[1])), 2)]
                for p in gpts
            ]
            width = 4.6 if htype == "tertiary" else (3.6 if htype == "residential" else (2.4 if htype == "service" else 1.3))
            roads.append({
                "id": wid,
                "kind": htype,
                "width": width,
                "pts": clipped,
            })

    plateaus, ramps = build_group_plateaus_and_ramps(buildings)

    # Gradual school hill: flat +0.8 top covers the ENTIRE school building & both sports pitches
    # (school x=[-36.2,-22.4], z=[-35.6,+30.3]; pitches x=[-11.6,+5.7], z=[-23.6,+29.4]),
    # sloping gently down to street level y=0.0 outside.
    hills = [
        {
            "id": "school_hill",
            "center": [-17.0, -1.0],
            "rx": 42.0,
            "rz": 56.0,
            "flat_rx": 26.0,
            "flat_rz": 40.0,
            "height": 0.8,
        },
    ]

    # Balanced spawns: clear of buildings and not straddling any retaining wall edge.
    desired_spawns = [
        (0.0, -38.0),    # North-central open approach toward schoolyard
        (45.0, 90.0),    # SE open road
        (45.0, -70.0),   # NE open road
        (-45.0, 88.0),   # SW Green lower plato
        (-5.0, -52.0),   # North central plaza
        (5.0, 56.0),     # South central road
        (-52.0, -2.0),   # West of school
        (46.0, 8.0),     # East central street
    ]
    spawns = [find_clear_point(x, z, buildings, clearance=3.5) for x, z in desired_spawns]

    # Bubble spots: Mystery (?) in the central schoolyard + 4 side Buffs right at each cluster's central courtyard ramp.
    desired_bubbles = [
        (0.0, 2.0, True, 14.0),
    ]
    for rm in ramps:
        if rm["id"].endswith("_ramp_main"):
            mx = (rm["start"][0] + rm["end"][0]) * 0.5
            mz = (rm["start"][1] + rm["end"][1]) * 0.5
            desired_bubbles.append((mx, mz, False, 12.0))

    bubble_spots = []
    for x, z, is_mystery, respawn in desired_bubbles:
        pt = find_clear_point(x, z, buildings, clearance=3.0)
        bubble_spots.append({"pos": pt, "mystery": is_mystery, "respawn": respawn})

    data = {
        "name": "Labudovo Brdo (4 Sectors + School)",
        "source": "data/raw/map.osm",
        "scale": SCALE,
        "half_x": HALF_X,
        "half_z": HALF_Z,
        "buildings": buildings,
        "areas": areas,
        "roads": roads,
        "plateaus": plateaus,
        "ramps": ramps,
        "hills": hills,
        "spawns": spawns,
        "bubble_spots": bubble_spots,
    }
    OUT_PATH.write_text(json.dumps(data, ensure_ascii=False, indent=2), encoding="utf-8")

    counts: dict[str, int] = {}
    for item in buildings:
        counts[item["group"]] = counts.get(item["group"], 0) + 1
    print(f"WROTE {OUT_PATH.name}: half=({HALF_X}x{HALF_Z}) buildings={len(buildings)} groups={counts} plateaus={len(plateaus)} ramps={len(ramps)} spawns={len(spawns)} bubbles={len(bubble_spots)}")


if __name__ == "__main__":
    main()
