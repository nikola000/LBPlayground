extends RefCounted
## Client menu, HUD, settings overlay, safe-area layout and debug text helpers.


static func panel_style(bg: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left = 15
	style.corner_radius_top_right = 15
	style.corner_radius_bottom_left = 15
	style.corner_radius_bottom_right = 15
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style


static func make_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


static func build_ui(host: Node, joystick_script: Script) -> void:
	var layer := CanvasLayer.new()
	host.add_child(layer)
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)

	host.menu_panel = PanelContainer.new()
	host.menu_panel.position = Vector2(32, 27)
	host.menu_panel.custom_minimum_size = Vector2(440, 0)
	host.menu_panel.add_theme_stylebox_override("panel", panel_style(Color(0.05, 0.12, 0.18, 0.94)))
	screen.add_child(host.menu_panel)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	host.menu_panel.add_child(menu)
	menu.add_child(make_label("LBPLAYGROUND / LBTANKS", 30, Color("ffcf70")))
	menu.add_child(make_label("LABUDOVO BRDO | ONLINE BATTLE v0.5", 16, Color("b1c6d5")))
	var server_choices := HBoxContainer.new()
	server_choices.add_theme_constant_override("separation", 10)
	menu.add_child(server_choices)
	host.server_online_btn = Button.new()
	host.server_online_btn.text = "ONLINE (VPS)"
	host.server_online_btn.custom_minimum_size = Vector2(185, 42)
	host.server_online_btn.pressed.connect(host._select_server.bind(host.DEFAULT_SERVER))
	server_choices.add_child(host.server_online_btn)
	host.server_local_btn = Button.new()
	host.server_local_btn.text = "LOCAL / LAN"
	host.server_local_btn.custom_minimum_size = Vector2(185, 42)
	var local_address: String = "192.168.137.1" if OS.has_feature("android") else "127.0.0.1"
	host.server_local_btn.pressed.connect(host._select_server.bind(local_address))
	server_choices.add_child(host.server_local_btn)
	menu.add_child(make_label("Player name (optional)", 16, Color.WHITE))
	host.name_field = LineEdit.new()
	host.name_field.text = host.player_name
	host.name_field.placeholder_text = "Enter nickname (max 14)"
	host.name_field.max_length = host.NAME_MAX_LEN
	host.name_field.virtual_keyboard_enabled = true
	host.name_field.select_all_on_focus = true
	host.name_field.clear_button_enabled = true
	host.name_field.custom_minimum_size = Vector2(380, 44)
	menu.add_child(host.name_field)
	menu.add_child(make_label("Server IP (editable)", 16, Color.WHITE))
	host.server_field = LineEdit.new()
	host.server_field.text = host.DEFAULT_SERVER
	host.server_field.placeholder_text = "Server IP or hostname"
	host.server_field.virtual_keyboard_enabled = true
	host.server_field.select_all_on_focus = true
	host.server_field.clear_button_enabled = true
	host.server_field.custom_minimum_size = Vector2(380, 48)
	menu.add_child(host.server_field)
	host.connect_btn = Button.new()
	host.connect_btn.text = "CONNECT TO SERVER"
	host.connect_btn.custom_minimum_size.y = 56
	host.connect_btn.pressed.connect(host._connect_or_disconnect)
	menu.add_child(host.connect_btn)
	host.menu_status = make_label("Solo practice is available; two players start a match.", 17, Color("c5d6df"))
	menu.add_child(host.menu_status)
	menu.add_child(make_label("W/S drive | A/D turn | mouse aim | click/Space fire | RMB drag look\nAndroid: left stick = move | right stick = aim+fire | drag screen = look around", 15, Color("adc0c7")))

	host.hud = Control.new()
	host.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.hud.visible = false
	screen.add_child(host.hud)
	host.hud_safe = Control.new()
	host.hud_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.hud_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.hud.add_child(host.hud_safe)
	var top := PanelContainer.new()
	top.position = Vector2(18, 14)
	top.custom_minimum_size = Vector2(248, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top_style := panel_style(Color(0.05, 0.10, 0.16, 0.78))
	top_style.border_width_left = 2
	top_style.border_width_top = 2
	top_style.border_width_right = 2
	top_style.border_width_bottom = 2
	top_style.border_color = Color(0.45, 0.65, 0.78, 0.35)
	top_style.content_margin_left = 14
	top_style.content_margin_right = 14
	top_style.content_margin_top = 10
	top_style.content_margin_bottom = 10
	top.add_theme_stylebox_override("panel", top_style)
	host.hud_safe.add_child(top)
	var left_info := VBoxContainer.new()
	left_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_info.add_theme_constant_override("separation", 5)
	top.add_child(left_info)
	host.health_label = make_label("100 HP", 24, Color("9bf3bd"))
	left_info.add_child(host.health_label)
	host.health_bar = ProgressBar.new()
	host.health_bar.custom_minimum_size = Vector2(0, 14)
	host.health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.health_bar.show_percentage = false
	host.health_bar.value = 100
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("1f303c")
	bar_bg.corner_radius_top_left = 6
	bar_bg.corner_radius_top_right = 6
	bar_bg.corner_radius_bottom_left = 6
	bar_bg.corner_radius_bottom_right = 6
	host.health_bar.add_theme_stylebox_override("background", bar_bg)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("9bf3bd")
	bar_fill.corner_radius_top_left = 6
	bar_fill.corner_radius_top_right = 6
	bar_fill.corner_radius_bottom_left = 6
	bar_fill.corner_radius_bottom_right = 6
	host.health_bar.add_theme_stylebox_override("fill", bar_fill)
	left_info.add_child(host.health_bar)
	host.effect_label = make_label("", 15, Color("ffd859"))
	host.effect_label.visible = false
	left_info.add_child(host.effect_label)
	host.match_label = make_label("", 13, Color("b9ced8"))
	host.match_label.visible = false
	left_info.add_child(host.match_label)
	host.connection_label = make_label("Connected | measuring ping...", 13, Color("93b0c2"))
	host.connection_label.visible = false
	left_info.add_child(host.connection_label)

	var scores := PanelContainer.new()
	scores.anchor_left = 0.5
	scores.anchor_right = 0.5
	scores.offset_left = -215.0
	scores.offset_right = 215.0
	scores.offset_top = 12.0
	scores.custom_minimum_size = Vector2(430, 0)
	scores.mouse_filter = Control.MOUSE_FILTER_STOP
	scores.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			host._toggle_scoreboard_overlay()
	)
	var score_style := panel_style(Color(0.05, 0.10, 0.16, 0.80))
	score_style.border_width_left = 2
	score_style.border_width_top = 2
	score_style.border_width_right = 2
	score_style.border_width_bottom = 2
	score_style.border_color = Color(1.0, 0.81, 0.44, 0.35)
	score_style.content_margin_left = 16
	score_style.content_margin_right = 16
	score_style.content_margin_top = 8
	score_style.content_margin_bottom = 9
	scores.add_theme_stylebox_override("panel", score_style)
	host.hud_safe.add_child(scores)
	var score_info := VBoxContainer.new()
	score_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	score_info.add_theme_constant_override("separation", 3)
	scores.add_child(score_info)
	host.timer_label = make_label("05:00  |  FIRST TO 5", 20, Color("ffcf70"))
	host.timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_info.add_child(host.timer_label)
	host.scoreboard = make_label("", 15, Color("eff5f5"))
	host.scoreboard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	score_info.add_child(host.scoreboard)

	# Full CS-style Scoreboard overlay (hold TAB on PC or tap top score bar on mobile)
	host.scoreboard_overlay = ColorRect.new()
	host.scoreboard_overlay.name = "ScoreboardOverlay"
	host.scoreboard_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.scoreboard_overlay.color = Color(0.02, 0.05, 0.08, 0.62)
	host.scoreboard_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.scoreboard_overlay.visible = false
	host.scoreboard_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			host._toggle_scoreboard_overlay(false)
	)
	host.hud_safe.add_child(host.scoreboard_overlay)
	var sb_panel := PanelContainer.new()
	sb_panel.set_anchors_preset(Control.PRESET_CENTER)
	sb_panel.offset_left = -280.0
	sb_panel.offset_right = 280.0
	sb_panel.offset_top = -185.0
	sb_panel.offset_bottom = 185.0
	sb_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb_style := panel_style(Color(0.05, 0.10, 0.16, 0.95))
	sb_style.border_width_left = 2
	sb_style.border_width_top = 2
	sb_style.border_width_right = 2
	sb_style.border_width_bottom = 2
	sb_style.border_color = Color("ffcf70")
	sb_panel.add_theme_stylebox_override("panel", sb_style)
	host.scoreboard_overlay.add_child(sb_panel)
	var sb_stack := VBoxContainer.new()
	sb_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sb_stack.add_theme_constant_override("separation", 10)
	sb_panel.add_child(sb_stack)
	var sb_title := make_label("MATCH SCOREBOARD  |  FIRST TO 5", 22, Color("ffcf70"))
	sb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sb_stack.add_child(sb_title)
	host.scoreboard_table_label = make_label("Waiting for players...", 17, Color("eff5f5"))
	sb_stack.add_child(host.scoreboard_table_label)
	var sb_hint := make_label("Hold TAB (PC) or tap anywhere to close", 13, Color("9ab4c2"))
	sb_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sb_stack.add_child(sb_hint)

	host.settings_button = Button.new()
	host.settings_button.text = "SETTINGS"
	host.settings_button.toggle_mode = true
	host.settings_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host.settings_button.offset_left = -190
	host.settings_button.offset_right = -20
	host.settings_button.offset_top = 84
	host.settings_button.offset_bottom = 136
	host.settings_button.focus_mode = Control.FOCUS_NONE
	host.hud_safe.add_child(host.settings_button)

	host.debug_button = Button.new()
	host.debug_button.text = "DEBUG"
	host.debug_button.toggle_mode = true
	host.debug_button.visible = false
	host.debug_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host.debug_button.offset_left = -190
	host.debug_button.offset_right = -20
	host.debug_button.offset_top = 148
	host.debug_button.offset_bottom = 200
	host.debug_button.focus_mode = Control.FOCUS_NONE
	host.hud_safe.add_child(host.debug_button)
	host.debug_panel = PanelContainer.new()
	host.debug_panel.position = Vector2(18, 160)
	host.debug_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.debug_panel.add_theme_stylebox_override("panel", panel_style(Color(0.03, 0.08, 0.13, 0.93)))
	host.debug_panel.visible = false
	host.hud_safe.add_child(host.debug_panel)
	host.debug_label = make_label("", 14, Color("b1c6d5"))
	host.debug_panel.add_child(host.debug_label)
	host.debug_button.toggled.connect(func(enabled: bool) -> void:
		host.debug_panel.visible = enabled
		host.debug_button.text = "HIDE DEBUG" if enabled else "DEBUG"
	)

	host.disconnect_btn = Button.new()
	host.disconnect_btn.text = "LEAVE SERVER"
	host.disconnect_btn.anchor_left = 1.0
	host.disconnect_btn.anchor_right = 1.0
	host.disconnect_btn.offset_left = -190.0
	host.disconnect_btn.offset_right = -20.0
	host.disconnect_btn.offset_top = 20.0
	host.disconnect_btn.offset_bottom = 72.0
	host.disconnect_btn.pressed.connect(host._connect_or_disconnect)
	host.hud_safe.add_child(host.disconnect_btn)

	host.feed_label = make_label("", 15, Color("f0f4ec"))
	host.feed_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host.feed_label.offset_left = -410
	host.feed_label.offset_right = -20
	host.feed_label.offset_top = 210
	host.feed_label.offset_bottom = 330
	host.feed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.feed_label.visible = false
	host.hud_safe.add_child(host.feed_label)

	host.hit_marker_label = make_label("HIT", 24, Color("fff0a6"))
	host.hit_marker_label.set_anchors_preset(Control.PRESET_CENTER)
	host.hit_marker_label.offset_left = -120
	host.hit_marker_label.offset_right = 120
	host.hit_marker_label.offset_top = -62
	host.hit_marker_label.offset_bottom = -24
	host.hit_marker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.hit_marker_label.visible = false
	host.hud_safe.add_child(host.hit_marker_label)

	var minimap_script: Script = preload("res://scripts/minimap_overlay.gd")
	host.minimap = Control.new()
	host.minimap.name = "Minimap"
	host.minimap.set_script(minimap_script)
	host.minimap.anchor_left = 0.5
	host.minimap.anchor_right = 0.5
	host.minimap.anchor_top = 1.0
	host.minimap.anchor_bottom = 1.0
	host.minimap.offset_left = -78.0
	host.minimap.offset_right = 78.0
	host.minimap.offset_top = -170.0
	host.minimap.offset_bottom = -14.0
	host.hud_safe.add_child(host.minimap)
	host.minimap.call("setup", host, false)

	host.minimap_overlay = ColorRect.new()
	host.minimap_overlay.name = "MinimapOverlay"
	host.minimap_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.minimap_overlay.color = Color(0.02, 0.05, 0.08, 0.72)
	host.minimap_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.minimap_overlay.visible = false
	host.minimap_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			host._toggle_minimap_expanded(false)
	)
	host.hud_safe.add_child(host.minimap_overlay)

	host.minimap_expanded = Control.new()
	host.minimap_expanded.name = "MinimapExpanded"
	host.minimap_expanded.set_script(minimap_script)
	host.minimap_expanded.set_anchors_preset(Control.PRESET_CENTER)
	host.minimap_expanded.offset_left = -260.0
	host.minimap_expanded.offset_right = 260.0
	host.minimap_expanded.offset_top = -260.0
	host.minimap_expanded.offset_bottom = 260.0
	host.minimap_overlay.add_child(host.minimap_expanded)
	host.minimap_expanded.call("setup", host, true)

	host.local_drive = Control.new()
	host.local_drive.set_script(joystick_script)
	host.local_drive.set("align_right", false)
	host.local_drive.anchor_left = 0.0
	host.local_drive.anchor_right = 0.30
	host.local_drive.anchor_top = 0.52
	host.local_drive.anchor_bottom = 1.0
	host.local_drive.offset_left = 8.0
	host.local_drive.offset_right = 0.0
	host.local_drive.offset_top = 0.0
	host.local_drive.offset_bottom = -8.0
	host.hud_safe.add_child(host.local_drive)
	var drive_hint := make_label("MOVE", 15, Color("d8e6df"))
	drive_hint.anchor_top = 1.0
	drive_hint.anchor_bottom = 1.0
	drive_hint.offset_left = 88.0
	drive_hint.offset_right = 178.0
	drive_hint.offset_top = -220.0
	drive_hint.offset_bottom = -196.0
	drive_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.hud_safe.add_child(drive_hint)

	host.local_aim = Control.new()
	host.local_aim.set_script(joystick_script)
	host.local_aim.set("align_right", true)
	host.local_aim.anchor_left = 0.70
	host.local_aim.anchor_top = 0.52
	host.local_aim.anchor_right = 1.0
	host.local_aim.anchor_bottom = 1.0
	host.local_aim.offset_left = 0.0
	host.local_aim.offset_right = -8.0
	host.local_aim.offset_top = 0.0
	host.local_aim.offset_bottom = -8.0
	host.hud_safe.add_child(host.local_aim)
	var aim_hint := make_label("AIM + FIRE", 15, Color("d8e6df"))
	aim_hint.anchor_left = 1.0
	aim_hint.anchor_right = 1.0
	aim_hint.anchor_top = 1.0
	aim_hint.anchor_bottom = 1.0
	aim_hint.offset_left = -168.0
	aim_hint.offset_right = -28.0
	aim_hint.offset_top = -220.0
	aim_hint.offset_bottom = -196.0
	aim_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.hud_safe.add_child(aim_hint)

	host.settings_panel = PanelContainer.new()
	host.settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.settings_panel.offset_left = -210
	host.settings_panel.offset_top = -235
	host.settings_panel.offset_right = 210
	host.settings_panel.offset_bottom = 235
	host.settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	host.settings_panel.add_theme_stylebox_override("panel", panel_style(Color(0.05, 0.11, 0.17, 0.96)))
	host.settings_panel.visible = false
	host.hud_safe.add_child(host.settings_panel)
	var settings_stack := VBoxContainer.new()
	settings_stack.add_theme_constant_override("separation", 12)
	host.settings_panel.add_child(settings_stack)
	var settings_title := make_label("SETTINGS", 24, Color("ffcf70"))
	settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_stack.add_child(settings_title)
	host.camera_mode_btn = Button.new()
	host.camera_mode_btn.custom_minimum_size.y = 48
	host.camera_mode_btn.focus_mode = Control.FOCUS_NONE
	host.camera_mode_btn.pressed.connect(host._cycle_camera_preset)
	settings_stack.add_child(host.camera_mode_btn)
	host.sound_toggle_btn = Button.new()
	host.sound_toggle_btn.custom_minimum_size.y = 48
	host.sound_toggle_btn.focus_mode = Control.FOCUS_NONE
	host.sound_toggle_btn.pressed.connect(host._toggle_sound)
	settings_stack.add_child(host.sound_toggle_btn)
	host.aim_guide_btn = Button.new()
	host.aim_guide_btn.custom_minimum_size.y = 48
	host.aim_guide_btn.focus_mode = Control.FOCUS_NONE
	host.aim_guide_btn.pressed.connect(host._toggle_aim_guide)
	settings_stack.add_child(host.aim_guide_btn)
	host.deadzone_btn = Button.new()
	host.deadzone_btn.custom_minimum_size.y = 48
	host.deadzone_btn.focus_mode = Control.FOCUS_NONE
	host.deadzone_btn.pressed.connect(host._cycle_deadzone)
	settings_stack.add_child(host.deadzone_btn)
	host.shake_toggle_btn = Button.new()
	host.shake_toggle_btn.custom_minimum_size.y = 48
	host.shake_toggle_btn.focus_mode = Control.FOCUS_NONE
	host.shake_toggle_btn.pressed.connect(host._toggle_shake)
	settings_stack.add_child(host.shake_toggle_btn)
	host.dev_mode_btn = Button.new()
	host.dev_mode_btn.custom_minimum_size.y = 48
	host.dev_mode_btn.focus_mode = Control.FOCUS_NONE
	host.dev_mode_btn.pressed.connect(host._toggle_dev_mode)
	settings_stack.add_child(host.dev_mode_btn)
	var close_settings_btn := Button.new()
	close_settings_btn.text = "CLOSE"
	close_settings_btn.custom_minimum_size.y = 48
	close_settings_btn.focus_mode = Control.FOCUS_NONE
	close_settings_btn.pressed.connect(func() -> void: host.settings_button.button_pressed = false)
	settings_stack.add_child(close_settings_btn)
	host.settings_button.toggled.connect(func(enabled: bool) -> void:
		host.settings_panel.visible = enabled
		host.settings_button.text = "CLOSE SETTINGS" if enabled else "SETTINGS"
		if enabled:
			host._clear_controls()
	)

	host.end_panel = PanelContainer.new()
	host.end_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.end_panel.offset_left = -220
	host.end_panel.offset_top = -135
	host.end_panel.offset_right = 220
	host.end_panel.offset_bottom = 135
	host.end_panel.add_theme_stylebox_override("panel", panel_style(Color(0.06, 0.12, 0.19, 0.95)))
	host.end_panel.visible = false
	host.hud_safe.add_child(host.end_panel)
	var end_stack := VBoxContainer.new()
	end_stack.add_theme_constant_override("separation", 20)
	host.end_panel.add_child(end_stack)
	host.result_label = make_label("ROUND OVER", 26, Color("ffcf70"))
	host.result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_stack.add_child(host.result_label)
	host.rematch_btn = Button.new()
	host.rematch_btn.text = "VOTE REMATCH"
	host.rematch_btn.custom_minimum_size.y = 56
	host.rematch_btn.pressed.connect(host._vote_rematch)
	end_stack.add_child(host.rematch_btn)


static func update_hud(host: Node) -> void:
	if not host.connected or host.current_result.is_empty():
		return
	var players_data: Dictionary = host.current_result.get("p", {})
	var is_active: bool = host.current_result.get("active", false)
	var is_done: bool = host.current_result.get("finished", false)
	var remain: int = int(ceilf(float(host.current_result.get("time", host.ROUND_LENGTH))))
	if is_done:
		host.timer_label.text = "MATCH FINISHED"
	elif not is_active:
		host.timer_label.text = "SOLO PRACTICE  |  FIRST TO %d" % host.SCORE_TO_WIN
	else:
		host.timer_label.text = "%02d:%02d  |  FIRST TO %d" % [floori(float(remain) / 60.0), remain % 60, host.SCORE_TO_WIN]
	var my_id: int = host.multiplayer.get_unique_id()
	if players_data.has(my_id):
		var mine: Array = players_data[my_id]
		host.health_label.text = "%d HP" % int(mine[3])
		if int(mine[3]) <= 0 and not is_done:
			host.health_label.text = "RESPAWN IN %.1f s" % maxf(float(mine[7]), 0.0)
		elif int(mine[3]) > 0 and float(mine[8]) > 0:
			host.health_label.text += " | SHIELD"
		host.health_bar.value = int(mine[3])
		var fill: StyleBoxFlat = host.health_bar.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = Color("9bf3bd") if int(mine[3]) > 35 else Color("ff9d91")
		host.health_label.add_theme_color_override("font_color", Color("9bf3bd") if int(mine[3]) > 35 else Color("ff9d91"))
		var active_fx: String = str(mine[12]) if mine.size() > 12 else ""
		var active_fx_t: float = float(mine[13]) if mine.size() > 13 else 0.0
		if not active_fx.is_empty() and active_fx_t > 0.0 and int(mine[3]) > 0:
			var meta: Dictionary = host.BUBBLE_META.get(active_fx, host.BUBBLE_META["mystery"])
			host.effect_label.text = "%s  %.1fs" % [str(meta["hud"]), active_fx_t]
			host.effect_label.add_theme_color_override("font_color", meta["color"])
			host.effect_label.visible = true
		else:
			host.effect_label.visible = false
	else:
		host.health_label.text = "Joining the arena..."
		host.health_bar.value = 0
		host.effect_label.visible = false
	var sorted_ids: Array = players_data.keys()
	sorted_ids.sort_custom(func(a, b) -> bool:
		var ea: Array = players_data[a]
		var eb: Array = players_data[b]
		if int(ea[4]) != int(eb[4]):
			return int(ea[4]) > int(eb[4])
		return int(ea[5]) < int(eb[5])
	)
	var lines: Array[String] = []
	var table_lines: Array[String] = ["#   PLAYER                  KILLS    DEATHS    STATUS"]
	table_lines.append("----------------------------------------------------------")
	var rank: int = 1
	for id in sorted_ids:
		var entry: Array = players_data[id]
		var caption: String = host._display_name(int(id), entry)
		if int(id) == my_id and caption != "YOU":
			caption += " (YOU)"
		var kills: int = int(entry[4])
		var deaths: int = int(entry[5])
		var hp_val: int = int(entry[3])
		var status_str: String = "ALIVE (%d HP)" % hp_val if hp_val > 0 else "RESPAWN"
		lines.append("%s  %d/%d" % [caption, kills, host.SCORE_TO_WIN])
		table_lines.append("%-3d %-22s  %2d / %d    %3d       %s" % [rank, caption.left(22), kills, host.SCORE_TO_WIN, deaths, status_str])
		rank += 1
	var rows: Array[String] = []
	for i in range(0, mini(lines.size(), 4), 2):
		rows.append(lines[i] + ("   •   " + lines[i + 1] if i + 1 < mini(lines.size(), 4) else ""))
	host.scoreboard.text = ("\n".join(rows) + "   [TAB]") if not rows.is_empty() else "Waiting for players...   [TAB]"
	if is_instance_valid(host.scoreboard_table_label):
		host.scoreboard_table_label.text = "\n".join(table_lines)
	host.match_label.visible = host.dev_mode_enabled
	if is_done:
		host.match_label.text = "MATCH FINISHED"
		host.end_panel.visible = true
		var win_id: int = int(host.current_result.get("winner", 0))
		var title: String = "DRAW"
		if win_id == my_id:
			title = "VICTORY!"
		elif win_id != 0:
			title = "%s WINS" % host._display_name(win_id, players_data[win_id]) if players_data.has(win_id) else "OPPONENT WINS"
		var lobby_lines: Array[String] = []
		for id in players_data.keys():
			var entry: Array = players_data[id]
			var pname: String = host._display_name(int(id), entry)
			var is_ready: bool = bool(entry[15]) if entry.size() > 15 else false
			lobby_lines.append("%s (%d K)  [%s]" % [pname, int(entry[4]), "READY" if is_ready else "WAITING"])
		host.result_label.text = "%s\n%s\nReady: %d / %d" % [title, "\n".join(lobby_lines), int(host.current_result.get("votes", 0)), players_data.size()]
		host.rematch_btn.disabled = host.my_vote
		host.rematch_btn.text = "READY SENT" if host.my_vote else "READY FOR REMATCH"
	elif is_active:
		host.match_label.text = "BATTLE IN PROGRESS"
		host.end_panel.visible = false
		host.my_vote = false
	else:
		host.match_label.text = "SOLO PRACTICE (%d/%d)" % [players_data.size(), host.MAX_CLIENTS]
		host.end_panel.visible = false
		host.my_vote = false


static func update_debug(host: Node) -> void:
	if not host.connected:
		return
	host.connection_label.text = "Connected | %s | %d/%d players" % ["%d ms" % host.ping_ms if host.ping_ms >= 0 else "ping...", host.targets.size(), host.MAX_CLIENTS]
	if not host.debug_panel.visible:
		return
	var mine: Array = host.targets.get(host.multiplayer.get_unique_id(), [])
	var ack: int = int(mine[9]) if mine.size() > 9 else -1
	var accepted := Vector2(float(mine[10]), float(mine[11])) if mine.size() > 11 else Vector2.ZERO
	host.debug_label.text = "CONNECTED peer=%d UDP %d | ping %d ms | players %d\nInput T/S %.2f / %.2f | sent %d ack %d\nServer T/S %.2f / %.2f | snapshot age %d ms" % [host.multiplayer.get_unique_id(), host.PORT, host.ping_ms, host.targets.size(), host.last_input.x, host.last_input.y, host.input_sequence, ack, accepted.x, accepted.y, Time.get_ticks_msec() - host.last_snapshot_ms]
	host.debug_label.text += "\nRound %d | state %d | reliable updates %d" % [int(host.current_result.get("round", 0)), host.last_state_serial, host.lifecycle_count]
	host.debug_label.text += "\nFPS %d | frame %.1f ms max %.1f\nSnapshots %d | gap max %d ms | update max %.2f ms" % [Engine.get_frames_per_second(), host.frame_ms, host.peak_frame_ms, host.snapshot_count, host.peak_snapshot_gap_ms, float(host.peak_snapshot_work_us) / 1000.0]


static func update_safe_area(host: Node) -> void:
	if not is_instance_valid(host.hud_safe):
		return
	var vp_size: Vector2 = host.get_viewport().get_visible_rect().size
	var win_size: Vector2i = DisplayServer.window_get_size()
	var left_pad: float = 0.0
	var top_pad: float = 0.0
	var right_pad: float = 0.0
	var bottom_pad: float = 0.0
	if win_size.x > 0 and win_size.y > 0 and vp_size.x > 0.0 and vp_size.y > 0.0:
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		if safe.size.x > 0 and safe.size.y > 0:
			var scale_x: float = vp_size.x / float(win_size.x)
			var scale_y: float = vp_size.y / float(win_size.y)
			left_pad = clampf(float(safe.position.x) * scale_x, 0.0, vp_size.x * 0.15)
			top_pad = clampf(float(safe.position.y) * scale_y, 0.0, vp_size.y * 0.15)
			right_pad = clampf(float(win_size.x - (safe.position.x + safe.size.x)) * scale_x, 0.0, vp_size.x * 0.15)
			bottom_pad = clampf(float(win_size.y - (safe.position.y + safe.size.y)) * scale_y, 0.0, vp_size.y * 0.15)
	host.hud_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.hud_safe.offset_left = left_pad
	host.hud_safe.offset_top = top_pad
	host.hud_safe.offset_right = -right_pad
	host.hud_safe.offset_bottom = -bottom_pad
