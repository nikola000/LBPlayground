extends Control
## Floating-center touch joystick. Each stick owns its touch index so two thumbs work together.
signal changed(value: Vector2)

@export var accent: Color = Color("86d7ef")
@export var deadzone: float = 0.12
@export var stick_radius: float = 82.0
@export var align_right: bool = false
var value: Vector2 = Vector2.ZERO
var touch_index: int = -1
var mouse_active: bool = false
var origin_local: Vector2 = Vector2.ZERO
var _has_origin: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(190, 190)
	resized.connect(_on_resized)
	_on_resized()


func _resting_center() -> Vector2:
	var pad: float = stick_radius + 22.0
	var cx: float = maxf(pad, size.x - pad) if align_right else minf(size.x - pad, pad)
	if size.x < pad * 2.0:
		cx = size.x * 0.5
	var cy: float = maxf(size.y * 0.5, size.y - pad)
	return Vector2(cx, cy)


func _on_resized() -> void:
	if touch_index == -1 and not mouse_active:
		origin_local = _resting_center()
		_has_origin = true
		queue_redraw()


func _draw() -> void:
	var center: Vector2 = origin_local if _has_origin else _resting_center()
	var radius: float = minf(stick_radius, minf(size.x, size.y) * 0.45)
	var active: bool = touch_index != -1 or mouse_active
	var bg_alpha: float = 0.56 if active else 0.34
	var ring_alpha: float = 0.92 if active else 0.58
	draw_circle(center, radius, Color(0.035, 0.09, 0.13, bg_alpha))
	var ring_col: Color = accent.darkened(0.12)
	ring_col.a = ring_alpha
	draw_arc(center, radius - 3.0, 0.0, TAU, 64, ring_col, 3.0, true)
	draw_circle(center + value * radius * 0.57, radius * 0.38, Color(accent.r, accent.g, accent.b, 0.80 if active else 0.58))
	draw_circle(center + value * radius * 0.57, radius * 0.28, Color(accent.r, accent.g, accent.b, 0.95 if active else 0.72))


func reset() -> void:
	touch_index = -1
	mouse_active = false
	origin_local = _resting_center()
	_has_origin = true
	_set_value(Vector2.ZERO)


func _input(event: InputEvent) -> void:
	# Native GUI controls need mouse emulation; sticks already own raw touch IDs.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and get_global_rect().has_point(event.position):
			touch_index = event.index
			origin_local = get_global_transform_with_canvas().affine_inverse() * event.position
			_has_origin = true
			_set_value(Vector2.ZERO)
		elif not event.pressed and event.index == touch_index:
			reset()
	elif event is InputEventScreenDrag and event.index == touch_index:
		_set_at(get_global_transform_with_canvas().affine_inverse() * event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and get_global_rect().has_point(event.position):
			mouse_active = true
			origin_local = get_global_transform_with_canvas().affine_inverse() * event.position
			_has_origin = true
			_set_value(Vector2.ZERO)
		elif not event.pressed and mouse_active:
			reset()
	elif event is InputEventMouseMotion and mouse_active:
		_set_at(get_global_transform_with_canvas().affine_inverse() * event.position)


func _set_at(local_point: Vector2) -> void:
	var center: Vector2 = origin_local if _has_origin else _resting_center()
	var radius: float = maxf(minf(stick_radius, minf(size.x, size.y) * 0.45) * 0.82, 1.0)
	_set_value(((local_point - center) / radius).limit_length(1.0))


func set_deadzone(next_deadzone: float) -> void:
	deadzone = clampf(next_deadzone, 0.02, 0.45)
	_set_value(value)


func _set_value(next: Vector2) -> void:
	value = Vector2.ZERO if next.length() < deadzone else next
	changed.emit(value)
	queue_redraw()
