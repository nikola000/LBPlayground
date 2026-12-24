extends Control
## Dedicated circular touch/mouse FIRE button with independent touch ownership
## and a procedural bullet/shell icon.

var input_locked: bool = false
var touch_guard: Callable = Callable()
var touch_index: int = -1
var mouse_active: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(64, 64)


func is_firing() -> bool:
	return not input_locked and is_visible_in_tree() and (touch_index != -1 or mouse_active)


func reset() -> void:
	if touch_index != -1 or mouse_active:
		touch_index = -1
		mouse_active = false
		queue_redraw()


func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if input_locked:
		reset()


func _contains_screen_point(pos: Vector2) -> bool:
	var r: Rect2 = get_global_rect()
	if not r.has_point(pos):
		return false
	var ctr: Vector2 = r.get_center()
	var rad: float = minf(r.size.x, r.size.y) * 0.54
	return pos.distance_squared_to(ctr) <= rad * rad


func _input(event: InputEvent) -> void:
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if input_locked or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and _contains_screen_point(event.position):
			if touch_guard.is_valid() and bool(touch_guard.call(event.position)):
				return
			touch_index = event.index
			queue_redraw()
		elif not event.pressed and event.index == touch_index:
			touch_index = -1
			queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and _contains_screen_point(event.position):
			if touch_guard.is_valid() and bool(touch_guard.call(event.position)):
				return
			mouse_active = true
			queue_redraw()
		elif not event.pressed and mouse_active:
			mouse_active = false
			queue_redraw()


func _draw() -> void:
	var sz: Vector2 = size
	var rad: float = minf(sz.x, sz.y) * 0.5 - 3.0
	if rad <= 8.0:
		return
	var ctr: Vector2 = sz * 0.5
	var active: bool = touch_index != -1 or mouse_active

	# Outer circular shadow + crimson/amber tactical base
	draw_circle(ctr + Vector2(0.0, 2.5), rad + 1.0, Color(0.0, 0.0, 0.0, 0.36))
	var bg_col: Color = Color(0.56, 0.14, 0.08, 0.94) if active else Color(0.30, 0.07, 0.06, 0.84)
	var ring_col: Color = Color("ffe07d") if active else Color("ff7a45")
	draw_circle(ctr, rad, bg_col)
	draw_arc(ctr, rad - 1.5, 0.0, TAU, 48, ring_col, 3.2 if active else 2.8, true)
	draw_arc(ctr, rad * 0.78, 0.0, TAU, 36, Color(ring_col.r, ring_col.g, ring_col.b, 0.34 if active else 0.22), 1.5, true)

	# Procedural angled tank shell / bullet icon (pointing upper-right at -42 deg)
	var s: float = rad * 0.56 * (0.94 if active else 1.0)
	var ang: float = -0.74
	var ca: float = cos(ang)
	var sa: float = sin(ang)
	var xform := func(pt: Vector2) -> Vector2:
		return ctr + Vector2(pt.x * ca - pt.y * sa, pt.x * sa + pt.y * ca) * s

	var tip_col: Color = Color("fff3c4") if active else Color("ffd86b")
	var body_col: Color = Color("ffae52") if active else Color("f29b42")
	var rim_col: Color = Color("c96f28")

	# Bullet warhead (pointed ogive tip)
	var tip_pts := PackedVector2Array([
		xform.call(Vector2(1.05, 0.0)),
		xform.call(Vector2(0.56, -0.30)),
		xform.call(Vector2(0.24, -0.34)),
		xform.call(Vector2(0.24, 0.34)),
		xform.call(Vector2(0.56, 0.30)),
	])
	draw_colored_polygon(tip_pts, tip_col)

	# Cylindrical casing body
	var body_pts := PackedVector2Array([
		xform.call(Vector2(0.20, -0.34)),
		xform.call(Vector2(-0.66, -0.34)),
		xform.call(Vector2(-0.66, 0.34)),
		xform.call(Vector2(0.20, 0.34)),
	])
	draw_colored_polygon(body_pts, body_col)

	# Extractor groove + base rim
	var rim_pts := PackedVector2Array([
		xform.call(Vector2(-0.74, -0.38)),
		xform.call(Vector2(-0.96, -0.38)),
		xform.call(Vector2(-0.96, 0.38)),
		xform.call(Vector2(-0.74, 0.38)),
	])
	draw_colored_polygon(rim_pts, rim_col)

	# Subtle metallic highlight along upper edge
	draw_line(
		xform.call(Vector2(0.46, -0.16)),
		xform.call(Vector2(-0.56, -0.16)),
		Color(1.0, 0.98, 0.88, 0.72),
		maxf(1.6, rad * 0.055),
		true
	)
