"""Convert real OpenStreetMap Labudovo Brdo data (data/raw/map.osm) into maps/labudovo_brdo.json.

Covers all four 8-building residential groups around OS 14. oktobar / Gimnazija Patrijarh Pavle
plus the school building, schoolyard, sports pitches, and real streets/paths.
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
            # Keep road if at least one point lies inside the gameplay bounds.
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

    # Balanced spawns: 2 near each quadrant + 2 on E/W flanks of schoolyard, verified clear of all buildings.
    desired_spawns = [
        (0.0, -38.0),    # North-central open approach toward schoolyard
        (45.0, 90.0),    # SE (Green/Red south)
        (45.0, -70.0),   # NE (Blue group)
        (-45.0, 88.0),   # SW (Green lower plato)
        (-5.0, -52.0),   # North central plaza
        (5.0, 56.0),     # South central road
        (-52.0, -2.0),   # West of school
        (46.0, 8.0),     # East central street
    ]
    spawns = [find_clear_point(x, z, buildings, clearance=3.5) for x, z in desired_spawns]

    # Real Labudovo Brdo elevation plateaus:
    # - Street & upper plato (4 buildings closer to school in each group): y = 0.0
    # - Lower plato (4 outer buildings farther from school in each group): y = -1.8 (~3.5m real at 0.5x scale)
    # - School & schoolyard: gradual hill rising +0.8 (~1.6m real)
    plateaus = [
        {"id": "yellow_lower", "group": "yellow", "kind": "lower", "rect": [-58.0, -98.0, -28.0, -56.0], "elevation": -1.8},
        {"id": "yellow_upper", "group": "yellow", "kind": "upper", "rect": [-28.0, -96.0, 2.0, -54.0], "elevation": 0.0},
        {"id": "blue_lower", "group": "blue", "kind": "lower", "rect": [4.0, -58.0, 56.0, -32.0], "elevation": -1.8},
        {"id": "blue_upper", "group": "blue", "kind": "upper", "rect": [16.0, -32.0, 60.0, -8.0], "elevation": 0.0},
        {"id": "red_lower", "group": "red", "kind": "lower", "rect": [2.0, 36.0, 54.0, 62.0], "elevation": -1.8},
        {"id": "red_upper", "group": "red", "kind": "upper", "rect": [16.0, 12.0, 60.0, 36.0], "elevation": 0.0},
        {"id": "green_lower", "group": "green", "kind": "lower", "rect": [-62.0, 58.0, -30.0, 100.0], "elevation": -1.8},
        {"id": "green_upper", "group": "green", "kind": "upper", "rect": [-30.0, 56.0, 0.0, 98.0], "elevation": 0.0},
    ]

    # Drivable ramps connecting each lower plato (-1.8) to its upper plato (0.0) and outer flank (0.0).
    ramps = [
        {"id": "yellow_ramp_main", "start": [-23.0, -76.0], "end": [-33.0, -76.0], "width": 7.5, "y0": 0.0, "y1": -1.8},
        {"id": "yellow_ramp_south", "start": [-52.0, -52.0], "end": [-52.0, -61.0], "width": 7.0, "y0": 0.0, "y1": -1.8},
        {"id": "blue_ramp_main", "start": [34.0, -27.0], "end": [34.0, -37.0], "width": 7.5, "y0": 0.0, "y1": -1.8},
        {"id": "blue_ramp_west", "start": [0.0, -56.0], "end": [10.0, -56.0], "width": 7.0, "y0": 0.0, "y1": -1.8},
        {"id": "red_ramp_main", "start": [34.0, 31.0], "end": [34.0, 41.0], "width": 7.5, "y0": 0.0, "y1": -1.8},
        {"id": "red_ramp_west", "start": [-2.0, 58.0], "end": [8.0, 58.0], "width": 7.0, "y0": 0.0, "y1": -1.8},
        {"id": "green_ramp_main", "start": [-25.0, 76.0], "end": [-35.0, 76.0], "width": 7.5, "y0": 0.0, "y1": -1.8},
        {"id": "green_ramp_north", "start": [-55.0, 54.0], "end": [-55.0, 63.0], "width": 7.0, "y0": 0.0, "y1": -1.8},
    ]

    # Gradual school hill (~1.6m real rise around school & schoolyard).
    hills = [
        {"id": "school_hill", "center": [-14.0, -2.0], "rx": 38.0, "rz": 32.0, "flat_rx": 22.0, "flat_rz": 18.0, "height": 0.8},
    ]

    # Bubble spots: Mystery (?) in the central schoolyard + 4 side Buffs near the 4 residential groups.
    desired_bubbles = [
        (0.0, 2.0, True, 14.0),      # Center schoolyard Mystery (?)
        (-28.0, -76.0, False, 12.0), # Yellow sector ramp/plaza
        (34.0, -32.0, False, 12.0),  # Blue sector ramp/plaza
        (34.0, 36.0, False, 12.0),   # Red sector ramp/plaza
        (-30.0, 76.0, False, 12.0),  # Green sector ramp/plaza
    ]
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
    print(f"WROTE {OUT_PATH.name}: half=({HALF_X}x{HALF_Z}) buildings={len(buildings)} groups={counts} areas={len(areas)} roads={len(roads)} spawns={len(spawns)} bubbles={len(bubble_spots)}")


if __name__ == "__main__":
    main()
