extends SceneTree
var game: Node
var duration: float = 300.0
var start_ms: int = 0
var launch_ms: int = 0
var phase_id: int = -1
var origin: Vector2
var yaw_origin: float = 0.0
var stopped_origin: Vector2
var sampled: bool = false
var coverage: Dictionary = {"forward": false, "reverse": false, "steer": false, "aim": false}
var failures: Array[String] = []
var next_progress: float = 30.0
var stale_started: bool = false
var stale_origin: Vector2
var stale_sampled: bool = false
var reconnect_ms: int = 0
var old_peer: int = 0
var snapshots: int = 0
var last_snapshot: int = 0
const DRIVE_ACTIONS = ["tank_forward", "tank_reverse", "tank_left", "tank_right"]

func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--seconds="):
			duration = maxf(16.0, float(arg.trim_prefix("--seconds=")))
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	call_deferred("begin")

func begin() -> void:
	launch_ms = Time.get_ticks_msec()
	game.camera_preset_index = 1
	game._apply_settings()
	game.server_field.text = "127.0.0.1"
	game._connect_or_disconnect()

func check(ok: bool, message: String) -> void:
	if not ok and not failures.has(message):
		failures.append(message)

func _process(_delta: float) -> bool:
	var now: int = Time.get_ticks_msec()
	if not game.connected or not game.targets.has(game.multiplayer.get_unique_id()):
		if now - (reconnect_ms if reconnect_ms > 0 else launch_ms) > 10000:
			check(false, "connection/snapshot timeout")
			finish()
		return false
	if start_ms == 0:
		start_ms = now
	var elapsed: float = float(now - start_ms) / 1000.0
	var mine: Array = game.targets[game.multiplayer.get_unique_id()]
	var pos: Vector2 = mine[0]
	check(game.targets.size() == 1, "unexpected extra player")
	check(not game.current_result.get("active", false), "competitive solo match")
	check(not game.current_result.get("finished", false), "solo match ended")
	check(is_equal_approx(float(game.current_result.get("time", 0)), game.ROUND_LENGTH), "solo timer advanced")
	check(int(mine[4]) == 0 and int(mine[5]) == 0, "solo score/death changed")
	check(game.visual_tanks[game.multiplayer.get_unique_id()]["root"].visible, "live tank hidden")
	# A reliable roster can arrive before the first periodic snapshot.
	var snapshot_since: int = game.last_snapshot_ms
	if snapshot_since == 0:
		snapshot_since = reconnect_ms if reconnect_ms > 0 else start_ms
	check(now - snapshot_since < 1000, "snapshots stalled")
	if elapsed > 2.0 and reconnect_ms == 0:
		check(float(mine[8]) <= 0.0, "shield never expired")
	if game.last_snapshot_ms > 0 and game.last_snapshot_ms != last_snapshot:
		snapshots += 1
		last_snapshot = game.last_snapshot_ms
	if reconnect_ms > 0:
		if now - reconnect_ms > 2000:
			check(game.multiplayer.get_unique_id() != old_peer, "reconnect reused peer")
			check(int(mine[9]) > 0, "reconnect input not acknowledged")
			finish()
		return false
	if elapsed >= duration:
		if not stale_started:
			stale_started = true
			game.local_drive.reset()
			for action in DRIVE_ACTIONS: Input.action_release(action)
			Input.action_press("tank_forward", 0.35)
			game._send_input()
			game.set_physics_process(false)
		if elapsed > duration + 1.0 and not stale_sampled:
			stale_origin = pos
			stale_sampled = true
		if elapsed > duration + 1.8:
			check(float(mine[10]) == 0.0 and float(mine[11]) == 0.0, "stale input not cleared")
			check(pos.distance_to(stale_origin) < 0.05, "movement after timeout")
			old_peer = game.multiplayer.get_unique_id()
			for action in DRIVE_ACTIONS: Input.action_release(action)
			game._reset_connection("solo acceptance reconnect")
			game.set_physics_process(true)
			reconnect_ms = now
			game._connect_or_disconnect()
		return false
	var phase: int = int(elapsed) % 8
	var fraction: float = fmod(elapsed, 1.0)
	if phase_id != int(elapsed):
		phase_id = int(elapsed)
		origin = pos
		yaw_origin = float(mine[1])
		sampled = false
	var drive := Vector2.ZERO
	if phase == 0: drive.y = -0.35
	elif phase == 2: drive.y = 0.35
	elif phase == 4: drive.x = 0.35
	elif phase == 6: drive.x = -0.35
	game.local_drive.reset()
	for action in DRIVE_ACTIONS: Input.action_release(action)
	if drive.y < 0.0: Input.action_press("tank_forward", -drive.y)
	elif drive.y > 0.0: Input.action_press("tank_reverse", drive.y)
	if drive.x < 0.0: Input.action_press("tank_left", -drive.x)
	elif drive.x > 0.0: Input.action_press("tank_right", drive.x)
	var aim := Vector2.RIGHT if phase < 4 else Vector2.UP
	game.local_aim._set_value(aim)
	if fraction > 0.8:
		if phase == 0 or phase == 2:
			check(pos.distance_to(origin) > 0.5, "forward/reverse blocked")
			check(float(mine[10]) > 0.3 if phase == 0 else float(mine[10]) < -0.3, "drive not accepted")
			coverage["forward" if phase == 0 else "reverse"] = true
		elif phase == 4 or phase == 6:
			check(absf(angle_difference(yaw_origin, float(mine[1]))) > 0.3, "steering blocked")
			coverage["steer"] = true
		check(absf(angle_difference(float(mine[2]), atan2(-aim.x, -aim.y))) < 0.05, "aim incorrect")
		coverage["aim"] = true
		check(int(mine[9]) > 0, "input not acknowledged")
	if phase == 1 or phase == 3 or phase == 5 or phase == 7:
		if fraction > 0.5 and not sampled:
			stopped_origin = pos
			sampled = true
		if fraction > 0.8:
			check(pos.distance_to(stopped_origin) < 0.05, "movement after release")
	if elapsed >= next_progress:
		print("SOLO_PROGRESS seconds=%d snapshots=%d failures=%s" % [int(elapsed), snapshots, failures])
		next_progress += 30.0
	if not failures.is_empty(): finish()
	return false

func finish() -> void:
	for action in DRIVE_ACTIONS: Input.action_release(action)
	for item in coverage: check(coverage[item], "missing maneuver: " + item)
	print("SOLO_TEST seconds=%.1f snapshots=%d coverage=%s stale=%s reconnect=%s failures=%s" % [float(Time.get_ticks_msec() - start_ms) / 1000.0, snapshots, coverage, stale_sampled, reconnect_ms > 0, failures])
	if game.connected: game._reset_connection("test complete")
	quit(0 if failures.is_empty() else 1)
