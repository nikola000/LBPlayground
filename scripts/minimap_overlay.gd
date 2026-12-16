extends Control
## Lightweight non-blocking HUD minimap/radar for Labudovo Brdo.

var host: Node = null
var _cached_size: Vector2 = Vector2.ZERO
var _half_x: float = 100.0
var _half_z: float = 100.0
var _pad: float = 7.0
var _plateaus: Array[Dictionary] = []
var _pitches: Array[Dictionary] = []
var _roads: Array[PackedVector2Array] = []
var _ramps: Array[Dictionary] = []
var _buildings: Array[Dictionary] = []


func setup(host_node: Node) -> void:
	host = host_node
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rebuild_cache()


func _world_to_mini(p: Vector2) -> Vector2:
	var usable: Vector2 = size - Vector2(_pad * 2.0, _pad * 2.0)
	if usable.x <= 1.0 or usable.y <= 1.0:
		return Vector2.ZERO
	var nx: float = clampf((p.x + _half_x) / (_half_x * 2.0), 0.0, 1.0)
	var nz: float = clampf((p.y + _half_z) / (_half_z * 2.0), 0.0, 1.0)
	return Vector2(_pad + nx * usable.x, _pad + nz * usable.y)


func _map_poly(poly: PackedVector2Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	out.resize(poly.size())
	for i in range(poly.size()):
		out[i] = _world_to_mini(poly[i])
	return out


func _rebuild_cache() -> void:
	_plateaus.clear()
	_pitches.clear()
	_roads.clear()
	_ramps.clear()
	_buildings.clear()
	if host == null or size.x < 10.0 or size.y < 10.0:
		return
	var md: Dictionary = host.get("map_data")
	if md.is_empty():
		return
	_cached_size = size
	_half_x = maxf(10.0, float(md.get("half_x", 100.0)))
	_half_z = maxf(10.0, float(md.get("half_z", 100.0)))

	for pl in md.get("plateaus", []):
		var elev: float = float(pl.get("elevation", 0.0))
		_plateaus.append({
			"pts": _map_poly(pl["poly"]),
			"col": Color(0.55, 0.53, 0.48, 0.42) if elev >= -0.5 else Color(0.42, 0.47, 0.45, 0.36)
		})

	for ar in md.get("areas", []):
		if str(ar.get("kind", "")) == "pitch":
			var is_tennis: bool = "tennis" in str(ar.get("sport", ""))
			_pitches.append({
				"pts": _map_poly(ar["poly"]),
				"col": Color(0.76, 0.42, 0.28, 0.65) if is_tennis else Color(0.24, 0.62, 0.34, 0.65)
			})

	for rd in md.get("roads", []):
		if str(rd.get("kind", "")) in ["tertiary", "residential", "service"]:
			var pts: PackedVector2Array = rd["pts"]
			if pts.size() >= 2:
				_roads.append(_map_poly(pts))

	for rm in md.get("ramps", []):
		_ramps.append({
			"a": _world_to_mini(Vector2(rm["start"])),
			"b": _world_to_mini(Vector2(rm["end"]))
		})

	var b_cols: Dictionary = {
		"yellow": Color("d8b85c"),
		"blue": Color("74a4cc"),
		"red": Color("cc786c"),
		"green": Color("6fa87c"),
		"school": Color("cfd8d2"),
		"other": Color("8e9892")
	}
	for b in md.get("buildings", []):
		var grp: String = str(b.get("group", "other"))
		_buildings.append({
			"pts": _map_poly(b["poly"]),
			"col": b_cols.get(grp, Color("8e9892"))
		})


func _draw() -> void:
	if host == null:
		return
	if _cached_size != size or (_buildings.is_empty() and not (host.get("map_data") as Dictionary).is_empty()):
		_rebuild_cache()

	# Backdrop & border
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.05, 0.11, 0.16, 0.84), true)
	draw_rect(Rect2(_pad, _pad, size.x - _pad * 2.0, size.y - _pad * 2.0), Color(0.16, 0.30, 0.20, 0.55), true)

	for pl in _plateaus:
		var pts: PackedVector2Array = pl["pts"]
		if pts.size() >= 3:
			draw_colored_polygon(pts, pl["col"])

	for pi in _pitches:
		var pts: PackedVector2Array = pi["pts"]
		if pts.size() >= 3:
			draw_colored_polygon(pts, pi["col"])

	for rpts in _roads:
		draw_polyline(rpts, Color(0.18, 0.22, 0.25, 0.85), 2.0, true)

	for rm in _ramps:
		draw_line(rm["a"], rm["b"], Color("e8bf4a"), 2.4, true)

	for b in _buildings:
		var pts: PackedVector2Array = b["pts"]
		if pts.size() >= 3:
			draw_colored_polygon(pts, b["col"])

	# Active bubbles
	var vbubbles: Dictionary = host.get("visual_bubbles")
	for bdata in vbubbles.values():
		var root_node: Node3D = bdata.get("root")
		if root_node == null or not root_node.visible:
			continue
		var bp: Vector2 = _world_to_mini(Vector2(root_node.position.x, root_node.position.z))
		var lbl: Label3D = bdata.get("label")
		var is_myst: bool = lbl != null and lbl.text == "?"
		draw_circle(bp, 2.8 if is_myst else 2.2, Color("ffd859") if is_myst else Color("5ce1ff"))

	# Players (remote enemies first, local player on top)
	var my_id: int = host.multiplayer.get_unique_id() if host.multiplayer != null else 0
	var vtanks: Dictionary = host.get("visual_tanks")
	var tgts: Dictionary = host.get("targets")
	var tyaws: Dictionary = host.get("turret_world_yaws")

	for pid in vtanks.keys():
		if pid == my_id:
			continue
		if not tgts.has(pid) or int(tgts[pid][3]) <= 0:
			continue
		var troot: Node3D = vtanks[pid].get("root")
		if troot == null or not troot.visible:
			continue
		var ep: Vector2 = _world_to_mini(Vector2(troot.position.x, troot.position.z))
		draw_circle(ep, 4.4, Color(0.08, 0.08, 0.10, 0.95))
		draw_circle(ep, 3.2, Color("ff5c6c"))

	if vtanks.has(my_id) and tgts.has(my_id) and int(tgts[my_id][3]) > 0:
		var mroot: Node3D = vtanks[my_id].get("root")
		if mroot != null and mroot.visible:
			var mp: Vector2 = _world_to_mini(Vector2(mroot.position.x, mroot.position.z))
			var yaw: float = float(tyaws.get(my_id, float(tgts[my_id][2])))
			var fwd := Vector2(-sin(yaw), -cos(yaw)).normalized()
			var right := Vector2(-fwd.y, fwd.x)
			# Subtle aim/camera direction cone
			var cone := PackedVector2Array([
				mp,
				mp + (fwd * 15.0 - right * 7.0),
				mp + (fwd * 15.0 + right * 7.0)
			])
			draw_colored_polygon(cone, Color(1.0, 0.92, 0.55, 0.20))
			# Crisp player arrow
			var arrow := PackedVector2Array([
				mp + fwd * 6.2,
				mp - fwd * 4.2 + right * 4.2,
				mp - fwd * 2.4,
				mp - fwd * 4.2 - right * 4.2
			])
			draw_colored_polygon(arrow, Color("fff3a8"))
			draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.10, 0.14, 0.18, 0.95), 1.3, true)

	# Frame border + North tick
	draw_rect(rect, Color(0.55, 0.72, 0.82, 0.55), false, 1.5)
	draw_line(Vector2(size.x * 0.5, 1.0), Vector2(size.x * 0.5, 5.5), Color("ffcf70"), 2.0)
