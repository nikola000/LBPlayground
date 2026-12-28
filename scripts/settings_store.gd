extends RefCounted
## Client settings persistence (user://settings.cfg) and runtime application.


const SETTINGS_SCHEMA_VERSION: int = 3


static func load_settings(host: Node) -> void:
	if host.is_dedicated or DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	if cfg.load(host.SETTINGS_PATH) != OK:
		return
	var schema_ver: int = int(cfg.get_value("meta", "version", 1))
	if schema_ver < 2:
		host.camera_preset_index = 0
		host.aim_guide_enabled = false
	else:
		host.camera_preset_index = clampi(int(cfg.get_value("camera", "preset", 0)), 0, host.CAMERA_PRESETS.size() - 1)
		host.aim_guide_enabled = bool(cfg.get_value("visuals", "aim_guide_enabled", false))
	host.sound_enabled = bool(cfg.get_value("audio", "sound_enabled", true))
	if schema_ver < 3:
		host.master_volume = 0.50
	else:
		host.master_volume = clampf(float(cfg.get_value("audio", "master_volume", 0.50)), 0.0, 1.0)
	host.music_volume = clampf(float(cfg.get_value("audio", "music_volume", host.MusicManager.DEFAULT_VOLUME)), 0.0, 1.0)
	host.haptic_enabled = bool(cfg.get_value("controls", "haptic_enabled", true))
	host.scope_stick_fire_only = bool(cfg.get_value("controls", "scope_stick_fire_only", true))
	host.separate_fire_button = bool(cfg.get_value("controls", "separate_fire_button", false))
	host.aim_assist_mode = host.AimAssist.clamp_mode(int(cfg.get_value("controls", "aim_assist_mode", host.AimAssist.default_mode())))
	host.minimap_pos_idx = clampi(int(cfg.get_value("hud", "minimap_pos", 0)), 0, 2)
	host.hud_scale = clampf(float(cfg.get_value("hud", "scale", 1.0)), 0.75, 1.30)
	host.hud_opacity = clampf(float(cfg.get_value("hud", "opacity", 0.92)), 0.45, 1.0)
	host.left_handed_hud = bool(cfg.get_value("hud", "left_handed", false))
	var raw_offs: Variant = cfg.get_value("hud", "custom_offsets", {})
	host.hud_custom_offsets = {}
	if raw_offs is Dictionary:
		for ok in raw_offs.keys():
			var ov: Variant = raw_offs[ok]
			if ov is Vector2:
				host.hud_custom_offsets[str(ok)] = Vector2(clampf(ov.x, -600.0, 600.0), clampf(ov.y, -420.0, 420.0))
	var raw_scales: Variant = cfg.get_value("hud", "custom_scales", {})
	host.hud_custom_scales = {}
	if raw_scales is Dictionary:
		for sk in raw_scales.keys():
			host.hud_custom_scales[str(sk)] = clampf(float(raw_scales[sk]), 0.55, 1.65)
	var legacy_shake_on: bool = bool(cfg.get_value("visuals", "camera_shake_enabled", true))
	host.camera_shake_mode = host.AimAssist.clamp_shake_mode(int(cfg.get_value("visuals", "camera_shake_mode", 2 if legacy_shake_on else 0)))
	host.camera_shake_enabled = host.camera_shake_mode > 0
	host.time_of_day_idx = clampi(int(cfg.get_value("visuals", "time_of_day", 0)), 0, host.ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)
	var raw_fps: int = int(cfg.get_value("display", "fps_limit", 60))
	host.fps_limit = 30 if raw_fps <= 30 else 60
	host.graphics_low = bool(cfg.get_value("display", "graphics_low", false))
	host.dev_mode_enabled = bool(cfg.get_value("dev", "dev_mode_enabled", false))
	host.stick_deadzone = clampf(float(cfg.get_value("controls", "stick_deadzone", 0.12)), 0.06, 0.25)
	host.player_name = str(cfg.get_value("player", "name", ""))
	host.session_token = str(cfg.get_value("player", "session_token", ""))
	host.preferred_color_idx = clampi(int(cfg.get_value("player", "color_idx", -1)), -1, host.COLORS.size() - 1)
	host.preferred_skin_idx = host.ProgressionSystem.clamp_skin(int(cfg.get_value("player", "skin_idx", 0)))
	host.preferred_class_idx = host.TankClasses.clamp_class(int(cfg.get_value("player", "class_idx", 0)))
	host.preferred_powerup_freq = host.BubbleSystem.sanitize_freq(str(cfg.get_value("match", "powerup_freq", "normal")))
	host.onboarding_seen = bool(cfg.get_value("meta", "onboarding_seen", false))
	if schema_ver < SETTINGS_SCHEMA_VERSION:
		save_settings(host)


static func save_settings(host: Node) -> void:
	if host.is_dedicated or DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", SETTINGS_SCHEMA_VERSION)
	cfg.set_value("camera", "preset", host.camera_preset_index)
	cfg.set_value("audio", "sound_enabled", host.sound_enabled)
	cfg.set_value("audio", "master_volume", host.master_volume)
	cfg.set_value("audio", "music_volume", host.music_volume)
	cfg.set_value("controls", "haptic_enabled", host.haptic_enabled)
	cfg.set_value("controls", "scope_stick_fire_only", host.scope_stick_fire_only)
	cfg.set_value("controls", "separate_fire_button", host.separate_fire_button)
	cfg.set_value("controls", "aim_assist_mode", host.AimAssist.clamp_mode(host.aim_assist_mode))
	cfg.set_value("hud", "minimap_pos", host.minimap_pos_idx)
	cfg.set_value("hud", "scale", host.hud_scale)
	cfg.set_value("hud", "opacity", host.hud_opacity)
	cfg.set_value("hud", "left_handed", host.left_handed_hud)
	cfg.set_value("hud", "custom_offsets", host.hud_custom_offsets)
	cfg.set_value("hud", "custom_scales", host.hud_custom_scales)
	cfg.set_value("visuals", "aim_guide_enabled", host.aim_guide_enabled)
	cfg.set_value("visuals", "camera_shake_mode", host.AimAssist.clamp_shake_mode(host.camera_shake_mode))
	cfg.set_value("visuals", "camera_shake_enabled", host.camera_shake_mode > 0)
	cfg.set_value("visuals", "time_of_day", host.time_of_day_idx)
	cfg.set_value("display", "fps_limit", 30 if int(host.fps_limit) <= 30 else 60)
	cfg.set_value("display", "graphics_low", bool(host.graphics_low))
	cfg.set_value("dev", "dev_mode_enabled", host.dev_mode_enabled)
	cfg.set_value("controls", "stick_deadzone", host.stick_deadzone)
	cfg.set_value("player", "name", host.player_name)
	cfg.set_value("player", "session_token", host.session_token)
	cfg.set_value("player", "color_idx", host.preferred_color_idx)
	cfg.set_value("player", "skin_idx", host.ProgressionSystem.clamp_skin(host.preferred_skin_idx))
	cfg.set_value("player", "class_idx", host.preferred_class_idx)
	cfg.set_value("match", "powerup_freq", host.preferred_powerup_freq)
	cfg.set_value("meta", "onboarding_seen", host.onboarding_seen)
	cfg.save(host.SETTINGS_PATH)


static func apply_settings(host: Node) -> void:
	var cam_preset: Dictionary = host.CAMERA_PRESETS[host.camera_preset_index]
	if is_instance_valid(host.camera):
		host.camera.fov = float(cam_preset["fov"])
		if not host.connected:
			var menu_offset: Vector3 = Vector3(cam_preset["offset"]) if cam_preset.has("offset") else Vector3(0.0, float(cam_preset["height"]), float(cam_preset["back"]))
			host.camera.position = menu_offset
			host.camera.look_at(Vector3.ZERO)
		elif str(cam_preset.get("mode", "fixed")) == "turret":
			var my_id: int = host.multiplayer.get_unique_id()
			if host.visual_tanks.has(my_id):
				var tank_root: Node3D = host.visual_tanks[my_id]["root"]
				var tank_turret: Node3D = host.visual_tanks[my_id]["turret"]
				host.camera_yaw = wrapf(tank_root.rotation.y + tank_turret.rotation.y, -PI, PI)
				var forward := Vector3(-sin(host.camera_yaw), 0.0, -cos(host.camera_yaw))
				host.camera.position = tank_root.position - forward * float(cam_preset["back"]) + Vector3(0.0, float(cam_preset["height"]), 0.0)
				host.camera.look_at(tank_root.position + forward * float(cam_preset["look_ahead"]) + Vector3(0.0, 0.7, 0.0))
	if is_instance_valid(host.local_drive):
		host.local_drive.call("set_deadzone", host.stick_deadzone)
	if is_instance_valid(host.local_aim):
		host.local_aim.call("set_deadzone", host.stick_deadzone)
	if is_instance_valid(host.camera_mode_btn):
		host.camera_mode_btn.text = "CAMERA: %s" % str(cam_preset["name"])
		host.camera_mode_btn.visible = host.dev_mode_enabled
	if is_instance_valid(host.time_of_day_btn):
		host.time_of_day_btn.text = "TIME OF DAY: %s" % host.ArenaVisuals.TIME_OF_DAY_NAMES[clampi(host.time_of_day_idx, 0, host.ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)]
		if not host.connected:
			host.time_of_day_btn.disabled = false
	var local_id: int = host.multiplayer.get_unique_id() if host.connected else 0
	host.ArenaVisuals.apply_time_of_day(host.world_root, host.tank_pool, host.time_of_day_idx, local_id)
	var clamped_fps: int = 30 if int(host.fps_limit) <= 30 else 60
	host.fps_limit = clamped_fps
	if not host.is_dedicated and DisplayServer.get_name() != "headless":
		Engine.max_fps = clamped_fps
	host.ArenaVisuals.apply_graphics_quality(host.world_root, bool(host.graphics_low))
	host.BattlefieldFx.set_tracks_enabled(host.track_sys, not bool(host.graphics_low))
	if is_instance_valid(host.fps_limit_btn):
		host.fps_limit_btn.text = "FPS LIMIT: %d FPS" % clamped_fps
	if is_instance_valid(host.graphics_quality_btn):
		host.graphics_quality_btn.text = "GRAPHICS: %s" % ("LOW" if bool(host.graphics_low) else "HIGH")
	var vol_lin: float = clampf(float(host.master_volume), 0.0, 1.0)
	var mus_lin: float = clampf(float(host.music_volume), 0.0, 1.0)
	if not host.is_dedicated and DisplayServer.get_name() != "headless":
		AudioServer.set_bus_mute(0, not host.sound_enabled or vol_lin <= 0.001)
		AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, vol_lin)))
		host.MusicManager.apply_volume(mus_lin, host.sound_enabled)
	if is_instance_valid(host.sound_toggle_btn):
		host.sound_toggle_btn.text = "SOUND: %s" % ("ON" if host.sound_enabled else "OFF")
	if is_instance_valid(host.volume_slider):
		host.volume_slider.set_value_no_signal(round(vol_lin * 100.0))
	if is_instance_valid(host.volume_value_label):
		host.volume_value_label.text = "VOL: %d%%" % int(round(vol_lin * 100.0))
	if is_instance_valid(host.music_volume_slider):
		host.music_volume_slider.set_value_no_signal(round(mus_lin * 100.0))
	if is_instance_valid(host.music_volume_label):
		host.music_volume_label.text = "MUSIC: %d%%" % int(round(mus_lin * 100.0))
	if is_instance_valid(host.haptic_toggle_btn):
		host.haptic_toggle_btn.text = "VIBRATION: %s" % ("ON" if host.haptic_enabled else "OFF")
	apply_hud_layout(host)
	if is_instance_valid(host.aim_guide_btn):
		host.aim_guide_btn.text = "AIM GUIDE: %s" % ("ON" if host.aim_guide_enabled else "OFF")
	if is_instance_valid(host.deadzone_btn):
		host.deadzone_btn.text = "DEADZONE: %s" % deadzone_label(host)
		host.deadzone_btn.visible = host.dev_mode_enabled
	if is_instance_valid(host.scope_stick_mode_btn):
		host.scope_stick_mode_btn.text = "SCOPE STICK: %s" % ("FIRE ONLY" if host.scope_stick_fire_only else "AIM + FIRE")
	if is_instance_valid(host.fire_control_mode_btn):
		host.fire_control_mode_btn.text = "FIRE: %s" % ("SEPARATE BUTTON" if host.separate_fire_button else "AIM STICK")
	if is_instance_valid(host.aim_assist_btn):
		host.aim_assist_btn.text = "AIM ASSIST: %s" % host.AimAssist.mode_label(host.aim_assist_mode)
	if is_instance_valid(host.shake_toggle_btn):
		host.shake_toggle_btn.text = "SCREEN SHAKE: %s" % host.AimAssist.shake_label(host.camera_shake_mode)
	if is_instance_valid(host.dev_mode_btn):
		host.dev_mode_btn.text = "DEV MODE: UNLOCKED (TAP TO LOCK)" if host.dev_mode_enabled else "DEV MODE: LOCKED"
	if not host.dev_mode_enabled:
		if not host.TankClasses.is_core_class(host.preferred_class_idx):
			host.preferred_class_idx = host.TankClasses.CLASS_MEDIUM
		if not host.connected and not host.ModeSystem.is_core_mode(host.preferred_mode):
			host.preferred_mode = "ffa"
			host.mode_picker_preview_id = "ffa"
	if is_instance_valid(host.debug_button):
		host.debug_button.visible = host.dev_mode_enabled
		if not host.dev_mode_enabled:
			host.debug_button.button_pressed = false
	if is_instance_valid(host.debug_panel) and not host.dev_mode_enabled:
		host.debug_panel.visible = false
	if is_instance_valid(host.connection_label):
		host.connection_label.visible = true
	if is_instance_valid(host.name_field) and host.name_field.text.is_empty() and not host.player_name.is_empty():
		host.name_field.text = host.player_name
	host._refresh_color_picker_ui()
	host._refresh_class_picker_ui()
	host._refresh_respawn_class_ui()
	host._refresh_menu_mode_ui()


static func deadzone_label(host: Node) -> String:
	for preset in host.DEADZONE_PRESETS:
		if absf(float(preset["value"]) - host.stick_deadzone) < 0.015:
			return str(preset["name"])
	return "%d%%" % int(round(host.stick_deadzone * 100.0))


static func minimap_pos_label(idx: int) -> String:
	match clampi(idx, 0, 2):
		0:
			return "TOP-LEFT"
		1:
			return "TOP-RIGHT"
		_:
			return "BOTTOM"


static func apply_hud_layout(host: Node) -> void:
	var sc: float = clampf(float(host.hud_scale), 0.75, 1.30)
	var op: float = clampf(float(host.hud_opacity), 0.45, 1.0)
	var lh: bool = bool(host.left_handed_hud)
	var mp: int = clampi(int(host.minimap_pos_idx), 0, 2)

	if is_instance_valid(host.minimap_pos_btn):
		host.minimap_pos_btn.text = "MINIMAP: %s" % minimap_pos_label(mp)
	if is_instance_valid(host.hud_hand_btn):
		host.hud_hand_btn.text = "LAYOUT: %s" % ("LEFT-HAND" if lh else "RIGHT-HAND")
	if is_instance_valid(host.hud_scale_slider):
		host.hud_scale_slider.set_value_no_signal(round(sc * 100.0))
	if is_instance_valid(host.hud_scale_label):
		host.hud_scale_label.text = "HUD SIZE: %d%%" % int(round(sc * 100.0))
	if is_instance_valid(host.hud_opacity_slider):
		host.hud_opacity_slider.set_value_no_signal(round(op * 100.0))
	if is_instance_valid(host.hud_opacity_label):
		host.hud_opacity_label.text = "OPACITY: %d%%" % int(round(op * 100.0))

	var allow_mm: bool = host._is_minimap_allowed() if host.has_method("_is_minimap_allowed") else true
	var custom_offs: Dictionary = host.hud_custom_offsets if host.get("hud_custom_offsets") is Dictionary else {}
	var custom_scales: Dictionary = host.hud_custom_scales if host.get("hud_custom_scales") is Dictionary else {}
	var mm_off: Vector2 = Vector2(custom_offs.get("minimap", Vector2.ZERO))
	var chat_off: Vector2 = Vector2(custom_offs.get("chat", Vector2.ZERO))
	var dash_off: Vector2 = Vector2(custom_offs.get("dash", Vector2.ZERO))
	var scope_off: Vector2 = Vector2(custom_offs.get("scope", Vector2.ZERO))
	var fire_off: Vector2 = Vector2(custom_offs.get("fire", Vector2.ZERO))
	var mm_sc: float = clampf(float(custom_scales.get("minimap", 1.0)), 0.55, 1.65)
	var chat_sc: float = clampf(float(custom_scales.get("chat", 1.0)), 0.55, 1.65)
	var dash_sc: float = clampf(float(custom_scales.get("dash", 1.0)), 0.55, 1.65)
	var scope_sc: float = clampf(float(custom_scales.get("scope", 1.0)), 0.55, 1.65)
	var fire_sc: float = clampf(float(custom_scales.get("fire", 1.0)), 0.55, 1.65)
	var mm_sz: float = round(148.0 * sc * mm_sc)
	var chat_sz: float = round(56.0 * sc * chat_sc)
	if is_instance_valid(host.minimap):
		host.minimap.visible = allow_mm
		host.minimap.modulate.a = op
		if mp == 0:
			var mm_top: float = 148.0
			if is_instance_valid(host.hud_safe):
				var top_panel: Control = host.hud_safe.get_node_or_null("TopHudPanel") as Control
				if top_panel != null and top_panel.visible:
					var top_h: float = maxf(top_panel.size.y, top_panel.get_combined_minimum_size().y)
					mm_top = top_panel.position.y + top_h + 8.0
			host.minimap.anchor_left = 0.0
			host.minimap.anchor_right = 0.0
			host.minimap.anchor_top = 0.0
			host.minimap.anchor_bottom = 0.0
			host.minimap.offset_left = 20.0 + mm_off.x
			host.minimap.offset_right = 20.0 + mm_sz + mm_off.x
			host.minimap.offset_top = mm_top + mm_off.y
			host.minimap.offset_bottom = mm_top + mm_sz + mm_off.y
		elif mp == 1:
			var mm_right_top: float = maxf(86.0, 20.0 + chat_sz + 10.0)
			host.minimap.anchor_left = 1.0
			host.minimap.anchor_right = 1.0
			host.minimap.anchor_top = 0.0
			host.minimap.anchor_bottom = 0.0
			host.minimap.offset_left = -20.0 - mm_sz + mm_off.x
			host.minimap.offset_right = -20.0 + mm_off.x
			host.minimap.offset_top = mm_right_top + mm_off.y
			host.minimap.offset_bottom = mm_right_top + mm_sz + mm_off.y
		else:
			host.minimap.anchor_left = 0.5
			host.minimap.anchor_right = 0.5
			host.minimap.anchor_top = 1.0
			host.minimap.anchor_bottom = 1.0
			host.minimap.offset_left = -mm_sz * 0.5 + mm_off.x
			host.minimap.offset_right = mm_sz * 0.5 + mm_off.x
			host.minimap.offset_top = -14.0 - mm_sz + mm_off.y
			host.minimap.offset_bottom = -14.0 + mm_off.y
		if host.minimap.has_method("_rebuild_cache"):
			host.minimap.call("_rebuild_cache")
		host.minimap.queue_redraw()

	if is_instance_valid(host.local_drive) and is_instance_valid(host.local_aim):
		var scoped: bool = bool(host.get("scope_active"))
		var fire_only_aim: bool = scoped and bool(host.get("scope_stick_fire_only"))
		var drive_off: Vector2 = Vector2(custom_offs.get("drive", Vector2.ZERO))
		var aim_off: Vector2 = Vector2(custom_offs.get("aim", Vector2.ZERO))
		var drive_sc: float = clampf(float(custom_scales.get("drive", 1.0)), 0.55, 1.65)
		var aim_sc: float = clampf(float(custom_scales.get("aim", 1.0)), 0.55, 1.65)
		# Keep joystick / FIRE visual radius proportional to user HUD + per-stick scale.
		var drive_rad: float = round(82.0 * clampf(sc, 0.85, 1.18) * clampf(drive_sc, 0.72, 1.35))
		var aim_rad: float = round(76.0 * clampf(sc, 0.85, 1.18) * clampf(aim_sc, 0.72, 1.35))
		host.local_drive.set("stick_radius", drive_rad)
		host.local_aim.set("stick_radius", aim_rad)
		host.local_drive.set("compact_zone", scoped)
		host.local_aim.set("compact_zone", scoped)
		if host.local_drive.has_method("set_fire_only_mode"):
			host.local_drive.call("set_fire_only_mode", false)
		if host.local_aim.has_method("set_fire_only_mode"):
			host.local_aim.call("set_fire_only_mode", fire_only_aim)
		host.local_drive.modulate.a = op
		host.local_aim.modulate.a = op

		# Drive floating trigger zone: 32% x 48% normal, 25% x 40% (24px inset) in Scope; resizable via EDIT HUD (drive_sc).
		var drv_w: float = clampf(0.25 * sc * drive_sc, 0.16, 0.36) if scoped else clampf(0.32 * sc * drive_sc, 0.19, 0.44)
		var drv_h: float = clampf(0.40 * sc * drive_sc, 0.25, 0.56) if scoped else clampf(0.48 * sc * drive_sc, 0.28, 0.62)
		var drv_top: float = 1.0 - drv_h
		var drv_edge_x: float = 24.0 if scoped else 8.0
		var drv_edge_y: float = 24.0 if scoped else 8.0
		if lh:
			host.local_drive.set("align_right", true)
			host.local_drive.anchor_left = 1.0 - drv_w
			host.local_drive.anchor_right = 1.0
			host.local_drive.anchor_top = drv_top
			host.local_drive.anchor_bottom = 1.0
			host.local_drive.offset_left = -drv_edge_x + drive_off.x
			host.local_drive.offset_right = -drv_edge_x + drive_off.x
			host.local_drive.offset_top = -drv_edge_y + drive_off.y
			host.local_drive.offset_bottom = -drv_edge_y + drive_off.y
		else:
			host.local_drive.set("align_right", false)
			host.local_drive.anchor_left = 0.0
			host.local_drive.anchor_right = drv_w
			host.local_drive.anchor_top = drv_top
			host.local_drive.anchor_bottom = 1.0
			host.local_drive.offset_left = drv_edge_x + drive_off.x
			host.local_drive.offset_right = drv_edge_x + drive_off.x
			host.local_drive.offset_top = -drv_edge_y + drive_off.y
			host.local_drive.offset_bottom = -drv_edge_y + drive_off.y

		# Aim / FIRE floating trigger zone (resizable via EDIT HUD aim_sc):
		# - Scope FIRE ONLY: compact fixed FIRE button (~192x192px) placed at natural thumb position so ~80% of screen is open for touch-drag aiming.
		# - Scope AIM+FIRE: compact 19% x 32% (24px inset).
		# - Normal (AIM+FIRE or AIM-only): tightened 22% x 36% (resizable 55%..165% in EDIT HUD).
		if fire_only_aim:
			var fire_box: float = maxf(140.0, round(192.0 * clampf(sc, 0.85, 1.18) * aim_sc))
			var f_pad_x: float = 54.0
			var f_pad_y: float = 44.0
			if lh:
				host.local_aim.set("align_right", false)
				host.local_aim.anchor_left = 0.0
				host.local_aim.anchor_right = 0.0
				host.local_aim.anchor_top = 1.0
				host.local_aim.anchor_bottom = 1.0
				host.local_aim.offset_left = f_pad_x + aim_off.x
				host.local_aim.offset_right = f_pad_x + fire_box + aim_off.x
				host.local_aim.offset_top = -f_pad_y - fire_box + aim_off.y
				host.local_aim.offset_bottom = -f_pad_y + aim_off.y
			else:
				host.local_aim.set("align_right", true)
				host.local_aim.anchor_left = 1.0
				host.local_aim.anchor_right = 1.0
				host.local_aim.anchor_top = 1.0
				host.local_aim.anchor_bottom = 1.0
				host.local_aim.offset_left = -f_pad_x - fire_box + aim_off.x
				host.local_aim.offset_right = -f_pad_x + aim_off.x
				host.local_aim.offset_top = -f_pad_y - fire_box + aim_off.y
				host.local_aim.offset_bottom = -f_pad_y + aim_off.y
		else:
			var aim_w: float = clampf(0.19 * sc * aim_sc, 0.13, 0.34) if scoped else clampf(0.22 * sc * aim_sc, 0.14, 0.38)
			var aim_h: float = clampf(0.32 * sc * aim_sc, 0.22, 0.54) if scoped else clampf(0.36 * sc * aim_sc, 0.24, 0.58)
			var aim_top: float = 1.0 - aim_h
			var aim_edge_x: float = 24.0 if scoped else 8.0
			var aim_edge_y: float = 24.0 if scoped else 8.0
			if lh:
				host.local_aim.set("align_right", false)
				host.local_aim.anchor_left = 0.0
				host.local_aim.anchor_right = aim_w
				host.local_aim.anchor_top = aim_top
				host.local_aim.anchor_bottom = 1.0
				host.local_aim.offset_left = aim_edge_x + aim_off.x
				host.local_aim.offset_right = aim_edge_x + aim_off.x
				host.local_aim.offset_top = -aim_edge_y + aim_off.y
				host.local_aim.offset_bottom = -aim_edge_y + aim_off.y
			else:
				host.local_aim.set("align_right", true)
				host.local_aim.anchor_left = 1.0 - aim_w
				host.local_aim.anchor_right = 1.0
				host.local_aim.anchor_top = aim_top
				host.local_aim.anchor_bottom = 1.0
				host.local_aim.offset_left = -aim_edge_x + aim_off.x
				host.local_aim.offset_right = -aim_edge_x + aim_off.x
				host.local_aim.offset_top = -aim_edge_y + aim_off.y
				host.local_aim.offset_bottom = -aim_edge_y + aim_off.y
		if host.local_drive.has_method("_on_resized"):
			host.local_drive.call("_on_resized")
		if host.local_aim.has_method("_on_resized"):
			host.local_aim.call("_on_resized")
		host.local_drive.queue_redraw()
		host.local_aim.queue_redraw()

	var dash_sz: float = round(86.0 * sc * dash_sc)
	var scope_sz: float = round(74.0 * sc * scope_sc)
	var fire_sz: float = round(92.0 * sc * fire_sc)
	if is_instance_valid(host.fire_button):
		var scoped_now: bool = bool(host.get("scope_active"))
		var fire_only_now: bool = scoped_now and bool(host.get("scope_stick_fire_only"))
		var show_fire_btn: bool = bool(host.get("separate_fire_button")) and host._is_touch_ui() and not fire_only_now
		host.fire_button.visible = show_fire_btn
		if not show_fire_btn and host.fire_button.has_method("reset"):
			host.fire_button.call("reset")
		host.fire_button.modulate.a = op
		host.fire_button.anchor_left = 0.0 if lh else 1.0
		host.fire_button.anchor_right = 0.0 if lh else 1.0
		host.fire_button.anchor_top = 1.0
		host.fire_button.anchor_bottom = 1.0
		host.fire_button.offset_left = (212.0 if lh else (-212.0 - fire_sz)) + fire_off.x
		host.fire_button.offset_right = ((212.0 + fire_sz) if lh else -212.0) + fire_off.x
		host.fire_button.offset_top = -216.0 - fire_sz + fire_off.y
		host.fire_button.offset_bottom = -216.0 + fire_off.y
		host.fire_button.queue_redraw()
	if is_instance_valid(host.chat_button):
		var chat_right: float = -88.0
		host.chat_button.modulate.a = op
		host.chat_button.anchor_left = 1.0
		host.chat_button.anchor_right = 1.0
		host.chat_button.anchor_top = 0.0
		host.chat_button.anchor_bottom = 0.0
		host.chat_button.offset_left = chat_right - chat_sz + chat_off.x
		host.chat_button.offset_right = chat_right + chat_off.x
		host.chat_button.offset_top = 20.0 + chat_off.y
		host.chat_button.offset_bottom = 20.0 + chat_sz + chat_off.y
	if is_instance_valid(host.quick_chat_bar):
		host.quick_chat_bar.anchor_left = 0.5
		host.quick_chat_bar.anchor_right = 0.5
		host.quick_chat_bar.anchor_top = 0.0
		host.quick_chat_bar.anchor_bottom = 0.0
		host.quick_chat_bar.offset_left = -290.0
		host.quick_chat_bar.offset_right = 290.0
		host.quick_chat_bar.offset_top = 148.0
		host.quick_chat_bar.offset_bottom = 204.0
	if is_instance_valid(host.dash_button):
		host.dash_button.modulate.a = op
		host.dash_button.anchor_left = 0.0 if lh else 1.0
		host.dash_button.anchor_right = 0.0 if lh else 1.0
		host.dash_button.anchor_top = 1.0
		host.dash_button.anchor_bottom = 1.0
		host.dash_button.offset_left = (24.0 if lh else (-24.0 - dash_sz)) + dash_off.x
		host.dash_button.offset_right = ((24.0 + dash_sz) if lh else -24.0) + dash_off.x
		host.dash_button.offset_top = -356.0 - dash_sz + dash_off.y
		host.dash_button.offset_bottom = -356.0 + dash_off.y
	if is_instance_valid(host.scope_button):
		var scope_inset: float = 24.0 + (dash_sz - scope_sz) * 0.5
		host.scope_button.modulate.a = op
		host.scope_button.anchor_left = 0.0 if lh else 1.0
		host.scope_button.anchor_right = 0.0 if lh else 1.0
		host.scope_button.anchor_top = 1.0
		host.scope_button.anchor_bottom = 1.0
		host.scope_button.offset_left = (scope_inset if lh else (-scope_inset - scope_sz)) + scope_off.x
		host.scope_button.offset_right = ((scope_inset + scope_sz) if lh else -scope_inset) + scope_off.x
		host.scope_button.offset_top = -356.0 - dash_sz - 12.0 - scope_sz + scope_off.y
		host.scope_button.offset_bottom = -356.0 - dash_sz - 12.0 + scope_off.y
		var scope_ico: Control = host.scope_button.get_meta("icon_overlay", null) as Control
		if is_instance_valid(scope_ico):
			scope_ico.queue_redraw()
