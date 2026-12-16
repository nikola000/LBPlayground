extends SceneTree

var failures: Array[String] = []
var game: Node

func check(ok: bool, message: String) -> void:
	if not ok: failures.append(message)

func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	call_deferred("run_checks")

func touch(index: int, point: Vector2, pressed: bool) -> InputEventScreenTouch:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	return event

func run_checks() -> void:
	game.hud.show()
	await process_frame
	var drive: Control = game.local_drive
	var aim: Control = game.local_aim
	var drive_origin: Vector2 = drive.get_global_rect().get_center()
	var aim_origin: Vector2 = aim.get_global_rect().get_center()
	var drive_point: Vector2 = drive_origin + Vector2(0, -75)
	var aim_point: Vector2 = aim_origin + Vector2(75, 0)
	drive._input(touch(0, drive_origin, true))
	aim._input(touch(1, aim_origin, true))
	check(drive.value == Vector2.ZERO and aim.value == Vector2.ZERO, "floating stick touch-down should start centered at zero")
	var d_drag := InputEventScreenDrag.new()
	d_drag.index = 0
	d_drag.position = drive_point
	drive._input(d_drag)
	var a_drag := InputEventScreenDrag.new()
	a_drag.index = 1
	a_drag.position = aim_point
	aim._input(a_drag)
	check(drive.value.y < -0.9 and aim.value.x > 0.9, "two-thumb floating drag input")
	var emulated := InputEventMouseButton.new()
	emulated.device = InputEvent.DEVICE_ID_EMULATION
	emulated.button_index = MOUSE_BUTTON_LEFT
	emulated.position = drive.get_global_rect().get_center()
	emulated.pressed = true
	drive._input(emulated)
	emulated = emulated.duplicate()
	emulated.pressed = false
	drive._input(emulated)
	check(drive.value.y < -0.9 and drive.touch_index == 0 and not drive.mouse_active, "emulated mouse changed touch-owned stick")

	drive._input(touch(1, drive_point, false))
	check(drive.value.y < -0.9, "foreign finger released drive")
	var drag := InputEventScreenDrag.new()
	drag.index = 0
	drag.position = Vector2(-100, -100)
	drive._input(drag)
	check(drive.value.length() > 0.9, "drag outside lost ownership")
	drive._input(touch(0, Vector2(-100, -100), false))
	check(drive.value == Vector2.ZERO and aim.value.x > 0.9, "outside release or independent aim")
	game.connected = true
	check(game._wants_fire(), "aim touch did not request fire")
	aim._input(touch(2, aim_point, false))
	check(game._wants_fire(), "foreign finger stopped aim firing")
	drag = InputEventScreenDrag.new()
	drag.index = 1
	drag.position = aim.get_global_rect().get_center()
	aim._input(drag)
	check(aim.value == Vector2.ZERO and game._wants_fire(), "held aim dead zone stopped firing")
	aim._input(touch(1, Vector2(-100, -100), false))
	check(not game._wants_fire(), "aim outside release left firing active")
	aim._input(touch(1, aim_point, true))
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(aim.value == Vector2.ZERO and not game.input_focused and not game._wants_fire(), "focus reset movement/fire")
	game._notification(Node.NOTIFICATION_APPLICATION_FOCUS_IN)
	var key := InputEventKey.new()
	key.physical_keycode = KEY_W
	key.pressed = true
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	check(Input.is_action_pressed("tank_forward"), "physical W polling")
	key = key.duplicate()
	key.pressed = false
	Input.parse_input_event(key)
	Input.flush_buffered_events()
	check(not Input.is_action_pressed("tank_forward"), "physical W release")
	aim._input(touch(1, aim_point, true))
	game._reset_connection("input test disconnect")
	check(aim.touch_index == -1 and not game._wants_fire(), "disconnect left aim firing active")
	print("INPUT_TEST failures=", failures)
	quit(0 if failures.is_empty() else 1)
