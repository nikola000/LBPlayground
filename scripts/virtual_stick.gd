extends Control
## Floating-center touch joystick. Each stick owns its touch index so two thumbs work together.
signal changed(value: Vector2)

@export var accent: Color = Color("86d7ef")
@export var deadzone: float = 0.12
@export var stick_radius: float = 82.0
@export var align_right: bool = false
@export var fire_only_mode: bool = false
@export var compact_zone: bool = false
var input_locked: bool = false
var touch_guard: Callable = Callable()
var value: Vector2 = Vector2.ZERO
var touch_index: int = -1
var mouse_active: bool = false
var origin_local: Vector2 = Vector2.ZERO
var _has_origin: bool = false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(128, 128)
	resized.connect(_on_resized)
	_on_resized()


func _effective_radius() -> float:
	return minf(stick_radius, minf(size.x, size.y) * 0.46)


func _resting_center() -> Vector2:
	if compact_zone:
		return Vector2(size.x * 0.5, size.y * 0.52)
	var eff_r: float = _effective_radius()
	var pad: float = eff_r + 30.0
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
	var active: bool = touch_index != -1 or mouse_active
	var radius: float = _effective_radius()
	if fire_only_mode:
		var fcenter: Vector2 = _resting_center()
		var fbg: Color = Color(0.32, 0.08, 0.06, 0.74 if active else 0.46)
		var fring: Color = Color(1.0, 0.42, 0.28, 0.96 if active else 0.72)
		draw_circle(fcenter, radius, fbg)
		draw_arc(fcenter, radius - 3.0, 0.0, TAU, 64, fring, 3.5, true)
		draw_circle(fcenter, radius * (0.48 if active else 0.40), Color(1.0, 0.46, 0.28, 0.78 if active else 0.42))
		var font: Font = ThemeDB.fallback_font
		if font != null:
			var fsz: int = clampi(int(round(radius * 0.34)), 14, 22)
			var txt: String = "FIRE"
			var tsz: Vector2 = font.get_string_size(txt, HORIZONTAL_ALIGNMENT_CENTER, -1, fsz)
			draw_string(font, fcenter + Vector2(-tsz.x * 0.5, tsz.y * 0.32), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, Color(1.0, 0.95, 0.88, 0.96 if active else 0.85))
		return
	var center: Vector2 = origin_local if _has_origin else _resting_center()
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
	if input_locked or not is_visible_in_tree():
		return
	if event is InputEventScreenTouch:
		if event.pressed and touch_index == -1 and get_global_rect().has_point(event.position):
			if touch_guard.is_valid() and bool(touch_guard.call(event.position)):
				return
			touch_index = event.index
			origin_local = _resting_center() if fire_only_mode else (get_global_transform_with_canvas().affine_inverse() * event.position)
			_has_origin = true
			_set_value(Vector2.ZERO)
		elif not event.pressed and event.index == touch_index:
			reset()
	elif event is InputEventScreenDrag and event.index == touch_index:
		if not fire_only_mode:
			_set_at(get_global_transform_with_canvas().affine_inverse() * event.position)
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and get_global_rect().has_point(event.position):
			if touch_guard.is_valid() and bool(touch_guard.call(event.position)):
				return
			mouse_active = true
			origin_local = _resting_center() if fire_only_mode else (get_global_transform_with_canvas().affine_inverse() * event.position)
			_has_origin = true
			_set_value(Vector2.ZERO)
		elif not event.pressed and mouse_active:
			reset()
	elif event is InputEventMouseMotion and mouse_active:
		if not fire_only_mode:
			_set_at(get_global_transform_with_canvas().affine_inverse() * event.position)


func _set_at(local_point: Vector2) -> void:
	var center: Vector2 = origin_local if _has_origin else _resting_center()
	var radius: float = maxf(minf(stick_radius, minf(size.x, size.y) * 0.45) * 0.82, 1.0)
	_set_value(((local_point - center) / radius).limit_length(1.0))


func set_deadzone(next_deadzone: float) -> void:
	deadzone = clampf(next_deadzone, 0.02, 0.45)
	_set_value(value)


func set_input_locked(locked: bool) -> void:
	input_locked = locked
	if input_locked:
		reset()


func set_fire_only_mode(enabled: bool) -> void:
	if fire_only_mode == enabled:
		return
	fire_only_mode = enabled
	if fire_only_mode:
		origin_local = _resting_center()
		_has_origin = true
		_set_value(Vector2.ZERO)
	else:
		queue_redraw()


func _set_value(next: Vector2) -> void:
	value = Vector2.ZERO if next.length() < deadzone else next
	changed.emit(value)
	queue_redraw()
