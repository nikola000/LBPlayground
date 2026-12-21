extends RefCounted
## Client settings persistence (user://settings.cfg) and runtime application.


const SETTINGS_SCHEMA_VERSION: int = 2


static func load_settings(host: Node) -> void:
	if host.is_dedicated or DisplayServer.get_name() == "headless":
		return
	var cfg := ConfigFile.new()
	if cfg.load(host.SETTINGS_PATH) != OK:
		return
	var schema_ver: int = int(cfg.get_value("meta", "version", 1))
	if schema_ver < SETTINGS_SCHEMA_VERSION:
		host.camera_preset_index = 0
		host.aim_guide_enabled = false
	else:
		host.camera_preset_index = clampi(int(cfg.get_value("camera", "preset", 0)), 0, host.CAMERA_PRESETS.size() - 1)
		host.aim_guide_enabled = bool(cfg.get_value("visuals", "aim_guide_enabled", false))
	host.sound_enabled = bool(cfg.get_value("audio", "sound_enabled", true))
	host.camera_shake_enabled = bool(cfg.get_value("visuals", "camera_shake_enabled", true))
	host.time_of_day_idx = clampi(int(cfg.get_value("visuals", "time_of_day", 0)), 0, host.ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)
	host.dev_mode_enabled = bool(cfg.get_value("dev", "dev_mode_enabled", false))
	host.stick_deadzone = clampf(float(cfg.get_value("controls", "stick_deadzone", 0.12)), 0.06, 0.25)
	host.player_name = str(cfg.get_value("player", "name", ""))
	host.preferred_color_idx = clampi(int(cfg.get_value("player", "color_idx", -1)), -1, host.COLORS.size() - 1)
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
	cfg.set_value("visuals", "aim_guide_enabled", host.aim_guide_enabled)
	cfg.set_value("visuals", "camera_shake_enabled", host.camera_shake_enabled)
	cfg.set_value("visuals", "time_of_day", host.time_of_day_idx)
	cfg.set_value("dev", "dev_mode_enabled", host.dev_mode_enabled)
	cfg.set_value("controls", "stick_deadzone", host.stick_deadzone)
	cfg.set_value("player", "name", host.player_name)
	cfg.set_value("player", "color_idx", host.preferred_color_idx)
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
	if is_instance_valid(host.time_of_day_btn):
		host.time_of_day_btn.text = "TIME OF DAY: %s" % host.ArenaVisuals.TIME_OF_DAY_NAMES[clampi(host.time_of_day_idx, 0, host.ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)]
		if not host.connected:
			host.time_of_day_btn.disabled = false
	var local_id: int = host.multiplayer.get_unique_id() if host.connected else 0
	host.ArenaVisuals.apply_time_of_day(host.world_root, host.tank_pool, host.time_of_day_idx, local_id)
	if is_instance_valid(host.sound_toggle_btn):
		host.sound_toggle_btn.text = "SOUND: %s" % ("ON" if host.sound_enabled else "OFF")
	if is_instance_valid(host.aim_guide_btn):
		host.aim_guide_btn.text = "AIM GUIDE: %s" % ("ON" if host.aim_guide_enabled else "OFF")
	if is_instance_valid(host.deadzone_btn):
		host.deadzone_btn.text = "DEADZONE: %s" % deadzone_label(host)
	if is_instance_valid(host.shake_toggle_btn):
		host.shake_toggle_btn.text = "CAMERA SHAKE: %s" % ("ON" if host.camera_shake_enabled else "OFF")
	if is_instance_valid(host.dev_mode_btn):
		host.dev_mode_btn.text = "DEV MODE: %s" % ("ON" if host.dev_mode_enabled else "OFF")
	if is_instance_valid(host.debug_button):
		host.debug_button.visible = host.dev_mode_enabled
		if not host.dev_mode_enabled:
			host.debug_button.button_pressed = false
	if is_instance_valid(host.debug_panel) and not host.dev_mode_enabled:
		host.debug_panel.visible = false
	if is_instance_valid(host.connection_label):
		host.connection_label.visible = host.dev_mode_enabled
	if is_instance_valid(host.name_field) and host.name_field.text.is_empty() and not host.player_name.is_empty():
		host.name_field.text = host.player_name
	host._refresh_color_picker_ui()
	host._refresh_class_picker_ui()


static func deadzone_label(host: Node) -> String:
	for preset in host.DEADZONE_PRESETS:
		if absf(float(preset["value"]) - host.stick_deadzone) < 0.015:
			return str(preset["name"])
	return "%d%%" % int(round(host.stick_deadzone * 100.0))
