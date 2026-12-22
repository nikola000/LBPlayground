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


static func _make_col_label(text_value: String, font_size: int, color: Color, min_w: float, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT, expand: bool = false) -> Label:
	var label := make_label(text_value, font_size, color)
	label.horizontal_alignment = align
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	if min_w > 0.0:
		label.custom_minimum_size = Vector2(min_w, 0.0)
	if expand:
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		label.clip_text = true
	return label


static func _make_scoreboard_row_style(bg: Color, accent: Color, border_all: Color = Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = bg
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_left = 8
	st.corner_radius_bottom_right = 8
	st.border_width_left = 3
	st.border_color = accent
	if border_all.a > 0.0:
		st.border_width_top = 1
		st.border_width_right = 1
		st.border_width_bottom = 1
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	return st


const FONT_DISPLAY: FontFile = preload("res://assets/fonts/BarlowCondensed-ExtraBold.ttf")
const FONT_BODY: FontFile = preload("res://assets/fonts/Barlow-SemiBold.ttf")


static func _make_bold_font(_embolden: float = 0.0, spacing: int = 1) -> Font:
	if spacing == 0:
		return FONT_DISPLAY
	var fv := FontVariation.new()
	fv.base_font = FONT_DISPLAY
	fv.variation_embolden = 0.0
	fv.spacing_glyph = spacing
	return fv


static func _make_body_font() -> Font:
	return FONT_BODY


static func _make_slice_box(slice_name: String, margin: float = 16.0, pad_h: float = 10.0, pad_v: float = 6.0, modulate: Color = Color.WHITE) -> StyleBoxTexture:
	var st := StyleBoxTexture.new()
	st.texture = load("res://assets/ui/slices/%s.png" % slice_name) as Texture2D
	st.texture_margin_left = margin
	st.texture_margin_right = margin
	st.texture_margin_top = margin
	st.texture_margin_bottom = margin
	st.content_margin_left = pad_h
	st.content_margin_right = pad_h
	st.content_margin_top = pad_v
	st.content_margin_bottom = pad_v
	st.modulate_color = modulate
	return st


static func _apply_slice_btn_styles(btn: Button, base_name: String, hover_name: String, margin: float = 16.0, pad_h: float = 10.0, pad_v: float = 6.0) -> void:
	btn.add_theme_stylebox_override("normal", _make_slice_box(base_name, margin, pad_h, pad_v, Color.WHITE))
	btn.add_theme_stylebox_override("hover", _make_slice_box(hover_name, margin, pad_h, pad_v, Color.WHITE))
	btn.add_theme_stylebox_override("pressed", _make_slice_box(base_name, margin, pad_h, pad_v, Color(0.86, 0.86, 0.86, 1.0)))
	btn.add_theme_stylebox_override("disabled", _make_slice_box(base_name, margin, pad_h, pad_v, Color(0.55, 0.58, 0.62, 0.72)))


static func _style_ui_btn(btn: Button, base_name: String, hover_name: String, bold_font: Font, font_size: int = 15, text_col: Color = Color("eef7ff"), margin: float = 14.0, pad_h: float = 12.0, pad_v: float = 5.0, feel: float = 1.02) -> void:
	_apply_slice_btn_styles(btn, base_name, hover_name, margin, pad_h, pad_v)
	btn.add_theme_font_override("font", bold_font)
	btn.add_theme_font_size_override("font_size", font_size)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", text_col)
	btn.add_theme_constant_override("outline_size", 2)
	btn.add_theme_color_override("font_outline_color", Color(0.03, 0.07, 0.12, 0.90))
	if feel > 1.0:
		_wire_btn_feel(btn, feel)


static func _make_htp_card(title_text: String, body_text: String, accent_col: Color, bold_font: Font, body_font: Font) -> PanelContainer:
	var card := PanelContainer.new()
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.08, 0.135, 0.90)
	st.border_width_left = 1
	st.border_width_top = 4
	st.border_width_right = 1
	st.border_width_bottom = 1
	st.border_color = accent_col
	st.corner_radius_top_left = 12
	st.corner_radius_top_right = 12
	st.corner_radius_bottom_left = 12
	st.corner_radius_bottom_right = 12
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 14
	st.content_margin_bottom = 14
	card.add_theme_stylebox_override("panel", st)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(vb)
	var tl := make_label(title_text, 20, accent_col)
	tl.add_theme_font_override("font", bold_font)
	vb.add_child(tl)
	var sep := ColorRect.new()
	sep.custom_minimum_size = Vector2(0, 2)
	sep.color = Color(accent_col.r, accent_col.g, accent_col.b, 0.35)
	sep.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vb.add_child(sep)
	var bl := make_label(body_text, 16, Color("e4eff5"))
	bl.add_theme_font_override("font", body_font)
	bl.add_theme_constant_override("line_spacing", 5)
	bl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(bl)
	return card


static func _wire_btn_feel(btn: Button, _hover_scale: float = 1.0) -> void:
	btn.resized.connect(func() -> void:
		btn.pivot_offset = btn.size * 0.5
	)
	btn.mouse_exited.connect(func() -> void:
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10)
	)
	btn.button_down.connect(func() -> void:
		if btn.disabled:
			return
		btn.pivot_offset = btn.size * 0.5
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2(0.97, 0.97), 0.06)
	)
	btn.button_up.connect(func() -> void:
		var tw := btn.create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(btn, "scale", Vector2.ONE, 0.10)
	)


static func _animate_modal_in(panel: Control) -> void:
	if not is_instance_valid(panel) or not panel.visible:
		return
	panel.pivot_offset = panel.size * 0.5
	panel.scale = Vector2(0.94, 0.94)
	panel.modulate.a = 0.0
	var tw := panel.create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.16)
	tw.tween_property(panel, "modulate:a", 1.0, 0.14)


static func _make_stat_bar_row(stat_name: String, val_text: String, ratio: float, bar_col: Color, bold_font: Font, body_font: Font, is_mob: bool) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	var k_lbl := make_label(stat_name, 14 if is_mob else 12, Color("9ec1d8"))
	k_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	k_lbl.add_theme_font_override("font", bold_font)
	top.add_child(k_lbl)
	var v_lbl := make_label(val_text, 15 if is_mob else 13, Color("f3f9ff"))
	v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	v_lbl.add_theme_font_override("font", body_font)
	top.add_child(v_lbl)
	var bar := ProgressBar.new()
	bar.min_value = 0.0
	bar.max_value = 100.0
	bar.value = clampf(ratio * 100.0, 6.0, 100.0)
	bar.show_percentage = false
	bar.custom_minimum_size = Vector2(0, 9 if is_mob else 8)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg_st := StyleBoxFlat.new()
	bg_st.bg_color = Color(0.08, 0.14, 0.22, 0.95)
	bg_st.corner_radius_top_left = 4
	bg_st.corner_radius_top_right = 4
	bg_st.corner_radius_bottom_left = 4
	bg_st.corner_radius_bottom_right = 4
	var fill_st := StyleBoxFlat.new()
	fill_st.bg_color = bar_col
	fill_st.corner_radius_top_left = 4
	fill_st.corner_radius_top_right = 4
	fill_st.corner_radius_bottom_left = 4
	fill_st.corner_radius_bottom_right = 4
	bar.add_theme_stylebox_override("background", bg_st)
	bar.add_theme_stylebox_override("fill", fill_st)
	box.add_child(bar)
	return box


static func _build_tank_classes_htp_text(tank_classes: Script) -> String:
	var lines: Array[String] = []
	for ci in range(tank_classes.CLASS_COUNT):
		var d: Dictionary = tank_classes.get_def(ci)
		var cname: String = str(d["name"])
		var hp: int = int(d["max_hp"])
		var dmg: int = int(d["shell_dmg"])
		var pel: int = int(d.get("pellets", 1))
		var cd: float = float(d["fire_cd"])
		var dps: int = int(round(float(dmg * pel) / maxf(cd, 0.01)))
		var rng_m: int = int(round(tank_classes.shell_range(ci)))
		var dmg_txt: String = ("%dx%d" % [pel, dmg]) if pel > 1 else ("%d" % dmg)
		var note: String = ""
		if float(d.get("splash_radius", 0.0)) > 0.0:
			note = " • %.1fm splash" % float(d["splash_radius"])
		elif int(d.get("max_bounces", 0)) > 0:
			note = " • 1x bounce (+%d)" % int(d.get("bounce_bonus_dmg", 0))
		elif str(d.get("dash_special", "")) == "mine":
			note = " • dash mine"
		elif str(d.get("dash_special", "")) == "heal":
			note = " • dash +14 HP pulse"
		elif float(d["shell_speed"]) >= 34.0:
			note = " • 38m/s rail"
		elif pel == 3:
			note = " • short-range flak"
		elif pel == 2:
			note = " • dual cannon"
		lines.append("• %s: %d HP, %s DMG (%d DPS), %dm rng%s" % [cname, hp, dmg_txt, dps, rng_m, note])
	return "\n".join(lines)


static func _make_selected_pill(bold_font: Font) -> PanelContainer:
	var sel_pill := PanelContainer.new()
	sel_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sel_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pill_st := StyleBoxFlat.new()
	pill_st.bg_color = Color("ffbe3b")
	pill_st.corner_radius_top_left = 5
	pill_st.corner_radius_top_right = 5
	pill_st.corner_radius_bottom_left = 5
	pill_st.corner_radius_bottom_right = 5
	pill_st.content_margin_left = 8
	pill_st.content_margin_right = 8
	pill_st.content_margin_top = 1
	pill_st.content_margin_bottom = 1
	sel_pill.add_theme_stylebox_override("panel", pill_st)
	var pill_lbl := make_label("SELECTED", 10, Color("1d1103"))
	pill_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pill_lbl.add_theme_font_override("font", bold_font)
	sel_pill.add_child(pill_lbl)
	return sel_pill


static func _make_vignette_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 d = (UV - vec2(0.5, 0.48)) * vec2(1.15, 1.0);
	float dist = length(d);
	float vig = smoothstep(0.24, 0.88, dist);
	float alpha = mix(0.16, 0.56, vig);
	COLOR = vec4(0.02, 0.045, 0.085, alpha);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


static func _populate_centered_icon_btn(btn: Button, icon_path: String, label_text: String, font_size: int, icon_px: int, text_col: Color, outline_col: Color, bold_font: Font) -> void:
	btn.text = ""
	var hb := HBoxContainer.new()
	hb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	btn.add_child(hb)
	if not icon_path.is_empty():
		var ico := TextureRect.new()
		ico.texture = load(icon_path) as Texture2D
		ico.custom_minimum_size = Vector2(icon_px, icon_px)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ico)
	var lbl := make_label(label_text, font_size, text_col)
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.add_theme_font_override("font", bold_font)
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_outline_color", outline_col)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.45))
	hb.add_child(lbl)
	btn.set_meta("btn_label", lbl)


static func _make_input_style() -> StyleBoxFlat:
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.055, 0.105, 0.175, 0.90)
	st.corner_radius_top_left = 8
	st.corner_radius_top_right = 8
	st.corner_radius_bottom_left = 8
	st.corner_radius_bottom_right = 8
	st.border_width_left = 2
	st.border_width_top = 2
	st.border_width_right = 2
	st.border_width_bottom = 2
	st.border_color = Color("2e4a66")
	st.content_margin_left = 12
	st.content_margin_right = 12
	st.content_margin_top = 7
	st.content_margin_bottom = 7
	return st


static func _make_section_banner(title_text: String, icon_path: String, accent_col: Color, bold_font: Font) -> Control:
	var wrap := VBoxContainer.new()
	wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wrap.add_theme_constant_override("separation", 6)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var row := HBoxContainer.new()
	row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(row)

	var badge := TextureRect.new()
	badge.texture = load(icon_path) as Texture2D
	badge.custom_minimum_size = Vector2(28, 28)
	badge.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	badge.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	badge.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(badge)

	var lbl := make_label(title_text, 19, Color("f4f9ff"))
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lbl.add_theme_font_override("font", bold_font)
	lbl.add_theme_constant_override("outline_size", 2)
	lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.07, 0.12, 0.92))
	row.add_child(lbl)

	var bar := ColorRect.new()
	bar.custom_minimum_size = Vector2(0, 2)
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.color = Color(accent_col.r, accent_col.g, accent_col.b, 0.72)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(bar)
	return wrap


static func _make_circle_logo_shader() -> ShaderMaterial:
	var sh := Shader.new()
	sh.code = """shader_type canvas_item;
void fragment() {
	vec2 uv = UV - vec2(0.5);
	float d = length(uv);
	vec2 sample_uv = (UV - vec2(0.5)) * 1.12 + vec2(0.5);
	vec4 tex = texture(TEXTURE, clamp(sample_uv, vec2(0.0), vec2(1.0)));
	float inner_mask = 1.0 - smoothstep(0.405, 0.422, d);
	float ring = smoothstep(0.398, 0.415, d) * (1.0 - smoothstep(0.452, 0.468, d));
	float glow = exp(-pow((d - 0.435) / 0.042, 2.0)) * 0.78 * (1.0 - smoothstep(0.465, 0.50, d));
	vec3 ring_col = mix(vec3(1.0, 0.88, 0.42), vec3(1.0, 0.48, 0.10), clamp(UV.y, 0.0, 1.0));
	vec3 col = tex.rgb * inner_mask + ring_col * ring + vec3(1.0, 0.62, 0.16) * glow * (1.0 - inner_mask);
	float alpha = clamp(inner_mask + ring + glow, 0.0, 1.0);
	COLOR = vec4(col, alpha);
}"""
	var mat := ShaderMaterial.new()
	mat.shader = sh
	return mat


static func build_ui(host: Node, joystick_script: Script) -> void:
	var bold_font: Font = _make_bold_font(0.0, 1)
	var title_font: Font = _make_bold_font(0.0, 2)
	var body_font: Font = _make_body_font()
	var layer := CanvasLayer.new()
	host.add_child(layer)
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)

	host.menu_panel = PanelContainer.new()
	host.menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var menu_bg_style := StyleBoxFlat.new()
	menu_bg_style.bg_color = Color(0.03, 0.06, 0.10, 1.0)
	menu_bg_style.content_margin_left = 0
	menu_bg_style.content_margin_right = 0
	menu_bg_style.content_margin_top = 0
	menu_bg_style.content_margin_bottom = 0
	host.menu_panel.add_theme_stylebox_override("panel", menu_bg_style)
	screen.add_child(host.menu_panel)

	# Full-bleed stylized 3D hangar background artwork
	var hangar_bg := TextureRect.new()
	hangar_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hangar_bg.texture = load("res://assets/hangar_bg.jpg") as Texture2D
	hangar_bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	hangar_bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	hangar_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.menu_panel.add_child(hangar_bg)

	# Soft radial dark vignette over hangar so 3D tank and UI controls pop cleanly
	var hangar_scrim := ColorRect.new()
	hangar_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hangar_scrim.color = Color(1.0, 1.0, 1.0, 1.0)
	hangar_scrim.material = _make_vignette_shader()
	hangar_scrim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.menu_panel.add_child(hangar_scrim)

	var menu_margin := MarginContainer.new()
	menu_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu_margin.add_theme_constant_override("margin_left", 28)
	menu_margin.add_theme_constant_override("margin_right", 28)
	menu_margin.add_theme_constant_override("margin_top", 12)
	menu_margin.add_theme_constant_override("margin_bottom", 12)
	host.menu_panel.add_child(menu_margin)

	var menu := VBoxContainer.new()
	menu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.size_flags_vertical = Control.SIZE_EXPAND_FILL
	menu.add_theme_constant_override("separation", 8)
	menu_margin.add_child(menu)

	if host._is_touch_ui():
		var mobile_builder: GDScript = load("res://scripts/mobile_menu_builder.gd")
		mobile_builder.call("build_mobile_menu", host, screen, menu, bold_font, title_font, body_font)
		_build_modals_and_hud(host, screen, joystick_script, bold_font, body_font, true)
		return

	# Top Header Bar: Circular glowing goose logo + bold gold-gradient LBPLAYGROUND title on left, glossy metallic buttons on right
	var header_row := HBoxContainer.new()
	header_row.add_theme_constant_override("separation", 12)
	menu.add_child(header_row)
	var brand_row := HBoxContainer.new()
	brand_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	brand_row.add_theme_constant_override("separation", 14)
	header_row.add_child(brand_row)

	var logo_rect := TextureRect.new()
	logo_rect.texture = load("res://assets/lb_logo.png") as Texture2D
	logo_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo_rect.stretch_mode = TextureRect.STRETCH_SCALE
	logo_rect.custom_minimum_size = Vector2(76, 76)
	logo_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	logo_rect.material = _make_circle_logo_shader()
	logo_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	brand_row.add_child(logo_rect)

	var brand_text := VBoxContainer.new()
	brand_text.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	brand_text.add_theme_constant_override("separation", 0)
	brand_row.add_child(brand_text)
	var brand_title := make_label("LBPLAYGROUND", 42, Color("ffd86b"))
	brand_title.add_theme_font_override("font", title_font)
	brand_title.add_theme_constant_override("outline_size", 5)
	brand_title.add_theme_color_override("font_outline_color", Color("160c02"))
	brand_title.add_theme_constant_override("shadow_offset_x", 0)
	brand_title.add_theme_constant_override("shadow_offset_y", 3)
	brand_title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.72))
	brand_text.add_child(brand_title)
	var brand_sub := make_label("LBTANKS  •  LABUDOVO BRDO  •  v%s" % host.APP_VERSION, 13, Color("cde4f5"))
	brand_sub.add_theme_font_override("font", body_font)
	brand_sub.add_theme_constant_override("outline_size", 2)
	brand_sub.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.85))
	brand_text.add_child(brand_sub)

	var header_actions := HBoxContainer.new()
	header_actions.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header_actions.add_theme_constant_override("separation", 12)
	header_row.add_child(header_actions)
	var menu_settings_btn := Button.new()
	menu_settings_btn.custom_minimum_size = Vector2(148, 44)
	menu_settings_btn.focus_mode = Control.FOCUS_NONE
	_apply_slice_btn_styles(menu_settings_btn, "btn_steel", "btn_steel_hover", 14.0, 12.0, 6.0)
	_populate_centered_icon_btn(menu_settings_btn, "res://assets/ui/icon_settings.svg", "SETTINGS", 16, 20, Color("f4faff"), Color(0.04, 0.09, 0.15, 0.92), bold_font)
	_wire_btn_feel(menu_settings_btn, 1.02)
	menu_settings_btn.pressed.connect(host._open_menu_settings)
	header_actions.add_child(menu_settings_btn)

	var how_to_btn := Button.new()
	how_to_btn.custom_minimum_size = Vector2(172, 44)
	how_to_btn.focus_mode = Control.FOCUS_NONE
	_apply_slice_btn_styles(how_to_btn, "btn_steel", "btn_steel_hover", 14.0, 12.0, 6.0)
	_populate_centered_icon_btn(how_to_btn, "res://assets/ui/icon_gamepad.svg", "HOW TO PLAY", 16, 22, Color("f4faff"), Color(0.04, 0.09, 0.15, 0.92), bold_font)
	_wire_btn_feel(how_to_btn, 1.02)
	how_to_btn.pressed.connect(host._open_how_to_play)
	header_actions.add_child(how_to_btn)

	# Thin glowing cyan divider line across the hangar header
	var menu_div := ColorRect.new()
	menu_div.custom_minimum_size = Vector2(0, 2)
	menu_div.color = Color(0.36, 0.78, 0.98, 0.48)
	menu_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu.add_child(menu_div)

	# 3-Column Open Hangar Body: Left = Tank Loadout (floating), Center = Live 3D Turntable, Right = Match Setup (floating)
	var cols := HBoxContainer.new()
	cols.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	cols.add_theme_constant_override("separation", 18)
	menu.add_child(cols)

	# LEFT COLUMN — TANK LOADOUT (framed in translucent hangar glass panel, equal top baseline with right column)
	var left_wrap := MarginContainer.new()
	left_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_wrap.size_flags_stretch_ratio = 1.0
	left_wrap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	left_wrap.add_theme_constant_override("margin_top", 12)
	cols.add_child(left_wrap)
	var left_glass := PanelContainer.new()
	left_glass.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_glass.add_theme_stylebox_override("panel", _make_slice_box("panel_glass", 18.0, 16.0, 14.0, Color.WHITE))
	left_wrap.add_child(left_glass)
	var left_col := VBoxContainer.new()
	left_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_col.custom_minimum_size = Vector2(316, 0)
	left_col.add_theme_constant_override("separation", 9)
	left_glass.add_child(left_col)
	left_col.add_child(_make_section_banner("TANK LOADOUT", "res://assets/ui/icon_badge_loadout.svg", Color("5cc8ff"), bold_font))

	var name_hdr := make_label("PLAYER NAME (OPTIONAL)", 13, Color("cde2f2"))
	name_hdr.add_theme_font_override("font", bold_font)
	name_hdr.add_theme_constant_override("outline_size", 2)
	name_hdr.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	left_col.add_child(name_hdr)
	host.name_field = LineEdit.new()
	host.name_field.text = host.player_name
	host.name_field.placeholder_text = "Enter nickname (max 14)"
	host.name_field.max_length = host.NAME_MAX_LEN
	host.name_field.virtual_keyboard_enabled = true
	host.name_field.select_all_on_focus = true
	host.name_field.clear_button_enabled = true
	host.name_field.custom_minimum_size = Vector2(0, 40)
	host.name_field.add_theme_font_override("font", body_font)
	host.name_field.add_theme_font_size_override("font_size", 14)
	var inp_st := _make_input_style()
	var inp_focus := inp_st.duplicate() as StyleBoxFlat
	inp_focus.border_color = Color("5cc8ff")
	host.name_field.add_theme_stylebox_override("normal", inp_st)
	host.name_field.add_theme_stylebox_override("focus", inp_focus)
	left_col.add_child(host.name_field)

	var cls_hdr := make_label("TANK CLASS", 13, Color("cde2f2"))
	cls_hdr.add_theme_font_override("font", bold_font)
	cls_hdr.add_theme_constant_override("outline_size", 2)
	cls_hdr.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	left_col.add_child(cls_hdr)
	var class_grid := GridContainer.new()
	class_grid.columns = 3
	class_grid.add_theme_constant_override("h_separation", 6)
	class_grid.add_theme_constant_override("v_separation", 6)
	left_col.add_child(class_grid)
	host.class_picker_btns.clear()
	for cls_i in range(host.TankClasses.CLASS_COUNT):
		var cls_btn := Button.new()
		cls_btn.text = ""
		cls_btn.custom_minimum_size = Vector2(104, 74)
		cls_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cls_btn.focus_mode = Control.FOCUS_NONE
		_wire_btn_feel(cls_btn, 1.022)
		cls_btn.pressed.connect(host._select_tank_class.bind(cls_i))
		var card_vb := VBoxContainer.new()
		card_vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		card_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		card_vb.add_theme_constant_override("separation", 1)
		card_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cls_btn.add_child(card_vb)
		var t_ico := TextureRect.new()
		t_ico.texture = load(host.TankClasses.class_thumb(cls_i)) as Texture2D
		t_ico.custom_minimum_size = Vector2(74, 48)
		t_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t_ico.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		t_ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vb.add_child(t_ico)
		var t_lbl := make_label(host.TankClasses.class_name_str(cls_i), 12, Color("eef6ff"))
		t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		t_lbl.add_theme_font_override("font", bold_font)
		t_lbl.add_theme_constant_override("outline_size", 2)
		t_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.13, 0.95))
		card_vb.add_child(t_lbl)
		cls_btn.set_meta("card_label", t_lbl)
		class_grid.add_child(cls_btn)
		host.class_picker_btns.append(cls_btn)

	var col_hdr := make_label("TANK COLOR", 13, Color("cde2f2"))
	col_hdr.add_theme_font_override("font", bold_font)
	col_hdr.add_theme_constant_override("outline_size", 2)
	col_hdr.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	left_col.add_child(col_hdr)
	var color_row := HBoxContainer.new()
	color_row.add_theme_constant_override("separation", 5)
	left_col.add_child(color_row)
	host.color_picker_btns.clear()
	var auto_btn := Button.new()
	auto_btn.text = "AUTO"
	auto_btn.custom_minimum_size = Vector2(54, 34)
	auto_btn.focus_mode = Control.FOCUS_NONE
	auto_btn.add_theme_font_override("font", bold_font)
	auto_btn.add_theme_font_size_override("font_size", 13)
	_wire_btn_feel(auto_btn, 1.04)
	auto_btn.pressed.connect(host._select_tank_color.bind(-1))
	color_row.add_child(auto_btn)
	host.color_picker_btns.append(auto_btn)
	for ci in range(host.COLORS.size()):
		var cbtn := Button.new()
		cbtn.text = ""
		cbtn.custom_minimum_size = Vector2(26, 34)
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.focus_mode = Control.FOCUS_NONE
		_wire_btn_feel(cbtn, 1.07)
		cbtn.pressed.connect(host._select_tank_color.bind(ci))
		color_row.add_child(cbtn)
		host.color_picker_btns.append(cbtn)

	# CENTER COLUMN — LIVE 3D 360° TANK HANGAR TURNTABLE + ICONIC STAT STRIP
	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.size_flags_stretch_ratio = 1.50
	center_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_col.add_theme_constant_override("separation", 2)
	cols.add_child(center_col)
	var preview_script: Script = preload("res://scripts/menu_tank_preview.gd")
	host.menu_tank_preview = Control.new()
	host.menu_tank_preview.name = "MenuTankPreview"
	host.menu_tank_preview.set_script(preview_script)
	host.menu_tank_preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.menu_tank_preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	host.menu_tank_preview.custom_minimum_size = Vector2(300, 230)
	center_col.add_child(host.menu_tank_preview)

	var stats_center := CenterContainer.new()
	stats_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.add_child(stats_center)
	var stats_bar_row := HBoxContainer.new()
	stats_bar_row.add_theme_constant_override("separation", 8)
	stats_center.add_child(stats_bar_row)
	var stats_pill := PanelContainer.new()
	stats_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var stats_pill_st := StyleBoxFlat.new()
	stats_pill_st.bg_color = Color(0.045, 0.085, 0.14, 0.84)
	stats_pill_st.border_width_left = 1
	stats_pill_st.border_width_top = 1
	stats_pill_st.border_width_right = 1
	stats_pill_st.border_width_bottom = 1
	stats_pill_st.border_color = Color(0.24, 0.42, 0.58, 0.65)
	stats_pill_st.corner_radius_top_left = 14
	stats_pill_st.corner_radius_top_right = 14
	stats_pill_st.corner_radius_bottom_left = 14
	stats_pill_st.corner_radius_bottom_right = 14
	stats_pill_st.content_margin_left = 14
	stats_pill_st.content_margin_right = 14
	stats_pill_st.content_margin_top = 5
	stats_pill_st.content_margin_bottom = 5
	stats_pill.add_theme_stylebox_override("panel", stats_pill_st)
	stats_bar_row.add_child(stats_pill)
	host.class_stats_row = HBoxContainer.new()
	host.class_stats_row.add_theme_constant_override("separation", 8)
	stats_pill.add_child(host.class_stats_row)
	var pc_stats_btn := Button.new()
	pc_stats_btn.text = "STATS ▸"
	pc_stats_btn.custom_minimum_size = Vector2(84, 30)
	pc_stats_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(pc_stats_btn, "btn_cyan", "btn_cyan_hover", bold_font, 12, Color("f0fcff"), 10.0, 8.0, 2.0)
	pc_stats_btn.pressed.connect(host._open_tank_stats)
	stats_bar_row.add_child(pc_stats_btn)

	# Hidden plain-text mirror kept for test compatibility
	host.class_desc_label = make_label(host.TankClasses.class_desc(host.preferred_class_idx), 12, Color("ffe08a"))
	host.class_desc_label.visible = false
	center_col.add_child(host.class_desc_label)

	# RIGHT COLUMN — MATCH SETUP (framed in matching translucent glass panel, exact top Y alignment)
	var right_wrap := MarginContainer.new()
	right_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_wrap.size_flags_stretch_ratio = 1.0
	right_wrap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	right_wrap.add_theme_constant_override("margin_top", 12)
	cols.add_child(right_wrap)
	var right_glass := PanelContainer.new()
	right_glass.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_glass.add_theme_stylebox_override("panel", _make_slice_box("panel_glass", 18.0, 16.0, 14.0, Color.WHITE))
	right_wrap.add_child(right_glass)
	var right_col := VBoxContainer.new()
	right_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_col.custom_minimum_size = Vector2(316, 0)
	right_col.add_theme_constant_override("separation", 9)
	right_glass.add_child(right_col)
	right_col.add_child(_make_section_banner("MATCH SETUP", "res://assets/ui/icon_badge_match.svg", Color("5cc8ff"), bold_font))

	var gm_hdr := make_label("GAME MODE", 13, Color("cde2f2"))
	gm_hdr.add_theme_font_override("font", bold_font)
	gm_hdr.add_theme_constant_override("outline_size", 2)
	gm_hdr.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	right_col.add_child(gm_hdr)

	# Active Mode Summary Card (opens the shared 11-mode picker modal used by Main Menu & Lobby)
	host.menu_active_mode_btn = Button.new()
	host.menu_active_mode_btn.text = ""
	host.menu_active_mode_btn.custom_minimum_size = Vector2(0, 108)
	host.menu_active_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.menu_active_mode_btn.focus_mode = Control.FOCUS_NONE
	_apply_slice_btn_styles(host.menu_active_mode_btn, "card_selected", "card_selected_hover", 16.0, 12.0, 10.0)
	_wire_btn_feel(host.menu_active_mode_btn, 1.015)
	host.menu_active_mode_btn.pressed.connect(host._open_mode_picker)
	right_col.add_child(host.menu_active_mode_btn)

	var am_row := HBoxContainer.new()
	am_row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	am_row.offset_left = 14
	am_row.offset_right = -14
	am_row.offset_top = 10
	am_row.offset_bottom = -10
	am_row.add_theme_constant_override("separation", 12)
	am_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.menu_active_mode_btn.add_child(am_row)

	host.menu_active_mode_icon = TextureRect.new()
	host.menu_active_mode_icon.texture = load(host.MenuController.mode_icon_path(host.preferred_mode)) as Texture2D
	host.menu_active_mode_icon.custom_minimum_size = Vector2(54, 54)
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

	host.menu_active_mode_title = make_label(host.ModeSystem.mode_label(host.preferred_mode), 19, Color("ffd86b"))
	host.menu_active_mode_title.add_theme_font_override("font", bold_font)
	host.menu_active_mode_title.add_theme_constant_override("outline_size", 2)
	host.menu_active_mode_title.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.11, 0.95))
	am_info.add_child(host.menu_active_mode_title)

	host.menu_active_mode_meta = make_label("SOLO  •  2+ PLAYERS", 11, Color("8cd8ff"))
	host.menu_active_mode_meta.add_theme_font_override("font", bold_font)
	am_info.add_child(host.menu_active_mode_meta)

	host.mode_desc_label = make_label("", 12, Color("d4e6f5"))
	host.mode_desc_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.mode_desc_label.add_theme_font_override("font", body_font)
	am_info.add_child(host.mode_desc_label)

	var change_mode_btn := Button.new()
	change_mode_btn.text = "CHANGE MODE (%d) ▸" % host.ModeSystem.MODES.size()
	change_mode_btn.custom_minimum_size = Vector2(0, 42)
	change_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	change_mode_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(change_mode_btn, "btn_cyan", "btn_cyan_hover", bold_font, 14, Color("f0fcff"), 12.0, 10.0, 4.0)
	_wire_btn_feel(change_mode_btn, 1.02)
	change_mode_btn.pressed.connect(host._open_mode_picker)
	right_col.add_child(change_mode_btn)

	# Collapsible ADVANCED section (AI Bots, Powerups, Arena Info) — keeps Match Setup clean by default
	host.menu_advanced_btn = Button.new()
	host.menu_advanced_btn.text = "▸  ADVANCED   (BOTS: OFF • PU: NORMAL)"
	host.menu_advanced_btn.custom_minimum_size = Vector2(0, 36)
	host.menu_advanced_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.menu_advanced_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.menu_advanced_btn, "btn_steel", "btn_steel_hover", bold_font, 12, Color("d4e8f8"), 10.0, 10.0, 4.0)
	host.menu_advanced_btn.pressed.connect(host._toggle_menu_advanced)
	right_col.add_child(host.menu_advanced_btn)

	var adv_box := VBoxContainer.new()
	adv_box.add_theme_constant_override("separation", 7)
	adv_box.visible = bool(host.menu_advanced_open)
	right_col.add_child(adv_box)
	host.menu_advanced_box = adv_box

	var bots_hdr := make_label("AI BOTS (PRACTICE / FILL)", 12, Color("cde2f2"))
	bots_hdr.add_theme_font_override("font", bold_font)
	bots_hdr.add_theme_constant_override("outline_size", 2)
	bots_hdr.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	adv_box.add_child(bots_hdr)
	var bots_row := HBoxContainer.new()
	bots_row.add_theme_constant_override("separation", 6)
	adv_box.add_child(bots_row)
	host.bot_picker_btns.clear()
	for bi in range(4):
		var bbtn := Button.new()
		bbtn.text = "OFF" if bi == 0 else "%d BOT%s" % [bi, "" if bi == 1 else "S"]
		bbtn.custom_minimum_size = Vector2(0, 36)
		bbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bbtn.focus_mode = Control.FOCUS_NONE
		bbtn.add_theme_font_override("font", bold_font)
		bbtn.add_theme_font_size_override("font_size", 13)
		bbtn.add_theme_constant_override("outline_size", 2)
		bbtn.add_theme_color_override("font_outline_color", Color(0.03, 0.07, 0.12, 0.9))
		_wire_btn_feel(bbtn, 1.025)
		bbtn.pressed.connect(host._select_menu_bots.bind(bi))
		bots_row.add_child(bbtn)
		host.bot_picker_btns.append(bbtn)

	var pu_hdr := make_label("POWERUPS ON MAP", 12, Color("cde2f2"))
	pu_hdr.add_theme_font_override("font", bold_font)
	pu_hdr.add_theme_constant_override("outline_size", 2)
	pu_hdr.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	adv_box.add_child(pu_hdr)
	var pu_row := HBoxContainer.new()
	pu_row.add_theme_constant_override("separation", 6)
	adv_box.add_child(pu_row)
	host.powerup_picker_btns.clear()
	for pfreq in host.BubbleSystem.POWERUP_FREQS:
		var pbtn := Button.new()
		pbtn.text = host.BubbleSystem.freq_label(pfreq)
		pbtn.custom_minimum_size = Vector2(0, 34)
		pbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pbtn.focus_mode = Control.FOCUS_NONE
		pbtn.add_theme_font_override("font", bold_font)
		pbtn.add_theme_font_size_override("font_size", 13)
		pbtn.add_theme_constant_override("outline_size", 2)
		pbtn.add_theme_color_override("font_outline_color", Color(0.03, 0.07, 0.12, 0.9))
		_wire_btn_feel(pbtn, 1.025)
		pbtn.pressed.connect(host._select_menu_powerup_freq.bind(pfreq))
		pu_row.add_child(pbtn)
		host.powerup_picker_btns.append(pbtn)

	# Compact Arena Info Strip (inside Advanced to save space on main hangar view)
	var arena_pill := PanelContainer.new()
	arena_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var arena_pill_st := StyleBoxFlat.new()
	arena_pill_st.bg_color = Color(0.04, 0.08, 0.135, 0.80)
	arena_pill_st.border_width_left = 1
	arena_pill_st.border_width_top = 1
	arena_pill_st.border_width_right = 1
	arena_pill_st.border_width_bottom = 1
	arena_pill_st.border_color = Color(0.22, 0.40, 0.56, 0.52)
	arena_pill_st.corner_radius_top_left = 8
	arena_pill_st.corner_radius_top_right = 8
	arena_pill_st.corner_radius_bottom_left = 8
	arena_pill_st.corner_radius_bottom_right = 8
	arena_pill_st.content_margin_left = 12
	arena_pill_st.content_margin_right = 12
	arena_pill_st.content_margin_top = 6
	arena_pill_st.content_margin_bottom = 6
	arena_pill.add_theme_stylebox_override("panel", arena_pill_st)
	adv_box.add_child(arena_pill)
	var arena_row := HBoxContainer.new()
	arena_row.add_theme_constant_override("separation", 8)
	arena_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	arena_pill.add_child(arena_row)
	var arena_dot := Panel.new()
	arena_dot.custom_minimum_size = Vector2(8, 8)
	arena_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	arena_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot_st := StyleBoxFlat.new()
	dot_st.bg_color = Color("42e88a")
	dot_st.corner_radius_top_left = 4
	dot_st.corner_radius_top_right = 4
	dot_st.corner_radius_bottom_left = 4
	dot_st.corner_radius_bottom_right = 4
	arena_dot.add_theme_stylebox_override("panel", dot_st)
	arena_row.add_child(arena_dot)
	var arena_lbl := make_label("ARENA: LABUDOVO BRDO", 12, Color("e4f3ff"))
	arena_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	arena_lbl.add_theme_font_override("font", bold_font)
	arena_row.add_child(arena_lbl)
	var arena_meta := make_label("30 HZ • ENET", 11, Color("7fa5c4"))
	arena_meta.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	arena_meta.add_theme_font_override("font", body_font)
	arena_row.add_child(arena_meta)

	# Initialize picker visuals & 3D preview state
	host._refresh_color_picker_ui()
	host._refresh_class_picker_ui()
	host._refresh_menu_mode_ui()
	host._refresh_menu_bots_ui()
	host._refresh_menu_powerup_ui()

	# Hidden server field populated from env.cfg / LBTANKS_SERVER (kept for local test harness compatibility)
	host.server_field = LineEdit.new()
	host.server_field.text = host._resolve_server_address()
	host.server_field.visible = false
	menu.add_child(host.server_field)

	# Bottom Centered Action Dock
	var dock_center := CenterContainer.new()
	dock_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	menu.add_child(dock_center)
	var dock := VBoxContainer.new()
	dock.custom_minimum_size = Vector2(780, 0)
	dock.add_theme_constant_override("separation", 8)
	dock_center.add_child(dock)

	var action_row := HBoxContainer.new()
	action_row.add_theme_constant_override("separation", 12)
	dock.add_child(action_row)

	host.connect_btn = Button.new()
	host.connect_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.connect_btn.size_flags_stretch_ratio = 1.65
	host.connect_btn.custom_minimum_size.y = 56
	host.connect_btn.focus_mode = Control.FOCUS_NONE
	_apply_slice_btn_styles(host.connect_btn, "btn_green", "btn_green_hover", 16.0, 14.0, 6.0)
	_populate_centered_icon_btn(host.connect_btn, "res://assets/ui/icon_play.svg", "QUICK PLAY (FFA)", 23, 22, Color("ffffff"), Color("082e18"), bold_font)
	_wire_btn_feel(host.connect_btn, 1.024)
	host.connect_btn.pressed.connect(host._connect_or_disconnect)
	action_row.add_child(host.connect_btn)

	host.private_room_btn = Button.new()
	host.private_room_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.private_room_btn.custom_minimum_size.y = 56
	host.private_room_btn.focus_mode = Control.FOCUS_NONE
	_apply_slice_btn_styles(host.private_room_btn, "btn_amber", "btn_amber_hover", 16.0, 14.0, 6.0)
	_populate_centered_icon_btn(host.private_room_btn, "res://assets/ui/icon_rooms.svg", "CREATE ROOM", 18, 20, Color("fff7e0"), Color("2b1704"), bold_font)
	_wire_btn_feel(host.private_room_btn, 1.0)
	host.private_room_btn.pressed.connect(host._start_public_room)
	action_row.add_child(host.private_room_btn)

	host.browse_rooms_btn = Button.new()
	host.browse_rooms_btn.custom_minimum_size = Vector2(154, 56)
	host.browse_rooms_btn.focus_mode = Control.FOCUS_NONE
	_apply_slice_btn_styles(host.browse_rooms_btn, "btn_cyan", "btn_cyan_hover", 16.0, 14.0, 6.0)
	_populate_centered_icon_btn(host.browse_rooms_btn, "res://assets/ui/icon_rooms.svg", "ROOMS", 18, 20, Color("f0fcff"), Color("071e2e"), bold_font)
	_wire_btn_feel(host.browse_rooms_btn, 1.024)
	host.browse_rooms_btn.pressed.connect(host._open_rooms_browser)
	action_row.add_child(host.browse_rooms_btn)

	var code_bar := PanelContainer.new()
	var code_bar_st := StyleBoxFlat.new()
	code_bar_st.bg_color = Color(0.04, 0.075, 0.13, 0.72)
	code_bar_st.border_width_left = 1
	code_bar_st.border_width_top = 1
	code_bar_st.border_width_right = 1
	code_bar_st.border_width_bottom = 1
	code_bar_st.border_color = Color(0.22, 0.38, 0.54, 0.45)
	code_bar_st.corner_radius_top_left = 10
	code_bar_st.corner_radius_top_right = 10
	code_bar_st.corner_radius_bottom_left = 10
	code_bar_st.corner_radius_bottom_right = 10
	code_bar_st.content_margin_left = 12
	code_bar_st.content_margin_right = 8
	code_bar_st.content_margin_top = 5
	code_bar_st.content_margin_bottom = 5
	code_bar.add_theme_stylebox_override("panel", code_bar_st)
	dock.add_child(code_bar)
	var code_row := HBoxContainer.new()
	code_row.add_theme_constant_override("separation", 10)
	code_bar.add_child(code_row)
	var code_lbl := make_label("JOIN BY CODE:", 14, Color("d4e6f5"))
	code_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	code_lbl.add_theme_font_override("font", bold_font)
	code_lbl.add_theme_constant_override("outline_size", 2)
	code_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.9))
	code_row.add_child(code_lbl)
	host.room_code_field = LineEdit.new()
	host.room_code_field.placeholder_text = "4-digit code (e.g. 4829)"
	host.room_code_field.max_length = 4
	host.room_code_field.virtual_keyboard_enabled = true
	host.room_code_field.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	host.room_code_field.select_all_on_focus = true
	host.room_code_field.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.room_code_field.custom_minimum_size = Vector2(0, 38)
	host.room_code_field.add_theme_font_override("font", body_font)
	host.room_code_field.add_theme_font_size_override("font_size", 14)
	host.room_code_field.add_theme_stylebox_override("normal", inp_st.duplicate())
	host.room_code_field.add_theme_stylebox_override("focus", inp_focus.duplicate())
	host.room_code_field.text_submitted.connect(func(_t: String) -> void: host._join_room_by_code())
	code_row.add_child(host.room_code_field)
	host.join_code_btn = Button.new()
	host.join_code_btn.custom_minimum_size = Vector2(140, 38)
	host.join_code_btn.focus_mode = Control.FOCUS_NONE
	_apply_slice_btn_styles(host.join_code_btn, "btn_steel", "btn_steel_hover", 14.0, 12.0, 4.0)
	_populate_centered_icon_btn(host.join_code_btn, "", "JOIN CODE", 15, 0, Color("eef7ff"), Color(0.04, 0.08, 0.14, 0.92), bold_font)
	_wire_btn_feel(host.join_code_btn, 1.02)
	host.join_code_btn.pressed.connect(host._join_room_by_code)
	code_row.add_child(host.join_code_btn)

	host.menu_status = make_label("PLAY joins an open public room or starts one. Use PRIVATE ROOM for friends.", 13, Color("b9d2e6"))
	host.menu_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.menu_status.add_theme_font_override("font", body_font)
	host.menu_status.add_theme_constant_override("outline_size", 2)
	host.menu_status.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.85))
	dock.add_child(host.menu_status)
	_build_modals_and_hud(host, screen, joystick_script, bold_font, body_font, false)


static func _build_modals_and_hud(host: Node, screen: Control, joystick_script: Script, bold_font: Font, body_font: Font, is_mob: bool) -> void:
	var m_title_sz: int = 36 if is_mob else 32
	var m_btn_h: int = 64 if is_mob else 54
	var m_btn_font: int = 22 if is_mob else 18
	var m_tab_h: int = 58 if is_mob else 50
	var m_tab_font: int = 22 if is_mob else 19
	var m_sub_sz: int = 20 if is_mob else 16

	# Public Rooms Browser Modal (visible over Main Menu)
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
	var rooms_modal_st := panel_style(Color(0.05, 0.09, 0.15, 0.98))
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
	var rooms_title := make_label("PUBLIC ROOMS", m_title_sz, Color("5ee8ff"))
	rooms_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rooms_title.add_theme_font_override("font", bold_font)
	rooms_stack.add_child(rooms_title)
	var rooms_sub := make_label("Join an active arena or click PLAY to auto-match", m_sub_sz, Color("a9cae0"))
	rooms_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rooms_sub.add_theme_font_override("font", body_font)
	rooms_stack.add_child(rooms_sub)
	var rooms_scroll := ScrollContainer.new()
	rooms_scroll.custom_minimum_size = Vector2(0, 180 if is_mob else 140)
	rooms_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	rooms_stack.add_child(rooms_scroll)
	host.rooms_list_box = VBoxContainer.new()
	host.rooms_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.rooms_list_box.add_theme_constant_override("separation", 8)
	rooms_scroll.add_child(host.rooms_list_box)
	host.rooms_empty_label = make_label("No open public rooms yet — press PLAY to start one!", 21 if is_mob else 17, Color("c4dae6"))
	host.rooms_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.rooms_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.rooms_empty_label.custom_minimum_size = Vector2(0, 50)
	host.rooms_empty_label.add_theme_font_override("font", body_font)
	rooms_stack.add_child(host.rooms_empty_label)
	var rooms_btns := HBoxContainer.new()
	rooms_btns.add_theme_constant_override("separation", 12)
	rooms_stack.add_child(rooms_btns)
	var rooms_create_btn := Button.new()
	rooms_create_btn.text = "CREATE ROOM"
	rooms_create_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_create_btn.custom_minimum_size.y = m_btn_h
	rooms_create_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(rooms_create_btn, "btn_green", "btn_green_hover", bold_font, m_btn_font, Color.WHITE)
	rooms_create_btn.pressed.connect(host._start_public_room)
	rooms_btns.add_child(rooms_create_btn)
	var rooms_refresh_btn := Button.new()
	rooms_refresh_btn.text = "REFRESH"
	rooms_refresh_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_refresh_btn.custom_minimum_size.y = m_btn_h
	rooms_refresh_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(rooms_refresh_btn, "btn_cyan", "btn_cyan_hover", bold_font, m_btn_font, Color("f0fcff"))
	rooms_refresh_btn.pressed.connect(host._refresh_rooms_browser)
	rooms_btns.add_child(rooms_refresh_btn)
	var rooms_close_btn := Button.new()
	rooms_close_btn.text = "CLOSE"
	rooms_close_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_close_btn.custom_minimum_size.y = m_btn_h
	rooms_close_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(rooms_close_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	rooms_close_btn.pressed.connect(host._close_rooms_browser)
	rooms_btns.add_child(rooms_close_btn)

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
	host.effect_label = make_label("", 15, Color("ffd859"))
	host.effect_label.add_theme_font_override("font", bold_font)
	host.effect_label.visible = false
	left_info.add_child(host.effect_label)
	host.match_label = make_label("", 13, Color("b9ced8"))
	host.match_label.visible = false
	left_info.add_child(host.match_label)
	host.connection_label = make_label("Connected | measuring ping...", 13, Color("93b0c2"))
	host.connection_label.visible = false
	left_info.add_child(host.connection_label)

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
	host.timer_label.add_theme_font_override("font", bold_font)
	score_info.add_child(host.timer_label)
	host.scoreboard = make_label("", 15, Color("eff5f5"))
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
	var sb_style := panel_style(Color(0.05, 0.09, 0.15, 0.96))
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
	var sb_title := make_label("MATCH SCOREBOARD", 24, Color("ffcf70"))
	sb_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sb_title.add_theme_font_override("font", bold_font)
	sb_top.add_child(sb_title)
	host.scoreboard_header_meta = make_label("FIRST TO 5  |  0/8 PLAYERS", 14, Color("9fc1d6"))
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
	hdr_row.add_child(_make_col_label("#", 13, hdr_col, 30.0, HORIZONTAL_ALIGNMENT_CENTER))
	hdr_row.add_child(_make_col_label("PLAYER", 13, hdr_col, 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
	hdr_row.add_child(_make_col_label("K", 13, Color("ffd875"), 44.0, HORIZONTAL_ALIGNMENT_CENTER))
	hdr_row.add_child(_make_col_label("D", 13, hdr_col, 44.0, HORIZONTAL_ALIGNMENT_CENTER))
	hdr_row.add_child(_make_col_label("DMG", 13, Color("ffae5c"), 72.0, HORIZONTAL_ALIGNMENT_RIGHT))
	hdr_row.add_child(_make_col_label("TAKEN", 13, Color("ff8590"), 74.0, HORIZONTAL_ALIGNMENT_RIGHT))
	hdr_row.add_child(_make_col_label("HEALED", 13, Color("6ef0a8"), 74.0, HORIZONTAL_ALIGNMENT_RIGHT))
	hdr_row.add_child(_make_col_label("STATUS", 13, hdr_col, 78.0, HORIZONTAL_ALIGNMENT_RIGHT))
	hdr_row.add_child(_make_col_label("MS", 13, hdr_col, 50.0, HORIZONTAL_ALIGNMENT_RIGHT))

	var rows_box := VBoxContainer.new()
	rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rows_box.add_theme_constant_override("separation", 6)
	sb_stack.add_child(rows_box)

	host.scoreboard_empty_label = make_label("Waiting for players...", 16, Color("9ab4c2"))
	host.scoreboard_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.scoreboard_empty_label.custom_minimum_size = Vector2(0, 48)
	host.scoreboard_empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	rows_box.add_child(host.scoreboard_empty_label)

	host.scoreboard_rows.clear()
	for _i in range(host.MAX_CLIENTS):
		var row_panel := PanelContainer.new()
		row_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_panel.visible = false
		var row_style := _make_scoreboard_row_style(Color(0.07, 0.13, 0.20, 0.90), Color(0.45, 0.65, 0.78, 0.45))
		row_panel.add_theme_stylebox_override("panel", row_style)
		rows_box.add_child(row_panel)

		var row_hbox := HBoxContainer.new()
		row_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row_hbox.add_theme_constant_override("separation", 8)
		row_panel.add_child(row_hbox)

		var rank_lbl := _make_col_label("1", 16, Color("ffd166"), 30.0, HORIZONTAL_ALIGNMENT_CENTER)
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

		var name_lbl := _make_col_label("PLAYER", 16, Color("f3f7fa"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		player_cell.add_child(name_lbl)

		var kills_lbl := _make_col_label("0", 16, Color("ffe08a"), 44.0, HORIZONTAL_ALIGNMENT_CENTER)
		var deaths_lbl := _make_col_label("0", 16, Color("c4d4de"), 44.0, HORIZONTAL_ALIGNMENT_CENTER)
		var dmg_lbl := _make_col_label("0", 16, Color("ffae5c"), 72.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var taken_lbl := _make_col_label("0", 16, Color("ff8590"), 74.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var healed_lbl := _make_col_label("0", 16, Color("6ef0a8"), 74.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var status_lbl := _make_col_label("100 HP", 14, Color("9bf3bd"), 78.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var ping_lbl := _make_col_label("--", 14, Color("9ab4c2"), 50.0, HORIZONTAL_ALIGNMENT_RIGHT)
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

	var sb_hint := make_label("Hold TAB (PC)  •  Tap top score bar or anywhere to close", 13, Color("8da8b8"))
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
	_style_ui_btn(host.hud_menu_btn, "btn_steel", "btn_steel_hover", bold_font, 26, Color("f0f8ff"), 8.0, 8.0, 4.0)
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
	var hmenu_style := panel_style(Color(0.04, 0.09, 0.15, 0.96))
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
	_style_ui_btn(host.room_badge_btn, "btn_cyan", "btn_cyan_hover", bold_font, 14, Color("e8fbff"), 12.0, 8.0, 4.0)
	host.room_badge_btn.pressed.connect(func() -> void:
		host._copy_room_code()
		host._close_hud_menu()
	)
	hmenu_box.add_child(host.room_badge_btn)

	host.hud_menu_lobby_btn = Button.new()
	host.hud_menu_lobby_btn.text = "GAME LOBBY"
	host.hud_menu_lobby_btn.custom_minimum_size = Vector2(220, 46)
	host.hud_menu_lobby_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.hud_menu_lobby_btn, "btn_steel", "btn_steel_hover", bold_font, 15, Color("f0f8ff"), 14.0, 8.0, 4.0)
	host.hud_menu_lobby_btn.pressed.connect(host._request_open_lobby)
	hmenu_box.add_child(host.hud_menu_lobby_btn)

	host.settings_button = Button.new()
	host.settings_button.text = "SETTINGS"
	host.settings_button.toggle_mode = true
	host.settings_button.custom_minimum_size = Vector2(220, 46)
	host.settings_button.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.settings_button, "btn_steel", "btn_steel_hover", bold_font, 15, Color("f0f8ff"), 14.0, 8.0, 4.0)
	hmenu_box.add_child(host.settings_button)

	host.debug_button = Button.new()
	host.debug_button.text = "DEBUG OVERLAY"
	host.debug_button.toggle_mode = true
	host.debug_button.visible = false
	host.debug_button.custom_minimum_size = Vector2(220, 44)
	host.debug_button.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.debug_button, "btn_steel", "btn_steel_hover", bold_font, 14, Color("cde2f2"), 12.0, 8.0, 4.0)
	hmenu_box.add_child(host.debug_button)

	host.hud_menu_report_btn = Button.new()
	host.hud_menu_report_btn.text = "SEND REPORT"
	host.hud_menu_report_btn.custom_minimum_size = Vector2(220, 44)
	host.hud_menu_report_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.hud_menu_report_btn, "btn_cyan", "btn_cyan_hover", bold_font, 14, Color("e8fbff"), 12.0, 8.0, 4.0)
	host.hud_menu_report_btn.pressed.connect(func() -> void:
		host._close_hud_menu()
		host._request_send_report()
	)
	hmenu_box.add_child(host.hud_menu_report_btn)

	host.disconnect_btn = Button.new()
	host.disconnect_btn.text = "LEAVE ROOM"
	host.disconnect_btn.custom_minimum_size = Vector2(220, 46)
	host.disconnect_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.disconnect_btn, "btn_amber", "btn_amber_hover", bold_font, 15, Color("fff6dc"), 14.0, 8.0, 4.0)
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
	host.debug_panel.add_theme_stylebox_override("panel", panel_style(Color(0.03, 0.08, 0.13, 0.93)))
	host.debug_panel.visible = false
	host.hud_safe.add_child(host.debug_panel)
	host.debug_label = make_label("", 14, Color("b1c6d5"))
	host.debug_panel.add_child(host.debug_label)
	host.debug_button.toggled.connect(func(enabled: bool) -> void:
		host.debug_panel.visible = enabled
		host.debug_button.text = "HIDE DEBUG" if enabled else "DEBUG OVERLAY"
	)

	host.feed_label = make_label("", 15, Color("f0f4ec"))
	host.feed_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host.feed_label.offset_left = -410
	host.feed_label.offset_right = -20
	host.feed_label.offset_top = 92
	host.feed_label.offset_bottom = 210
	host.feed_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.feed_label.visible = false
	host.hud_safe.add_child(host.feed_label)

	host.hit_marker_label = make_label("HIT", 24, Color("fff0a6"))
	host.hit_marker_label.add_theme_font_override("font", bold_font)
	host.hit_marker_label.set_anchors_preset(Control.PRESET_CENTER)
	host.hit_marker_label.offset_left = -120
	host.hit_marker_label.offset_right = 120
	host.hit_marker_label.offset_top = -62
	host.hit_marker_label.offset_bottom = -24
	host.hit_marker_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.hit_marker_label.visible = false
	host.hud_safe.add_child(host.hit_marker_label)

	host.streak_banner_label = make_label("", 32, Color("ffcf70"))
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
	var kb_style := panel_style(Color(0.22, 0.05, 0.08, 0.94))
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
	host.killer_banner_label = make_label("", 18, Color("ffd6dc"))
	host.killer_banner_label.add_theme_font_override("font", bold_font)
	host.killer_banner_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.killer_banner_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kb_vbox.add_child(host.killer_banner_label)
	host.killer_recap_detail_label = make_label("", 14, Color("ffcf70"))
	host.killer_recap_detail_label.add_theme_font_override("font", bold_font)
	host.killer_recap_detail_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.killer_recap_detail_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	kb_vbox.add_child(host.killer_recap_detail_label)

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
	var rcb_style := panel_style(Color(0.05, 0.10, 0.17, 0.95))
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
	host.respawn_class_title = make_label("SWITCH TANK:", 15, Color("ffcf70"))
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
		_wire_btn_feel(rbtn, 1.0)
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
		var r_lbl := make_label(host.TankClasses.class_short(rcls_i), 13, Color("eef6ff"))
		r_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		r_lbl.add_theme_font_override("font", bold_font)
		r_lbl.add_theme_constant_override("outline_size", 2)
		r_lbl.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.10, 0.95))
		rcard_vb.add_child(r_lbl)
		rbtn.set_meta("card_label", r_lbl)
		rcb_grid.add_child(rbtn)
		host.respawn_class_btns.append(rbtn)

	# Solo Practice quick bar (visible whenever 1 human is in the room, for live testing of classes & 4 bot difficulties)
	host.solo_practice_bar = HBoxContainer.new()
	host.solo_practice_bar.set_anchors_preset(Control.PRESET_CENTER_TOP)
	host.solo_practice_bar.offset_left = -310
	host.solo_practice_bar.offset_right = 310
	host.solo_practice_bar.offset_top = 104
	host.solo_practice_bar.offset_bottom = 144
	host.solo_practice_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	host.solo_practice_bar.add_theme_constant_override("separation", 8)
	host.solo_practice_bar.visible = false
	host.hud_safe.add_child(host.solo_practice_bar)

	host.solo_bot_btn = Button.new()
	host.solo_bot_btn.text = "BOTS: OFF"
	host.solo_bot_btn.custom_minimum_size = Vector2(118, 38)
	host.solo_bot_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.solo_bot_btn, "btn_cyan", "btn_cyan_hover", bold_font, 14, Color("e8fbff"), 10.0, 8.0, 4.0)
	host.solo_bot_btn.pressed.connect(host._cycle_bot_count)
	host.solo_practice_bar.add_child(host.solo_bot_btn)

	host.solo_diff_btn = Button.new()
	host.solo_diff_btn.text = "AI: HARD"
	host.solo_diff_btn.custom_minimum_size = Vector2(118, 38)
	host.solo_diff_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.solo_diff_btn, "btn_amber", "btn_amber_hover", bold_font, 14, Color("fff3cf"), 10.0, 8.0, 4.0)
	host.solo_diff_btn.pressed.connect(host._cycle_bot_difficulty)
	host.solo_practice_bar.add_child(host.solo_diff_btn)

	host.solo_class_btn = Button.new()
	host.solo_class_btn.text = "CLASS: MED"
	host.solo_class_btn.custom_minimum_size = Vector2(142, 38)
	host.solo_class_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.solo_class_btn, "btn_steel", "btn_steel_hover", bold_font, 14, Color("e8f4fc"), 10.0, 8.0, 4.0)
	host.solo_class_btn.pressed.connect(host._cycle_tank_class)
	host.solo_practice_bar.add_child(host.solo_class_btn)

	host.solo_stats_label = make_label("", 13, Color("ffe082"))
	host.solo_stats_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.solo_stats_label.add_theme_font_override("font", bold_font)
	host.solo_stats_label.visible = false
	host.solo_practice_bar.add_child(host.solo_stats_label)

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
	host.prep_title_label = make_label("GET READY — 3", 20, Color("ffd859"))
	host.prep_title_label.add_theme_font_override("font", bold_font)
	host.prep_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb_col.add_child(host.prep_title_label)
	host.prep_sub_label = make_label("Spend your Upgrade Points!", 13, Color("dce7ef"))
	host.prep_sub_label.add_theme_font_override("font", body_font)
	host.prep_sub_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb_col.add_child(host.prep_sub_label)
	host.prep_ready_btn = Button.new()
	host.prep_ready_btn.text = "READY"
	host.prep_ready_btn.custom_minimum_size = Vector2(104, 42)
	host.prep_ready_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.prep_ready_btn, "btn_green", "btn_green_hover", bold_font, 15, Color("f4fff7"), 10.0, 10.0, 4.0)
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
	_style_ui_btn(host.forge_upgrade_btn, "btn_amber", "btn_amber_hover", bold_font, 17 if fg_mob else 15, Color("fff8dc"), 12.0, 14.0, 5.0)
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
	host.forge_points_label = make_label("TANK FORGE  •  5 UP", 19 if fg_mob else 16, Color("ffd859"))
	host.forge_points_label.add_theme_font_override("font", bold_font)
	host.forge_points_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	fg_hdr.add_child(host.forge_points_label)
	var fg_close_btn := Button.new()
	fg_close_btn.text = "X"
	fg_close_btn.custom_minimum_size = Vector2(44, 44) if fg_mob else Vector2(32, 28)
	fg_close_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(fg_close_btn, "btn_steel", "btn_steel_hover", bold_font, 16 if fg_mob else 13, Color("dce7ef"), 8.0, 6.0, 2.0, 1.0)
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
		var name_l := make_label("[%s] %s" % [str(smeta["key"]), str(smeta["label"])], 17 if fg_mob else 15, scol)
		name_l.add_theme_font_override("font", bold_font)
		lbl_col.add_child(name_l)
		var desc_l := make_label(str(smeta["desc"]), 13 if fg_mob else 11, Color("b9cad6"))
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
		_style_ui_btn(plus_btn, "btn_cyan", "btn_cyan_hover", bold_font, 22 if fg_mob else 17, Color("f0fcff"), 8.0, 6.0, 2.0, 1.0)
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
	_style_ui_btn(host.forge_prep_ready_btn, "btn_green", "btn_green_hover", bold_font, 16 if fg_mob else 14, Color("f4fff7"), 10.0, 12.0, 4.0)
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
	_style_ui_btn(fg_add_btn, "btn_amber", "btn_amber_hover", bold_font, 12, Color("fff8dc"), 8.0, 10.0, 3.0, 1.0)
	fg_add_btn.pressed.connect(host._request_forge_practice_up)
	host.forge_practice_row.add_child(fg_add_btn)
	var fg_rst_btn := Button.new()
	fg_rst_btn.text = "RESET BUILD"
	fg_rst_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(fg_rst_btn, "btn_steel", "btn_steel_hover", bold_font, 12, Color("ff9d91"), 8.0, 10.0, 3.0, 1.0)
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
	_style_ui_btn(spec_prev_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
	spec_prev_btn.pressed.connect(host._cycle_spectate.bind(-1))
	host.spectate_bar.add_child(spec_prev_btn)

	var spec_pill := PanelContainer.new()
	spec_pill.custom_minimum_size = Vector2(280, 44)
	var sp_style := panel_style(Color(0.05, 0.10, 0.17, 0.90))
	sp_style.border_width_left = 1
	sp_style.border_width_top = 1
	sp_style.border_width_right = 1
	sp_style.border_width_bottom = 1
	sp_style.border_color = Color(1.0, 0.85, 0.35, 0.55)
	sp_style.content_margin_left = 12
	sp_style.content_margin_right = 12
	spec_pill.add_theme_stylebox_override("panel", sp_style)
	host.spectate_bar.add_child(spec_pill)

	host.spectate_label = make_label("SPECTATING", 15, Color("ffd859"))
	host.spectate_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.spectate_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.spectate_label.add_theme_font_override("font", bold_font)
	spec_pill.add_child(host.spectate_label)

	var spec_next_btn := Button.new()
	spec_next_btn.text = "NEXT >"
	spec_next_btn.custom_minimum_size = Vector2(96, 44)
	spec_next_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(spec_next_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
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
	var drive_hint := make_label("MOVE", 15, Color("d8e6df"))
	drive_hint.anchor_top = 1.0
	drive_hint.anchor_bottom = 1.0
	drive_hint.offset_left = 88.0
	drive_hint.offset_right = 178.0
	drive_hint.offset_top = -220.0
	drive_hint.offset_bottom = -196.0
	drive_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drive_hint.visible = show_touch_sticks
	host.hud_safe.add_child(drive_hint)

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
	aim_hint.visible = show_touch_sticks
	host.hud_safe.add_child(aim_hint)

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
	host.scope_button.text = "SCOPE"
	host.scope_button.toggle_mode = true
	host.scope_button.anchor_left = 1.0
	host.scope_button.anchor_right = 1.0
	host.scope_button.anchor_top = 0.0
	host.scope_button.anchor_bottom = 0.0
	host.scope_button.offset_left = -132.0
	host.scope_button.offset_right = -20.0
	host.scope_button.offset_top = 216.0
	host.scope_button.offset_bottom = 272.0
	host.scope_button.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.scope_button, "btn_amber", "btn_amber_hover", bold_font, 16, Color("fff6dc"), 14.0, 10.0, 4.0)
	host.scope_button.toggled.connect(func(on: bool) -> void:
		host._set_scope(on)
		host._play_sound("ui_click", 0.06 if on else -0.04)
	)
	host.hud_safe.add_child(host.scope_button)

	host.chat_button = Button.new()
	host.chat_button.text = "CHAT"
	host.chat_button.toggle_mode = true
	host.chat_button.anchor_left = 1.0
	host.chat_button.anchor_right = 1.0
	host.chat_button.anchor_top = 0.0
	host.chat_button.anchor_bottom = 0.0
	host.chat_button.offset_left = -304.0
	host.chat_button.offset_right = -200.0
	host.chat_button.offset_top = 84.0
	host.chat_button.offset_bottom = 136.0
	host.chat_button.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.chat_button, "btn_steel", "btn_steel_hover", bold_font, 15, Color("ffe59e"), 14.0, 10.0, 4.0)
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
	var qcb_style := panel_style(Color(0.04, 0.09, 0.15, 0.94))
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
		_style_ui_btn(qb, "chip_default", "chip_hover", bold_font, 13, Color(str(qdef["color"])), 10.0, 6.0, 2.0, 1.02)
		var captured_qidx: int = qidx
		qb.pressed.connect(func() -> void:
			host._send_quick_chat(captured_qidx)
		)
		qc_row.add_child(qb)
	host.chat_button.toggled.connect(func(enabled: bool) -> void:
		host.quick_chat_bar.visible = enabled
		host.chat_button.text = "CLOSE" if enabled else "CHAT"
	)

	# Keep full-screen overlays and respawn class bar above HUD buttons & joysticks so taps are never swallowed
	host.hud_safe.move_child(host.respawn_class_bar, host.hud_safe.get_child_count() - 1)
	host.hud_safe.move_child(host.scoreboard_overlay, host.hud_safe.get_child_count() - 1)
	host.hud_safe.move_child(host.minimap_overlay, host.hud_safe.get_child_count() - 1)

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
	var set_style := panel_style(Color(0.05, 0.10, 0.16, 0.98))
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
	var settings_title := make_label("SETTINGS", m_title_sz, Color("ffcf70"))
	settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_title.add_theme_font_override("font", bold_font)
	settings_stack.add_child(settings_title)

	# Tab bar: MATCH | GAMEPLAY | DISPLAY
	var tab_bar := HBoxContainer.new()
	tab_bar.add_theme_constant_override("separation", 12 if is_mob else 10)
	settings_stack.add_child(tab_bar)
	host.settings_tab_btns.clear()
	host.settings_tab_panels.clear()
	var tab_names: Array[String] = ["MATCH", "GAMEPLAY", "DISPLAY"]
	for ti in range(tab_names.size()):
		var tbtn := Button.new()
		tbtn.text = tab_names[ti]
		tbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tbtn.custom_minimum_size.y = m_tab_h
		tbtn.focus_mode = Control.FOCUS_NONE
		tbtn.add_theme_font_override("font", bold_font)
		tbtn.add_theme_font_size_override("font_size", m_tab_font)
		_wire_btn_feel(tbtn, 1.02)
		tbtn.pressed.connect(host._select_settings_tab.bind(ti))
		tab_bar.add_child(tbtn)
		host.settings_tab_btns.append(tbtn)

	var set_div := ColorRect.new()
	set_div.custom_minimum_size = Vector2(0, 2)
	set_div.color = Color(1.0, 0.81, 0.44, 0.24)
	set_div.mouse_filter = Control.MOUSE_FILTER_IGNORE
	settings_stack.add_child(set_div)

	# TAB 0 — MATCH (Mode, Bots, Class, Lobby, Leaderboard, Help)
	var tab_match := VBoxContainer.new()
	tab_match.add_theme_constant_override("separation", 12)
	settings_stack.add_child(tab_match)
	host.settings_tab_panels.append(tab_match)
	var match_row1 := HBoxContainer.new()
	match_row1.add_theme_constant_override("separation", 12)
	tab_match.add_child(match_row1)
	host.mode_toggle_btn = Button.new()
	host.mode_toggle_btn.text = "MODE: FREE FOR ALL"
	host.mode_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.mode_toggle_btn.custom_minimum_size.y = m_btn_h
	host.mode_toggle_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.mode_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.mode_toggle_btn.pressed.connect(host._cycle_game_mode)
	match_row1.add_child(host.mode_toggle_btn)
	host.bots_toggle_btn = Button.new()
	host.bots_toggle_btn.text = "AI BOTS: OFF"
	host.bots_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.bots_toggle_btn.custom_minimum_size.y = m_btn_h
	host.bots_toggle_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.bots_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.bots_toggle_btn.pressed.connect(host._cycle_bot_count)
	match_row1.add_child(host.bots_toggle_btn)
	host.class_toggle_btn = Button.new()
	host.class_toggle_btn.text = "TANK CLASS: MEDIUM"
	host.class_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.class_toggle_btn.custom_minimum_size.y = m_btn_h
	host.class_toggle_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.class_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.class_toggle_btn.pressed.connect(host._cycle_tank_class)
	var match_row1b := HBoxContainer.new()
	match_row1b.add_theme_constant_override("separation", 12)
	tab_match.add_child(match_row1b)
	match_row1b.add_child(host.class_toggle_btn)
	host.powerup_toggle_btn = Button.new()
	host.powerup_toggle_btn.text = "POWERUPS: NORMAL"
	host.powerup_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.powerup_toggle_btn.custom_minimum_size.y = m_btn_h
	host.powerup_toggle_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.powerup_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.powerup_toggle_btn.pressed.connect(host._cycle_powerup_freq)
	match_row1b.add_child(host.powerup_toggle_btn)
	var match_row2 := HBoxContainer.new()
	match_row2.add_theme_constant_override("separation", 12)
	tab_match.add_child(match_row2)
	host.lobby_open_btn = Button.new()
	host.lobby_open_btn.text = "OPEN MATCH LOBBY"
	host.lobby_open_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_open_btn.custom_minimum_size.y = m_btn_h
	host.lobby_open_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_open_btn, "btn_cyan", "btn_cyan_hover", bold_font, m_btn_font, Color("f0fcff"))
	host.lobby_open_btn.pressed.connect(host._request_open_lobby)
	match_row2.add_child(host.lobby_open_btn)
	var lb_settings_btn := Button.new()
	lb_settings_btn.text = "LEADERBOARD"
	lb_settings_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lb_settings_btn.custom_minimum_size.y = m_btn_h
	lb_settings_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(lb_settings_btn, "btn_cyan", "btn_cyan_hover", bold_font, m_btn_font, Color("f0fcff"))
	lb_settings_btn.pressed.connect(host._open_leaderboard)
	match_row2.add_child(lb_settings_btn)
	var htp_settings_btn := Button.new()
	htp_settings_btn.text = "HOW TO PLAY"
	htp_settings_btn.custom_minimum_size.y = m_btn_h
	htp_settings_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(htp_settings_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	htp_settings_btn.pressed.connect(host._open_how_to_play)
	tab_match.add_child(htp_settings_btn)

	# TAB 1 — GAMEPLAY (Camera, Aim Guide, Deadzone, Sound, Shake)
	var tab_game := VBoxContainer.new()
	tab_game.add_theme_constant_override("separation", 12)
	settings_stack.add_child(tab_game)
	host.settings_tab_panels.append(tab_game)
	host.camera_mode_btn = Button.new()
	host.camera_mode_btn.custom_minimum_size.y = m_btn_h
	host.camera_mode_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.camera_mode_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.camera_mode_btn.pressed.connect(host._cycle_camera_preset)
	tab_game.add_child(host.camera_mode_btn)
	var game_row1 := HBoxContainer.new()
	game_row1.add_theme_constant_override("separation", 12)
	tab_game.add_child(game_row1)
	host.aim_guide_btn = Button.new()
	host.aim_guide_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.aim_guide_btn.custom_minimum_size.y = m_btn_h
	host.aim_guide_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.aim_guide_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.aim_guide_btn.pressed.connect(host._toggle_aim_guide)
	game_row1.add_child(host.aim_guide_btn)
	host.deadzone_btn = Button.new()
	host.deadzone_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.deadzone_btn.custom_minimum_size.y = m_btn_h
	host.deadzone_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.deadzone_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.deadzone_btn.pressed.connect(host._cycle_deadzone)
	game_row1.add_child(host.deadzone_btn)
	host.scope_stick_mode_btn = Button.new()
	host.scope_stick_mode_btn.text = "SCOPE STICK: FIRE ONLY"
	host.scope_stick_mode_btn.custom_minimum_size.y = m_btn_h
	host.scope_stick_mode_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.scope_stick_mode_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.scope_stick_mode_btn.pressed.connect(host._toggle_scope_stick_mode)
	tab_game.add_child(host.scope_stick_mode_btn)
	var game_row2 := HBoxContainer.new()
	game_row2.add_theme_constant_override("separation", 12)
	tab_game.add_child(game_row2)
	host.sound_toggle_btn = Button.new()
	host.sound_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.sound_toggle_btn.custom_minimum_size.y = m_btn_h
	host.sound_toggle_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.sound_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.sound_toggle_btn.pressed.connect(host._toggle_sound)
	game_row2.add_child(host.sound_toggle_btn)
	host.shake_toggle_btn = Button.new()
	host.shake_toggle_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.shake_toggle_btn.custom_minimum_size.y = m_btn_h
	host.shake_toggle_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.shake_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.shake_toggle_btn.pressed.connect(host._toggle_shake)
	game_row2.add_child(host.shake_toggle_btn)

	var game_row3 := HBoxContainer.new()
	game_row3.add_theme_constant_override("separation", 12)
	tab_game.add_child(game_row3)
	var vol_box := HBoxContainer.new()
	vol_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vol_box.add_theme_constant_override("separation", 10)
	game_row3.add_child(vol_box)
	host.volume_value_label = make_label("VOLUME: 50%", 20 if is_mob else 17, Color("dcecf7"))
	host.volume_value_label.custom_minimum_size.x = 148 if is_mob else 124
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
	host.haptic_toggle_btn = Button.new()
	host.haptic_toggle_btn.custom_minimum_size = Vector2(180 if is_mob else 150, m_btn_h)
	host.haptic_toggle_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.haptic_toggle_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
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
	_style_ui_btn(host.time_of_day_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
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
	_style_ui_btn(host.fps_limit_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.fps_limit_btn.pressed.connect(host._toggle_fps_limit)
	perf_row.add_child(host.fps_limit_btn)
	host.graphics_quality_btn = Button.new()
	host.graphics_quality_btn.text = "GRAPHICS: HIGH"
	host.graphics_quality_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.graphics_quality_btn.custom_minimum_size.y = m_btn_h
	host.graphics_quality_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.graphics_quality_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.graphics_quality_btn.pressed.connect(host._toggle_graphics_quality)
	perf_row.add_child(host.graphics_quality_btn)

	var dev_report_row := HBoxContainer.new()
	dev_report_row.add_theme_constant_override("separation", 12)
	tab_disp.add_child(dev_report_row)
	host.dev_mode_btn = Button.new()
	host.dev_mode_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.dev_mode_btn.custom_minimum_size.y = m_btn_h
	host.dev_mode_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.dev_mode_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.dev_mode_btn.pressed.connect(host._toggle_dev_mode)
	dev_report_row.add_child(host.dev_mode_btn)
	host.send_report_btn = Button.new()
	host.send_report_btn.text = "SEND REPORT"
	host.send_report_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.send_report_btn.custom_minimum_size.y = m_btn_h
	host.send_report_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.send_report_btn, "btn_cyan", "btn_cyan_hover", bold_font, m_btn_font)
	host.send_report_btn.pressed.connect(host._request_send_report)
	dev_report_row.add_child(host.send_report_btn)

	var hud_row1 := HBoxContainer.new()
	hud_row1.add_theme_constant_override("separation", 12)
	tab_disp.add_child(hud_row1)
	host.minimap_pos_btn = Button.new()
	host.minimap_pos_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.minimap_pos_btn.custom_minimum_size.y = m_btn_h
	host.minimap_pos_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.minimap_pos_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.minimap_pos_btn.pressed.connect(host._cycle_minimap_pos)
	hud_row1.add_child(host.minimap_pos_btn)
	host.hud_hand_btn = Button.new()
	host.hud_hand_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.hud_hand_btn.custom_minimum_size.y = m_btn_h
	host.hud_hand_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.hud_hand_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font)
	host.hud_hand_btn.pressed.connect(host._toggle_left_handed_hud)
	hud_row1.add_child(host.hud_hand_btn)

	var hud_row2 := HBoxContainer.new()
	hud_row2.add_theme_constant_override("separation", 10)
	tab_disp.add_child(hud_row2)
	host.hud_scale_label = make_label("HUD SIZE: 100%", 18 if is_mob else 15, Color("dcecf7"))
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
	host.hud_opacity_label = make_label("OPACITY: 92%", 18 if is_mob else 15, Color("dcecf7"))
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
	_style_ui_btn(hud_edit_btn, "btn_cyan", "btn_cyan_hover", bold_font, 16 if is_mob else 13)
	hud_edit_btn.pressed.connect(host._open_hud_editor)
	hud_row3.add_child(hud_edit_btn)
	var hud_reset_btn := Button.new()
	hud_reset_btn.text = "RESET HUD"
	hud_reset_btn.custom_minimum_size = Vector2(130 if is_mob else 112, 44 if is_mob else 36)
	hud_reset_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(hud_reset_btn, "btn_steel", "btn_steel_hover", bold_font, 16 if is_mob else 13)
	hud_reset_btn.pressed.connect(host._reset_hud_layout)
	hud_row3.add_child(hud_reset_btn)
	var disp_hint := make_label("Unlock Dev Mode with code to access debug overlay & all experimental modes/tanks.", 18 if is_mob else 15, Color("9cb8c9"))
	disp_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	disp_hint.add_theme_font_override("font", body_font)
	tab_disp.add_child(disp_hint)

	host._select_settings_tab(0)

	var close_settings_btn := Button.new()
	close_settings_btn.text = "CLOSE"
	close_settings_btn.custom_minimum_size.y = 64 if is_mob else 56
	close_settings_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(close_settings_btn, "btn_green", "btn_green_hover", bold_font, 24 if is_mob else 20, Color.WHITE, 14.0, 14.0, 5.0)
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
	var dev_m_style := panel_style(Color(0.05, 0.09, 0.16, 0.98))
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
	var dev_title := make_label("UNLOCK DEV MODE", 22, Color("ffcf70"))
	dev_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dev_title.add_theme_font_override("font", bold_font)
	dev_box.add_child(dev_title)
	var dev_sub := make_label("Enter developer access code:", 14, Color("b9d3e3"))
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
	host.dev_code_error_label = make_label("", 13, Color("ff7b7b"))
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
	_style_ui_btn(dev_cancel_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	dev_cancel_btn.pressed.connect(host._close_dev_unlock_modal)
	dev_btns.add_child(dev_cancel_btn)
	var dev_ok_btn := Button.new()
	dev_ok_btn.text = "UNLOCK"
	dev_ok_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dev_ok_btn.custom_minimum_size.y = 44
	dev_ok_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(dev_ok_btn, "btn_green", "btn_green_hover", bold_font, 15, Color.WHITE)
	dev_ok_btn.pressed.connect(func() -> void:
		host._submit_dev_code("")
	)
	dev_btns.add_child(dev_ok_btn)

	host.end_panel = PanelContainer.new()
	host.end_panel.set_anchors_preset(Control.PRESET_CENTER)
	host.end_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	host.end_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	host.end_panel.offset_left = -420
	host.end_panel.offset_right = 420
	host.end_panel.offset_top = 0
	host.end_panel.offset_bottom = 0
	host.end_panel.custom_minimum_size = Vector2(840, 0)
	var end_style := panel_style(Color(0.05, 0.09, 0.15, 0.97))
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
	host.result_label = make_label("ROUND OVER", 34, Color("ffcf70"))
	host.result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.result_label.add_theme_font_override("font", bold_font)
	end_stack.add_child(host.result_label)
	host.end_subtitle_label = make_label("", 16, Color("a9cae0"))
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
	ehdr_row.add_child(_make_col_label("#", 13, hdr_col, 28.0, HORIZONTAL_ALIGNMENT_CENTER))
	ehdr_row.add_child(_make_col_label("PLAYER", 13, hdr_col, 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
	ehdr_row.add_child(_make_col_label("K/D", 13, Color("ffd875"), 56.0, HORIZONTAL_ALIGNMENT_CENTER))
	ehdr_row.add_child(_make_col_label("DMG", 13, Color("ffae5c"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT))
	ehdr_row.add_child(_make_col_label("TAKEN", 13, Color("ff8590"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT))
	ehdr_row.add_child(_make_col_label("HEALED", 13, Color("6ef0a8"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT))
	ehdr_row.add_child(_make_col_label("REMATCH", 13, hdr_col, 86.0, HORIZONTAL_ALIGNMENT_RIGHT))

	var end_rows_box := VBoxContainer.new()
	end_rows_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_rows_box.add_theme_constant_override("separation", 6)
	end_stack.add_child(end_rows_box)
	host.end_rows.clear()
	for _ei in range(host.MAX_CLIENTS):
		var erow_panel := PanelContainer.new()
		erow_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		erow_panel.visible = false
		var erow_style := _make_scoreboard_row_style(Color(0.07, 0.13, 0.20, 0.90), Color(0.45, 0.65, 0.78, 0.45))
		erow_panel.add_theme_stylebox_override("panel", erow_style)
		end_rows_box.add_child(erow_panel)
		var erow_hbox := HBoxContainer.new()
		erow_hbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
		erow_hbox.add_theme_constant_override("separation", 8)
		erow_panel.add_child(erow_hbox)
		var erank := _make_col_label("1", 15, Color("ffd166"), 28.0, HORIZONTAL_ALIGNMENT_CENTER)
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
		var ename := _make_col_label("PLAYER", 15, Color("f3f7fa"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		epcell.add_child(ename)
		var ekd := _make_col_label("0 / 0", 15, Color("ffe08a"), 56.0, HORIZONTAL_ALIGNMENT_CENTER)
		var edmg := _make_col_label("0", 15, Color("ffae5c"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var etaken := _make_col_label("0", 15, Color("ff8590"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var ehealed := _make_col_label("0", 15, Color("6ef0a8"), 68.0, HORIZONTAL_ALIGNMENT_RIGHT)
		var eready := _make_col_label("WAITING", 13, Color("8fa8ba"), 86.0, HORIZONTAL_ALIGNMENT_RIGHT)
		erow_hbox.add_child(ekd)
		erow_hbox.add_child(edmg)
		erow_hbox.add_child(etaken)
		erow_hbox.add_child(ehealed)
		erow_hbox.add_child(eready)
		host.end_rows.append({
			"panel": erow_panel, "style": erow_style, "swatch_style": esw_st,
			"rank": erank, "name": ename, "kd": ekd, "dmg": edmg, "taken": etaken, "healed": ehealed, "ready": eready
		})

	host.end_mvp_label = make_label("", 15, Color("ffd859"))
	host.end_mvp_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.end_mvp_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.end_mvp_label.add_theme_font_override("font", bold_font)
	host.end_mvp_label.visible = false
	end_stack.add_child(host.end_mvp_label)
	host.end_ready_label = make_label("Ready: 0 / 0", 14, Color("9fc1d6"))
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
	_style_ui_btn(host.end_mode_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_mode_btn.pressed.connect(host._cycle_game_mode)
	end_cfg_row.add_child(host.end_mode_btn)
	host.end_bots_btn = Button.new()
	host.end_bots_btn.text = "BOTS: OFF"
	host.end_bots_btn.custom_minimum_size = Vector2(120, 44)
	host.end_bots_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.end_bots_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_bots_btn.pressed.connect(host._cycle_bot_count)
	end_cfg_row.add_child(host.end_bots_btn)
	host.end_bdiff_btn = Button.new()
	host.end_bdiff_btn.text = "AI: HARD"
	host.end_bdiff_btn.custom_minimum_size = Vector2(124, 44)
	host.end_bdiff_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.end_bdiff_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_bdiff_btn.pressed.connect(host._cycle_bot_difficulty)
	end_cfg_row.add_child(host.end_bdiff_btn)
	host.end_powerup_btn = Button.new()
	host.end_powerup_btn.text = "PU: NORMAL"
	host.end_powerup_btn.custom_minimum_size = Vector2(142, 44)
	host.end_powerup_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.end_powerup_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
	host.end_powerup_btn.pressed.connect(host._cycle_powerup_freq)
	end_cfg_row.add_child(host.end_powerup_btn)
	host.end_class_btn = Button.new()
	host.end_class_btn.text = "CLASS: MEDIUM"
	host.end_class_btn.custom_minimum_size = Vector2(166, 44)
	host.end_class_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.end_class_btn, "btn_steel", "btn_steel_hover", bold_font, 15)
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
	_style_ui_btn(host.rematch_btn, "btn_green", "btn_green_hover", bold_font, 19, Color.WHITE, 16.0, 14.0, 6.0)
	host.rematch_btn.pressed.connect(host._vote_rematch)
	end_btns.add_child(host.rematch_btn)
	host.end_lobby_btn = Button.new()
	host.end_lobby_btn.text = "LOBBY"
	host.end_lobby_btn.custom_minimum_size = Vector2(126, 54)
	host.end_lobby_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.end_lobby_btn, "btn_amber", "btn_amber_hover", bold_font, 17, Color("fff6dc"), 12.0, 10.0, 4.0)
	host.end_lobby_btn.pressed.connect(host._request_open_lobby)
	end_btns.add_child(host.end_lobby_btn)
	var end_lb_btn := Button.new()
	end_lb_btn.text = "RANKS"
	end_lb_btn.custom_minimum_size = Vector2(120, 54)
	end_lb_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(end_lb_btn, "btn_cyan", "btn_cyan_hover", bold_font, 17, Color("f0fcff"), 12.0, 10.0, 4.0)
	end_lb_btn.pressed.connect(host._open_leaderboard)
	end_btns.add_child(end_lb_btn)
	var end_leave_btn := Button.new()
	end_leave_btn.text = "LEAVE"
	end_leave_btn.custom_minimum_size = Vector2(114, 54)
	end_leave_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(end_leave_btn, "btn_steel", "btn_steel_hover", bold_font, 17, Color("ffb3b3"), 12.0, 10.0, 4.0)
	end_leave_btn.pressed.connect(host._connect_or_disconnect)
	end_btns.add_child(end_leave_btn)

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
	var lobby_title := make_label("MATCH LOBBY", 24, Color("ffcf70"))
	lobby_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lobby_title.add_theme_font_override("font", bold_font)
	lobby_room_row.add_child(lobby_title)
	host.lobby_room_label = make_label("#----  •  PUBLIC", 16, Color("a9cae0"))
	host.lobby_room_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_room_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.lobby_room_label.clip_text = true
	host.lobby_room_label.add_theme_font_override("font", bold_font)
	lobby_room_row.add_child(host.lobby_room_label)
	host.lobby_copy_btn = Button.new()
	host.lobby_copy_btn.text = "COPY"
	host.lobby_copy_btn.custom_minimum_size = Vector2(96, 44)
	host.lobby_copy_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_copy_btn, "btn_cyan", "btn_cyan_hover", bold_font, 15, Color("f0fcff"), 10.0, 8.0, 4.0)
	host.lobby_copy_btn.pressed.connect(host._copy_room_code)
	lobby_room_row.add_child(host.lobby_copy_btn)
	host.lobby_privacy_btn = Button.new()
	host.lobby_privacy_btn.text = "PUBLIC"
	host.lobby_privacy_btn.custom_minimum_size = Vector2(110, 44)
	host.lobby_privacy_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_privacy_btn, "btn_amber", "btn_amber_hover", bold_font, 15, Color("fff6dc"), 10.0, 8.0, 4.0)
	host.lobby_privacy_btn.pressed.connect(host._toggle_room_privacy)
	lobby_room_row.add_child(host.lobby_privacy_btn)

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
	host.lobby_mode_summary_lbl = make_label("FREE FOR ALL  •  5m  •  10K  •  BOTS: OFF", 16, Color("eef6ff"))
	host.lobby_mode_summary_lbl.clip_text = true
	host.lobby_mode_summary_lbl.add_theme_font_override("font", bold_font)
	mode_txt_vb.add_child(host.lobby_mode_summary_lbl)
	host.lobby_desc_label = make_label("Every tank for themselves. First to target kills wins.", 13, Color("ffd859"))
	host.lobby_desc_label.clip_text = true
	host.lobby_desc_label.add_theme_font_override("font", body_font)
	mode_txt_vb.add_child(host.lobby_desc_label)
	host.lobby_meta_label = make_label("", 12, Color("a9cae0"))
	host.lobby_meta_label.visible = false
	mode_txt_vb.add_child(host.lobby_meta_label)
	host.lobby_mode_btn = Button.new()
	host.lobby_mode_btn.text = "CHANGE MODE ▾"
	host.lobby_mode_btn.custom_minimum_size = Vector2(174, 44)
	host.lobby_mode_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_mode_btn, "btn_cyan", "btn_cyan_hover", bold_font, 15, Color("f0fcff"), 10.0, 8.0, 4.0)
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
		_apply_slice_btn_styles(tb, "chip_selected" if ti == 0 else "chip_default", "chip_selected_hover" if ti == 0 else "chip_hover", 12.0, 8.0, 4.0)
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
		var tl := make_label(title_txt, 13, Color("74d8ff"))
		tl.add_theme_font_override("font", bold_font)
		vb.add_child(tl)
		return {"panel": cp, "vbox": vb, "title": tl}

	# --- PAGE 0: PLAYERS ---
	var page_players := VBoxContainer.new()
	page_players.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	page_players.add_theme_constant_override("separation", 8)
	lobby_body_box.add_child(page_players)
	host.lobby_tab_pages.append(page_players)

	host.lobby_players_label = make_label("", 15, Color("edf5fa"))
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
		var rlbl := make_label("", 15, Color("edf5fa"))
		rlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		rlbl.clip_text = true
		rlbl.add_theme_font_override("font", body_font)
		rrow.add_child(rlbl)
		var rteam_btn := Button.new()
		rteam_btn.text = "PLAVE"
		rteam_btn.custom_minimum_size = Vector2(104, 44)
		rteam_btn.focus_mode = Control.FOCUS_NONE
		rteam_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		_style_ui_btn(rteam_btn, "btn_steel", "btn_steel_hover", bold_font, 13)
		rrow.add_child(rteam_btn)
		var rkick_btn := Button.new()
		rkick_btn.text = "KICK"
		rkick_btn.custom_minimum_size = Vector2(72, 44)
		rkick_btn.focus_mode = Control.FOCUS_NONE
		rkick_btn.mouse_filter = Control.MOUSE_FILTER_PASS
		_style_ui_btn(rkick_btn, "btn_steel", "btn_steel_hover", bold_font, 13, Color("ff9e9e"))
		rrow.add_child(rkick_btn)
		host.lobby_roster_rows.append({"panel": rpanel, "label": rlbl, "team_btn": rteam_btn, "kick_btn": rkick_btn, "pid": 0, "team": 1})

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
	host.lobby_team_empty_lbl = make_label("Solo mode — individual tank colors", 13, Color(0.62, 0.76, 0.88, 0.78))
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
		_style_ui_btn(tc_btn, "btn_steel", "btn_steel_hover", bold_font, 13)
		tc_btn.pressed.connect(host._cycle_team_color.bind(ti + 1))
		host.lobby_team_colors_row.add_child(tc_btn)
		host.lobby_team_color_btns.append(tc_btn)
	host.lobby_swap_btn = Button.new()
	host.lobby_swap_btn.text = "SWAP TEAM"
	host.lobby_swap_btn.custom_minimum_size = Vector2(124, 44)
	host.lobby_swap_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_swap_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
	host.lobby_swap_btn.pressed.connect(host._request_swap_team)
	players_bottom.add_child(host.lobby_swap_btn)
	host.lobby_fill_bots_btn = Button.new()
	host.lobby_fill_bots_btn.text = "FILL BOTS"
	host.lobby_fill_bots_btn.custom_minimum_size = Vector2(118, 44)
	host.lobby_fill_bots_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_fill_bots_btn, "btn_amber", "btn_amber_hover", bold_font, 14, Color("fff6dc"))
	host.lobby_fill_bots_btn.pressed.connect(host._request_fill_bots_for_mode)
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
	var preset_lbl := make_label("PRESETS:", 13, Color("8fb4cc"))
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
		_apply_slice_btn_styles(pbtn, "chip_default", "chip_hover", 10.0, 6.0, 4.0)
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
	host.lobby_time_val_lbl = make_label("5m", 20, Color("ffd859"))
	host.lobby_time_val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_time_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.lobby_time_val_lbl.add_theme_font_override("font", bold_font)
	time_hdr_row.add_child(host.lobby_time_val_lbl)
	host.lobby_time_off_btn = Button.new()
	host.lobby_time_off_btn.text = "ON"
	host.lobby_time_off_btn.custom_minimum_size = Vector2(68, 44)
	host.lobby_time_off_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_time_off_btn, "chip_selected", "chip_selected_hover", bold_font, 13, Color("ffdf7a"), 8.0, 6.0, 2.0, 1.0)
	host.lobby_time_off_btn.pressed.connect(host._toggle_lobby_time_off)
	time_hdr_row.add_child(host.lobby_time_off_btn)
	var time_ctrl_row := HBoxContainer.new()
	time_ctrl_row.add_theme_constant_override("separation", 8)
	time_vb.add_child(time_ctrl_row)
	host.lobby_time_minus_btn = Button.new()
	host.lobby_time_minus_btn.text = "−"
	host.lobby_time_minus_btn.custom_minimum_size = Vector2(44, 44)
	host.lobby_time_minus_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_time_minus_btn, "btn_steel", "btn_steel_hover", bold_font, 22, Color("eef6ff"), 10.0, 6.0, 2.0, 1.0)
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
	_style_ui_btn(host.lobby_time_plus_btn, "btn_steel", "btn_steel_hover", bold_font, 22, Color("eef6ff"), 10.0, 6.0, 2.0, 1.0)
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
	host.lobby_target_val_lbl = make_label("8 K", 20, Color("ffd859"))
	host.lobby_target_val_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_target_val_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	host.lobby_target_val_lbl.add_theme_font_override("font", bold_font)
	tgt_hdr_row.add_child(host.lobby_target_val_lbl)
	host.lobby_target_off_btn = Button.new()
	host.lobby_target_off_btn.text = "ON"
	host.lobby_target_off_btn.custom_minimum_size = Vector2(68, 44)
	host.lobby_target_off_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_target_off_btn, "chip_selected", "chip_selected_hover", bold_font, 13, Color("ffdf7a"), 8.0, 6.0, 2.0, 1.0)
	host.lobby_target_off_btn.pressed.connect(host._toggle_lobby_target_off)
	tgt_hdr_row.add_child(host.lobby_target_off_btn)
	var tgt_ctrl_row := HBoxContainer.new()
	tgt_ctrl_row.add_theme_constant_override("separation", 8)
	tgt_vb.add_child(tgt_ctrl_row)
	host.lobby_target_minus_btn = Button.new()
	host.lobby_target_minus_btn.text = "−"
	host.lobby_target_minus_btn.custom_minimum_size = Vector2(44, 44)
	host.lobby_target_minus_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_target_minus_btn, "btn_steel", "btn_steel_hover", bold_font, 22, Color("eef6ff"), 10.0, 6.0, 2.0, 1.0)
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
	_style_ui_btn(host.lobby_target_plus_btn, "btn_steel", "btn_steel_hover", bold_font, 22, Color("eef6ff"), 10.0, 6.0, 2.0, 1.0)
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
		_apply_slice_btn_styles(bp, "chip_default", "chip_hover", 10.0, 6.0, 4.0)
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
		_apply_slice_btn_styles(dp, "chip_default", "chip_hover", 10.0, 6.0, 4.0)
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
	_style_ui_btn(host.lobby_sd_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
	host.lobby_sd_btn.pressed.connect(host._toggle_sudden_death)
	opt_vb.add_child(host.lobby_sd_btn)
	host.lobby_powerup_btn = Button.new()
	host.lobby_powerup_btn.text = "POWERUPS: NORMAL"
	host.lobby_powerup_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	host.lobby_powerup_btn.custom_minimum_size = Vector2(0, 44)
	host.lobby_powerup_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_powerup_btn, "btn_steel", "btn_steel_hover", bold_font, 14)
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
		_style_ui_btn(ab, "btn_steel", "btn_steel_hover", bold_font, 15)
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
	_style_ui_btn(host.lobby_ready_btn, "btn_green", "btn_green_hover", bold_font, 19, Color.WHITE, 14.0, 12.0, 6.0)
	host.lobby_ready_btn.pressed.connect(host._toggle_lobby_ready)
	lobby_action_row.add_child(host.lobby_ready_btn)
	host.lobby_class_btn = Button.new()
	host.lobby_class_btn.text = "CLASS: MEDIUM"
	host.lobby_class_btn.custom_minimum_size = Vector2(168, 52)
	host.lobby_class_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_class_btn, "btn_steel", "btn_steel_hover", bold_font, 15, Color("eef6ff"), 10.0, 8.0, 4.0)
	host.lobby_class_btn.pressed.connect(host._open_class_picker)
	lobby_action_row.add_child(host.lobby_class_btn)
	host.lobby_invite_btn = Button.new()
	host.lobby_invite_btn.text = "INVITE"
	host.lobby_invite_btn.custom_minimum_size = Vector2(106, 52)
	host.lobby_invite_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.lobby_invite_btn, "btn_cyan", "btn_cyan_hover", bold_font, 15, Color("e6f8ff"), 10.0, 8.0, 4.0)
	host.lobby_invite_btn.pressed.connect(host._share_room_invite)
	lobby_action_row.add_child(host.lobby_invite_btn)
	var lobby_leave_btn := Button.new()
	lobby_leave_btn.text = "LEAVE"
	lobby_leave_btn.custom_minimum_size = Vector2(114, 52)
	lobby_leave_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(lobby_leave_btn, "btn_steel", "btn_steel_hover", bold_font, 16, Color("ffb3b3"), 10.0, 8.0, 4.0)
	lobby_leave_btn.pressed.connect(host._request_leave_room)
	lobby_action_row.add_child(lobby_leave_btn)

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
	var lc_title := make_label("LEAVE ROOM?", 26, Color("ffcf70"))
	lc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lc_title.add_theme_font_override("font", bold_font)
	lc_stack.add_child(lc_title)
	var lc_body := make_label("Are you sure you want to leave the current room and return to the main menu?", 16, Color("dceaf5"))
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
	_style_ui_btn(lc_stay_btn, "btn_steel", "btn_steel_hover", bold_font, 17, Color("f0f8ff"), 14.0, 10.0, 4.0)
	lc_stay_btn.pressed.connect(host._cancel_leave_room)
	lc_row.add_child(lc_stay_btn)
	var lc_confirm_btn := Button.new()
	lc_confirm_btn.text = "LEAVE ROOM"
	lc_confirm_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lc_confirm_btn.custom_minimum_size.y = 52
	lc_confirm_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(lc_confirm_btn, "btn_amber", "btn_amber_hover", bold_font, 17, Color("fff6dc"), 14.0, 10.0, 4.0)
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
	var lb_title := make_label("LABUDOVO BRDO LEADERBOARD", 30, Color("ffcf70"))
	lb_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_title.add_theme_font_override("font", bold_font)
	lb_stack.add_child(lb_title)
	var lb_sub := make_label("TOP 10 COMMANDERS  •  SET A PLAYER NAME TO RANK", 15, Color("a9cae0"))
	lb_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_sub.add_theme_font_override("font", body_font)
	lb_stack.add_child(lb_sub)
	var lb_head := HBoxContainer.new()
	lb_head.add_theme_constant_override("separation", 8)
	lb_stack.add_child(lb_head)
	lb_head.add_child(_make_col_label("#", 12, Color("8aa6b8"), 28.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(_make_col_label("PLAYER", 12, Color("8aa6b8"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
	lb_head.add_child(_make_col_label("RANK", 12, Color("8aa6b8"), 96.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(_make_col_label("W", 12, Color("6ef0a8"), 44.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(_make_col_label("K / D", 12, Color("ffe08a"), 68.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(_make_col_label("BEST", 12, Color("ff9a62"), 54.0, HORIZONTAL_ALIGNMENT_CENTER))
	lb_head.add_child(_make_col_label("DMG", 12, Color("ffae5c"), 72.0, HORIZONTAL_ALIGNMENT_RIGHT))
	host.leaderboard_rows.clear()
	for lbi in range(10):
		var lr_panel := PanelContainer.new()
		lr_panel.visible = false
		var lr_style := _make_scoreboard_row_style(Color(0.07, 0.13, 0.20, 0.90), Color("ffd166"))
		lr_panel.add_theme_stylebox_override("panel", lr_style)
		lb_stack.add_child(lr_panel)
		var lr_hbox := HBoxContainer.new()
		lr_hbox.add_theme_constant_override("separation", 8)
		lr_panel.add_child(lr_hbox)
		var lr_pos := _make_col_label("%d" % (lbi + 1), 14, Color("ffd166"), 28.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_name := _make_col_label("-", 14, Color("f3f7fa"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true)
		var lr_rank := _make_col_label("RECRUIT", 12, Color("9eb4c4"), 96.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_wins := _make_col_label("0", 14, Color("6ef0a8"), 44.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_kd := _make_col_label("0 / 0", 14, Color("ffe08a"), 68.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_streak := _make_col_label("0x", 14, Color("ff9a62"), 54.0, HORIZONTAL_ALIGNMENT_CENTER)
		var lr_dmg := _make_col_label("0", 14, Color("ffae5c"), 72.0, HORIZONTAL_ALIGNMENT_RIGHT)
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
	host.leaderboard_empty_label = make_label("No ranked matches recorded yet. Finish a match with a nickname!", 14, Color("9ab1bf"))
	host.leaderboard_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_stack.add_child(host.leaderboard_empty_label)
	host.leaderboard_profile_label = make_label("Loading career profile...", 13, Color("9fc1d6"))
	host.leaderboard_profile_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb_stack.add_child(host.leaderboard_profile_label)
	var lb_btns := HBoxContainer.new()
	lb_btns.add_theme_constant_override("separation", 10)
	lb_stack.add_child(lb_btns)
	var lb_refresh := Button.new()
	lb_refresh.text = "REFRESH"
	lb_refresh.custom_minimum_size = Vector2(168, 52)
	lb_refresh.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(lb_refresh, "btn_cyan", "btn_cyan_hover", bold_font, 18, Color("f0fcff"))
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
	_style_ui_btn(lb_close, "btn_steel", "btn_steel_hover", bold_font, 18)
	lb_close.pressed.connect(host._close_leaderboard)
	lb_btns.add_child(lb_close)
	host.hud_safe.move_child(host.scoreboard_overlay, host.hud_safe.get_child_count() - 2)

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
	var htp_style := panel_style(Color(0.05, 0.10, 0.16, 0.985))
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
	var htp_title := make_label("HOW TO PLAY — LBTANKS", m_title_sz, Color("ffcf70"))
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
			_build_tank_classes_htp_text(host.TankClasses),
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
			_wire_btn_feel(tb, 1.02)
			htp_tab_row.add_child(tb)
			htp_tab_btns.append(tb)
			var card := _make_htp_card(str(sec[0]), str(sec[1]), sec[2], bold_font, body_font)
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
				_apply_slice_btn_styles(htp_tab_btns[i], "btn_amber" if sel else "btn_steel", "btn_amber_hover" if sel else "btn_steel_hover", 12.0, 10.0, 4.0)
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
			htp_cols.add_child(_make_htp_card(str(sec[0]), str(sec[1]), sec[2], bold_font, body_font))
	var htp_btn_row := HBoxContainer.new()
	htp_btn_row.add_theme_constant_override("separation", 12)
	htp_stack.add_child(htp_btn_row)
	var htp_stats_btn := Button.new()
	htp_stats_btn.text = "COMPARE TANK STATS"
	htp_stats_btn.custom_minimum_size = Vector2(280 if is_mob else 230, 64 if is_mob else 56)
	htp_stats_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(htp_stats_btn, "btn_cyan", "btn_cyan_hover", bold_font, 21 if is_mob else 18, Color("f0fcff"), 16.0, 14.0, 6.0)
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
	_style_ui_btn(htp_ok, "btn_green", "btn_green_hover", bold_font, 24 if is_mob else 21, Color.WHITE, 16.0, 14.0, 6.0)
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
	var ts_style := panel_style(Color(0.045, 0.088, 0.148, 0.985))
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
	var ts_title := make_label("TANK CLASSES — DETAILED STATS", 30 if is_mob else 25, Color("ffd86b"))
	ts_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ts_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ts_title.add_theme_font_override("font", bold_font)
	ts_hdr.add_child(ts_title)
	var ts_close := Button.new()
	ts_close.text = "CLOSE"
	ts_close.custom_minimum_size = Vector2(146 if is_mob else 120, 48 if is_mob else 40)
	ts_close.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(ts_close, "btn_steel", "btn_steel_hover", bold_font, 19 if is_mob else 15)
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
		_wire_btn_feel(tb, 1.02)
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
		var n_lbl := make_label(str(d["name"]), 23 if is_mob else 19, accent)
		n_lbl.add_theme_font_override("font", bold_font)
		name_col.add_child(n_lbl)
		var r_lbl := make_label(host.TankClasses.class_role(ci), 12 if is_mob else 11, Color("b4cfe3"))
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
		cvb.add_child(_make_stat_bar_row("HEALTH", "%d HP" % hp_v, float(hp_v) / 135.0, Color("42e88a"), bold_font, body_font, is_mob))
		cvb.add_child(_make_stat_bar_row("VOLLEY DAMAGE", dmg_str, float(tot_dmg) / 56.0, Color("ff8c5a"), bold_font, body_font, is_mob))
		cvb.add_child(_make_stat_bar_row("FIRE RATE / DPS", "%.2fs  •  %d DPS" % [cd_v, dps_v], float(dps_v) / 62.0, Color("ffd166"), bold_font, body_font, is_mob))
		cvb.add_child(_make_stat_bar_row("MOVE SPEED", "%.1f m/s" % spd_v, spd_v / 10.2, Color("52e5ff"), bold_font, body_font, is_mob))
		cvb.add_child(_make_stat_bar_row("RANGE / SHELL", "%.1fm  •  %.1f m/s" % [sh_rng, sh_spd], sh_rng / 56.0, Color("7cc6ff"), bold_font, body_font, is_mob))
		cvb.add_child(_make_stat_bar_row("DASH COOLDOWN", "%.1fs" % dash_v, (8.2 - dash_v) / 5.5, Color("b794ff"), bold_font, body_font, is_mob))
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
		var trait_lbl := make_label(" • ".join(trait_parts), 12 if is_mob else 11, Color("c4dceb"))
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
		_style_ui_btn(sel_btn, "btn_steel", "btn_steel_hover", bold_font, 17 if is_mob else 14)
		sel_btn.pressed.connect(host._select_tank_class.bind(ci))
		cvb.add_child(sel_btn)
		host.tank_stats_select_btns.append(sel_btn)
	var select_ts_tab := func(pg: int) -> void:
		var clamped_pg: int = clampi(pg, 0, ts_pages.size() - 1)
		for i in range(ts_pages.size()):
			var sel: bool = (i == clamped_pg)
			ts_pages[i].visible = sel
			_apply_slice_btn_styles(ts_tab_btns[i], "btn_amber" if sel else "btn_steel", "btn_amber_hover" if sel else "btn_steel_hover", 12.0, 10.0, 4.0)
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
	var upd_style := panel_style(Color(0.16, 0.05, 0.07, 0.98))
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
	host.update_modal_title = make_label("UPDATE AVAILABLE", 34 if is_mob else 28, Color("ffd859"))
	host.update_modal_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.update_modal_title.add_theme_font_override("font", bold_font)
	upd_stack.add_child(host.update_modal_title)
	host.update_modal_body = make_label("", 22 if is_mob else 17, Color("f3e5e7"))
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
	host.update_status_label = make_label("", 18 if is_mob else 14, Color("a9cae0"))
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
	_style_ui_btn(host.update_download_btn, "btn_green", "btn_green_hover", bold_font, m_btn_font, Color.WHITE)
	host.update_download_btn.pressed.connect(host._start_update_download)
	upd_btn_row.add_child(host.update_download_btn)
	host.update_close_btn = Button.new()
	host.update_close_btn.text = "LATER"
	host.update_close_btn.custom_minimum_size = Vector2(150 if is_mob else 120, m_btn_h)
	host.update_close_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(host.update_close_btn, "btn_steel", "btn_steel_hover", bold_font, m_btn_font, Color("e6f2fa"))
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
	# Keep scrim strictly above menu/hud and strictly below centered modals (drawers stay live without scrim)
	if is_instance_valid(host.mobile_code_sheet):
		screen.move_child(host.mobile_code_sheet, screen.get_child_count() - 1)
	screen.move_child(host.rooms_panel, screen.get_child_count() - 1)
	screen.move_child(host.settings_panel, screen.get_child_count() - 1)
	screen.move_child(host.how_to_play_panel, screen.get_child_count() - 1)
	screen.move_child(host.tank_stats_panel, screen.get_child_count() - 1)
	screen.move_child(host.update_modal, screen.get_child_count() - 1)
	var sync_modal_scrim := func() -> void:
		var any_open: bool = (
			(is_instance_valid(host.mobile_code_sheet) and host.mobile_code_sheet.visible)
			or (is_instance_valid(host.rooms_panel) and host.rooms_panel.visible)
			or (is_instance_valid(host.settings_panel) and host.settings_panel.visible)
			or (is_instance_valid(host.how_to_play_panel) and host.how_to_play_panel.visible)
			or (is_instance_valid(host.tank_stats_panel) and host.tank_stats_panel.visible)
			or (is_instance_valid(host.update_modal) and host.update_modal.visible)
		)
		modal_scrim.visible = any_open
	var modal_nodes: Array[Control] = [
		host.rooms_panel, host.settings_panel, host.how_to_play_panel, host.tank_stats_panel, host.update_modal
	]
	if is_instance_valid(host.mobile_code_sheet):
		modal_nodes.append(host.mobile_code_sheet)
	for mn in modal_nodes:
		var cap_mn: Control = mn
		cap_mn.visibility_changed.connect(func() -> void:
			sync_modal_scrim.call()
			if cap_mn.visible:
				_animate_modal_in(cap_mn)
		)
	modal_scrim.gui_input.connect(func(ev: InputEvent) -> void:
		if (ev is InputEventMouseButton and ev.device != InputEvent.DEVICE_ID_EMULATION and ev.button_index == MOUSE_BUTTON_LEFT and ev.pressed) or (ev is InputEventScreenTouch and ev.pressed):
			modal_scrim.accept_event()
			if host.tank_stats_panel.visible:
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

	# Shared 11-Mode Picker Modal (built for BOTH Mobile & PC, shared by Main Menu and Lobby)
	_build_mode_picker_modal(host, screen, bold_font, body_font, is_mob)
	_build_class_picker_modal(host, screen, bold_font, body_font)
	host._refresh_menu_mode_ui()

	# Fullscreen startup loading screen (seamless continuation of boot_splash)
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
	var rc_title := make_label("RECONNECTING...", 28, Color("ffd859"))
	rc_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rc_title.add_theme_font_override("font", bold_font)
	rc_stack.add_child(rc_title)
	host.reconnect_status_label = make_label("Returning to your match...", 17, Color("dceaf5"))
	host.reconnect_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	host.reconnect_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	host.reconnect_status_label.add_theme_font_override("font", body_font)
	rc_stack.add_child(host.reconnect_status_label)
	var rc_cancel_btn := Button.new()
	rc_cancel_btn.text = "CANCEL & MAIN MENU"
	rc_cancel_btn.custom_minimum_size.y = 52
	rc_cancel_btn.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(rc_cancel_btn, "btn_steel", "btn_steel_hover", bold_font, 17, Color("ffb3b3"), 14.0, 10.0, 4.0)
	rc_cancel_btn.pressed.connect(host._cancel_auto_reconnect)
	rc_stack.add_child(rc_cancel_btn)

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
	host.loading_status_label = make_label("LOADING LABUDOVO BRDO...", 16, Color("ffcf70"))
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


static func _build_mode_picker_modal(host: Node, screen: Control, bold_font: Font, body_font: Font, _is_mob: bool) -> void:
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
	var mp_style := panel_style(Color(0.05, 0.09, 0.15, 0.985))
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
	var mp_title := make_label("SELECT GAME MODE (%d)" % host.ModeSystem.MODES.size(), 24, Color("ffcf70"))
	mp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mp_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	mp_title.add_theme_font_override("font", bold_font)
	mp_hdr.add_child(mp_title)
	var mp_close := Button.new()
	mp_close.text = "✕ CLOSE"
	mp_close.custom_minimum_size = Vector2(118, 44)
	mp_close.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(mp_close, "btn_steel", "btn_steel_hover", bold_font, 15)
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
		var grp_lbl := make_label("%s (%d)" % [str(grp_dict["name"]), grp_modes.size()], 13, Color("74d8ff"))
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
			_wire_btn_feel(mbtn, 1.022)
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
			var m_lbl := make_label(host.ModeSystem.mode_short(mid) + badge_suffix, 14, Color("eef6ff"))
			m_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			m_lbl.add_theme_font_override("font", bold_font)
			m_lbl.add_theme_constant_override("outline_size", 2)
			m_lbl.add_theme_color_override("font_outline_color", Color(0.04, 0.08, 0.13, 0.95))
			m_vb.add_child(m_lbl)
			var m_pill := _make_selected_pill(bold_font)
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
	host.mode_picker_preview_title = make_label("FREE FOR ALL", 21, Color("ffcf70"))
	host.mode_picker_preview_title.add_theme_font_override("font", bold_font)
	pv_head_vb.add_child(host.mode_picker_preview_title)
	host.mode_picker_preview_badge = make_label("CLASSIC  •  2+ PLAYERS  •  SOLO", 12, Color("74d8ff"))
	host.mode_picker_preview_badge.add_theme_font_override("font", bold_font)
	pv_head_vb.add_child(host.mode_picker_preview_badge)

	var pv_how := make_label("HOW TO PLAY", 12, Color("8fb4cc"))
	pv_how.add_theme_font_override("font", bold_font)
	pv_vb.add_child(pv_how)
	host.mode_picker_preview_desc = make_label("", 14, Color("edf5fa"))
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
		var ch_lbl := make_label("", 13, Color("ffe08a"))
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
	_style_ui_btn(host.mode_picker_confirm_btn, "btn_green", "btn_green_hover", bold_font, 18, Color.WHITE, 14.0, 10.0, 5.0)
	host.mode_picker_confirm_btn.pressed.connect(host._confirm_mode_picker)
	pv_vb.add_child(host.mode_picker_confirm_btn)


static func _build_class_picker_modal(host: Node, screen: Control, bold_font: Font, body_font: Font) -> void:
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
	var cp_h: float = 510.0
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
	var cp_style := panel_style(Color(0.05, 0.09, 0.15, 0.985))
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
	var cp_title := make_label("SELECT TANK CLASS (%d)" % host.TankClasses.available_classes(host.dev_mode_enabled).size(), 24, Color("ffcf70"))
	cp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cp_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	cp_title.add_theme_font_override("font", bold_font)
	cp_hdr.add_child(cp_title)
	host.class_picker_modal.set_meta("title_label", cp_title)
	var cp_close := Button.new()
	cp_close.text = "✕ CLOSE"
	cp_close.custom_minimum_size = Vector2(118, 44)
	cp_close.focus_mode = Control.FOCUS_NONE
	_style_ui_btn(cp_close, "btn_steel", "btn_steel_hover", bold_font, 15)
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
		_wire_btn_feel(cbtn, 1.0)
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

		var n_lbl := make_label(host.TankClasses.class_name_str(cls_i), 19, Color("eef6ff"))
		n_lbl.add_theme_font_override("font", bold_font)
		info_vb.add_child(n_lbl)

		var r_lbl := make_label(host.TankClasses.class_role(cls_i), 12, Color("74d8ff"))
		r_lbl.add_theme_font_override("font", bold_font)
		info_vb.add_child(r_lbl)

		var s_lbl := make_label("%d HP • %s DMG • %dm" % [hp_v, dmg_s, rng_v], 12, Color("d4e6f5"))
		s_lbl.add_theme_font_override("font", body_font)
		info_vb.add_child(s_lbl)

		var pill := _make_selected_pill(bold_font)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		info_vb.add_child(pill)

		cbtn.set_meta("card_label", n_lbl)
		cbtn.set_meta("selected_badge", pill)
		cp_grid.add_child(cbtn)
		host.class_picker_modal_btns.append(cbtn)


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
		host.health_label.text = "%d / %d HP%s  •  %s" % [int(mine[3]), my_max_hp, shd_str, tag_str]
		if int(mine[3]) <= 0 and not is_done:
			host.health_label.text = "RESPAWN IN %.1f s" % maxf(float(mine[7]), 0.0)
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
				detail_parts.append("SPECTATING ROUND" if is_round_elim else ("RESPAWN IN %.1fs" % rem_s))
				if is_instance_valid(host.killer_recap_detail_label):
					host.killer_recap_detail_label.text = "  •  ".join(detail_parts)
				host.killer_banner.visible = true
			else:
				host.killer_banner.visible = false
		if is_instance_valid(host.respawn_class_bar):
			var is_dead_now: bool = int(mine[3]) <= 0
			var sswap_list: Array = host.current_result.get("sswap", [])
			var at_spawn_swap: bool = (not is_dead_now) and sswap_list.has(my_id)
			var show_rcb: bool = can_pick_class and (is_dead_now or at_spawn_swap) and not is_done and not in_lobby
			host.respawn_class_bar.visible = show_rcb
			if show_rcb:
				if is_instance_valid(host.respawn_class_title):
					host.respawn_class_title.text = "CHOOSE NEXT TANK:" if is_dead_now else "SWITCH TANK (MOVE TO LOCK):"
				host._refresh_respawn_class_ui()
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
		if is_instance_valid(host.respawn_class_bar):
			host.respawn_class_bar.visible = false
	var human_cnt: int = int(host.current_result.get("humans", 1))
	var bcnt_now: int = int(host.current_result.get("bots", 0))
	var bdiff_now: int = int(host.current_result.get("bdiff", host.BotAI.DIFF_HARD))
	var bdiff_lbl: String = host.BotAI.diff_label(bdiff_now)
	if is_instance_valid(host.solo_practice_bar):
		var show_practice: bool = human_cnt <= 1 and not is_done and not in_lobby and players_data.size() >= 1
		host.solo_practice_bar.visible = show_practice
		if show_practice:
			host.solo_bot_btn.text = "BOTS: OFF" if bcnt_now == 0 else "BOTS: %d" % bcnt_now
			host.solo_diff_btn.text = "AI: %s" % bdiff_lbl
			var my_cls_now: int = int(players_data[my_id][24]) if players_data.has(my_id) and players_data[my_id].size() > 24 else host.preferred_class_idx
			host.solo_class_btn.text = "CLASS: %s" % host.TankClasses.class_name_str(my_cls_now)
			host.solo_class_btn.visible = can_pick_class
			if is_instance_valid(host.solo_stats_label):
				if host.practice_last_dmg > 0:
					var now_s: float = float(Time.get_ticks_msec()) * 0.001
					var sum_dmg: int = 0
					var oldest_t: float = now_s
					for entry_h in host.practice_hit_log:
						if now_s - float(entry_h["t"]) <= 5.0:
							sum_dmg += int(entry_h["dmg"])
							oldest_t = minf(oldest_t, float(entry_h["t"]))
					var span: float = maxf(1.0, now_s - oldest_t)
					var dps_val: int = int(round(float(sum_dmg) / span))
					host.solo_stats_label.text = "DMG %d • %.0fm • %d DPS" % [host.practice_last_dmg, host.practice_last_dist, dps_val]
					host.solo_stats_label.visible = true
				else:
					host.solo_stats_label.visible = false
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
		var slot: int = int(entry[6])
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
		name_lbl.text = caption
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
			var pslot: int = int(pentry[6])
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
	if is_instance_valid(host.lobby_panel):
		host.lobby_panel.visible = in_lobby and not is_done
		if host.lobby_panel.visible:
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
					_apply_slice_btn_styles(host.lobby_time_off_btn, "chip_selected" if time_on else "chip_default", "chip_selected_hover" if time_on else "chip_hover", 8.0, 6.0, 2.0)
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
					_apply_slice_btn_styles(host.lobby_target_off_btn, "chip_selected" if tgt_on else "chip_default", "chip_selected_hover" if tgt_on else "chip_hover", 8.0, 6.0, 2.0)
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
					_apply_slice_btn_styles(bp, "chip_selected" if sel_b else "chip_default", "chip_selected_hover" if sel_b else "chip_hover", 10.0, 6.0, 4.0)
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
					_apply_slice_btn_styles(dp, "chip_selected" if sel_d else "chip_default", "chip_selected_hover" if sel_d else "chip_hover", 10.0, 6.0, 4.0)
					dp.add_theme_color_override("font_color", Color("ffdf7a") if sel_d else Color("dceaf5"))
			# 1-Tap Lobby Preset strip (dirty-checked)
			var active_preset: String = host.ModeSystem.detect_lobby_preset(host.current_result)
			for pbtn in host.lobby_preset_btns:
				if not is_instance_valid(pbtn):
					continue
				var pid_v: String = str(pbtn.get_meta("preset_id"))
				pbtn.disabled = not is_host
				var sel_p: bool = (pid_v == active_preset)
				var prev_p: bool = bool(pbtn.get_meta("is_sel")) if pbtn.has_meta("is_sel") else false
				if prev_p != sel_p or not pbtn.has_meta("is_sel"):
					pbtn.set_meta("is_sel", sel_p)
					_apply_slice_btn_styles(pbtn, "chip_selected" if sel_p else "chip_default", "chip_selected_hover" if sel_p else "chip_hover", 10.0, 6.0, 4.0)
					pbtn.add_theme_color_override("font_color", Color("ffdf7a") if sel_p else Color("dceaf5"))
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
				var can_fill: bool = need_more and is_host
				host.lobby_fill_bots_btn.disabled = not can_fill
				host.lobby_fill_bots_btn.modulate.a = 1.0 if can_fill else 0.35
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
				var tm_sec: String = host.ModeSystem.team_sector_name(ltm, tcols_hud) if (is_tm_mode and ltm >= 1) else ""
				var lcls: String = host.TankClasses.class_short(int(le[24]) if le.size() > 24 else 0)
				var lping: int = int(le[19]) if le.size() > 19 else 0
				var ping_str: String = "BOT" if lid < 0 else ("%dms" % lping)
				var lrd: bool = bool(le[23]) if le.size() > 23 else false
				if lid == my_id:
					my_ready = lrd
				var rlbl: Label = rdict["label"]
				var rtxt: String = "%s (%s)  •  %s  •  %s" % [lname, lcls, ping_str, "READY" if (lrd or lid < 0) else "WAITING"]
				if rlbl.text != rtxt:
					rlbl.text = rtxt
				rlbl.add_theme_color_override("font_color", Color("6ef0a8") if (lrd or lid < 0) else Color("edf5fa"))
				var rteam_btn: Button = rdict["team_btn"]
				rteam_btn.visible = is_tm_mode
				if is_tm_mode:
					var tcol_r: Color = host.ModeSystem.team_color(maxi(1, ltm), tcols_hud)
					var rt_txt: String = "T%d %s" % [maxi(1, ltm), tm_sec]
					if rteam_btn.text != rt_txt:
						rteam_btn.text = rt_txt
						rteam_btn.add_theme_color_override("font_color", tcol_r.lightened(0.28))
					rteam_btn.disabled = not (is_host or lid == my_id)
					if int(rdict["pid"]) != lid or int(rdict["team"]) != ltm:
						for c in rteam_btn.pressed.get_connections():
							rteam_btn.pressed.disconnect(c["callable"])
						rteam_btn.pressed.connect(host._cycle_player_team.bind(lid, maxi(1, ltm)))
				var rkick_btn: Button = rdict["kick_btn"]
				var can_kick: bool = is_host and lid > 0 and lid != my_id
				rkick_btn.visible = can_kick
				if can_kick and int(rdict["pid"]) != lid:
					for c in rkick_btn.pressed.get_connections():
						rkick_btn.pressed.disconnect(c["callable"])
					rkick_btn.pressed.connect(host._request_kick_player.bind(lid))
				rdict["pid"] = lid
				rdict["team"] = ltm
				llines.append(rlbl.text)
			host.lobby_players_label.text = "\n".join(llines) if not llines.is_empty() else "  Waiting for players..."
			host.lobby_players_label.visible = sorted_ids.is_empty()
			var rdy_txt: String = ("UNREADY (%d/%d)" % [lvotes, htotal]) if my_ready else ("READY TO START (%d/%d)" % [lvotes, htotal])
			if host.lobby_ready_btn.text != rdy_txt:
				host.lobby_ready_btn.text = rdy_txt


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


static func populate_rooms_list(host: Node, room_list: Array) -> void:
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
		var row_st := _make_scoreboard_row_style(Color(0.08, 0.14, 0.22, 0.94), Color("52e5ff"))
		row_panel.add_theme_stylebox_override("panel", row_st)
		host.rooms_list_box.add_child(row_panel)
		var hbox := HBoxContainer.new()
		hbox.mouse_filter = Control.MOUSE_FILTER_PASS
		hbox.add_theme_constant_override("separation", 10)
		row_panel.add_child(hbox)
		hbox.add_child(_make_col_label("#%s" % rcode, 16, Color("ffd166"), 68.0, HORIZONTAL_ALIGNMENT_CENTER))
		hbox.add_child(_make_col_label(rmode, 13, Color("52e5ff"), 78.0, HORIZONTAL_ALIGNMENT_CENTER))
		hbox.add_child(_make_col_label("Host: %s • %s" % [rhost, rtod_lbl], 14, Color("edf5fa"), 0.0, HORIZONTAL_ALIGNMENT_LEFT, true))
		var pop_txt: String = "%d/%d" % [rhumans, rmax] + (" (+%d %s)" % [rbots, rbdiff_lbl.left(3)] if rbots > 0 else "")
		hbox.add_child(_make_col_label(pop_txt, 14, Color("9bf3bd") if rhumans < rmax else Color("ff8590"), 96.0, HORIZONTAL_ALIGNMENT_RIGHT))
		var jbtn := Button.new()
		jbtn.text = "FULL" if rhumans >= rmax else "JOIN"
		jbtn.disabled = rhumans >= rmax
		jbtn.custom_minimum_size = Vector2(92, 46)
		jbtn.focus_mode = Control.FOCUS_NONE
		jbtn.mouse_filter = Control.MOUSE_FILTER_PASS
		jbtn.add_theme_font_size_override("font_size", 14)
		jbtn.pressed.connect(host._join_room_by_code.bind(rcode))
		hbox.add_child(jbtn)
