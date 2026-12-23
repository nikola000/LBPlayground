extends RefCounted
## Sprint 04 P10: First-launch onboarding & offline interactive tutorial.
## Runs 100% locally using the real HUD controls (virtual sticks / dash button)
## and a real 3D player + bot tank pair on Labudovo Brdo — zero network or protocol changes.

const ArenaVisuals = preload("res://scripts/arena_visuals.gd")
const MapData = preload("res://scripts/map_data.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")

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
const BOT_BASE_POS := Vector2(0.0, -3.5)
const PLAYER_START_POS := Vector2(0.0, 9.5)
const PLAYER_CLASS: int = TankClasses.CLASS_SCOUT
const BOT_CLASS: int = TankClasses.CLASS_MEDIUM
const DASH_BURST_TIME: float = 0.28
const BOT_RESPAWN_TIME: float = 2.0


class HighlightOverlay extends Control:
	var target_rect := Rect2()
	var pulse_t: float = 0.0
	var active: bool = false
	var arrow_text: String = "HERE"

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
		# Bouncing downward triangle pointer centered above the target control.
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
		"bot_hits": 0,
		"bot_moving": false,
		"bot_phase": 0.0,
		"bot_pos": BOT_BASE_POS,
		"bot_yaw": PI,
		"bot_hp": TankClasses.max_hp(BOT_CLASS),
		"bot_respawn": 0.0,
		"player_pos": PLAYER_START_POS,
		"player_yaw": 0.0,
		"turret_yaw": 0.0,
		"dash_t": 0.0,
		"dash_cd": 0.0,
		"fire_cd": 0.0,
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
	return "Tutorial complete! Ready for Labudovo Brdo."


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
			st["bot_moving"] = true
	elif cur == STEP_ABILITY:
		if used_ability:
			st["ability_used"] = int(st.get("ability_used", 0)) + 1
			cur = STEP_DONE
			st["bot_moving"] = true

	st["step"] = cur
	return cur != prev_step


static func build_ui(host: Node, screen: Control, bold_font: Font, body_font: Font, is_mob: bool) -> void:
	var ui = host.HudBuilder

	# 1) First-launch onboarding offer modal (TUTORIAL (30s) / SKIP)
	var off_w: float = 760.0 if is_mob else 640.0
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
	off_st.content_margin_top = 22
	off_st.content_margin_bottom = 22
	offer.add_theme_stylebox_override("panel", off_st)
	offer.visible = false
	screen.add_child(offer)
	host.tutorial_offer_panel = offer

	var off_stack := VBoxContainer.new()
	off_stack.add_theme_constant_override("separation", 14)
	offer.add_child(off_stack)

	var off_title: Label = ui.make_label("WELCOME TO LBTANKS", 28 if is_mob else 24, Color("ffcf70"))
	off_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_title.add_theme_font_override("font", bold_font)
	off_stack.add_child(off_title)

	var off_body: Label = ui.make_label(
		"Quick 30s practice?",
		20 if is_mob else 18,
		Color("d6e6f2")
	)
	off_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	off_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	off_body.add_theme_font_override("font", body_font)
	off_stack.add_child(off_body)

	var off_btns := HBoxContainer.new()
	off_btns.add_theme_constant_override("separation", 12)
	off_stack.add_child(off_btns)

	var skip_btn := Button.new()
	skip_btn.text = "SKIP"
	skip_btn.custom_minimum_size = Vector2(160, 58 if is_mob else 52)
	skip_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	skip_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(skip_btn, "btn_steel", "btn_steel_hover", bold_font, 20 if is_mob else 18)
	skip_btn.pressed.connect(func() -> void:
		skip_tutorial(host)
	)
	off_btns.add_child(skip_btn)
	host.tutorial_skip_btn = skip_btn

	var start_btn := Button.new()
	start_btn.text = "TUTORIAL (30s)"
	start_btn.custom_minimum_size = Vector2(240, 58 if is_mob else 52)
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.focus_mode = Control.FOCUS_NONE
	ui._style_ui_btn(start_btn, "btn_green", "btn_green_hover", bold_font, 21 if is_mob else 19, Color.WHITE)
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
		start_tutorial(host)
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


static func open_offer(host: Node) -> void:
	if is_instance_valid(host.tutorial_offer_panel):
		host.tutorial_offer_panel.visible = true
	host._clear_controls()


static func skip_tutorial(host: Node) -> void:
	if is_instance_valid(host.tutorial_offer_panel):
		host.tutorial_offer_panel.visible = false
	if not host.onboarding_seen:
		host.onboarding_seen = true
		host._save_settings()
	host._play_sound("ui_click", 0.02)


static func start_tutorial(host: Node) -> void:
	if host.is_dedicated:
		return
	stop_tutorial(host, false)
	if is_instance_valid(host.tutorial_offer_panel):
		host.tutorial_offer_panel.visible = false
	if is_instance_valid(host.settings_panel):
		host.settings_panel.visible = false
	if is_instance_valid(host.how_to_play_panel):
		host.how_to_play_panel.visible = false
	if is_instance_valid(host.menu_panel):
		host.menu_panel.visible = false
	if is_instance_valid(host.menu_tank_preview) and host.menu_tank_preview.has_method("set_active"):
		host.menu_tank_preview.call("set_active", false)

	host.tutorial_active = true
	host.tutorial_state = new_state()
	host.tutorial_shells = []

	# Spawn dedicated local player & target bot tank visuals on the real arena.
	for tv in host.tank_pool:
		if tv is Dictionary and is_instance_valid(tv.get("root")):
			tv["root"].visible = false
	var p_view: Dictionary = ArenaVisuals.build_tank_view(host.world_root, 0, host.COLORS)
	var b_view: Dictionary = ArenaVisuals.build_tank_view(host.world_root, 3, host.COLORS)
	host.TankVisuals.apply_class(p_view, PLAYER_CLASS)
	host.TankVisuals.apply_class(b_view, BOT_CLASS)
	if is_instance_valid(p_view.get("tag")):
		p_view["tag"].text = "YOU"
		p_view["tag"].visible = true
	if is_instance_valid(b_view.get("tag")):
		b_view["tag"].text = "TARGET BOT"
		b_view["tag"].visible = true
	if is_instance_valid(p_view.get("shield")):
		p_view["shield"].visible = false
	if is_instance_valid(b_view.get("shield")):
		b_view["shield"].visible = false
	if is_instance_valid(p_view.get("aim_guide")):
		p_view["aim_guide"].visible = bool(host.aim_guide_enabled)
	if is_instance_valid(b_view.get("aim_guide")):
		b_view["aim_guide"].visible = false
	host.tutorial_player_view = p_view
	host.tutorial_bot_view = b_view
	host.camera_yaw = 0.0
	host.local_turret_yaw = 0.0
	host.local_turret_initialized = true
	host.camera_anchor_init = false
	host.camera_look_offset = Vector3.ZERO
	host.free_look_touch_id = -1
	host.free_look_rmb = false
	host.free_look_offset = 0.0
	_sync_tank_transforms(host, 0.0, true)

	# Show real combat HUD controls; hide multiplayer-only overlays.
	if is_instance_valid(host.hud):
		host.hud.visible = true
	if is_instance_valid(host.scores_panel):
		host.scores_panel.visible = false
	if is_instance_valid(host.chat_button):
		host.chat_button.visible = false
	if is_instance_valid(host.solo_practice_bar):
		host.solo_practice_bar.visible = false
	if is_instance_valid(host.minimap):
		host.minimap.visible = false
	if is_instance_valid(host.dash_button):
		host.dash_button.visible = true
		host.dash_button.text = "DASH"
	if is_instance_valid(host.scope_button):
		host.scope_button.visible = false
	if is_instance_valid(host.health_label):
		host.health_label.text = "%d HP" % TankClasses.max_hp(PLAYER_CLASS)
	if is_instance_valid(host.health_bar):
		host.health_bar.max_value = TankClasses.max_hp(PLAYER_CLASS)
		host.health_bar.value = TankClasses.max_hp(PLAYER_CLASS)
	if is_instance_valid(host.reload_bar):
		host.reload_bar.value = 100
	if is_instance_valid(host.dash_bar):
		host.dash_bar.value = 100

	if is_instance_valid(host.tutorial_complete_panel):
		host.tutorial_complete_panel.visible = false
	if is_instance_valid(host.tutorial_banner):
		host.tutorial_banner.visible = true
	if is_instance_valid(host.tutorial_highlight):
		host.tutorial_highlight.visible = true
		host.tutorial_highlight.active = true
	_refresh_banner_ui(host)
	host.SettingsStore.apply_hud_layout(host)
	host._play_sound("ui_click", 0.02)


static func stop_tutorial(host: Node, mark_seen: bool = false) -> void:
	var was_active: bool = bool(host.get("tutorial_active"))
	host.tutorial_active = false
	if mark_seen and not host.onboarding_seen:
		host.onboarding_seen = true
		host._save_settings()

	# Clean up tutorial tanks & shells
	for key in ["tutorial_player_view", "tutorial_bot_view"]:
		var tv: Dictionary = host.get(key) if host.get(key) is Dictionary else {}
		if is_instance_valid(tv.get("root")):
			tv["root"].queue_free()
		host.set(key, {})
	if host.get("tutorial_shells") is Array:
		for sh in host.tutorial_shells:
			if sh is Dictionary and is_instance_valid(sh.get("node")):
				sh["node"].queue_free()
		host.tutorial_shells = []

	if is_instance_valid(host.tutorial_banner):
		host.tutorial_banner.visible = false
	if is_instance_valid(host.tutorial_complete_panel):
		host.tutorial_complete_panel.visible = false
	if is_instance_valid(host.tutorial_highlight):
		host.tutorial_highlight.active = false
		host.tutorial_highlight.visible = false

	if was_active and not host.connected:
		if is_instance_valid(host.hud):
			host.hud.visible = false
		if is_instance_valid(host.scores_panel):
			host.scores_panel.visible = true
		if is_instance_valid(host.chat_button):
			host.chat_button.visible = true
		if is_instance_valid(host.scope_button):
			host.scope_button.visible = true
		if is_instance_valid(host.menu_panel):
			host.menu_panel.visible = true
		if is_instance_valid(host.menu_tank_preview) and host.menu_tank_preview.has_method("set_active"):
			host.menu_tank_preview.call("set_active", true)
		host._clear_controls()
		host._apply_settings()


static func trigger_ability(host: Node) -> void:
	if not bool(host.get("tutorial_active")):
		return
	var st: Dictionary = host.tutorial_state
	if float(st.get("dash_cd", 0.0)) > 0.0 or float(st.get("dash_t", 0.0)) > 0.0:
		return
	var cdef: Dictionary = TankClasses.get_def(PLAYER_CLASS)
	st["dash_t"] = DASH_BURST_TIME
	st["dash_cd"] = float(cdef["dash_cd"])
	var p_pos: Vector2 = st["player_pos"]
	ArenaVisuals.spawn_dash_vfx(host, host.world_root, p_pos, _ground_y(host, p_pos) + 0.65)
	host._play_sound("dash", 0.04)
	host._add_camera_shake(host.AimAssist.scale_shake(0.10, host.camera_shake_mode))
	var advanced: bool = advance_state(st, 0.0, 0.0, false, true)
	if advanced:
		_on_step_changed(host)


static func tick(host: Node, delta: float) -> void:
	if not bool(host.get("tutorial_active")):
		return
	var st: Dictionary = host.tutorial_state
	var cdef: Dictionary = TankClasses.get_def(PLAYER_CLASS)
	var fire_cd_max: float = float(cdef["fire_cd"])
	var dash_cd_max: float = float(cdef["dash_cd"])
	st["pulse_t"] = float(st.get("pulse_t", 0.0)) + delta
	st["fire_cd"] = maxf(0.0, float(st.get("fire_cd", 0.0)) - delta)
	st["dash_t"] = maxf(0.0, float(st.get("dash_t", 0.0)) - delta)
	st["dash_cd"] = maxf(0.0, float(st.get("dash_cd", 0.0)) - delta)

	# 1) Real tank driving physics (ScopeController.directional_drive_intent + step_tank_2d + MapData collisions)
	var prev_pos: Vector2 = st["player_pos"]
	var p_yaw: float = float(st["player_yaw"])
	var keyboard_steer: float = Input.get_axis("tank_left", "tank_right")
	var keyboard_throttle: float = Input.get_axis("tank_reverse", "tank_forward")
	var drive_stick: Vector2 = Vector2(host.local_drive.get("value")) if is_instance_valid(host.local_drive) else Vector2.ZERO
	var turret_cam: bool = host._is_turret_camera()
	var drive_dir: Vector2 = host._camera_relative_stick(drive_stick, host.camera_yaw) if turret_cam else drive_stick
	var drive_intent: Vector2 = host.ScopeController.directional_drive_intent(host, drive_dir, p_yaw)
	var throttle: float = clampf(keyboard_throttle + drive_intent.x, -1.0, 1.0)
	var steer: float = clampf(keyboard_steer + drive_intent.y, -1.0, 1.0)
	var dashing: bool = float(st["dash_t"]) > 0.0
	var step_res: Array = host.ScopeController.step_tank_2d(host, prev_pos, p_yaw, throttle, steer, PLAYER_CLASS, "", dashing, delta)
	var next_pos: Vector2 = step_res[0]
	var next_yaw: float = float(step_res[1])
	# Keep player from driving through the living target bot (same radius rule as server _position_blocked)
	if int(st.get("bot_hp", 0)) > 0:
		var bot_p: Vector2 = st["bot_pos"]
		var pair_r: float = TankClasses.hitbox_radius(PLAYER_CLASS) + TankClasses.hitbox_radius(BOT_CLASS)
		if next_pos.distance_squared_to(bot_p) < pair_r * pair_r and next_pos.distance_squared_to(bot_p) < prev_pos.distance_squared_to(bot_p):
			next_pos = prev_pos
	st["player_pos"] = next_pos
	st["player_yaw"] = next_yaw
	var moved_dist: float = prev_pos.distance_to(next_pos)

	# 2) Real turret aiming (world yaw, identical to ScopeController.update_local_aim)
	var prev_turret_yaw: float = float(st["turret_yaw"])
	var turret_world_yaw: float = float(host.local_turret_yaw)
	var aimed_rad: float = absf(angle_difference(prev_turret_yaw, turret_world_yaw))
	var analog_aim: Vector2 = Vector2(host.local_aim.get("value")) if is_instance_valid(host.local_aim) else Vector2.ZERO
	var arrows_x: float = float(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT)))
	var arrows_y: float = float(int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	var qe_turn: float = float(int(Input.is_key_pressed(KEY_E)) - int(Input.is_key_pressed(KEY_Q)))
	var yaw_before_stick: float = turret_world_yaw
	if turret_cam:
		var stick_x_active: bool = absf(analog_aim.x) > float(host.stick_deadzone)
		var turn_input: float = analog_aim.x if stick_x_active else (arrows_x if absf(arrows_x) > 0.01 else qe_turn)
		if absf(turn_input) > 0.01:
			turret_world_yaw = wrapf(turret_world_yaw - turn_input * float(host.TURRET_CAM_AIM_SPEED) * delta, -PI, PI)
	else:
		var desired_aim := Vector2.ZERO
		if analog_aim.length_squared() > float(host.stick_deadzone) * float(host.stick_deadzone):
			desired_aim = analog_aim.normalized()
		elif absf(arrows_x) > 0.01 or absf(arrows_y) > 0.01:
			desired_aim = Vector2(arrows_x, arrows_y).normalized()
		if desired_aim.length_squared() > 0.01:
			turret_world_yaw = lerp_angle(turret_world_yaw, atan2(-desired_aim.x, -desired_aim.y), 1.0 - exp(-18.0 * delta))
		elif absf(qe_turn) > 0.01:
			turret_world_yaw = wrapf(turret_world_yaw - qe_turn * float(host.TURRET_CAM_AIM_SPEED) * delta, -PI, PI)
	var slew: float = TankClasses.turret_turn_speed(PLAYER_CLASS)
	if slew > 0.0:
		var d_yaw: float = angle_difference(yaw_before_stick, turret_world_yaw)
		var max_yaw: float = slew * delta
		if absf(d_yaw) > max_yaw:
			turret_world_yaw = wrapf(yaw_before_stick + signf(d_yaw) * max_yaw, -PI, PI)
	aimed_rad += absf(angle_difference(yaw_before_stick, turret_world_yaw))
	st["turret_yaw"] = turret_world_yaw
	host.local_turret_yaw = turret_world_yaw

	# 3) Fire input (offline-safe: holding right aim stick on touch/mouse, Space, or desktop left-click)
	var wants_fire: bool = wants_tutorial_fire(host)
	var fired: bool = false
	if wants_fire and float(st["fire_cd"]) <= 0.0:
		st["fire_cd"] = fire_cd_max
		fired = true
		_spawn_tutorial_shell(host, next_pos, turret_world_yaw)
		var pv: Dictionary = host.tutorial_player_view
		if is_instance_valid(pv.get("barrel")):
			pv["barrel"].position.z = 0.24
		host.TankVisuals.kick_recoil(pv, false)
		host._add_camera_shake(host.AimAssist.scale_shake(0.08, host.camera_shake_mode))
		host._play_sound("shoot", 0.04)

	# 4) Ability input (Shift key; touch button calls trigger_ability directly)
	var used_ability: bool = false
	if Input.is_key_pressed(KEY_SHIFT) and float(st["dash_cd"]) <= 0.0 and float(st["dash_t"]) <= 0.0:
		st["dash_t"] = DASH_BURST_TIME
		st["dash_cd"] = dash_cd_max
		used_ability = true
		ArenaVisuals.spawn_dash_vfx(host, host.world_root, next_pos, _ground_y(host, next_pos) + 0.65)
		host._play_sound("dash", 0.04)
		host._add_camera_shake(host.AimAssist.scale_shake(0.10, host.camera_shake_mode))

	# 5) Step tutorial bot (static for steps 0–2, map-safe patrol for step 3+, respawns if destroyed)
	if int(st.get("bot_hp", 0)) <= 0:
		st["bot_respawn"] = maxf(0.0, float(st.get("bot_respawn", 0.0)) - delta)
		if float(st["bot_respawn"]) <= 0.0:
			st["bot_hp"] = TankClasses.max_hp(BOT_CLASS)
			st["bot_pos"] = BOT_BASE_POS
			st["bot_phase"] = 0.0
	elif bool(st.get("bot_moving", false)):
		st["bot_phase"] = float(st.get("bot_phase", 0.0)) + delta * 1.15
		var prev_bot: Vector2 = st["bot_pos"]
		var cand_bot := Vector2(sin(float(st["bot_phase"])) * 7.5, BOT_BASE_POS.y)
		var bot_r: float = TankClasses.hitbox_radius(BOT_CLASS)
		if not MapData.circle_hits_map(host.map_data, cand_bot, bot_r) and not MapData.step_blocked(host.map_data, prev_bot, cand_bot):
			var mv: Vector2 = cand_bot - prev_bot
			if mv.length_squared() > 0.0001:
				st["bot_yaw"] = lerp_angle(float(st.get("bot_yaw", PI)), atan2(-mv.x, -mv.y), 1.0 - exp(-10.0 * delta))
			st["bot_pos"] = cand_bot

	# 6) Step local shells with real MapData wall/building collisions & bot damage
	_tick_tutorial_shells(host, delta)

	# 7) Advance state if real action completed
	if advance_state(st, moved_dist, aimed_rad, fired, used_ability):
		_on_step_changed(host)

	# 8) Sync visuals, terrain tilt, tracks/recoil, match-identical camera & highlight ring
	_sync_tank_transforms(host, delta, false)
	if is_instance_valid(host.dash_bar):
		host.dash_bar.value = 100.0 if float(st["dash_cd"]) <= 0.0 else clampf((1.0 - float(st["dash_cd"]) / maxf(0.1, dash_cd_max)) * 100.0, 0.0, 100.0)
	if is_instance_valid(host.reload_bar):
		host.reload_bar.value = clampf((1.0 - float(st["fire_cd"]) / maxf(0.1, fire_cd_max)) * 100.0, 0.0, 100.0)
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


static func wants_tutorial_fire(host: Node) -> bool:
	var aim_held: bool = is_instance_valid(host.local_aim) and host.local_aim.is_visible_in_tree() and (
		int(host.local_aim.get("touch_index")) != -1
		or bool(host.local_aim.get("mouse_active"))
		or Vector2(host.local_aim.get("value")).length() > float(host.stick_deadzone)
	)
	if aim_held or Input.is_action_pressed("tank_fire"):
		return true
	if not OS.has_feature("mobile") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		var drv_mouse: bool = is_instance_valid(host.local_drive) and bool(host.local_drive.get("mouse_active"))
		if not drv_mouse and host.get_viewport().gui_get_hovered_control() == null:
			return true
	return false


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
	var key: String = step_target_key(int(st.get("step", STEP_MOVE)))
	hl.pulse_t = float(st.get("pulse_t", 0.0))
	var ctrl: Control = null
	match key:
		"drive":
			ctrl = host.local_drive
		"aim":
			ctrl = host.local_aim
		"dash":
			ctrl = host.dash_button
	if is_instance_valid(ctrl) and ctrl.visible:
		hl.active = true
		hl.target_rect = ctrl.get_global_rect()
	else:
		hl.active = false
	hl.queue_redraw()


static func _apply_terrain_pose(host: Node, v: Dictionary, pos: Vector2, yaw: float, delta: float, snap: bool) -> float:
	var gy: float = _ground_y(host, pos)
	var root: Node3D = v.get("root")
	if is_instance_valid(root):
		root.position = Vector3(pos.x, gy + 0.38, pos.y)
		var target_norm: Vector3 = MapData.get_ground_normal(host.map_data, pos) if (host.map_data is Dictionary and not host.map_data.is_empty()) else Vector3.UP
		var smooth_norm: Vector3 = target_norm if (snap or delta <= 0.0) else Vector3(v.get("ground_normal", Vector3.UP)).lerp(target_norm, minf(1.0, delta * 10.0)).normalized()
		v["ground_normal"] = smooth_norm
		var fwd_flat := Vector3(-sin(yaw), 0.0, -cos(yaw))
		var hull_fwd: Vector3 = (fwd_flat - smooth_norm * fwd_flat.dot(smooth_norm)).normalized()
		var hull_right: Vector3 = hull_fwd.cross(smooth_norm).normalized()
		root.basis = Basis(hull_right, smooth_norm, -hull_fwd)
	return gy


static func _sync_tank_transforms(host: Node, delta: float = 0.0, snap_camera: bool = false) -> void:
	var st: Dictionary = host.tutorial_state
	var p_pos: Vector2 = st["player_pos"]
	var b_pos: Vector2 = st["bot_pos"]
	var p_yaw: float = float(st["player_yaw"])
	var b_yaw: float = float(st.get("bot_yaw", PI))
	var turret_world_yaw: float = float(st["turret_yaw"])
	var bot_hp: int = int(st.get("bot_hp", 100))
	var bot_alive: bool = bot_hp > 0

	var pv: Dictionary = host.tutorial_player_view
	var p_gy: float = _apply_terrain_pose(host, pv, p_pos, p_yaw, delta, snap_camera)
	var p_y: float = p_gy + 0.38
	if is_instance_valid(pv.get("turret")):
		pv["turret"].rotation = Vector3(0.0, wrapf(turret_world_yaw - p_yaw, -PI, PI), 0.0)
	if is_instance_valid(pv.get("barrel")) and delta > 0.0:
		pv["barrel"].position.z = lerpf(pv["barrel"].position.z, 0.0, minf(1.0, delta * 14.0))
	if is_instance_valid(pv.get("health")):
		pv["health"].text = "%d HP" % TankClasses.max_hp(PLAYER_CLASS)
	if is_instance_valid(pv.get("aim_guide")):
		pv["aim_guide"].visible = bool(host.aim_guide_enabled)
	if delta > 0.0:
		host.TankVisuals.animate(pv, delta, p_yaw, true, TankClasses.max_hp(PLAYER_CLASS))

	var bv: Dictionary = host.tutorial_bot_view
	_apply_terrain_pose(host, bv, b_pos, b_yaw, delta, snap_camera)
	if is_instance_valid(bv.get("root")):
		bv["root"].visible = bot_alive
	if is_instance_valid(bv.get("health")):
		bv["health"].text = ("%d HP" % bot_hp) if bot_alive else "RESPAWNING"
		bv["health"].modulate = Color("a2f3bd") if bot_hp > 35 else Color("ff8b79")
	if delta > 0.0:
		host.TankVisuals.animate(bv, delta, b_yaw, bot_alive, bot_hp)

	if is_instance_valid(host.camera):
		var shake_vec := Vector3.ZERO
		if float(host.camera_shake) > 0.001 and delta > 0.0:
			host.camera_shake = maxf(0.0, float(host.camera_shake) - delta * 1.9)
			var s_mag: float = float(host.camera_shake)
			shake_vec = Vector3(randf_range(-s_mag, s_mag), randf_range(-s_mag * 0.5, s_mag * 0.5), randf_range(-s_mag, s_mag))
		var tank_3d := Vector3(p_pos.x, p_y, p_pos.y)
		if not bool(host.camera_anchor_init) or snap_camera or delta <= 0.0:
			host.camera_anchor = tank_3d
			host.camera_anchor_init = true
		else:
			var cam_xz_w: float = 1.0 - exp(-22.0 * delta)
			var cam_y_w: float = 1.0 - exp(-10.0 * delta)
			host.camera_anchor.x = lerpf(host.camera_anchor.x, tank_3d.x, cam_xz_w)
			host.camera_anchor.z = lerpf(host.camera_anchor.z, tank_3d.z, cam_xz_w)
			host.camera_anchor.y = lerpf(host.camera_anchor.y, tank_3d.y, cam_y_w)
		var cam_preset: Dictionary = host.CAMERA_PRESETS[clampi(int(host.camera_preset_index), 0, host.CAMERA_PRESETS.size() - 1)]
		var cam_mode: String = str(cam_preset.get("mode", "turret"))
		host.camera.fov = float(cam_preset.get("fov", 48.0))
		if cam_mode == "turret":
			if snap_camera or delta <= 0.0:
				host.camera_yaw = turret_world_yaw
			elif OS.has_feature("mobile") or int(host.free_look_touch_id) != -1:
				host.camera_yaw = lerp_angle(host.camera_yaw, turret_world_yaw, 1.0 - exp(-12.0 * delta))
			else:
				var diff: float = angle_difference(host.camera_yaw, turret_world_yaw)
				if absf(diff) > float(host.TURRET_CAM_DEADZONE):
					var edge_yaw: float = wrapf(turret_world_yaw - signf(diff) * float(host.TURRET_CAM_DEADZONE), -PI, PI)
					host.camera_yaw = lerp_angle(host.camera_yaw, edge_yaw, 1.0 - exp(-7.5 * delta))
			var forward := Vector3(-sin(host.camera_yaw), 0.0, -cos(host.camera_yaw))
			var back_d: float = float(cam_preset.get("back", 12.2))
			var height_d: float = float(cam_preset.get("height", 7.8))
			var look_d: float = float(cam_preset.get("look_ahead", 5.8))
			host.camera_follow_target = host.camera_anchor + forward * look_d + Vector3(0.0, 0.7, 0.0)
			host.camera.position = host.camera_anchor - forward * back_d + Vector3(0.0, height_d, 0.0) + shake_vec
			host.camera.look_at(host.camera_follow_target)
		elif cam_mode == "top_down":
			host.camera_yaw = 0.0
			var aim_fwd := Vector3(-sin(turret_world_yaw), 0.0, -cos(turret_world_yaw))
			var td_look: float = float(cam_preset.get("look_ahead", 2.5))
			host.camera_look_offset = aim_fwd * td_look if (snap_camera or delta <= 0.0) else host.camera_look_offset.lerp(aim_fwd * td_look, minf(1.0, delta * 7.0))
			host.camera_follow_target = host.camera_anchor + host.camera_look_offset
			host.camera.position = host.camera_follow_target + Vector3(cam_preset.get("offset", Vector3(0.0, 21.0, 4.0))) + shake_vec
			host.camera.look_at(host.camera_follow_target)
		else:
			host.camera_yaw = 0.0
			host.camera_follow_target = host.camera_anchor
			host.camera.position = host.camera_follow_target + Vector3(cam_preset.get("offset", Vector3(0.0, 15.0, 14.0))) + shake_vec
			host.camera.look_at(host.camera_follow_target)
		if delta > 0.0:
			host.ScopeController.update_camera_cutaway(host, delta, host.camera_anchor)


static func _ground_y(host: Node, p: Vector2) -> float:
	var md: Variant = host.get("map_data")
	if md is Dictionary and not md.is_empty():
		return MapData.get_ground_height(md, p)
	return 0.0


static func _spawn_tutorial_shell(host: Node, origin: Vector2, yaw: float) -> void:
	var cdef: Dictionary = TankClasses.get_def(PLAYER_CLASS)
	var dir := Vector2(-sin(yaw), -cos(yaw))
	var start_pos: Vector2 = origin + dir * 1.9
	var node: Node3D = ArenaVisuals.create_shell_view(host.world_root, start_pos, false, PLAYER_CLASS)
	var pv: Dictionary = host.tutorial_player_view
	if is_instance_valid(pv.get("turret")):
		var m_pos: Vector3 = pv["turret"].global_transform * Vector3(0.0, 0.0, -1.90)
		node.position = m_pos
		start_pos = Vector2(m_pos.x, m_pos.z)
	else:
		node.position = Vector3(start_pos.x, _ground_y(host, start_pos) + 0.9, start_pos.y)
	host._spawn_flash(start_pos, Color("ffd859"), 0.9, 0.92)
	host.tutorial_shells.append({
		"node": node,
		"pos": start_pos,
		"dir": dir,
		"speed": float(cdef["shell_speed"]),
		"dmg": int(cdef["shell_dmg"]),
		"life": float(cdef["shell_life"]),
	})


static func _tick_tutorial_shells(host: Node, delta: float) -> void:
	var st: Dictionary = host.tutorial_state
	var b_pos: Vector2 = st["bot_pos"]
	var bot_alive: bool = int(st.get("bot_hp", 0)) > 0
	var bot_hit_r: float = TankClasses.hitbox_radius(BOT_CLASS) + 0.30
	var i: int = host.tutorial_shells.size() - 1
	while i >= 0:
		var sh: Dictionary = host.tutorial_shells[i]
		sh["life"] = float(sh["life"]) - delta
		var pos: Vector2 = sh["pos"] + sh["dir"] * (float(sh.get("speed", 24.0)) * delta)
		sh["pos"] = pos
		var node: Node3D = sh["node"]
		if is_instance_valid(node):
			node.position = Vector3(pos.x, _ground_y(host, pos) + 0.9, pos.y)
		var hit_wall: bool = host.map_data is Dictionary and not host.map_data.is_empty() and MapData.circle_hits_map(host.map_data, pos, 0.25)
		if bot_alive and pos.distance_to(b_pos) <= bot_hit_r:
			st["bot_hits"] = int(st.get("bot_hits", 0)) + 1
			var dmg: int = int(sh.get("dmg", 26))
			var new_hp: int = maxi(0, int(st.get("bot_hp", 100)) - dmg)
			st["bot_hp"] = new_hp
			host._spawn_sparks(pos, Color("ffd859"), 9, 0.92)
			host._spawn_flash(pos, Color("ff9f57"), 1.2, 0.92)
			if new_hp <= 0:
				bot_alive = false
				st["bot_respawn"] = BOT_RESPAWN_TIME
				ArenaVisuals.spawn_explosion_vfx(host, host.world_root, b_pos, _ground_y(host, b_pos) + 0.90)
				host._play_sound("boom", 0.05)
				host._play_sound("kill_confirm", 0.02, -4.0)
				host._add_camera_shake(host.AimAssist.scale_shake(0.24, host.camera_shake_mode))
			else:
				host._play_sound("hit", 0.05)
			if is_instance_valid(node):
				node.queue_free()
			host.tutorial_shells.remove_at(i)
		elif hit_wall:
			host._spawn_sparks(pos, Color("ffd859"), 7, 0.9)
			host._spawn_flash(pos, Color("ff9f57"), 0.85, 0.9)
			host._play_sound("hit", 0.10, -10.0)
			if is_instance_valid(node):
				node.queue_free()
			host.tutorial_shells.remove_at(i)
		elif float(sh["life"]) <= 0.0:
			if is_instance_valid(node):
				node.queue_free()
			host.tutorial_shells.remove_at(i)
		i -= 1
