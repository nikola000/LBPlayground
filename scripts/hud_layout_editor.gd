extends Control
## Interactive drag-to-reposition HUD editor overlay (touch + mouse).

var host: Node = null
var handles: Dictionary = {}  # key -> PanelContainer
var drag_key: String = ""
var drag_pointer_id: int = -1
var drag_last_pos: Vector2 = Vector2.ZERO

const ITEMS: Array[Dictionary] = [
	{"key": "dash", "label": "DASH", "color": Color("52e5ff")},
	{"key": "scope", "label": "SCOPE", "color": Color("ffd859")},
	{"key": "chat", "label": "CHAT", "color": Color("74f2ce")},
	{"key": "minimap", "label": "MINIMAP", "color": Color("ff9e5e")},
]


func setup(host_node: Node) -> void:
	host = host_node
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	z_index = 40

	var bg := ColorRect.new()
	bg.color = Color(0.02, 0.04, 0.07, 0.56)
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)

	var bar := PanelContainer.new()
	bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.offset_top = 18
	bar.offset_left = -260
	bar.offset_right = 260
	var bst := StyleBoxFlat.new()
	bst.bg_color = Color(0.05, 0.09, 0.14, 0.94)
	bst.border_color = Color("52e5ff")
	bst.border_width_left = 2
	bst.border_width_top = 2
	bst.border_width_right = 2
	bst.border_width_bottom = 2
	bst.corner_radius_top_left = 12
	bst.corner_radius_top_right = 12
	bst.corner_radius_bottom_left = 12
	bst.corner_radius_bottom_right = 12
	bst.content_margin_left = 16
	bst.content_margin_right = 16
	bst.content_margin_top = 10
	bst.content_margin_bottom = 10
	bar.add_theme_stylebox_override("panel", bst)
	add_child(bar)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 12)
	bar.add_child(hbox)

	var title := Label.new()
	title.text = "DRAG HUD ELEMENTS"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", Color("e8f4ff"))
	hbox.add_child(title)

	var reset_btn := Button.new()
	reset_btn.text = "RESET"
	reset_btn.custom_minimum_size = Vector2(92, 40)
	reset_btn.focus_mode = Control.FOCUS_NONE
	reset_btn.pressed.connect(_on_reset_pressed)
	hbox.add_child(reset_btn)

	var done_btn := Button.new()
	done_btn.text = "SAVE & DONE"
	done_btn.custom_minimum_size = Vector2(128, 40)
	done_btn.focus_mode = Control.FOCUS_NONE
	done_btn.pressed.connect(_on_done_pressed)
	hbox.add_child(done_btn)

	for item in ITEMS:
		var k: String = str(item["key"])
		var col: Color = item["color"]
		var box := PanelContainer.new()
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var st := StyleBoxFlat.new()
		st.bg_color = Color(col.r, col.g, col.b, 0.22)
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
		var lbl := Label.new()
		lbl.text = "✥ " + str(item["label"])
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lbl.add_theme_font_size_override("font_size", 16)
		lbl.add_theme_color_override("font_color", Color.WHITE)
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(lbl)
		add_child(box)
		handles[k] = box


func open_editor() -> void:
	if host == null:
		return
	if is_instance_valid(host.settings_button) and host.settings_button.button_pressed:
		host.settings_button.button_pressed = false
	if is_instance_valid(host.settings_panel):
		host.settings_panel.visible = false
	drag_key = ""
	drag_pointer_id = -1
	visible = true
	sync_handles()


func sync_handles() -> void:
	if host == null:
		return
	var map_nodes: Dictionary = {
		"dash": host.dash_button,
		"scope": host.scope_button,
		"chat": host.chat_button,
		"minimap": host.minimap,
	}
	for k in handles.keys():
		var box: PanelContainer = handles[k]
		var target: Control = map_nodes.get(k) as Control
		if not is_instance_valid(target):
			box.visible = false
			continue
		box.visible = true
		var r: Rect2 = target.get_global_rect()
		var local_p: Vector2 = r.position - global_position
		box.position = local_p
		box.size = Vector2(maxf(64.0, r.size.x), maxf(40.0, r.size.y))


func _pick_handle(screen_pos: Vector2) -> String:
	for item in ITEMS:
		var k: String = str(item["key"])
		var box: PanelContainer = handles.get(k) as PanelContainer
		if is_instance_valid(box) and box.visible and box.get_global_rect().has_point(screen_pos):
			return k
	return ""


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


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch:
		var te := event as InputEventScreenTouch
		if te.pressed and drag_key.is_empty():
			var hit: String = _pick_handle(te.position)
			if not hit.is_empty():
				drag_key = hit
				drag_pointer_id = te.index
				drag_last_pos = te.position
				accept_event()
		elif not te.pressed and te.index == drag_pointer_id:
			drag_key = ""
			drag_pointer_id = -1
			accept_event()
	elif event is InputEventScreenDrag:
		var de := event as InputEventScreenDrag
		if not drag_key.is_empty() and de.index == drag_pointer_id:
			_apply_drag_delta(de.position - drag_last_pos)
			drag_last_pos = de.position
			accept_event()
	elif event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				var hit_m: String = _pick_handle(mb.global_position)
				if not hit_m.is_empty():
					drag_key = hit_m
					drag_pointer_id = -99
					drag_last_pos = mb.global_position
					accept_event()
			elif drag_pointer_id == -99:
				drag_key = ""
				drag_pointer_id = -1
				accept_event()
	elif event is InputEventMouseMotion:
		var mm := event as InputEventMouseMotion
		if not drag_key.is_empty() and drag_pointer_id == -99:
			_apply_drag_delta(mm.global_position - drag_last_pos)
			drag_last_pos = mm.global_position
			accept_event()


func _on_reset_pressed() -> void:
	if host == null:
		return
	host.hud_custom_offsets.clear()
	host.SettingsStore.apply_hud_layout(host)
	sync_handles()
	host._play_sound("ui_click", 0.02)


func _on_done_pressed() -> void:
	visible = false
	drag_key = ""
	drag_pointer_id = -1
	if host != null:
		host._save_settings()
		host._play_sound("ui_click", 0.02)
