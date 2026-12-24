extends RefCounted
## Sprint 04 P10: First-launch onboarding & live-match interactive tutorial.
## Opens a real private FFA room with 1 EASY bot on the live server so physics,
## camera, aiming, shells, and HUD are 100% identical to real gameplay.
## Career Profile stats and 90s auto-reconnect are bypassed while tutorial_active is true.

const STEP_MOVE: int = 0
const STEP_AIM: int = 1
const STEP_FIRE: int = 2
const STEP_ABILITY: int = 3
const STEP_DONE: int = 4

const STEP_TITLES: Array[String] = ["MOVE", "AIM", "FIRE", "DASH"]
const STEP_HINTS: Array[String] = [
	"Drag LEFT stick",
	"Drag RIGHT stick",
	"Hold RIGHT stick to fire",
	"Tap DASH",
]

const MOVE_THRESHOLD: float = 1.6
const AIM_THRESHOLD_RAD: float = 0.28


class HighlightOverlay extends Control:
	var target_rect := Rect2()
	var pulse_t: float = 0.0
	var active: bool = false

	func _init() -> void:
		name = "TutorialHighlightOverlay"
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		visible = false

	func _draw() -> void:
		if not active or target_rect.size.x < 4.0 or target_rect.size.y < 4.0:
			return
		var p: float = 0.5 + 0.5 * sin(pulse_t * 5.2)
		var pad: float = 6.0 + p * 8.0
		var r := Rect2(target_rect.position - Vector2(pad, pad), target_rect.size + Vector2(pad * 2.0, pad * 2.0))
		var col := Color(1.0, 0.82, 0.28, 0.55 + p * 0.40)
		draw_rect(r, Color(1.0, 0.82, 0.28, 0.08 + p * 0.08), true)
		draw_rect(r, col, false, 4.0)
		var cx: float = target_rect.position.x + target_rect.size.x * 0.5
		var top_y: float = maxf(24.0, r.position.y - 10.0 - p * 10.0)
		var pts := PackedVector2Array([
			Vector2(cx, top_y),
			Vector2(cx - 14.0, top_y - 20.0),
			Vector2(cx + 14.0, top_y - 20.0),
		])
		draw_colored_polygon(pts, col)
		draw_polyline(PackedVector2Array([pts[0], pts[1], pts[2], pts[0]]), Color(0.08, 0.08, 0.10, 0.85), 2.0)


static func new_state() -> Dictionary:
	return {
		"step": STEP_MOVE,
		"move_accum": 0.0,
		"aim_accum": 0.0,
		"shots_fired": 0,
		"ability_used": 0,
		"has_prev_pos": false,
		"prev_pos": Vector2.ZERO,
		"has_prev_yaw": false,
		"prev_yaw": 0.0,
		"done_marked": false,
		"pulse_t": 0.0,
	}


static func step_title(step: int) -> String:
	if step >= 0 and step < STEP_TITLES.size():
		return STEP_TITLES[step]
	return "COMPLETE"


static func step_hint(step: int) -> String:
	if step >= 0 and step < STEP_HINTS.size():
		return STEP_HINTS[step]
	return "Ready for battle!"


static func step_target_key(step: int) -> String:
	match step:
		STEP_MOVE:
			return "drive"
		STEP_AIM, STEP_FIRE:
			return "aim"
		STEP_ABILITY:
			return "dash"
		_:
			return ""


## Pure deterministic step progression helper (used by runtime and unit tests).
static func advance_state(st: Dictionary, moved_dist: float, aimed_rad: float, fired: bool, used_ability: bool) -> bool:
	var prev_step: int = int(st.get("step", STEP_MOVE))
	if prev_step == STEP_DONE:
		return false
	var cur: int = prev_step
	if cur == STEP_MOVE:
		st["move_accum"] = float(st.get("move_accum", 0.0)) + maxf(0.0, moved_dist)
		if float(st["move_accum"]) >= MOVE_THRESHOLD:
			cur = STEP_AIM
	elif cur == STEP_AIM:
		st["aim_accum"] = float(st.get("aim_accum", 0.0)) + maxf(0.0, aimed_rad)
		if float(st["aim_accum"]) >= AIM_THRESHOLD_RAD:
			cur = STEP_FIRE
	elif cur == STEP_FIRE:
		if fired:
			st["shots_fired"] = int(st.get("shots_fired", 0)) + 1
			cur = STEP_ABILITY
	elif cur == STEP_ABILITY:
		if used_ability:
			st["ability_used"] = int(st.get("ability_used", 0)) + 1
			cur = STEP_DONE

	st["step"] = cur
	return cur != prev_step


static func build_ui(host: Node, screen: Control, bold_font: Font, body_font: Font, is_mob: bool) -> void:
	var ui = host.HudBuilder

	# 1) First-launch WELCOME modal (Nickname + Controls Preset + Tutorial / Skip)
	var off_w: float = 780.0 if is_mob else 680.0
	var offer := PanelContainer.new()
	offer.name = "TutorialOfferPanel"
	offer.set_anchors_preset(Control.PRESET_CENTER)
	offer.grow_horizontal = Control.GROW_DIRECTION_BOTH
	offer.grow_vertical = Control.GROW_DIRECTION_BOTH
	offer.offset_left = -off_w * 0.5
	offer.offset_right = off_w * 0.5
	offer.offset_top = 0.0
	offer.offset_bottom = 0.0
	offer.custom_minimum_size = Vector2(off_w, 0)
	offer.mouse_filter = Control.MOUSE_FILTER_STOP
	var off_st: StyleBoxFlat = ui.panel_style(Color(0.05, 0.10, 0.16, 0.985))
	off_st.corner_radius_top_left = 18
	off_st.corner_radius_top_right = 18
	off_st.corner_radius_bottom_left = 18
	off_st.corner_radius_bottom_right = 18
	off_st.border_width_left = 2
	off_st.border_width_top = 2
	off_st.border_width_right = 2
	off_st.border_width_bottom = 2
	off_st.border_color = Color("52e5ff")
	off_st.content_margin_left = 26
	off_st.content_margin_right = 26
	off_st.content_margin_top = 20
	off_st.content_margin_bottom = 20
	offer.add_theme_stylebox_override("panel", off_st)
	offer.visible = false
	screen.add_child(offer)
	host.tutorial_offer_panel = offer

	var off_stack := VBoxContainer.new()
	off_stack.add_theme_constant_override("separation", 12)
	offer.add_child(off_stack)

	var off_title: Label = ui.make_label("WELCOME TO LBTANKS", 28 if is_mob else 24, Color("ffcf70"))
	off_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_title.add_theme_font_override("font", bold_font)
	off_stack.add_child(off_title)

	var off_body: Label = ui.make_label("Set your callsign and touch controls preset before rolling out", 16 if is_mob else 15, Color("b9d3e3"))
	off_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	off_body.add_theme_font_override("font", body_font)
	off_stack.add_child(off_body)

	# Nickname input row (optional; blank uses auto name)
	var inp_st: StyleBoxFlat = ui._make_input_style()
	var inp_focus: StyleBoxFlat = inp_st.duplicate() as StyleBoxFlat
	inp_focus.border_color = Color("5cc8ff")
	var nick_row := HBoxContainer.new()
	nick_row.add_theme_constant_override("separation", 10)
	off_stack.add_child(nick_row)
	var nick_lbl: Label = ui.make_label("NICKNAME:", 16 if is_mob else 15, Color("cde2f2"))
	nick_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	nick_lbl.add_theme_font_override("font", bold_font)
	nick_row.add_child(nick_lbl)
	var w_name := LineEdit.new()
	w_name.text = host.player_name
	w_name.placeholder_text = "Optional (blank = auto name)"
	w_name.max_length = host.NAME_MAX_LEN
	w_name.virtual_keyboard_enabled = true
	w_name.select_all_on_focus = true
	w_name.clear_button_enabled = true
	w_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	w_name.custom_minimum_size = Vector2(0, 48 if is_mob else 44)
	w_name.add_theme_font_override("font", body_font)
	w_name.add_theme_font_size_override("font_size", 18 if is_mob else 16)
	w_name.add_theme_stylebox_override("normal", inp_st)
	w_name.add_theme_stylebox_override("focus", inp_focus)
	nick_row.add_child(w_name)
	host.welcome_name_field = w_name

	# Controls preset selector (BASIC vs ADVANCED)
	var ctrl_hdr: Label = ui.make_label("CONTROLS PRESET", 15 if is_mob else 14, Color("8cd8ff"))
	ctrl_hdr.add_theme_font_override("font", bold_font)
	off_stack.add_child(ctrl_hdr)

	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 12)
	off_stack.add_child(ctrl_row)

	var _make_ctrl_card := func(title_txt: String, desc_txt: String, separate_val: bool) -> Button:
		var cbtn := Button.new()
		cbtn.text = ""
		cbtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cbtn.custom_minimum_size = Vector2(0, 86 if is_mob else 78)
		cbtn.focus_mode = Control.FOCUS_NONE
		ui._wire_btn_feel(cbtn, 1.015)
		cbtn.pressed.connect(func() -> void:
			set_welcome_controls(host, separate_val)
		)
		var cm := MarginContainer.new()
		cm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cm.add_theme_constant_override("margin_left", 14)
		cm.add_theme_constant_override("margin_right", 14)
		cm.add_theme_constant_override("margin_top", 8)
		cm.add_theme_constant_override("margin_bottom", 8)
		cm.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cbtn.add_child(cm)
		var cvb := VBoxContainer.new()
		cvb.alignment = BoxContainer.ALIGNMENT_CENTER
		cvb.add_theme_constant_override("separation", 4)
		cvb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cm.add_child(cvb)
		var ct: Label = ui.make_label(title_txt, 20 if is_mob else 18, Color("eef6ff"))
		ct.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ct.add_theme_font_override("font", bold_font)
		cvb.add_child(ct)
		var cd: Label = ui.make_label(desc_txt, 14 if is_mob else 13, Color("b9d3e3"))
		cd.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		cd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cd.add_theme_font_override("font", body_font)
		cvb.add_child(cd)
		cbtn.set_meta("card_title", ct)
		return cbtn

	host.welcome_ctrl_basic_btn = _make_ctrl_card.call("BASIC", "Aim + Fire on right stick", false)
	ctrl_row.add_child(host.welcome_ctrl_basic_btn)
	host.welcome_ctrl_adv_btn = _make_ctrl_card.call("ADVANCED", "Separate Fire button", true)
	ctrl_row.add_child(host.welcome_ctrl_adv_btn)
	refresh_welcome_ui(host)

	var off_btns := HBoxContainer.new()
	off_btns.add_theme_constant_override("separation", 12)
	off_stack.add_child(off_btns)

	var skip_btn := Button.new()
	skip_btn.text = "SKIP TO MENU"
	skip_btn.custom_minimum_size = Vector2(180, 56 if is_mob else 50)
	skip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(skip_btn, "btn_steel", "btn_steel_hover", bold_font, 19 if is_mob else 17)
	skip_btn.pressed.connect(func() -> void:
		skip_tutorial(host)
	)
	off_btns.add_child(skip_btn)
	host.tutorial_skip_btn = skip_btn

	var start_btn := Button.new()
	start_btn.text = "START TUTORIAL (30s)"
	start_btn.custom_minimum_size = Vector2(240, 56 if is_mob else 50)
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(start_btn, "btn_green", "btn_green_hover", bold_font, 20 if is_mob else 18, Color.WHITE)
	start_btn.pressed.connect(func() -> void:
		start_tutorial(host)
	)
	off_btns.add_child(start_btn)
	host.tutorial_start_btn = start_btn

	# 2) In-HUD tutorial highlight overlay (non-blocking — strictly ignores touch)
	var hl := HighlightOverlay.new()
	if is_instance_valid(host.hud):
		host.hud.add_child(hl)
	else:
		screen.add_child(hl)
	host.tutorial_highlight = hl

	# 3) In-HUD compact top-center tutorial step banner
	var banner := PanelContainer.new()
	banner.name = "TutorialBanner"
	banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.offset_left = -195.0
	banner.offset_right = 195.0
	banner.offset_top = 14.0
	banner.offset_bottom = 0.0
	banner.custom_minimum_size = Vector2(390.0 if is_mob else 360.0, 0)
	banner.mouse_filter = Control.MOUSE_FILTER_STOP
	var ban_st: StyleBoxFlat = ui.panel_style(Color(0.05, 0.10, 0.16, 0.94))
	ban_st.corner_radius_top_left = 14
	ban_st.corner_radius_top_right = 14
	ban_st.corner_radius_bottom_left = 14
	ban_st.corner_radius_bottom_right = 14
	ban_st.border_width_left = 2
	ban_st.border_width_top = 2
	ban_st.border_width_right = 2
	ban_st.border_width_bottom = 2
	ban_st.border_color = Color("ffd859")
	ban_st.content_margin_left = 16
	ban_st.content_margin_right = 14
	ban_st.content_margin_top = 10
	ban_st.content_margin_bottom = 10
	banner.add_theme_stylebox_override("panel", ban_st)
	banner.visible = false
	if is_instance_valid(host.hud_safe):
		host.hud_safe.add_child(banner)
	else:
		screen.add_child(banner)
	host.tutorial_banner = banner

	var ban_row := HBoxContainer.new()
	ban_row.add_theme_constant_override("separation", 12)
	banner.add_child(ban_row)

	var ban_text_col := VBoxContainer.new()
	ban_text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ban_text_col.add_theme_constant_override("separation", 3)
	ban_row.add_child(ban_text_col)

	var step_lbl: Label = ui.make_label("1/4 • MOVE", 20 if is_mob else 18, Color("ffcf70"))
	step_lbl.add_theme_font_override("font", bold_font)
	ban_text_col.add_child(step_lbl)
	host.tutorial_step_label = step_lbl

	var hint_lbl: Label = ui.make_label(STEP_HINTS[0], 15 if is_mob else 14, Color("e4f1fa"))
	hint_lbl.add_theme_font_override("font", body_font)
	ban_text_col.add_child(hint_lbl)
	host.tutorial_hint_label = hint_lbl

	var exit_btn := Button.new()
	exit_btn.text = "EXIT"
	exit_btn.custom_minimum_size = Vector2(92, 48)
	exit_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	exit_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(exit_btn, "btn_steel", "btn_steel_hover", bold_font, 16)
	exit_btn.pressed.connect(func() -> void:
		stop_tutorial(host, true)
	)
	ban_row.add_child(exit_btn)

	# 4) Completion card
	var done_panel := PanelContainer.new()
	done_panel.name = "TutorialCompletePanel"
	done_panel.set_anchors_preset(Control.PRESET_CENTER)
	done_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	done_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	done_panel.offset_left = -280.0
	done_panel.offset_right = 280.0
	done_panel.custom_minimum_size = Vector2(540.0 if is_mob else 480.0, 0)
	done_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	var dn_st: StyleBoxFlat = ui.panel_style(Color(0.05, 0.11, 0.16, 0.98))
	dn_st.corner_radius_top_left = 18
	dn_st.corner_radius_top_right = 18
	dn_st.corner_radius_bottom_left = 18
	dn_st.corner_radius_bottom_right = 18
	dn_st.border_width_left = 2
	dn_st.border_width_top = 2
	dn_st.border_width_right = 2
	dn_st.border_width_bottom = 2
	dn_st.border_color = Color("42e88a")
	dn_st.content_margin_left = 24
	dn_st.content_margin_right = 24
	dn_st.content_margin_top = 20
	dn_st.content_margin_bottom = 20
	done_panel.add_theme_stylebox_override("panel", dn_st)
	done_panel.visible = false
	if is_instance_valid(host.hud_safe):
		host.hud_safe.add_child(done_panel)
	else:
		screen.add_child(done_panel)
	host.tutorial_complete_panel = done_panel

	var dn_stack := VBoxContainer.new()
	dn_stack.add_theme_constant_override("separation", 12)
	done_panel.add_child(dn_stack)

	var dn_title: Label = ui.make_label("READY FOR BATTLE!", 26 if is_mob else 23, Color("42e88a"))
	dn_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	dn_title.add_theme_font_override("font", bold_font)
	dn_stack.add_child(dn_title)

	var dn_btns := HBoxContainer.new()
	dn_btns.add_theme_constant_override("separation", 12)
	dn_stack.add_child(dn_btns)

	var retry_btn := Button.new()
	retry_btn.text = "RETRY"
	retry_btn.custom_minimum_size = Vector2(140, 52)
	retry_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	retry_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(retry_btn, "btn_steel", "btn_steel_hover", bold_font, 18)
	retry_btn.pressed.connect(func() -> void:
		retry_tutorial(host)
	)
	dn_btns.add_child(retry_btn)

	var play_btn := Button.new()
	play_btn.text = "PLAY NOW"
	play_btn.custom_minimum_size = Vector2(180, 52)
	play_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	play_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(play_btn, "btn_green", "btn_green_hover", bold_font, 19, Color.WHITE)
	play_btn.pressed.connect(func() -> void:
		stop_tutorial(host, true)
	)
	dn_btns.add_child(play_btn)


static func refresh_welcome_ui(host: Node) -> void:
	var adv: bool = bool(host.separate_fire_button)
	var pairs: Array = [
		[host.welcome_ctrl_basic_btn, not adv],
		[host.welcome_ctrl_adv_btn, adv],
	]
	for pair in pairs:
		var btn: Button = pair[0]
		var sel: bool = bool(pair[1])
		if not is_instance_valid(btn):
			continue
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"card_selected" if sel else "card_default",
			"card_selected_hover" if sel else "card_hover",
			16.0, 10.0, 6.0
		)
		if btn.has_meta("card_title"):
			var ct: Label = btn.get_meta("card_title")
			if is_instance_valid(ct):
				ct.add_theme_color_override("font_color", Color("ffd86b") if sel else Color("eef6ff"))


static func set_welcome_controls(host: Node, separate_fire: bool) -> void:
	host.separate_fire_button = separate_fire
	host._apply_settings()
	host._save_settings()
	refresh_welcome_ui(host)
	host._play_sound("ui_click", 0.02)


static func _apply_welcome_choices(host: Node) -> void:
	if is_instance_valid(host.welcome_name_field):
		var clean: String = host._sanitize_name(host.welcome_name_field.text, -1)
		host.player_name = clean
		if host.welcome_name_field.text != clean:
			host.welcome_name_field.text = clean
		if is_instance_valid(host.name_field):
			host.name_field.text = clean
	host._refresh_profile_ui()
	host._refresh_mobile_summaries()
	host._save_settings()


static func open_offer(host: Node) -> void:
	if is_instance_valid(host.welcome_name_field):
		host.welcome_name_field.text = host.player_name
	refresh_welcome_ui(host)
	if is_instance_valid(host.tutorial_offer_panel):
		host.tutorial_offer_panel.visible = true
		var p: Node = host.tutorial_offer_panel.get_parent()
		if p != null:
			p.move_child(host.tutorial_offer_panel, p.get_child_count() - 1)
	host._clear_controls()


static func skip_tutorial(host: Node) -> void:
	_apply_welcome_choices(host)
	if is_instance_valid(host.tutorial_offer_panel):
		host.tutorial_offer_panel.visible = false
	if not host.onboarding_seen:
		host.onboarding_seen = true
		host._save_settings()
	host._play_sound("ui_click", 0.02)


static func start_tutorial(host: Node) -> void:
	if host.is_dedicated:
		return
	if is_instance_valid(host.tutorial_offer_panel) and host.tutorial_offer_panel.visible:
		_apply_welcome_choices(host)
		host.tutorial_offer_panel.visible = false
	if is_instance_valid(host.settings_panel):
		host.settings_panel.visible = false
	if is_instance_valid(host.how_to_play_panel):
		host.how_to_play_panel.visible = false
	if is_instance_valid(host.tutorial_complete_panel):
		host.tutorial_complete_panel.visible = false

	# If already in a regular room, leave cleanly before creating the private tutorial room.
	if host.connected and host.in_room and not bool(host.get("tutorial_active")):
		host.NetSession.connect_or_disconnect(host)

	host.tutorial_active = true
	host.tutorial_state = new_state()
	host.pending_room_action = "tutorial"
	host.pending_room_code = ""
	host._play_sound("ui_click", 0.02)
	host.NetSession.start_client_connect(host)


static func retry_tutorial(host: Node) -> void:
	if not bool(host.get("tutorial_active")) or not host.connected or not host.in_room:
		start_tutorial(host)
		return
	host.tutorial_state = new_state()
	if is_instance_valid(host.tutorial_complete_panel):
		host.tutorial_complete_panel.visible = false
	if is_instance_valid(host.tutorial_banner):
		host.tutorial_banner.visible = true
	if is_instance_valid(host.tutorial_highlight):
		host.tutorial_highlight.visible = true
		host.tutorial_highlight.active = true
	_refresh_banner_ui(host)
	host._play_sound("ui_click", 0.02)


static func on_room_joined(host: Node) -> void:
	if not bool(host.get("tutorial_active")):
		return
	host.tutorial_state = new_state()
	if host.connected and host.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		host.set_bot_difficulty.rpc_id(1, 0)
		host.toggle_lobby_ready.rpc_id(1)
	if is_instance_valid(host.lobby_panel):
		host.lobby_panel.visible = false
	if is_instance_valid(host.scores_panel):
		host.scores_panel.visible = false
	if is_instance_valid(host.tutorial_complete_panel):
		host.tutorial_complete_panel.visible = false
	if is_instance_valid(host.tutorial_banner):
		host.tutorial_banner.visible = true
	if is_instance_valid(host.tutorial_highlight):
		host.tutorial_highlight.visible = true
		host.tutorial_highlight.active = true
	_refresh_banner_ui(host)


static func stop_tutorial(host: Node, mark_seen: bool = false) -> void:
	var was_active: bool = bool(host.get("tutorial_active"))
	host.tutorial_active = false
	if mark_seen and not host.onboarding_seen:
		host.onboarding_seen = true
		host._save_settings()
	if is_instance_valid(host.tutorial_banner):
		host.tutorial_banner.visible = false
	if is_instance_valid(host.tutorial_complete_panel):
		host.tutorial_complete_panel.visible = false
	if is_instance_valid(host.tutorial_highlight):
		host.tutorial_highlight.active = false
		host.tutorial_highlight.visible = false
	if is_instance_valid(host.scores_panel):
		host.scores_panel.visible = true
	if was_active and host.connected:
		host.NetSession.connect_or_disconnect(host)


static func on_real_fire(host: Node) -> void:
	if not bool(host.get("tutorial_active")):
		return
	var st: Dictionary = host.tutorial_state
	if advance_state(st, 0.0, 0.0, true, false):
		_on_step_changed(host)


static func on_real_dash(host: Node) -> void:
	if not bool(host.get("tutorial_active")):
		return
	var st: Dictionary = host.tutorial_state
	if advance_state(st, 0.0, 0.0, false, true):
		_on_step_changed(host)


static func tick(host: Node, delta: float) -> void:
	if not bool(host.get("tutorial_active")):
		return
	var st: Dictionary = host.tutorial_state
	st["pulse_t"] = float(st.get("pulse_t", 0.0)) + delta
	if bool(host.current_result.get("lobby", false)):
		_update_highlight(host)
		return
	var my_id: int = host.multiplayer.get_unique_id() if host.connected else 0
	if my_id == 0 or not host.targets.has(my_id):
		_update_highlight(host)
		return
	var mine: Array = host.targets[my_id]
	var alive: bool = int(mine[3]) > 0
	var moved_dist: float = 0.0
	var aimed_rad: float = 0.0
	if alive:
		var cur_pos: Vector2 = Vector2(mine[0])
		if bool(st.get("has_prev_pos", false)):
			var d: float = Vector2(st["prev_pos"]).distance_to(cur_pos)
			if d < 4.0:
				moved_dist = d
		st["prev_pos"] = cur_pos
		st["has_prev_pos"] = true

		var cur_yaw: float = float(host.local_turret_yaw) if bool(host.local_turret_initialized) else float(mine[2])
		if bool(st.get("has_prev_yaw", false)):
			aimed_rad = absf(angle_difference(float(st["prev_yaw"]), cur_yaw))
		st["prev_yaw"] = cur_yaw
		st["has_prev_yaw"] = true
	else:
		st["has_prev_pos"] = false

	if advance_state(st, moved_dist, aimed_rad, false, false):
		_on_step_changed(host)
	_update_highlight(host)


static func _on_step_changed(host: Node) -> void:
	var st: Dictionary = host.tutorial_state
	host._play_sound("pickup" if int(st["step"]) < STEP_DONE else "win", 0.02)
	_refresh_banner_ui(host)
	if int(st["step"]) >= STEP_DONE:
		if not bool(st.get("done_marked", false)):
			st["done_marked"] = true
			if not host.onboarding_seen:
				host.onboarding_seen = true
				host._save_settings()
		if is_instance_valid(host.tutorial_complete_panel):
			host.tutorial_complete_panel.visible = true
		if is_instance_valid(host.tutorial_highlight):
			host.tutorial_highlight.active = false
			host.tutorial_highlight.queue_redraw()


static func _refresh_banner_ui(host: Node) -> void:
	var st: Dictionary = host.tutorial_state
	var s: int = int(st.get("step", STEP_MOVE))
	if is_instance_valid(host.tutorial_step_label):
		if s < STEP_DONE:
			host.tutorial_step_label.text = "%d/4 • %s" % [s + 1, step_title(s)]
		else:
			host.tutorial_step_label.text = "4/4 • DONE"
	if is_instance_valid(host.tutorial_hint_label):
		host.tutorial_hint_label.text = step_hint(s)


static func _update_highlight(host: Node) -> void:
	var hl = host.get("tutorial_highlight")
	if not is_instance_valid(hl):
		return
	var st: Dictionary = host.tutorial_state
	var cur_step: int = int(st.get("step", STEP_MOVE))
	var key: String = step_target_key(cur_step)
	hl.pulse_t = float(st.get("pulse_t", 0.0))
	var ctrl: Control = null
	match key:
		"drive":
			ctrl = host.local_drive
		"aim":
			if cur_step == STEP_FIRE and bool(host.get("separate_fire_button")) and is_instance_valid(host.get("fire_button")) and (host.get("fire_button") as Control).visible:
				ctrl = host.fire_button
			else:
				ctrl = host.local_aim
		"dash":
			ctrl = host.dash_button
	if is_instance_valid(ctrl) and ctrl.visible:
		hl.active = true
		hl.target_rect = ctrl.get_global_rect()
	else:
		hl.active = false
	hl.queue_redraw()
