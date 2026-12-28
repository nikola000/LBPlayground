extends Control
## Lightweight 2D combat feedback overlay: directional damage arc + subtle screen vignette.

var host: Node = null


func setup(host_node: Node) -> void:
	host = host_node
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _draw() -> void:
	if host == null:
		return
	var flash: float = float(host.get("damage_flash"))
	var low_hp: float = float(host.get("low_hp_pulse"))
	var edge_a: float = clampf(flash * 0.42 + low_hp * 0.22, 0.0, 0.42)
	if edge_a > 0.005:
		var col := Color(0.95, 0.14, 0.14, edge_a)
		var edge: float = minf(size.x, size.y) * (0.045 + low_hp * 0.015)
		draw_rect(Rect2(0.0, 0.0, size.x, edge), col, true)
		draw_rect(Rect2(0.0, size.y - edge, size.x, edge), col, true)
		draw_rect(Rect2(0.0, edge, edge, maxf(0.0, size.y - edge * 2.0)), col, true)
		draw_rect(Rect2(size.x - edge, edge, edge, maxf(0.0, size.y - edge * 2.0)), col, true)
		if low_hp > 0.05:
			var soft_col := Color(0.85, 0.08, 0.10, low_hp * 0.10)
			var inner: float = edge * 0.75
			draw_rect(Rect2(edge, edge, maxf(0.0, size.x - edge * 2.0), inner), soft_col, true)
			draw_rect(Rect2(edge, size.y - edge - inner, maxf(0.0, size.x - edge * 2.0), inner), soft_col, true)

	var kflash: float = clampf(float(host.get("kill_flash")), 0.0, 1.0)
	if kflash > 0.005:
		var ke: float = minf(size.x, size.y) * 0.028
		var kcol := Color(0.45, 0.96, 0.68, kflash * 0.26)
		draw_rect(Rect2(0.0, 0.0, size.x, ke), kcol, true)
		draw_rect(Rect2(0.0, size.y - ke, size.x, ke), kcol, true)
		draw_rect(Rect2(0.0, ke, ke, maxf(0.0, size.y - ke * 2.0)), kcol, true)
		draw_rect(Rect2(size.x - ke, ke, ke, maxf(0.0, size.y - ke * 2.0)), kcol, true)

	var rear_p: float = float(host.get("rear_hit_pulse"))
	if rear_p > 0.005:
		var ra: float = clampf(rear_p, 0.0, 1.0)
		var band_h: float = maxf(26.0, minf(size.x, size.y) * 0.075)
		draw_rect(Rect2(0.0, size.y - band_h, size.x, band_h), Color(1.0, 0.38, 0.12, ra * 0.36), true)
		var cx: float = size.x * 0.5
		var by: float = size.y - band_h * 0.42
		var chev := PackedVector2Array([
			Vector2(cx, by + 11.0),
			Vector2(cx - 22.0, by - 7.0),
			Vector2(cx - 12.0, by - 7.0),
			Vector2(cx, by + 3.0),
			Vector2(cx + 12.0, by - 7.0),
			Vector2(cx + 22.0, by - 7.0)
		])
		draw_colored_polygon(chev, Color(1.0, 0.62, 0.24, ra * 0.92))

	var center := size * 0.5
	var scope_b: float = float(host.get("scope_blend"))
	if scope_b > 0.01:
		var a: float = clampf(scope_b, 0.0, 1.0)
		var scope_pitch: float = clampf(float(host.get("scope_pitch_offset")), -1.0, 1.0)
		var ret_center := center + Vector2(0.0, -scope_pitch * size.y * 0.14 * a)
		var ring_r: float = minf(size.x, size.y) * 0.40
		# Subtle dark optic border framing (light enough to keep peripheral awareness)
		var vig_col := Color(0.02, 0.04, 0.06, 0.34 * a)
		var border_t: float = maxf(24.0, minf(size.x, size.y) * 0.08)
		draw_rect(Rect2(0.0, 0.0, size.x, border_t), vig_col, true)
		draw_rect(Rect2(0.0, size.y - border_t, size.x, border_t), vig_col, true)
		draw_rect(Rect2(0.0, border_t, border_t * 1.4, maxf(0.0, size.y - border_t * 2.0)), vig_col, true)
		draw_rect(Rect2(size.x - border_t * 1.4, border_t, border_t * 1.4, maxf(0.0, size.y - border_t * 2.0)), vig_col, true)
		# Outer optic ring + inner tactical ring
		draw_arc(ret_center, ring_r, 0.0, TAU, 64, Color(0.75, 0.92, 1.0, 0.48 * a), 2.2, true)
		draw_arc(ret_center, ring_r + 3.0, 0.0, TAU, 64, Color(0.02, 0.05, 0.08, 0.55 * a), 3.0, true)
		# Fine crosshair stadia lines with open center gap
		var line_col := Color(0.86, 0.96, 1.0, 0.62 * a)
		var sh_line := Color(0.02, 0.05, 0.08, 0.52 * a)
		var gap: float = 16.0
		for dir in [Vector2.LEFT, Vector2.RIGHT, Vector2.UP, Vector2.DOWN]:
			var p0: Vector2 = ret_center + dir * gap
			var p1: Vector2 = ret_center + dir * ring_r
			draw_line(p0, p1, sh_line, 3.0, true)
			draw_line(p0, p1, line_col, 1.5, true)
		# Mil-dot range ticks along horizontal and vertical axes
		for step in range(1, 5):
			var d: float = gap + float(step) * (ring_r - gap) * 0.20
			var tick: float = 7.0 if step % 2 == 0 else 4.0
			draw_line(ret_center + Vector2(-d, -tick), ret_center + Vector2(-d, tick), line_col, 1.5, true)
			draw_line(ret_center + Vector2(d, -tick), ret_center + Vector2(d, tick), line_col, 1.5, true)
			draw_line(ret_center + Vector2(-tick, -d), ret_center + Vector2(tick, -d), line_col, 1.5, true)
			draw_line(ret_center + Vector2(-tick, d), ret_center + Vector2(tick, d), line_col, 1.5, true)
		# Crisp glowing center dot
		draw_circle(ret_center, 3.2, Color(0.02, 0.05, 0.08, 0.70 * a))
		draw_circle(ret_center, 2.0, Color(1.0, 0.86, 0.40, 0.92 * a))

	var hm_t: float = float(host.get("hit_marker_timer"))
	if hm_t > 0.005:
		var is_kill: bool = bool(host.get("hit_marker_kill"))
		var max_t: float = 0.36 if is_kill else 0.26
		var norm: float = clampf(hm_t / max_t, 0.0, 1.0)
		var pop: float = 1.0 - norm
		var alpha: float = clampf(norm * 1.4, 0.0, 1.0)
		var inner_r: float = (9.0 + pop * 7.0) if is_kill else (6.0 + pop * 4.5)
		var outer_r: float = (23.0 + pop * 10.0) if is_kill else (16.0 + pop * 6.0)
		var thick: float = 3.6 if is_kill else 2.8
		var hm_col: Color = Color(1.0, 0.34, 0.24, alpha) if is_kill else Color(1.0, 0.94, 0.65, alpha)
		var sh_col := Color(0.02, 0.04, 0.07, alpha * 0.72)
		for k in range(4):
			var ang: float = PI * 0.25 + float(k) * PI * 0.5
			var dir := Vector2(cos(ang), sin(ang))
			var p0: Vector2 = center + dir * inner_r
			var p1: Vector2 = center + dir * outer_r
			draw_line(p0, p1, sh_col, thick + 2.4, true)
			draw_line(p0, p1, hm_col, thick, true)
		if is_kill:
			draw_arc(center, outer_r + 3.0 + pop * 8.0, 0.0, TAU, 24, Color(1.0, 0.45, 0.30, alpha * 0.55), 2.0, true)

	var indicators: Array = host.get("hit_indicators")
	if not indicators.is_empty():
		var my_id: int = host.multiplayer.get_unique_id() if host.multiplayer != null else 0
		var tgts: Dictionary = host.get("targets")
		if tgts.has(my_id):
			var my_pos := Vector2(tgts[my_id][0])
			var ref_yaw: float = float(host.get("camera_yaw")) if host.call("_is_turret_camera") else 0.0
			var radius: float = minf(size.x, size.y) * 0.23
			for item in indicators:
				var src: Vector2 = Vector2(item["pos"])
				var d: Vector2 = src - my_pos
				if d.length_squared() < 0.01:
					continue
				var ttl: float = float(item["ttl"])
				var max_ttl: float = maxf(0.01, float(item["max_ttl"]))
				var alpha: float = clampf(ttl / max_ttl, 0.0, 1.0)
				var world_yaw: float = atan2(-d.x, -d.y)
				# Positive screen angle goes clockwise from up (-Y)
				var rel_angle: float = -angle_difference(ref_yaw, world_yaw) - PI * 0.5
				var is_rear: bool = bool(item.get("rear", false))
				var arc_span: float = 0.62 if is_rear else 0.46
				var col_arc: Color = Color(1.0, 0.48, 0.16, alpha * 0.95) if is_rear else Color(1.0, 0.28, 0.24, alpha * 0.88)
				draw_arc(center, radius, rel_angle - arc_span * 0.5, rel_angle + arc_span * 0.5, 14, col_arc, 9.0 if is_rear else 7.0, true)
				var tip := center + Vector2(cos(rel_angle), sin(rel_angle)) * (radius + (18.0 if is_rear else 14.0))
				var left := center + Vector2(cos(rel_angle - 0.16), sin(rel_angle - 0.16)) * (radius + 2.0)
				var right := center + Vector2(cos(rel_angle + 0.16), sin(rel_angle + 0.16)) * (radius + 2.0)
				draw_colored_polygon(PackedVector2Array([tip, left, right]), Color(1.0, 0.62, 0.24, alpha * 0.98) if is_rear else Color(1.0, 0.42, 0.34, alpha * 0.95))

	var popups: Variant = host.get("damage_popups")
	if popups is Array and not popups.is_empty():
		var cam: Camera3D = host.get("camera") as Camera3D
		if is_instance_valid(cam):
			var font: Font = ThemeDB.fallback_font
			for pop in popups:
				var wpos: Vector3 = Vector3(pop["world"])
				var ttl: float = float(pop["ttl"])
				var max_ttl: float = maxf(0.01, float(pop["max_ttl"]))
				var progress: float = clampf(1.0 - ttl / max_ttl, 0.0, 1.0)
				var rise: float = (1.0 - pow(1.0 - progress, 2.0)) * 1.45
				var proj_world := wpos + Vector3(0.0, rise, 0.0)
				if cam.is_position_behind(proj_world):
					continue
				var spos: Vector2 = cam.unproject_position(proj_world)
				spos.x += float(pop["drift_x"]) * progress
				var alpha: float = clampf((ttl / max_ttl) * 2.2, 0.0, 1.0)
				var is_big: bool = bool(pop["big"])
				var fsize: int = 24 if is_big else 19
				var txt: String = str(pop["text"])
				var col: Color = Color(pop["color"])
				col.a = alpha
				var out_col := Color(0.02, 0.04, 0.08, alpha * 0.92)
				var tsize: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsize)
				var draw_p := Vector2(spos.x - tsize.x * 0.5, spos.y)
				draw_string_outline(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, 5, out_col)
				draw_string(font, draw_p, txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsize, col)

	_draw_offscreen_tactical_indicators()


static func project_edge_indicator(cam: Camera3D, vp_size: Vector2, world_3d: Vector3, margin_x: float = 64.0, margin_top: float = 92.0, margin_bottom: float = 84.0) -> Dictionary:
	if not is_instance_valid(cam) or vp_size.x < 160.0 or vp_size.y < 160.0:
		return {"offscreen": false}
	var behind: bool = cam.is_position_behind(world_3d)
	var sp: Vector2 = cam.unproject_position(world_3d)
	if not behind and sp.x >= margin_x and sp.x <= vp_size.x - margin_x and sp.y >= margin_top and sp.y <= vp_size.y - margin_bottom:
		return {"offscreen": false}
	var center := vp_size * 0.5
	var dir: Vector2 = (center - sp) if behind else (sp - center)
	if dir.length_squared() < 0.0001:
		dir = Vector2.DOWN
	else:
		dir = dir.normalized()
	var half_w: float = maxf(24.0, center.x - margin_x)
	var top_h: float = maxf(24.0, center.y - margin_top)
	var bot_h: float = maxf(24.0, vp_size.y - margin_bottom - center.y)
	var tx: float = (half_w / absf(dir.x)) if absf(dir.x) > 0.0001 else 1e9
	var ty: float = ((top_h if dir.y < 0.0 else bot_h) / absf(dir.y)) if absf(dir.y) > 0.0001 else 1e9
	var t: float = minf(tx, ty)
	var edge_p: Vector2 = center + dir * t
	edge_p.x = clampf(edge_p.x, margin_x, vp_size.x - margin_x)
	edge_p.y = clampf(edge_p.y, margin_top, vp_size.y - margin_bottom)
	return {"offscreen": true, "pos": edge_p, "angle": atan2(dir.y, dir.x), "dir": dir}


func _draw_offscreen_tactical_indicators() -> void:
	if host == null or not bool(host.get("connected")):
		return
	var res_v: Variant = host.get("current_result")
	if not (res_v is Dictionary):
		return
	var res: Dictionary = res_v
	if res.is_empty() or bool(res.get("lobby", false)) or bool(res.get("finished", false)):
		return
	var cam: Camera3D = host.get("camera") as Camera3D
	if not is_instance_valid(cam):
		return
	var my_id: int = host.multiplayer.get_unique_id() if host.multiplayer != null else 0
	var tgts: Dictionary = host.get("targets")
	if not tgts.has(my_id):
		return
	var mine: Array = tgts[my_id]
	var my_pos := Vector2(mine[0])
	var my_tm: int = int(mine[22]) if mine.size() > 22 else 0
	var my_cls: int = int(mine[24]) if mine.size() > 24 else 0
	var mode: String = str(res.get("mode", "ffa"))
	var tcols: Array = res.get("tcol", [1, 2, 0, 3])
	var items: Array[Dictionary] = []

	# 1. Active Team Tactical Pings
	var pings: Variant = host.get("minimap_pings")
	if pings is Array:
		for p in pings:
			if p is Dictionary and bool(p.get("team_ping", false)):
				items.append({"pos": Vector2(p["pos"]), "label": "PING", "color": Color(p.get("color", Color("5ee8ff")))})

	# 2. CTF Flags
	if mode == "ctf" and res.has("ctf"):
		for cinfo in res["ctf"]:
			if cinfo is Array and cinfo.size() >= 4:
				var ctm: int = int(cinfo[0])
				var cpos := Vector2(cinfo[2])
				var ccol: Color = host.ModeSystem.team_color(ctm, tcols)
				var clbl: String = "OUR FLAG" if (my_tm > 0 and ctm == my_tm) else "FLAG"
				items.append({"pos": cpos, "label": clbl, "color": ccol})

	# 3. VIP targets
	if mode == "vip" and res.has("vip"):
		for vid_v in res["vip"]:
			var vid: int = int(vid_v)
			if vid == 0 or vid == my_id or not tgts.has(vid):
				continue
			var vd: Array = tgts[vid]
			if int(vd[3]) <= 0:
				continue
			var vtm: int = int(vd[22]) if vd.size() > 22 else 0
			var is_ally: bool = my_tm > 0 and vtm == my_tm
			items.append({"pos": Vector2(vd[0]), "label": "ALLY VIP" if is_ally else "VIP", "color": Color("ffd86b") if is_ally else Color("ff6b6b")})

	# 4. Boss / Juggernaut
	if mode == "juggernaut":
		var bid: int = int(res.get("boss", 0))
		if bid != 0 and bid != my_id and tgts.has(bid) and int(tgts[bid][3]) > 0:
			items.append({"pos": Vector2(tgts[bid][0]), "label": "BOSS", "color": Color("ff9447")})

	# 5. Capture Zone / KOTH Active Hill
	if mode == "capture" or mode == "koth":
		var cz_p := Vector2(res.get("cz_pos", Vector2(-2.3, 4.5)))
		items.append({"pos": cz_p, "label": "HILL" if mode == "koth" else "ZONE", "color": Color("5ee8ff")})

	# 6. Nearest wounded teammate (<= 45% HP) for Engineer
	if my_cls == host.TankClasses.CLASS_ENGINEER and my_tm > 0 and int(mine[3]) > 0:
		var best_d2: float = 1e9
		var best_p := Vector2.ZERO
		var found_wounded: bool = false
		for pid_v in tgts.keys():
			var pid: int = int(pid_v)
			if pid == my_id:
				continue
			var pd: Array = tgts[pid]
			if int(pd[3]) <= 0 or (pd.size() <= 22 or int(pd[22]) != my_tm):
				continue
			var pcls: int = int(pd[24]) if pd.size() > 24 else 0
			var pmhp: int = maxi(1, host.TankClasses.max_hp(pcls))
			if float(int(pd[3])) / float(pmhp) <= 0.45:
				var d2: float = my_pos.distance_squared_to(Vector2(pd[0]))
				if d2 < best_d2:
					best_d2 = d2
					best_p = Vector2(pd[0])
					found_wounded = true
		if found_wounded:
			items.append({"pos": best_p, "label": "HEAL", "color": Color("6ef0a8")})

	if items.is_empty():
		return
	var font: Font = ThemeDB.fallback_font
	var drawn: int = 0
	for it in items:
		if drawn >= 5:
			break
		var w2: Vector2 = Vector2(it["pos"])
		var gy: float = host.MapData.get_ground_height(host.map_data, w2)
		var proj: Dictionary = project_edge_indicator(cam, size, Vector3(w2.x, gy + 1.2, w2.y))
		if not bool(proj.get("offscreen", false)):
			continue
		drawn += 1
		var epos: Vector2 = proj["pos"]
		var ang: float = float(proj["angle"])
		var dir: Vector2 = proj["dir"]
		var col: Color = Color(it["color"])
		var dist_m: int = int(round(my_pos.distance_to(w2)))
		var lbl: String = "%s %dm" % [str(it["label"]), dist_m]
		# Directional chevron pointing outward toward off-screen target
		var tip: Vector2 = epos + dir * 13.0
		var perp := Vector2(-dir.y, dir.x)
		var left_pt: Vector2 = epos - dir * 2.0 + perp * 8.0
		var right_pt: Vector2 = epos - dir * 2.0 - perp * 8.0
		draw_colored_polygon(PackedVector2Array([tip, left_pt, right_pt]), Color(col.r, col.g, col.b, 0.95))
		# Compact pill behind chevron
		var pill_c: Vector2 = epos - dir * 22.0
		var tsz: Vector2 = font.get_string_size(lbl, HORIZONTAL_ALIGNMENT_CENTER, -1, 12)
		var pw: float = tsz.x + 12.0
		var ph: float = 20.0
		var pr := Rect2(pill_c.x - pw * 0.5, pill_c.y - ph * 0.5, pw, ph)
		pr.position.x = clampf(pr.position.x, 8.0, size.x - pw - 8.0)
		pr.position.y = clampf(pr.position.y, 8.0, size.y - ph - 8.0)
		draw_rect(pr, Color(0.04, 0.08, 0.14, 0.86), true)
		draw_rect(pr, Color(col.r, col.g, col.b, 0.85), false, 1.5)
		draw_string(font, Vector2(pr.position.x + 6.0, pr.position.y + 14.0), lbl, HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color(col.r, col.g, col.b, 0.98))
		var _unused_ang: float = ang
