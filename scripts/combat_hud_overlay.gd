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
