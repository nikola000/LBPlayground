extends SceneTree

var game: Node
var elapsed: float = 0.0
var startup_elapsed: float = 0.0
var start_position: Vector2
var started: bool = false
var moved: bool = false
var acknowledged: bool = false
var saw_two: bool = false
var stopped: bool = false
var stop_position: Vector2
var keyboard_down: bool = false
var failures: Array[String] = []
var remote_origins: Dictionary = {}
var remote_moved: bool = false
var aim_confirmed: bool = false
var report_sent: bool = false
var sim_lag_on: bool = false
var remote_visual_prev: Dictionary = {}
var remote_visual_travel: float = 0.0
var remote_max_step: float = 0.0

func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	call_deferred("begin")

func begin() -> void:
	game.camera_preset_index = 1
	game._apply_settings()
	for a in OS.get_cmdline_user_args():
		if str(a).begins_with("--sim-lag="):
			var parts: PackedStringArray = str(a).substr(10).split(",")
			game.sim_lag_ms = float(parts[0])
			game.sim_jitter_ms = float(parts[1]) if parts.size() > 1 else 0.0
			game.sim_loss = (float(parts[2]) / 100.0) if parts.size() > 2 else 0.0
			sim_lag_on = true
			seed(4242)
	game.server_field.text = "127.0.0.1"
	game._connect_or_disconnect()
	print("BEGIN status=", game.menu_status.text, " dedicated=", game.is_dedicated)

func _process(delta: float) -> bool:
	if not started:
		startup_elapsed += delta
		if startup_elapsed > 10.0:
			failures.append("connection timeout before movement scenario")
			print("LOCAL_TEST failures=", failures)
			quit(1)
			return false
	if game.connected and game.targets.has(game.multiplayer.get_unique_id()):
		elapsed += delta
		var mine: Array = game.targets[game.multiplayer.get_unique_id()]
		if not started:
			started = true
			start_position = mine[0]
		if elapsed < 2.0 or ("--keyboard" in OS.get_cmdline_user_args() and elapsed > 4.0 and elapsed < 4.7):
			if "--keyboard" in OS.get_cmdline_user_args():
				if not keyboard_down:
					var key := InputEventKey.new()
					key.physical_keycode = KEY_W
					key.pressed = true
					Input.parse_input_event(key)
					Input.flush_buffered_events()
					keyboard_down = true
			else:
				game.local_drive._set_value(Vector2(0.0, -1.0))
		else:
			game.local_drive.reset()
			if keyboard_down:
				var key := InputEventKey.new()
				key.physical_keycode = KEY_W
				key.pressed = false
				Input.parse_input_event(key)
				Input.flush_buffered_events()
				keyboard_down = false
		if elapsed > 1.0 and elapsed < 2.0:
			moved = moved or start_position.distance_to(mine[0]) > 1.0
			acknowledged = acknowledged or (int(mine[9]) > 0 and absf(float(mine[10])) > 0.9)
		var desired_aim := Vector2.RIGHT if "--keyboard" in OS.get_cmdline_user_args() else Vector2.UP
		game.local_aim._set_value(desired_aim)
		if "--keyboard" in OS.get_cmdline_user_args() and elapsed > 1.5 and not report_sent:
			report_sent = true
			game._request_send_report()
		if elapsed > 1.0:
			aim_confirmed = aim_confirmed or absf(angle_difference(float(mine[2]), atan2(-desired_aim.x, -desired_aim.y))) < 0.05
		if game.targets.size() == 2 and game.current_result.get("active", false):
			saw_two = true
			for peer in game.targets:
				if int(peer) == game.multiplayer.get_unique_id():
					continue
				var remote_pos: Vector2 = game.targets[peer][0]
				if not remote_origins.has(peer):
					remote_origins[peer] = remote_pos
				remote_moved = remote_moved or remote_pos.distance_to(remote_origins[peer]) > 0.5
				if game.visual_tanks.has(peer):
					var vp: Vector3 = game.visual_tanks[peer]["root"].position
					var vp2 := Vector2(vp.x, vp.z)
					if remote_visual_prev.has(peer):
						var stp: float = vp2.distance_to(remote_visual_prev[peer])
						if stp < 6.0:
							remote_visual_travel += stp
							remote_max_step = maxf(remote_max_step, stp)
					remote_visual_prev[peer] = vp2
		if elapsed > 5.0 and not stopped:
			stopped = true
			stop_position = mine[0]
		if elapsed > 6.0 and stopped and stop_position.distance_to(mine[0]) > 0.05:
			failures.append("movement continued after release")
		for visual in game.visual_tanks.values():
			if not visual["root"].visible:
				failures.append("live tank hidden")
	if elapsed > 7.0:
		if not moved: failures.append("no authoritative movement")
		if not acknowledged: failures.append("no server input acknowledgement")
		if not saw_two: failures.append("two-player match not observed")
		if not remote_moved: failures.append("remote movement not observed")
		if not aim_confirmed: failures.append("turret aim not replicated")
		if game.ping_ms < 0: failures.append("no ping reply")
		if "--keyboard" in OS.get_cmdline_user_args() and not game.client_last_report_code.begins_with("R-"):
			failures.append("device report RPC failed (%s)" % game.client_last_report_code)
		if game.interp_frames <= 0:
			failures.append("interpolation buffer never engaged for remote tank")
		if sim_lag_on and remote_visual_travel < 0.5:
			failures.append("remote tank visual did not move under simulated lag")
		if sim_lag_on and game.interp_frames > 0 and float(game.interp_extrap_frames) / float(game.interp_frames) > 0.25:
			failures.append("interp buffer starved too often (%d/%d)" % [game.interp_extrap_frames, game.interp_frames])
		print("INTERP_TEST sim_lag=%s delay=%dms buf=%d extrap=%d/%d travel=%.2f max_step=%.3f jitter=%.0fms" % [sim_lag_on, int(round(game.interp_delay_ms)), game.interp_depth, game.interp_extrap_frames, game.interp_frames, remote_visual_travel, remote_max_step, game.net_jitter_ms])
		print("LOCAL_TEST moved=%s ack=%s two=%s remote=%s aim=%s ping=%d report=%s failures=%s" % [moved, acknowledged, saw_two, remote_moved, aim_confirmed, game.ping_ms, game.client_last_report_code, failures])
		game._reset_connection("test complete")
		quit(0 if failures.is_empty() else 1)
	return false
