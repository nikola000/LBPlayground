extends RefCounted
## Unified 3-tab Match Lobby modal builder & live dirty-checked updater.
## Extracted from hud_builder.gd.


static func build_lobby_panel(host: Node, bold_font: Font, body_font: Font, end_style: StyleBoxFlat) -> void:
	var ui = host.HudBuilder
	# Pre-match READY Lobby overlay — Unified Mobile-First Tabbed Layout (identical on Phone & PC, fixed bounds = zero flicker)
	host.lobby_panel = PanelContainer.new()
	host.lobby_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.lobby_panel.grow_horizontal = Control.GROW_DIRECTION_END
	host.lobby_panel.grow_vertical = Control.GROW_DIRECTION_END
	host.lobby_panel.offset_left = -450
	host.lobby_panel.offset_right = 450
	host.lobby_panel.offset_top = -320
	host.lobby_panel.offset_bottom = 320
	host.lobby_panel.custom_minimum_size = Vector2(900, 640)
	host.lobby_panel.clip_contents = true
	host.lobby_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	host.lobby_panel.add_theme_stylebox_override("panel", end_style)
	host.lobby_panel.visible = false
	host.hud_safe.add_child(host.lobby_panel)
	var lobby_stack := VBoxContainer.new()
	lobby_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lobby_stack.add_theme_constant_override("separation", 8)
	host.lobby_panel.add_child(lobby_stack)

	# 1. Top Header Bar: Title + Room Code + Copy + Public/Private
	var lobby_room_row := HBoxContainer.new()
	lobby_room_row.add_theme_constant_override("separation", 8)
	lobby_stack.add_child(lobby_room_row)
	var lobby_title: Label = ui.make_label("MATCH LOBBY", 24, Color("ffcf70"))
	lobby_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lobby_title.add_theme_font_override("font", bold_font)
	lobby_room_row.add_child(lobby_title)
	host.lobby_room_label = ui.make_label("#----  •  PUBLIC", 16, Color("a9cae0"))
	host.lobby_room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_room_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.lobby_room_label.clip_text = true
	host.lobby_room_label.add_theme_font_override("font", bold_font)
	lobby_room_row.add_child(host.lobby_room_label)
	host.lobby_copy_btn = Button.new()
	host.lobby_copy_btn.text = "COPY"
	host.lobby_copy_btn.custom_minimum_size = Vector2(96, 44)
	host.lobby_copy_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_copy_btn, "btn_cyan", "btn_cyan_hover", bold_font, 15, Color("f0fcff"), 10.0, 8.0, 4.0)
	host.lobby_copy_btn.pressed.connect(host._copy_room_code)
	lobby_room_row.add_child(host.lobby_copy_btn)
	host.lobby_privacy_btn = Button.new()
	host.lobby_privacy_btn.text = "PUBLIC"
	host.lobby_privacy_btn.custom_minimum_size = Vector2(110, 44)
	host.lobby_privacy_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_privacy_btn, "btn_amber", "btn_amber_hover", bold_font, 15, Color("fff6dc"), 10.0, 8.0, 4.0)
	host.lobby_privacy_btn.pressed.connect(host._toggle_room_privacy)
	lobby_room_row.add_child(host.lobby_privacy_btn)
	host.lobby_close_btn = Button.new()
	host.lobby_close_btn.text = "✕"
	host.lobby_close_btn.tooltip_text = "Close Lobby (return to match)"
	host.lobby_close_btn.custom_minimum_size = Vector2(48, 44)
	host.lobby_close_btn.focus_mode = Control.FOCUS_NONE
	host.lobby_close_btn.visible = false
	ui._style_ui_btn(host.lobby_close_btn, "btn_steel", "btn_steel_hover", bold_font, 18, Color("ffd0d0"), 10.0, 8.0, 4.0)
	host.lobby_close_btn.pressed.connect(host._close_lobby_overlay)
	lobby_room_row.add_child(host.lobby_close_btn)

	# 2. Mode Summary Strip: Icon + Mode/Time/Target/Bots Summary + CHANGE MODE button
	var mode_strip_panel := PanelContainer.new()
	var ms_st := StyleBoxFlat.new()
	ms_st.bg_color = Color(0.06, 0.12, 0.20, 0.90)
	ms_st.border_width_left = 2
	ms_st.border_width_top = 1
	ms_st.border_width_right = 1
	ms_st.border_width_bottom = 1
	ms_st.border_color = Color("3ad0f5")
	ms_st.corner_radius_top_left = 10
	ms_st.corner_radius_top_right = 10
	ms_st.corner_radius_bottom_left = 10
	ms_st.corner_radius_bottom_right = 10
	ms_st.content_margin_left = 12
	ms_st.content_margin_right = 10
	ms_st.content_margin_top = 6
	ms_st.content_margin_bottom = 6
	mode_strip_panel.add_theme_stylebox_override("panel", ms_st)
	lobby_stack.add_child(mode_strip_panel)
	var mode_strip := HBoxContainer.new()
	mode_strip.add_theme_constant_override("separation", 10)
	mode_strip_panel.add_child(mode_strip)
	host.lobby_mode_icon = TextureRect.new()
	host.lobby_mode_icon.texture = load(host.MenuController.mode_icon_path("ffa")) as Texture2D
	host.lobby_mode_icon.custom_minimum_size = Vector2(36, 36)
	host.lobby_mode_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.lobby_mode_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	host.lobby_mode_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_strip.add_child(host.lobby_mode_icon)
	var mode_txt_vb := VBoxContainer.new()
	mode_txt_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mode_txt_vb.add_theme_constant_override("separation", 1)
	mode_strip.add_child(mode_txt_vb)
	host.lobby_mode_summary_lbl = ui.make_label("FREE FOR ALL  •  5m  •  10K  •  BOTS: OFF", 16, Color("eef6ff"))
	host.lobby_mode_summary_lbl.clip_text = true
	host.lobby_mode_summary_lbl.add_theme_font_override("font", bold_font)
	mode_txt_vb.add_child(host.lobby_mode_summary_lbl)
	host.lobby_desc_label = ui.make_label("Every tank for themselves. First to target kills wins.", 13, Color("ffd859"))
	host.lobby_desc_label.clip_text = true
	host.lobby_desc_label.add_theme_font_override("font", body_font)
	mode_txt_vb.add_child(host.lobby_desc_label)
	host.lobby_meta_label = ui.make_label("", 12, Color("a9cae0"))
	host.lobby_meta_label.visible = false
	mode_txt_vb.add_child(host.lobby_meta_label)
	host.lobby_mode_btn = Button.new()
	host.lobby_mode_btn.text = "CHANGE MODE ▾"
	host.lobby_mode_btn.custom_minimum_size = Vector2(174, 44)
	host.lobby_mode_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_mode_btn, "btn_cyan", "btn_cyan_hover", bold_font, 15, Color("f0fcff"), 10.0, 8.0, 4.0)
	host.lobby_mode_btn.pressed.connect(host._open_mode_picker)
	mode_strip.add_child(host.lobby_mode_btn)

	# 3. Three Large Navigation Tabs: PLAYERS | MATCH RULES | ARENA & EXTRAS
	var lobby_tabs_row := HBoxContainer.new()
	lobby_tabs_row.add_theme_constant_override("separation", 8)
	lobby_stack.add_child(lobby_tabs_row)
	host.lobby_tab_btns.clear()
	var tab_titles: Array[String] = ["PLAYERS (0)", "MATCH RULES", "ARENA & EXTRAS"]
	for ti in range(tab_titles.size()):
		var tb := Button.new()
		tb.text = tab_titles[ti]
		tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tb.custom_minimum_size = Vector2(0, 44)
		tb.focus_mode = Control.FOCUS_NONE
		tb.add_theme_font_override("font", bold_font)
		tb.add_theme_font_size_override("font_size", 15)
		tb.add_theme_color_override("font_color", Color("eef6ff"))
		ui._apply_slice_btn_styles(tb, "chip_selected" if ti == 0 else "chip_default", "chip_selected_hover" if ti == 0 else "chip_hover", 12.0, 8.0, 4.0)
		tb.pressed.connect(host._set_lobby_tab.bind(ti))
		lobby_tabs_row.add_child(tb)
		host.lobby_tab_btns.append(tb)

	# 4. Fixed-Height Tab Body Container
	var lobby_body_box := Control.new()
	lobby_body_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_body_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lobby_body_box.clip_contents = true
	lobby_stack.add_child(lobby_body_box)
	host.lobby_tab_pages.clear()

	var _make_lobby_card := func(title_txt: String) -> Dictionary:
		var cp := PanelContainer.new()
		cp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cp.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var cst := StyleBoxFlat.new()
		cst.bg_color = Color(0.055, 0.10, 0.165, 0.88)
		cst.border_width_left = 1
		cst.border_width_top = 1
		cst.border_width_right = 1
		cst.border_width_bottom = 1
		cst.border_color = Color(0.28, 0.56, 0.74, 0.45)
		cst.corner_radius_top_left = 10
		cst.corner_radius_top_right = 10
		cst.corner_radius_bottom_left = 10
		cst.corner_radius_bottom_right = 10
		cst.content_margin_left = 12
		cst.content_margin_right = 12
		cst.content_margin_top = 6
		cst.content_margin_bottom = 8
		cp.add_theme_stylebox_override("panel", cst)
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		cp.add_child(vb)
		var tl: Label = ui.make_label(title_txt, 13, Color("74d8ff"))
		tl.add_theme_font_override("font", bold_font)
		vb.add_child(tl)
		return {"panel": cp, "vbox": vb, "title": tl}

	# --- PAGE 0: PLAYERS ---
	var page_players := VBoxContainer.new()
	page_players.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_players.add_theme_constant_override("separation", 8)
	lobby_body_box.add_child(page_players)
	host.lobby_tab_pages.append(page_players)

	host.lobby_players_label = ui.make_label("", 15, Color("edf5fa"))
	host.lobby_players_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	host.lobby_players_label.add_theme_font_override("font", body_font)
	host.lobby_players_label.visible = false
	page_players.add_child(host.lobby_players_label)

	var lobby_roster_scroll := ScrollContainer.new()
	lobby_roster_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_roster_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lobby_roster_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page_players.add_child(lobby_roster_scroll)
	var lobby_roster_box := VBoxContainer.new()
	lobby_roster_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lobby_roster_box.add_theme_constant_override("separation", 5)
	lobby_roster_scroll.add_child(lobby_roster_box)
	host.lobby_roster_rows.clear()
	for _ri in range(host.MAX_CLIENTS):
		var rpanel := PanelContainer.new()
		rpanel.mouse_filter = Control.MOUSE_FILTER_PASS
		var rst := StyleBoxFlat.new()
		rst.bg_color = Color(0.06, 0.11, 0.17, 0.86)
		rst.corner_radius_top_left = 8
		rst.corner_radius_top_right = 8
		rst.corner_radius_bottom_left = 8
		rst.corner_radius_bottom_right = 8
		rst.content_margin_left = 12
		rst.content_margin_right = 8
		rst.content_margin_top = 5
		rst.content_margin_bottom = 5
		rpanel.add_theme_stylebox_override("panel", rst)
		rpanel.visible = false
		lobby_roster_box.add_child(rpanel)
		var rrow := HBoxContainer.new()
		rrow.mouse_filter = Control.MOUSE_FILTER_PASS
		rrow.add_theme_constant_override("separation", 8)
		rpanel.add_child(rrow)
		var rlbl: Label = ui.make_label("", 15, Color("edf5fa"))
		rlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rlbl.clip_text = true
		rlbl.add_theme_font_override("font", body_font)
		rrow.add_child(rlbl)
		var rteam_box := HBoxContainer.new()
		rteam_box.mouse_filter = Control.MOUSE_FILTER_PASS
		rteam_box.add_theme_constant_override("separation", 4)
		rteam_box.visible = false
		rrow.add_child(rteam_box)
		var rteam_btns: Array[Button] = []
		for _ti_r in range(host.ModeSystem.MAX_TEAMS):
			var rtb := Button.new()
			rtb.text = host.ModeSystem.TEAM_COLOR_LABELS[host.ModeSystem.DEFAULT_TEAM_COLORS[_ti_r]]
			rtb.custom_minimum_size = Vector2(62, 44)
			rtb.focus_mode = Control.FOCUS_NONE
			rtb.mouse_filter = Control.MOUSE_FILTER_PASS
			rtb.add_theme_font_override("font", bold_font)
			rtb.add_theme_font_size_override("font_size", 12)
			rtb.add_theme_constant_override("outline_size", 2)
			rtb.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.92))
			rtb.visible = false
			rteam_box.add_child(rtb)
			rteam_btns.append(rtb)
		var rbdiff_btn := Button.new()
		rbdiff_btn.text = "HARD"
		rbdiff_btn.custom_minimum_size = Vector2(74, 44)
		rbdiff_btn.focus_mode = Control.FOCUS_NONE
		rbdiff_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		ui._style_ui_btn(rbdiff_btn, "btn_steel", "btn_steel_hover", bold_font, 12, Color("ffdf7a"))
		rbdiff_btn.visible = false
		rrow.add_child(rbdiff_btn)
		var rkick_btn := Button.new()
		rkick_btn.text = "KICK"
		rkick_btn.custom_minimum_size = Vector2(64, 44)
		rkick_btn.focus_mode = Control.FOCUS_NONE
		rkick_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		ui._style_ui_btn(rkick_btn, "btn_steel", "btn_steel_hover", bold_font, 12, Color("ff9e9e"))
		rrow.add_child(rkick_btn)
		host.lobby_roster_rows.append({"panel": rpanel, "label": rlbl, "team_box": rteam_box, "team_btns": rteam_btns, "team_btn": rteam_btns[0], "bdiff_btn": rbdiff_btn, "kick_btn": rkick_btn, "pid": 0, "team": 1, "bdiff": -1})

	var players_bottom := HBoxContainer.new()
	players_bottom.add_theme_constant_override("separation", 8)
	page_players.add_child(players_bottom)
	var lobby_team_slot := Control.new()
	lobby_team_slot.custom_minimum_size = Vector2(0, 44)
	lobby_team_slot.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	players_bottom.add_child(lobby_team_slot)
	host.lobby_team_colors_row = HBoxContainer.new()
	host.lobby_team_colors_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.lobby_team_colors_row.add_theme_constant_override("separation", 6)
	host.lobby_team_colors_row.visible = false
	lobby_team_slot.add_child(host.lobby_team_colors_row)
	host.lobby_team_empty_lbl = ui.make_label("Solo mode — individual tank colors", 13, Color(0.62, 0.76, 0.88, 0.78))
	host.lobby_team_empty_lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	host.lobby_team_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	host.lobby_team_empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.lobby_team_empty_lbl.add_theme_font_override("font", body_font)
	lobby_team_slot.add_child(host.lobby_team_empty_lbl)
	host.lobby_team_color_btns.clear()
	for ti in range(host.ModeSystem.MAX_TEAMS):
		var tc_btn := Button.new()
		tc_btn.text = "T%d: %s" % [ti + 1, host.ModeSystem.TEAM_SECTOR_NAMES[host.ModeSystem.DEFAULT_TEAM_COLORS[ti]]]
		tc_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tc_btn.custom_minimum_size = Vector2(0, 44)
		tc_btn.focus_mode = Control.FOCUS_NONE
		ui._style_ui_btn(tc_btn, "btn_steel", "btn_steel_hover", bold_font, 13)
		tc_btn.pressed.connect(host._cycle_team_color.bind(ti + 1))
		host.lobby_team_colors_row.add_child(tc_btn)
		host.lobby_team_color_btns.append(tc_btn)
	host.lobby_swap_btn = Button.new()
	host.lobby_swap_btn.text = "SWAP TEAM"
	host.lobby_swap_btn.custom_minimum_size = Vector2(124, 44)
	host.lobby_swap_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_swap_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
	host.lobby_swap_btn.pressed.connect(host._request_swap_team)
	players_bottom.add_child(host.lobby_swap_btn)
	host.lobby_fill_bots_btn = Button.new()
	host.lobby_fill_bots_btn.text = "+ ADD BOT"
	host.lobby_fill_bots_btn.custom_minimum_size = Vector2(124, 44)
	host.lobby_fill_bots_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_fill_bots_btn, "btn_amber", "btn_amber_hover", bold_font, 14, Color("fff6dc"))
	host.lobby_fill_bots_btn.pressed.connect(host._request_add_bot)
	players_bottom.add_child(host.lobby_fill_bots_btn)

	# --- PAGE 1: MATCH RULES (1-Tap Presets Strip + 2x2 Card Grid) ---
	var page_rules_root := VBoxContainer.new()
	page_rules_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_rules_root.add_theme_constant_override("separation", 8)
	page_rules_root.visible = false
	lobby_body_box.add_child(page_rules_root)
	host.lobby_tab_pages.append(page_rules_root)

	var preset_row := HBoxContainer.new()
	preset_row.add_theme_constant_override("separation", 6)
	page_rules_root.add_child(preset_row)
	var preset_lbl: Label = ui.make_label("PRESETS:", 13, Color("8fb4cc"))
	preset_lbl.custom_minimum_size = Vector2(72, 44)
	preset_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	preset_lbl.add_theme_font_override("font", bold_font)
	preset_row.add_child(preset_lbl)
	host.lobby_preset_btns.clear()
	for pid in host.ModeSystem.LOBBY_PRESET_ORDER:
		var pcfg: Dictionary = host.ModeSystem.LOBBY_PRESETS[pid]
		var pbtn := Button.new()
		pbtn.text = str(pcfg["label"])
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.custom_minimum_size = Vector2(0, 44)
		pbtn.focus_mode = Control.FOCUS_NONE
		pbtn.add_theme_font_override("font", bold_font)
		pbtn.add_theme_font_size_override("font_size", 14)
		pbtn.add_theme_color_override("font_color", Color("dceaf5"))
		pbtn.set_meta("preset_id", pid)
		ui._apply_slice_btn_styles(pbtn, "chip_default", "chip_hover", 10.0, 6.0, 4.0)
		pbtn.pressed.connect(host._apply_lobby_preset.bind(pid))
		preset_row.add_child(pbtn)
		host.lobby_preset_btns.append(pbtn)

	var page_rules := GridContainer.new()
	page_rules.columns = 2
	page_rules.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page_rules.size_flags_vertical = Control.SIZE_EXPAND_FILL
	page_rules.add_theme_constant_override("h_separation", 10)
	page_rules.add_theme_constant_override("v_separation", 8)
	page_rules_root.add_child(page_rules)

	# Card 1: TIME LIMIT (Slider + -/+ + OFF toggle)
	var c_time: Dictionary = _make_lobby_card.call("TIME LIMIT")
	page_rules.add_child(c_time["panel"])
	var time_vb: VBoxContainer = c_time["vbox"]
	var time_hdr_row := HBoxContainer.new()
	time_hdr_row.add_theme_constant_override("separation", 8)
	time_vb.add_child(time_hdr_row)
	host.lobby_time_val_lbl = ui.make_label("5m", 20, Color("ffd859"))
	host.lobby_time_val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_time_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.lobby_time_val_lbl.add_theme_font_override("font", bold_font)
	time_hdr_row.add_child(host.lobby_time_val_lbl)
	host.lobby_time_off_btn = Button.new()
	host.lobby_time_off_btn.text = "ON"
	host.lobby_time_off_btn.custom_minimum_size = Vector2(68, 44)
	host.lobby_time_off_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_time_off_btn, "chip_selected", "chip_selected_hover", bold_font, 13, Color("ffdf7a"), 8.0, 6.0, 2.0, 1.0)
	host.lobby_time_off_btn.pressed.connect(host._toggle_lobby_time_off)
	time_hdr_row.add_child(host.lobby_time_off_btn)
	var time_ctrl_row := HBoxContainer.new()
	time_ctrl_row.add_theme_constant_override("separation", 8)
	time_vb.add_child(time_ctrl_row)
	host.lobby_time_minus_btn = Button.new()
	host.lobby_time_minus_btn.text = "−"
	host.lobby_time_minus_btn.custom_minimum_size = Vector2(44, 44)
	host.lobby_time_minus_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_time_minus_btn, "btn_steel", "btn_steel_hover", bold_font, 22, Color("eef6ff"), 10.0, 6.0, 2.0, 1.0)
	host.lobby_time_minus_btn.pressed.connect(host._step_lobby_time_limit.bind(-1))
	time_ctrl_row.add_child(host.lobby_time_minus_btn)
	host.lobby_time_slider = HSlider.new()
	host.lobby_time_slider.min_value = 0.0
	host.lobby_time_slider.max_value = 20.0
	host.lobby_time_slider.step = 1.0
	host.lobby_time_slider.value = 5.0
	host.lobby_time_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_time_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.lobby_time_slider.custom_minimum_size = Vector2(0, 36)
	host.lobby_time_slider.focus_mode = Control.FOCUS_NONE
	host.lobby_time_slider.drag_started.connect(func() -> void: host.lobby_time_dragging = true)
	host.lobby_time_slider.value_changed.connect(host._on_lobby_time_slider_changed)
	host.lobby_time_slider.drag_ended.connect(host._on_lobby_time_slider_drag_ended)
	time_ctrl_row.add_child(host.lobby_time_slider)
	host.lobby_time_plus_btn = Button.new()
	host.lobby_time_plus_btn.text = "+"
	host.lobby_time_plus_btn.custom_minimum_size = Vector2(44, 44)
	host.lobby_time_plus_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_time_plus_btn, "btn_steel", "btn_steel_hover", bold_font, 22, Color("eef6ff"), 10.0, 6.0, 2.0, 1.0)
	host.lobby_time_plus_btn.pressed.connect(host._step_lobby_time_limit.bind(1))
	time_ctrl_row.add_child(host.lobby_time_plus_btn)
	host.lobby_time_btns.clear()
	host.lobby_len_btn = host.lobby_time_off_btn

	# Card 2: KILL / SCORE TARGET (Slider + -/+ + OFF toggle)
	var c_tgt: Dictionary = _make_lobby_card.call("KILLS TARGET")
	host.lobby_target_title = c_tgt["title"]
	page_rules.add_child(c_tgt["panel"])
	var tgt_vb: VBoxContainer = c_tgt["vbox"]
	var tgt_hdr_row := HBoxContainer.new()
	tgt_hdr_row.add_theme_constant_override("separation", 8)
	tgt_vb.add_child(tgt_hdr_row)
	host.lobby_target_val_lbl = ui.make_label("8 K", 20, Color("ffd859"))
	host.lobby_target_val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_target_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.lobby_target_val_lbl.add_theme_font_override("font", bold_font)
	tgt_hdr_row.add_child(host.lobby_target_val_lbl)
	host.lobby_target_off_btn = Button.new()
	host.lobby_target_off_btn.text = "ON"
	host.lobby_target_off_btn.custom_minimum_size = Vector2(68, 44)
	host.lobby_target_off_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_target_off_btn, "chip_selected", "chip_selected_hover", bold_font, 13, Color("ffdf7a"), 8.0, 6.0, 2.0, 1.0)
	host.lobby_target_off_btn.pressed.connect(host._toggle_lobby_target_off)
	tgt_hdr_row.add_child(host.lobby_target_off_btn)
	var tgt_ctrl_row := HBoxContainer.new()
	tgt_ctrl_row.add_theme_constant_override("separation", 8)
	tgt_vb.add_child(tgt_ctrl_row)
	host.lobby_target_minus_btn = Button.new()
	host.lobby_target_minus_btn.text = "−"
	host.lobby_target_minus_btn.custom_minimum_size = Vector2(44, 44)
	host.lobby_target_minus_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_target_minus_btn, "btn_steel", "btn_steel_hover", bold_font, 22, Color("eef6ff"), 10.0, 6.0, 2.0, 1.0)
	host.lobby_target_minus_btn.pressed.connect(host._step_lobby_score_target.bind(-1))
	tgt_ctrl_row.add_child(host.lobby_target_minus_btn)
	host.lobby_target_slider = HSlider.new()
	host.lobby_target_slider.min_value = 0.0
	host.lobby_target_slider.max_value = 50.0
	host.lobby_target_slider.step = 1.0
	host.lobby_target_slider.value = 8.0
	host.lobby_target_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_target_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	host.lobby_target_slider.custom_minimum_size = Vector2(0, 36)
	host.lobby_target_slider.focus_mode = Control.FOCUS_NONE
	host.lobby_target_slider.drag_started.connect(func() -> void: host.lobby_target_dragging = true)
	host.lobby_target_slider.value_changed.connect(host._on_lobby_target_slider_changed)
	host.lobby_target_slider.drag_ended.connect(host._on_lobby_target_slider_drag_ended)
	tgt_ctrl_row.add_child(host.lobby_target_slider)
	host.lobby_target_plus_btn = Button.new()
	host.lobby_target_plus_btn.text = "+"
	host.lobby_target_plus_btn.custom_minimum_size = Vector2(44, 44)
	host.lobby_target_plus_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_target_plus_btn, "btn_steel", "btn_steel_hover", bold_font, 22, Color("eef6ff"), 10.0, 6.0, 2.0, 1.0)
	host.lobby_target_plus_btn.pressed.connect(host._step_lobby_score_target.bind(1))
	tgt_ctrl_row.add_child(host.lobby_target_plus_btn)
	host.lobby_target_btns.clear()
	host.lobby_wrule_btn = null

	# Card 3: AI BOTS & DIFFICULTY
	var c_bots: Dictionary = _make_lobby_card.call("AI BOTS & DIFFICULTY")
	page_rules.add_child(c_bots["panel"])
	var bot_row := HBoxContainer.new()
	bot_row.add_theme_constant_override("separation", 6)
	(c_bots["vbox"] as VBoxContainer).add_child(bot_row)
	host.lobby_bot_pills.clear()
	for bc in [0, 2, 4, 6]:
		var bp := Button.new()
		bp.text = "OFF" if bc == 0 else ("%d BOTS" % bc)
		bp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bp.custom_minimum_size = Vector2(0, 44)
		bp.focus_mode = Control.FOCUS_NONE
		bp.add_theme_font_override("font", bold_font)
		bp.add_theme_font_size_override("font_size", 14)
		bp.add_theme_color_override("font_color", Color("eef6ff"))
		bp.set_meta("bot_cnt", bc)
		ui._apply_slice_btn_styles(bp, "chip_default", "chip_hover", 10.0, 6.0, 4.0)
		bp.pressed.connect(host._set_lobby_bots.bind(bc))
		bot_row.add_child(bp)
		host.lobby_bot_pills.append(bp)
	host.lobby_bots_btn = host.lobby_bot_pills[0]
	var bdiff_row := HBoxContainer.new()
	bdiff_row.add_theme_constant_override("separation", 6)
	(c_bots["vbox"] as VBoxContainer).add_child(bdiff_row)
	host.lobby_bdiff_pills.clear()
	for di in range(host.BotAI.DIFF_NAMES.size()):
		var dp := Button.new()
		dp.text = host.BotAI.DIFF_NAMES[di]
		dp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dp.custom_minimum_size = Vector2(0, 44)
		dp.focus_mode = Control.FOCUS_NONE
		dp.add_theme_font_override("font", bold_font)
		dp.add_theme_font_size_override("font_size", 13)
		dp.add_theme_color_override("font_color", Color("eef6ff"))
		dp.set_meta("bdiff_idx", di)
		ui._apply_slice_btn_styles(dp, "chip_default", "chip_hover", 10.0, 6.0, 4.0)
		dp.pressed.connect(host._set_lobby_bdiff.bind(di))
		bdiff_row.add_child(dp)
		host.lobby_bdiff_pills.append(dp)
	host.lobby_bdiff_btn = host.lobby_bdiff_pills[2] if host.lobby_bdiff_pills.size() > 2 else host.lobby_bdiff_pills[0]

	# Card 4: MATCH OPTIONS
	var c_opts: Dictionary = _make_lobby_card.call("MATCH OPTIONS")
	page_rules.add_child(c_opts["panel"])
	var opt_vb: VBoxContainer = c_opts["vbox"]
	host.lobby_sd_btn = Button.new()
	host.lobby_sd_btn.text = "SUDDEN DEATH: ON"
	host.lobby_sd_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_sd_btn.custom_minimum_size = Vector2(0, 44)
	host.lobby_sd_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_sd_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
	host.lobby_sd_btn.pressed.connect(host._toggle_sudden_death)
	opt_vb.add_child(host.lobby_sd_btn)
	host.lobby_powerup_btn = Button.new()
	host.lobby_powerup_btn.text = "POWERUPS: NORMAL"
	host.lobby_powerup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_powerup_btn.custom_minimum_size = Vector2(0, 44)
	host.lobby_powerup_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_powerup_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
	host.lobby_powerup_btn.pressed.connect(host._cycle_powerup_freq)
	opt_vb.add_child(host.lobby_powerup_btn)

	# --- PAGE 2: ARENA & EXTRAS (Clean 2-column button grid) ---
	var page_arena := GridContainer.new()
	page_arena.columns = 2
	page_arena.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_arena.add_theme_constant_override("h_separation", 10)
	page_arena.add_theme_constant_override("v_separation", 10)
	page_arena.visible = false
	lobby_body_box.add_child(page_arena)
	host.lobby_tab_pages.append(page_arena)

	var _add_arena_btn := func(init_txt: String, cb: Callable) -> Button:
		var ab := Button.new()
		ab.text = init_txt
		ab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		ab.custom_minimum_size = Vector2(0, 48)
		ab.focus_mode = Control.FOCUS_NONE
		ui._style_ui_btn(ab, "btn_steel", "btn_steel_hover", bold_font, 15)
		ab.pressed.connect(cb)
		page_arena.add_child(ab)
		return ab

	host.lobby_layout_btn = _add_arena_btn.call("ARENA: STANDARD", host._cycle_arena_layout)
	host.lobby_tod_btn = _add_arena_btn.call("SKY: DAY", host._cycle_room_time_of_day)
	host.lobby_minimap_btn = _add_arena_btn.call("MINIMAP: ON", host._toggle_room_minimap)
	host.lobby_repair_btn = _add_arena_btn.call("REPAIR PADS: OFF", host._toggle_repair_pads)
	host.lobby_crule_btn = _add_arena_btn.call("CLASSES: ALL", host._cycle_class_rule)
	host.lobby_teams_btn = _add_arena_btn.call("TEAMS: FFA", host._cycle_team_count)
	host.lobby_ff_btn = _add_arena_btn.call("FRIENDLY FIRE: OFF", host._toggle_friendly_fire)

	# 5. Persistent Bottom Action Bar (Always visible on all tabs)
	var lobby_action_row := HBoxContainer.new()
	lobby_action_row.add_theme_constant_override("separation", 8)
	lobby_stack.add_child(lobby_action_row)
	host.lobby_ready_btn = Button.new()
	host.lobby_ready_btn.text = "READY TO START"
	host.lobby_ready_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_ready_btn.custom_minimum_size.y = 52
	host.lobby_ready_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_ready_btn, "btn_green", "btn_green_hover", bold_font, 19, Color.WHITE, 14.0, 12.0, 6.0)
	host.lobby_ready_btn.pressed.connect(host._toggle_lobby_ready)
	lobby_action_row.add_child(host.lobby_ready_btn)
	host.lobby_class_btn = Button.new()
	host.lobby_class_btn.text = "CLASS: MEDIUM"
	host.lobby_class_btn.custom_minimum_size = Vector2(168, 52)
	host.lobby_class_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_class_btn, "btn_steel", "btn_steel_hover", bold_font, 15, Color("eef6ff"), 10.0, 8.0, 4.0)
	host.lobby_class_btn.pressed.connect(host._open_class_picker)
	lobby_action_row.add_child(host.lobby_class_btn)
	host.lobby_invite_btn = Button.new()
	host.lobby_invite_btn.text = "INVITE"
	host.lobby_invite_btn.custom_minimum_size = Vector2(106, 52)
	host.lobby_invite_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.lobby_invite_btn, "btn_cyan", "btn_cyan_hover", bold_font, 15, Color("e6f8ff"), 10.0, 8.0, 4.0)
	host.lobby_invite_btn.pressed.connect(host._share_room_invite)
	lobby_action_row.add_child(host.lobby_invite_btn)
	var lobby_leave_btn := Button.new()
	lobby_leave_btn.text = "LEAVE"
	lobby_leave_btn.custom_minimum_size = Vector2(114, 52)
	lobby_leave_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(lobby_leave_btn, "btn_steel", "btn_steel_hover", bold_font, 16, Color("ffb3b3"), 10.0, 8.0, 4.0)
	lobby_leave_btn.pressed.connect(host._request_leave_room)
	lobby_action_row.add_child(lobby_leave_btn)


static func _apply_team_pill_style(btn: Button, team_col: Color, selected: bool) -> void:
	var make_box := func(bg: Color, border: Color, bw: int) -> StyleBoxFlat:
		var st := StyleBoxFlat.new()
		st.bg_color = bg
		st.border_width_left = bw
		st.border_width_top = bw
		st.border_width_right = bw
		st.border_width_bottom = bw
		st.border_color = border
		st.corner_radius_top_left = 8
		st.corner_radius_top_right = 8
		st.corner_radius_bottom_left = 8
		st.corner_radius_bottom_right = 8
		st.content_margin_left = 6
		st.content_margin_right = 6
		st.content_margin_top = 4
		st.content_margin_bottom = 4
		return st
	if selected:
		var fill := Color(team_col.r * 0.62, team_col.g * 0.62, team_col.b * 0.62, 0.96)
		var fill_h := Color(team_col.r * 0.74, team_col.g * 0.74, team_col.b * 0.74, 0.98)
		var brd: Color = team_col.lightened(0.32)
		btn.add_theme_stylebox_override("normal", make_box.call(fill, brd, 2))
		btn.add_theme_stylebox_override("hover", make_box.call(fill_h, Color.WHITE, 2))
		btn.add_theme_stylebox_override("pressed", make_box.call(fill.darkened(0.14), brd, 2))
		btn.add_theme_stylebox_override("disabled", make_box.call(Color(fill.r, fill.g, fill.b, 0.85), Color(brd.r, brd.g, brd.b, 0.80), 2))
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_disabled_color", Color("f4f8ff"))
	else:
		var bg := Color(0.06, 0.10, 0.16, 0.90)
		var bg_h := Color(team_col.r * 0.24, team_col.g * 0.24, team_col.b * 0.24, 0.92)
		var brd := Color(team_col.r, team_col.g, team_col.b, 0.62)
		btn.add_theme_stylebox_override("normal", make_box.call(bg, brd, 2))
		btn.add_theme_stylebox_override("hover", make_box.call(bg_h, team_col, 2))
		btn.add_theme_stylebox_override("pressed", make_box.call(bg_h.darkened(0.12), team_col, 2))
		btn.add_theme_stylebox_override("disabled", make_box.call(Color(0.06, 0.09, 0.13, 0.60), Color(brd.r, brd.g, brd.b, 0.30), 1))
		btn.add_theme_color_override("font_color", team_col.lightened(0.28))
		btn.add_theme_color_override("font_hover_color", Color.WHITE)
		btn.add_theme_color_override("font_disabled_color", Color(team_col.r, team_col.g, team_col.b, 0.50))


static func update_lobby_hud(
	host: Node,
	players_data: Dictionary,
	sorted_ids: Array,
	my_id: int,
	is_host: bool,
	cur_mode: String,
	mode_name: String,
	pfreq_lbl: String,
	tod_name: String,
	is_forge_mode: bool,
	is_tm_active_hud: bool,
	tc_hud: int,
	raw_tc_hud: int,
	tcols_hud: Array,
	can_pick_class: bool,
	locked_cls_txt: String,
	in_lobby: bool,
	is_done: bool
) -> void:
	if not is_instance_valid(host.lobby_panel):
		return
	var ui = host.HudBuilder
	if in_lobby or is_done:
		host.lobby_overlay_open = false
	var overlay_open: bool = bool(host.get("lobby_overlay_open")) and not in_lobby and not is_done
	host.lobby_panel.visible = (in_lobby or overlay_open) and not is_done and not bool(host.get("tutorial_active"))
	if is_instance_valid(host.lobby_close_btn):
		host.lobby_close_btn.visible = overlay_open
	if not host.lobby_panel.visible:
		return
	var bcnt2: int = int(host.current_result.get("bots", 0))
	var bdiff_idx2: int = clampi(int(host.current_result.get("bdiff", 2)), 0, host.BotAI.DIFF_NAMES.size() - 1)
	var lvotes: int = int(host.current_result.get("lvotes", 0))
	var htotal: int = maxi(1, int(host.current_result.get("humans", 1)))
	var ml_cur: String = host.ModeSystem.sanitize_match_length(str(host.current_result.get("mlen", "normal")))
	var wr_cur: String = host.ModeSystem.sanitize_win_rule(str(host.current_result.get("wrule", "both")))
	var stgt_cur: int = int(host.current_result.get("stgt", -1))
	var eff_tgt: int = int(round(host.ModeSystem.effective_score_target(cur_mode, ml_cur, tc_hud if is_tm_active_hud else 0, stgt_cur)))
	var unit_s: String = host.ModeSystem.score_target_unit(cur_mode)
	var time_s: String = host.ModeSystem.match_length_label(ml_cur)
	var tgt_s: String = "OFF" if (stgt_cur == 0 or not host.ModeSystem.is_score_target_active(stgt_cur, wr_cur)) else ("%d%s" % [eff_tgt, unit_s])
	var bots_s: String = "BOTS: OFF" if bcnt2 == 0 else ("%d BOTS" % bcnt2)
	var rcode2: String = host.current_room_code if not host.current_room_code.is_empty() else "----"
	var room_txt: String = "#%s  •  %s%s" % [rcode2, "PRIVATE" if host.current_room_private else "PUBLIC", "  •  HOST" if is_host else ""]
	if is_instance_valid(host.lobby_room_label) and host.lobby_room_label.text != room_txt:
		host.lobby_room_label.text = room_txt
	if is_instance_valid(host.lobby_privacy_btn):
		var priv_txt: String = "PRIVATE" if host.current_room_private else "PUBLIC"
		if host.lobby_privacy_btn.text != priv_txt:
			host.lobby_privacy_btn.text = priv_txt
		host.lobby_privacy_btn.disabled = not is_host
	if is_instance_valid(host.lobby_mode_icon):
		if not host.lobby_icon_cache.has(cur_mode):
			host.lobby_icon_cache[cur_mode] = load(host.MenuController.mode_icon_path(cur_mode)) as Texture2D
		var cached_ico: Texture2D = host.lobby_icon_cache[cur_mode]
		if host.lobby_mode_icon.texture != cached_ico:
			host.lobby_mode_icon.texture = cached_ico
	if is_instance_valid(host.lobby_mode_summary_lbl):
		var sum_txt: String = "%s  •  TIME: %s  •  TARGET: %s  •  %s" % [mode_name, time_s, tgt_s, bots_s]
		if host.lobby_mode_summary_lbl.text != sum_txt:
			host.lobby_mode_summary_lbl.text = sum_txt
	if is_instance_valid(host.lobby_mode_btn):
		host.lobby_mode_btn.disabled = not is_host
	var min_req: int = host.ModeSystem.min_players(cur_mode)
	var total_p: int = players_data.size()
	var need_more: bool = total_p < min_req
	if not host.lobby_tab_btns.is_empty() and is_instance_valid(host.lobby_tab_btns[0]):
		var ptab_txt: String = "PLAYERS (%d)" % total_p
		if host.lobby_tab_btns[0].text != ptab_txt:
			host.lobby_tab_btns[0].text = ptab_txt
	if is_instance_valid(host.lobby_desc_label):
		var base_desc: String = host.ModeSystem.mode_desc(cur_mode)
		var next_desc: String = ("%s  |  NEEDS %d+ PLAYERS (%d/%d)" % [base_desc, min_req, total_p, min_req]) if need_more else base_desc
		if host.lobby_desc_label.text != next_desc:
			host.lobby_desc_label.text = next_desc
			host.lobby_desc_label.add_theme_color_override("font_color", Color("ff8a7a") if need_more else Color("ffd859"))
	# Independent TIME LIMIT slider + -/+ + OFF toggle
	var time_mins: int = host.ModeSystem.match_length_minutes(ml_cur)
	var time_on: bool = time_mins > 0 and host.ModeSystem.is_time_limit_active(ml_cur, wr_cur)
	if is_instance_valid(host.lobby_time_slider):
		host.lobby_time_slider.editable = is_host
		if not host.lobby_time_dragging and int(round(host.lobby_time_slider.value)) != (time_mins if time_on else 0):
			host.lobby_time_slider.set_value_no_signal(float(time_mins if time_on else 0))
	if is_instance_valid(host.lobby_time_val_lbl) and not host.lobby_time_dragging:
		var t_val_s: String = ("%dm" % time_mins) if time_on else "OFF"
		if host.lobby_time_val_lbl.text != t_val_s:
			host.lobby_time_val_lbl.text = t_val_s
	if is_instance_valid(host.lobby_time_off_btn):
		var toff_txt: String = "ON" if time_on else "OFF"
		if host.lobby_time_off_btn.text != toff_txt:
			host.lobby_time_off_btn.text = toff_txt
		host.lobby_time_off_btn.disabled = not is_host
		var prev_ton: bool = bool(host.lobby_time_off_btn.get_meta("is_sel")) if host.lobby_time_off_btn.has_meta("is_sel") else false
		if prev_ton != time_on or not host.lobby_time_off_btn.has_meta("is_sel"):
			host.lobby_time_off_btn.set_meta("is_sel", time_on)
			ui._apply_slice_btn_styles(host.lobby_time_off_btn, "chip_selected" if time_on else "chip_default", "chip_selected_hover" if time_on else "chip_hover", 8.0, 6.0, 2.0)
			host.lobby_time_off_btn.add_theme_color_override("font_color", Color("ffdf7a") if time_on else Color("9db4c8"))
	if is_instance_valid(host.lobby_time_minus_btn):
		host.lobby_time_minus_btn.disabled = (not is_host) or (not time_on)
	if is_instance_valid(host.lobby_time_plus_btn):
		host.lobby_time_plus_btn.disabled = (not is_host) or (time_mins >= 20)
	# Independent SCORE / KILL TARGET slider + -/+ + OFF toggle
	if is_instance_valid(host.lobby_target_title):
		var t_hdr: String = "%s TARGET" % host.ModeSystem.score_target_unit_long(cur_mode)
		if host.lobby_target_title.text != t_hdr:
			host.lobby_target_title.text = t_hdr
	var tspec: Dictionary = host.ModeSystem.score_target_slider_spec(cur_mode, tc_hud if is_tm_active_hud else 0)
	var active_tgt_val: int = 0 if (stgt_cur == 0 or not host.ModeSystem.is_score_target_active(stgt_cur, wr_cur)) else eff_tgt
	var tgt_on: bool = active_tgt_val > 0
	if is_instance_valid(host.lobby_target_slider):
		host.lobby_target_slider.editable = is_host
		if not host.lobby_target_dragging:
			var tmax_f: float = float(int(tspec["max"]))
			var tstep_f: float = float(int(tspec["step"]))
			if host.lobby_target_slider.max_value != tmax_f:
				host.lobby_target_slider.max_value = tmax_f
			if host.lobby_target_slider.step != tstep_f:
				host.lobby_target_slider.step = tstep_f
			if int(round(host.lobby_target_slider.value)) != active_tgt_val:
				host.lobby_target_slider.set_value_no_signal(float(active_tgt_val))
	if is_instance_valid(host.lobby_target_val_lbl) and not host.lobby_target_dragging:
		var unit_s_hud: String = host.ModeSystem.score_target_unit(cur_mode)
		var s_val_s: String = ("%d %s" % [active_tgt_val, unit_s_hud]) if tgt_on else "OFF"
		if host.lobby_target_val_lbl.text != s_val_s:
			host.lobby_target_val_lbl.text = s_val_s
	if is_instance_valid(host.lobby_target_off_btn):
		var soff_txt: String = "ON" if tgt_on else "OFF"
		if host.lobby_target_off_btn.text != soff_txt:
			host.lobby_target_off_btn.text = soff_txt
		host.lobby_target_off_btn.disabled = not is_host
		var prev_son: bool = bool(host.lobby_target_off_btn.get_meta("is_sel")) if host.lobby_target_off_btn.has_meta("is_sel") else false
		if prev_son != tgt_on or not host.lobby_target_off_btn.has_meta("is_sel"):
			host.lobby_target_off_btn.set_meta("is_sel", tgt_on)
			ui._apply_slice_btn_styles(host.lobby_target_off_btn, "chip_selected" if tgt_on else "chip_default", "chip_selected_hover" if tgt_on else "chip_hover", 8.0, 6.0, 2.0)
			host.lobby_target_off_btn.add_theme_color_override("font_color", Color("ffdf7a") if tgt_on else Color("9db4c8"))
	if is_instance_valid(host.lobby_target_minus_btn):
		host.lobby_target_minus_btn.disabled = (not is_host) or (not tgt_on)
	if is_instance_valid(host.lobby_target_plus_btn):
		host.lobby_target_plus_btn.disabled = (not is_host) or (active_tgt_val >= int(tspec["max"]))
	# AI Bots & Difficulty pills
	for bp in host.lobby_bot_pills:
		if not is_instance_valid(bp):
			continue
		var bc_v: int = int(bp.get_meta("bot_cnt"))
		bp.disabled = not is_host
		var sel_b: bool = (bc_v == bcnt2)
		var prev_b: bool = bool(bp.get_meta("is_sel")) if bp.has_meta("is_sel") else false
		if prev_b != sel_b or not bp.has_meta("is_sel"):
			bp.set_meta("is_sel", sel_b)
			ui._apply_slice_btn_styles(bp, "chip_selected" if sel_b else "chip_default", "chip_selected_hover" if sel_b else "chip_hover", 10.0, 6.0, 4.0)
			bp.add_theme_color_override("font_color", Color("ffdf7a") if sel_b else Color("dceaf5"))
	for dp in host.lobby_bdiff_pills:
		if not is_instance_valid(dp):
			continue
		var di_v: int = int(dp.get_meta("bdiff_idx"))
		dp.disabled = not is_host
		var sel_d: bool = (di_v == bdiff_idx2)
		var prev_d: bool = bool(dp.get_meta("is_sel")) if dp.has_meta("is_sel") else false
		if prev_d != sel_d or not dp.has_meta("is_sel"):
			dp.set_meta("is_sel", sel_d)
			ui._apply_slice_btn_styles(dp, "chip_selected" if sel_d else "chip_default", "chip_selected_hover" if sel_d else "chip_hover", 10.0, 6.0, 4.0)
			dp.add_theme_color_override("font_color", Color("ffdf7a") if sel_d else Color("dceaf5"))
	# 1-Tap Lobby Preset strip (dirty-checked; active preset uses bright green btn_green + ✓)
	var active_preset: String = host.ModeSystem.detect_lobby_preset(host.current_result)
	for pbtn in host.lobby_preset_btns:
		if not is_instance_valid(pbtn):
			continue
		var pid_v: String = str(pbtn.get_meta("preset_id"))
		var base_lbl: String = str(host.ModeSystem.LOBBY_PRESETS.get(pid_v, {}).get("label", pid_v.to_upper()))
		pbtn.disabled = not is_host
		var sel_p: bool = (pid_v == active_preset)
		var prev_p: bool = bool(pbtn.get_meta("is_sel")) if pbtn.has_meta("is_sel") else false
		if prev_p != sel_p or not pbtn.has_meta("is_sel"):
			pbtn.set_meta("is_sel", sel_p)
			pbtn.set_meta("active_style", "btn_green" if sel_p else "chip_default")
			ui._apply_slice_btn_styles(pbtn, "btn_green" if sel_p else "chip_default", "btn_green_hover" if sel_p else "chip_hover", 10.0, 6.0, 4.0)
			pbtn.add_theme_color_override("font_color", Color("f4fff8") if sel_p else Color("dceaf5"))
		var want_ptxt: String = ("✓ %s" % base_lbl) if sel_p else base_lbl
		if pbtn.text != want_ptxt:
			pbtn.text = want_ptxt
	# Match Options & Arena & Extras buttons (dirty-checked)
	if is_instance_valid(host.lobby_sd_btn):
		var sd_txt: String = "SUDDEN DEATH: ON" if bool(host.current_result.get("sd", true)) else "SUDDEN DEATH: OFF"
		if host.lobby_sd_btn.text != sd_txt:
			host.lobby_sd_btn.text = sd_txt
		host.lobby_sd_btn.disabled = not is_host
	if is_instance_valid(host.lobby_powerup_btn):
		var pu_txt: String = "POWERUPS: %s" % pfreq_lbl
		if host.lobby_powerup_btn.text != pu_txt:
			host.lobby_powerup_btn.text = pu_txt
		host.lobby_powerup_btn.disabled = not is_host
	if is_instance_valid(host.lobby_layout_btn):
		var lay_txt: String = "ARENA: %s" % host.CoverSystem.layout_name(int(host.current_result.get("lay", 0)))
		if host.lobby_layout_btn.text != lay_txt:
			host.lobby_layout_btn.text = lay_txt
		host.lobby_layout_btn.disabled = not is_host
	if is_instance_valid(host.lobby_tod_btn):
		var tod_txt: String = "SKY: %s" % tod_name
		if host.lobby_tod_btn.text != tod_txt:
			host.lobby_tod_btn.text = tod_txt
		host.lobby_tod_btn.disabled = not is_host
	if is_instance_valid(host.lobby_minimap_btn):
		var mm_txt: String = "MINIMAP: ON" if bool(host.current_result.get("mmap", true)) else "MINIMAP: OFF"
		if host.lobby_minimap_btn.text != mm_txt:
			host.lobby_minimap_btn.text = mm_txt
		host.lobby_minimap_btn.disabled = not is_host
	if is_instance_valid(host.lobby_repair_btn):
		var rp_txt: String = "REPAIR PADS: ON" if bool(host.current_result.get("rpad", false)) else "REPAIR PADS: OFF"
		if host.lobby_repair_btn.text != rp_txt:
			host.lobby_repair_btn.text = rp_txt
		host.lobby_repair_btn.disabled = not is_host
	if is_instance_valid(host.lobby_crule_btn):
		var cr_txt: String = "CLASSES: FORGE" if is_forge_mode else ("CLASSES: %s" % host.ModeSystem.class_rule_label(str(host.current_result.get("crule", "all"))))
		if host.lobby_crule_btn.text != cr_txt:
			host.lobby_crule_btn.text = cr_txt
		host.lobby_crule_btn.disabled = (not is_host) or is_forge_mode
		host.lobby_crule_btn.modulate.a = 0.40 if is_forge_mode else 1.0
	var is_tm_mode: bool = is_tm_active_hud
	var can_multi_team: bool = cur_mode == "tdm" or cur_mode == "capture" or is_forge_mode
	if is_instance_valid(host.lobby_teams_btn):
		var tm_txt: String = "TEAMS: FFA" if ((not is_tm_mode) or (is_forge_mode and raw_tc_hud < 2)) else ("TEAMS: %d" % tc_hud)
		if host.lobby_teams_btn.text != tm_txt:
			host.lobby_teams_btn.text = tm_txt
		host.lobby_teams_btn.disabled = (not is_host) or (not can_multi_team)
		host.lobby_teams_btn.modulate.a = 1.0 if (is_tm_mode or is_forge_mode) else 0.40
	if is_instance_valid(host.lobby_ff_btn):
		var ff_txt: String = ("FRIENDLY FIRE: ON" if bool(host.current_result.get("ff", false)) else "FRIENDLY FIRE: OFF") if is_tm_mode else "FRIENDLY FIRE: —"
		if host.lobby_ff_btn.text != ff_txt:
			host.lobby_ff_btn.text = ff_txt
		host.lobby_ff_btn.disabled = (not is_host) or (not is_tm_mode)
		host.lobby_ff_btn.modulate.a = 1.0 if is_tm_mode else 0.40
	if is_instance_valid(host.lobby_class_btn):
		var cls_txt: String = ("CLASS: %s" % host.TankClasses.class_name_str(host.preferred_class_idx)) if can_pick_class else locked_cls_txt
		if host.lobby_class_btn.text != cls_txt:
			host.lobby_class_btn.text = cls_txt
		host.lobby_class_btn.disabled = not can_pick_class
		host.lobby_class_btn.modulate.a = 1.0 if can_pick_class else 0.40
	if is_instance_valid(host.lobby_fill_bots_btn):
		var cur_bot_cnt: int = 0
		for spid in sorted_ids:
			if int(spid) < 0:
				cur_bot_cnt += 1
		var can_add_bot: bool = is_host and sorted_ids.size() < host.MAX_CLIENTS and cur_bot_cnt < host.BotAI.MAX_BOTS
		host.lobby_fill_bots_btn.disabled = not can_add_bot
		host.lobby_fill_bots_btn.modulate.a = 1.0 if can_add_bot else 0.35
	if is_instance_valid(host.lobby_team_colors_row):
		host.lobby_team_colors_row.visible = is_tm_mode
		for ti in range(host.lobby_team_color_btns.size()):
			var tcb: Button = host.lobby_team_color_btns[ti]
			if not is_instance_valid(tcb):
				continue
			tcb.visible = is_tm_mode and (ti < tc_hud)
			var sec_name: String = host.ModeSystem.team_sector_name(ti + 1, tcols_hud)
			var sec_col: Color = host.ModeSystem.team_color(ti + 1, tcols_hud)
			var tcb_txt: String = "T%d: %s" % [ti + 1, sec_name]
			if tcb.text != tcb_txt:
				tcb.text = tcb_txt
				tcb.add_theme_color_override("font_color", sec_col.lightened(0.28))
			tcb.disabled = not is_host
	if is_instance_valid(host.lobby_team_empty_lbl):
		host.lobby_team_empty_lbl.visible = not is_tm_mode
	if is_instance_valid(host.lobby_swap_btn):
		host.lobby_swap_btn.disabled = not is_tm_mode
		host.lobby_swap_btn.modulate.a = 1.0 if is_tm_mode else 0.40
		var sw_txt: String = "SWAP TEAM" if is_tm_mode else "SWAP: —"
		if host.lobby_swap_btn.text != sw_txt:
			host.lobby_swap_btn.text = sw_txt
	var llines: Array[String] = []
	var my_ready: bool = false
	for ri in range(host.lobby_roster_rows.size()):
		var rdict: Dictionary = host.lobby_roster_rows[ri]
		var rpanel: PanelContainer = rdict["panel"]
		if ri >= sorted_ids.size():
			rpanel.visible = false
			continue
		rpanel.visible = true
		var lid: int = int(sorted_ids[ri])
		var le: Array = players_data[lid]
		var lname: String = host._display_name(lid, le)
		var ltm: int = int(le[22]) if le.size() > 22 else 0
		var lcls: String = host.TankClasses.class_short(int(le[24]) if le.size() > 24 else 0)
		var lping: int = int(le[19]) if le.size() > 19 else 0
		var ping_str: String = "BOT" if lid < 0 else ("%dms" % lping)
		var lrd: bool = bool(le[23]) if le.size() > 23 else false
		if lid == my_id:
			my_ready = lrd
		var rlbl: Label = rdict["label"]
		var r_tag: String = host._rank_tag_for(le)
		var rtxt: String = "%s %s (%s)  •  %s  •  %s" % [r_tag, lname, lcls, ping_str, "READY" if (lrd or lid < 0) else "WAITING"]
		if rlbl.text != rtxt:
			rlbl.text = rtxt
		rlbl.add_theme_color_override("font_color", Color("6ef0a8") if (lrd or lid < 0) else Color("edf5fa"))
		var rteam_box: HBoxContainer = rdict["team_box"]
		var rteam_btns: Array = rdict["team_btns"]
		rteam_box.visible = is_tm_mode
		var can_pick_team: bool = is_host or lid == my_id
		var pick_slots: int = host.ModeSystem.MAX_TEAMS if can_multi_team else tc_hud
		var cur_tm: int = clampi(maxi(1, ltm), 1, maxi(2, pick_slots))
		if is_tm_mode:
			for tidx in range(rteam_btns.size()):
				var tb_i: Button = rteam_btns[tidx]
				var tm_num: int = tidx + 1
				var show_tb: bool = tm_num <= pick_slots and (can_pick_team or tm_num == cur_tm)
				tb_i.visible = show_tb
				if not show_tb:
					continue
				var tcol_i: Color = host.ModeSystem.team_color(tm_num, tcols_hud)
				var tlbl_i: String = host.ModeSystem.team_color_label(tm_num, tcols_hud)
				var is_sel_tm: bool = (tm_num == cur_tm)
				var want_tbtn_txt: String = ("✓ %s" % tlbl_i) if is_sel_tm else tlbl_i
				if tb_i.text != want_tbtn_txt:
					tb_i.text = want_tbtn_txt
				var skey: String = "%s|%s" % ["1" if is_sel_tm else "0", tcol_i.to_html(false)]
				if str(tb_i.get_meta("team_style_key", "")) != skey:
					tb_i.set_meta("team_style_key", skey)
					_apply_team_pill_style(tb_i, tcol_i, is_sel_tm)
				tb_i.disabled = not can_pick_team
				if int(rdict["pid"]) != lid or tb_i.pressed.get_connections().is_empty():
					for c in tb_i.pressed.get_connections():
						tb_i.pressed.disconnect(c["callable"])
					tb_i.pressed.connect(host._set_player_team.bind(lid, tm_num))
		var rbdiff_btn: Button = rdict["bdiff_btn"]
		var is_bot_row: bool = lid < 0
		rbdiff_btn.visible = is_bot_row
		if is_bot_row:
			var bdiffs_dict: Dictionary = host.current_result.get("bdiffs", {}) if host.current_result.get("bdiffs") is Dictionary else {}
			var row_bdiff: int = host.BotAI.clamp_difficulty(int(bdiffs_dict.get(lid, bdiff_idx2)))
			var bd_txt: String = host.BotAI.diff_label(row_bdiff)
			if rbdiff_btn.text != bd_txt:
				rbdiff_btn.text = bd_txt
			var bd_cols: Array[Color] = [Color("6ef0a8"), Color("7fd4ff"), Color("ffdf7a"), Color("ff8080")]
			rbdiff_btn.add_theme_color_override("font_color", bd_cols[row_bdiff])
			rbdiff_btn.disabled = not is_host
			if int(rdict["pid"]) != lid or int(rdict.get("bdiff", -1)) != row_bdiff or rbdiff_btn.pressed.get_connections().is_empty():
				for c in rbdiff_btn.pressed.get_connections():
					rbdiff_btn.pressed.disconnect(c["callable"])
				rbdiff_btn.pressed.connect(host._cycle_single_bot_difficulty.bind(lid, row_bdiff))
			rdict["bdiff"] = row_bdiff
		var rkick_btn: Button = rdict["kick_btn"]
		var can_kick: bool = is_host and lid != my_id
		rkick_btn.visible = can_kick
		if can_kick and (int(rdict["pid"]) != lid or rkick_btn.pressed.get_connections().is_empty()):
			for c in rkick_btn.pressed.get_connections():
				rkick_btn.pressed.disconnect(c["callable"])
			rkick_btn.pressed.connect(host._request_kick_player.bind(lid))
		rdict["pid"] = lid
		rdict["team"] = ltm
		llines.append(rlbl.text)
	host.lobby_players_label.text = "\n".join(llines) if not llines.is_empty() else "  Waiting for players..."
	host.lobby_players_label.visible = sorted_ids.is_empty()
	var rdy_txt: String = "RESUME MATCH" if overlay_open else (("UNREADY (%d/%d)" % [lvotes, htotal]) if my_ready else ("READY TO START (%d/%d)" % [lvotes, htotal]))
	if host.lobby_ready_btn.text != rdy_txt:
		host.lobby_ready_btn.text = rdy_txt
