extends RefCounted
## Shared Labudovo Brdo map loader and fast 2D polygon collision checks (server + client).

const DEFAULT_MAP_PATH: String = "res://maps/labudovo_brdo.json"


static func load_map(path: String = DEFAULT_MAP_PATH) -> Dictionary:
	var fallback: Dictionary = {
		"name": "Fallback Arena",
		"half_x": 28.0,
		"half_z": 28.0,
		"buildings": [],
		"areas": [],
		"roads": [],
		"plateaus": [],
		"ramps": [],
		"hills": [],
		"spawns": [Vector2(-22, -21), Vector2(22, 21), Vector2(22, -21), Vector2(-22, 21), Vector2(0, -23), Vector2(0, 23), Vector2(-23, 0), Vector2(23, 0)],
		"bubble_spots": []
	}
	if not FileAccess.file_exists(path):
		push_warning("Map file not found: %s" % path)
		return fallback
	var text: String = FileAccess.get_file_as_string(path)
	var parsed: Variant = JSON.parse_string(text)
	if typeof(parsed) != TYPE_DICTIONARY:
		push_warning("Invalid map JSON: %s" % path)
		return fallback
	var raw: Dictionary = parsed
	var buildings: Array[Dictionary] = []
	for b in raw.get("buildings", []):
		var poly := PackedVector2Array()
		for pt in b.get("poly", []):
			poly.append(Vector2(float(pt[0]), float(pt[1])))
		if poly.size() < 3:
			continue
		var ab: Array = b.get("aabb", [0, 0, 0, 0])
		var rect := Rect2(float(ab[0]), float(ab[1]), float(ab[2]) - float(ab[0]), float(ab[3]) - float(ab[1]))
		buildings.append({
			"id": str(b.get("id", "")),
			"group": str(b.get("group", "other")),
			"label": str(b.get("label", "")),
			"height": float(b.get("height", 6.0)),
			"poly": poly,
			"aabb": rect
		})
	var areas: Array[Dictionary] = []
	for a in raw.get("areas", []):
		var poly := PackedVector2Array()
		for pt in a.get("poly", []):
			poly.append(Vector2(float(pt[0]), float(pt[1])))
		if poly.size() < 3:
			continue
		areas.append({
			"id": str(a.get("id", "")),
			"kind": str(a.get("kind", "schoolyard")),
			"sport": str(a.get("sport", "")),
			"poly": poly
		})
	var roads: Array[Dictionary] = []
	for r in raw.get("roads", []):
		var pts := PackedVector2Array()
		for pt in r.get("pts", []):
			pts.append(Vector2(float(pt[0]), float(pt[1])))
		if pts.size() < 2:
			continue
		roads.append({
			"id": str(r.get("id", "")),
			"kind": str(r.get("kind", "service")),
			"width": float(r.get("width", 2.4)),
			"pts": pts
		})
	var plateaus: Array[Dictionary] = []
	for pl in raw.get("plateaus", []):
		var poly := PackedVector2Array()
		if pl.has("poly"):
			for pt in pl.get("poly", []):
				poly.append(Vector2(float(pt[0]), float(pt[1])))
		elif pl.has("rect"):
			var rc: Array = pl.get("rect", [0.0, 0.0, 0.0, 0.0])
			if rc.size() >= 4:
				poly.append(Vector2(float(rc[0]), float(rc[1])))
				poly.append(Vector2(float(rc[2]), float(rc[1])))
				poly.append(Vector2(float(rc[2]), float(rc[3])))
				poly.append(Vector2(float(rc[0]), float(rc[3])))
		if poly.size() < 3:
			continue
		var min_x: float = poly[0].x
		var max_x: float = poly[0].x
		var min_z: float = poly[0].y
		var max_z: float = poly[0].y
		for pt in poly:
			min_x = minf(min_x, pt.x)
			max_x = maxf(max_x, pt.x)
			min_z = minf(min_z, pt.y)
			max_z = maxf(max_z, pt.y)
		plateaus.append({
			"id": str(pl.get("id", "")),
			"group": str(pl.get("group", "")),
			"kind": str(pl.get("kind", "lower")),
			"poly": poly,
			"aabb": Rect2(min_x, min_z, max_x - min_x, max_z - min_z),
			"elevation": float(pl.get("elevation", 0.0))
		})
	var ramps: Array[Dictionary] = []
	for rm in raw.get("ramps", []):
		var s: Array = rm.get("start", [0.0, 0.0])
		var e: Array = rm.get("end", [0.0, 0.0])
		if s.size() < 2 or e.size() < 2:
			continue
		ramps.append({
			"id": str(rm.get("id", "")),
			"start": Vector2(float(s[0]), float(s[1])),
			"end": Vector2(float(e[0]), float(e[1])),
			"width": float(rm.get("width", 7.0)),
			"y0": float(rm.get("y0", 0.0)),
			"y1": float(rm.get("y1", -1.8))
		})
	var hills: Array[Dictionary] = []
	for hl in raw.get("hills", []):
		var c: Array = hl.get("center", [0.0, 0.0])
		if c.size() < 2:
			continue
		hills.append({
			"id": str(hl.get("id", "")),
			"center": Vector2(float(c[0]), float(c[1])),
			"rx": maxf(1.0, float(hl.get("rx", 30.0))),
			"rz": maxf(1.0, float(hl.get("rz", 30.0))),
			"flat_rx": maxf(0.5, float(hl.get("flat_rx", 15.0))),
			"flat_rz": maxf(0.5, float(hl.get("flat_rz", 15.0))),
			"height": float(hl.get("height", 0.8))
		})
	var spawns: Array[Vector2] = []
	for sp in raw.get("spawns", []):
		spawns.append(Vector2(float(sp[0]), float(sp[1])))
	var bubble_spots: Array[Dictionary] = []
	for bs in raw.get("bubble_spots", []):
		var p: Array = bs.get("pos", [0.0, 0.0])
		bubble_spots.append({
			"pos": Vector2(float(p[0]), float(p[1])),
			"mystery": bool(bs.get("mystery", false)),
			"respawn": float(bs.get("respawn", 12.0))
		})
	return {
		"name": str(raw.get("name", "Labudovo Brdo")),
		"half_x": float(raw.get("half_x", 65.0)),
		"half_z": float(raw.get("half_z", 102.5)),
		"buildings": buildings,
		"areas": areas,
		"roads": roads,
		"plateaus": plateaus,
		"ramps": ramps,
		"hills": hills,
		"spawns": spawns,
		"bubble_spots": bubble_spots
	}


static func get_ground_height(map_data: Dictionary, p: Vector2) -> float:
	# 1. Ramps smoothly bridge plateaus and override the retaining-wall step inside their footprint.
	for rm in map_data.get("ramps", []):
		var s: Vector2 = rm["start"]
		var e: Vector2 = rm["end"]
		var dir: Vector2 = e - s
		var length: float = dir.length()
		if length < 0.1:
			continue
		var fwd: Vector2 = dir / length
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var rel: Vector2 = p - s
		var along: float = rel.dot(fwd)
		var across: float = absf(rel.dot(right))
		if along >= -0.05 and along <= length + 0.05 and across <= float(rm["width"]) * 0.5:
			var t: float = clampf(along / length, 0.0, 1.0)
			return lerpf(float(rm["y0"]), float(rm["y1"]), t)
	# 2. Lower plateaus drop below street/upper-plato level.
	for pl in map_data.get("plateaus", []):
		if str(pl.get("kind", "")) == "lower":
			var ab: Rect2 = pl["aabb"]
			if ab.has_point(p) and Geometry2D.is_point_in_polygon(p, pl["poly"]):
				return float(pl["elevation"])
	# 3. Gradual hills (e.g. school & schoolyard mound).
	var h: float = 0.0
	for hl in map_data.get("hills", []):
		var c: Vector2 = hl["center"]
		var dx_out: float = (p.x - c.x) / float(hl["rx"])
		var dz_out: float = (p.y - c.y) / float(hl["rz"])
		var d_out: float = sqrt(dx_out * dx_out + dz_out * dz_out)
		if d_out >= 1.0:
			continue
		var dx_flat: float = (p.x - c.x) / float(hl["flat_rx"])
		var dz_flat: float = (p.y - c.y) / float(hl["flat_rz"])
		var d_flat: float = sqrt(dx_flat * dx_flat + dz_flat * dz_flat)
		if d_flat <= 1.0:
			h = maxf(h, float(hl["height"]))
		else:
			var t: float = clampf((d_flat - 1.0) / maxf(0.001, (d_flat / maxf(0.001, d_out)) - 1.0), 0.0, 1.0)
			var u: float = 1.0 - t
			var smooth: float = u * u * (3.0 - 2.0 * u)
			h = maxf(h, float(hl["height"]) * smooth)
	return h


static func step_blocked(map_data: Dictionary, from_p: Vector2, to_p: Vector2, max_step: float = 0.55) -> bool:
	var h0: float = get_ground_height(map_data, from_p)
	var h1: float = get_ground_height(map_data, to_p)
	if absf(h1 - h0) > max_step:
		return true
	# Also check midpoint so fast movement cannot skip across a narrow ledge.
	var hm: float = get_ground_height(map_data, from_p.lerp(to_p, 0.5))
	return absf(hm - h0) > max_step or absf(h1 - hm) > max_step


static func projectile_hits_terrain(map_data: Dictionary, p: Vector2, proj_y: float) -> bool:
	return get_ground_height(map_data, p) > proj_y - 0.15


static func building_base_height(map_data: Dictionary, b: Dictionary) -> float:
	var aabb: Rect2 = b["aabb"]
	return get_ground_height(map_data, aabb.get_center())


static func circle_hits_map(map_data: Dictionary, p: Vector2, radius: float) -> bool:
	var hx: float = float(map_data.get("half_x", 28.0))
	var hz: float = float(map_data.get("half_z", 28.0))
	if absf(p.x) > hx - radius or absf(p.y) > hz - radius:
		return true
	var r_sq: float = radius * radius
	for b in map_data.get("buildings", []):
		var aabb: Rect2 = b["aabb"]
		if not aabb.grow(radius).has_point(p):
			continue
		var poly: PackedVector2Array = b["poly"]
		if Geometry2D.is_point_in_polygon(p, poly):
			return true
		var n: int = poly.size()
		for i in range(n):
			var a: Vector2 = poly[i]
			var c: Vector2 = poly[(i + 1) % n]
			var closest: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, c)
			if p.distance_squared_to(closest) <= r_sq:
				return true
	return false
