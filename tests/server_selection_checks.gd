extends SceneTree
var failures: Array[String] = []
func check(ok: bool, message: String) -> void:
    if not ok: failures.append(message)
func _initialize() -> void:
    call_deferred("run_checks")
func run_checks() -> void:
    var game: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    for _frame in range(5): await process_frame
    check(game.server_field.text == "87.106.165.69", "VPS not default")
    game.server_local_btn.pressed.emit()
    check(game.server_field.text == "127.0.0.1", "desktop local address")
    game.server_field.text = "192.168.72.182"
    game.server_online_btn.pressed.emit()
    check(game.server_field.text == "87.106.165.69", "VPS button")
    check(game.tank_pool.size() == 8, "tank pool capacity")
    var pool_ids: Array[int] = []
    for view in game.tank_pool:
        pool_ids.append(view["root"].get_instance_id())
        check(not view["root"].visible, "unassigned warmup tank visible")
    var sample: Array = [Vector2(3, 4), 1.0, 1.5, 100, 0, 0, 2, 0.0, 0.0, 1, 0.0, 0.0]
    for peer in [11, 22, 33]:
        game.receive_snapshot({"serial": game.last_state_serial + 1, "p": {peer: sample}, "s": []})
        check(game.visual_tanks.size() == 1, "old peer not released")
        check(game.visual_tanks[peer]["root"].get_instance_id() == pool_ids[2], "join allocated a new tank")
        check(game.visual_tanks[peer]["root"].position == Vector3(3, 0.38, 4), "new peer interpolates from stale position")
        game.receive_snapshot({"serial": game.last_state_serial + 1, "p": {}, "s": []})
    game._reset_connection("selection test complete")
    for view in game.tank_pool:
        check(is_instance_valid(view["root"]) and not view["root"].is_queued_for_deletion(), "disconnect freed tank pool")
    var server: Node = load("res://scripts/main.gd").new()
    server.players[77] = server._initial_player(0)
    server.players[77]["p"] = Vector2(-8, -10)
    server.players[77]["throttle"] = 0.6
    server.players[77]["steer"] = 0.3
    server.players[77]["seq"] = 25
    server.players[77]["input_ms"] = 456
    server.players[77]["hp"] = 40
    server.players[77]["kills"] = 3
    server._start_round(true)
    var state: Dictionary = server.players[77]
    check(state["p"] == Vector2(-8, -10) and state["throttle"] == 0.6 and state["steer"] == 0.3, "initial match interrupted movement")
    check(state["seq"] == 25 and state["input_ms"] == 456, "initial match reset input sequence/time")
    check(state["hp"] == 100 and state["kills"] == 0, "initial match did not reset competitive stats")
    server._start_round()
    check(server.players[77]["p"] == server.SPAWNS[0], "rematch no longer resets spawn")
    server.free()
    print("SERVER_SELECTION_TEST failures=", failures)
    quit(0 if failures.is_empty() else 1)
