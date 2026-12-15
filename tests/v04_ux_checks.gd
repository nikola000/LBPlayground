extends SceneTree

var failures: Array[String] = []
var game: Node

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _initialize() -> void:
	if FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	call_deferred("run_checks")

func run_checks() -> void:
	await process_frame
	game.hud.show()
	game.connected = true

	# 1. Default bird's-eye camera preset and cycling
	check(game.camera_preset_index == 0, "default camera preset should be TOP-DOWN")
	check(absf(game.camera.fov - 58.0) < 0.01, "TOP-DOWN fov mismatch")
	check(game.camera_mode_btn.text == "CAMERA: TOP-DOWN", "camera button label mismatch")
	game._cycle_camera_preset()
	check(game.camera_preset_index == 1 and game.camera_mode_btn.text == "CAMERA: TACTICAL", "TACTICAL preset cycle failed")
	game._cycle_camera_preset()
	check(game.camera_preset_index == 2 and game.camera_mode_btn.text == "CAMERA: ANGLED", "ANGLED preset cycle failed")
	game._cycle_camera_preset()
	check(game.camera_preset_index == 0 and game.camera_mode_btn.text == "CAMERA: TOP-DOWN", "TOP-DOWN wrap failed")

	# 2. Safe-area container
	check(is_instance_valid(game.hud_safe), "hud_safe missing")
	check(game.hud_safe.mouse_filter == Control.MOUSE_FILTER_IGNORE, "hud_safe should ignore mouse")
	game._update_safe_area()

	# 3. Shield ring and aim sightline visibility (no root.visible blinking)
	var my_id: int = game.multiplayer.get_unique_id()
	var enemy_id: int = my_id + 10
	game._create_tank(my_id, 0, Vector2(-5.0, 0.0))
	game._create_tank(enemy_id, 1, Vector2(5.0, 0.0))
	game.targets[my_id] = [Vector2(-5.0, 0.0), 0.0, 0.0, 100, 0, 0, 0, 0.0, 1.5, 1, 0.0, 0.0]
	game.targets[enemy_id] = [Vector2(5.0, 0.0), 0.0, 0.0, 100, 0, 0, 1, 0.0, 0.0, 1, 0.0, 0.0]
	game._process(0.05)
	var my_view: Dictionary = game.visual_tanks[my_id]
	var enemy_view: Dictionary = game.visual_tanks[enemy_id]
	check(my_view["root"].visible and my_view["shield"].visible, "local alive shielded tank should show root and shield ring")
	check(my_view["aim_guide"].visible, "local alive tank should show aim guide when enabled")
	check(enemy_view["root"].visible and not enemy_view["shield"].visible, "unshielded enemy should hide shield ring")
	check(not enemy_view["aim_guide"].visible, "remote enemy should never show local aim guide")
	check(game.camera.position.distance_to(my_view["root"].position + Vector3(0.0, 32.0, 2.2)) < 0.01, "camera did not follow with TOP-DOWN offset")

	# Shield expires -> ring hides, tank stays visible
	game.targets[my_id][8] = 0.0
	game._process(0.05)
	check(my_view["root"].visible and not my_view["shield"].visible, "expired shield should hide ring while keeping tank visible")

	# Toggle aim guide off
	game._toggle_aim_guide()
	game._process(0.05)
	check(not game.aim_guide_enabled and not my_view["aim_guide"].visible, "aim guide toggle off failed")
	game._toggle_aim_guide()
	game._process(0.05)
	check(game.aim_guide_enabled and my_view["aim_guide"].visible, "aim guide toggle on failed")

	# Dead tank hides root, shield and aim guide
	game.targets[my_id][3] = 0
	game.targets[my_id][8] = 1.5
	game._process(0.05)
	check(not my_view["root"].visible and not my_view["shield"].visible and not my_view["aim_guide"].visible, "dead tank should hide root, shield and aim guide")

	# 4. Settings overlay clears active sticks and updates deadzone/sound
	var aim_touch := InputEventScreenTouch.new()
	aim_touch.index = 1
	aim_touch.position = game.local_aim.get_global_rect().get_center() + Vector2(60, 0)
	aim_touch.pressed = true
	game.local_aim._input(aim_touch)
	check(game._wants_fire(), "aim touch should activate fire before opening settings")
	game.settings_button.button_pressed = true
	check(game.settings_panel.visible and not game._wants_fire() and game.local_aim.touch_index == -1, "opening settings should show panel and clear active sticks")
	game.settings_button.button_pressed = false
	check(not game.settings_panel.visible, "closing settings should hide panel")

	# Deadzone propagation (0.12 -> 0.20 -> 0.08)
	game._cycle_deadzone()
	check(absf(game.stick_deadzone - 0.20) < 0.001, "deadzone should cycle to 0.20")
	check(absf(float(game.local_drive.get("deadzone")) - 0.20) < 0.001, "drive stick deadzone not synced")
	check(game._directional_drive_intent(Vector2(0.16, 0.0), 0.0) == Vector2.ZERO, "0.16 stick should be inside 0.20 deadzone")
	game._cycle_deadzone()
	check(absf(game.stick_deadzone - 0.08) < 0.001, "deadzone should cycle to 0.08")
	check(game._directional_drive_intent(Vector2(0.16, 0.0), 0.0) != Vector2.ZERO, "0.16 stick should be active outside 0.08 deadzone")

	# Sound toggle
	game._toggle_sound()
	check(not game.sound_enabled and game.sound_toggle_btn.text == "SOUND: OFF", "sound toggle off failed")
	game._play_sound("shoot")
	game._toggle_sound()
	check(game.sound_enabled and game.sound_toggle_btn.text == "SOUND: ON", "sound toggle on failed")

	# Clean up test settings file
	if FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))

	print("V04_UX_TEST failures=", failures)
	quit(0 if failures.is_empty() else 1)
