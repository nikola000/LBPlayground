extends RefCounted
## Dedicated Mobile-First Hangar & Live Right-Side Drawers for touch phones (20:9 / 16:9 landscape).

const HudBuilder = preload("res://scripts/hud_builder.gd")


static func _make_sheet_panel(border_col: Color, width_px: float = 740.0) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	panel.offset_left = -width_px * 0.5
	panel.offset_right = width_px * 0.5
	panel.offset_top = 0.0
	panel.offset_bottom = 0.0
	panel.custom_minimum_size = Vector2(width_px, 0)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := HudBuilder.panel_style(Color(0.045, 0.088, 0.148, 0.985))
	st.corner_radius_top_left = 20
	st.corner_radius_top_right = 20
	st.corner_radius_bottom_left = 20
	st.corner_radius_bottom_right = 20
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = border_col
	st.content_margin_left = 28
	st.content_margin_right = 28
	st.content_margin_top = 20
	st.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", st)
	panel.visible = false
	return panel


static func _make_drawer_panel(border_col: Color) -> PanelContainer:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var st := HudBuilder.panel_style(Color(0.042, 0.084, 0.144, 0.96))
	st.corner_radius_top_left = 20
	st.corner_radius_top_right = 20
	st.corner_radius_bottom_left = 20
	st.corner_radius_bottom_right = 20
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = border_col
	st.content_margin_left = 18
	st.content_margin_right = 18
	st.content_margin_top = 12
	st.content_margin_bottom = 12
	panel.add_theme_stylebox_override("panel", st)
	panel.visible = false
	return panel


static func _make_drawer_header(title_text: String, accent_col: Color, bold_font: Font, on_done: Callable, extra_btn: Button = null) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var title := HudBuilder.make_label(title_text, 28, accent_col)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.add_theme_font_override("font", bold_font)
	row.add_child(title)
	if extra_btn != null:
		row.add_child(extra_btn)
	var done_btn := Button.new()
	done_btn.text = "DONE"
	done_btn.custom_minimum_size = Vector2(132, 48)
	done_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(done_btn, "btn_green", "btn_green_hover", bold_font, 20, Color.WHITE, 12.0, 12.0, 4.0)
	done_btn.pressed.connect(on_done)
	row.add_child(done_btn)
	return row


static func _make_summary_card(icon_path: String, kicker_text: String, initial_val: String, bold_font: Font, _body_font: Font, with_color_dot: bool = false) -> Dictionary:
	var btn := Button.new()
	btn.text = ""
	btn.custom_minimum_size = Vector2(0, 86)
	btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._apply_slice_btn_styles(btn, "card_default", "card_hover", 16.0, 14.0, 8.0)
	HudBuilder._wire_btn_feel(btn, 1.02)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 8)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(margin)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 14)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(hb)

	var ico := TextureRect.new()
	ico.texture = load(icon_path) as Texture2D
	ico.custom_minimum_size = Vector2(36, 36)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(ico)

	var txt_col := VBoxContainer.new()
	txt_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	txt_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	txt_col.add_theme_constant_override("separation", 2)
	txt_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb.add_child(txt_col)

	var kicker := HudBuilder.make_label(kicker_text, 15, Color("72d4ff"))
	kicker.add_theme_font_override("font", bold_font)
	txt_col.add_child(kicker)

	var val_row := HBoxContainer.new()
	val_row.add_theme_constant_override("separation", 10)
	val_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	txt_col.add_child(val_row)

	var color_dot: Panel = null
	if with_color_dot:
		color_dot = Panel.new()
		color_dot.custom_minimum_size = Vector2(18, 18)
		color_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		color_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var dst := StyleBoxFlat.new()
		dst.bg_color = Color("5cc8ff")
		dst.corner_radius_top_left = 9
		dst.corner_radius_top_right = 9
		dst.corner_radius_bottom_left = 9
		dst.corner_radius_bottom_right = 9
		dst.border_width_left = 2
		dst.border_width_top = 2
		dst.border_width_right = 2
		dst.border_width_bottom = 2
		dst.border_color = Color.WHITE
		color_dot.add_theme_stylebox_override("panel", dst)
		val_row.add_child(color_dot)

	var val_lbl := HudBuilder.make_label(initial_val, 24, Color("f6fbff"))
	val_lbl.add_theme_font_override("font", bold_font)
	val_lbl.clip_text = true
	val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	val_row.add_child(val_lbl)

	var edit_lbl := HudBuilder.make_label("EDIT ▸", 18, Color("ffbe3b"))
	edit_lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	edit_lbl.add_theme_font_override("font", bold_font)
	hb.add_child(edit_lbl)

	return {"btn": btn, "label": val_lbl, "dot": color_dot}


static func build_mobile_menu(host: Node, screen: Control, menu: VBoxContainer, bold_font: Font, title_font: Font, body_font: Font) -> void:
	# Compact bold mobile top bar
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 14)
	menu.add_child(header_row)

	var brand_row := HBoxContainer.new()
	brand_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_row.add_theme_constant_override("separation", 14)
	header_row.add_child(brand_row)

	var logo_rect := TextureRect.new()
	logo_rect.texture = load("res://assets/lb_logo.png") as Texture2D
	logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_rect.stretch_mode = TextureRect.STRETCH_SCALE
	logo_rect.custom_minimum_size = Vector2(64, 64)
	logo_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo_rect.material = HudBuilder._make_circle_logo_shader()
	logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_row.add_child(logo_rect)

	var brand_text := VBoxContainer.new()
	brand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_text.add_theme_constant_override("separation", 0)
	brand_row.add_child(brand_text)
	var brand_title := HudBuilder.make_label("LBPLAYGROUND", 36, Color("ffd86b"))
	brand_title.add_theme_font_override("font", title_font)
	brand_title.add_theme_constant_override("outline_size", 5)
	brand_title.add_theme_color_override("font_outline_color", Color("160c02"))
	brand_text.add_child(brand_title)
	var brand_sub := HudBuilder.make_label("LBTANKS  •  LABUDOVO BRDO  •  v%s" % host.APP_VERSION, 14, Color("cde4f5"))
	brand_sub.add_theme_font_override("font", body_font)
	brand_text.add_child(brand_sub)

	var header_actions := HBoxContainer.new()
	header_actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header_actions.add_theme_constant_override("separation", 10)
	header_row.add_child(header_actions)

	host.profile_badge_btn = Button.new()
	host.profile_badge_btn.text = "PROFILE  •  NEW"
	host.profile_badge_btn.custom_minimum_size = Vector2(218, 54)
	host.profile_badge_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(host.profile_badge_btn, "btn_steel", "btn_steel_hover", bold_font, 16, Color("ffd86b"), 12.0, 14.0, 6.0)
	HudBuilder._wire_btn_feel(host.profile_badge_btn, 1.02)
	host.profile_badge_btn.pressed.connect(host._open_profile_modal)
	header_actions.add_child(host.profile_badge_btn)

	var menu_settings_btn := Button.new()
	menu_settings_btn.custom_minimum_size = Vector2(180, 54)
	menu_settings_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._apply_slice_btn_styles(menu_settings_btn, "btn_steel", "btn_steel_hover", 14.0, 12.0, 6.0)
	HudBuilder._populate_centered_icon_btn(menu_settings_btn, "res://assets/ui/icon_settings.svg", "SETTINGS", 20, 22, Color("f4faff"), Color(0.04, 0.09, 0.15, 0.92), bold_font)
	HudBuilder._wire_btn_feel(menu_settings_btn, 1.02)
	menu_settings_btn.pressed.connect(host._open_menu_settings)
	header_actions.add_child(menu_settings_btn)

	var how_to_btn := Button.new()
	how_to_btn.custom_minimum_size = Vector2(148, 54)
	how_to_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._apply_slice_btn_styles(how_to_btn, "btn_steel", "btn_steel_hover", 14.0, 12.0, 6.0)
	HudBuilder._populate_centered_icon_btn(how_to_btn, "res://assets/ui/icon_gamepad.svg", "HELP", 20, 24, Color("f4faff"), Color(0.04, 0.09, 0.15, 0.92), bold_font)
	HudBuilder._wire_btn_feel(how_to_btn, 1.02)
	how_to_btn.pressed.connect(host._open_how_to_play)
	header_actions.add_child(how_to_btn)

	var menu_div := ColorRect.new()
	menu_div.custom_minimum_size = Vector2(0, 2)
	menu_div.color = Color(0.36, 0.78, 0.98, 0.48)
	menu_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(menu_div)

	# 2-Column Mobile Hero Hangar:
	# Left = Always-visible live 3D Tank Showcase + Stat Pill + Stats Button
	# Right = Swappable Slot (Home Action Stack <-> Live Loadout Drawer <-> Live Match Setup Drawer)
	var body_cols := HBoxContainer.new()
	body_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body_cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_cols.add_theme_constant_override("separation", 18)
	menu.add_child(body_cols)

	# LEFT HERO — Live 3D Tank Turntable + Data-Driven Stat Strip + STATS button
	var hero_col := VBoxContainer.new()
	hero_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_col.size_flags_stretch_ratio = 1.0
	hero_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hero_col.add_theme_constant_override("separation", 6)
	body_cols.add_child(hero_col)

	var preview_script: Script = preload("res://scripts/menu_tank_preview.gd")
	host.menu_tank_preview = Control.new()
	host.menu_tank_preview.name = "MenuTankPreview"
	host.menu_tank_preview.set_script(preview_script)
	host.menu_tank_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.menu_tank_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.menu_tank_preview.custom_minimum_size = Vector2(360, 260)
	hero_col.add_child(host.menu_tank_preview)

	var stats_bar_center := CenterContainer.new()
	stats_bar_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_col.add_child(stats_bar_center)

	var stats_bar_row := HBoxContainer.new()
	stats_bar_row.add_theme_constant_override("separation", 8)
	stats_bar_center.add_child(stats_bar_row)

	var stats_pill := PanelContainer.new()
	stats_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stats_pill_st := StyleBoxFlat.new()
	stats_pill_st.bg_color = Color(0.045, 0.085, 0.14, 0.90)
	stats_pill_st.border_width_left = 1
	stats_pill_st.border_width_top = 1
	stats_pill_st.border_width_right = 1
	stats_pill_st.border_width_bottom = 1
	stats_pill_st.border_color = Color(0.24, 0.42, 0.58, 0.72)
	stats_pill_st.corner_radius_top_left = 14
	stats_pill_st.corner_radius_top_right = 14
	stats_pill_st.corner_radius_bottom_left = 14
	stats_pill_st.corner_radius_bottom_right = 14
	stats_pill_st.content_margin_left = 14
	stats_pill_st.content_margin_right = 14
	stats_pill_st.content_margin_top = 7
	stats_pill_st.content_margin_bottom = 7
	stats_pill.add_theme_stylebox_override("panel", stats_pill_st)
	stats_bar_row.add_child(stats_pill)
	host.class_stats_row = HBoxContainer.new()
	host.class_stats_row.add_theme_constant_override("separation", 8)
	stats_pill.add_child(host.class_stats_row)

	var stats_info_btn := Button.new()
	stats_info_btn.text = "STATS ▸"
	stats_info_btn.custom_minimum_size = Vector2(110, 44)
	stats_info_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(stats_info_btn, "btn_cyan", "btn_cyan_hover", bold_font, 16, Color("f0fcff"), 12.0, 10.0, 4.0)
	stats_info_btn.pressed.connect(host._open_tank_stats)
	stats_bar_row.add_child(stats_info_btn)

	host.class_desc_label = HudBuilder.make_label(host.TankClasses.class_desc(host.preferred_class_idx), 14, Color("ffe08a"))
	host.class_desc_label.visible = false
	hero_col.add_child(host.class_desc_label)

	# RIGHT SWAPPABLE SLOT — Holds Home Action Stack OR Live Loadout Drawer OR Live Match Drawer
	var right_slot := VBoxContainer.new()
	right_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_slot.size_flags_stretch_ratio = 1.15
	right_slot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_slot.alignment = BoxContainer.ALIGNMENT_CENTER
	right_slot.custom_minimum_size = Vector2(540, 0)
	body_cols.add_child(right_slot)

	# VIEW A: HOME ACTION STACK
	var right_stack := VBoxContainer.new()
	right_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_stack.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_stack.add_theme_constant_override("separation", 14)
	right_slot.add_child(right_stack)
	host.mobile_home_stack = right_stack

	var loadout_card := _make_summary_card("res://assets/ui/icon_badge_loadout.svg", "TANK LOADOUT", "MEDIUM  •  AUTO NAME", bold_font, body_font, true)
	host.mobile_loadout_summary = loadout_card["label"]
	host.mobile_color_dot = loadout_card["dot"]
	loadout_card["btn"].pressed.connect(func() -> void:
		host._open_mobile_drawer(host.mobile_loadout_sheet)
	)
	right_stack.add_child(loadout_card["btn"])

	var match_card := _make_summary_card("res://assets/ui/icon_badge_match.svg", "MATCH SETUP", "FFA  •  NO BOTS", bold_font, body_font, false)
	host.mobile_match_summary = match_card["label"]
	match_card["btn"].pressed.connect(func() -> void:
		host._open_mobile_drawer(host.mobile_match_sheet)
	)
	right_stack.add_child(match_card["btn"])

	host.connect_btn = Button.new()
	host.connect_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.connect_btn.custom_minimum_size.y = 88
	host.connect_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._apply_slice_btn_styles(host.connect_btn, "btn_green", "btn_green_hover", 16.0, 14.0, 6.0)
	HudBuilder._populate_centered_icon_btn(host.connect_btn, "res://assets/ui/icon_play.svg", "PLAY FFA", 34, 30, Color("ffffff"), Color("082e18"), bold_font)
	HudBuilder._wire_btn_feel(host.connect_btn, 1.024)
	host.connect_btn.pressed.connect(host._connect_or_disconnect)
	right_stack.add_child(host.connect_btn)

	var sec_row := HBoxContainer.new()
	sec_row.add_theme_constant_override("separation", 10)
	right_stack.add_child(sec_row)

	host.private_room_btn = Button.new()
	host.private_room_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.private_room_btn.custom_minimum_size.y = 66
	host.private_room_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._apply_slice_btn_styles(host.private_room_btn, "btn_amber", "btn_amber_hover", 16.0, 10.0, 6.0)
	HudBuilder._populate_centered_icon_btn(host.private_room_btn, "res://assets/ui/icon_rooms.svg", "CREATE ROOM", 21, 22, Color("fff7e0"), Color("2b1704"), bold_font)
	HudBuilder._wire_btn_feel(host.private_room_btn, 1.0)
	host.private_room_btn.pressed.connect(host._start_public_room)
	sec_row.add_child(host.private_room_btn)

	host.browse_rooms_btn = Button.new()
	host.browse_rooms_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.browse_rooms_btn.custom_minimum_size.y = 66
	host.browse_rooms_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._apply_slice_btn_styles(host.browse_rooms_btn, "btn_cyan", "btn_cyan_hover", 16.0, 10.0, 6.0)
	HudBuilder._populate_centered_icon_btn(host.browse_rooms_btn, "res://assets/ui/icon_rooms.svg", "ROOMS", 22, 22, Color("f0fcff"), Color("071e2e"), bold_font)
	HudBuilder._wire_btn_feel(host.browse_rooms_btn, 1.024)
	host.browse_rooms_btn.pressed.connect(host._open_rooms_browser)
	sec_row.add_child(host.browse_rooms_btn)

	var code_open_btn := Button.new()
	code_open_btn.custom_minimum_size = Vector2(126, 66)
	code_open_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._apply_slice_btn_styles(code_open_btn, "btn_steel", "btn_steel_hover", 14.0, 10.0, 6.0)
	HudBuilder._populate_centered_icon_btn(code_open_btn, "", "CODE", 22, 0, Color("eef7ff"), Color(0.04, 0.08, 0.14, 0.92), bold_font)
	HudBuilder._wire_btn_feel(code_open_btn, 1.02)
	code_open_btn.pressed.connect(func() -> void:
		host._close_mobile_sheets()
		if is_instance_valid(host.mobile_code_sheet):
			host.mobile_code_sheet.visible = true
		host._play_sound("ui_click", 0.02)
	)
	sec_row.add_child(code_open_btn)

	host.menu_status = HudBuilder.make_label("Tap PLAY to join or start an arena. Tap LOADOUT or MATCH to customize.", 16, Color("bed7ea"))
	host.menu_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.menu_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.menu_status.add_theme_font_override("font", body_font)
	right_stack.add_child(host.menu_status)

	# ------------------------------------------------------------------
	# VIEW B: LIVE RIGHT-SIDE DRAWER — TANK LOADOUT (3D tank stays 100% visible left!)
	# ------------------------------------------------------------------
	host.mobile_loadout_sheet = _make_drawer_panel(Color("5cc8ff"))
	right_slot.add_child(host.mobile_loadout_sheet)
	var lo_stack := VBoxContainer.new()
	lo_stack.add_theme_constant_override("separation", 6)
	host.mobile_loadout_sheet.add_child(lo_stack)

	var lo_stats_btn := Button.new()
	lo_stats_btn.text = "STATS"
	lo_stats_btn.custom_minimum_size = Vector2(106, 42)
	lo_stats_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(lo_stats_btn, "btn_cyan", "btn_cyan_hover", bold_font, 17, Color("f0fcff"), 12.0, 10.0, 4.0)
	lo_stats_btn.pressed.connect(host._open_tank_stats)
	lo_stack.add_child(_make_drawer_header("TANK LOADOUT", Color("ffd86b"), bold_font, func() -> void:
		host._close_mobile_sheets()
		host._refresh_mobile_summaries()
		host._play_sound("ui_click", 0.02)
	, lo_stats_btn))

	var inp_st := HudBuilder._make_input_style()
	var inp_focus := inp_st.duplicate() as StyleBoxFlat
	inp_focus.border_color = Color("5cc8ff")

	var name_row := HBoxContainer.new()
	name_row.add_theme_constant_override("separation", 10)
	lo_stack.add_child(name_row)
	var name_lbl := HudBuilder.make_label("NAME:", 16, Color("cde2f2"))
	name_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	name_lbl.add_theme_font_override("font", bold_font)
	name_row.add_child(name_lbl)
	host.name_field = LineEdit.new()
	host.name_field.text = host.player_name
	host.name_field.placeholder_text = "Enter nickname (max 14)"
	host.name_field.max_length = host.NAME_MAX_LEN
	host.name_field.virtual_keyboard_enabled = true
	host.name_field.select_all_on_focus = true
	host.name_field.clear_button_enabled = true
	host.name_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.name_field.custom_minimum_size = Vector2(0, 40)
	host.name_field.add_theme_font_override("font", body_font)
	host.name_field.add_theme_font_size_override("font_size", 18)
	host.name_field.add_theme_stylebox_override("normal", inp_st)
	host.name_field.add_theme_stylebox_override("focus", inp_focus)
	host.name_field.text_changed.connect(func(_t: String) -> void: host._refresh_mobile_summaries())
	name_row.add_child(host.name_field)

	var cls_hdr := HudBuilder.make_label("TANK CLASS (%d)" % host.TankClasses.available_classes(host.dev_mode_enabled).size(), 14, Color("cde2f2"))
	cls_hdr.add_theme_font_override("font", bold_font)
	lo_stack.add_child(cls_hdr)
	host.mobile_loadout_sheet.set_meta("class_header_label", cls_hdr)
	var class_grid := GridContainer.new()
	class_grid.columns = 3
	class_grid.add_theme_constant_override("h_separation", 6)
	class_grid.add_theme_constant_override("v_separation", 6)
	lo_stack.add_child(class_grid)
	host.class_picker_btns.clear()
	for cls_i in range(host.TankClasses.CLASS_COUNT):
		var cls_btn := Button.new()
		cls_btn.text = ""
		cls_btn.custom_minimum_size = Vector2(142, 74)
		cls_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cls_btn.focus_mode = Control.FOCUS_NONE
		HudBuilder._wire_btn_feel(cls_btn, 1.0)
		cls_btn.pressed.connect(host._select_tank_class.bind(cls_i))
		var card_hb := HBoxContainer.new()
		card_hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_hb.alignment = BoxContainer.ALIGNMENT_CENTER
		card_hb.add_theme_constant_override("separation", 5)
		card_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cls_btn.add_child(card_hb)
		var t_ico := TextureRect.new()
		t_ico.texture = load(host.TankClasses.class_thumb(cls_i)) as Texture2D
		t_ico.custom_minimum_size = Vector2(68, 46)
		t_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t_ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		t_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_hb.add_child(t_ico)
		var txt_vb := VBoxContainer.new()
		txt_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		txt_vb.add_theme_constant_override("separation", 0)
		txt_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_hb.add_child(txt_vb)
		var t_lbl := HudBuilder.make_label(host.TankClasses.class_name_str(cls_i), 16, Color("eef6ff"))
		t_lbl.add_theme_font_override("font", bold_font)
		txt_vb.add_child(t_lbl)
		var r_lbl := HudBuilder.make_label(host.TankClasses.class_role(cls_i), 11, Color("9ec5de"))
		r_lbl.add_theme_font_override("font", body_font)
		txt_vb.add_child(r_lbl)
		cls_btn.set_meta("card_label", t_lbl)
		class_grid.add_child(cls_btn)
		host.class_picker_btns.append(cls_btn)

	var col_hdr := HudBuilder.make_label("TANK COLOR", 14, Color("cde2f2"))
	col_hdr.add_theme_font_override("font", bold_font)
	lo_stack.add_child(col_hdr)
	var color_grid := GridContainer.new()
	color_grid.columns = 5
	color_grid.add_theme_constant_override("h_separation", 8)
	color_grid.add_theme_constant_override("v_separation", 6)
	lo_stack.add_child(color_grid)
	host.color_picker_btns.clear()
	var auto_btn := Button.new()
	auto_btn.text = "AUTO"
	auto_btn.custom_minimum_size = Vector2(0, 44)
	auto_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	auto_btn.focus_mode = Control.FOCUS_NONE
	auto_btn.add_theme_font_override("font", bold_font)
	auto_btn.add_theme_font_size_override("font_size", 16)
	HudBuilder._wire_btn_feel(auto_btn, 1.0)
	auto_btn.pressed.connect(host._select_tank_color.bind(-1))
	color_grid.add_child(auto_btn)
	host.color_picker_btns.append(auto_btn)
	for ci in range(host.COLORS.size()):
		var cbtn := Button.new()
		cbtn.text = ""
		cbtn.custom_minimum_size = Vector2(0, 44)
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.focus_mode = Control.FOCUS_NONE
		cbtn.add_theme_font_override("font", bold_font)
		cbtn.add_theme_font_size_override("font_size", 20)
		HudBuilder._wire_btn_feel(cbtn, 1.0)
		cbtn.pressed.connect(host._select_tank_color.bind(ci))
		color_grid.add_child(cbtn)
		host.color_picker_btns.append(cbtn)

	var skin_hdr_row := HBoxContainer.new()
	skin_hdr_row.add_theme_constant_override("separation", 6)
	var skin_hdr := HudBuilder.make_label("SKIN", 14, Color("cde2f2"))
	skin_hdr.add_theme_font_override("font", bold_font)
	skin_hdr_row.add_child(skin_hdr)
	host.skin_hint_label = HudBuilder.make_label("MATTE", 12, Color("94a3b8"))
	host.skin_hint_label.add_theme_font_override("font", bold_font)
	host.skin_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.skin_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin_hdr_row.add_child(host.skin_hint_label)
	lo_stack.add_child(skin_hdr_row)
	var skin_grid := GridContainer.new()
	skin_grid.columns = 3
	skin_grid.add_theme_constant_override("h_separation", 6)
	skin_grid.add_theme_constant_override("v_separation", 4)
	lo_stack.add_child(skin_grid)
	host.skin_picker_btns.clear()
	for si in range(host.ProgressionSystem.SKIN_COUNT):
		var sbtn := Button.new()
		sbtn.text = host.ProgressionSystem.skin_short(si)
		sbtn.custom_minimum_size = Vector2(0, 44)
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.add_theme_font_override("font", bold_font)
		sbtn.add_theme_font_size_override("font_size", 14)
		HudBuilder._wire_btn_feel(sbtn, 1.0)
		sbtn.pressed.connect(host._select_tank_skin.bind(si))
		skin_grid.add_child(sbtn)
		host.skin_picker_btns.append(sbtn)

	# ------------------------------------------------------------------
	# VIEW C: LIVE RIGHT-SIDE DRAWER — MATCH SETUP (Mode + AI Bots)
	# ------------------------------------------------------------------
	host.mobile_match_sheet = _make_drawer_panel(Color("5cc8ff"))
	right_slot.add_child(host.mobile_match_sheet)
	var ms_stack := VBoxContainer.new()
	ms_stack.add_theme_constant_override("separation", 14)
	host.mobile_match_sheet.add_child(ms_stack)
	ms_stack.add_child(_make_drawer_header("MATCH SETUP", Color("ffd86b"), bold_font, func() -> void:
		host._close_mobile_sheets()
		host._refresh_mobile_summaries()
		host._play_sound("ui_click", 0.02)
	))

	var gm_hdr := HudBuilder.make_label("GAME MODE", 18, Color("cde2f2"))
	gm_hdr.add_theme_font_override("font", bold_font)
	ms_stack.add_child(gm_hdr)

	# Active Mode Summary Card (tapping card or button opens the shared 11-mode picker modal)
	host.menu_active_mode_btn = Button.new()
	host.menu_active_mode_btn.text = ""
	host.menu_active_mode_btn.custom_minimum_size = Vector2(0, 108)
	host.menu_active_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.menu_active_mode_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._apply_slice_btn_styles(host.menu_active_mode_btn, "card_selected", "card_selected_hover", 16.0, 14.0, 10.0)
	HudBuilder._wire_btn_feel(host.menu_active_mode_btn, 1.015)
	host.menu_active_mode_btn.pressed.connect(host._open_mode_picker)
	ms_stack.add_child(host.menu_active_mode_btn)

	var am_row := HBoxContainer.new()
	am_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	am_row.offset_left = 16
	am_row.offset_right = -16
	am_row.offset_top = 10
	am_row.offset_bottom = -10
	am_row.add_theme_constant_override("separation", 14)
	am_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.menu_active_mode_btn.add_child(am_row)

	host.menu_active_mode_icon = TextureRect.new()
	host.menu_active_mode_icon.texture = load(host.MenuController.mode_icon_path(host.preferred_mode)) as Texture2D
	host.menu_active_mode_icon.custom_minimum_size = Vector2(56, 56)
	host.menu_active_mode_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.menu_active_mode_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host.menu_active_mode_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.menu_active_mode_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	am_row.add_child(host.menu_active_mode_icon)

	var am_info := VBoxContainer.new()
	am_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	am_info.alignment = BoxContainer.ALIGNMENT_CENTER
	am_info.add_theme_constant_override("separation", 2)
	am_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	am_row.add_child(am_info)

	host.menu_active_mode_title = HudBuilder.make_label(host.ModeSystem.mode_label(host.preferred_mode), 22, Color("ffd86b"))
	host.menu_active_mode_title.add_theme_font_override("font", bold_font)
	host.menu_active_mode_title.add_theme_constant_override("outline_size", 2)
	host.menu_active_mode_title.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.11, 0.95))
	am_info.add_child(host.menu_active_mode_title)

	host.menu_active_mode_meta = HudBuilder.make_label("SOLO  •  2+ PLAYERS", 13, Color("8cd8ff"))
	host.menu_active_mode_meta.add_theme_font_override("font", bold_font)
	am_info.add_child(host.menu_active_mode_meta)

	host.mode_desc_label = HudBuilder.make_label("", 14, Color("d4eaf7"))
	host.mode_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.mode_desc_label.add_theme_font_override("font", body_font)
	am_info.add_child(host.mode_desc_label)

	var change_mode_btn := Button.new()
	change_mode_btn.text = "CHANGE MODE (%d) ▸" % host.ModeSystem.MODES.size()
	change_mode_btn.custom_minimum_size = Vector2(0, 52)
	change_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	change_mode_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(change_mode_btn, "btn_cyan", "btn_cyan_hover", bold_font, 18, Color("f0fcff"), 12.0, 10.0, 4.0)
	HudBuilder._wire_btn_feel(change_mode_btn, 1.02)
	change_mode_btn.pressed.connect(host._open_mode_picker)
	ms_stack.add_child(change_mode_btn)

	var bots_hdr := HudBuilder.make_label("AI BOTS (PRACTICE / FILL)", 18, Color("cde2f2"))
	bots_hdr.add_theme_font_override("font", bold_font)
	ms_stack.add_child(bots_hdr)
	var bots_row := HBoxContainer.new()
	bots_row.add_theme_constant_override("separation", 10)
	ms_stack.add_child(bots_row)
	host.bot_picker_btns.clear()
	for bi in range(4):
		var bbtn := Button.new()
		bbtn.text = "OFF" if bi == 0 else "%d BOT%s" % [bi, "" if bi == 1 else "S"]
		bbtn.custom_minimum_size = Vector2(0, 60)
		bbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bbtn.focus_mode = Control.FOCUS_NONE
		bbtn.add_theme_font_override("font", bold_font)
		bbtn.add_theme_font_size_override("font_size", 20)
		HudBuilder._wire_btn_feel(bbtn, 1.02)
		bbtn.pressed.connect(host._select_menu_bots.bind(bi))
		bots_row.add_child(bbtn)
		host.bot_picker_btns.append(bbtn)

	var pu_hdr := HudBuilder.make_label("POWERUPS ON MAP", 18, Color("cde2f2"))
	pu_hdr.add_theme_font_override("font", bold_font)
	ms_stack.add_child(pu_hdr)
	var pu_row := HBoxContainer.new()
	pu_row.add_theme_constant_override("separation", 10)
	ms_stack.add_child(pu_row)
	host.powerup_picker_btns.clear()
	for pfreq in host.BubbleSystem.POWERUP_FREQS:
		var pbtn := Button.new()
		pbtn.text = host.BubbleSystem.freq_label(pfreq)
		pbtn.custom_minimum_size = Vector2(0, 56)
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.focus_mode = Control.FOCUS_NONE
		pbtn.add_theme_font_override("font", bold_font)
		pbtn.add_theme_font_size_override("font_size", 19)
		HudBuilder._wire_btn_feel(pbtn, 1.02)
		pbtn.pressed.connect(host._select_menu_powerup_freq.bind(pfreq))
		pu_row.add_child(pbtn)
		host.powerup_picker_btns.append(pbtn)

	# Hidden server field kept for harness compatibility
	host.server_field = LineEdit.new()
	host.server_field.text = host._resolve_server_address()
	host.server_field.visible = false
	menu.add_child(host.server_field)

	# ------------------------------------------------------------------
	# CENTERED MODAL: JOIN BY CODE (uses virtual numpad, doesn't need 3D tank)
	# ------------------------------------------------------------------
	host.mobile_code_sheet = _make_sheet_panel(Color("52e5ff"), 740.0)
	screen.add_child(host.mobile_code_sheet)
	var cd_stack := VBoxContainer.new()
	cd_stack.add_theme_constant_override("separation", 16)
	host.mobile_code_sheet.add_child(cd_stack)
	var cd_title := HudBuilder.make_label("JOIN ROOM BY CODE", 34, Color("5ee8ff"))
	cd_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cd_title.add_theme_font_override("font", bold_font)
	cd_stack.add_child(cd_title)
	host.room_code_field = LineEdit.new()
	host.room_code_field.placeholder_text = "Enter 4-digit code (e.g. 4829)"
	host.room_code_field.max_length = 4
	host.room_code_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.room_code_field.virtual_keyboard_enabled = true
	host.room_code_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	host.room_code_field.select_all_on_focus = true
	host.room_code_field.custom_minimum_size = Vector2(0, 66)
	host.room_code_field.add_theme_font_override("font", bold_font)
	host.room_code_field.add_theme_font_size_override("font_size", 28)
	host.room_code_field.add_theme_stylebox_override("normal", inp_st.duplicate())
	host.room_code_field.add_theme_stylebox_override("focus", inp_focus.duplicate())
	host.room_code_field.text_submitted.connect(func(_t: String) -> void:
		host.mobile_code_sheet.visible = false
		host._join_room_by_code()
	)
	cd_stack.add_child(host.room_code_field)
	var cd_btns := HBoxContainer.new()
	cd_btns.add_theme_constant_override("separation", 14)
	cd_stack.add_child(cd_btns)
	host.join_code_btn = Button.new()
	host.join_code_btn.text = "JOIN ROOM"
	host.join_code_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.join_code_btn.custom_minimum_size.y = 64
	host.join_code_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(host.join_code_btn, "btn_green", "btn_green_hover", bold_font, 23, Color.WHITE, 16.0, 14.0, 6.0)
	host.join_code_btn.pressed.connect(func() -> void:
		host.mobile_code_sheet.visible = false
		host._join_room_by_code()
	)
	cd_btns.add_child(host.join_code_btn)
	var cd_cancel := Button.new()
	cd_cancel.text = "CANCEL"
	cd_cancel.custom_minimum_size = Vector2(180, 64)
	cd_cancel.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(cd_cancel, "btn_steel", "btn_steel_hover", bold_font, 21)
	cd_cancel.pressed.connect(func() -> void:
		host.mobile_code_sheet.visible = false
		host._play_sound("ui_click", 0.02)
	)
	cd_btns.add_child(cd_cancel)

	# ------------------------------------------------------------------
	# CENTERED MODAL: LOCAL CAREER PROFILE & STATS
	# ------------------------------------------------------------------
	host.profile_modal = _make_sheet_panel(Color("ffd86b"), 700.0)
	screen.add_child(host.profile_modal)
	var prof_stack := VBoxContainer.new()
	prof_stack.add_theme_constant_override("separation", 14)
	host.profile_modal.add_child(prof_stack)
	host.profile_modal_title = HudBuilder.make_label("CAREER PROFILE", 30, Color("ffd86b"))
	host.profile_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.profile_modal_title.add_theme_font_override("font", bold_font)
	prof_stack.add_child(host.profile_modal_title)

	var kpi_grid := GridContainer.new()
	kpi_grid.columns = 3
	kpi_grid.add_theme_constant_override("h_separation", 12)
	kpi_grid.add_theme_constant_override("v_separation", 12)
	prof_stack.add_child(kpi_grid)

	host.profile_modal_kpi_labels.clear()
	var kpi_specs: Array = [
		{"key": "kills", "title": "TOTAL KILLS", "col": Color("6ef0a8")},
		{"key": "deaths", "title": "DEATHS", "col": Color("ff8c8c")},
		{"key": "kd", "title": "K/D RATIO", "col": Color("5ee8ff")},
		{"key": "wins", "title": "WINS / MATCHES", "col": Color("ffd86b")},
		{"key": "streak", "title": "BEST STREAK", "col": Color("ffae52")},
		{"key": "dmg", "title": "TOTAL DAMAGE", "col": Color("d5a6ff")}
	]
	for ks in kpi_specs:
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cst := HudBuilder.panel_style(Color(0.07, 0.13, 0.21, 0.94))
		cst.border_color = Color(0.32, 0.56, 0.72, 0.45)
		cst.content_margin_left = 12
		cst.content_margin_right = 12
		cst.content_margin_top = 10
		cst.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", cst)
		kpi_grid.add_child(card)
		var cvb := VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 4)
		card.add_child(cvb)
		var klbl := HudBuilder.make_label(str(ks["title"]), 13, Color("9ec5de"))
		klbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		klbl.add_theme_font_override("font", bold_font)
		cvb.add_child(klbl)
		var vlbl := HudBuilder.make_label("0", 26, ks["col"])
		vlbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vlbl.add_theme_font_override("font", bold_font)
		cvb.add_child(vlbl)
		host.profile_modal_kpi_labels[str(ks["key"])] = vlbl

	var top_tanks_pill := PanelContainer.new()
	var ttp_st := HudBuilder.panel_style(Color(0.06, 0.12, 0.19, 0.92))
	ttp_st.border_color = Color(1.0, 0.85, 0.42, 0.45)
	ttp_st.content_margin_left = 14
	ttp_st.content_margin_right = 14
	ttp_st.content_margin_top = 10
	ttp_st.content_margin_bottom = 10
	top_tanks_pill.add_theme_stylebox_override("panel", ttp_st)
	prof_stack.add_child(top_tanks_pill)
	host.profile_modal_tanks_label = HudBuilder.make_label("FAVORITE TANKS: Play a match to track your top tanks!", 16, Color("f0f6fc"))
	host.profile_modal_tanks_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.profile_modal_tanks_label.add_theme_font_override("font", bold_font)
	top_tanks_pill.add_child(host.profile_modal_tanks_label)

	var prof_btns := HBoxContainer.new()
	prof_btns.add_theme_constant_override("separation", 14)
	prof_stack.add_child(prof_btns)
	host.profile_reset_btn = Button.new()
	host.profile_reset_btn.text = "RESET STATS"
	host.profile_reset_btn.custom_minimum_size = Vector2(210, 56)
	host.profile_reset_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(host.profile_reset_btn, "btn_steel", "btn_steel_hover", bold_font, 18, Color("ff9d91"), 12.0, 14.0, 6.0)
	host.profile_reset_btn.pressed.connect(host._on_profile_reset_pressed)
	prof_btns.add_child(host.profile_reset_btn)
	var prof_close_btn := Button.new()
	prof_close_btn.text = "CLOSE"
	prof_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prof_close_btn.custom_minimum_size.y = 56
	prof_close_btn.focus_mode = Control.FOCUS_NONE
	HudBuilder._style_ui_btn(prof_close_btn, "btn_green", "btn_green_hover", bold_font, 20, Color.WHITE, 14.0, 14.0, 6.0)
	prof_close_btn.pressed.connect(host._close_profile_modal)
	prof_btns.add_child(prof_close_btn)

	# Initialize picker visuals, 3D preview & mobile summaries
	host._refresh_color_picker_ui()
	host._refresh_class_picker_ui()
	host._refresh_menu_mode_ui()
	host._refresh_menu_bots_ui()
	host._refresh_menu_powerup_ui()
	host._refresh_mobile_summaries()
	host._refresh_profile_ui()
