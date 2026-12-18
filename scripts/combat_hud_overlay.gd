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

	var center := size * 0.5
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
	if indicators.is_empty():
		return
	var my_id: int = host.multiplayer.get_unique_id() if host.multiplayer != null else 0
	var tgts: Dictionary = host.get("targets")
	if not tgts.has(my_id):
		return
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
		var arc_span: float = 0.46
		var col_arc := Color(1.0, 0.28, 0.24, alpha * 0.88)
		draw_arc(center, radius, rel_angle - arc_span * 0.5, rel_angle + arc_span * 0.5, 14, col_arc, 7.0, true)
		var tip := center + Vector2(cos(rel_angle), sin(rel_angle)) * (radius + 14.0)
		var left := center + Vector2(cos(rel_angle - 0.14), sin(rel_angle - 0.14)) * (radius + 2.0)
		var right := center + Vector2(cos(rel_angle + 0.14), sin(rel_angle + 0.14)) * (radius + 2.0)
		draw_colored_polygon(PackedVector2Array([tip, left, right]), Color(1.0, 0.42, 0.34, alpha * 0.95))
