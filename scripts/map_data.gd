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
		"spawns": spawns,
		"bubble_spots": bubble_spots
	}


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
