extends RefCounted
## In-match HUD construction, End-of-Round summary panel, live HUD updates,
## DEV debug overlay text, and Android display safe-area layout.

const LobbyUiBuilder = preload("res://scripts/lobby_ui_builder.gd")


static func build_match_hud(host: Node, screen: Control, joystick_script: Script, bold_font: Font, body_font: Font) -> Color:
	var ui = host.HudBuilder
	host.hud = Control.new()
	host.hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.hud.visible = false
	screen.add_child(host.hud)
	var combat_script: Script = preload("res://scripts/combat_hud_overlay.gd")
	host.combat_overlay = Control.new()
	host.combat_overlay.name = "CombatOverlay"
	host.combat_overlay.set_script(combat_script)
	host.hud.add_child(host.combat_overlay)
	host.combat_overlay.call("setup", host)
	host.hud_editor_overlay = host.HudLayoutEditor.new()
	host.hud.add_child(host.hud_editor_overlay)
	host.hud_editor_overlay.call("setup", host)
	host.hud_safe = Control.new()
	host.hud_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.hud_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.hud.add_child(host.hud_safe)
	var top := PanelContainer.new()
	top.name = "TopHudPanel"
	top.position = Vector2(18, 14)
	top.custom_minimum_size = Vector2(248, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.10, 0.16, 0.78))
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
	host.health_label = ui.make_label("100 HP", 24, Color("9bf3bd"))
	host.health_label.add_theme_font_override("font", bold_font)
	left_info.add_child(host.health_label)
	host.shield_bar = ProgressBar.new()
	host.shield_bar.custom_minimum_size = Vector2(0, 8)
	host.shield_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.shield_bar.show_percentage = false
	host.shield_bar.value = 0
	host.shield_bar.visible = false
	var sbar_bg := StyleBoxFlat.new()
	sbar_bg.bg_color = Color("162634")
	sbar_bg.corner_radius_top_left = 4
	sbar_bg.corner_radius_top_right = 4
	sbar_bg.corner_radius_bottom_left = 4
	sbar_bg.corner_radius_bottom_right = 4
	host.shield_bar.add_theme_stylebox_override("background", sbar_bg)
	var sbar_fill := StyleBoxFlat.new()
	sbar_fill.bg_color = Color("59c8ff")
	sbar_fill.corner_radius_top_left = 4
	sbar_fill.corner_radius_top_right = 4
	sbar_fill.corner_radius_bottom_left = 4
	sbar_fill.corner_radius_bottom_right = 4
	host.shield_bar.add_theme_stylebox_override("fill", sbar_fill)
	left_info.add_child(host.shield_bar)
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
	host.reload_bar = ProgressBar.new()
	host.reload_bar.custom_minimum_size = Vector2(0, 6)
	host.reload_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.reload_bar.show_percentage = false
	host.reload_bar.value = 100
	var rbar_bg := StyleBoxFlat.new()
	rbar_bg.bg_color = Color("182530")
	rbar_bg.corner_radius_top_left = 3
	rbar_bg.corner_radius_top_right = 3
	rbar_bg.corner_radius_bottom_left = 3
	rbar_bg.corner_radius_bottom_right = 3
	host.reload_bar.add_theme_stylebox_override("background", rbar_bg)
	var rbar_fill := StyleBoxFlat.new()
	rbar_fill.bg_color = Color("ffd859")
	rbar_fill.corner_radius_top_left = 3
	rbar_fill.corner_radius_top_right = 3
	rbar_fill.corner_radius_bottom_left = 3
	rbar_fill.corner_radius_bottom_right = 3
	host.reload_bar.add_theme_stylebox_override("fill", rbar_fill)
	left_info.add_child(host.reload_bar)
	host.dash_bar = ProgressBar.new()
	host.dash_bar.custom_minimum_size = Vector2(0, 6)
	host.dash_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.dash_bar.show_percentage = false
	host.dash_bar.value = 100
	var dbar_bg := StyleBoxFlat.new()
	dbar_bg.bg_color = Color("182530")
	dbar_bg.corner_radius_top_left = 3
	dbar_bg.corner_radius_top_right = 3
	dbar_bg.corner_radius_bottom_left = 3
	dbar_bg.corner_radius_bottom_right = 3
	host.dash_bar.add_theme_stylebox_override("background", dbar_bg)
	var dbar_fill := StyleBoxFlat.new()
	dbar_fill.bg_color = Color("52e5ff")
	dbar_fill.corner_radius_top_left = 3
	dbar_fill.corner_radius_top_right = 3
	dbar_fill.corner_radius_bottom_left = 3
	dbar_fill.corner_radius_bottom_right = 3
	host.dash_bar.add_theme_stylebox_override("fill", dbar_fill)
	left_info.add_child(host.dash_bar)
	host.effect_label = ui.make_label("", 15, Color("ffd859"))
	host.effect_label.add_theme_font_override("font", bold_font)
	host.effect_label.visible = false
	left_info.add_child(host.effect_label)
	host.match_label = ui.make_label("", 13, Color("b9ced8"))
	host.match_label.visible = false
	left_info.add_child(host.match_label)
	host.connection_label = ui.make_label("Connected | measuring ping...", 13, Color("93b0c2"))
	host.connection_label.visible = true
	left_info.add_child(host.connection_label)
	top.resized.connect(func() -> void:
		if host.is_inside_tree() and int(host.minimap_pos_idx) == 0:
			host.SettingsStore.apply_hud_layout(host)
	)

	var scores := PanelContainer.new()
	host.scores_panel = scores
	scores.anchor_left = 0.5
	scores.anchor_right = 0.5
	scores.offset_left = -215.0
	scores.offset_right = 215.0
	scores.offset_top = 12.0
	scores.custom_minimum_size = Vector2(430, 0)
	scores.mouse_filter = Control.MOUSE_FILTER_STOP
	scores.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			scores.accept_event()
			host._toggle_scoreboard_overlay()
	)
	var score_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.10, 0.16, 0.80))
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
	host.timer_label = ui.make_label("05:00  |  FIRST TO 5", 20, Color("ffcf70"))
	host.timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.timer_label.add_theme_font_override("font", bold_font)
	score_info.add_child(host.timer_label)
	host.scoreboard = ui.make_label("", 15, Color("eff5f5"))
	host.scoreboard.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.scoreboard.add_theme_font_override("font", body_font)
	score_info.add_child(host.scoreboard)

	# Full game-style Scoreboard overlay (hold TAB on PC or tap top score bar on mobile)
	host.scoreboard_overlay = ColorRect.new()
	host.scoreboard_overlay.name = "ScoreboardOverlay"
	host.scoreboard_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.scoreboard_overlay.color = Color(0.02, 0.04, 0.07, 0.72)
	host.scoreboard_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	host.scoreboard_overlay.visible = false
	host.scoreboard_overlay.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			host.scoreboard_overlay.accept_event()
			host._toggle_scoreboard_overlay(false)
	)
	host.hud_safe.add_child(host.scoreboard_overlay)
	var sb_panel := PanelContainer.new()
	sb_panel.set_anchors_preset(Control.PRESET_CENTER)
	sb_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	sb_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	sb_panel.offset_left = -395.0
	sb_panel.offset_right = 395.0
	sb_panel.offset_top = 0.0
	sb_panel.offset_bottom = 0.0
	sb_panel.custom_minimum_size = Vector2(790, 0)
	sb_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.09, 0.15, 0.96))
	sb_style.corner_radius_top_left = 16
	sb_style.corner_radius_top_right = 16
	sb_style.corner_radius_bottom_left = 16
	sb_style.corner_radius_bottom_right = 16
	sb_style.border_width_left = 2
	sb_style.border_width_top = 2
	sb_style.border_width_right = 2
	sb_style.border_width_bottom = 2
	sb_style.border_color = Color(1.0, 0.81, 0.44, 0.65)
	sb_style.content_margin_left = 22
	sb_style.content_margin_right = 22
	sb_style.content_margin_top = 18
	sb_style.content_margin_bottom = 16
	sb_panel.add_theme_stylebox_override("panel", sb_style)
	host.scoreboard_overlay.add_child(sb_panel)
	var sb_stack := VBoxContainer.new()
	sb_stack.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sb_stack.add_theme_constant_override("separation", 10)
	sb_panel.add_child(sb_stack)

	var sb_top := HBoxContainer.new()
	sb_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sb_stack.add_child(sb_top)
	var sb_title: Label = ui.make_label("MATCH SCOREBOARD", 24, Color("ffcf70"))
	sb_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_title.add_theme_font_override("font", bold_font)
	sb_top.add_child(sb_title)
	host.scoreboard_header_meta = ui.make_label("FIRST TO 5  |  0/8 PLAYERS", 14, Color("9fc1d6"))
	host.scoreboard_header_meta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.scoreboard_header_meta.add_theme_font_override("font", body_font)
	sb_top.add_child(host.scoreboard_header_meta)

	var sb_divider := ColorRect.new()
	sb_divider.custom_minimum_size = Vector2(0, 2)
	sb_divider.color = Color(1.0, 0.81, 0.44, 0.28)
	sb_divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sb_stack.add_child(sb_divider)

	var hdr_panel := PanelContainer.new()
	hdr_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var hdr_style := StyleBoxFlat.new()
	hdr_style.bg_color = Color(0.08, 0.15, 0.23, 0.95)
	hdr_style.corner_radius_top_left = 8
	hdr_style.corner_radius_top_right = 8
	hdr_style.corner_radius_bottom_left = 8
	hdr_style.corner_radius_bottom_right = 8
	hdr_style.content_margin_left = 15
	hdr_style.content_margin_right = 12
	hdr_style.content_margin_top = 6
	hdr_style.content_margin_bottom = 6
	hdr_panel.add_theme_stylebox_override("panel", hdr_style)
	sb_stack.add_child(hdr_panel)
	var hdr_row := HBoxContainer.new()
	hdr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hdr_row.add_theme_constant_override("separation", 8)
	hdr_panel.add_child(hdr_row)
	var hdr_col := Color("8fb2c9")
	hdr_row.add_child(ui._make_col_label("#", 13, hdr_col, 30.0, HORIZONTAL_ALIGNMENT_CENTER))
	hdr_row.add_child(ui._make_col_label("PLAYER", 13, hdr_col, 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
	hdr_row.add_child(ui._make_col_label("K", 13, Color("ffd875"), 44.0, HORIZONTAL_ALIGNMENT_CENTER))
	hdr_row.add_child(ui._make_col_label("D", 13, hdr_col, 44.0, HORIZONTAL_ALIGNMENT_CENTER))
	hdr_row.add_child(ui._make_col_label("DMG", 13, Color("ffae5c"), 72.0, HORIZONTAL_ALIGNMENT_RIGHT))
	hdr_row.add_child(ui._make_col_label("TAKEN", 13, Color("ff8590"), 74.0, HORIZONTAL_ALIGNMENT_RIGHT))
	hdr_row.add_child(ui._make_col_label("HEALED", 13, Color("6ef0a8"), 74.0, HORIZONTAL_ALIGNMENT_RIGHT))
	hdr_row.add_child(ui._make_col_label("STATUS", 13, hdr_col, 78.0, HORIZONTAL_ALIGNMENT_RIGHT))
	hdr_row.add_child(ui._make_col_label("MS", 13, hdr_col, 50.0, HORIZONTAL_ALIGNMENT_RIGHT))

	var rows_box := VBoxContainer.new()
	rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows_box.add_theme_constant_override("separation", 6)
	sb_stack.add_child(rows_box)

	host.scoreboard_empty_label = ui.make_label("Waiting for players...", 16, Color("9ab4c2"))
	host.scoreboard_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.scoreboard_empty_label.custom_minimum_size = Vector2(0, 48)
	host.scoreboard_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rows_box.add_child(host.scoreboard_empty_label)

	host.scoreboard_rows.clear()
	for _i in range(host.MAX_CLIENTS):
		var row_panel := PanelContainer.new()
		row_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_panel.visible = false
		var row_style: StyleBoxFlat = ui._make_scoreboard_row_style(Color(0.07, 0.13, 0.20, 0.90), Color(0.45, 0.65, 0.78, 0.45))
		row_panel.add_theme_stylebox_override("panel", row_style)
		rows_box.add_child(row_panel)

		var row_hbox := HBoxContainer.new()
		row_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hbox.add_theme_constant_override("separation", 8)
		row_panel.add_child(row_hbox)

		var rank_lbl: Label = ui._make_col_label("1", 16, Color("ffd166"), 30.0, HORIZONTAL_ALIGNMENT_CENTER)
		row_hbox.add_child(rank_lbl)

		var player_cell := HBoxContainer.new()
		player_cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		player_cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		player_cell.add_theme_constant_override("separation", 8)
		row_hbox.add_child(player_cell)

		var swatch := Panel.new()
		swatch.custom_minimum_size = Vector2(12, 12)
		swatch.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sw_style := StyleBoxFlat.new()
		sw_style.bg_color = Color("ffd166")
		sw_style.corner_radius_top_left = 6
		sw_style.corner_radius_top_right = 6
		sw_style.corner_radius_bottom_left = 6
		sw_style.corner_radius_bottom_right = 6
		swatch.add_theme_stylebox_override("panel", sw_style)
		player_cell.add_child(swatch)

		var name_lbl: Label = ui._make_col_label("PLAYER", 16, Color("f3f7fa"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		player_cell.add_child(name_lbl)

		var kills_lbl: Label = ui._make_col_label("0", 16, Color("ffe08a"), 44.0, HORIZONTAL_ALIGNMENT_CENTER)
		var deaths_lbl: Label = ui._make_col_label("0", 16, Color("c4d4de"), 44.0, HORIZONTAL_ALIGNMENT_CENTER)
		var dmg_lbl: Label = ui._make_col_label("0", 16, Color("ffae5c"), 72.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var taken_lbl: Label = ui._make_col_label("0", 16, Color("ff8590"), 74.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var healed_lbl: Label = ui._make_col_label("0", 16, Color("6ef0a8"), 74.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var status_lbl: Label = ui._make_col_label("100 HP", 14, Color("9bf3bd"), 78.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var ping_lbl: Label = ui._make_col_label("--", 14, Color("9ab4c2"), 50.0, HORIZONTAL_ALIGNMENT_RIGHT)
		row_hbox.add_child(kills_lbl)
		row_hbox.add_child(deaths_lbl)
		row_hbox.add_child(dmg_lbl)
		row_hbox.add_child(taken_lbl)
		row_hbox.add_child(healed_lbl)
		row_hbox.add_child(status_lbl)
		row_hbox.add_child(ping_lbl)

		host.scoreboard_rows.append({
			"panel": row_panel,
			"style": row_style,
			"swatch_style": sw_style,
			"rank": rank_lbl,
			"name": name_lbl,
			"kills": kills_lbl,
			"deaths": deaths_lbl,
			"dmg": dmg_lbl,
			"taken": taken_lbl,
			"healed": healed_lbl,
			"status": status_lbl,
			"ping": ping_lbl
		})

	var sb_hint: Label = ui.make_label("Hold TAB (PC)  •  Tap top score bar or anywhere to close", 13, Color("8da8b8"))
	sb_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sb_hint.add_theme_font_override("font", body_font)
	sb_stack.add_child(sb_hint)

	host.hud_menu_btn = Button.new()
	host.hud_menu_btn.text = "☰"
	host.hud_menu_btn.toggle_mode = true
	host.hud_menu_btn.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host.hud_menu_btn.offset_left = -76.0
	host.hud_menu_btn.offset_right = -20.0
	host.hud_menu_btn.offset_top = 20.0
	host.hud_menu_btn.offset_bottom = 76.0
	host.hud_menu_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.hud_menu_btn, "btn_steel", "btn_steel_hover", bold_font, 26, Color("f0f8ff"), 8.0, 8.0, 4.0)
	host.hud_safe.add_child(host.hud_menu_btn)

	host.hud_menu_panel = PanelContainer.new()
	host.hud_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host.hud_menu_panel.offset_left = -268.0
	host.hud_menu_panel.offset_right = -20.0
	host.hud_menu_panel.offset_top = 84.0
	host.hud_menu_panel.offset_bottom = 84.0
	host.hud_menu_panel.grow_vertical = Control.GROW_DIRECTION_END
	host.hud_menu_panel.z_index = 38
	host.hud_menu_panel.visible = false
	var hmenu_style: StyleBoxFlat = ui.panel_style(Color(0.04, 0.09, 0.15, 0.96))
	hmenu_style.corner_radius_top_left = 14
	hmenu_style.corner_radius_top_right = 14
	hmenu_style.corner_radius_bottom_left = 14
	hmenu_style.corner_radius_bottom_right = 14
	hmenu_style.border_color = Color(0.32, 0.72, 0.92, 0.55)
	hmenu_style.border_width_left = 2
	hmenu_style.border_width_top = 2
	hmenu_style.border_width_right = 2
	hmenu_style.border_width_bottom = 2
	hmenu_style.content_margin_left = 12
	hmenu_style.content_margin_right = 12
	hmenu_style.content_margin_top = 12
	hmenu_style.content_margin_bottom = 12
	host.hud_menu_panel.add_theme_stylebox_override("panel", hmenu_style)
	host.hud_safe.add_child(host.hud_menu_panel)

	var hmenu_box := VBoxContainer.new()
	hmenu_box.add_theme_constant_override("separation", 8)
	host.hud_menu_panel.add_child(hmenu_box)

	host.room_badge_btn = Button.new()
	host.room_badge_btn.text = "ROOM #----"
	host.room_badge_btn.custom_minimum_size = Vector2(220, 44)
	host.room_badge_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.room_badge_btn, "btn_cyan", "btn_cyan_hover", bold_font, 14, Color("e8fbff"), 12.0, 8.0, 4.0)
	host.room_badge_btn.pressed.connect(func() -> void:
		host._copy_room_code()
		host._close_hud_menu()
	)
	hmenu_box.add_child(host.room_badge_btn)

	host.hud_menu_lobby_btn = Button.new()
	host.hud_menu_lobby_btn.text = "GAME LOBBY"
	host.hud_menu_lobby_btn.custom_minimum_size = Vector2(220, 46)
	host.hud_menu_lobby_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.hud_menu_lobby_btn, "btn_steel", "btn_steel_hover", bold_font, 15, Color("f0f8ff"), 14.0, 8.0, 4.0)
	host.hud_menu_lobby_btn.pressed.connect(host._request_open_lobby)
	hmenu_box.add_child(host.hud_menu_lobby_btn)

	host.settings_button = Button.new()
	host.settings_button.text = "SETTINGS"
	host.settings_button.toggle_mode = true
	host.settings_button.custom_minimum_size = Vector2(220, 46)
	host.settings_button.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.settings_button, "btn_steel", "btn_steel_hover", bold_font, 15, Color("f0f8ff"), 14.0, 8.0, 4.0)
	hmenu_box.add_child(host.settings_button)

	host.debug_button = Button.new()
	host.debug_button.text = "DEBUG OVERLAY"
	host.debug_button.toggle_mode = true
	host.debug_button.visible = false
	host.debug_button.custom_minimum_size = Vector2(220, 44)
	host.debug_button.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.debug_button, "btn_steel", "btn_steel_hover", bold_font, 14, Color("cde2f2"), 12.0, 8.0, 4.0)
	hmenu_box.add_child(host.debug_button)

	host.hud_menu_class_btn = Button.new()
	host.hud_menu_class_btn.text = "CHANGE TANK"
	host.hud_menu_class_btn.custom_minimum_size = Vector2(220, 46)
	host.hud_menu_class_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.hud_menu_class_btn, "btn_cyan", "btn_cyan_hover", bold_font, 15, Color("e8fbff"), 14.0, 8.0, 4.0)
	host.hud_menu_class_btn.pressed.connect(func() -> void:
		host._close_hud_menu()
		host._open_class_picker(false)
	)
	hmenu_box.add_child(host.hud_menu_class_btn)

	host.hud_menu_report_btn = Button.new()
	host.hud_menu_report_btn.text = "SEND REPORT"
	host.hud_menu_report_btn.custom_minimum_size = Vector2(220, 44)
	host.hud_menu_report_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.hud_menu_report_btn, "btn_cyan", "btn_cyan_hover", bold_font, 14, Color("e8fbff"), 12.0, 8.0, 4.0)
	host.hud_menu_report_btn.pressed.connect(func() -> void:
		host._close_hud_menu()
		host._request_send_report()
	)
	hmenu_box.add_child(host.hud_menu_report_btn)

	host.disconnect_btn = Button.new()
	host.disconnect_btn.text = "LEAVE ROOM"
	host.disconnect_btn.custom_minimum_size = Vector2(220, 46)
	host.disconnect_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.disconnect_btn, "btn_amber", "btn_amber_hover", bold_font, 15, Color("fff6dc"), 14.0, 8.0, 4.0)
	host.disconnect_btn.pressed.connect(func() -> void:
		host._close_hud_menu()
		host._request_leave_room()
	)
	hmenu_box.add_child(host.disconnect_btn)

	host.hud_menu_btn.toggled.connect(func(opened: bool) -> void:
		host.hud_menu_panel.visible = opened
		if opened:
			host._clear_controls()
			host._play_sound("ui_click", 0.04)
		else:
			host._play_sound("ui_click", -0.04)
	)

	host.debug_panel = PanelContainer.new()
	host.debug_panel.position = Vector2(18, 224)
	host.debug_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.debug_panel.add_theme_stylebox_override("panel", ui.panel_style(Color(0.03, 0.08, 0.13, 0.93)))
	host.debug_panel.visible = false
	host.hud_safe.add_child(host.debug_panel)
	host.debug_label = ui.make_label("", 14, Color("b1c6d5"))
	host.debug_panel.add_child(host.debug_label)
	host.debug_button.toggled.connect(func(enabled: bool) -> void:
		host.debug_panel.visible = enabled
		host.debug_button.text = "HIDE DEBUG" if enabled else "DEBUG OVERLAY"
	)

	host.feed_label = ui.make_label("", 15, Color("f0f4ec"))
	host.feed_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host.feed_label.offset_left = -410
	host.feed_label.offset_right = -20
	host.feed_label.offset_top = 92
	host.feed_label.offset_bottom = 210
	host.feed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.feed_label.visible = false
	host.hud_safe.add_child(host.feed_label)

	host.hit_marker_label = ui.make_label("HIT", 24, Color("fff0a6"))
	host.hit_marker_label.add_theme_font_override("font", bold_font)
	host.hit_marker_label.set_anchors_preset(Control.PRESET_CENTER)
	host.hit_marker_label.offset_left = -120
	host.hit_marker_label.offset_right = 120
	host.hit_marker_label.offset_top = -62
	host.hit_marker_label.offset_bottom = -24
	host.hit_marker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.hit_marker_label.visible = false
	host.hud_safe.add_child(host.hit_marker_label)

	host.streak_banner_label = ui.make_label("", 32, Color("ffcf70"))
	host.streak_banner_label.add_theme_font_override("font", bold_font)
	host.streak_banner_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.streak_banner_label.offset_left = -280
	host.streak_banner_label.offset_right = 280
	host.streak_banner_label.offset_top = 108
	host.streak_banner_label.offset_bottom = 158
	host.streak_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.streak_banner_label.add_theme_constant_override("outline_size", 6)
	host.streak_banner_label.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.10, 0.92))
	host.streak_banner_label.visible = false
	host.hud_safe.add_child(host.streak_banner_label)

	host.killer_banner = PanelContainer.new()
	host.killer_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.killer_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.killer_banner.offset_left = -280
	host.killer_banner.offset_right = 280
	host.killer_banner.offset_top = 108
	host.killer_banner.offset_bottom = 172
	host.killer_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var kb_style: StyleBoxFlat = ui.panel_style(Color(0.22, 0.05, 0.08, 0.94))
	kb_style.border_width_left = 2
	kb_style.border_width_top = 2
	kb_style.border_width_right = 2
	kb_style.border_width_bottom = 2
	kb_style.border_color = Color("ff5c6c")
	kb_style.content_margin_left = 18
	kb_style.content_margin_right = 18
	kb_style.content_margin_top = 8
	kb_style.content_margin_bottom = 8
	host.killer_banner.add_theme_stylebox_override("panel", kb_style)
	host.killer_banner.visible = false
	host.hud_safe.add_child(host.killer_banner)
	var kb_vbox := VBoxContainer.new()
	kb_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	kb_vbox.add_theme_constant_override("separation", 2)
	kb_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.killer_banner.add_child(kb_vbox)
	host.killer_banner_label = ui.make_label("", 18, Color("ffd6dc"))
	host.killer_banner_label.add_theme_font_override("font", bold_font)
	host.killer_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.killer_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kb_vbox.add_child(host.killer_banner_label)
	host.killer_recap_detail_label = ui.make_label("", 14, Color("ffcf70"))
	host.killer_recap_detail_label.add_theme_font_override("font", bold_font)
	host.killer_recap_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.killer_recap_detail_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kb_vbox.add_child(host.killer_recap_detail_label)

	host.death_change_tank_btn = Button.new()
	host.death_change_tank_btn.text = "CHANGE TANK (PAUSE RESPAWN)"
	host.death_change_tank_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.death_change_tank_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.death_change_tank_btn.offset_left = -150
	host.death_change_tank_btn.offset_right = 150
	host.death_change_tank_btn.offset_top = 180
	host.death_change_tank_btn.offset_bottom = 228
	host.death_change_tank_btn.z_index = 15
	host.death_change_tank_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.death_change_tank_btn, "btn_cyan", "btn_cyan_hover", bold_font, 15, Color("eefaff"), 16.0, 8.0, 4.0)
	host.death_change_tank_btn.pressed.connect(func() -> void:
		host._open_class_picker(true)
	)
	host.death_change_tank_btn.visible = false
	host.hud_safe.add_child(host.death_change_tank_btn)

	host.afk_warn_banner = PanelContainer.new()
	host.afk_warn_banner.name = "AfkWarnBanner"
	host.afk_warn_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.afk_warn_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.afk_warn_banner.offset_left = -250
	host.afk_warn_banner.offset_right = 250
	host.afk_warn_banner.offset_top = 104
	host.afk_warn_banner.offset_bottom = 148
	host.afk_warn_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.afk_warn_banner.z_index = 18
	var afk_w_style: StyleBoxFlat = ui.panel_style(Color(0.28, 0.18, 0.04, 0.94))
	afk_w_style.border_width_left = 2
	afk_w_style.border_width_top = 2
	afk_w_style.border_width_right = 2
	afk_w_style.border_width_bottom = 2
	afk_w_style.border_color = Color("ffcf52")
	afk_w_style.content_margin_left = 18
	afk_w_style.content_margin_right = 18
	afk_w_style.content_margin_top = 8
	afk_w_style.content_margin_bottom = 8
	host.afk_warn_banner.add_theme_stylebox_override("panel", afk_w_style)
	host.afk_warn_banner.visible = false
	host.hud_safe.add_child(host.afk_warn_banner)
	host.afk_warn_label = ui.make_label("AFK WARNING — MOVE OR SHOOT IN 30s", 17, Color("fff1b8"))
	host.afk_warn_label.add_theme_font_override("font", bold_font)
	host.afk_warn_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.afk_warn_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.afk_warn_banner.add_child(host.afk_warn_label)

	host.afk_rejoin_btn = Button.new()
	host.afk_rejoin_btn.name = "AfkRejoinBtn"
	host.afk_rejoin_btn.text = "I'M BACK — REJOIN"
	host.afk_rejoin_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.afk_rejoin_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.afk_rejoin_btn.offset_left = -140
	host.afk_rejoin_btn.offset_right = 140
	host.afk_rejoin_btn.offset_top = 180
	host.afk_rejoin_btn.offset_bottom = 228
	host.afk_rejoin_btn.z_index = 16
	host.afk_rejoin_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.afk_rejoin_btn, "btn_green", "btn_green_hover", bold_font, 16, Color("f3fff6"), 18.0, 8.0, 4.0)
	host.afk_rejoin_btn.pressed.connect(func() -> void:
		host._request_afk_rejoin()
	)
	host.afk_rejoin_btn.visible = false
	host.hud_safe.add_child(host.afk_rejoin_btn)

	# Quick visual class switcher while dead (death cooldown) or at spawn before moving
	# Unified Phone & PC 5x2 grid with large tank icons, raised above sticks so Ricochet (bottom-left) is always tappable
	host.respawn_class_bar = PanelContainer.new()
	host.respawn_class_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.respawn_class_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.respawn_class_bar.offset_left = -318
	host.respawn_class_bar.offset_right = 318
	host.respawn_class_bar.offset_top = 180
	host.respawn_class_bar.offset_bottom = 414
	host.respawn_class_bar.z_index = 15
	host.respawn_class_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var rcb_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.10, 0.17, 0.95))
	rcb_style.border_width_left = 2
	rcb_style.border_width_top = 2
	rcb_style.border_width_right = 2
	rcb_style.border_width_bottom = 2
	rcb_style.border_color = Color(1.0, 0.81, 0.44, 0.72)
	rcb_style.content_margin_left = 12
	rcb_style.content_margin_right = 12
	rcb_style.content_margin_top = 8
	rcb_style.content_margin_bottom = 8
	host.respawn_class_bar.add_theme_stylebox_override("panel", rcb_style)
	host.respawn_class_bar.visible = false
	host.hud_safe.add_child(host.respawn_class_bar)
	var rcb_vb := VBoxContainer.new()
	rcb_vb.add_theme_constant_override("separation", 6)
	host.respawn_class_bar.add_child(rcb_vb)
	host.respawn_class_title = ui.make_label("SWITCH TANK:", 15, Color("ffcf70"))
	host.respawn_class_title.add_theme_font_override("font", bold_font)
	host.respawn_class_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rcb_vb.add_child(host.respawn_class_title)
	var rcb_grid := GridContainer.new()
	rcb_grid.columns = 5 if host.dev_mode_enabled else 3
	rcb_grid.add_theme_constant_override("h_separation", 6)
	rcb_grid.add_theme_constant_override("v_separation", 6)
	rcb_vb.add_child(rcb_grid)
	host.respawn_class_bar.set_meta("class_grid", rcb_grid)
	host.respawn_class_btns.clear()
	for rcls_i in range(host.TankClasses.CLASS_COUNT):
		var rbtn := Button.new()
		rbtn.text = ""
		rbtn.custom_minimum_size = Vector2(116, 96)
		rbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rbtn.focus_mode = Control.FOCUS_NONE
		ui._wire_btn_feel(rbtn, 1.0)
		rbtn.pressed.connect(host._select_respawn_class.bind(rcls_i))
		var rcard_vb := VBoxContainer.new()
		rcard_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		rcard_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		rcard_vb.add_theme_constant_override("separation", 1)
		rcard_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rbtn.add_child(rcard_vb)
		var r_ico := TextureRect.new()
		r_ico.texture = load(host.TankClasses.class_thumb(rcls_i)) as Texture2D
		r_ico.custom_minimum_size = Vector2(96, 64)
		r_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		r_ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		r_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rcard_vb.add_child(r_ico)
		var r_lbl: Label = ui.make_label(host.TankClasses.class_short(rcls_i), 13, Color("eef6ff"))
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_lbl.add_theme_font_override("font", bold_font)
		r_lbl.add_theme_constant_override("outline_size", 2)
		r_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.10, 0.95))
		rcard_vb.add_child(r_lbl)
		rbtn.set_meta("card_label", r_lbl)
		rcb_grid.add_child(rbtn)
		host.respawn_class_btns.append(rbtn)

	# solo_practice_bar removed in Sprint 05 P1 (bots and tank switching live in Lobby and ☰ menu)
	host.solo_practice_bar = null
	host.solo_bot_btn = null
	host.solo_diff_btn = null
	host.solo_class_btn = null
	host.solo_stats_label = null

	# --- Pre-Round Prep / Build Phase Banner ---
	host.prep_banner = PanelContainer.new()
	host.prep_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.prep_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.prep_banner.offset_left = -260.0
	host.prep_banner.offset_right = 260.0
	host.prep_banner.offset_top = 64.0
	host.prep_banner.offset_bottom = 128.0
	host.prep_banner.mouse_filter = Control.MOUSE_FILTER_STOP
	var pb_style := StyleBoxFlat.new()
	pb_style.bg_color = Color(0.06, 0.10, 0.16, 0.94)
	pb_style.border_width_left = 2
	pb_style.border_width_top = 2
	pb_style.border_width_right = 2
	pb_style.border_width_bottom = 2
	pb_style.border_color = Color("ffd859")
	pb_style.corner_radius_top_left = 12
	pb_style.corner_radius_top_right = 12
	pb_style.corner_radius_bottom_left = 12
	pb_style.corner_radius_bottom_right = 12
	pb_style.content_margin_left = 16
	pb_style.content_margin_right = 16
	pb_style.content_margin_top = 8
	pb_style.content_margin_bottom = 8
	host.prep_banner.add_theme_stylebox_override("panel", pb_style)
	host.prep_banner.visible = false
	host.hud_safe.add_child(host.prep_banner)

	var pb_row := HBoxContainer.new()
	pb_row.add_theme_constant_override("separation", 12)
	pb_row.alignment = BoxContainer.ALIGNMENT_CENTER
	host.prep_banner.add_child(pb_row)
	var pb_col := VBoxContainer.new()
	pb_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pb_col.add_theme_constant_override("separation", 1)
	pb_row.add_child(pb_col)
	host.prep_title_label = ui.make_label("GET READY — 3", 20, Color("ffd859"))
	host.prep_title_label.add_theme_font_override("font", bold_font)
	host.prep_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb_col.add_child(host.prep_title_label)
	host.prep_sub_label = ui.make_label("Spend your Upgrade Points!", 13, Color("dce7ef"))
	host.prep_sub_label.add_theme_font_override("font", body_font)
	host.prep_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb_col.add_child(host.prep_sub_label)
	host.prep_ready_btn = Button.new()
	host.prep_ready_btn.text = "READY"
	host.prep_ready_btn.custom_minimum_size = Vector2(104, 42)
	host.prep_ready_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.prep_ready_btn, "btn_green", "btn_green_hover", bold_font, 15, Color("f4fff7"), 10.0, 10.0, 4.0)
	host.prep_ready_btn.pressed.connect(host._toggle_prep_ready)
	host.prep_ready_btn.visible = false
	pb_row.add_child(host.prep_ready_btn)

	# --- Tank Forge Upgrade Button & Drawer (larger touch targets on mobile) ---
	var fg_mob: bool = host._is_touch_ui()
	host.forge_upgrade_btn = Button.new()
	host.forge_upgrade_btn.text = "UPGRADE (+5)"
	host.forge_upgrade_btn.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.forge_upgrade_btn.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.forge_upgrade_btn.offset_left = -104.0 if fg_mob else -88.0
	host.forge_upgrade_btn.offset_right = 104.0 if fg_mob else 88.0
	host.forge_upgrade_btn.offset_top = 136.0 if fg_mob else 148.0
	host.forge_upgrade_btn.offset_bottom = 184.0 if fg_mob else 188.0
	host.forge_upgrade_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.forge_upgrade_btn, "btn_amber", "btn_amber_hover", bold_font, 17 if fg_mob else 15, Color("fff8dc"), 12.0, 14.0, 5.0)
	host.forge_upgrade_btn.visible = false
	host.forge_upgrade_btn.pressed.connect(host._toggle_forge_drawer)
	host.hud_safe.add_child(host.forge_upgrade_btn)

	host.forge_drawer = PanelContainer.new()
	host.forge_drawer.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.forge_drawer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.forge_drawer.offset_left = -280.0 if fg_mob else -220.0
	host.forge_drawer.offset_right = 280.0 if fg_mob else 220.0
	host.forge_drawer.offset_top = 134.0 if fg_mob else 192.0
	host.forge_drawer.offset_bottom = 610.0 if fg_mob else 520.0
	host.forge_drawer.mouse_filter = Control.MOUSE_FILTER_STOP
	var fg_style := StyleBoxFlat.new()
	fg_style.bg_color = Color(0.05, 0.09, 0.14, 0.95)
	fg_style.border_width_left = 2
	fg_style.border_width_top = 2
	fg_style.border_width_right = 2
	fg_style.border_width_bottom = 2
	fg_style.border_color = Color("ffd859")
	fg_style.corner_radius_top_left = 14
	fg_style.corner_radius_top_right = 14
	fg_style.corner_radius_bottom_left = 14
	fg_style.corner_radius_bottom_right = 14
	fg_style.content_margin_left = 16 if fg_mob else 14
	fg_style.content_margin_right = 16 if fg_mob else 14
	fg_style.content_margin_top = 12 if fg_mob else 10
	fg_style.content_margin_bottom = 12 if fg_mob else 10
	host.forge_drawer.add_theme_stylebox_override("panel", fg_style)
	host.forge_drawer.visible = false
	host.hud_safe.add_child(host.forge_drawer)

	var fg_vbox := VBoxContainer.new()
	fg_vbox.add_theme_constant_override("separation", 8 if fg_mob else 6)
	host.forge_drawer.add_child(fg_vbox)

	var fg_hdr := HBoxContainer.new()
	fg_hdr.add_theme_constant_override("separation", 8)
	fg_vbox.add_child(fg_hdr)
	host.forge_points_label = ui.make_label("TANK FORGE  •  5 UP", 19 if fg_mob else 16, Color("ffd859"))
	host.forge_points_label.add_theme_font_override("font", bold_font)
	host.forge_points_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fg_hdr.add_child(host.forge_points_label)
	var fg_close_btn := Button.new()
	fg_close_btn.text = "X"
	fg_close_btn.custom_minimum_size = Vector2(44, 44) if fg_mob else Vector2(32, 28)
	fg_close_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(fg_close_btn, "btn_steel", "btn_steel_hover", bold_font, 16 if fg_mob else 13, Color("dce7ef"), 8.0, 6.0, 2.0, 1.0)
	fg_close_btn.pressed.connect(host._toggle_forge_drawer)
	fg_hdr.add_child(fg_close_btn)

	host.forge_rows.clear()
	for si in range(host.UpgradeSystem.STAT_COUNT):
		var smeta: Dictionary = host.UpgradeSystem.STAT_META[si]
		var scol: Color = Color(str(smeta["color"]))
		var rbox := HBoxContainer.new()
		rbox.add_theme_constant_override("separation", 10 if fg_mob else 8)
		fg_vbox.add_child(rbox)
		var lbl_col := VBoxContainer.new()
		lbl_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl_col.add_theme_constant_override("separation", 1)
		rbox.add_child(lbl_col)
		var name_l: Label = ui.make_label("[%s] %s" % [str(smeta["key"]), str(smeta["label"])], 17 if fg_mob else 15, scol)
		name_l.add_theme_font_override("font", bold_font)
		lbl_col.add_child(name_l)
		var desc_l: Label = ui.make_label(str(smeta["desc"]), 13 if fg_mob else 11, Color("b9cad6"))
		desc_l.add_theme_font_override("font", body_font)
		lbl_col.add_child(desc_l)
		var pips_row := HBoxContainer.new()
		pips_row.add_theme_constant_override("separation", 4 if fg_mob else 3)
		pips_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		rbox.add_child(pips_row)
		var pips: Array[ColorRect] = []
		for _pi in range(host.UpgradeSystem.MAX_LEVEL):
			var pip := ColorRect.new()
			pip.custom_minimum_size = Vector2(20, 18) if fg_mob else Vector2(15, 14)
			pip.color = Color(0.16, 0.22, 0.28, 0.85)
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pips_row.add_child(pip)
			pips.append(pip)
		var plus_btn := Button.new()
		plus_btn.text = "+"
		plus_btn.custom_minimum_size = Vector2(56, 46) if fg_mob else Vector2(42, 34)
		plus_btn.focus_mode = Control.FOCUS_NONE
		ui._style_ui_btn(plus_btn, "btn_cyan", "btn_cyan_hover", bold_font, 22 if fg_mob else 17, Color("f0fcff"), 8.0, 6.0, 2.0, 1.0)
		var stat_cap: int = si
		plus_btn.pressed.connect(func() -> void:
			host._request_forge_upgrade(stat_cap)
		)
		rbox.add_child(plus_btn)
		host.forge_rows.append({
			"name": name_l, "desc": desc_l, "pips": pips, "btn": plus_btn, "color": scol
		})

	host.forge_prep_ready_btn = Button.new()
	host.forge_prep_ready_btn.text = "READY TO FIGHT"
	host.forge_prep_ready_btn.custom_minimum_size = Vector2(0, 44 if fg_mob else 36)
	host.forge_prep_ready_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.forge_prep_ready_btn, "btn_green", "btn_green_hover", bold_font, 16 if fg_mob else 14, Color("f4fff7"), 10.0, 12.0, 4.0)
	host.forge_prep_ready_btn.pressed.connect(host._toggle_prep_ready)
	host.forge_prep_ready_btn.visible = false
	fg_vbox.add_child(host.forge_prep_ready_btn)

	host.forge_practice_row = HBoxContainer.new()
	host.forge_practice_row.add_theme_constant_override("separation", 8)
	host.forge_practice_row.alignment = BoxContainer.ALIGNMENT_CENTER
	host.forge_practice_row.visible = false
	fg_vbox.add_child(host.forge_practice_row)
	var fg_add_btn := Button.new()
	fg_add_btn.text = "+5 UP (TEST)"
	fg_add_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(fg_add_btn, "btn_amber", "btn_amber_hover", bold_font, 12, Color("fff8dc"), 8.0, 10.0, 3.0, 1.0)
	fg_add_btn.pressed.connect(host._request_forge_practice_up)
	host.forge_practice_row.add_child(fg_add_btn)
	var fg_rst_btn := Button.new()
	fg_rst_btn.text = "RESET BUILD"
	fg_rst_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(fg_rst_btn, "btn_steel", "btn_steel_hover", bold_font, 12, Color("ff9d91"), 8.0, 10.0, 3.0, 1.0)
	fg_rst_btn.pressed.connect(host._request_forge_reset)
	host.forge_practice_row.add_child(fg_rst_btn)

	# Spectator camera bar (positioned cleanly above minimap while dead / waiting to respawn)
	host.spectate_bar = HBoxContainer.new()
	host.spectate_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	host.spectate_bar.offset_left = -270
	host.spectate_bar.offset_right = 270
	host.spectate_bar.offset_top = -226
	host.spectate_bar.offset_bottom = -180
	host.spectate_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	host.spectate_bar.add_theme_constant_override("separation", 10)
	host.spectate_bar.visible = false
	host.hud_safe.add_child(host.spectate_bar)

	var spec_prev_btn := Button.new()
	spec_prev_btn.text = "< PREV"
	spec_prev_btn.custom_minimum_size = Vector2(96, 44)
	spec_prev_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(spec_prev_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
	spec_prev_btn.pressed.connect(host._cycle_spectate.bind(-1))
	host.spectate_bar.add_child(spec_prev_btn)

	var spec_pill := PanelContainer.new()
	spec_pill.custom_minimum_size = Vector2(280, 44)
	var sp_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.10, 0.17, 0.90))
	sp_style.border_width_left = 1
	sp_style.border_width_top = 1
	sp_style.border_width_right = 1
	sp_style.border_width_bottom = 1
	sp_style.border_color = Color(1.0, 0.85, 0.35, 0.55)
	sp_style.content_margin_left = 12
	sp_style.content_margin_right = 12
	spec_pill.add_theme_stylebox_override("panel", sp_style)
	host.spectate_bar.add_child(spec_pill)

	host.spectate_label = ui.make_label("SPECTATING", 15, Color("ffd859"))
	host.spectate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.spectate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.spectate_label.add_theme_font_override("font", bold_font)
	spec_pill.add_child(host.spectate_label)

	var spec_next_btn := Button.new()
	spec_next_btn.text = "NEXT >"
	spec_next_btn.custom_minimum_size = Vector2(96, 44)
	spec_next_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(spec_next_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
	spec_next_btn.pressed.connect(host._cycle_spectate.bind(1))
	host.spectate_bar.add_child(spec_next_btn)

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
		if (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			host.minimap_overlay.accept_event()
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

	var show_touch_sticks: bool = host._is_touch_ui()
	host.local_drive = Control.new()
	host.local_drive.set_script(joystick_script)
	host.local_drive.set("align_right", false)
	host.local_drive.set("touch_guard", host._is_stick_touch_blocked)
	host.local_drive.anchor_left = 0.0
	host.local_drive.anchor_right = 0.30
	host.local_drive.anchor_top = 0.52
	host.local_drive.anchor_bottom = 1.0
	host.local_drive.offset_left = 8.0
	host.local_drive.offset_right = 0.0
	host.local_drive.offset_top = 0.0
	host.local_drive.offset_bottom = -8.0
	host.local_drive.visible = show_touch_sticks
	host.hud_safe.add_child(host.local_drive)

	host.local_aim = Control.new()
	host.local_aim.set_script(joystick_script)
	host.local_aim.set("align_right", true)
	host.local_aim.set("touch_guard", host._is_stick_touch_blocked)
	host.local_aim.anchor_left = 0.70
	host.local_aim.anchor_top = 0.52
	host.local_aim.anchor_right = 1.0
	host.local_aim.anchor_bottom = 1.0
	host.local_aim.offset_left = 0.0
	host.local_aim.offset_right = -8.0
	host.local_aim.offset_top = 0.0
	host.local_aim.offset_bottom = -8.0
	host.local_aim.visible = show_touch_sticks
	host.hud_safe.add_child(host.local_aim)

	var fire_btn_script: Script = preload("res://scripts/fire_button.gd")
	host.fire_button = Control.new()
	host.fire_button.name = "FireButton"
	host.fire_button.set_script(fire_btn_script)
	host.fire_button.set("touch_guard", func(_pos: Vector2) -> bool:
		return host.ScopeController.is_blocking_ui_open(host)
	)
	host.fire_button.anchor_left = 1.0
	host.fire_button.anchor_right = 1.0
	host.fire_button.anchor_top = 1.0
	host.fire_button.anchor_bottom = 1.0
	host.fire_button.offset_left = -304.0
	host.fire_button.offset_right = -212.0
	host.fire_button.offset_top = -308.0
	host.fire_button.offset_bottom = -216.0
	host.fire_button.visible = false
	host.hud_safe.add_child(host.fire_button)

	host.dash_button = Button.new()
	host.dash_button.text = "DASH"
	host.dash_button.anchor_left = 1.0
	host.dash_button.anchor_right = 1.0
	host.dash_button.anchor_top = 1.0
	host.dash_button.anchor_bottom = 1.0
	host.dash_button.offset_left = -110.0
	host.dash_button.offset_right = -24.0
	host.dash_button.offset_top = -442.0
	host.dash_button.offset_bottom = -356.0
	host.dash_button.focus_mode = Control.FOCUS_NONE
	var dash_circ_norm := StyleBoxFlat.new()
	dash_circ_norm.bg_color = Color(0.05, 0.16, 0.25, 0.90)
	dash_circ_norm.border_color = Color("52e5ff")
	dash_circ_norm.border_width_left = 3
	dash_circ_norm.border_width_top = 3
	dash_circ_norm.border_width_right = 3
	dash_circ_norm.border_width_bottom = 3
	dash_circ_norm.corner_radius_top_left = 999
	dash_circ_norm.corner_radius_top_right = 999
	dash_circ_norm.corner_radius_bottom_left = 999
	dash_circ_norm.corner_radius_bottom_right = 999
	dash_circ_norm.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	dash_circ_norm.shadow_size = 6
	var dash_circ_hover := dash_circ_norm.duplicate() as StyleBoxFlat
	dash_circ_hover.bg_color = Color(0.09, 0.24, 0.36, 0.95)
	dash_circ_hover.border_color = Color("99f4ff")
	var dash_circ_press := dash_circ_norm.duplicate() as StyleBoxFlat
	dash_circ_press.bg_color = Color(0.14, 0.34, 0.48, 0.98)
	dash_circ_press.border_color = Color.WHITE
	host.dash_button.add_theme_stylebox_override("normal", dash_circ_norm)
	host.dash_button.add_theme_stylebox_override("hover", dash_circ_hover)
	host.dash_button.add_theme_stylebox_override("pressed", dash_circ_press)
	host.dash_button.add_theme_stylebox_override("focus", dash_circ_norm)
	host.dash_button.add_theme_font_override("font", bold_font)
	host.dash_button.add_theme_font_size_override("font_size", 16)
	host.dash_button.add_theme_color_override("font_color", Color("f0fcff"))
	host.dash_button.add_theme_color_override("font_hover_color", Color.WHITE)
	host.dash_button.add_theme_color_override("font_pressed_color", Color.WHITE)
	host.dash_button.set_meta("cd_ratio", 1.0)
	host.dash_button.set_meta("cd_ready", true)
	var dash_ring := Control.new()
	dash_ring.set_anchors_preset(Control.PRESET_FULL_RECT)
	dash_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dash_ring.draw.connect(func() -> void:
		var sz: Vector2 = dash_ring.size
		var rad: float = minf(sz.x, sz.y) * 0.5 - 4.0
		if rad <= 4.0:
			return
		var ctr: Vector2 = sz * 0.5
		var ratio: float = clampf(float(host.dash_button.get_meta("cd_ratio", 1.0)), 0.0, 1.0)
		var is_rdy: bool = bool(host.dash_button.get_meta("cd_ready", true))
		var ab_col: Color = host.dash_button.get_meta("ability_color", Color("52e5ff"))
		var ready_p: float = clampf(float(host.dash_ready_pulse) / 0.55, 0.0, 1.0)
		if is_rdy:
			dash_ring.draw_arc(ctr, rad, 0.0, TAU, 36, Color(ab_col.r, ab_col.g, ab_col.b, 0.58 + ready_p * 0.38), 3.4 + ready_p * 2.4, true)
			if ready_p > 0.02:
				var halo_r: float = rad + (1.0 - ready_p) * 14.0
				dash_ring.draw_arc(ctr, halo_r, 0.0, TAU, 36, Color(ab_col.r, ab_col.g, ab_col.b, ready_p * 0.85), 3.0, true)
		else:
			dash_ring.draw_arc(ctr, rad, 0.0, TAU, 36, Color(0.08, 0.14, 0.20, 0.70), 4.0, true)
			if ratio > 0.01:
				dash_ring.draw_arc(ctr, rad, -PI * 0.5, -PI * 0.5 + TAU * ratio, 36, ab_col, 4.0, true)
	)
	host.dash_button.add_child(dash_ring)
	host.dash_button.set_meta("ring_overlay", dash_ring)
	host.dash_button.pressed.connect(host._trigger_dash)
	host.hud_safe.add_child(host.dash_button)

	host.scope_button = Button.new()
	host.scope_button.name = "ScopeButton"
	host.scope_button.text = ""
	host.scope_button.toggle_mode = true
	host.scope_button.anchor_left = 1.0
	host.scope_button.anchor_right = 1.0
	host.scope_button.anchor_top = 1.0
	host.scope_button.anchor_bottom = 1.0
	host.scope_button.offset_left = -104.0
	host.scope_button.offset_right = -30.0
	host.scope_button.offset_top = -528.0
	host.scope_button.offset_bottom = -454.0
	host.scope_button.focus_mode = Control.FOCUS_NONE
	var scope_circ_norm := StyleBoxFlat.new()
	scope_circ_norm.bg_color = Color(0.06, 0.13, 0.20, 0.88)
	scope_circ_norm.border_color = Color("ffcf70")
	scope_circ_norm.border_width_left = 3
	scope_circ_norm.border_width_top = 3
	scope_circ_norm.border_width_right = 3
	scope_circ_norm.border_width_bottom = 3
	scope_circ_norm.corner_radius_top_left = 999
	scope_circ_norm.corner_radius_top_right = 999
	scope_circ_norm.corner_radius_bottom_left = 999
	scope_circ_norm.corner_radius_bottom_right = 999
	scope_circ_norm.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	scope_circ_norm.shadow_size = 6
	var scope_circ_hover := scope_circ_norm.duplicate() as StyleBoxFlat
	scope_circ_hover.bg_color = Color(0.12, 0.21, 0.30, 0.94)
	scope_circ_hover.border_color = Color("ffe89e")
	var scope_circ_press := scope_circ_norm.duplicate() as StyleBoxFlat
	scope_circ_press.bg_color = Color(0.32, 0.22, 0.05, 0.95)
	scope_circ_press.border_color = Color("fff0a6")
	host.scope_button.add_theme_stylebox_override("normal", scope_circ_norm)
	host.scope_button.add_theme_stylebox_override("hover", scope_circ_hover)
	host.scope_button.add_theme_stylebox_override("pressed", scope_circ_press)
	host.scope_button.add_theme_stylebox_override("hover_pressed", scope_circ_press)
	host.scope_button.add_theme_stylebox_override("focus", scope_circ_norm)
	var scope_icon := Control.new()
	scope_icon.set_anchors_preset(Control.PRESET_FULL_RECT)
	scope_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scope_icon.draw.connect(func() -> void:
		var sz: Vector2 = scope_icon.size
		var min_d: float = minf(sz.x, sz.y)
		if min_d <= 12.0:
			return
		var ctr: Vector2 = sz * 0.5
		var active: bool = bool(host.scope_active)
		var ring_r: float = min_d * 0.29
		var tick_out: float = min_d * 0.38
		var tick_in: float = min_d * 0.14
		var col: Color = Color("fff3b0") if active else Color("ffcf70")
		var stroke: float = maxf(2.0, min_d * 0.036)
		if active:
			scope_icon.draw_arc(ctr, min_d * 0.43, 0.0, TAU, 36, Color(1.0, 0.90, 0.48, 0.55), stroke * 1.1, true)
		scope_icon.draw_arc(ctr, ring_r, 0.0, TAU, 36, col, stroke, true)
		# 4 cardinal crosshair ticks with clean center gap
		scope_icon.draw_line(ctr + Vector2(0.0, -tick_out), ctr + Vector2(0.0, -tick_in), col, stroke, true)
		scope_icon.draw_line(ctr + Vector2(0.0, tick_in), ctr + Vector2(0.0, tick_out), col, stroke, true)
		scope_icon.draw_line(ctr + Vector2(-tick_out, 0.0), ctr + Vector2(-tick_in, 0.0), col, stroke, true)
		scope_icon.draw_line(ctr + Vector2(tick_in, 0.0), ctr + Vector2(tick_out, 0.0), col, stroke, true)
		scope_icon.draw_circle(ctr, maxf(2.4, min_d * 0.045), Color("ff6b4a") if active else col)
	)
	host.scope_button.add_child(scope_icon)
	host.scope_button.set_meta("icon_overlay", scope_icon)
	host.scope_button.toggled.connect(func(on: bool) -> void:
		host._set_scope(on)
		host._play_sound("ui_click", 0.06 if on else -0.04)
	)
	host.hud_safe.add_child(host.scope_button)

	var chat_ico_tex: Texture2D = load("res://assets/ui/icon_chat.svg") as Texture2D
	host.chat_button = Button.new()
	host.chat_button.text = ""
	host.chat_button.icon = chat_ico_tex
	host.chat_button.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.chat_button.expand_icon = true
	host.chat_button.tooltip_text = "Quick Chat"
	host.chat_button.toggle_mode = true
	host.chat_button.anchor_left = 1.0
	host.chat_button.anchor_right = 1.0
	host.chat_button.anchor_top = 0.0
	host.chat_button.anchor_bottom = 0.0
	host.chat_button.offset_left = -144.0
	host.chat_button.offset_right = -88.0
	host.chat_button.offset_top = 20.0
	host.chat_button.offset_bottom = 76.0
	host.chat_button.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.chat_button, "btn_steel", "btn_steel_hover", bold_font, 20, Color("ffe59e"), 10.0, 10.0, 4.0)
	host.hud_safe.add_child(host.chat_button)

	host.quick_chat_bar = PanelContainer.new()
	host.quick_chat_bar.anchor_left = 0.5
	host.quick_chat_bar.anchor_right = 0.5
	host.quick_chat_bar.anchor_top = 0.0
	host.quick_chat_bar.anchor_bottom = 0.0
	host.quick_chat_bar.offset_left = -290.0
	host.quick_chat_bar.offset_right = 290.0
	host.quick_chat_bar.offset_top = 148.0
	host.quick_chat_bar.offset_bottom = 204.0
	host.quick_chat_bar.mouse_filter = Control.MOUSE_FILTER_STOP
	var qcb_style: StyleBoxFlat = ui.panel_style(Color(0.04, 0.09, 0.15, 0.94))
	qcb_style.content_margin_left = 8
	qcb_style.content_margin_right = 8
	qcb_style.content_margin_top = 6
	qcb_style.content_margin_bottom = 6
	host.quick_chat_bar.add_theme_stylebox_override("panel", qcb_style)
	host.quick_chat_bar.visible = false
	host.hud_safe.add_child(host.quick_chat_bar)
	var qc_row := HBoxContainer.new()
	qc_row.add_theme_constant_override("separation", 6)
	host.quick_chat_bar.add_child(qc_row)
	for qidx in range(host.QUICK_CHAT_MESSAGES.size()):
		var qdef: Dictionary = host.QUICK_CHAT_MESSAGES[qidx]
		var qb := Button.new()
		qb.text = "[%d] %s" % [qidx + 1, str(qdef["label"])]
		qb.custom_minimum_size = Vector2(88, 36)
		qb.focus_mode = Control.FOCUS_NONE
		ui._style_ui_btn(qb, "chip_default", "chip_hover", bold_font, 13, Color(str(qdef["color"])), 10.0, 6.0, 2.0, 1.02)
		var captured_qidx: int = qidx
		qb.pressed.connect(func() -> void:
			host._send_quick_chat(captured_qidx)
		)
		qc_row.add_child(qb)
	host.chat_button.toggled.connect(func(enabled: bool) -> void:
		host.quick_chat_bar.visible = enabled
		host.chat_button.text = "✕" if enabled else ""
		host.chat_button.icon = null if enabled else chat_ico_tex
	)

	# Keep full-screen overlays and respawn class bar above HUD buttons & joysticks so taps are never swallowed
	host.hud_safe.move_child(host.respawn_class_bar, host.hud_safe.get_child_count() - 1)
	host.hud_safe.move_child(host.scoreboard_overlay, host.hud_safe.get_child_count() - 1)
	host.hud_safe.move_child(host.minimap_overlay, host.hud_safe.get_child_count() - 1)
	return hdr_col


static func build_end_panel_and_scrim(host: Node, bold_font: Font, body_font: Font, hdr_col: Color) -> Dictionary:
	var ui = host.HudBuilder
	host.end_panel = PanelContainer.new()
	host.end_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.end_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.end_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.end_panel.offset_left = -420
	host.end_panel.offset_right = 420
	host.end_panel.offset_top = 0
	host.end_panel.offset_bottom = 0
	host.end_panel.custom_minimum_size = Vector2(840, 0)
	var end_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.09, 0.15, 0.97))
	end_style.corner_radius_top_left = 18
	end_style.corner_radius_top_right = 18
	end_style.corner_radius_bottom_left = 18
	end_style.corner_radius_bottom_right = 18
	end_style.border_width_left = 2
	end_style.border_width_top = 2
	end_style.border_width_right = 2
	end_style.border_width_bottom = 2
	end_style.border_color = Color("ffcf70")
	end_style.content_margin_left = 22
	end_style.content_margin_right = 22
	end_style.content_margin_top = 18
	end_style.content_margin_bottom = 18
	# Keep Forge upgrade drawer above touch sticks so tapping + upgrades never hits local_aim
	if is_instance_valid(host.forge_drawer):
		host.hud_safe.move_child(host.forge_drawer, host.hud_safe.get_child_count() - 1)
	if is_instance_valid(host.prep_banner):
		host.hud_safe.move_child(host.prep_banner, host.hud_safe.get_child_count() - 1)
	# Keep hamburger menu button and dropdown above combat HUD controls (scope/dash/chat/sticks/forge)
	# because Godot 4 hit-tests Controls by scene tree order, not z_index.
	if is_instance_valid(host.hud_menu_btn):
		host.hud_safe.move_child(host.hud_menu_btn, host.hud_safe.get_child_count() - 1)
	if is_instance_valid(host.hud_menu_panel):
		host.hud_safe.move_child(host.hud_menu_panel, host.hud_safe.get_child_count() - 1)

	# Shared full-screen backdrop scrim for all hud_safe modals (end_panel, lobby_panel, leave_confirm_panel, leaderboard_panel)
	var hud_modal_scrim := ColorRect.new()
	hud_modal_scrim.name = "HudModalBackdropScrim"
	hud_modal_scrim.color = Color(0.02, 0.04, 0.07, 0.72)
	hud_modal_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_modal_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	hud_modal_scrim.visible = false
	host.hud_safe.add_child(hud_modal_scrim)

	host.end_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	host.end_panel.add_theme_stylebox_override("panel", end_style)
	host.end_panel.visible = false
	host.hud_safe.add_child(host.end_panel)
	var end_stack := VBoxContainer.new()
	end_stack.add_theme_constant_override("separation", 10)
	host.end_panel.add_child(end_stack)
	host.result_label = ui.make_label("ROUND OVER", 34, Color("ffcf70"))
	host.result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.result_label.add_theme_font_override("font", bold_font)
	end_stack.add_child(host.result_label)
	host.end_subtitle_label = ui.make_label("", 16, Color("a9cae0"))
	host.end_subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.end_subtitle_label.add_theme_font_override("font", body_font)
	end_stack.add_child(host.end_subtitle_label)
	var end_div := ColorRect.new()
	end_div.custom_minimum_size = Vector2(0, 2)
	end_div.color = Color(1.0, 0.81, 0.44, 0.30)
	end_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_stack.add_child(end_div)

	var ehdr_panel := PanelContainer.new()
	ehdr_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ehdr_style := StyleBoxFlat.new()
	ehdr_style.bg_color = Color(0.08, 0.15, 0.23, 0.95)
	ehdr_style.corner_radius_top_left = 8
	ehdr_style.corner_radius_top_right = 8
	ehdr_style.corner_radius_bottom_left = 8
	ehdr_style.corner_radius_bottom_right = 8
	ehdr_style.content_margin_left = 15
	ehdr_style.content_margin_right = 12
	ehdr_style.content_margin_top = 6
	ehdr_style.content_margin_bottom = 6
	ehdr_panel.add_theme_stylebox_override("panel", ehdr_style)
	end_stack.add_child(ehdr_panel)
	var ehdr_row := HBoxContainer.new()
	ehdr_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ehdr_row.add_theme_constant_override("separation", 8)
	ehdr_panel.add_child(ehdr_row)
	ehdr_row.add_child(ui._make_col_label("#", 13, hdr_col, 28.0, HORIZONTAL_ALIGNMENT_CENTER))
	ehdr_row.add_child(ui._make_col_label("PLAYER", 13, hdr_col, 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
	ehdr_row.add_child(ui._make_col_label("K/D", 13, Color("ffd875"), 56.0, HORIZONTAL_ALIGNMENT_CENTER))
	ehdr_row.add_child(ui._make_col_label("DMG", 13, Color("ffae5c"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT))
	ehdr_row.add_child(ui._make_col_label("TAKEN", 13, Color("ff8590"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT))
	ehdr_row.add_child(ui._make_col_label("HEALED", 13, Color("6ef0a8"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT))
	ehdr_row.add_child(ui._make_col_label("REMATCH", 13, hdr_col, 86.0, HORIZONTAL_ALIGNMENT_RIGHT))

	var end_rows_box := VBoxContainer.new()
	end_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_rows_box.add_theme_constant_override("separation", 6)
	end_stack.add_child(end_rows_box)
	host.end_rows.clear()
	for _ei in range(host.MAX_CLIENTS):
		var erow_panel := PanelContainer.new()
		erow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		erow_panel.visible = false
		var erow_style: StyleBoxFlat = ui._make_scoreboard_row_style(Color(0.07, 0.13, 0.20, 0.90), Color(0.45, 0.65, 0.78, 0.45))
		erow_panel.add_theme_stylebox_override("panel", erow_style)
		end_rows_box.add_child(erow_panel)
		var erow_hbox := HBoxContainer.new()
		erow_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		erow_hbox.add_theme_constant_override("separation", 8)
		erow_panel.add_child(erow_hbox)
		var erank: Label = ui._make_col_label("1", 15, Color("ffd166"), 28.0, HORIZONTAL_ALIGNMENT_CENTER)
		erow_hbox.add_child(erank)
		var epcell := HBoxContainer.new()
		epcell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		epcell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		epcell.add_theme_constant_override("separation", 8)
		erow_hbox.add_child(epcell)
		var esw := Panel.new()
		esw.custom_minimum_size = Vector2(11, 11)
		esw.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		esw.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var esw_st := StyleBoxFlat.new()
		esw_st.bg_color = Color("ffd166")
		esw_st.corner_radius_top_left = 6
		esw_st.corner_radius_top_right = 6
		esw_st.corner_radius_bottom_left = 6
		esw_st.corner_radius_bottom_right = 6
		esw.add_theme_stylebox_override("panel", esw_st)
		epcell.add_child(esw)
		var ename: Label = ui._make_col_label("PLAYER", 15, Color("f3f7fa"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		epcell.add_child(ename)
		var ekd: Label = ui._make_col_label("0 / 0", 15, Color("ffe08a"), 56.0, HORIZONTAL_ALIGNMENT_CENTER)
		var edmg: Label = ui._make_col_label("0", 15, Color("ffae5c"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var etaken: Label = ui._make_col_label("0", 15, Color("ff8590"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var ehealed: Label = ui._make_col_label("0", 15, Color("6ef0a8"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var eready: Label = ui._make_col_label("WAITING", 13, Color("8fa8ba"), 86.0, HORIZONTAL_ALIGNMENT_RIGHT)
		erow_hbox.add_child(ekd)
		erow_hbox.add_child(edmg)
		erow_hbox.add_child(etaken)
		erow_hbox.add_child(ehealed)
		erow_hbox.add_child(eready)
		host.end_rows.append({
			"panel": erow_panel, "style": erow_style, "swatch_style": esw_st,
			"rank": erank, "name": ename, "kd": ekd, "dmg": edmg, "taken": etaken, "healed": ehealed, "ready": eready
		})

	host.end_mvp_label = ui.make_label("", 15, Color("ffd859"))
	host.end_mvp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.end_mvp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.end_mvp_label.add_theme_font_override("font", bold_font)
	host.end_mvp_label.visible = false
	end_stack.add_child(host.end_mvp_label)
	host.end_ready_label = ui.make_label("Ready: 0 / 0", 14, Color("9fc1d6"))
	host.end_ready_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_stack.add_child(host.end_ready_label)
	var end_cfg_row := HBoxContainer.new()
	end_cfg_row.add_theme_constant_override("separation", 8)
	end_stack.add_child(end_cfg_row)
	host.end_mode_btn = Button.new()
	host.end_mode_btn.text = "MODE: FFA"
	host.end_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.end_mode_btn.custom_minimum_size.y = 44
	host.end_mode_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.end_mode_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_mode_btn.pressed.connect(host._cycle_game_mode)
	end_cfg_row.add_child(host.end_mode_btn)
	host.end_bots_btn = Button.new()
	host.end_bots_btn.text = "BOTS: OFF"
	host.end_bots_btn.custom_minimum_size = Vector2(120, 44)
	host.end_bots_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.end_bots_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_bots_btn.pressed.connect(host._cycle_bot_count)
	end_cfg_row.add_child(host.end_bots_btn)
	host.end_bdiff_btn = Button.new()
	host.end_bdiff_btn.text = "AI: HARD"
	host.end_bdiff_btn.custom_minimum_size = Vector2(124, 44)
	host.end_bdiff_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.end_bdiff_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_bdiff_btn.pressed.connect(host._cycle_bot_difficulty)
	end_cfg_row.add_child(host.end_bdiff_btn)
	host.end_powerup_btn = Button.new()
	host.end_powerup_btn.text = "PU: NORMAL"
	host.end_powerup_btn.custom_minimum_size = Vector2(142, 44)
	host.end_powerup_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.end_powerup_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_powerup_btn.pressed.connect(host._cycle_powerup_freq)
	end_cfg_row.add_child(host.end_powerup_btn)
	host.end_class_btn = Button.new()
	host.end_class_btn.text = "CLASS: MEDIUM"
	host.end_class_btn.custom_minimum_size = Vector2(166, 44)
	host.end_class_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.end_class_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_class_btn.pressed.connect(host._open_class_picker)
	end_cfg_row.add_child(host.end_class_btn)
	var end_btns := HBoxContainer.new()
	end_btns.add_theme_constant_override("separation", 8)
	end_stack.add_child(end_btns)
	host.rematch_btn = Button.new()
	host.rematch_btn.text = "READY FOR REMATCH"
	host.rematch_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.rematch_btn.custom_minimum_size.y = 54
	host.rematch_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.rematch_btn, "btn_green", "btn_green_hover", bold_font, 19, Color.WHITE, 16.0, 14.0, 6.0)
	host.rematch_btn.pressed.connect(host._vote_rematch)
	end_btns.add_child(host.rematch_btn)
	host.end_lobby_btn = Button.new()
	host.end_lobby_btn.text = "LOBBY"
	host.end_lobby_btn.custom_minimum_size = Vector2(126, 54)
	host.end_lobby_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.end_lobby_btn, "btn_amber", "btn_amber_hover", bold_font, 17, Color("fff6dc"), 12.0, 10.0, 4.0)
	host.end_lobby_btn.pressed.connect(host._request_open_lobby)
	end_btns.add_child(host.end_lobby_btn)
	var end_lb_btn := Button.new()
	end_lb_btn.text = "RANKS"
	end_lb_btn.custom_minimum_size = Vector2(120, 54)
	end_lb_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(end_lb_btn, "btn_cyan", "btn_cyan_hover", bold_font, 17, Color("f0fcff"), 12.0, 10.0, 4.0)
	end_lb_btn.pressed.connect(host._open_leaderboard)
	end_btns.add_child(end_lb_btn)
	var end_leave_btn := Button.new()
	end_leave_btn.text = "LEAVE"
	end_leave_btn.custom_minimum_size = Vector2(114, 54)
	end_leave_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(end_leave_btn, "btn_steel", "btn_steel_hover", bold_font, 17, Color("ffb3b3"), 12.0, 10.0, 4.0)
	end_leave_btn.pressed.connect(host._connect_or_disconnect)
	end_btns.add_child(end_leave_btn)
	return {"end_style": end_style, "hud_modal_scrim": hud_modal_scrim}


static func update_hud(host: Node) -> void:
	if not host.connected or host.current_result.is_empty():
		return
	var players_data: Dictionary = host.current_result.get("p", {})
	var is_active: bool = host.current_result.get("active", false)
	var is_done: bool = host.current_result.get("finished", false)
	var remain: int = int(ceilf(float(host.current_result.get("time", host.ROUND_LENGTH))))
	var cur_mode: String = str(host.current_result.get("mode", "ffa"))
	var in_lobby: bool = bool(host.current_result.get("lobby", false))
	var ts_arr: Array = host.current_result.get("ts", [float(host.current_result.get("ts1", 0.0)), float(host.current_result.get("ts2", 0.0)), 0.0, 0.0])
	var raw_tc_hud: int = int(host.current_result.get("tc", 0 if cur_mode == "forge" else 2))
	var tc_hud: int = clampi(raw_tc_hud, 2, host.ModeSystem.MAX_TEAMS)
	var is_tm_active_hud: bool = host.ModeSystem.is_team_active(cur_mode, raw_tc_hud)
	var is_forge_mode: bool = (cur_mode == "forge")
	var cur_crule_hud: String = str(host.current_result.get("crule", "all"))
	var can_pick_class: bool = host.ModeSystem.can_choose_class(cur_mode, cur_crule_hud)
	var tcols_hud: Array = host.current_result.get("tcol", host.ModeSystem.DEFAULT_TEAM_COLORS)
	var team_score_parts: Array[String] = []
	for ti in range(1, tc_hud + 1):
		var sc_i: int = int(round(float(ts_arr[ti - 1]))) if (ti - 1) < ts_arr.size() else 0
		team_score_parts.append("%s %d" % [host.ModeSystem.team_sector_name(ti, tcols_hud), sc_i])
	var team_score_str: String = " - ".join(team_score_parts)
	var cz_own: int = int(host.current_result.get("cz_own", 0))
	var mode_short: String = host.ModeSystem.mode_short(cur_mode)
	if is_done:
		host.timer_label.text = "MATCH FINISHED  |  %s" % mode_short
	elif in_lobby:
		host.timer_label.text = "MATCH LOBBY  |  %s" % mode_short
	elif not is_active:
		host.timer_label.text = "SOLO PRACTICE  |  %s" % (mode_short if is_forge_mode else ("FIRST TO %d" % host.SCORE_TO_WIN))
	elif cur_mode == "tdm" or cur_mode == "ctf" or cur_mode == "vip" or (is_forge_mode and is_tm_active_hud):
		host.timer_label.text = "%02d:%02d  |  %s" % [floori(float(remain) / 60.0), remain % 60, team_score_str]
	elif cur_mode == "capture":
		var ztxt: String = "NEUTRAL" if cz_own == 0 else ("CONTESTED" if cz_own < 0 else host.ModeSystem.team_sector_name(cz_own, tcols_hud))
		host.timer_label.text = "%02d:%02d  |  %s  •  %s" % [floori(float(remain) / 60.0), remain % 60, team_score_str, ztxt]
	elif is_forge_mode:
		host.timer_label.text = "%02d:%02d  |  FORGE  •  FIRST TO %d" % [floori(float(remain) / 60.0), remain % 60, host.ModeSystem.FORGE_FFA_SCORE_TO_WIN]
	else:
		host.timer_label.text = "%02d:%02d  |  FIRST TO %d" % [floori(float(remain) / 60.0), remain % 60, host.SCORE_TO_WIN]
	var my_id: int = host.multiplayer.get_unique_id()
	var my_fg_up: int = 0
	var my_fg_lvls: Array = [0, 0, 0, 0, 0, 0]
	var my_fg_es: int = 0
	var my_fg_esm: int = 0
	var my_fg_mhp: int = host.UpgradeSystem.BASE_HP
	if is_forge_mode and host.forge_states.has(my_id):
		var fg_rec: Variant = host.forge_states[my_id]
		if fg_rec is Array and (fg_rec as Array).size() >= 5:
			my_fg_up = int((fg_rec as Array)[0])
			if (fg_rec as Array)[1] is Array:
				my_fg_lvls = (fg_rec as Array)[1]
			my_fg_es = int((fg_rec as Array)[2])
			my_fg_esm = int((fg_rec as Array)[3])
			my_fg_mhp = maxi(1, int((fg_rec as Array)[4]))
	if players_data.has(my_id):
		var mine: Array = players_data[my_id]
		var my_cls: int = int(mine[24]) if mine.size() > 24 else 0
		var my_max_hp: int = my_fg_mhp if is_forge_mode else host.TankClasses.max_hp(my_cls)
		var low_hp_cut: int = int(round(float(my_max_hp) * 0.35))
		var tag_str: String = "FORGE" if is_forge_mode else host.TankClasses.class_short(my_cls)
		var shd_str: String = ("  +%d SHD" % my_fg_es) if (is_forge_mode and my_fg_es > 0) else ""
		var is_afk_spec: bool = int(host.local_afk_stage) == 2
		var is_afk_warn: bool = int(host.local_afk_stage) == 1 and int(mine[3]) > 0 and not is_done and not in_lobby
		if is_instance_valid(host.afk_warn_banner) and is_instance_valid(host.afk_warn_label):
			host.afk_warn_banner.visible = is_afk_warn
			if is_afk_warn:
				host.afk_warn_label.text = "AFK WARNING — MOVE OR SHOOT IN %ds" % maxi(1, int(host.local_afk_rem))
		host.health_label.text = "%d / %d HP%s  •  %s" % [int(mine[3]), my_max_hp, shd_str, tag_str]
		if int(mine[3]) <= 0 and not is_done:
			var rem_hp_s: float = maxf(float(mine[7]), 0.0)
			if is_afk_spec:
				host.health_label.text = "AFK SPECTATOR"
			elif rem_hp_s >= 900.0:
				host.health_label.text = "SPECTATING ROUND"
			else:
				host.health_label.text = "RESPAWN IN %.1f s" % rem_hp_s
		elif int(mine[3]) > 0 and float(mine[8]) > 0:
			host.health_label.text += " | SHIELD"
		host.health_bar.max_value = my_max_hp
		host.health_bar.value = int(mine[3])
		if is_instance_valid(host.shield_bar):
			var show_sbar: bool = is_forge_mode and my_fg_esm > 0 and int(mine[3]) > 0
			host.shield_bar.visible = show_sbar
			if show_sbar:
				host.shield_bar.max_value = my_fg_esm
				host.shield_bar.value = my_fg_es
		var fill: StyleBoxFlat = host.health_bar.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = Color("9bf3bd") if int(mine[3]) > low_hp_cut else Color("ff9d91")
		host.health_label.add_theme_color_override("font_color", Color("9bf3bd") if int(mine[3]) > low_hp_cut else Color("ff9d91"))
		var active_fx: String = str(mine[12]) if mine.size() > 12 else ""
		var active_fx_t: float = float(mine[13]) if mine.size() > 13 else 0.0
		if not active_fx.is_empty() and active_fx_t > 0.0 and int(mine[3]) > 0:
			var meta: Dictionary = host.BUBBLE_META.get(active_fx, host.BUBBLE_META["mystery"])
			host.effect_label.text = "%s  %.1fs" % [str(meta["hud"]), active_fx_t]
			host.effect_label.add_theme_color_override("font_color", meta["color"])
			host.effect_label.visible = true
		else:
			host.effect_label.visible = false
		if is_instance_valid(host.killer_banner) and is_instance_valid(host.killer_banner_label):
			if int(mine[3]) <= 0 and not is_done and not in_lobby:
				var rem_s: float = maxf(float(mine[7]), 0.0)
				var is_round_elim: bool = rem_s >= 900.0
				if is_afk_spec:
					host.killer_banner_label.text = "AFK — SPECTATING"
					var afk_detail: String = "MOVE OR SHOOT TO REJOIN"
					if int(host.local_afk_rem) > 0:
						afk_detail += "  •  KICK IN %ds" % int(host.local_afk_rem)
					if is_instance_valid(host.killer_recap_detail_label):
						host.killer_recap_detail_label.text = afk_detail
				else:
					if not host.killer_cam_name.is_empty():
						var cls_part: String = (" (%s)" % host.TankClasses.class_short(host.killer_cam_class)) if host.killer_cam_class >= 0 else ""
						host.killer_banner_label.text = "ELIMINATED BY %s%s" % [host.killer_cam_name, cls_part]
					else:
						host.killer_banner_label.text = "ELIMINATED"
					var detail_parts: Array[String] = []
					if host.killer_cam_dmg > 0:
						detail_parts.append("%d DMG" % host.killer_cam_dmg)
					if host.killer_cam_hp >= 0:
						detail_parts.append("%d HP LEFT" % host.killer_cam_hp)
					detail_parts.append("SPECTATING ROUND" if is_round_elim else ("READY — CONFIRM TANK" if (rem_s <= 0.0 and host.class_picker_deploy_hold) else ("RESPAWN IN %.1fs" % rem_s)))
					if is_instance_valid(host.killer_recap_detail_label):
						host.killer_recap_detail_label.text = "  •  ".join(detail_parts)
				host.killer_banner.visible = true
			else:
				host.killer_banner.visible = false
		if is_instance_valid(host.afk_rejoin_btn):
			host.afk_rejoin_btn.visible = is_afk_spec and int(mine[3]) <= 0 and not is_done and not in_lobby
		if is_instance_valid(host.death_change_tank_btn):
			var dead_can_swap: bool = can_pick_class and not is_afk_spec and int(mine[3]) <= 0 and not is_done and not in_lobby and not bool(host.get("tutorial_active")) and cur_mode != "lts"
			host.death_change_tank_btn.visible = dead_can_swap and not (is_instance_valid(host.class_picker_modal) and host.class_picker_modal.visible)
		if is_instance_valid(host.hud_menu_class_btn):
			host.hud_menu_class_btn.visible = can_pick_class and not is_done and not in_lobby and not bool(host.get("tutorial_active"))
		if is_instance_valid(host.respawn_class_bar):
			host.respawn_class_bar.visible = false
		if is_forge_mode and not is_done and not in_lobby:
			if int(mine[3]) <= 0:
				if my_fg_up > 0 and not host.forge_auto_opened_dead:
					host.forge_auto_opened_dead = true
					host.forge_drawer_open = true
			else:
				host.forge_auto_opened_dead = false
		if is_instance_valid(host.spectate_bar):
			var spec_id: int = host._resolve_spectate_target(my_id) if (int(mine[3]) <= 0 and not is_done and not in_lobby) else 0
			var show_spec: bool = spec_id != 0 and players_data.has(spec_id)
			host.spectate_bar.visible = show_spec
			if show_spec and is_instance_valid(host.spectate_label):
				var sp_entry: Array = players_data[spec_id]
				var sp_cls: int = int(sp_entry[24]) if sp_entry.size() > 24 else 0
				var sp_hp: int = int(sp_entry[3])
				var alive_sp: Array[int] = host._alive_spectate_ids(my_id)
				var sp_idx_s: String = "  [%d/%d]" % [alive_sp.find(spec_id) + 1, alive_sp.size()] if alive_sp.size() > 1 else ""
				host.spectate_label.text = "CAM: %s (%s) • %d HP%s" % [host._display_name(spec_id, sp_entry), host.TankClasses.class_short(sp_cls), sp_hp, sp_idx_s]
	else:
		host.health_label.text = "Joining the arena..."
		host.health_bar.value = 0
		if is_instance_valid(host.shield_bar):
			host.shield_bar.visible = false
		host.effect_label.visible = false
		if is_instance_valid(host.killer_banner):
			host.killer_banner.visible = false
		if is_instance_valid(host.death_change_tank_btn):
			host.death_change_tank_btn.visible = false
		if is_instance_valid(host.respawn_class_bar):
			host.respawn_class_bar.visible = false
	var human_cnt: int = int(host.current_result.get("humans", 1))
	var bcnt_now: int = int(host.current_result.get("bots", 0))
	var bdiff_now: int = int(host.current_result.get("bdiff", host.BotAI.DIFF_HARD))
	var bdiff_lbl: String = host.BotAI.diff_label(bdiff_now)
	if is_instance_valid(host.solo_practice_bar):
		host.solo_practice_bar.visible = false
	var sorted_ids: Array = players_data.keys()
	sorted_ids.sort_custom(func(a, b) -> bool:
		var ea: Array = players_data[a]
		var eb: Array = players_data[b]
		if int(ea[4]) != int(eb[4]):
			return int(ea[4]) > int(eb[4])
		var da: int = int(ea[16]) if ea.size() > 16 else 0
		var db: int = int(eb[16]) if eb.size() > 16 else 0
		if da != db:
			return da > db
		return int(ea[5]) < int(eb[5])
	)
	if is_instance_valid(host.scoreboard_header_meta):
		var mode_txt: String = "MATCH FINISHED" if is_done else ("SOLO PRACTICE" if not is_active else "%02d:%02d" % [floori(float(remain) / 60.0), remain % 60])
		host.scoreboard_header_meta.text = "%s  •  FIRST TO %d  •  %d/%d PLAYERS" % [mode_txt, host.SCORE_TO_WIN, sorted_ids.size(), host.MAX_CLIENTS]
	var lines: Array[String] = []
	var rank_colors: Array[Color] = [Color("ffd166"), Color("d8e3ec"), Color("e09f6d")]
	for idx in range(host.scoreboard_rows.size()):
		var row: Dictionary = host.scoreboard_rows[idx]
		var row_panel: PanelContainer = row["panel"]
		if idx >= sorted_ids.size():
			row_panel.visible = false
			continue
		row_panel.visible = true
		var id: int = int(sorted_ids[idx])
		var entry: Array = players_data[id]
		var slot_col: Color = host._tank_color_for(entry)
		var caption: String = host._display_name(id, entry)
		if id == my_id and caption != "YOU":
			caption += " (YOU)"
		var kills: int = int(entry[4])
		var deaths: int = int(entry[5])
		var hp_val: int = int(entry[3])
		var dmg_dealt: int = int(entry[16]) if entry.size() > 16 else 0
		var dmg_taken: int = int(entry[17]) if entry.size() > 17 else 0
		var healed: int = int(entry[18]) if entry.size() > 18 else 0
		var p_ping: int = int(entry[19]) if entry.size() > 19 else -1
		if id == my_id and p_ping < 0 and host.ping_ms >= 0:
			p_ping = host.ping_ms
		var alive: bool = hp_val > 0
		lines.append("%s  %d/%d" % [caption, kills, host.SCORE_TO_WIN])

		var is_me: bool = (id == my_id)
		var st: StyleBoxFlat = row["style"]
		if is_me:
			st.bg_color = Color(0.12, 0.24, 0.35, 0.96)
			st.border_color = Color("ffcf70")
			st.border_width_top = 1
			st.border_width_right = 1
			st.border_width_bottom = 1
		else:
			st.bg_color = Color(0.07, 0.13, 0.20, 0.90) if (idx % 2 == 0) else Color(0.055, 0.105, 0.165, 0.90)
			st.border_color = Color(slot_col.r, slot_col.g, slot_col.b, 0.65)
			st.border_width_top = 0
			st.border_width_right = 0
			st.border_width_bottom = 0
		row_panel.modulate = Color(1.0, 1.0, 1.0, 1.0 if alive else 0.72)

		var sw: StyleBoxFlat = row["swatch_style"]
		sw.bg_color = slot_col
		var rank_lbl: Label = row["rank"]
		rank_lbl.text = "%d" % (idx + 1)
		rank_lbl.add_theme_color_override("font_color", rank_colors[idx] if idx < rank_colors.size() else Color("8fa8ba"))
		var name_lbl: Label = row["name"]
		var sb_rk: String = host._rank_tag_for(entry)
		name_lbl.text = "%s %s" % [sb_rk, caption]
		name_lbl.add_theme_color_override("font_color", Color("ffdf8e") if is_me else Color("f3f7fa"))
		(row["kills"] as Label).text = "%d" % kills
		(row["deaths"] as Label).text = "%d" % deaths
		(row["dmg"] as Label).text = "%d" % dmg_dealt
		(row["taken"] as Label).text = "%d" % dmg_taken
		(row["healed"] as Label).text = "%d" % healed
		var status_lbl: Label = row["status"]
		if alive:
			status_lbl.text = "%d HP" % hp_val
			status_lbl.add_theme_color_override("font_color", Color("9bf3bd") if hp_val > 35 else Color("ff9d91"))
		else:
			status_lbl.text = "RESPAWN"
			status_lbl.add_theme_color_override("font_color", Color("ff7c7c"))
		var ping_lbl: Label = row["ping"]
		if id < 0:
			ping_lbl.text = "BOT"
			ping_lbl.add_theme_color_override("font_color", Color("7fd4ff"))
		elif p_ping >= 0:
			ping_lbl.text = "%d" % p_ping
			var pcol: Color = Color("6ef0a8") if p_ping < 65 else (Color("ffcf70") if p_ping <= 130 else Color("ff7c7c"))
			ping_lbl.add_theme_color_override("font_color", pcol)
		else:
			ping_lbl.text = "--"
			ping_lbl.add_theme_color_override("font_color", Color("7d95a6"))
	if is_instance_valid(host.scoreboard_empty_label):
		host.scoreboard_empty_label.visible = sorted_ids.is_empty()
	var rows: Array[String] = []
	for i in range(0, mini(lines.size(), 4), 2):
		rows.append(lines[i] + ("   •   " + lines[i + 1] if i + 1 < mini(lines.size(), 4) else ""))
	host.scoreboard.text = ("\n".join(rows) + "   [TAB]") if not rows.is_empty() else "Waiting for players...   [TAB]"
	host.match_label.visible = host.dev_mode_enabled
	if is_done:
		host.match_label.text = "MATCH FINISHED"
		host.end_panel.visible = true
		var win_id: int = int(host.current_result.get("winner", 0))
		var title: String = "DRAW"
		var i_won: bool = false
		var win_tm: int = host.ModeSystem.win_id_to_team(win_id)
		if win_tm > 0:
			title = "%s TEAM WINS!" % host.ModeSystem.team_sector_name(win_tm, tcols_hud)
			i_won = players_data.has(my_id) and players_data[my_id].size() > 22 and int(players_data[my_id][22]) == win_tm
		elif win_id == my_id:
			title = "VICTORY!"
			i_won = true
		elif win_id != 0:
			title = "%s WINS!" % host._display_name(win_id, players_data[win_id]) if players_data.has(win_id) else "OPPONENT WINS!"
		host.result_label.text = title
		host.result_label.add_theme_color_override("font_color", Color("6ef0a8") if i_won else Color("ffcf70"))

		var top_dmg_id: int = -1
		var top_dmg_val: int = 0
		var top_heal_id: int = -1
		var top_heal_val: int = 0
		for id in sorted_ids:
			var e: Array = players_data[id]
			var d_val: int = int(e[16]) if e.size() > 16 else 0
			var h_val: int = int(e[18]) if e.size() > 18 else 0
			if d_val > top_dmg_val:
				top_dmg_val = d_val
				top_dmg_id = int(id)
			if h_val > top_heal_val:
				top_heal_val = h_val
				top_heal_id = int(id)
		var awards: Array[String] = []
		if not sorted_ids.is_empty():
			var mvp_id: int = win_id if (win_id != 0 and players_data.has(win_id)) else int(sorted_ids[0])
			awards.append("MVP: %s" % host._display_name(mvp_id, players_data[mvp_id]))
		if top_dmg_id != -1 and top_dmg_val > 0:
			awards.append("TOP DMG: %s (%d)" % [host._display_name(top_dmg_id, players_data[top_dmg_id]), top_dmg_val])
		if top_heal_id != -1 and top_heal_val > 0:
			awards.append("MEDIC: %s (+%d)" % [host._display_name(top_heal_id, players_data[top_heal_id]), top_heal_val])
		if is_instance_valid(host.end_subtitle_label):
			host.end_subtitle_label.text = "  •  ".join(awards) if not awards.is_empty() else "FINAL MATCH SUMMARY"

		for eidx in range(host.end_rows.size()):
			var erow: Dictionary = host.end_rows[eidx]
			var epanel: PanelContainer = erow["panel"]
			if eidx >= sorted_ids.size():
				epanel.visible = false
				continue
			epanel.visible = true
			var pid: int = int(sorted_ids[eidx])
			var pentry: Array = players_data[pid]
			var pcol: Color = host._tank_color_for(pentry)
			var pname: String = host._display_name(pid, pentry)
			var badges: Array[String] = []
			if pid == my_id and pname != "YOU":
				badges.append("YOU")
			if pid == win_id and win_id != 0:
				badges.append("MVP")
			elif pid == top_dmg_id and top_dmg_val > 0:
				badges.append("TOP DMG")
			if pid == top_heal_id and top_heal_val > 0 and badges.size() < 2:
				badges.append("MEDIC")
			if not badges.is_empty():
				pname += " [%s]" % "/".join(badges)
			var is_me_end: bool = (pid == my_id)
			var est: StyleBoxFlat = erow["style"]
			if is_me_end:
				est.bg_color = Color(0.12, 0.24, 0.35, 0.96)
				est.border_color = Color("ffcf70")
				est.border_width_top = 1
				est.border_width_right = 1
				est.border_width_bottom = 1
			else:
				est.bg_color = Color(0.07, 0.13, 0.20, 0.90) if (eidx % 2 == 0) else Color(0.055, 0.105, 0.165, 0.90)
				est.border_color = Color(pcol.r, pcol.g, pcol.b, 0.65)
				est.border_width_top = 0
				est.border_width_right = 0
				est.border_width_bottom = 0
			(erow["swatch_style"] as StyleBoxFlat).bg_color = pcol
			var erank_lbl: Label = erow["rank"]
			erank_lbl.text = "%d" % (eidx + 1)
			erank_lbl.add_theme_color_override("font_color", rank_colors[eidx] if eidx < rank_colors.size() else Color("8fa8ba"))
			var ename_lbl: Label = erow["name"]
			ename_lbl.text = pname
			ename_lbl.add_theme_color_override("font_color", Color("ffdf8e") if is_me_end else Color("f3f7fa"))
			(erow["kd"] as Label).text = "%d / %d" % [int(pentry[4]), int(pentry[5])]
			var dmg_val_e: int = int(pentry[16]) if pentry.size() > 16 else 0
			var acc_val_e: int = int(pentry[25]) if pentry.size() > 25 else -1
			(erow["dmg"] as Label).text = "%d (%d%%)" % [dmg_val_e, acc_val_e] if acc_val_e >= 0 else "%d" % dmg_val_e
			(erow["taken"] as Label).text = "%d" % (int(pentry[17]) if pentry.size() > 17 else 0)
			(erow["healed"] as Label).text = "%d" % (int(pentry[18]) if pentry.size() > 18 else 0)
			var is_ready: bool = bool(pentry[15]) if pentry.size() > 15 else false
			var eready_lbl: Label = erow["ready"]
			eready_lbl.text = "READY" if is_ready else "WAITING"
			eready_lbl.add_theme_color_override("font_color", Color("6ef0a8") if is_ready else Color("8fa8ba"))
		if is_instance_valid(host.end_mvp_label):
			var mvps: Array = host.current_result.get("mvp", [])
			if mvps is Array and not mvps.is_empty():
				var parts: Array[String] = []
				for ma in mvps:
					if ma is Dictionary:
						parts.append("* %s: %s (%s)" % [str(ma.get("title", "MVP")), str(ma.get("name", "?")), str(ma.get("val", ""))])
				host.end_mvp_label.text = "   •   ".join(parts)
				host.end_mvp_label.visible = not parts.is_empty()
			else:
				host.end_mvp_label.visible = false
		if is_instance_valid(host.end_ready_label):
			var human_total: int = int(host.current_result.get("humans", players_data.size()))
			var rematch_t: float = float(host.current_result.get("rematch_t", 0.0))
			if rematch_t > 0.05:
				host.end_ready_label.text = "Ready: %d / %d  •  Next match in %ds" % [int(host.current_result.get("votes", 0)), maxi(1, human_total), int(ceilf(rematch_t))]
			else:
				host.end_ready_label.text = "Ready for rematch: %d / %d" % [int(host.current_result.get("votes", 0)), maxi(1, human_total)]
		host.rematch_btn.disabled = host.my_vote
		host.rematch_btn.text = "READY SENT" if host.my_vote else "READY FOR REMATCH"
	elif is_active:
		var live_mode_lbl: String = host.ModeSystem.mode_label(cur_mode)
		if bool(host.current_result.get("sda", false)):
			host.match_label.text = "SUDDEN DEATH — TIED LEADERS 1 HP — NEXT KILL WINS!"
		elif host.current_result.has("sdrop"):
			var sda_arr: Array = host.current_result["sdrop"]
			var sd_st: String = str(sda_arr[1]) if sda_arr.size() > 1 else "incoming"
			host.match_label.text = "%s  •  %s" % [live_mode_lbl, "SUPPLY DROP LANDED!" if sd_st == "active" else "SUPPLY DROP INCOMING!"]
		elif cur_mode == "evolution" and players_data.has(my_id):
			var my_evo_cls: int = clampi(int(players_data[my_id][23]) if players_data[my_id].size() > 23 else 0, 0, host.TankClasses.CLASS_COUNT - 1)
			var cur_cname: String = host.TankClasses.class_name_str(my_evo_cls)
			var nxt_txt: String = ("NEXT: %s" % host.TankClasses.class_name_str(my_evo_cls + 1)) if (my_evo_cls + 1 < host.TankClasses.CLASS_COUNT) else "FINAL CLASS!"
			host.match_label.text = "EVOLUTION %d/%d (%s)  •  %s" % [my_evo_cls + 1, host.TankClasses.CLASS_COUNT, cur_cname, nxt_txt]
		elif cur_mode == "lts":
			host.match_label.text = "LAST TANK STANDING  •  SAFE RING: %dm" % int(round(float(host.current_result.get("lts_r", 95.0))))
		elif is_tm_active_hud:
			host.match_label.text = "%s  •  %s" % [live_mode_lbl, team_score_str]
		else:
			host.match_label.text = live_mode_lbl
		host.end_panel.visible = false
		host.my_vote = false
	else:
		host.match_label.text = "SOLO PRACTICE (%d/%d)" % [players_data.size(), host.MAX_CLIENTS]
		host.end_panel.visible = false
		host.my_vote = false
	var prep_t_val: float = float(host.current_result.get("prep_t", 0.0))
	var cur_rid: int = int(host.current_result.get("round", 0))
	var show_prep: bool = is_active and not in_lobby and not is_done and prep_t_val > 0.0
	if show_prep and cur_rid != host.last_prep_round_id:
		host.last_prep_round_id = cur_rid
		host.my_prep_ready = false
		if is_forge_mode:
			host.forge_drawer_open = true
	elif not show_prep and host.last_prep_round_id == cur_rid and cur_rid > 0:
		if is_forge_mode and host.forge_drawer_open and host.my_prep_ready:
			host.forge_drawer_open = false
		host.my_prep_ready = false
		host.last_prep_round_id = -cur_rid
	if is_instance_valid(host.prep_banner):
		host.prep_banner.visible = show_prep
		if show_prep:
			var secs_i: int = maxi(1, int(ceilf(prep_t_val)))
			if is_forge_mode:
				host.prep_title_label.text = "BUILD PHASE — %ds" % secs_i
				host.prep_sub_label.text = "Spend your Upgrade Points (%d UP left)!" % my_fg_up
			else:
				host.prep_title_label.text = "GET READY — %d" % secs_i
				var sub_txt: String = host.ModeSystem.mode_label(cur_mode)
				if cur_mode == "juggernaut":
					var b_id_p: int = int(host.current_result.get("boss", 0))
					sub_txt = "YOU ARE THE BOSS! (3x HP)" if b_id_p == my_id else ("HUNT THE BOSS: %s" % str(players_data.get(b_id_p, [])[15] if (players_data.has(b_id_p) and players_data[b_id_p].size() > 15) else "BOSS"))
				elif cur_mode == "vip":
					var v_arr_p: Array = host.current_result.get("vip", [])
					sub_txt = "YOU ARE THE VIP! STAY WITH YOUR TEAM!" if v_arr_p.has(my_id) else "PROTECT YOUR VIP — ELIMINATE ENEMY VIP!"
				elif is_tm_active_hud and players_data.has(my_id) and players_data[my_id].size() > 22:
					var my_tm_p: int = int(players_data[my_id][22])
					if my_tm_p >= 1:
						var sec_nm: String = host.ModeSystem.team_sector_name(my_tm_p, host.current_result.get("tcol", [1, 2, 0, 3]))
						sub_txt = ("DEFEND %s FLAG & STEAL ENEMY FLAG!" % sec_nm) if cur_mode == "ctf" else ("%s BASE — MOVE OUT ON GO!" % sec_nm)
				host.prep_sub_label.text = sub_txt
			if is_instance_valid(host.prep_ready_btn):
				host.prep_ready_btn.visible = is_forge_mode
				host.prep_ready_btn.text = "READY ✓" if host.my_prep_ready else "READY"
	if is_instance_valid(host.forge_prep_ready_btn):
		host.forge_prep_ready_btn.visible = show_prep and is_forge_mode
		if host.forge_prep_ready_btn.visible:
			host.forge_prep_ready_btn.text = "WAITING FOR OTHERS... (%ds)" % maxi(1, int(ceilf(prep_t_val))) if host.my_prep_ready else ("READY TO FIGHT (%ds)" % maxi(1, int(ceilf(prep_t_val))))
	var show_forge_ui: bool = is_forge_mode and not in_lobby and not is_done and players_data.has(my_id)
	if is_instance_valid(host.forge_upgrade_btn):
		host.forge_upgrade_btn.visible = show_forge_ui
		if show_forge_ui:
			host.forge_upgrade_btn.text = ("UPGRADE (+%d)" % my_fg_up) if my_fg_up > 0 else "BUILD [U]"
			var pulse_up: float = 0.5 + 0.5 * sin(float(Time.get_ticks_msec()) * 0.007)
			host.forge_upgrade_btn.modulate = Color(1.0 + 0.16 * pulse_up, 1.0 + 0.14 * pulse_up, 0.92, 1.0) if my_fg_up > 0 else Color(0.76, 0.84, 0.90, 0.85)
	if is_instance_valid(host.forge_drawer):
		if not show_forge_ui:
			host.forge_drawer.visible = false
		else:
			host.forge_drawer.visible = host.forge_drawer_open
			if host.forge_drawer.visible:
				if is_instance_valid(host.forge_points_label):
					host.forge_points_label.text = "TANK FORGE  •  %d UP AVAILABLE" % my_fg_up
				if is_instance_valid(host.forge_practice_row):
					host.forge_practice_row.visible = (human_cnt <= 1)
				for si in range(mini(host.forge_rows.size(), host.UpgradeSystem.STAT_COUNT)):
					var r: Dictionary = host.forge_rows[si]
					var smeta: Dictionary = host.UpgradeSystem.STAT_META[si]
					var lv: int = clampi(int(my_fg_lvls[si]) if si < my_fg_lvls.size() else 0, 0, host.UpgradeSystem.MAX_LEVEL)
					var is_max: bool = lv >= host.UpgradeSystem.MAX_LEVEL
					var d_lbl: Label = r["desc"]
					d_lbl.text = ("MAX: %s — %s" % [str(smeta["capstone"]), str(smeta["cap_desc"])]) if is_max else ("%s  (Lv %d/5)" % [str(smeta["desc"]), lv])
					d_lbl.add_theme_color_override("font_color", Color("ffd859") if is_max else Color("b9cad6"))
					var pips: Array = r["pips"]
					var scol: Color = r["color"]
					for pi in range(pips.size()):
						var pip: ColorRect = pips[pi]
						pip.color = (Color("ffd859") if (is_max and pi == host.UpgradeSystem.MAX_LEVEL - 1) else scol) if pi < lv else Color(0.16, 0.22, 0.28, 0.85)
					var pbtn: Button = r["btn"]
					pbtn.disabled = (my_fg_up <= 0) or is_max
					pbtn.text = "★" if is_max else "+"
	var cur_pfreq: String = host.BubbleSystem.sanitize_freq(str(host.current_result.get("pfreq", host.preferred_powerup_freq)))
	var pfreq_lbl: String = host.BubbleSystem.freq_label(cur_pfreq)
	var is_host: bool = (host.current_room_host_id == 0 or host.current_room_host_id == my_id)
	if is_instance_valid(host.room_badge_btn):
		var rcode: String = host.current_room_code if not host.current_room_code.is_empty() else "----"
		var rtag: String = "PRIV" if host.current_room_private else "PUB"
		host.room_badge_btn.text = "#%s • %s" % [rcode, rtag]
		host.room_badge_btn.visible = not host.current_room_code.is_empty()
	var tod_idx: int = clampi(int(host.current_result.get("tod", host.time_of_day_idx)), 0, host.ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)
	var tod_name: String = host.ArenaVisuals.TIME_OF_DAY_NAMES[tod_idx]
	if is_instance_valid(host.time_of_day_btn):
		host.time_of_day_btn.text = "TIME OF DAY: %s (LOBBY)" % tod_name
		host.time_of_day_btn.disabled = not is_host
	var bcnt: int = int(host.current_result.get("bots", 0))
	if is_instance_valid(host.bots_toggle_btn):
		host.bots_toggle_btn.text = "AI BOTS: OFF" if bcnt == 0 else "AI BOTS: %d" % bcnt
		host.bots_toggle_btn.disabled = not is_host
	if is_instance_valid(host.powerup_toggle_btn):
		host.powerup_toggle_btn.text = "POWERUPS: %s" % pfreq_lbl
		host.powerup_toggle_btn.disabled = not is_host
	var mode_name: String = host.ModeSystem.mode_label(cur_mode)
	var end_mode_short: String = host.ModeSystem.mode_short(cur_mode)
	if is_instance_valid(host.mode_toggle_btn):
		host.mode_toggle_btn.text = "MODE: %s" % mode_name
		host.mode_toggle_btn.disabled = not is_host
	if is_instance_valid(host.end_mode_btn):
		host.end_mode_btn.text = "MODE: %s" % end_mode_short
		host.end_mode_btn.disabled = not is_host
	if is_instance_valid(host.end_bots_btn):
		host.end_bots_btn.text = "BOTS: OFF" if bcnt == 0 else "BOTS: %d" % bcnt
		host.end_bots_btn.disabled = not is_host
	if is_instance_valid(host.end_bdiff_btn):
		host.end_bdiff_btn.text = "AI: %s" % bdiff_lbl
		host.end_bdiff_btn.disabled = not is_host
	if is_instance_valid(host.end_powerup_btn):
		host.end_powerup_btn.text = "PU: %s" % pfreq_lbl
		host.end_powerup_btn.disabled = not is_host
	var locked_cls_txt: String = "CLASS: FORGE" if is_forge_mode else ("CLASS: EVO (AUTO)" if cur_mode == "evolution" else ("CLASS: %s" % host.ModeSystem.class_rule_label(cur_crule_hud)))
	if is_instance_valid(host.end_class_btn):
		host.end_class_btn.disabled = not can_pick_class
		host.end_class_btn.modulate.a = 1.0 if can_pick_class else 0.40
		host.end_class_btn.text = ("CLASS: %s" % host.TankClasses.class_name_str(host.preferred_class_idx)) if can_pick_class else locked_cls_txt
	if is_instance_valid(host.end_lobby_btn):
		host.end_lobby_btn.disabled = not is_host
	LobbyUiBuilder.update_lobby_hud(
		host, players_data, sorted_ids, my_id, is_host, cur_mode, mode_name, pfreq_lbl,
		tod_name, is_forge_mode, is_tm_active_hud, tc_hud, raw_tc_hud, tcols_hud,
		can_pick_class, locked_cls_txt, in_lobby, is_done
	)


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
	host.debug_label.text += "\nFPS %d | frame %.1f ms max %.1f\nSnapshots %d | jitter %.0f ms | gap max %d ms | update max %.2f ms" % [Engine.get_frames_per_second(), host.frame_ms, host.peak_frame_ms, host.snapshot_count, host.net_jitter_ms, host.peak_snapshot_gap_ms, float(host.peak_snapshot_work_us) / 1000.0]
	host.debug_label.text += "\nINTERP %dms • BUF %d | extrap %d/%d frames" % [int(round(host.interp_delay_ms)), host.interp_depth, host.interp_extrap_frames, host.interp_frames]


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
