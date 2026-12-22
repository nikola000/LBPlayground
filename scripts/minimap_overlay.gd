extends Control
## Lightweight HUD minimap/radar and expandable full-screen tactical map for Labudovo Brdo.

var host: Node = null
var expanded_mode: bool = false
var _cached_size: Vector2 = Vector2.ZERO
var _half_x: float = 100.0
var _half_z: float = 100.0
var _pad: float = 7.0
var _plateaus: Array[Dictionary] = []
var _pitches: Array[Dictionary] = []
var _roads: Array[PackedVector2Array] = []
var _ramps: Array[Dictionary] = []
var _buildings: Array[Dictionary] = []


func setup(host_node: Node, is_expanded: bool = false) -> void:
	host = host_node
	expanded_mode = is_expanded
	_pad = 16.0 if expanded_mode else 7.0
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rebuild_cache()


func _gui_input(event: InputEvent) -> void:
	if host == null:
		return
	var clicked: bool = false
	var tap_pos: Vector2 = Vector2.ZERO
	if event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		clicked = true
		tap_pos = event.position
	elif event is InputEventScreenTouch and event.pressed:
		clicked = true
		tap_pos = event.position
	if clicked:
		accept_event()
		if expanded_mode and host.has_method("_is_team_ping_available") and host.call("_is_team_ping_available"):
			var world_pos: Vector2 = _mini_to_world(tap_pos)
			if host.has_method("_send_team_ping"):
				host.call("_send_team_ping", world_pos)
			if host.has_method("_toggle_minimap_expanded"):
				host.call("_toggle_minimap_expanded", false)
		elif host.has_method("_toggle_minimap_expanded"):
			host.call("_toggle_minimap_expanded")


func _world_to_mini(p: Vector2) -> Vector2:
	var usable: Vector2 = size - Vector2(_pad * 2.0, _pad * 2.0)
	if usable.x <= 1.0 or usable.y <= 1.0:
		return Vector2.ZERO
	var nx: float = clampf((p.x + _half_x) / (_half_x * 2.0), 0.0, 1.0)
	var nz: float = clampf((p.y + _half_z) / (_half_z * 2.0), 0.0, 1.0)
	return Vector2(_pad + nx * usable.x, _pad + nz * usable.y)


func _mini_to_world(local_pos: Vector2) -> Vector2:
	var usable: Vector2 = size - Vector2(_pad * 2.0, _pad * 2.0)
	if usable.x <= 1.0 or usable.y <= 1.0:
		return Vector2.ZERO
	var nx: float = clampf((local_pos.x - _pad) / usable.x, 0.0, 1.0)
	var nz: float = clampf((local_pos.y - _pad) / usable.y, 0.0, 1.0)
	return Vector2((nx * 2.0 - 1.0) * _half_x, (nz * 2.0 - 1.0) * _half_z)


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
			"col": Color(0.55, 0.53, 0.48, 0.45) if elev >= -0.5 else Color(0.42, 0.47, 0.45, 0.38)
		})

	for ar in md.get("areas", []):
		if str(ar.get("kind", "")) == "pitch":
			var is_tennis: bool = "tennis" in str(ar.get("sport", ""))
			_pitches.append({
				"pts": _map_poly(ar["poly"]),
				"col": Color(0.76, 0.42, 0.28, 0.72) if is_tennis else Color(0.24, 0.62, 0.34, 0.72)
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

	var sc: float = 1.85 if expanded_mode else 1.0
	var rect := Rect2(Vector2.ZERO, size)
	draw_rect(rect, Color(0.05, 0.11, 0.16, 0.94 if expanded_mode else 0.84), true)
	draw_rect(Rect2(_pad, _pad, size.x - _pad * 2.0, size.y - _pad * 2.0), Color(0.16, 0.30, 0.20, 0.62), true)

	for pl in _plateaus:
		var pts: PackedVector2Array = pl["pts"]
		if pts.size() >= 3:
			draw_colored_polygon(pts, pl["col"])

	for pi in _pitches:
		var pts: PackedVector2Array = pi["pts"]
		if pts.size() >= 3:
			draw_colored_polygon(pts, pi["col"])

	for rpts in _roads:
		draw_polyline(rpts, Color(0.18, 0.22, 0.25, 0.88), 2.0 * sc, true)

	for rm in _ramps:
		draw_line(rm["a"], rm["b"], Color("e8bf4a"), 2.6 * sc, true)

	for b in _buildings:
		var pts: PackedVector2Array = b["pts"]
		if pts.size() >= 3:
			draw_colored_polygon(pts, b["col"])

	# Active action pings (shots / mystery bubble spawns / tactical team pings)
	var pings: Array = host.get("minimap_pings")
	for ping in pings:
		var p_ttl: float = float(ping["ttl"])
		var p_max: float = maxf(0.01, float(ping["max_ttl"]))
		var progress: float = clampf(1.0 - p_ttl / p_max, 0.0, 1.0)
		var p_col: Color = ping["color"]
		var pp: Vector2 = _world_to_mini(Vector2(ping["pos"]))
		if bool(ping.get("team_ping", false)):
			var fade_a: float = clampf(p_ttl / 0.85, 0.0, 1.0)
			var pulse_w: float = fmod(progress * 4.5, 1.0)
			var rad_t: float = (4.0 + pulse_w * 13.5) * sc
			draw_arc(pp, rad_t, 0.0, TAU, 24, Color(p_col.r, p_col.g, p_col.b, (1.0 - pulse_w) * 0.95 * fade_a), 2.4 * sc, true)
			draw_arc(pp, 5.2 * sc, 0.0, TAU, 18, Color(1.0, 1.0, 1.0, 0.92 * fade_a), 1.6 * sc, true)
			draw_circle(pp, 3.0 * sc, Color(p_col.r, p_col.g, p_col.b, fade_a))
			var cr: float = 7.5 * sc
			draw_line(pp + Vector2(-cr, 0.0), pp + Vector2(cr, 0.0), Color(p_col.r, p_col.g, p_col.b, 0.85 * fade_a), 1.4 * sc, true)
			draw_line(pp + Vector2(0.0, -cr), pp + Vector2(0.0, cr), Color(p_col.r, p_col.g, p_col.b, 0.85 * fade_a), 1.4 * sc, true)
		else:
			var p_alpha: float = (1.0 - progress) * 0.92
			var rad: float = (3.5 + progress * 11.5) * sc
			draw_arc(pp, rad, 0.0, TAU, 20, Color(p_col.r, p_col.g, p_col.b, p_alpha), 2.0 * sc, true)
			draw_circle(pp, 2.2 * sc, Color(p_col.r, p_col.g, p_col.b, p_alpha))

	# Mode-specific tactical overlays on minimap (Capture / KOTH / LTS / CTF / Supply Drop)
	var res_dict: Dictionary = host.get("current_result")
	var mm_mode: String = str(res_dict.get("mode", "ffa")) if res_dict != null else "ffa"
	if res_dict != null and (mm_mode == "capture" or mm_mode == "koth"):
		var cz_pos: Vector2 = Vector2(res_dict.get("cz_pos", Vector2(-2.3, 4.5)))
		var cz_owner: int = int(res_dict.get("cz_own", 0))
		var cz_col: Color = Color("ffd859") if mm_mode == "koth" else Color("e8f2fa")
		if mm_mode == "capture":
			if cz_owner == 1:
				cz_col = Color("4da6ff")
			elif cz_owner == 2:
				cz_col = Color("ff6b6b")
			elif cz_owner == -1:
				cz_col = Color("ffb84d")
		elif cz_owner == -1:
			cz_col = Color("ff785a")
		elif cz_owner != 0:
			cz_col = Color("6ef0a8")
		var cz_mini: Vector2 = _world_to_mini(cz_pos)
		var cz_edge: Vector2 = _world_to_mini(cz_pos + Vector2(9.5, 0.0))
		var cz_r: float = maxf(6.0, cz_mini.distance_to(cz_edge))
		draw_circle(cz_mini, cz_r, Color(cz_col.r, cz_col.g, cz_col.b, 0.18))
		draw_arc(cz_mini, cz_r, 0.0, TAU, 28, Color(cz_col.r, cz_col.g, cz_col.b, 0.88), 2.0 * sc, true)
	elif res_dict != null and mm_mode == "lts":
		var lts_pos: Vector2 = Vector2(res_dict.get("cz_pos", Vector2(-2.3, 4.5)))
		var lts_rad: float = float(res_dict.get("lts_r", 95.0))
		var lts_mini: Vector2 = _world_to_mini(lts_pos)
		var lts_edge: Vector2 = _world_to_mini(lts_pos + Vector2(lts_rad, 0.0))
		var lts_r: float = maxf(4.0, lts_mini.distance_to(lts_edge))
		draw_arc(lts_mini, lts_r, 0.0, TAU, 36, Color("ff5c5c"), 2.2 * sc, true)
	elif res_dict != null and mm_mode == "ctf" and res_dict.has("ctf"):
		var ctf_tcol: Array = res_dict.get("tcol", [1, 2, 0, 3])
		for cinfo in res_dict["ctf"]:
			if cinfo is Array and cinfo.size() >= 4:
				var ctm: int = int(cinfo[0])
				var chome: Vector2 = _world_to_mini(Vector2(cinfo[1]))
				var cpos: Vector2 = _world_to_mini(Vector2(cinfo[2]))
				var ccol: Color = host.ModeSystem.team_color(ctm, ctf_tcol)
				draw_arc(chome, 6.2 * sc, 0.0, TAU, 18, Color(ccol.r, ccol.g, ccol.b, 0.65), 1.8 * sc, true)
				draw_circle(cpos, 3.8 * sc, Color("fff3a8"))
				draw_circle(cpos, 2.6 * sc, ccol)
	# Team sector plateau bases (TDM, Capture Zone, CTF, VIP, Forge Teams)
	if res_dict != null and res_dict.has("tbases") and mm_mode != "ctf":
		for binfo in res_dict["tbases"]:
			if binfo is Array and binfo.size() >= 3:
				var bsec: int = clampi(int(binfo[1]), 0, host.ModeSystem.TEAM_SECTOR_COLORS.size() - 1)
				var bcol: Color = host.ModeSystem.TEAM_SECTOR_COLORS[bsec]
				var bpos: Vector2 = _world_to_mini(Vector2(binfo[2]))
				draw_circle(bpos, 5.5 * sc, Color(bcol.r, bcol.g, bcol.b, 0.22))
				draw_arc(bpos, 5.8 * sc, 0.0, TAU, 18, Color(bcol.r, bcol.g, bcol.b, 0.85), 1.6 * sc, true)
	# KOTH 5s warning marker for next hill location
	if res_dict != null and mm_mode == "koth" and res_dict.has("koth_next"):
		var kn_mini: Vector2 = _world_to_mini(Vector2(res_dict["koth_next"]))
		var kn_edge: Vector2 = _world_to_mini(Vector2(res_dict["koth_next"]) + Vector2(9.5, 0.0))
		var kn_r: float = maxf(6.0, kn_mini.distance_to(kn_edge))
		for seg in range(12):
			var a0: float = float(seg) * (TAU / 12.0)
			var a1: float = a0 + (TAU / 24.0)
			draw_arc(kn_mini, kn_r, a0, a1, 4, Color(1.0, 0.86, 0.35, 0.85), 2.0 * sc, true)
	if res_dict != null and res_dict.has("sdrop"):
		var sd_arr = res_dict["sdrop"]
		if sd_arr is Array and sd_arr.size() >= 2:
			var sdp: Vector2 = _world_to_mini(Vector2(sd_arr[0]))
			var sd_active: bool = str(sd_arr[1]) == "active"
			draw_arc(sdp, (6.0 if sd_active else 8.0) * sc, 0.0, TAU, 20, Color("ffd859"), 2.0 * sc, true)
			draw_circle(sdp, 3.2 * sc, Color("ffd859") if sd_active else Color(1.0, 0.85, 0.35, 0.55))

	# Active explosive barrels
	var vbarrels: Dictionary = host.get("visual_barrels")
	if vbarrels != null:
		for bnode in vbarrels.values():
			if bnode == null or not is_instance_valid(bnode) or not bnode.visible:
				continue
			var bp2: Vector2 = _world_to_mini(Vector2(bnode.position.x, bnode.position.z))
			draw_circle(bp2, 2.3 * sc, Color("ff5c42"))

	# Active bubbles
	var vbubbles: Dictionary = host.get("visual_bubbles")
	for bdata in vbubbles.values():
		var root_node: Node3D = bdata.get("root")
		if root_node == null or not root_node.visible:
			continue
		var bp: Vector2 = _world_to_mini(Vector2(root_node.position.x, root_node.position.z))
		var lbl: Label3D = bdata.get("label")
		var is_myst: bool = lbl != null and lbl.text == "?"
		draw_circle(bp, (3.2 if is_myst else 2.4) * sc, Color("ffd859") if is_myst else Color("5ce1ff"))

	# Players (remote enemies first, local player on top)
	var my_id: int = host.multiplayer.get_unique_id() if host.multiplayer != null else 0
	var vtanks: Dictionary = host.get("visual_tanks")
	var tgts: Dictionary = host.get("targets")
	var tyaws: Dictionary = host.get("turret_world_yaws")
	var font: Font = ThemeDB.fallback_font

	for pid in vtanks.keys():
		if pid == my_id:
			continue
		if not tgts.has(pid) or int(tgts[pid][3]) <= 0:
			continue
		var troot: Node3D = vtanks[pid].get("root")
		if troot == null or not troot.visible:
			continue
		var ep: Vector2 = _world_to_mini(Vector2(troot.position.x, troot.position.z))
		var dot_col: Color = Color("ff5c6c")
		if res_dict != null and str(res_dict.get("mode", "ffa")) != "ffa" and tgts.has(my_id):
			var my_tm: int = int(tgts[my_id][22]) if tgts[my_id].size() > 22 else 0
			var e_tm: int = int(tgts[pid][22]) if tgts[pid].size() > 22 else 0
			if my_tm > 0 and e_tm == my_tm:
				dot_col = Color("52b5ff")
		var boss_id_m: int = int(res_dict.get("boss", 0)) if res_dict != null else 0
		var vip_arr_m: Array = res_dict.get("vip", []) if res_dict != null else []
		var is_crowned: bool = (mm_mode == "juggernaut" and pid == boss_id_m) or (mm_mode == "vip" and vip_arr_m.has(pid))
		if is_crowned:
			draw_arc(ep, 6.2 * sc, 0.0, TAU, 16, Color("ffd859"), 2.0 * sc, true)
		draw_circle(ep, 4.4 * sc, Color(0.08, 0.08, 0.10, 0.95))
		draw_circle(ep, 3.2 * sc, dot_col)
		if expanded_mode and font != null:
			var tag: Label3D = vtanks[pid].get("tag")
			var pname: String = tag.text if tag != null else "P"
			draw_string(font, ep + Vector2(8.0, -6.0), pname, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("ffccd2"))

	if vtanks.has(my_id) and tgts.has(my_id) and int(tgts[my_id][3]) > 0:
		var mroot: Node3D = vtanks[my_id].get("root")
		if mroot != null and mroot.visible:
			var mp: Vector2 = _world_to_mini(Vector2(mroot.position.x, mroot.position.z))
			var yaw: float = float(tyaws.get(my_id, float(tgts[my_id][2])))
			var fwd := Vector2(-sin(yaw), -cos(yaw)).normalized()
			var right := Vector2(-fwd.y, fwd.x)
			var cone := PackedVector2Array([
				mp,
				mp + (fwd * 15.0 * sc - right * 7.0 * sc),
				mp + (fwd * 15.0 * sc + right * 7.0 * sc)
			])
			draw_colored_polygon(cone, Color(1.0, 0.92, 0.55, 0.22))
			var arrow := PackedVector2Array([
				mp + fwd * 6.2 * sc,
				mp - fwd * 4.2 * sc + right * 4.2 * sc,
				mp - fwd * 2.4 * sc,
				mp - fwd * 4.2 * sc - right * 4.2 * sc
			])
			draw_colored_polygon(arrow, Color("fff3a8"))
			draw_polyline(PackedVector2Array([arrow[0], arrow[1], arrow[2], arrow[3], arrow[0]]), Color(0.10, 0.14, 0.18, 0.95), 1.4, true)
			if expanded_mode and font != null:
				draw_string(font, mp + Vector2(10.0, -8.0), "YOU", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("fff3a8"))

	# Frame border + North tick + subtle tap hint
	draw_rect(rect, Color(0.55, 0.72, 0.82, 0.65), false, 2.0 if expanded_mode else 1.5)
	draw_line(Vector2(size.x * 0.5, 1.0), Vector2(size.x * 0.5, 7.0 if expanded_mode else 5.0), Color("ffcf70"), 2.2)
	if font != null:
		if expanded_mode:
			var can_ping: bool = host.has_method("_is_team_ping_available") and host.call("_is_team_ping_available")
			var hint_txt: String = "TAP MAP TO PING TEAM  |  TAP OUTSIDE TO CLOSE" if can_ping else "TAP MAP TO CLOSE  |  GOLD = RAMPS  |  YELLOW = ?"
			draw_string(font, Vector2(14.0, size.y - 10.0), hint_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("72e8ff") if can_ping else Color(0.84, 0.91, 0.96, 0.88))
		else:
			draw_string(font, Vector2(size.x - 24.0, size.y - 5.0), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(0.85, 0.92, 0.98, 0.72))
