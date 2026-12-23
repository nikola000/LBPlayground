extends SceneTree
var game: Node
var launch_ms: int = 0
var connected_ms: int = 0
var origin: Vector2
var left_origin: Vector2
var stop_origin: Vector2
var right_checked: bool = false
var left_started: bool = false
var left_checked: bool = false
var stop_sampled: bool = false
var right_travel: float = 0.0
var left_travel: float = 0.0
var failures: Array[String] = []
var legacy_clock: float = 0.0

func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	call_deferred("begin")

func begin() -> void:
	launch_ms = Time.get_ticks_msec()
	game.server_field.text = "127.0.0.1"
	game._connect_or_disconnect()

func fail(message: String) -> void:
	if not failures.has(message): failures.append(message)

func _process(delta: float) -> bool:
	var now: int = Time.get_ticks_msec()
	if not game.connected or not game.targets.has(game.multiplayer.get_unique_id()):
		if now - launch_ms > 10000:
			fail("connection timeout")
			finish()
		return false
	var mine: Array = game.targets[game.multiplayer.get_unique_id()]
	var pos: Vector2 = mine[0]
	if connected_ms == 0:
		connected_ms = now
		origin = pos
	var elapsed: float = float(now - connected_ms) / 1000.0
	if "--legacy-stick" in OS.get_cmdline_user_args():
		game.set_physics_process(false)
		legacy_clock += delta
		if legacy_clock >= 0.05:
			legacy_clock -= 0.05
			var old_drive: Vector2 = game.local_drive.get("value")
			game.input_sequence += 1
			game.submit_input.rpc_id(1, -old_drive.y, old_drive.x, Vector2.ZERO, false, game.input_sequence, -1.0)
	if elapsed < 2.0:
		game.local_drive._set_value(Vector2.RIGHT)
	elif elapsed < 3.0:
		game.local_drive.reset()
		if not right_checked:
			right_checked = true
			right_travel = pos.x - origin.x
			if right_travel < 2.0: fail("no rightward travel; stick only spins hull")
			if absf(pos.y - origin.y) > 3.0: fail("rightward stick drifted away from direction")
			if absf(float(mine[11])) > 0.2: fail("rightward stick never settles steering")
	elif elapsed < 5.0:
		if not left_started:
			left_started = true
			left_origin = pos
		game.local_drive._set_value(Vector2.LEFT)
	else:
		game.local_drive.reset()
		if not left_checked:
			left_checked = true
			left_travel = left_origin.x - pos.x
			if left_travel < 2.0: fail("no leftward travel")
			if absf(float(mine[11])) > 0.2: fail("leftward stick never settles steering")
		if elapsed > 5.7 and not stop_sampled:
			stop_sampled = true
			stop_origin = pos
		if elapsed > 6.2:
			if pos.distance_to(stop_origin) > 0.05: fail("movement after release")
			if float(mine[10]) != 0.0 or float(mine[11]) != 0.0: fail("server input not neutral after release")
			finish()
	return false

func finish() -> void:
	print("DIRECTIONAL_TEST right=%.2f left=%.2f release=%s failures=%s" % [right_travel, left_travel, stop_sampled, failures])
	game._reset_connection("directional test complete")
	quit(0 if failures.is_empty() else 1)
