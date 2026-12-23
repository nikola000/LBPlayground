extends RefCounted
## Unified Mode Picker (11 modes + live preview & confirm) and 3x3 Tank Class Picker modals.
## Extracted from hud_builder.gd.


static func build_mode_picker_modal(host: Node, screen: Control, bold_font: Font, body_font: Font, _is_mob: bool) -> void:
	var ui = host.HudBuilder
	var mp_backdrop := ColorRect.new()
	mp_backdrop.name = "ModePickerModal"
	mp_backdrop.color = Color(0.02, 0.04, 0.07, 0.82)
	mp_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mp_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	mp_backdrop.visible = false
	mp_backdrop.z_index = 45
	mp_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			mp_backdrop.accept_event()
			host._close_mode_picker()
	)
	screen.add_child(mp_backdrop)
	host.mode_picker_modal = mp_backdrop

	# Unified fixed-size modal (identical on Phone & PC) with Left Mode Grid + Right Live Preview & Confirm
	var mp_w: float = 960.0
	var mp_h: float = 520.0
	var mp_panel := PanelContainer.new()
	mp_panel.set_anchors_preset(Control.PRESET_CENTER)
	mp_panel.grow_horizontal = Control.GROW_DIRECTION_END
	mp_panel.grow_vertical = Control.GROW_DIRECTION_END
	mp_panel.offset_left = -mp_w * 0.5
	mp_panel.offset_right = mp_w * 0.5
	mp_panel.offset_top = -mp_h * 0.5
	mp_panel.offset_bottom = mp_h * 0.5
	mp_panel.custom_minimum_size = Vector2(mp_w, mp_h)
	mp_panel.clip_contents = true
	mp_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var mp_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.09, 0.15, 0.985))
	mp_style.corner_radius_top_left = 18
	mp_style.corner_radius_top_right = 18
	mp_style.corner_radius_bottom_left = 18
	mp_style.corner_radius_bottom_right = 18
	mp_style.border_width_left = 2
	mp_style.border_width_top = 2
	mp_style.border_width_right = 2
	mp_style.border_width_bottom = 2
	mp_style.border_color = Color("52e5ff")
	mp_style.content_margin_left = 18
	mp_style.content_margin_right = 18
	mp_style.content_margin_top = 12
	mp_style.content_margin_bottom = 14
	mp_panel.add_theme_stylebox_override("panel", mp_style)
	mp_backdrop.add_child(mp_panel)

	var mp_stack := VBoxContainer.new()
	mp_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mp_stack.add_theme_constant_override("separation", 10)
	mp_panel.add_child(mp_stack)

	var mp_hdr := HBoxContainer.new()
	mp_hdr.add_theme_constant_override("separation", 10)
	mp_stack.add_child(mp_hdr)
	var mp_title: Label = ui.make_label("SELECT GAME MODE (%d)" % host.ModeSystem.MODES.size(), 24, Color("ffcf70"))
	mp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mp_title.add_theme_font_override("font", bold_font)
	mp_hdr.add_child(mp_title)
	var mp_close := Button.new()
	mp_close.text = "✕ CLOSE"
	mp_close.custom_minimum_size = Vector2(118, 44)
	mp_close.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(mp_close, "btn_steel", "btn_steel_hover", bold_font, 15)
	mp_close.pressed.connect(host._close_mode_picker)
	mp_hdr.add_child(mp_close)

	var mp_body := HBoxContainer.new()
	mp_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mp_body.add_theme_constant_override("separation", 14)
	mp_stack.add_child(mp_body)

	# LEFT PANEL: 3 grouped rows of all 11 mode cards (tap to preview)
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left_col.size_flags_stretch_ratio = 1.48
	left_col.add_theme_constant_override("separation", 6)
	mp_body.add_child(left_col)

	host.mode_group_btns.clear()
	host.mode_picker_btns.clear()
	var mp_grp_headers: Array[Label] = []
	var mp_grp_rows: Array[Control] = []
	for gi in range(host.MenuController.MODE_GROUPS.size()):
		var grp_dict: Dictionary = host.MenuController.MODE_GROUPS[gi]
		var grp_modes: Array = grp_dict["modes"]
		var grp_lbl: Label = ui.make_label("%s (%d)" % [str(grp_dict["name"]), grp_modes.size()], 13, Color("74d8ff"))
		grp_lbl.add_theme_font_override("font", bold_font)
		left_col.add_child(grp_lbl)
		var grp_row := HBoxContainer.new()
		grp_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grp_row.add_theme_constant_override("separation", 7)
		left_col.add_child(grp_row)
		mp_grp_headers.append(grp_lbl)
		mp_grp_rows.append(grp_row)
		for mid_v in grp_modes:
			var mid: String = str(mid_v)
			var min_p: int = host.ModeSystem.min_players(mid)
			var ico_path: String = host.MenuController.mode_icon_path(mid)
			var mbtn := Button.new()
			mbtn.text = ""
			mbtn.custom_minimum_size = Vector2(0, 82)
			mbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			mbtn.size_flags_vertical = Control.SIZE_EXPAND_FILL
			mbtn.focus_mode = Control.FOCUS_NONE
			ui._wire_btn_feel(mbtn, 1.022)
			mbtn.pressed.connect(host._preview_mode_picker.bind(mid))
			var m_vb := VBoxContainer.new()
			m_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			m_vb.alignment = BoxContainer.ALIGNMENT_CENTER
			m_vb.add_theme_constant_override("separation", 1)
			m_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
			mbtn.add_child(m_vb)
			var m_ico := TextureRect.new()
			m_ico.texture = load(ico_path) as Texture2D
			m_ico.custom_minimum_size = Vector2(62, 62)
			m_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			m_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			m_ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			m_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			m_vb.add_child(m_ico)
			var badge_suffix: String = (" (%d+)" % min_p) if min_p > 2 else ""
			var m_lbl: Label = ui.make_label(host.ModeSystem.mode_short(mid) + badge_suffix, 14, Color("eef6ff"))
			m_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			m_lbl.add_theme_font_override("font", bold_font)
			m_lbl.add_theme_constant_override("outline_size", 2)
			m_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.13, 0.95))
			m_vb.add_child(m_lbl)
			var m_pill: PanelContainer = ui._make_selected_pill(bold_font)
			m_vb.add_child(m_pill)
			mbtn.set_meta("mode_id", mid)
			mbtn.set_meta("mode_group", gi)
			mbtn.set_meta("card_label", m_lbl)
			mbtn.set_meta("selected_badge", m_pill)
			grp_row.add_child(mbtn)
			host.mode_picker_btns.append(mbtn)
	host.mode_picker_modal.set_meta("mode_group_headers", mp_grp_headers)
	host.mode_picker_modal.set_meta("mode_group_rows", mp_grp_rows)

	# RIGHT PANEL: Live Preview Card + Rule Chips + CONFIRM MODE button
	var pv_panel := PanelContainer.new()
	pv_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv_panel.size_flags_stretch_ratio = 1.0
	pv_panel.custom_minimum_size = Vector2(330, 0)
	var pv_st := StyleBoxFlat.new()
	pv_st.bg_color = Color(0.06, 0.12, 0.20, 0.96)
	pv_st.border_width_left = 2
	pv_st.border_width_top = 2
	pv_st.border_width_right = 2
	pv_st.border_width_bottom = 2
	pv_st.border_color = Color("3ad0f5")
	pv_st.corner_radius_top_left = 14
	pv_st.corner_radius_top_right = 14
	pv_st.corner_radius_bottom_left = 14
	pv_st.corner_radius_bottom_right = 14
	pv_st.content_margin_left = 14
	pv_st.content_margin_right = 14
	pv_st.content_margin_top = 12
	pv_st.content_margin_bottom = 12
	pv_panel.add_theme_stylebox_override("panel", pv_st)
	mp_body.add_child(pv_panel)

	var pv_vb := VBoxContainer.new()
	pv_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv_vb.add_theme_constant_override("separation", 8)
	pv_panel.add_child(pv_vb)

	var pv_top := HBoxContainer.new()
	pv_top.add_theme_constant_override("separation", 10)
	pv_vb.add_child(pv_top)
	host.mode_picker_preview_icon = TextureRect.new()
	host.mode_picker_preview_icon.texture = load(host.MenuController.mode_icon_path("ffa")) as Texture2D
	host.mode_picker_preview_icon.custom_minimum_size = Vector2(68, 68)
	host.mode_picker_preview_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	host.mode_picker_preview_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pv_top.add_child(host.mode_picker_preview_icon)
	var pv_head_vb := VBoxContainer.new()
	pv_head_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv_head_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	pv_head_vb.add_theme_constant_override("separation", 2)
	pv_top.add_child(pv_head_vb)
	host.mode_picker_preview_title = ui.make_label("FREE FOR ALL", 21, Color("ffcf70"))
	host.mode_picker_preview_title.add_theme_font_override("font", bold_font)
	pv_head_vb.add_child(host.mode_picker_preview_title)
	host.mode_picker_preview_badge = ui.make_label("CLASSIC  •  2+ PLAYERS  •  SOLO", 12, Color("74d8ff"))
	host.mode_picker_preview_badge.add_theme_font_override("font", bold_font)
	pv_head_vb.add_child(host.mode_picker_preview_badge)

	var pv_how: Label = ui.make_label("HOW TO PLAY", 12, Color("8fb4cc"))
	pv_how.add_theme_font_override("font", bold_font)
	pv_vb.add_child(pv_how)
	host.mode_picker_preview_desc = ui.make_label("", 14, Color("edf5fa"))
	host.mode_picker_preview_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.mode_picker_preview_desc.custom_minimum_size = Vector2(0, 54)
	host.mode_picker_preview_desc.add_theme_font_override("font", body_font)
	pv_vb.add_child(host.mode_picker_preview_desc)
	host.mode_picker_desc_label = host.mode_picker_preview_desc

	var pv_chips_box := VBoxContainer.new()
	pv_chips_box.add_theme_constant_override("separation", 5)
	pv_vb.add_child(pv_chips_box)
	host.mode_picker_preview_chips.clear()
	for _ci in range(4):
		var chip_p := PanelContainer.new()
		var ch_st := StyleBoxFlat.new()
		ch_st.bg_color = Color(0.04, 0.08, 0.14, 0.90)
		ch_st.corner_radius_top_left = 7
		ch_st.corner_radius_top_right = 7
		ch_st.corner_radius_bottom_left = 7
		ch_st.corner_radius_bottom_right = 7
		ch_st.content_margin_left = 10
		ch_st.content_margin_right = 10
		ch_st.content_margin_top = 4
		ch_st.content_margin_bottom = 4
		chip_p.add_theme_stylebox_override("panel", ch_st)
		var ch_lbl: Label = ui.make_label("", 13, Color("ffe08a"))
		ch_lbl.clip_text = true
		ch_lbl.add_theme_font_override("font", body_font)
		chip_p.add_child(ch_lbl)
		pv_chips_box.add_child(chip_p)
		host.mode_picker_preview_chips.append(ch_lbl)

	var pv_spacer := Control.new()
	pv_spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pv_vb.add_child(pv_spacer)

	host.mode_picker_confirm_btn = Button.new()
	host.mode_picker_confirm_btn.text = "✓ CONFIRM MODE"
	host.mode_picker_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.mode_picker_confirm_btn.custom_minimum_size = Vector2(0, 50)
	host.mode_picker_confirm_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.mode_picker_confirm_btn, "btn_green", "btn_green_hover", bold_font, 18, Color.WHITE, 14.0, 10.0, 5.0)
	host.mode_picker_confirm_btn.pressed.connect(host._confirm_mode_picker)
	pv_vb.add_child(host.mode_picker_confirm_btn)


static func build_class_picker_modal(host: Node, screen: Control, bold_font: Font, body_font: Font) -> void:
	var ui = host.HudBuilder
	var cp_backdrop := ColorRect.new()
	cp_backdrop.name = "ClassPickerModal"
	cp_backdrop.color = Color(0.02, 0.04, 0.07, 0.82)
	cp_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	cp_backdrop.mouse_filter = Control.MOUSE_FILTER_STOP
	cp_backdrop.visible = false
	cp_backdrop.z_index = 46
	cp_backdrop.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			cp_backdrop.accept_event()
			host._close_class_picker()
	)
	screen.add_child(cp_backdrop)
	host.class_picker_modal = cp_backdrop

	var cp_w: float = 920.0
	var cp_h: float = 568.0
	var cp_panel := PanelContainer.new()
	cp_panel.set_anchors_preset(Control.PRESET_CENTER)
	cp_panel.grow_horizontal = Control.GROW_DIRECTION_END
	cp_panel.grow_vertical = Control.GROW_DIRECTION_END
	cp_panel.offset_left = -cp_w * 0.5
	cp_panel.offset_right = cp_w * 0.5
	cp_panel.offset_top = -cp_h * 0.5
	cp_panel.offset_bottom = cp_h * 0.5
	cp_panel.custom_minimum_size = Vector2(cp_w, cp_h)
	cp_panel.clip_contents = true
	cp_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var cp_style: StyleBoxFlat = ui.panel_style(Color(0.05, 0.09, 0.15, 0.985))
	cp_style.corner_radius_top_left = 18
	cp_style.corner_radius_top_right = 18
	cp_style.corner_radius_bottom_left = 18
	cp_style.corner_radius_bottom_right = 18
	cp_style.border_width_left = 2
	cp_style.border_width_top = 2
	cp_style.border_width_right = 2
	cp_style.border_width_bottom = 2
	cp_style.border_color = Color("ffd859")
	cp_style.content_margin_left = 18
	cp_style.content_margin_right = 18
	cp_style.content_margin_top = 12
	cp_style.content_margin_bottom = 14
	cp_panel.add_theme_stylebox_override("panel", cp_style)
	cp_backdrop.add_child(cp_panel)

	var cp_stack := VBoxContainer.new()
	cp_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cp_stack.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cp_stack.add_theme_constant_override("separation", 10)
	cp_panel.add_child(cp_stack)

	var cp_hdr := HBoxContainer.new()
	cp_hdr.add_theme_constant_override("separation", 10)
	cp_stack.add_child(cp_hdr)
	var cp_title: Label = ui.make_label("SELECT TANK CLASS (%d)" % host.TankClasses.available_classes(host.dev_mode_enabled).size(), 24, Color("ffcf70"))
	cp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cp_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cp_title.add_theme_font_override("font", bold_font)
	cp_hdr.add_child(cp_title)
	host.class_picker_modal.set_meta("title_label", cp_title)
	var cp_close := Button.new()
	cp_close.text = "✕ CLOSE"
	cp_close.custom_minimum_size = Vector2(118, 44)
	cp_close.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(cp_close, "btn_steel", "btn_steel_hover", bold_font, 15)
	cp_close.pressed.connect(host._close_class_picker)
	cp_hdr.add_child(cp_close)

	var cp_grid := GridContainer.new()
	cp_grid.columns = 3
	cp_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cp_grid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cp_grid.add_theme_constant_override("h_separation", 10)
	cp_grid.add_theme_constant_override("v_separation", 10)
	cp_stack.add_child(cp_grid)

	host.class_picker_modal_btns.clear()
	for cls_i in range(host.TankClasses.CLASS_COUNT):
		var cdef: Dictionary = host.TankClasses.get_def(cls_i)
		var hp_v: int = int(cdef["max_hp"])
		var dmg_v: int = int(cdef["shell_dmg"])
		var pel_v: int = int(cdef.get("pellets", 1))
		var rng_v: int = int(round(host.TankClasses.shell_range(cls_i)))
		var dmg_s: String = ("%dx%d" % [pel_v, dmg_v]) if pel_v > 1 else ("%d" % dmg_v)
		var cbtn := Button.new()
		cbtn.text = ""
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(260, 120)
		cbtn.focus_mode = Control.FOCUS_NONE
		ui._wire_btn_feel(cbtn, 1.0)
		cbtn.pressed.connect(host._select_class_from_modal.bind(cls_i))

		var row := HBoxContainer.new()
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 10
		row.offset_right = -10
		row.offset_top = 6
		row.offset_bottom = -6
		row.add_theme_constant_override("separation", 10)
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cbtn.add_child(row)

		var ico := TextureRect.new()
		ico.texture = load(host.TankClasses.class_thumb(cls_i)) as Texture2D
		ico.custom_minimum_size = Vector2(104, 72)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(ico)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.add_theme_constant_override("separation", 2)
		info_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(info_vb)

		var n_lbl: Label = ui.make_label(host.TankClasses.class_name_str(cls_i), 19, Color("eef6ff"))
		n_lbl.add_theme_font_override("font", bold_font)
		info_vb.add_child(n_lbl)

		var r_lbl: Label = ui.make_label(host.TankClasses.class_role(cls_i), 12, Color("74d8ff"))
		r_lbl.add_theme_font_override("font", bold_font)
		info_vb.add_child(r_lbl)

		var s_lbl: Label = ui.make_label("%d HP • %s DMG • %dm" % [hp_v, dmg_s, rng_v], 12, Color("d4e6f5"))
		s_lbl.add_theme_font_override("font", body_font)
		info_vb.add_child(s_lbl)

		var pill: PanelContainer = ui._make_selected_pill(bold_font)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		info_vb.add_child(pill)

		cbtn.set_meta("card_label", n_lbl)
		cbtn.set_meta("selected_badge", pill)
		cp_grid.add_child(cbtn)
		host.class_picker_modal_btns.append(cbtn)

	var cp_footer := HBoxContainer.new()
	cp_footer.add_theme_constant_override("separation", 10)
	cp_stack.add_child(cp_footer)
	host.class_picker_hint_label = ui.make_label("SELECTED: MEDIUM", 14, Color("9ec5d9"))
	host.class_picker_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.class_picker_hint_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.class_picker_hint_label.add_theme_font_override("font", bold_font)
	cp_footer.add_child(host.class_picker_hint_label)
	var cp_cancel := Button.new()
	cp_cancel.text = "CANCEL"
	cp_cancel.custom_minimum_size = Vector2(126, 48)
	cp_cancel.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(cp_cancel, "btn_steel", "btn_steel_hover", bold_font, 15)
	cp_cancel.pressed.connect(host._close_class_picker)
	cp_footer.add_child(cp_cancel)
	host.class_picker_confirm_btn = Button.new()
	host.class_picker_confirm_btn.text = "CONFIRM"
	host.class_picker_confirm_btn.custom_minimum_size = Vector2(210, 48)
	host.class_picker_confirm_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(host.class_picker_confirm_btn, "btn_green", "btn_green_hover", bold_font, 16, Color("f2fff6"))
	host.class_picker_confirm_btn.pressed.connect(host._confirm_class_from_modal)
	cp_footer.add_child(host.class_picker_confirm_btn)
