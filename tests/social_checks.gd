extends SceneTree

const MAIN_SCENE = preload("res://scenes/main.tscn")

var failures: Array[String] = []
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := MAIN_SCENE.instantiate()
	host.is_dedicated = false
	root.add_child(host)
	await process_frame

	# 1. Quick Chat presets & HUD wiring
	_check(host.QUICK_CHAT_MESSAGES.size() == 5, "expected 5 quick chat presets")
	_check(is_instance_valid(host.chat_button), "chat_button should be built")
	_check(is_instance_valid(host.quick_chat_bar), "quick_chat_bar should be built")
	_check(not host.quick_chat_bar.visible, "quick_chat_bar starts hidden")
	_check(is_instance_valid(host.killer_banner), "killer_banner should be built")
	_check(not host.killer_banner.visible, "killer_banner starts hidden")

	# 2. Quick Chat toggle bar
	host.chat_button.button_pressed = true
	_check(host.quick_chat_bar.visible, "toggling chat_button opens quick_chat_bar")
	host.chat_button.button_pressed = false
	_check(not host.quick_chat_bar.visible, "untoggling chat_button closes quick_chat_bar")

	# 3. Quick Chat event -> feed + 3D overhead bubble
	host._create_tank(101, 0, Vector2.ZERO)
	var view: Dictionary = host.visual_tanks[101]
	host.targets[101] = [Vector2.ZERO, 0.0, 0.0, 100, 0, 0, 0, 0.0, 0.0, 0, 0.0, 0.0, "", 0.0, "MARKO", false, 0, 0, 0, 20, 0, 0.0, 0, false, 0]
	host.quick_chat_event(101, 0)
	_check(host.feed_entries.size() == 1 and str(host.feed_entries[0]["text"]) == "[MARKO]: GG!", "quick_chat_event pushes formatted line to feed")
	_check(view.has("chat") and view["chat"].visible and view["chat"].text == "GG!", "quick_chat_event shows 3D overhead chat bubble")
	_check(float(host.chat_bubble_timers.get(101, 0.0)) > 2.0, "quick_chat_event sets bubble timer")

	# 4. Invalid quick chat index safely ignored
	var prev_count: int = host.feed_entries.size()
	host.quick_chat_event(101, 99)
	host.quick_chat_event(101, -1)
	_check(host.feed_entries.size() == prev_count, "invalid quick chat index must be ignored")

	# 5. Killer Cam event & elimination banner
	host.connected = true
	var my_id: int = host.multiplayer.get_unique_id()
	host.current_result = {
		"active": true,
		"finished": false,
		"time": 90.0,
		"mode": "ffa",
		"p": {
			my_id: [Vector2.ZERO, 0.0, 0.0, 0, 0, 1, 0, 2.2, 0.0, 0, 0.0, 0.0, "", 0.0, "YOU", false, 0, 100, 0, 20, 0, 0.0, 0, false, 0],
			101: [Vector2(10, 0), 0.0, 0.0, 140, 1, 0, 1, 0.0, 0.0, 0, 0.0, 0.0, "", 0.0, "MARKO", false, 100, 0, 0, 20, 1, 0.0, 0, false, 2]
		}
	}
	host.killed_by_event(101, "MARKO", 2)
	_check(host.killer_cam_id == 101 and host.killer_cam_name == "MARKO" and host.killer_cam_class == 2, "killed_by_event stores killer cam state")
	_check(host.killer_banner.visible, "killer_banner visible while dead")
	_check(host.killer_banner_label.text.find("MARKO") != -1 and host.killer_banner_label.text.find("HVY") != -1, "killer_banner displays killer name and class")

	# Alive again hides banner
	host.current_result["p"][my_id][3] = 100
	host._update_hud()
	_check(not host.killer_banner.visible, "killer_banner hides once alive")

	# 6. Reset connection clears social & killer cam state
	host.chat_button.button_pressed = true
	host._reset_connection("Test reset")
	_check(host.killer_cam_id == 0 and host.killer_cam_name.is_empty(), "reset clears killer cam state")
	_check(host.chat_bubble_timers.is_empty() and not host.quick_chat_bar.visible, "reset clears chat bubbles and bar")

	# 7. Mobile HUD layout & single-tap touch emulation regression checks
	host.hud.visible = true
	await process_frame
	var drive_rect: Rect2 = host.local_drive.get_global_rect()
	var aim_rect: Rect2 = host.local_aim.get_global_rect()
	var chat_rect: Rect2 = host.chat_button.get_global_rect()
	var dash_rect: Rect2 = host.dash_button.get_global_rect()
	_check(not chat_rect.intersects(drive_rect) and not chat_rect.intersects(aim_rect), "chat_button must not overlap joysticks")
	_check(not dash_rect.intersects(drive_rect) and not dash_rect.intersects(aim_rect), "dash_button must not overlap joysticks")

	var touch_ev := InputEventScreenTouch.new()
	touch_ev.pressed = true
	var emu_mouse := InputEventMouseButton.new()
	emu_mouse.device = InputEvent.DEVICE_ID_EMULATION
	emu_mouse.button_index = MOUSE_BUTTON_LEFT
	emu_mouse.pressed = true

	host.minimap.call("_gui_input", touch_ev)
	host.minimap_overlay.gui_input.emit(emu_mouse)
	_check(host.minimap_overlay.visible, "single touch + emulated mouse must keep minimap_overlay open")
	host.minimap_overlay.gui_input.emit(touch_ev)
	_check(not host.minimap_overlay.visible, "second touch closes minimap_overlay")

	host.scores_panel.gui_input.emit(touch_ev)
	host.scoreboard_overlay.gui_input.emit(emu_mouse)
	_check(host.scoreboard_overlay.visible, "single touch + emulated mouse must keep scoreboard_overlay open")
	host.scoreboard_overlay.gui_input.emit(touch_ev)
	_check(not host.scoreboard_overlay.visible, "second touch closes scoreboard_overlay")

	host.queue_free()
	await process_frame

	print("SOCIAL_CHECKS checks=%d failures=%s" % [checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
