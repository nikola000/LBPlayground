extends Control
## Interactive drag-to-reposition and resize HUD editor overlay (touch + mouse).

var host: Node = null
var top_bar: PanelContainer = null
var title_lbl: Label = null
var size_minus_btn: Button = null
var size_plus_btn: Button = null
var handles: Dictionary = {}        # key -> PanelContainer
var handle_labels: Dictionary = {}  # key -> Label
var resize_grips: Dictionary = {}   # key -> Control (bottom-right corner grip)
var handle_styles: Dictionary = {}  # key -> StyleBoxFlat

var selected_key: String = "dash"
var drag_key: String = ""
var drag_mode: String = ""          # "move" | "resize"
var drag_pointer_id: int = -1
var drag_last_pos: Vector2 = Vector2.ZERO
var drag_start_pos: Vector2 = Vector2.ZERO
var drag_start_scale: float = 1.0
var _hud_was_hidden: bool = false

const MIN_ELEM_SCALE: float = 0.55
const MAX_ELEM_SCALE: float = 1.65
const RESIZE_HIT_PX: float = 40.0

const ITEMS: Array[Dictionary] = [
	{"key": "dash", "label": "DASH", "color": Color("52e5ff")},
	{"key": "scope", "label": "SCOPE", "color": Color("ffd859")},
	{"key": "fire", "label": "FIRE BTN", "color": Color("ff5c38")},
	{"key": "chat", "label": "CHAT", "color": Color("74f2ce")},
	{"key": "minimap", "label": "MINIMAP", "color": Color("ff9e5e")},
	{"key": "drive", "label": "DRIVE ZONE", "color": Color("86d7ef")},
	{"key": "aim", "label": "AIM / FIRE ZONE", "color": Color("ff7a5c")},
]


func setup(host_node: Node) -> void:
	host = host_node
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 40

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.04, 0.07, 0.58)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	top_bar = PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	top_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top_bar.offset_top = 14
	top_bar.offset_left = -360
	top_bar.offset_right = 360
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.05, 0.09, 0.14, 0.95)
	bst.border_color = Color("52e5ff")
	bst.border_width_left = 2
	bst.border_width_top = 2
	bst.border_width_right = 2
	bst.border_width_bottom = 2
	bst.corner_radius_top_left = 12
	bst.corner_radius_top_right = 12
	bst.corner_radius_bottom_left = 12
	bst.corner_radius_bottom_right = 12
	bst.content_margin_left = 14
	bst.content_margin_right = 14
	bst.content_margin_top = 8
	bst.content_margin_bottom = 8
	top_bar.add_theme_stylebox_override("panel", bst)
	add_child(top_bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 10)
	top_bar.add_child(hbox)

	title_lbl = Label.new()
	title_lbl.text = "DRAG OR RESIZE HUD"
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 16)
	title_lbl.add_theme_color_override("font_color", Color("e8f4ff"))
	hbox.add_child(title_lbl)

	size_minus_btn = Button.new()
	size_minus_btn.text = "−"
	size_minus_btn.custom_minimum_size = Vector2(44, 40)
	size_minus_btn.focus_mode = Control.FOCUS_NONE
	size_minus_btn.pressed.connect(func() -> void: _nudge_selected_scale(-0.10))
	hbox.add_child(size_minus_btn)

	size_plus_btn = Button.new()
	size_plus_btn.text = "+"
	size_plus_btn.custom_minimum_size = Vector2(44, 40)
	size_plus_btn.focus_mode = Control.FOCUS_NONE
	size_plus_btn.pressed.connect(func() -> void: _nudge_selected_scale(0.10))
	hbox.add_child(size_plus_btn)

	var reset_btn := Button.new()
	reset_btn.text = "RESET"
	reset_btn.custom_minimum_size = Vector2(84, 40)
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(_on_reset_pressed)
	hbox.add_child(reset_btn)

	var done_btn := Button.new()
	done_btn.text = "SAVE & DONE"
	done_btn.custom_minimum_size = Vector2(124, 40)
	done_btn.focus_mode = Control.FOCUS_NONE
	done_btn.pressed.connect(_on_done_pressed)
	hbox.add_child(done_btn)

	for item in ITEMS:
		var k: String = str(item["key"])
		var col: Color = item["color"]
		var box := PanelContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = Color(col.r, col.g, col.b, 0.24)
		st.border_color = col
		st.border_width_left = 3
		st.border_width_top = 3
		st.border_width_right = 3
		st.border_width_bottom = 3
		st.corner_radius_top_left = 10
		st.corner_radius_top_right = 10
		st.corner_radius_bottom_left = 10
		st.corner_radius_bottom_right = 10
		box.add_theme_stylebox_override("panel", st)
		handle_styles[k] = st

		var inner := Control.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(inner)

		var lbl := Label.new()
		lbl.text = "✥ " + str(item["label"])
		lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.add_child(lbl)

		var grip := PanelContainer.new()
		grip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grip.anchor_left = 1.0
		grip.anchor_top = 1.0
		grip.anchor_right = 1.0
		grip.anchor_bottom = 1.0
		grip.offset_left = -26.0
		grip.offset_top = -26.0
		grip.offset_right = 4.0
		grip.offset_bottom = 4.0
		var gst := StyleBoxFlat.new()
		gst.bg_color = Color(col.r, col.g, col.b, 0.92)
		gst.border_color = Color(0.04, 0.08, 0.12, 0.95)
		gst.border_width_left = 2
		gst.border_width_top = 2
		gst.border_width_right = 2
		gst.border_width_bottom = 2
		gst.corner_radius_top_left = 6
		gst.corner_radius_top_right = 6
		gst.corner_radius_bottom_left = 6
		gst.corner_radius_bottom_right = 8
		grip.add_theme_stylebox_override("panel", gst)
		var glbl := Label.new()
		glbl.text = "↘"
		glbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		glbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		glbl.add_theme_font_size_override("font_size", 14)
		glbl.add_theme_color_override("font_color", Color(0.03, 0.06, 0.09, 1.0))
		glbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		grip.add_child(glbl)
		inner.add_child(grip)

		add_child(box)
		handles[k] = box
		handle_labels[k] = lbl
		resize_grips[k] = grip


func open_editor() -> void:
	if host == null:
		return
	# Ensure this overlay sits above hud_safe and all HUD buttons in the scene tree.
	var p: Node = get_parent()
	if p != null:
		p.move_child(self, p.get_child_count() - 1)
	if is_instance_valid(host.hud):
		_hud_was_hidden = not host.hud.visible
		if _hud_was_hidden:
			host.hud.visible = true
	if host.has_method("_close_hud_menu"):
		host.call("_close_hud_menu")
	if is_instance_valid(host.settings_button) and host.settings_button.button_pressed:
		host.settings_button.button_pressed = false
	if is_instance_valid(host.settings_panel):
		host.settings_panel.visible = false
	if host.has_method("_clear_controls"):
		host.call("_clear_controls")
	_set_sticks_locked(true)
	drag_key = ""
	drag_mode = ""
	drag_pointer_id = -1
	visible = true
	host.SettingsStore.apply_hud_layout(host)
	sync_handles()
	call_deferred("sync_handles")


func _set_sticks_locked(locked: bool) -> void:
	if host == null:
		return
	if is_instance_valid(host.local_drive) and host.local_drive.has_method("set_input_locked"):
		host.local_drive.call("set_input_locked", locked)
	if is_instance_valid(host.local_aim) and host.local_aim.has_method("set_input_locked"):
		host.local_aim.call("set_input_locked", locked)
	if is_instance_valid(host.fire_button) and host.fire_button.has_method("set_input_locked"):
		host.fire_button.call("set_input_locked", locked)


func _elem_scale(key: String) -> float:
	if host == null or not (host.get("hud_custom_scales") is Dictionary):
		return 1.0
	return clampf(float(host.hud_custom_scales.get(key, 1.0)), MIN_ELEM_SCALE, MAX_ELEM_SCALE)


func _label_for_key(k: String) -> String:
	if k == "aim":
		if host != null and bool(host.get("separate_fire_button")):
			return "AIM ZONE"
		return "AIM / FIRE ZONE"
	for item in ITEMS:
		if str(item["key"]) == k:
			return str(item["label"])
	return k.to_upper()


func _refresh_selection_ui() -> void:
	var label_name: String = _label_for_key(selected_key)
	var pct: int = int(round(_elem_scale(selected_key) * 100.0))
	if is_instance_valid(title_lbl):
		title_lbl.text = "%s  %d%%  (DRAG / ↘ RESIZE)" % [label_name, pct]
	for item in ITEMS:
		var k: String = str(item["key"])
		var col: Color = item["color"]
		var lbl: Label = handle_labels.get(k) as Label
		if is_instance_valid(lbl):
			lbl.text = "✥ " + _label_for_key(k)
		var st: StyleBoxFlat = handle_styles.get(k) as StyleBoxFlat
		if st == null:
			continue
		var is_sel: bool = (k == selected_key)
		st.border_color = Color.WHITE if is_sel else col
		st.bg_color = Color(col.r, col.g, col.b, 0.36 if is_sel else 0.20)
		var bw: int = 4 if is_sel else 2
		st.border_width_left = bw
		st.border_width_top = bw
		st.border_width_right = bw
		st.border_width_bottom = bw


func sync_handles() -> void:
	if host == null:
		return
	var map_nodes: Dictionary = {
		"dash": host.dash_button,
		"scope": host.scope_button,
		"fire": host.fire_button,
		"chat": host.chat_button,
		"minimap": host.minimap,
		"drive": host.local_drive,
		"aim": host.local_aim,
	}
	for k in handles.keys():
		var box: PanelContainer = handles[k]
		var target: Control = map_nodes.get(k) as Control
		if not is_instance_valid(target) or not target.visible:
			box.visible = false
			continue
		box.visible = true
		var r: Rect2 = target.get_global_rect()
		var local_p: Vector2 = r.position - global_position
		box.position = local_p
		box.size = Vector2(maxf(64.0, r.size.x), maxf(40.0, r.size.y))
	_refresh_selection_ui()


func _pick_handle(screen_pos: Vector2) -> Dictionary:
	# Check resize grips first (larger touch target at bottom-right corner).
	for item in ITEMS:
		var k: String = str(item["key"])
		var box: PanelContainer = handles.get(k) as PanelContainer
		if not is_instance_valid(box) or not box.visible:
			continue
		var r: Rect2 = box.get_global_rect()
		var grip_rect := Rect2(
			r.end.x - RESIZE_HIT_PX + 8.0,
			r.end.y - RESIZE_HIT_PX + 8.0,
			RESIZE_HIT_PX,
			RESIZE_HIT_PX
		)
		if grip_rect.has_point(screen_pos):
			return {"key": k, "mode": "resize"}
	# Otherwise check drag body.
	for item in ITEMS:
		var k: String = str(item["key"])
		var box: PanelContainer = handles.get(k) as PanelContainer
		if is_instance_valid(box) and box.visible and box.get_global_rect().has_point(screen_pos):
			return {"key": k, "mode": "move"}
	return {}


func _apply_drag_delta(delta_px: Vector2) -> void:
	if host == null or drag_key.is_empty():
		return
	var cur: Vector2 = Vector2(host.hud_custom_offsets.get(drag_key, Vector2.ZERO))
	var next: Vector2 = Vector2(
		clampf(cur.x + delta_px.x, -600.0, 600.0),
		clampf(cur.y + delta_px.y, -420.0, 420.0)
	)
	host.hud_custom_offsets[drag_key] = next
	host.SettingsStore.apply_hud_layout(host)
	sync_handles()


func _apply_resize_at(screen_pos: Vector2) -> void:
	if host == null or drag_key.is_empty():
		return
	var delta: Vector2 = screen_pos - drag_start_pos
	var diag: float = (delta.x + delta.y) * 0.5
	var next_sc: float = clampf(drag_start_scale + diag / 140.0, MIN_ELEM_SCALE, MAX_ELEM_SCALE)
	host.hud_custom_scales[drag_key] = snappedf(next_sc, 0.05)
	host.SettingsStore.apply_hud_layout(host)
	sync_handles()


func _nudge_selected_scale(step: float) -> void:
	if host == null or selected_key.is_empty():
		return
	var cur: float = _elem_scale(selected_key)
	host.hud_custom_scales[selected_key] = clampf(snappedf(cur + step, 0.05), MIN_ELEM_SCALE, MAX_ELEM_SCALE)
	host.SettingsStore.apply_hud_layout(host)
	sync_handles()
	if host.has_method("_play_sound"):
		host._play_sound("ui_click", 0.02)


func _is_on_top_bar(screen_pos: Vector2) -> bool:
	return is_instance_valid(top_bar) and top_bar.get_global_rect().has_point(screen_pos)


func _begin_pointer(pointer_id: int, screen_pos: Vector2) -> bool:
	if _is_on_top_bar(screen_pos):
		return false
	var hit: Dictionary = _pick_handle(screen_pos)
	if not hit.is_empty():
		drag_key = str(hit["key"])
		drag_mode = str(hit["mode"])
		selected_key = drag_key
		drag_pointer_id = pointer_id
		drag_last_pos = screen_pos
		drag_start_pos = screen_pos
		drag_start_scale = _elem_scale(drag_key)
		_refresh_selection_ui()
	return true


func _move_pointer(pointer_id: int, screen_pos: Vector2) -> void:
	if drag_key.is_empty() or pointer_id != drag_pointer_id:
		return
	if drag_mode == "resize":
		_apply_resize_at(screen_pos)
	else:
		_apply_drag_delta(screen_pos - drag_last_pos)
	drag_last_pos = screen_pos


func _end_pointer(pointer_id: int) -> void:
	if pointer_id == drag_pointer_id:
		drag_key = ""
		drag_mode = ""
		drag_pointer_id = -1


func _input(event: InputEvent) -> void:
	if not visible:
		return
	# Native GUI buttons use emulated mouse from touch; skip emulated mouse here so touch isn't doubled.
	if event is InputEventMouse and event.device == InputEvent.DEVICE_ID_EMULATION:
		return
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed:
			if drag_pointer_id == -1 and _begin_pointer(te.index, te.position):
				get_viewport().set_input_as_handled()
		elif te.index == drag_pointer_id:
			_end_pointer(te.index)
			get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if de.index == drag_pointer_id:
			_move_pointer(de.index, de.position)
			get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if drag_pointer_id == -1 and _begin_pointer(-99, mb.position):
					get_viewport().set_input_as_handled()
			elif drag_pointer_id == -99:
				_end_pointer(-99)
				get_viewport().set_input_as_handled()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if drag_pointer_id == -99:
			_move_pointer(-99, mm.position)
			get_viewport().set_input_as_handled()


func _on_reset_pressed() -> void:
	if host == null:
		return
	host.hud_custom_offsets.clear()
	host.hud_custom_scales.clear()
	host.SettingsStore.apply_hud_layout(host)
	sync_handles()
	host._play_sound("ui_click", 0.02)


func _on_done_pressed() -> void:
	visible = false
	drag_key = ""
	drag_mode = ""
	drag_pointer_id = -1
	_set_sticks_locked(false)
	if host != null:
		if _hud_was_hidden and is_instance_valid(host.hud):
			host.hud.visible = false
		_hud_was_hidden = false
		host._save_settings()
		host._play_sound("ui_click", 0.02)
