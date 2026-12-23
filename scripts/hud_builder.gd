extends RefCounted
## Client menu, HUD, settings overlay, safe-area layout and debug text helpers.

const ModePickerUi = preload("res://scripts/mode_picker_ui.gd")
const LobbyUiBuilder = preload("res://scripts/lobby_ui_builder.gd")
const SettingsUiBuilder = preload("res://scripts/settings_ui_builder.gd")
const MatchHudBuilder = preload("res://scripts/match_hud_builder.gd")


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

	var skin_hdr_row := HBoxContainer.new()
	skin_hdr_row.add_theme_constant_override("separation", 6)
	var skin_hdr := make_label("SKIN", 12, Color("cde2f2"))
	skin_hdr.add_theme_font_override("font", bold_font)
	skin_hdr_row.add_child(skin_hdr)
	host.skin_hint_label = make_label("MATTE", 11, Color("94a3b8"))
	host.skin_hint_label.add_theme_font_override("font", bold_font)
	host.skin_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	host.skin_hint_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skin_hdr_row.add_child(host.skin_hint_label)
	left_col.add_child(skin_hdr_row)
	var skin_grid := GridContainer.new()
	skin_grid.columns = 3
	skin_grid.add_theme_constant_override("h_separation", 4)
	skin_grid.add_theme_constant_override("v_separation", 4)
	left_col.add_child(skin_grid)
	host.skin_picker_btns.clear()
	for si in range(host.ProgressionSystem.SKIN_COUNT):
		var sbtn := Button.new()
		sbtn.text = host.ProgressionSystem.skin_short(si)
		sbtn.custom_minimum_size = Vector2(0, 26)
		sbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sbtn.focus_mode = Control.FOCUS_NONE
		sbtn.add_theme_font_override("font", bold_font)
		sbtn.add_theme_font_size_override("font_size", 11)
		_wire_btn_feel(sbtn, 1.03)
		sbtn.pressed.connect(host._select_tank_skin.bind(si))
		skin_grid.add_child(sbtn)
		host.skin_picker_btns.append(sbtn)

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
	SettingsUiBuilder.build_rooms_panel(host, screen, bold_font, body_font, is_mob, m_title_sz, m_btn_h, m_btn_font, m_sub_sz)

	var hdr_col: Color = MatchHudBuilder.build_match_hud(host, screen, joystick_script, bold_font, body_font)

	SettingsUiBuilder.build_settings_and_dev_modals(host, screen, bold_font, body_font, is_mob, m_title_sz, m_btn_h, m_btn_font, m_tab_h, m_tab_font)

	var hud_modals: Dictionary = MatchHudBuilder.build_end_panel_and_scrim(host, bold_font, body_font, hdr_col)
	var end_style: StyleBoxFlat = hud_modals["end_style"]
	var hud_modal_scrim: ColorRect = hud_modals["hud_modal_scrim"]

	LobbyUiBuilder.build_lobby_panel(host, bold_font, body_font, end_style)

	SettingsUiBuilder.build_hud_secondary_modals(host, bold_font, body_font, end_style, hud_modal_scrim)
	SettingsUiBuilder.build_screen_info_modals(host, screen, bold_font, body_font, is_mob, m_title_sz, m_btn_h, m_btn_font)

	# Shared 11-Mode Picker Modal (built for BOTH Mobile & PC, shared by Main Menu and Lobby)
	_build_mode_picker_modal(host, screen, bold_font, body_font, is_mob)
	_build_class_picker_modal(host, screen, bold_font, body_font)
	host._refresh_menu_mode_ui()

	SettingsUiBuilder.build_reconnect_and_loading_overlays(host, screen, bold_font, body_font, end_style)


static func _build_mode_picker_modal(host: Node, screen: Control, bold_font: Font, body_font: Font, is_mob: bool) -> void:
	ModePickerUi.build_mode_picker_modal(host, screen, bold_font, body_font, is_mob)


static func _build_class_picker_modal(host: Node, screen: Control, bold_font: Font, body_font: Font) -> void:
	ModePickerUi.build_class_picker_modal(host, screen, bold_font, body_font)


static func update_hud(host: Node) -> void:
	MatchHudBuilder.update_hud(host)


static func populate_leaderboard(host: Node, rows: Array, my_profile: Dictionary) -> void:
	SettingsUiBuilder.populate_leaderboard(host, rows, my_profile)


static func update_debug(host: Node) -> void:
	MatchHudBuilder.update_debug(host)


static func update_safe_area(host: Node) -> void:
	MatchHudBuilder.update_safe_area(host)


static func populate_rooms_list(host: Node, room_list: Array) -> void:
	SettingsUiBuilder.populate_rooms_list(host, room_list)
