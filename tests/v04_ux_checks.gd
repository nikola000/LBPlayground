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

	# 1. Default OVER-TURRET camera preset and 4-mode cycling
	check(game.camera_preset_index == 0 and game._is_turret_camera(), "default camera preset should be OVER-TURRET")
	check(absf(game.camera.fov - 64.0) < 0.01, "OVER-TURRET fov mismatch")
	check(game.camera_mode_btn.text == "CAMERA: OVER-TURRET", "camera button label mismatch")
	game._cycle_camera_preset()
	check(game.camera_preset_index == 1 and game.camera_mode_btn.text == "CAMERA: TOP-DOWN" and not game._is_turret_camera(), "TOP-DOWN preset cycle failed")
	game._cycle_camera_preset()
	check(game.camera_preset_index == 2 and game.camera_mode_btn.text == "CAMERA: TACTICAL", "TACTICAL preset cycle failed")
	game._cycle_camera_preset()
	check(game.camera_preset_index == 3 and game.camera_mode_btn.text == "CAMERA: ANGLED", "ANGLED preset cycle failed")
	game._cycle_camera_preset()
	check(game.camera_preset_index == 0 and game.camera_mode_btn.text == "CAMERA: OVER-TURRET", "OVER-TURRET wrap failed")

	# Camera-relative stick rotation math for OVER-TURRET
	var up_north: Vector2 = game._camera_relative_stick(Vector2(0.0, -1.0), 0.0)
	var up_east: Vector2 = game._camera_relative_stick(Vector2(0.0, -1.0), -PI * 0.5)
	var up_south: Vector2 = game._camera_relative_stick(Vector2(0.0, -1.0), PI)
	check(up_north.distance_to(Vector2(0.0, -1.0)) < 0.01, "camera-relative north failed")
	check(up_east.distance_to(Vector2(1.0, 0.0)) < 0.01, "camera-relative east failed")
	check(up_south.distance_to(Vector2(0.0, 1.0)) < 0.01, "camera-relative south failed")

	# 2. Safe-area container, clickable expandable minimap, and DEV MODE default OFF
	check(is_instance_valid(game.hud_safe), "hud_safe missing")
	check(game.hud_safe.mouse_filter == Control.MOUSE_FILTER_IGNORE, "hud_safe should ignore mouse")
	check(is_instance_valid(game.minimap) and is_instance_valid(game.minimap_overlay), "minimap/overlay missing")
	check(not game.minimap_overlay.visible, "expanded minimap should start closed")
	game._toggle_minimap_expanded()
	check(game.minimap_overlay.visible, "minimap toggle should open expanded map")
	game._toggle_minimap_expanded(false)
	check(not game.minimap_overlay.visible, "minimap toggle(false) should close expanded map")
	check(not game.dev_mode_enabled and not game.debug_button.visible and not game.debug_panel.visible, "dev mode should default OFF and hide debug controls")
	game._toggle_dev_mode()
	check(game.dev_mode_enabled and game.debug_button.visible and game.debug_panel.visible, "enabling dev mode should show debug button and panel")
	game._toggle_dev_mode()
	check(not game.dev_mode_enabled and not game.debug_button.visible and not game.debug_panel.visible, "disabling dev mode should hide debug button and panel")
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
	check(not game.aim_guide_enabled and not my_view["aim_guide"].visible, "aim guide should default to OFF")
	check(enemy_view["root"].visible and not enemy_view["shield"].visible, "unshielded enemy should hide shield ring")
	check(not enemy_view["aim_guide"].visible, "remote enemy should never show local aim guide")
	# OVER-TURRET (default) positions behind and above the turret (facing South -> camera is North of tank)
	game.targets[my_id][2] = PI
	for _i in range(25):
		game._process(0.05)
	check(game._is_turret_camera(), "should be in OVER-TURRET mode")
	check(game.camera.position.z < my_view["root"].position.z - 8.0 and game.camera.position.y > my_view["root"].position.y + 7.5, "OVER-TURRET did not sit behind and above south-facing turret")

	# TOP-DOWN look-ahead shifts symmetrically toward aim direction (North vs South)
	game._cycle_camera_preset()
	game.targets[my_id][2] = 0.0
	for _i in range(25):
		game._process(0.05)
	check(game.camera_look_offset.z < -2.5, "TOP-DOWN north look-ahead did not shift north")
	game.targets[my_id][2] = PI
	for _i in range(30):
		game._process(0.05)
	check(game.camera_look_offset.z > 2.5, "TOP-DOWN south look-ahead did not shift south")
	# Restore OVER-TURRET for remaining checks
	game._cycle_camera_preset()
	game._cycle_camera_preset()
	game._cycle_camera_preset()

	# OVER-TURRET smooth continuous turret turn (does not stall on 15 Hz server snapshot)
	game.targets[my_id][2] = 0.0
	game.local_aim_active = false
	for _i in range(25):
		game._process(0.05)
	var start_yaw: float = float(game.turret_world_yaws[my_id])
	game.local_aim.set("value", Vector2(1.0, 0.0))
	var prev_yaw: float = start_yaw
	var monotonic_ok: bool = true
	for _i in range(10):
		game._process(0.016)
		var cur_yaw: float = float(game.turret_world_yaws[my_id])
		var step: float = angle_difference(prev_yaw, cur_yaw)
		if step >= -0.005:
			monotonic_ok = false
		prev_yaw = cur_yaw
	check(monotonic_ok, "OVER-TURRET turret turn should advance smoothly every frame without waiting for server snapshot")
	# PC mouse motion activates cursor-following aim smoothly
	game.local_aim.set("value", Vector2.ZERO)
	var motion := InputEventMouseMotion.new()
	motion.relative = Vector2(40.0, 0.0)
	game._input(motion)
	check(game.mouse_aim_used, "PC mouse motion should enable cursor aiming")
	game._process(0.016)
	# Hull rotation should not drag world turret yaw while aiming
	game.targets[my_id][1] = 1.2
	game.mouse_aim_used = false
	var locked_world: float = float(game.turret_world_yaws[my_id])
	game._process(0.016)
	var after_hull: float = wrapf(my_view["root"].rotation.y + my_view["turret"].rotation.y, -PI, PI)
	check(absf(angle_difference(locked_world, after_hull)) < 0.05, "hull turn should not jerk world turret orientation")
	game.targets[my_id][1] = 0.0
	game.local_aim_active = false

	# Shield expires -> ring hides, tank stays visible
	game.targets[my_id][8] = 0.0
	game._process(0.05)
	check(my_view["root"].visible and not my_view["shield"].visible, "expired shield should hide ring while keeping tank visible")

	# Toggle aim guide on then off
	game._toggle_aim_guide()
	game._process(0.05)
	check(game.aim_guide_enabled and my_view["aim_guide"].visible, "aim guide toggle on failed")
	game._toggle_aim_guide()
	game._process(0.05)
	check(not game.aim_guide_enabled and not my_view["aim_guide"].visible, "aim guide toggle off failed")

	# Dead tank hides root, shield and aim guide
	game.targets[my_id][3] = 0
	game.targets[my_id][8] = 1.5
	game._process(0.05)
	check(not my_view["root"].visible and not my_view["shield"].visible and not my_view["aim_guide"].visible, "dead tank should hide root, shield and aim guide")

	# 4. Desktop hides touch sticks; settings overlay clears active sticks and updates deadzone/sound
	if not game._is_touch_ui():
		check(not game.local_drive.visible and not game.local_aim.visible, "desktop PC should hide virtual move/aim sticks")
	game.local_aim.visible = true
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
	game.local_aim.visible = game._is_touch_ui()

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

	# Touch screen drag outside sticks aims turret + camera without firing (like moving PC mouse without LMB)
	game.targets[my_id][3] = 100
	game.local_turret_yaw = 0.0
	game.local_turret_initialized = true
	game.local_aim_active = false
	var look_down := InputEventScreenTouch.new()
	look_down.index = 7
	look_down.position = Vector2(500.0, 260.0)
	look_down.pressed = true
	game._unhandled_input(look_down)
	var look_drag := InputEventScreenDrag.new()
	look_drag.index = 7
	look_drag.relative = Vector2(80.0, 0.0)
	game._unhandled_input(look_drag)
	check(game.free_look_touch_id == 7 and absf(game.local_turret_yaw) > 0.2 and game.local_aim_active and not game._wants_fire(), "touch screen drag should aim turret/camera without firing")
	game._clear_controls()
	check(game.free_look_touch_id == -1 and absf(game.free_look_offset) < 0.001, "clear_controls should reset drag/free-look state")

	# Tab scoreboard overlay (hold TAB / toggle + DMG / TAKEN / HEALED / MS columns + reload/combat/minimap pings + end screen)
	game.current_result = {
		"proto": game.PROTOCOL_VERSION,
		"serial": 50,
		"round": 1,
		"active": true,
		"finished": false,
		"winner": 0,
		"time": 240.0,
		"votes": 0,
		"p": {
			my_id: [Vector2(-5.0, 0.0), 0.0, 0.0, 66, 2, 1, 0, 0.0, 0.0, 1, 0.0, 0.0, "", 0.0, "Bogdan", false, 234, 134, 35, 28],
			enemy_id: [Vector2(5.0, 0.0), 0.0, 0.0, 0, 1, 2, 1, 1.5, 0.0, 1, 0.0, 0.0, "", 0.0, "Rival", false, 134, 234, 15, 92]
		},
		"s": [],
		"b": []
	}
	game._update_hud()
	check(game.scoreboard_rows.size() == game.MAX_CLIENTS, "scoreboard row pool size mismatch")
	check(game.scoreboard_rows[0]["panel"].visible and game.scoreboard_rows[1]["panel"].visible and not game.scoreboard_rows[2]["panel"].visible, "scoreboard visible row count mismatch")
	check(game.scoreboard_rows[0]["dmg"].text == "234" and game.scoreboard_rows[0]["taken"].text == "134" and game.scoreboard_rows[0]["healed"].text == "35" and game.scoreboard_rows[0]["ping"].text == "28", "scoreboard top row DMG/TAKEN/HEALED/MS mismatch")
	check(game.scoreboard_rows[1]["dmg"].text == "134" and game.scoreboard_rows[1]["taken"].text == "234" and game.scoreboard_rows[1]["healed"].text == "15" and game.scoreboard_rows[1]["ping"].text == "92" and game.scoreboard_rows[1]["status"].text == "RESPAWN", "scoreboard second row stats/status/MS mismatch")
	# Reload bar, hit-direction indicator, and minimap action ping
	check(is_instance_valid(game.reload_bar) and is_instance_valid(game.combat_overlay), "reload_bar or combat_overlay missing")
	game.reload_timer = game.FIRE_COOLDOWN
	game.reload_duration = game.FIRE_COOLDOWN
	game._update_feed_and_markers(0.325)
	check(game.reload_bar.value > 40.0 and game.reload_bar.value < 60.0, "reload bar did not animate mid-cooldown")
	game._add_hit_indicator(Vector2(15.0, 0.0))
	game._add_minimap_ping(Vector2(15.0, 0.0), Color("ff8c5a"), 1.0)
	check(game.hit_indicators.size() == 1 and game.damage_flash > 0.4 and game.minimap_pings.size() == 1, "hit indicator / minimap ping not registered")
	# End-of-match table + MVP/TOP DMG/MEDIC badges
	game.current_result["finished"] = true
	game.current_result["active"] = false
	game.current_result["winner"] = my_id
	game.current_result["votes"] = 1
	game.current_result["p"][my_id][15] = true
	game._update_hud()
	check(game.end_panel.visible and game.result_label.text == "VICTORY!", "end_panel should show VICTORY for local winner")
	check("MVP:" in game.end_subtitle_label.text and "TOP DMG:" in game.end_subtitle_label.text and "MEDIC:" in game.end_subtitle_label.text, "end_subtitle_label missing awards")
	check(game.end_rows[0]["panel"].visible and game.end_rows[0]["ready"].text == "READY" and game.end_rows[1]["ready"].text == "WAITING", "end_rows ready badges mismatch")
	game.end_panel.visible = false
	var tab_down := InputEventKey.new()
	tab_down.physical_keycode = KEY_TAB
	tab_down.pressed = true
	game._input(tab_down)
	check(game.scoreboard_overlay.visible, "holding TAB should open scoreboard overlay")
	var tab_up := InputEventKey.new()
	tab_up.physical_keycode = KEY_TAB
	tab_up.pressed = false
	game._input(tab_up)
	check(not game.scoreboard_overlay.visible, "releasing TAB should close scoreboard overlay")

	# PC OVER-TURRET camera deadzone buffer keeps camera steady for small turret turns
	game.targets[my_id][3] = 100
	game.camera_yaw = 0.0
	game.targets[my_id][2] = 0.14
	game.local_turret_yaw = 0.14
	game.local_aim_active = true
	game._process(0.05)
	check(absf(game.camera_yaw) < 0.01, "small turret movement inside deadzone buffer should keep camera steady")
	game.local_aim_active = false

	# 5. Protocol version mismatch cleanly disconnects with message
	game.connected = true
	game._apply_state({"proto": game.PROTOCOL_VERSION - 1, "serial": 999, "p": {}, "s": []})
	check(not game.connected and "Version mismatch" in game.menu_status.text, "protocol mismatch did not reset connection with message")

	# Clean up test settings file
	if FileAccess.file_exists("user://settings.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://settings.cfg"))

	print("V04_UX_TEST failures=", failures)
	quit(0 if failures.is_empty() else 1)
