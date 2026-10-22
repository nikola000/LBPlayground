extends SceneTree
var game: Node
var failures: Array[String] = []
var connect_presses: int = 0

func _initialize() -> void:
	root.size = Vector2i(1280, 720)
	if "--without-emulation" in OS.get_cmdline_user_args():
		Input.emulate_mouse_from_touch = false
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	call_deferred("run_checks")

func run_checks() -> void:
	await process_frame
	await process_frame
	var point: Vector2 = game.server_field.get_global_rect().get_center()
	print("MENU_GEOMETRY root=",root.size," field=",game.server_field.get_global_rect()," window=",root.get_window_id())
	var press := InputEventScreenTouch.new()
	press.index = 0
	press.position = point
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await process_frame
	var release := InputEventScreenTouch.new()
	release.index = 0
	release.position = point
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	await process_frame
	if not game.server_field.has_focus():
		failures.append("touch tap did not focus server address")
	game.server_field.select_all()
	root.push_text_input("192.168.72.182")
	await process_frame
	if game.server_field.text != "192.168.72.182":
		failures.append("focused address did not accept text input")
	game.connect_btn.pressed.disconnect(game._connect_or_disconnect)
	game.connect_btn.pressed.connect(func() -> void: connect_presses += 1)
	point = game.connect_btn.get_global_rect().get_center()
	press = InputEventScreenTouch.new()
	press.index = 0
	press.position = point
	press.pressed = true
	Input.parse_input_event(press)
	Input.flush_buffered_events()
	await process_frame
	release = InputEventScreenTouch.new()
	release.index = 0
	release.position = point
	release.pressed = false
	Input.parse_input_event(release)
	Input.flush_buffered_events()
	await process_frame
	if connect_presses != 1:
		failures.append("touch did not activate CONNECT exactly once")
	print("MENU_TOUCH_TEST emulation=%s focused=%s address=%s failures=%s" % [Input.emulate_mouse_from_touch, game.server_field.has_focus(), game.server_field.text, failures])
	quit(0 if failures.is_empty() else 1)
