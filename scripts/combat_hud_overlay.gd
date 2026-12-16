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
	if flash > 0.005:
		var a: float = clampf(flash * 0.42, 0.0, 0.36)
		var col := Color(0.95, 0.16, 0.16, a)
		var edge: float = minf(size.x, size.y) * 0.045
		draw_rect(Rect2(0.0, 0.0, size.x, edge), col, true)
		draw_rect(Rect2(0.0, size.y - edge, size.x, edge), col, true)
		draw_rect(Rect2(0.0, edge, edge, maxf(0.0, size.y - edge * 2.0)), col, true)
		draw_rect(Rect2(size.x - edge, edge, edge, maxf(0.0, size.y - edge * 2.0)), col, true)

	var indicators: Array = host.get("hit_indicators")
	if indicators.is_empty():
		return
	var my_id: int = host.multiplayer.get_unique_id() if host.multiplayer != null else 0
	var tgts: Dictionary = host.get("targets")
	if not tgts.has(my_id):
		return
	var my_pos := Vector2(tgts[my_id][0])
	var ref_yaw: float = float(host.get("camera_yaw")) if host.call("_is_turret_camera") else 0.0
	var center := size * 0.5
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
