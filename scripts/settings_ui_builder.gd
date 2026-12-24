extends RefCounted
## Rooms browser, Settings & Dev-unlock modals, Leave/Leaderboard overlays,
## How-to-Play, Tank Stats comparison, Update modal, Reconnect & Loading overlays.


static func build_rooms_panel(host: Node, screen: Control, bold_font: Font, body_font: Font, is_mob: bool, m_title_sz: int, m_btn_h: int, m_btn_font: int, m_sub_sz: int) -> void:
	var ui = host.HudBuilder
	var rooms_w: float = 960.0 if is_mob else 820.0
	host.rooms_panel = PanelContainer.new()
	host.rooms_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.rooms_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.rooms_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.rooms_panel.offset_left = -rooms_w * 0.5
	host.rooms_panel.offset_right = rooms_w * 0.5
	host.rooms_panel.offset_top = 0.0
	host.rooms_panel.offset_bottom = 0.0
	host.rooms_panel.custom_minimum_size = Vector2(rooms_w, 0)
	host.rooms_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var rooms_modal_st: StyleBoxFlat = ui.panel_style(Color(0.05, 0.09, 0.15, 0.98))
	rooms_modal_st.corner_radius_top_left = 18
	rooms_modal_st.corner_radius_top_right = 18
	rooms_modal_st.corner_radius_bottom_left = 18
	rooms_modal_st.corner_radius_bottom_right = 18
	rooms_modal_st.border_width_left = 2
	rooms_modal_st.border_width_top = 2
	rooms_modal_st.border_width_right = 2
	rooms_modal_st.border_width_bottom = 2
	rooms_modal_st.border_color = Color("52e5ff")
	rooms_modal_st.content_margin_left = 26
	rooms_modal_st.content_margin_right = 26
	rooms_modal_st.content_margin_top = 20
	rooms_modal_st.content_margin_bottom = 20
	host.rooms_panel.add_theme_stylebox_override("panel", rooms_modal_st)
	host.rooms_panel.visible = false
	screen.add_child(host.rooms_panel)
	var rooms_stack := VBoxContainer.new()
	rooms_stack.add_theme_constant_override("separation", 14 if is_mob else 12)
	host.rooms_panel.add_child(rooms_stack)
	var rooms_title: Label = ui.make_label("JOIN ROOM", m_title_sz, Color("5ee8ff"))
	rooms_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rooms_title.add_theme_font_override("font", bold_font)
	rooms_stack.add_child(rooms_title)
	var rooms_sub: Label = ui.make_label("Enter a 4-digit room code or pick an open public arena", m_sub_sz, Color("a9cae0"))
	rooms_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rooms_sub.add_theme_font_override("font", body_font)
	rooms_stack.add_child(rooms_sub)

	# Top section: Join by 4-digit code
	var inp_st: StyleBoxFlat = ui._make_input_style()
	var inp_focus: StyleBoxFlat = inp_st.duplicate() as StyleBoxFlat
	inp_focus.border_color = Color("5cc8ff")
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 10)
	rooms_stack.add_child(code_row)
	var code_lbl: Label = ui.make_label("JOIN BY CODE:", 18 if is_mob else 15, Color("cde2f2"))
	code_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	code_lbl.add_theme_font_override("font", bold_font)
	code_row.add_child(code_lbl)
	host.room_code_field = LineEdit.new()
	host.room_code_field.placeholder_text = "4-digit code (e.g. 4829)"
	host.room_code_field.max_length = 4
	host.room_code_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.room_code_field.virtual_keyboard_enabled = true
	host.room_code_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	host.room_code_field.select_all_on_focus = true
	host.room_code_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.room_code_field.custom_minimum_size = Vector2(0, 52 if is_mob else 44)
	host.room_code_field.add_theme_font_override("font", bold_font)
	host.room_code_field.add_theme_font_size_override("font_size", 22 if is_mob else 18)
	host.room_code_field.add_theme_stylebox_override("normal", inp_st)
	host.room_code_field.add_theme_stylebox_override("focus", inp_focus)
	host.room_code_field.text_submitted.connect(func(_t: String) -> void:
		host._join_room_by_code()
	)
	code_row.add_child(host.room_code_field)
	host.join_code_btn = Button.new()
	host.join_code_btn.text = "JOIN"
	host.join_code_btn.custom_minimum_size = Vector2(148 if is_mob else 124, 52 if is_mob else 44)
	host.join_code_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.join_code_btn, "btn_green", "btn_green_hover", bold_font, m_btn_font, Color.WHITE)
	host.join_code_btn.pressed.connect(host._join_room_by_code)
	code_row.add_child(host.join_code_btn)

	var rooms_div := ColorRect.new()
	rooms_div.custom_minimum_size = Vector2(0, 2)
	rooms_div.color = Color(0.32, 0.78, 0.96, 0.28)
	rooms_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rooms_stack.add_child(rooms_div)

	var rooms_list_hdr: Label = ui.make_label("PUBLIC ROOMS", 16 if is_mob else 14, Color("8cd8ff"))
	rooms_list_hdr.add_theme_font_override("font", bold_font)
	rooms_stack.add_child(rooms_list_hdr)

	var rooms_scroll := ScrollContainer.new()
	rooms_scroll.custom_minimum_size = Vector2(0, 170 if is_mob else 140)
	rooms_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rooms_stack.add_child(rooms_scroll)
	host.rooms_list_box = VBoxContainer.new()
	host.rooms_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.rooms_list_box.add_theme_constant_override("separation", 8)
	rooms_scroll.add_child(host.rooms_list_box)
	host.rooms_empty_label = ui.make_label("No open public rooms yet — press PLAY or CREATE ROOM to start one!", 19 if is_mob else 16, Color("c4dae6"))
	host.rooms_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.rooms_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.rooms_empty_label.custom_minimum_size = Vector2(0, 46)
	host.rooms_empty_label.add_theme_font_override("font", body_font)
	rooms_stack.add_child(host.rooms_empty_label)
	var rooms_btns := HBoxContainer.new()
	rooms_btns.add_theme_constant_override("separation", 12)
	rooms_stack.add_child(rooms_btns)
	var rooms_refresh_btn := Button.new()
	rooms_refresh_btn.text = "REFRESH"
	rooms_refresh_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_refresh_btn.custom_minimum_size.y = m_btn_h
	rooms_refresh_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(rooms_refresh_btn, "btn_cyan", "btn_cyan_hover", bold_font, m_btn_font, Color("f0fcff"))
	rooms_refresh_btn.pressed.connect(host._refresh_rooms_browser)
	rooms_btns.add_child(rooms_refresh_btn)
	var rooms_close_btn := Button.new()
	rooms_close_btn.text = "CLOSE"
	rooms_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_close_btn.custom_minimum_size.y = m_btn_h
	rooms_close_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(rooms_close_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	rooms_close_btn.pressed.connect(host._close_rooms_browser)
	rooms_btns.add_child(rooms_close_btn)


static func build_settings_and_dev_modals(host: Node, screen: Control, bold_font: Font, body_font: Font, is_mob: bool, m_title_sz: int, m_btn_h: int, m_btn_font: int, m_tab_h: int, m_tab_font: int) -> void:
	var ui = host.HudBuilder
	# Clean 3-tab Settings Panel (mobile-friendly giant sheet on touch, crisp modal on PC)
	var set_w: float = 960.0 if is_mob else 760.0
	host.settings_panel = PanelContainer.new()
	host.settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.settings_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.settings_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.settings_panel.offset_left = -set_w * 0.5
	host.settings_panel.offset_top = 0
	host.settings_panel.offset_right = set_w * 0.5
	host.settings_panel.offset_bottom = 0
	host.settings_panel.custom_minimum_size = Vector2(set_w, 0)
	host.settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var set_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.10, 0.16, 0.98))
	set_style.corner_radius_top_left = 18
	set_style.corner_radius_top_right = 18
	set_style.corner_radius_bottom_left = 18
	set_style.corner_radius_bottom_right = 18
	set_style.border_width_left = 2
	set_style.border_width_top = 2
	set_style.border_width_right = 2
	set_style.border_width_bottom = 2
	set_style.border_color = Color(1.0, 0.81, 0.44, 0.65)
	set_style.content_margin_left = 28 if is_mob else 26
	set_style.content_margin_right = 28 if is_mob else 26
	set_style.content_margin_top = 20
	set_style.content_margin_bottom = 20
	host.settings_panel.add_theme_stylebox_override("panel", set_style)
	host.settings_panel.visible = false
	screen.add_child(host.settings_panel)
	var settings_stack := VBoxContainer.new()
	settings_stack.add_theme_constant_override("separation", 14)
	host.settings_panel.add_child(settings_stack)
	var settings_title: Label = ui.make_label("SETTINGS", m_title_sz, Color("ffcf70"))
	settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_title.add_theme_font_override("font", bold_font)
	settings_stack.add_child(settings_title)

	# Tab bar: GUIDE | GAMEPLAY | DISPLAY
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 12 if is_mob else 10)
	settings_stack.add_child(tab_bar)
	host.settings_tab_btns.clear()
	host.settings_tab_panels.clear()
	var tab_names: Array[String] = ["GUIDE", "GAMEPLAY", "DISPLAY"]
	for ti in range(tab_names.size()):
		var tbtn := Button.new()
		tbtn.text = tab_names[ti]
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size.y = m_tab_h
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.add_theme_font_override("font", bold_font)
		tbtn.add_theme_font_size_override("font_size", m_tab_font)
		ui._wire_btn_feel(tbtn, 1.02)
		tbtn.pressed.connect(host._select_settings_tab.bind(ti))
		tab_bar.add_child(tbtn)
		host.settings_tab_btns.append(tbtn)

	var set_div := ColorRect.new()
	set_div.custom_minimum_size = Vector2(0, 2)
	set_div.color = Color(1.0, 0.81, 0.44, 0.24)
	set_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_stack.add_child(set_div)

	# TAB 0 — GUIDE (Tutorial, How to Play, Tank Details, Check for Updates)
	var tab_guide := VBoxContainer.new()
	tab_guide.add_theme_constant_override("separation", 12)
	settings_stack.add_child(tab_guide)
	host.settings_tab_panels.append(tab_guide)
	host.mode_toggle_btn = null
	host.bots_toggle_btn = null
	host.class_toggle_btn = null
	host.powerup_toggle_btn = null
	host.lobby_open_btn = null

	var guide_row1 := HBoxContainer.new()
	guide_row1.add_theme_constant_override("separation", 12)
	tab_guide.add_child(guide_row1)
	var tut_settings_btn := Button.new()
	tut_settings_btn.text = "TUTORIAL (30s)"
	tut_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tut_settings_btn.custom_minimum_size.y = m_btn_h
	tut_settings_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(tut_settings_btn, "btn_green", "btn_green_hover", bold_font, m_btn_font, Color.WHITE)
	tut_settings_btn.pressed.connect(host._open_tutorial)
	guide_row1.add_child(tut_settings_btn)
	var htp_settings_btn := Button.new()
	htp_settings_btn.text = "HOW TO PLAY"
	htp_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htp_settings_btn.custom_minimum_size.y = m_btn_h
	htp_settings_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(htp_settings_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	htp_settings_btn.pressed.connect(host._open_how_to_play)
	guide_row1.add_child(htp_settings_btn)

	var guide_row2 := HBoxContainer.new()
	guide_row2.add_theme_constant_override("separation", 12)
	tab_guide.add_child(guide_row2)
	var details_settings_btn := Button.new()
	details_settings_btn.text = "TANK DETAILS"
	details_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	details_settings_btn.custom_minimum_size.y = m_btn_h
	details_settings_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(details_settings_btn, "btn_cyan", "btn_cyan_hover", bold_font, m_btn_font, Color("f0fcff"))
	details_settings_btn.pressed.connect(host._open_tank_stats)
	guide_row2.add_child(details_settings_btn)
	var update_check_btn := Button.new()
	update_check_btn.text = "CHECK FOR UPDATES"
	update_check_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	update_check_btn.custom_minimum_size.y = m_btn_h
	update_check_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(update_check_btn, "btn_amber", "btn_amber_hover", bold_font, m_btn_font, Color("fff6dc"))
	update_check_btn.pressed.connect(func() -> void:
		host._close_settings_panel()
		host._start_update_check(true)
	)
	guide_row2.add_child(update_check_btn)

	# TAB 1 — GAMEPLAY (Camera, Aim Assist, Aim Guide, Deadzone, Fire Control, Scope Stick, Sound, Shake)
	var tab_game := VBoxContainer.new()
	tab_game.add_theme_constant_override("separation", 12)
	settings_stack.add_child(tab_game)
	host.settings_tab_panels.append(tab_game)
	var game_row0 := HBoxContainer.new()
	game_row0.add_theme_constant_override("separation", 12)
	tab_game.add_child(game_row0)
	host.camera_mode_btn = Button.new()
	host.camera_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.camera_mode_btn.custom_minimum_size.y = m_btn_h
	host.camera_mode_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.camera_mode_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.camera_mode_btn.pressed.connect(host._cycle_camera_preset)
	game_row0.add_child(host.camera_mode_btn)
	host.aim_assist_btn = Button.new()
	host.aim_assist_btn.text = "AIM ASSIST: OFF"
	host.aim_assist_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.aim_assist_btn.custom_minimum_size.y = m_btn_h
	host.aim_assist_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.aim_assist_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.aim_assist_btn.pressed.connect(host._cycle_aim_assist)
	game_row0.add_child(host.aim_assist_btn)
	var game_row1 := HBoxContainer.new()
	game_row1.add_theme_constant_override("separation", 12)
	tab_game.add_child(game_row1)
	host.aim_guide_btn = Button.new()
	host.aim_guide_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.aim_guide_btn.custom_minimum_size.y = m_btn_h
	host.aim_guide_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.aim_guide_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.aim_guide_btn.pressed.connect(host._toggle_aim_guide)
	game_row1.add_child(host.aim_guide_btn)
	host.deadzone_btn = Button.new()
	host.deadzone_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.deadzone_btn.custom_minimum_size.y = m_btn_h
	host.deadzone_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.deadzone_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.deadzone_btn.pressed.connect(host._cycle_deadzone)
	game_row1.add_child(host.deadzone_btn)
	var game_row1b := HBoxContainer.new()
	game_row1b.add_theme_constant_override("separation", 12)
	tab_game.add_child(game_row1b)
	host.fire_control_mode_btn = Button.new()
	host.fire_control_mode_btn.text = "FIRE: AIM STICK"
	host.fire_control_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.fire_control_mode_btn.custom_minimum_size.y = m_btn_h
	host.fire_control_mode_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.fire_control_mode_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.fire_control_mode_btn.pressed.connect(host._toggle_fire_control_mode)
	game_row1b.add_child(host.fire_control_mode_btn)
	host.scope_stick_mode_btn = Button.new()
	host.scope_stick_mode_btn.text = "SCOPE STICK: FIRE ONLY"
	host.scope_stick_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.scope_stick_mode_btn.custom_minimum_size.y = m_btn_h
	host.scope_stick_mode_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.scope_stick_mode_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.scope_stick_mode_btn.pressed.connect(host._toggle_scope_stick_mode)
	game_row1b.add_child(host.scope_stick_mode_btn)
	var game_row2 := HBoxContainer.new()
	game_row2.add_theme_constant_override("separation", 12)
	tab_game.add_child(game_row2)
	host.sound_toggle_btn = Button.new()
	host.sound_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.sound_toggle_btn.custom_minimum_size.y = m_btn_h
	host.sound_toggle_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.sound_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.sound_toggle_btn.pressed.connect(host._toggle_sound)
	game_row2.add_child(host.sound_toggle_btn)
	host.shake_toggle_btn = Button.new()
	host.shake_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.shake_toggle_btn.custom_minimum_size.y = m_btn_h
	host.shake_toggle_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.shake_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.shake_toggle_btn.pressed.connect(host._toggle_shake)
	game_row2.add_child(host.shake_toggle_btn)

	var game_row3 := HBoxContainer.new()
	game_row3.add_theme_constant_override("separation", 12)
	tab_game.add_child(game_row3)
	var vol_box := HBoxContainer.new()
	vol_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_box.add_theme_constant_override("separation", 8)
	game_row3.add_child(vol_box)
	host.volume_value_label = ui.make_label("VOL: 50%", 18 if is_mob else 15, Color("dcecf7"))
	host.volume_value_label.custom_minimum_size.x = 110 if is_mob else 92
	host.volume_value_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.volume_value_label.add_theme_font_override("font", bold_font)
	vol_box.add_child(host.volume_value_label)
	host.volume_slider = HSlider.new()
	host.volume_slider.min_value = 0.0
	host.volume_slider.max_value = 100.0
	host.volume_slider.step = 5.0
	host.volume_slider.value = round(host.master_volume * 100.0)
	host.volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.volume_slider.custom_minimum_size.y = 36 if is_mob else 28
	host.volume_slider.focus_mode = Control.FOCUS_NONE
	host.volume_slider.value_changed.connect(host._on_volume_changed)
	vol_box.add_child(host.volume_slider)
	var mus_box := HBoxContainer.new()
	mus_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mus_box.add_theme_constant_override("separation", 8)
	game_row3.add_child(mus_box)
	host.music_volume_label = ui.make_label("MUSIC: 40%", 18 if is_mob else 15, Color("dcecf7"))
	host.music_volume_label.custom_minimum_size.x = 122 if is_mob else 102
	host.music_volume_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.music_volume_label.add_theme_font_override("font", bold_font)
	mus_box.add_child(host.music_volume_label)
	host.music_volume_slider = HSlider.new()
	host.music_volume_slider.min_value = 0.0
	host.music_volume_slider.max_value = 100.0
	host.music_volume_slider.step = 5.0
	host.music_volume_slider.value = round(host.music_volume * 100.0)
	host.music_volume_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.music_volume_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.music_volume_slider.custom_minimum_size.y = 36 if is_mob else 28
	host.music_volume_slider.focus_mode = Control.FOCUS_NONE
	host.music_volume_slider.value_changed.connect(host._on_music_volume_changed)
	mus_box.add_child(host.music_volume_slider)
	host.haptic_toggle_btn = Button.new()
	host.haptic_toggle_btn.custom_minimum_size = Vector2(168 if is_mob else 140, m_btn_h)
	host.haptic_toggle_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.haptic_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.haptic_toggle_btn.pressed.connect(host._toggle_haptic)
	game_row3.add_child(host.haptic_toggle_btn)

	# TAB 2 — DISPLAY & DEV (Time of Day, Dev Mode)
	var tab_disp := VBoxContainer.new()
	tab_disp.add_theme_constant_override("separation", 12)
	settings_stack.add_child(tab_disp)
	host.settings_tab_panels.append(tab_disp)
	host.time_of_day_btn = Button.new()
	host.time_of_day_btn.text = "TIME OF DAY: DAY"
	host.time_of_day_btn.custom_minimum_size.y = m_btn_h
	host.time_of_day_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.time_of_day_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.time_of_day_btn.pressed.connect(host._cycle_time_of_day)
	tab_disp.add_child(host.time_of_day_btn)

	var perf_row := HBoxContainer.new()
	perf_row.add_theme_constant_override("separation", 12)
	tab_disp.add_child(perf_row)
	host.fps_limit_btn = Button.new()
	host.fps_limit_btn.text = "FPS LIMIT: 60 FPS"
	host.fps_limit_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.fps_limit_btn.custom_minimum_size.y = m_btn_h
	host.fps_limit_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.fps_limit_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.fps_limit_btn.pressed.connect(host._toggle_fps_limit)
	perf_row.add_child(host.fps_limit_btn)
	host.graphics_quality_btn = Button.new()
	host.graphics_quality_btn.text = "GRAPHICS: HIGH"
	host.graphics_quality_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.graphics_quality_btn.custom_minimum_size.y = m_btn_h
	host.graphics_quality_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.graphics_quality_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.graphics_quality_btn.pressed.connect(host._toggle_graphics_quality)
	perf_row.add_child(host.graphics_quality_btn)

	var dev_report_row := HBoxContainer.new()
	dev_report_row.add_theme_constant_override("separation", 12)
	tab_disp.add_child(dev_report_row)
	host.dev_mode_btn = Button.new()
	host.dev_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.dev_mode_btn.custom_minimum_size.y = m_btn_h
	host.dev_mode_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.dev_mode_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.dev_mode_btn.pressed.connect(host._toggle_dev_mode)
	dev_report_row.add_child(host.dev_mode_btn)
	host.send_report_btn = Button.new()
	host.send_report_btn.text = "SEND REPORT"
	host.send_report_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.send_report_btn.custom_minimum_size.y = m_btn_h
	host.send_report_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.send_report_btn, "btn_cyan", "btn_cyan_hover", bold_font, m_btn_font)
	host.send_report_btn.pressed.connect(host._request_send_report)
	dev_report_row.add_child(host.send_report_btn)

	var hud_row1 := HBoxContainer.new()
	hud_row1.add_theme_constant_override("separation", 12)
	tab_disp.add_child(hud_row1)
	host.minimap_pos_btn = Button.new()
	host.minimap_pos_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.minimap_pos_btn.custom_minimum_size.y = m_btn_h
	host.minimap_pos_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.minimap_pos_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.minimap_pos_btn.pressed.connect(host._cycle_minimap_pos)
	hud_row1.add_child(host.minimap_pos_btn)
	host.hud_hand_btn = Button.new()
	host.hud_hand_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.hud_hand_btn.custom_minimum_size.y = m_btn_h
	host.hud_hand_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.hud_hand_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.hud_hand_btn.pressed.connect(host._toggle_left_handed_hud)
	hud_row1.add_child(host.hud_hand_btn)

	var hud_row2 := HBoxContainer.new()
	hud_row2.add_theme_constant_override("separation", 10)
	tab_disp.add_child(hud_row2)
	host.hud_scale_label = ui.make_label("HUD SIZE: 100%", 18 if is_mob else 15, Color("dcecf7"))
	host.hud_scale_label.custom_minimum_size.x = 152 if is_mob else 128
	host.hud_scale_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.hud_scale_label.add_theme_font_override("font", bold_font)
	hud_row2.add_child(host.hud_scale_label)
	host.hud_scale_slider = HSlider.new()
	host.hud_scale_slider.min_value = 75.0
	host.hud_scale_slider.max_value = 130.0
	host.hud_scale_slider.step = 5.0
	host.hud_scale_slider.value = round(host.hud_scale * 100.0)
	host.hud_scale_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.hud_scale_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.hud_scale_slider.focus_mode = Control.FOCUS_NONE
	host.hud_scale_slider.value_changed.connect(host._on_hud_scale_changed)
	hud_row2.add_child(host.hud_scale_slider)

	var hud_row3 := HBoxContainer.new()
	hud_row3.add_theme_constant_override("separation", 10)
	tab_disp.add_child(hud_row3)
	host.hud_opacity_label = ui.make_label("OPACITY: 92%", 18 if is_mob else 15, Color("dcecf7"))
	host.hud_opacity_label.custom_minimum_size.x = 152 if is_mob else 128
	host.hud_opacity_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.hud_opacity_label.add_theme_font_override("font", bold_font)
	hud_row3.add_child(host.hud_opacity_label)
	host.hud_opacity_slider = HSlider.new()
	host.hud_opacity_slider.min_value = 45.0
	host.hud_opacity_slider.max_value = 100.0
	host.hud_opacity_slider.step = 5.0
	host.hud_opacity_slider.value = round(host.hud_opacity * 100.0)
	host.hud_opacity_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.hud_opacity_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.hud_opacity_slider.focus_mode = Control.FOCUS_NONE
	host.hud_opacity_slider.value_changed.connect(host._on_hud_opacity_changed)
	hud_row3.add_child(host.hud_opacity_slider)
	var hud_edit_btn := Button.new()
	hud_edit_btn.text = "EDIT HUD"
	hud_edit_btn.custom_minimum_size = Vector2(124 if is_mob else 104, 44 if is_mob else 36)
	hud_edit_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(hud_edit_btn, "btn_cyan", "btn_cyan_hover", bold_font, 16 if is_mob else 13)
	hud_edit_btn.pressed.connect(host._open_hud_editor)
	hud_row3.add_child(hud_edit_btn)
	var hud_reset_btn := Button.new()
	hud_reset_btn.text = "RESET HUD"
	hud_reset_btn.custom_minimum_size = Vector2(130 if is_mob else 112, 44 if is_mob else 36)
	hud_reset_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(hud_reset_btn, "btn_steel", "btn_steel_hover", bold_font, 16 if is_mob else 13)
	hud_reset_btn.pressed.connect(host._reset_hud_layout)
	hud_row3.add_child(hud_reset_btn)
	var disp_hint: Label = ui.make_label("Unlock Dev Mode with code to access debug overlay & all experimental modes/tanks.", 18 if is_mob else 15, Color("9cb8c9"))
	disp_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	disp_hint.add_theme_font_override("font", body_font)
	tab_disp.add_child(disp_hint)

	host._select_settings_tab(0)

	var close_settings_btn := Button.new()
	close_settings_btn.text = "CLOSE"
	close_settings_btn.custom_minimum_size.y = 64 if is_mob else 56
	close_settings_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(close_settings_btn, "btn_green", "btn_green_hover", bold_font, 24 if is_mob else 20, Color.WHITE, 14.0, 14.0, 5.0)
	close_settings_btn.pressed.connect(host._close_settings_panel)
	settings_stack.add_child(close_settings_btn)
	host.settings_button.toggled.connect(func(enabled: bool) -> void:
		if enabled:
			host._close_hud_menu()
		host.settings_panel.visible = enabled
		host.settings_button.text = "CLOSE SETTINGS" if enabled else "SETTINGS"
		if enabled:
			host._select_settings_tab(0)
			host._clear_controls()
	)

	host.dev_unlock_modal = PanelContainer.new()
	host.dev_unlock_modal.set_anchors_preset(Control.PRESET_CENTER)
	host.dev_unlock_modal.offset_left = -210
	host.dev_unlock_modal.offset_right = 210
	host.dev_unlock_modal.offset_top = -118
	host.dev_unlock_modal.offset_bottom = 118
	host.dev_unlock_modal.z_index = 55
	host.dev_unlock_modal.visible = false
	var dev_m_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.09, 0.16, 0.98))
	dev_m_style.corner_radius_top_left = 16
	dev_m_style.corner_radius_top_right = 16
	dev_m_style.corner_radius_bottom_left = 16
	dev_m_style.corner_radius_bottom_right = 16
	dev_m_style.border_color = Color("52e5ff")
	dev_m_style.border_width_left = 2
	dev_m_style.border_width_top = 2
	dev_m_style.border_width_right = 2
	dev_m_style.border_width_bottom = 2
	dev_m_style.content_margin_left = 22
	dev_m_style.content_margin_right = 22
	dev_m_style.content_margin_top = 18
	dev_m_style.content_margin_bottom = 18
	host.dev_unlock_modal.add_theme_stylebox_override("panel", dev_m_style)
	screen.add_child(host.dev_unlock_modal)
	var dev_box := VBoxContainer.new()
	dev_box.add_theme_constant_override("separation", 10)
	host.dev_unlock_modal.add_child(dev_box)
	var dev_title: Label = ui.make_label("UNLOCK DEV MODE", 22, Color("ffcf70"))
	dev_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev_title.add_theme_font_override("font", bold_font)
	dev_box.add_child(dev_title)
	var dev_sub: Label = ui.make_label("Enter developer access code:", 14, Color("b9d3e3"))
	dev_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev_sub.add_theme_font_override("font", body_font)
	dev_box.add_child(dev_sub)
	host.dev_code_field = LineEdit.new()
	host.dev_code_field.placeholder_text = "ENTER CODE..."
	host.dev_code_field.alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.dev_code_field.custom_minimum_size.y = 44
	host.dev_code_field.add_theme_font_override("font", bold_font)
	host.dev_code_field.add_theme_font_size_override("font_size", 18)
	host.dev_code_field.text_submitted.connect(func(txt: String) -> void:
		host._submit_dev_code(txt)
	)
	dev_box.add_child(host.dev_code_field)
	host.dev_code_error_label = ui.make_label("", 13, Color("ff7b7b"))
	host.dev_code_error_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev_box.add_child(host.dev_code_error_label)
	var dev_btns := HBoxContainer.new()
	dev_btns.add_theme_constant_override("separation", 10)
	dev_box.add_child(dev_btns)
	var dev_cancel_btn := Button.new()
	dev_cancel_btn.text = "CANCEL"
	dev_cancel_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dev_cancel_btn.custom_minimum_size.y = 44
	dev_cancel_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(dev_cancel_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	dev_cancel_btn.pressed.connect(host._close_dev_unlock_modal)
	dev_btns.add_child(dev_cancel_btn)
	var dev_ok_btn := Button.new()
	dev_ok_btn.text = "UNLOCK"
	dev_ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dev_ok_btn.custom_minimum_size.y = 44
	dev_ok_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(dev_ok_btn, "btn_green", "btn_green_hover", bold_font, 15, Color.WHITE)
	dev_ok_btn.pressed.connect(func() -> void:
		host._submit_dev_code("")
	)
	dev_btns.add_child(dev_ok_btn)


static func build_hud_secondary_modals(host: Node, bold_font: Font, body_font: Font, end_style: StyleBoxFlat, hud_modal_scrim: ColorRect) -> void:
	var ui = host.HudBuilder
	# Leave Room confirmation modal
	host.leave_confirm_panel = PanelContainer.new()
	host.leave_confirm_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.leave_confirm_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.leave_confirm_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.leave_confirm_panel.offset_left = -240
	host.leave_confirm_panel.offset_right = 240
	host.leave_confirm_panel.offset_top = 0
	host.leave_confirm_panel.offset_bottom = 0
	host.leave_confirm_panel.custom_minimum_size = Vector2(480, 0)
	host.leave_confirm_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	host.leave_confirm_panel.add_theme_stylebox_override("panel", end_style.duplicate())
	host.leave_confirm_panel.visible = false
	host.hud_safe.add_child(host.leave_confirm_panel)
	var lc_stack := VBoxContainer.new()
	lc_stack.add_theme_constant_override("separation", 14)
	host.leave_confirm_panel.add_child(lc_stack)
	var lc_title: Label = ui.make_label("LEAVE ROOM?", 26, Color("ffcf70"))
	lc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lc_title.add_theme_font_override("font", bold_font)
	lc_stack.add_child(lc_title)
	var lc_body: Label = ui.make_label("Are you sure you want to leave the current room and return to the main menu?", 16, Color("dceaf5"))
	lc_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lc_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lc_body.add_theme_font_override("font", body_font)
	lc_stack.add_child(lc_body)
	var lc_row := HBoxContainer.new()
	lc_row.add_theme_constant_override("separation", 12)
	lc_stack.add_child(lc_row)
	var lc_stay_btn := Button.new()
	lc_stay_btn.text = "STAY"
	lc_stay_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lc_stay_btn.custom_minimum_size.y = 52
	lc_stay_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(lc_stay_btn, "btn_steel", "btn_steel_hover", bold_font, 17, Color("f0f8ff"), 14.0, 10.0, 4.0)
	lc_stay_btn.pressed.connect(host._cancel_leave_room)
	lc_row.add_child(lc_stay_btn)
	var lc_confirm_btn := Button.new()
	lc_confirm_btn.text = "LEAVE ROOM"
	lc_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lc_confirm_btn.custom_minimum_size.y = 52
	lc_confirm_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(lc_confirm_btn, "btn_amber", "btn_amber_hover", bold_font, 17, Color("fff6dc"), 14.0, 10.0, 4.0)
	lc_confirm_btn.pressed.connect(host._confirm_leave_room)
	lc_row.add_child(lc_confirm_btn)

	# Persistent Server Leaderboard overlay (Top 10 + player profile)
	host.leaderboard_panel = PanelContainer.new()
	host.leaderboard_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.leaderboard_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.leaderboard_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.leaderboard_panel.offset_left = -430
	host.leaderboard_panel.offset_right = 430
	host.leaderboard_panel.offset_top = 0
	host.leaderboard_panel.offset_bottom = 0
	host.leaderboard_panel.custom_minimum_size = Vector2(860, 0)
	host.leaderboard_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	host.leaderboard_panel.add_theme_stylebox_override("panel", end_style.duplicate())
	host.leaderboard_panel.visible = false
	host.hud_safe.add_child(host.leaderboard_panel)
	var sync_hud_modal_scrim := func() -> void:
		hud_modal_scrim.visible = (
			(is_instance_valid(host.end_panel) and host.end_panel.visible)
			or (is_instance_valid(host.lobby_panel) and host.lobby_panel.visible)
			or (is_instance_valid(host.leave_confirm_panel) and host.leave_confirm_panel.visible)
			or (is_instance_valid(host.leaderboard_panel) and host.leaderboard_panel.visible)
		)
		if host.has_method("_sync_stick_input_lock"):
			host.call("_sync_stick_input_lock")
	for hm in [host.end_panel, host.lobby_panel, host.leave_confirm_panel, host.leaderboard_panel]:
		if is_instance_valid(hm):
			hm.visibility_changed.connect(sync_hud_modal_scrim)
	var lb_stack := VBoxContainer.new()
	lb_stack.add_theme_constant_override("separation", 8)
	host.leaderboard_panel.add_child(lb_stack)
	var lb_title: Label = ui.make_label("LABUDOVO BRDO LEADERBOARD", 30, Color("ffcf70"))
	lb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_title.add_theme_font_override("font", bold_font)
	lb_stack.add_child(lb_title)
	var lb_sub: Label = ui.make_label("TOP 10 COMMANDERS  •  SET A PLAYER NAME TO RANK", 15, Color("a9cae0"))
	lb_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_sub.add_theme_font_override("font", body_font)
	lb_stack.add_child(lb_sub)
	var lb_head := HBoxContainer.new()
	lb_head.add_theme_constant_override("separation", 8)
	lb_stack.add_child(lb_head)
	lb_head.add_child(ui._make_col_label("#", 12, Color("8aa6b8"), 28.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(ui._make_col_label("PLAYER", 12, Color("8aa6b8"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
	lb_head.add_child(ui._make_col_label("RANK", 12, Color("8aa6b8"), 96.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(ui._make_col_label("W", 12, Color("6ef0a8"), 44.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(ui._make_col_label("K / D", 12, Color("ffe08a"), 68.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(ui._make_col_label("BEST", 12, Color("ff9a62"), 54.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(ui._make_col_label("DMG", 12, Color("ffae5c"), 72.0, HORIZONTAL_ALIGNMENT_RIGHT))
	host.leaderboard_rows.clear()
	for lbi in range(10):
		var lr_panel := PanelContainer.new()
		lr_panel.visible = false
		var lr_style: StyleBoxFlat = ui._make_scoreboard_row_style(Color(0.07, 0.13, 0.20, 0.90), Color("ffd166"))
		lr_panel.add_theme_stylebox_override("panel", lr_style)
		lb_stack.add_child(lr_panel)
		var lr_hbox := HBoxContainer.new()
		lr_hbox.add_theme_constant_override("separation", 8)
		lr_panel.add_child(lr_hbox)
		var lr_pos: Label = ui._make_col_label("%d" % (lbi + 1), 14, Color("ffd166"), 28.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_name: Label = ui._make_col_label("-", 14, Color("f3f7fa"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		var lr_rank: Label = ui._make_col_label("RECRUIT", 12, Color("9eb4c4"), 96.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_wins: Label = ui._make_col_label("0", 14, Color("6ef0a8"), 44.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_kd: Label = ui._make_col_label("0 / 0", 14, Color("ffe08a"), 68.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_streak: Label = ui._make_col_label("0x", 14, Color("ff9a62"), 54.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_dmg: Label = ui._make_col_label("0", 14, Color("ffae5c"), 72.0, HORIZONTAL_ALIGNMENT_RIGHT)
		lr_hbox.add_child(lr_pos)
		lr_hbox.add_child(lr_name)
		lr_hbox.add_child(lr_rank)
		lr_hbox.add_child(lr_wins)
		lr_hbox.add_child(lr_kd)
		lr_hbox.add_child(lr_streak)
		lr_hbox.add_child(lr_dmg)
		host.leaderboard_rows.append({
			"panel": lr_panel, "style": lr_style, "pos": lr_pos, "name": lr_name,
			"rank": lr_rank, "wins": lr_wins, "kd": lr_kd, "streak": lr_streak, "dmg": lr_dmg
		})
	host.leaderboard_empty_label = ui.make_label("No ranked matches recorded yet. Finish a match with a nickname!", 14, Color("9ab1bf"))
	host.leaderboard_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_stack.add_child(host.leaderboard_empty_label)
	host.leaderboard_profile_label = ui.make_label("Loading career profile...", 13, Color("9fc1d6"))
	host.leaderboard_profile_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_stack.add_child(host.leaderboard_profile_label)
	var lb_btns := HBoxContainer.new()
	lb_btns.add_theme_constant_override("separation", 10)
	lb_stack.add_child(lb_btns)
	var lb_refresh := Button.new()
	lb_refresh.text = "REFRESH"
	lb_refresh.custom_minimum_size = Vector2(168, 52)
	lb_refresh.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(lb_refresh, "btn_cyan", "btn_cyan_hover", bold_font, 18, Color("f0fcff"))
	lb_refresh.pressed.connect(func() -> void:
		if host.connected:
			host.request_leaderboard.rpc_id(1)
	)
	lb_btns.add_child(lb_refresh)
	var lb_close := Button.new()
	lb_close.text = "CLOSE"
	lb_close.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_close.custom_minimum_size.y = 52
	lb_close.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(lb_close, "btn_steel", "btn_steel_hover", bold_font, 18)
	lb_close.pressed.connect(host._close_leaderboard)
	lb_btns.add_child(lb_close)
	host.hud_safe.move_child(host.scoreboard_overlay, host.hud_safe.get_child_count() - 2)


static func build_screen_info_modals(host: Node, screen: Control, bold_font: Font, body_font: Font, is_mob: bool, m_title_sz: int, m_btn_h: int, m_btn_font: int) -> void:
	var ui = host.HudBuilder
	# How-to-Play / Onboarding Guide (Tabbed giant-text sheet on Mobile, 3-column layout on PC)
	var htp_w: float = 1020.0 if is_mob else 980.0
	host.how_to_play_panel = PanelContainer.new()
	host.how_to_play_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.how_to_play_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.how_to_play_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.how_to_play_panel.offset_left = -htp_w * 0.5
	host.how_to_play_panel.offset_right = htp_w * 0.5
	host.how_to_play_panel.offset_top = 0
	host.how_to_play_panel.offset_bottom = 0
	host.how_to_play_panel.custom_minimum_size = Vector2(htp_w, 0)
	host.how_to_play_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var htp_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.10, 0.16, 0.985))
	htp_style.corner_radius_top_left = 18
	htp_style.corner_radius_top_right = 18
	htp_style.corner_radius_bottom_left = 18
	htp_style.corner_radius_bottom_right = 18
	htp_style.border_width_left = 2
	htp_style.border_width_top = 2
	htp_style.border_width_right = 2
	htp_style.border_width_bottom = 2
	htp_style.border_color = Color(0.43, 0.94, 0.66, 0.58)
	htp_style.content_margin_left = 26
	htp_style.content_margin_right = 26
	htp_style.content_margin_top = 20
	htp_style.content_margin_bottom = 20
	host.how_to_play_panel.add_theme_stylebox_override("panel", htp_style)
	host.how_to_play_panel.visible = false
	screen.add_child(host.how_to_play_panel)
	var htp_stack := VBoxContainer.new()
	htp_stack.add_theme_constant_override("separation", 14)
	host.how_to_play_panel.add_child(htp_stack)
	var htp_title: Label = ui.make_label("HOW TO PLAY — LBTANKS", m_title_sz, Color("ffcf70"))
	htp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	htp_title.add_theme_font_override("font", bold_font)
	htp_stack.add_child(htp_title)
	var htp_sections: Array = [
		[
			"CONTROLS",
			"• Mobile: Left stick moves, right stick aims & fires, drag screen to look.\n\n"
			+ "• PC: W/S drive, A/D turn, Mouse aims, Click/Space fires.\n\n"
			+ "• DASH (Shift), CHAT (1–5), Scoreboard (TAB / tap top bar).",
			Color("52e5ff"),
		],
		[
			"TANK CLASSES",
			ui._build_tank_classes_htp_text(host.TankClasses),
			Color("ffbe3b"),
		],
		[
			"ARENA TACTICS",
			"• Grab glowing Buff Bubbles (Shield, Overdrive, Power, Repair) — avoid Nerfs!\n\n"
			+ "• Shoot red explosive barrels near enemies for huge splash.\n\n"
			+ "• Switch between FFA, TDM & Capture in Menu or Lobby.",
			Color("42e88a"),
		],
	]
	if is_mob:
		var htp_tab_row := HBoxContainer.new()
		htp_tab_row.add_theme_constant_override("separation", 12)
		htp_stack.add_child(htp_tab_row)
		var htp_tab_btns: Array[Button] = []
		var htp_cards: Array[Control] = []
		for si in range(htp_sections.size()):
			var sec: Array = htp_sections[si]
			var tb := Button.new()
			tb.text = str(sec[0])
			tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tb.custom_minimum_size.y = 58
			tb.focus_mode = Control.FOCUS_NONE
			tb.add_theme_font_override("font", bold_font)
			tb.add_theme_font_size_override("font_size", 21)
			ui._wire_btn_feel(tb, 1.02)
			htp_tab_row.add_child(tb)
			htp_tab_btns.append(tb)
			var card: PanelContainer = ui._make_htp_card(str(sec[0]), str(sec[1]), sec[2], bold_font, body_font)
			card.custom_minimum_size = Vector2(0, 260)
			for ch in card.get_child(0).get_children():
				if ch is Label:
					var lbl := ch as Label
					if lbl.text == str(sec[0]):
						lbl.add_theme_font_size_override("font_size", 26)
					else:
						lbl.add_theme_font_size_override("font_size", 22)
						lbl.add_theme_constant_override("line_spacing", 8)
			card.visible = (si == 0)
			htp_stack.add_child(card)
			htp_cards.append(card)
		var select_htp_tab := func(idx: int) -> void:
			for i in range(htp_cards.size()):
				htp_cards[i].visible = (i == idx)
				var sel: bool = (i == idx)
				ui._apply_slice_btn_styles(htp_tab_btns[i], "btn_amber" if sel else "btn_steel", "btn_amber_hover" if sel else "btn_steel_hover", 12.0, 10.0, 4.0)
				htp_tab_btns[i].add_theme_color_override("font_color", Color("fff6dc") if sel else Color("cde2f2"))
		for si in range(htp_tab_btns.size()):
			var cap_i: int = si
			htp_tab_btns[si].pressed.connect(func() -> void:
				select_htp_tab.call(cap_i)
				host._play_sound("ui_click", 0.02)
			)
		select_htp_tab.call(0)
	else:
		var htp_cols := HBoxContainer.new()
		htp_cols.add_theme_constant_override("separation", 14)
		htp_cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		htp_stack.add_child(htp_cols)
		for sec in htp_sections:
			htp_cols.add_child(ui._make_htp_card(str(sec[0]), str(sec[1]), sec[2], bold_font, body_font))
	var htp_btn_row := HBoxContainer.new()
	htp_btn_row.add_theme_constant_override("separation", 12)
	htp_stack.add_child(htp_btn_row)
	var htp_stats_btn := Button.new()
	htp_stats_btn.text = "COMPARE TANK STATS"
	htp_stats_btn.custom_minimum_size = Vector2(280 if is_mob else 230, 64 if is_mob else 56)
	htp_stats_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(htp_stats_btn, "btn_cyan", "btn_cyan_hover", bold_font, 21 if is_mob else 18, Color("f0fcff"), 16.0, 14.0, 6.0)
	htp_stats_btn.pressed.connect(func() -> void:
		host._close_how_to_play()
		host._open_tank_stats()
	)
	htp_btn_row.add_child(htp_stats_btn)
	var htp_ok := Button.new()
	htp_ok.text = "GOT IT — LET'S PLAY!"
	htp_ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htp_ok.custom_minimum_size.y = 64 if is_mob else 56
	htp_ok.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(htp_ok, "btn_green", "btn_green_hover", bold_font, 24 if is_mob else 21, Color.WHITE, 16.0, 14.0, 6.0)
	htp_ok.pressed.connect(host._close_how_to_play)
	htp_btn_row.add_child(htp_ok)

	# Detailed Tank Classes Comparison Modal (100% data-driven from TankClasses.DEFINITIONS)
	var ts_w: float = 1080.0 if is_mob else 980.0
	host.tank_stats_panel = PanelContainer.new()
	host.tank_stats_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.tank_stats_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.tank_stats_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.tank_stats_panel.offset_left = -ts_w * 0.5
	host.tank_stats_panel.offset_right = ts_w * 0.5
	host.tank_stats_panel.offset_top = 0
	host.tank_stats_panel.offset_bottom = 0
	host.tank_stats_panel.custom_minimum_size = Vector2(ts_w, 0)
	host.tank_stats_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var ts_style: StyleBoxFlat = ui.panel_style(Color(0.045, 0.088, 0.148, 0.985))
	ts_style.corner_radius_top_left = 18
	ts_style.corner_radius_top_right = 18
	ts_style.corner_radius_bottom_left = 18
	ts_style.corner_radius_bottom_right = 18
	ts_style.border_width_left = 2
	ts_style.border_width_top = 2
	ts_style.border_width_right = 2
	ts_style.border_width_bottom = 2
	ts_style.border_color = Color("5cc8ff")
	ts_style.content_margin_left = 22
	ts_style.content_margin_right = 22
	ts_style.content_margin_top = 16
	ts_style.content_margin_bottom = 18
	host.tank_stats_panel.add_theme_stylebox_override("panel", ts_style)
	host.tank_stats_panel.visible = false
	screen.add_child(host.tank_stats_panel)
	var ts_stack := VBoxContainer.new()
	ts_stack.add_theme_constant_override("separation", 12)
	host.tank_stats_panel.add_child(ts_stack)
	var ts_hdr := HBoxContainer.new()
	ts_hdr.add_theme_constant_override("separation", 12)
	ts_stack.add_child(ts_hdr)
	var ts_title: Label = ui.make_label("TANK CLASSES — DETAILED STATS", 30 if is_mob else 25, Color("ffd86b"))
	ts_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ts_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ts_title.add_theme_font_override("font", bold_font)
	ts_hdr.add_child(ts_title)
	var ts_close := Button.new()
	ts_close.text = "CLOSE"
	ts_close.custom_minimum_size = Vector2(146 if is_mob else 120, 48 if is_mob else 40)
	ts_close.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(ts_close, "btn_steel", "btn_steel_hover", bold_font, 19 if is_mob else 15)
	ts_close.pressed.connect(host._close_tank_stats)
	ts_hdr.add_child(ts_close)
	var ts_tab_row := HBoxContainer.new()
	ts_tab_row.add_theme_constant_override("separation", 10)
	ts_stack.add_child(ts_tab_row)
	var ts_tab_names: Array[String] = [
		"CORE  (MED • SCT • HVY)",
		"ASSAULT  (SNP • BRW • RIC)",
		"SPECIAL  (ART • SAP • ENG)",
	]
	var ts_tab_btns: Array[Button] = []
	var ts_pages: Array[HBoxContainer] = []
	host.tank_stats_select_btns.clear()
	host.tank_stats_cards.clear()
	for pg in range(3):
		var tb := Button.new()
		tb.text = ts_tab_names[pg]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size.y = 46 if is_mob else 38
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_override("font", bold_font)
		tb.add_theme_font_size_override("font_size", 17 if is_mob else 14)
		ui._wire_btn_feel(tb, 1.02)
		ts_tab_row.add_child(tb)
		ts_tab_btns.append(tb)
		var page_cols := HBoxContainer.new()
		page_cols.add_theme_constant_override("separation", 14)
		page_cols.visible = (pg == 0)
		ts_stack.add_child(page_cols)
		ts_pages.append(page_cols)
	for ci in range(host.TankClasses.CLASS_COUNT):
		var pg_idx: int = clampi(int(ci / 3), 0, ts_pages.size() - 1)
		var d: Dictionary = host.TankClasses.get_def(ci)
		var accent: Color = d.get("accent", Color("ffd166"))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cst := StyleBoxFlat.new()
		cst.bg_color = Color(0.06, 0.115, 0.19, 0.96)
		cst.corner_radius_top_left = 14
		cst.corner_radius_top_right = 14
		cst.corner_radius_bottom_left = 14
		cst.corner_radius_bottom_right = 14
		cst.border_width_left = 2
		cst.border_width_top = 4
		cst.border_width_right = 2
		cst.border_width_bottom = 2
		cst.border_color = Color(accent.r, accent.g, accent.b, 0.55)
		cst.content_margin_left = 14
		cst.content_margin_right = 14
		cst.content_margin_top = 10
		cst.content_margin_bottom = 10
		card.add_theme_stylebox_override("panel", cst)
		ts_pages[pg_idx].add_child(card)
		host.tank_stats_cards.append(card)
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 6)
		card.add_child(cvb)
		var head_row := HBoxContainer.new()
		head_row.add_theme_constant_override("separation", 10)
		cvb.add_child(head_row)
		var ico := TextureRect.new()
		ico.texture = load(host.TankClasses.class_thumb(ci)) as Texture2D
		ico.custom_minimum_size = Vector2(64, 44) if is_mob else Vector2(56, 38)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head_row.add_child(ico)
		var name_col := VBoxContainer.new()
		name_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		name_col.add_theme_constant_override("separation", 0)
		head_row.add_child(name_col)
		var n_lbl: Label = ui.make_label(str(d["name"]), 23 if is_mob else 19, accent)
		n_lbl.add_theme_font_override("font", bold_font)
		name_col.add_child(n_lbl)
		var r_lbl: Label = ui.make_label(host.TankClasses.class_role(ci), 12 if is_mob else 11, Color("b4cfe3"))
		r_lbl.add_theme_font_override("font", body_font)
		name_col.add_child(r_lbl)
		var hp_v: int = int(d["max_hp"])
		var dmg_v: int = int(d["shell_dmg"])
		var pwr_v: int = int(d["power_dmg"])
		var pel_v: int = int(d.get("pellets", 1))
		var tot_dmg: int = dmg_v * pel_v
		var tot_pwr: int = pwr_v * pel_v
		var cd_v: float = float(d["fire_cd"])
		var dps_v: int = int(round(float(tot_dmg) / maxf(cd_v, 0.01)))
		var spd_v: float = float(d["move_speed"])
		var sh_spd: float = float(d["shell_speed"])
		var sh_rng: float = host.TankClasses.shell_range(ci)
		var dash_v: float = float(d["dash_cd"])
		var splash_v: float = float(d.get("splash_radius", 0.0))
		var hbox_v: float = float(d.get("hitbox_radius", 1.03))
		var t_turn_v: float = float(d.get("turret_turn_speed", 0.0))
		var dmg_str: String = ("%dx%d = %d (PWR %d)" % [pel_v, dmg_v, tot_dmg, tot_pwr]) if pel_v > 1 else ("%d  (PWR %d)" % [dmg_v, pwr_v])
		cvb.add_child(ui._make_stat_bar_row("HEALTH", "%d HP" % hp_v, float(hp_v) / 135.0, Color("42e88a"), bold_font, body_font, is_mob))
		cvb.add_child(ui._make_stat_bar_row("VOLLEY DAMAGE", dmg_str, float(tot_dmg) / 56.0, Color("ff8c5a"), bold_font, body_font, is_mob))
		cvb.add_child(ui._make_stat_bar_row("FIRE RATE / DPS", "%.2fs  •  %d DPS" % [cd_v, dps_v], float(dps_v) / 62.0, Color("ffd166"), bold_font, body_font, is_mob))
		cvb.add_child(ui._make_stat_bar_row("MOVE SPEED", "%.1f m/s" % spd_v, spd_v / 10.2, Color("52e5ff"), bold_font, body_font, is_mob))
		cvb.add_child(ui._make_stat_bar_row("RANGE / SHELL", "%.1fm  •  %.1f m/s" % [sh_rng, sh_spd], sh_rng / 56.0, Color("7cc6ff"), bold_font, body_font, is_mob))
		cvb.add_child(ui._make_stat_bar_row("DASH COOLDOWN", "%.1fs" % dash_v, (8.2 - dash_v) / 5.5, Color("b794ff"), bold_font, body_font, is_mob))
		var trait_parts: Array[String] = []
		if splash_v > 0.0:
			trait_parts.append("Splash: %.1fm AoE" % splash_v)
		elif int(d.get("max_bounces", 0)) > 0:
			trait_parts.append("Bounces 1x (+%d DMG)" % int(d.get("bounce_bonus_dmg", 0)))
		elif str(d.get("dash_special", "")) == "mine":
			trait_parts.append("Dash: Proximity Mine (45 AoE)")
		elif str(d.get("dash_special", "")) == "heal":
			trait_parts.append("Dash: +14 HP Heal Pulse")
		elif pel_v == 3:
			trait_parts.append("Short-range ±8° flak")
		elif pel_v == 2:
			trait_parts.append("Dual parallel barrels")
		else:
			trait_parts.append("Direct hit")
		trait_parts.append("Turret: %.1f rad/s" % t_turn_v if t_turn_v > 0.0 else "Instant aim")
		trait_parts.append("Hitbox %.2fm" % hbox_v)
		var trait_lbl: Label = ui.make_label(" • ".join(trait_parts), 12 if is_mob else 11, Color("c4dceb"))
		trait_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		trait_lbl.add_theme_font_override("font", body_font)
		cvb.add_child(trait_lbl)
		var btn_spacer := Control.new()
		btn_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
		btn_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cvb.add_child(btn_spacer)
		var sel_btn := Button.new()
		sel_btn.text = "SELECT %s" % str(d["name"])
		sel_btn.custom_minimum_size.y = 44 if is_mob else 38
		sel_btn.focus_mode = Control.FOCUS_NONE
		ui._style_ui_btn(sel_btn, "btn_steel", "btn_steel_hover", bold_font, 17 if is_mob else 14)
		sel_btn.pressed.connect(host._select_tank_class.bind(ci))
		cvb.add_child(sel_btn)
		host.tank_stats_select_btns.append(sel_btn)
	var select_ts_tab := func(pg: int) -> void:
		var clamped_pg: int = clampi(pg, 0, ts_pages.size() - 1)
		for i in range(ts_pages.size()):
			var sel: bool = (i == clamped_pg)
			ts_pages[i].visible = sel
			ui._apply_slice_btn_styles(ts_tab_btns[i], "btn_amber" if sel else "btn_steel", "btn_amber_hover" if sel else "btn_steel_hover", 12.0, 10.0, 4.0)
			ts_tab_btns[i].add_theme_color_override("font_color", Color("fff6dc") if sel else Color("cde2f2"))
	for pg in range(ts_tab_btns.size()):
		var cap_pg: int = pg
		ts_tab_btns[pg].pressed.connect(func() -> void:
			select_ts_tab.call(cap_pg)
			host._play_sound("ui_click", 0.02)
		)
	host.tank_stats_panel.set_meta("select_tab", select_ts_tab)
	select_ts_tab.call(0)
	host._refresh_tank_stats_ui()

	# Version Mismatch / Update Required Modal
	var upd_w: float = 780.0 if is_mob else 640.0
	host.update_modal = PanelContainer.new()
	host.update_modal.set_anchors_preset(Control.PRESET_CENTER)
	host.update_modal.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.update_modal.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.update_modal.offset_left = -upd_w * 0.5
	host.update_modal.offset_right = upd_w * 0.5
	host.update_modal.offset_top = 0
	host.update_modal.offset_bottom = 0
	host.update_modal.custom_minimum_size = Vector2(upd_w, 0)
	host.update_modal.mouse_filter = Control.MOUSE_FILTER_STOP
	var upd_style: StyleBoxFlat = ui.panel_style(Color(0.16, 0.05, 0.07, 0.98))
	upd_style.corner_radius_top_left = 18
	upd_style.corner_radius_top_right = 18
	upd_style.corner_radius_bottom_left = 18
	upd_style.corner_radius_bottom_right = 18
	upd_style.border_width_left = 2
	upd_style.border_width_top = 2
	upd_style.border_width_right = 2
	upd_style.border_width_bottom = 2
	upd_style.border_color = Color("ff738a")
	upd_style.content_margin_left = 26
	upd_style.content_margin_right = 26
	upd_style.content_margin_top = 20
	upd_style.content_margin_bottom = 20
	host.update_modal.add_theme_stylebox_override("panel", upd_style)
	host.update_modal.visible = false
	screen.add_child(host.update_modal)
	var upd_stack := VBoxContainer.new()
	upd_stack.add_theme_constant_override("separation", 14)
	host.update_modal.add_child(upd_stack)
	host.update_modal_title = ui.make_label("UPDATE AVAILABLE", 34 if is_mob else 28, Color("ffd859"))
	host.update_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.update_modal_title.add_theme_font_override("font", bold_font)
	upd_stack.add_child(host.update_modal_title)
	host.update_modal_body = ui.make_label("", 22 if is_mob else 17, Color("f3e5e7"))
	host.update_modal_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.update_modal_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.update_modal_body.add_theme_font_override("font", body_font)
	upd_stack.add_child(host.update_modal_body)
	host.update_progress_bar = ProgressBar.new()
	host.update_progress_bar.min_value = 0.0
	host.update_progress_bar.max_value = 100.0
	host.update_progress_bar.value = 0.0
	host.update_progress_bar.show_percentage = true
	host.update_progress_bar.custom_minimum_size.y = 32 if is_mob else 24
	host.update_progress_bar.visible = false
	upd_stack.add_child(host.update_progress_bar)
	host.update_status_label = ui.make_label("", 18 if is_mob else 14, Color("a9cae0"))
	host.update_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.update_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.update_status_label.add_theme_font_override("font", body_font)
	host.update_status_label.visible = false
	upd_stack.add_child(host.update_status_label)
	var upd_btn_row := HBoxContainer.new()
	upd_btn_row.add_theme_constant_override("separation", 12)
	upd_stack.add_child(upd_btn_row)
	host.update_download_btn = Button.new()
	host.update_download_btn.text = "DOWNLOAD & UPDATE"
	host.update_download_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.update_download_btn.custom_minimum_size.y = m_btn_h
	host.update_download_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.update_download_btn, "btn_green", "btn_green_hover", bold_font, m_btn_font, Color.WHITE)
	host.update_download_btn.pressed.connect(host._start_update_download)
	upd_btn_row.add_child(host.update_download_btn)
	host.update_close_btn = Button.new()
	host.update_close_btn.text = "LATER"
	host.update_close_btn.custom_minimum_size = Vector2(150 if is_mob else 120, m_btn_h)
	host.update_close_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.update_close_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font, Color("e6f2fa"))
	host.update_close_btn.pressed.connect(host._close_update_modal)
	upd_btn_row.add_child(host.update_close_btn)

	# Dimmed full-screen backdrop scrim automatically shown behind active screen modals & mobile sheets
	var modal_scrim := ColorRect.new()
	modal_scrim.name = "ModalBackdropScrim"
	modal_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	modal_scrim.color = Color(0.015, 0.03, 0.06, 0.78)
	modal_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	modal_scrim.visible = false
	screen.add_child(modal_scrim)
	host.TutorialController.build_ui(host, screen, bold_font, body_font, is_mob)

	# Keep scrim strictly above menu/hud and strictly below centered modals (drawers stay live without scrim)
	if is_instance_valid(host.mobile_code_sheet):
		screen.move_child(host.mobile_code_sheet, screen.get_child_count() - 1)
	screen.move_child(host.rooms_panel, screen.get_child_count() - 1)
	screen.move_child(host.settings_panel, screen.get_child_count() - 1)
	screen.move_child(host.how_to_play_panel, screen.get_child_count() - 1)
	screen.move_child(host.tank_stats_panel, screen.get_child_count() - 1)
	screen.move_child(host.update_modal, screen.get_child_count() - 1)
	if is_instance_valid(host.tutorial_offer_panel):
		screen.move_child(host.tutorial_offer_panel, screen.get_child_count() - 1)
	var sync_modal_scrim := func() -> void:
		var any_open: bool = (
			(is_instance_valid(host.mobile_code_sheet) and host.mobile_code_sheet.visible)
			or (is_instance_valid(host.rooms_panel) and host.rooms_panel.visible)
			or (is_instance_valid(host.settings_panel) and host.settings_panel.visible)
			or (is_instance_valid(host.how_to_play_panel) and host.how_to_play_panel.visible)
			or (is_instance_valid(host.tank_stats_panel) and host.tank_stats_panel.visible)
			or (is_instance_valid(host.update_modal) and host.update_modal.visible)
			or (is_instance_valid(host.tutorial_offer_panel) and host.tutorial_offer_panel.visible)
		)
		modal_scrim.visible = any_open
	var modal_nodes: Array[Control] = [
		host.rooms_panel, host.settings_panel, host.how_to_play_panel, host.tank_stats_panel, host.update_modal
	]
	if is_instance_valid(host.tutorial_offer_panel):
		modal_nodes.append(host.tutorial_offer_panel)
	if is_instance_valid(host.mobile_code_sheet):
		modal_nodes.append(host.mobile_code_sheet)
	for mn in modal_nodes:
		var cap_mn: Control = mn
		cap_mn.visibility_changed.connect(func() -> void:
			sync_modal_scrim.call()
			if cap_mn.visible:
				ui._animate_modal_in(cap_mn)
		)
	modal_scrim.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			modal_scrim.accept_event()
			if is_instance_valid(host.tutorial_offer_panel) and host.tutorial_offer_panel.visible:
				host._skip_tutorial()
			elif host.tank_stats_panel.visible:
				host._close_tank_stats()
			elif host.how_to_play_panel.visible:
				host._close_how_to_play()
			elif host.rooms_panel.visible:
				host._close_rooms_browser()
			elif host.settings_panel.visible:
				host._close_settings_panel()
			elif host.update_modal.visible:
				host._close_update_modal()
			elif is_instance_valid(host.mobile_code_sheet) and host.mobile_code_sheet.visible:
				host.mobile_code_sheet.visible = false
	)


static func build_reconnect_and_loading_overlays(host: Node, screen: Control, bold_font: Font, body_font: Font, end_style: StyleBoxFlat) -> void:
	var ui = host.HudBuilder
	# Auto-Reconnect overlay (renders above both Main Menu and HUD)
	host.reconnect_overlay = ColorRect.new()
	host.reconnect_overlay.name = "ReconnectOverlay"
	host.reconnect_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.reconnect_overlay.color = Color(0.02, 0.05, 0.09, 0.78)
	host.reconnect_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.reconnect_overlay.z_index = 60
	host.reconnect_overlay.visible = false
	screen.add_child(host.reconnect_overlay)
	var rc_panel := PanelContainer.new()
	rc_panel.set_anchors_preset(Control.PRESET_CENTER)
	rc_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rc_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	rc_panel.offset_left = -230
	rc_panel.offset_right = 230
	rc_panel.custom_minimum_size = Vector2(460, 0)
	rc_panel.add_theme_stylebox_override("panel", end_style.duplicate())
	host.reconnect_overlay.add_child(rc_panel)
	var rc_stack := VBoxContainer.new()
	rc_stack.add_theme_constant_override("separation", 14)
	rc_panel.add_child(rc_stack)
	var rc_title: Label = ui.make_label("RECONNECTING...", 28, Color("ffd859"))
	rc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rc_title.add_theme_font_override("font", bold_font)
	rc_stack.add_child(rc_title)
	host.reconnect_status_label = ui.make_label("Returning to your match...", 17, Color("dceaf5"))
	host.reconnect_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.reconnect_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.reconnect_status_label.add_theme_font_override("font", body_font)
	rc_stack.add_child(host.reconnect_status_label)
	var rc_cancel_btn := Button.new()
	rc_cancel_btn.text = "CANCEL & MAIN MENU"
	rc_cancel_btn.custom_minimum_size.y = 52
	rc_cancel_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(rc_cancel_btn, "btn_steel", "btn_steel_hover", bold_font, 17, Color("ffb3b3"), 14.0, 10.0, 4.0)
	rc_cancel_btn.pressed.connect(host._cancel_auto_reconnect)
	rc_stack.add_child(rc_cancel_btn)

	# Cold-start Reconnect Prompt (asks user before auto-rejoining on Main Menu)
	host.reconnect_prompt_overlay = ColorRect.new()
	host.reconnect_prompt_overlay.name = "ReconnectPromptOverlay"
	host.reconnect_prompt_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.reconnect_prompt_overlay.color = Color(0.02, 0.05, 0.09, 0.78)
	host.reconnect_prompt_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.reconnect_prompt_overlay.z_index = 60
	host.reconnect_prompt_overlay.visible = false
	screen.add_child(host.reconnect_prompt_overlay)
	var rp_panel := PanelContainer.new()
	rp_panel.set_anchors_preset(Control.PRESET_CENTER)
	rp_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	rp_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	rp_panel.offset_left = -240
	rp_panel.offset_right = 240
	rp_panel.custom_minimum_size = Vector2(480, 0)
	rp_panel.add_theme_stylebox_override("panel", end_style.duplicate())
	host.reconnect_prompt_overlay.add_child(rp_panel)
	var rp_stack := VBoxContainer.new()
	rp_stack.add_theme_constant_override("separation", 14)
	rp_panel.add_child(rp_stack)
	var rp_title: Label = ui.make_label("RECONNECT TO MATCH?", 26, Color("ffd859"))
	rp_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rp_title.add_theme_font_override("font", bold_font)
	rp_stack.add_child(rp_title)
	host.reconnect_prompt_label = ui.make_label("Return to your active room?", 17, Color("dceaf5"))
	host.reconnect_prompt_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.reconnect_prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.reconnect_prompt_label.add_theme_font_override("font", body_font)
	rp_stack.add_child(host.reconnect_prompt_label)
	var rp_btns := HBoxContainer.new()
	rp_btns.add_theme_constant_override("separation", 12)
	rp_stack.add_child(rp_btns)
	var rp_no_btn := Button.new()
	rp_no_btn.text = "NO"
	rp_no_btn.custom_minimum_size = Vector2(140, 52)
	rp_no_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp_no_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(rp_no_btn, "btn_steel", "btn_steel_hover", bold_font, 17, Color("ffb3b3"), 14.0, 10.0, 4.0)
	rp_no_btn.pressed.connect(host._dismiss_reconnect_prompt)
	rp_btns.add_child(rp_no_btn)
	var rp_yes_btn := Button.new()
	rp_yes_btn.text = "RECONNECT"
	rp_yes_btn.custom_minimum_size = Vector2(200, 52)
	rp_yes_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rp_yes_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(rp_yes_btn, "btn_green", "btn_green_hover", bold_font, 17, Color("f2fff6"), 14.0, 10.0, 4.0)
	rp_yes_btn.pressed.connect(host._accept_reconnect_prompt)
	rp_btns.add_child(rp_yes_btn)

	# Fullscreen startup loading screen (seamless continuation of boot_splash)
	host.loading_overlay = Control.new()
	host.loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.loading_overlay.visible = false
	screen.add_child(host.loading_overlay)
	var load_bg := ColorRect.new()
	load_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	load_bg.color = Color(0.05, 0.09, 0.15, 1.0)
	load_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.loading_overlay.add_child(load_bg)
	var load_art := TextureRect.new()
	load_art.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	load_art.texture = load("res://assets/lb_splash.png") as Texture2D
	load_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	load_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	load_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.loading_overlay.add_child(load_art)
	var load_scrim := ColorRect.new()
	load_scrim.anchor_left = 0.0
	load_scrim.anchor_right = 1.0
	load_scrim.anchor_top = 0.85
	load_scrim.anchor_bottom = 1.0
	load_scrim.color = Color(0.03, 0.05, 0.09, 0.72)
	load_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.loading_overlay.add_child(load_scrim)
	var load_box := VBoxContainer.new()
	load_box.anchor_left = 0.5
	load_box.anchor_right = 0.5
	load_box.anchor_top = 0.88
	load_box.anchor_bottom = 0.98
	load_box.offset_left = -240.0
	load_box.offset_right = 240.0
	load_box.alignment = BoxContainer.ALIGNMENT_CENTER
	load_box.add_theme_constant_override("separation", 8)
	load_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.loading_overlay.add_child(load_box)
	host.loading_status_label = ui.make_label("LOADING LABUDOVO BRDO...", 16, Color("ffcf70"))
	host.loading_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.loading_status_label.add_theme_font_override("font", bold_font)
	load_box.add_child(host.loading_status_label)
	host.loading_bar = ProgressBar.new()
	host.loading_bar.min_value = 0.0
	host.loading_bar.max_value = 100.0
	host.loading_bar.value = 18.0
	host.loading_bar.show_percentage = false
	host.loading_bar.custom_minimum_size = Vector2(460, 14)
	host.loading_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var load_bar_bg := StyleBoxFlat.new()
	load_bar_bg.bg_color = Color(0.08, 0.12, 0.18, 0.92)
	load_bar_bg.corner_radius_top_left = 7
	load_bar_bg.corner_radius_top_right = 7
	load_bar_bg.corner_radius_bottom_left = 7
	load_bar_bg.corner_radius_bottom_right = 7
	load_bar_bg.border_width_left = 1
	load_bar_bg.border_width_top = 1
	load_bar_bg.border_width_right = 1
	load_bar_bg.border_width_bottom = 1
	load_bar_bg.border_color = Color(1.0, 0.81, 0.44, 0.5)
	var load_bar_fill := StyleBoxFlat.new()
	load_bar_fill.bg_color = Color("ffbe42")
	load_bar_fill.corner_radius_top_left = 6
	load_bar_fill.corner_radius_top_right = 6
	load_bar_fill.corner_radius_bottom_left = 6
	load_bar_fill.corner_radius_bottom_right = 6
	host.loading_bar.add_theme_stylebox_override("background", load_bar_bg)
	host.loading_bar.add_theme_stylebox_override("fill", load_bar_fill)
	load_box.add_child(host.loading_bar)


static func populate_leaderboard(host: Node, rows: Array, my_profile: Dictionary) -> void:
	var rank_colors: Array[Color] = [Color("ffd166"), Color("d8e3ec"), Color("e09f6d")]
	var my_name_lc: String = str(my_profile.get("name", host.player_name)).strip_edges().to_lower()
	for i in range(host.leaderboard_rows.size()):
		var row: Dictionary = host.leaderboard_rows[i]
		var panel: PanelContainer = row["panel"]
		if i >= rows.size():
			panel.visible = false
			continue
		panel.visible = true
		var entry: Array = rows[i]
		var pname: String = str(entry[0])
		var rtitle: String = str(entry[1])
		var rcol: Color = Color(str(entry[2]))
		var is_me: bool = (not my_name_lc.is_empty() and pname.strip_edges().to_lower() == my_name_lc)
		var st: StyleBoxFlat = row["style"]
		if is_me:
			st.bg_color = Color(0.12, 0.24, 0.35, 0.96)
			st.border_color = Color("ffcf70")
		else:
			st.bg_color = Color(0.07, 0.13, 0.20, 0.90) if (i % 2 == 0) else Color(0.055, 0.105, 0.165, 0.90)
			st.border_color = Color(rcol.r, rcol.g, rcol.b, 0.65)
		(row["pos"] as Label).text = "%d" % (i + 1)
		(row["pos"] as Label).add_theme_color_override("font_color", rank_colors[i] if i < rank_colors.size() else Color("8fa8ba"))
		(row["name"] as Label).text = pname + (" [YOU]" if is_me else "")
		(row["name"] as Label).add_theme_color_override("font_color", Color("ffdf8e") if is_me else Color("f3f7fa"))
		(row["rank"] as Label).text = rtitle
		(row["rank"] as Label).add_theme_color_override("font_color", rcol)
		(row["wins"] as Label).text = "%d" % int(entry[3])
		(row["kd"] as Label).text = "%d / %d" % [int(entry[4]), int(entry[5])]
		(row["streak"] as Label).text = "%dx" % int(entry[6])
		(row["dmg"] as Label).text = "%d" % int(entry[7])
	if is_instance_valid(host.leaderboard_empty_label):
		host.leaderboard_empty_label.visible = rows.is_empty()
	if is_instance_valid(host.leaderboard_profile_label):
		if bool(my_profile.get("ranked", false)):
			host.leaderboard_profile_label.text = "YOUR CAREER (#%d): %s  •  %dW / %dM  •  %dK / %dD  •  BEST %dx  •  %d DMG" % [
				int(my_profile.get("pos", 0)), str(my_profile.get("title", "RECRUIT")),
				int(my_profile.get("wins", 0)), int(my_profile.get("matches", 0)),
				int(my_profile.get("kills", 0)), int(my_profile.get("deaths", 0)),
				int(my_profile.get("best_streak", 0)), int(my_profile.get("dmg_dealt", 0))
			]
			host.leaderboard_profile_label.add_theme_color_override("font_color", Color(str(my_profile.get("color", "9fc1d6"))))
		else:
			host.leaderboard_profile_label.text = "Set a nickname in Main Menu and finish a match to appear on the Leaderboard."
			host.leaderboard_profile_label.add_theme_color_override("font_color", Color("9fc1d6"))


static func populate_rooms_list(host: Node, room_list: Array) -> void:
	var ui = host.HudBuilder
	if not is_instance_valid(host.rooms_list_box):
		return
	for child in host.rooms_list_box.get_children():
		child.queue_free()
	if room_list.is_empty():
		if is_instance_valid(host.rooms_empty_label):
			host.rooms_empty_label.text = "No open public rooms yet — press PLAY to start one!"
			host.rooms_empty_label.visible = true
		return
	if is_instance_valid(host.rooms_empty_label):
		host.rooms_empty_label.visible = false
	for item in room_list:
		var rcode: String = str(item.get("code", "0000"))
		var rmode: String = str(item.get("mode", "ffa")).to_upper()
		var rhumans: int = int(item.get("humans", 0))
		var rbots: int = int(item.get("bots", 0))
		var rmax: int = int(item.get("max", host.MAX_CLIENTS))
		var rhost: String = str(item.get("host", "Host"))
		var rtod: int = clampi(int(item.get("tod", 0)), 0, host.ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)
		var rtod_lbl: String = host.ArenaVisuals.TIME_OF_DAY_NAMES[rtod]
		var rbdiff_lbl: String = host.BotAI.diff_label(int(item.get("bdiff", host.BotAI.DIFF_HARD)))
		var row_panel := PanelContainer.new()
		row_panel.mouse_filter = Control.MOUSE_FILTER_PASS
		var row_st: StyleBoxFlat = ui._make_scoreboard_row_style(Color(0.08, 0.14, 0.22, 0.94), Color("52e5ff"))
		row_panel.add_theme_stylebox_override("panel", row_st)
		host.rooms_list_box.add_child(row_panel)
		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_PASS
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)
		hbox.add_child(ui._make_col_label("#%s" % rcode, 16, Color("ffd166"), 68.0, HORIZONTAL_ALIGNMENT_CENTER))
		hbox.add_child(ui._make_col_label(rmode, 13, Color("52e5ff"), 78.0, HORIZONTAL_ALIGNMENT_CENTER))
		hbox.add_child(ui._make_col_label("Host: %s • %s" % [rhost, rtod_lbl], 14, Color("edf5fa"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
		var pop_txt: String = "%d/%d" % [rhumans, rmax] + (" (+%d %s)" % [rbots, rbdiff_lbl.left(3)] if rbots > 0 else "")
		hbox.add_child(ui._make_col_label(pop_txt, 14, Color("9bf3bd") if rhumans < rmax else Color("ff8590"), 96.0, HORIZONTAL_ALIGNMENT_RIGHT))
		var jbtn := Button.new()
		jbtn.text = "FULL" if rhumans >= rmax else "JOIN"
		jbtn.disabled = rhumans >= rmax
		jbtn.custom_minimum_size = Vector2(92, 46)
		jbtn.focus_mode = Control.FOCUS_NONE
		jbtn.mouse_filter = Control.MOUSE_FILTER_PASS
		jbtn.add_theme_font_size_override("font_size", 14)
		jbtn.pressed.connect(host._join_room_by_code.bind(rcode))
		hbox.add_child(jbtn)
