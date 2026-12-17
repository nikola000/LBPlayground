extends RefCounted
## Shared Labudovo Brdo map loader and fast 2D polygon collision checks (server + client).

const DEFAULT_MAP_PATH: String = "res://maps/labudovo_brdo.json"
const DEFAULT_HEIGHTMAP_META: String = "res://maps/labudovo_brdo_height.json"


static func _load_heightmap(meta_path: String = DEFAULT_HEIGHTMAP_META) -> Dictionary:
	if not FileAccess.file_exists(meta_path):
		return {}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(meta_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var meta: Dictionary = parsed
	var img_path: String = str(meta.get("image", ""))
	if img_path.is_empty() or not FileAccess.file_exists(img_path):
		return {}
	var raw_bytes: PackedByteArray = FileAccess.get_file_as_bytes(img_path)
	if raw_bytes.is_empty():
		return {}
	var img := Image.new()
	if img.load_png_from_buffer(raw_bytes) != OK:
		push_warning("Failed to decode heightmap PNG: %s" % img_path)
		return {}
	var w: int = img.get_width()
	var h: int = img.get_height()
	if w < 2 or h < 2:
		return {}
	if img.get_format() != Image.FORMAT_RGB8:
		img.convert(Image.FORMAT_RGB8)
	var data: PackedByteArray = img.get_data()
	var total: int = w * h
	if data.size() < total * 3:
		return {}
	var min_y: float = float(meta.get("min_y", -4.0))
	var max_y: float = float(meta.get("max_y", 4.0))
	var span_y: float = max_y - min_y
	var inv_u16: float = span_y / 65535.0
	var inv_u8: float = 1.0 / 255.0
	var heights := PackedFloat32Array()
	heights.resize(total)
	var aos := PackedFloat32Array()
	aos.resize(total)
	for i in range(total):
		var bi: int = i * 3
		var u16: int = (int(data[bi]) << 8) | int(data[bi + 1])
		heights[i] = min_y + float(u16) * inv_u16
		aos[i] = float(data[bi + 2]) * inv_u8
	return {
		"w": w,
		"h": h,
		"x_min": float(meta.get("x_min", -69.0)),
		"x_max": float(meta.get("x_max", 69.0)),
		"z_min": float(meta.get("z_min", -106.5)),
		"z_max": float(meta.get("z_max", 106.5)),
		"heights": heights,
		"ao": aos
	}


static func _sample_grid(hm: Dictionary, arr: PackedFloat32Array, p: Vector2) -> float:
	var w: int = int(hm["w"])
	var h: int = int(hm["h"])
	var x_min: float = float(hm["x_min"])
	var x_max: float = float(hm["x_max"])
	var z_min: float = float(hm["z_min"])
	var z_max: float = float(hm["z_max"])
	var fx: float = clampf((p.x - x_min) / maxf(0.001, x_max - x_min), 0.0, 1.0) * float(w - 1)
	var fz: float = clampf((p.y - z_min) / maxf(0.001, z_max - z_min), 0.0, 1.0) * float(h - 1)
	var x0: int = int(floorf(fx))
	var z0: int = int(floorf(fz))
	var x1: int = mini(x0 + 1, w - 1)
	var z1: int = mini(z0 + 1, h - 1)
	var tx: float = fx - float(x0)
	var tz: float = fz - float(z0)
	var r0: int = z0 * w
	var r1: int = z1 * w
	var h00: float = arr[r0 + x0]
	var h10: float = arr[r0 + x1]
	var h01: float = arr[r1 + x0]
	var h11: float = arr[r1 + x1]
	var hx0: float = h00 + (h10 - h00) * tx
	var hx1: float = h01 + (h11 - h01) * tx
	return hx0 + (hx1 - hx0) * tz


static func load_map(path: String = DEFAULT_MAP_PATH) -> Dictionary:
	var fallback: Dictionary = {
		"name": "Fallback Arena",
		"half_x": 28.0,
		"half_z": 28.0,
		"base_elevation": 0.0,
		"buildings": [],
		"obstacles": [],
		"areas": [],
		"roads": [],
		"plateaus": [],
		"ramps": [],
		"hills": [],
		"spawns": [Vector2(-22, -21), Vector2(22, 21), Vector2(22, -21), Vector2(-22, 21), Vector2(0, -23), Vector2(0, 23), Vector2(-23, 0), Vector2(23, 0)],
		"bubble_spots": [],
		"candidate_spots": []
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
	var obstacles: Array[Dictionary] = []
	for ob in raw.get("obstacles", []):
		var poly := PackedVector2Array()
		for pt in ob.get("poly", []):
			poly.append(Vector2(float(pt[0]), float(pt[1])))
		if poly.size() < 3:
			continue
		var ab: Array = ob.get("aabb", [0, 0, 0, 0])
		var rect := Rect2(float(ab[0]), float(ab[1]), float(ab[2]) - float(ab[0]), float(ab[3]) - float(ab[1]))
		obstacles.append({
			"id": str(ob.get("id", "")),
			"kind": str(ob.get("kind", "barrier")),
			"height": float(ob.get("height", 1.6)),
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
			"shape": str(hl.get("shape", "ellipse")),
			"combine": str(hl.get("combine", "add")),
			"center": Vector2(float(c[0]), float(c[1])),
			"rx": maxf(1.0, float(hl.get("rx", 30.0))),
			"rz": maxf(1.0, float(hl.get("rz", 30.0))),
			"flat_rx": maxf(0.5, float(hl.get("flat_rx", 15.0))),
			"flat_rz": maxf(0.5, float(hl.get("flat_rz", 15.0))),
			"margin": maxf(0.5, float(hl.get("margin", 5.0))),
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
	var result: Dictionary = {
		"name": str(raw.get("name", "Labudovo Brdo")),
		"half_x": float(raw.get("half_x", 65.0)),
		"half_z": float(raw.get("half_z", 102.5)),
		"base_elevation": float(raw.get("base_elevation", 0.0)),
		"buildings": buildings,
		"obstacles": obstacles,
		"areas": areas,
		"roads": roads,
		"plateaus": plateaus,
		"ramps": ramps,
		"hills": hills,
		"spawns": spawns,
		"bubble_spots": bubble_spots,
		"heightmap": _load_heightmap()
	}
	result["candidate_spots"] = build_candidate_spots(result)
	return result


static func get_terrain_ao(map_data: Dictionary, p: Vector2) -> float:
	var hm: Dictionary = map_data.get("heightmap", {})
	if hm.is_empty():
		return 1.0
	return _sample_grid(hm, hm["ao"], p)


static func get_base_terrain_height(map_data: Dictionary, p: Vector2) -> float:
	var hm: Dictionary = map_data.get("heightmap", {})
	if not hm.is_empty():
		return _sample_grid(hm, hm["heights"], p)
	var add_h: float = float(map_data.get("base_elevation", 0.0))
	var max_h: float = 0.0
	for hl in map_data.get("hills", []):
		var c: Vector2 = hl["center"]
		var contrib: float = 0.0
		if str(hl.get("shape", "ellipse")) == "box":
			var dx: float = maxf(0.0, absf(p.x - c.x) - float(hl["flat_rx"]))
			var dz: float = maxf(0.0, absf(p.y - c.y) - float(hl["flat_rz"]))
			var dist: float = sqrt(dx * dx + dz * dz)
			var margin: float = float(hl.get("margin", 5.0))
			if dist <= 0.0:
				contrib = float(hl["height"])
			elif dist < margin:
				var u: float = 1.0 - dist / margin
				contrib = float(hl["height"]) * (u * u * (3.0 - 2.0 * u))
		else:
			var dx_out: float = (p.x - c.x) / float(hl["rx"])
			var dz_out: float = (p.y - c.y) / float(hl["rz"])
			var d_out: float = sqrt(dx_out * dx_out + dz_out * dz_out)
			if d_out < 1.0:
				var dx_flat: float = (p.x - c.x) / float(hl["flat_rx"])
				var dz_flat: float = (p.y - c.y) / float(hl["flat_rz"])
				var d_flat: float = sqrt(dx_flat * dx_flat + dz_flat * dz_flat)
				if d_flat <= 1.0:
					contrib = float(hl["height"])
				else:
					var t: float = clampf((d_flat - 1.0) / maxf(0.001, (d_flat / maxf(0.001, d_out)) - 1.0), 0.0, 1.0)
					var u: float = 1.0 - t
					var smooth: float = u * u * (3.0 - 2.0 * u)
					contrib = float(hl["height"]) * smooth
		if str(hl.get("combine", "add")) == "max":
			max_h = maxf(max_h, contrib)
		else:
			add_h += contrib
	return add_h + max_h


static func is_on_ramp(map_data: Dictionary, p: Vector2, pad: float = 0.0) -> bool:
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
		if along >= -pad and along <= length + pad and across <= float(rm["width"]) * 0.5 + pad:
			return true
	return false


static func get_ground_height(map_data: Dictionary, p: Vector2) -> float:
	# 1. Ramps smoothly bridge plateaus and override retaining-wall steps inside their footprint.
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
		if along >= -0.10 and along <= length + 0.10 and across <= float(rm["width"]) * 0.5:
			var t: float = clampf(along / length, 0.0, 1.0)
			return lerpf(float(rm["y0"]), float(rm["y1"]), t)
	# 2. Upper plateaus stay flat at their designated elevation.
	for pl in map_data.get("plateaus", []):
		if str(pl.get("kind", "")) == "upper":
			var ab: Rect2 = pl["aabb"]
			if ab.has_point(p) and Geometry2D.is_point_in_polygon(p, pl["poly"]):
				return float(pl["elevation"])
	# 3. Lower plateaus drop below upper-plato level.
	for pl in map_data.get("plateaus", []):
		if str(pl.get("kind", "")) == "lower":
			var ab: Rect2 = pl["aabb"]
			if ab.has_point(p) and Geometry2D.is_point_in_polygon(p, pl["poly"]):
				return float(pl["elevation"])
	# 4. Smooth continuous base terrain + gradual hills.
	return get_base_terrain_height(map_data, p)


static func get_ground_normal(map_data: Dictionary, p: Vector2, eps: float = 0.65) -> Vector3:
	var h_xp: float = get_ground_height(map_data, Vector2(p.x + eps, p.y))
	var h_xm: float = get_ground_height(map_data, Vector2(p.x - eps, p.y))
	var h_zp: float = get_ground_height(map_data, Vector2(p.x, p.y + eps))
	var h_zm: float = get_ground_height(map_data, Vector2(p.x, p.y - eps))
	var gx: float = 0.0 if absf(h_xp - h_xm) > 0.85 else (h_xp - h_xm) / (2.0 * eps)
	var gz: float = 0.0 if absf(h_zp - h_zm) > 0.85 else (h_zp - h_zm) / (2.0 * eps)
	var n := Vector3(-gx, 1.0, -gz).normalized()
	if n.y < 0.90:
		n = Vector3(n.x, 0.90, n.z).normalized()
	return n


static func build_candidate_spots(map_data: Dictionary, step: float = 6.5, wall_clearance: float = 3.0) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var hx: float = float(map_data.get("half_x", 65.0))
	var hz: float = float(map_data.get("half_z", 102.5))
	var dirs: Array[Vector2] = [Vector2(1.0, 0.0), Vector2(-1.0, 0.0), Vector2(0.0, 1.0), Vector2(0.0, -1.0)]
	var x: float = -hx + 5.0
	while x <= hx - 5.0:
		var z: float = -hz + 5.0
		while z <= hz - 5.0:
			var p := Vector2(x, z)
			if not circle_hits_map(map_data, p, wall_clearance) and not is_on_ramp(map_data, p, 1.5):
				var flat_ok: bool = true
				for d in dirs:
					if step_blocked(map_data, p, p + d * 2.2):
						flat_ok = false
						break
				if flat_ok:
					spots.append(p)
			z += step
		x += step
	return spots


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
	for ob in map_data.get("obstacles", []):
		var aabb: Rect2 = ob["aabb"]
		if not aabb.grow(radius).has_point(p):
			continue
		var poly: PackedVector2Array = ob["poly"]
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
