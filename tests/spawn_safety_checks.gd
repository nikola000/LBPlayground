extends SceneTree
var game: Node
var checks: int = 0
var failures: Array[String] = []
const DT: float = 1.0 / 30.0
func _initialize() -> void:
    game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    call_deferred("run_checks")
func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok: failures.append(message)
func pair() -> void:
    game.players.clear()
    game.shells.clear()
    game.active_match = true
    game.finished_match = false
    game.players[101] = game._initial_player(0)
    game.players[202] = game._initial_player(1)
func ticks(count: int) -> void:
    for _tick in range(count):
        for state in game.players.values(): state["input_ms"] = Time.get_ticks_msec()
        game._server_tick(DT)
func run_checks() -> void:
    check(game.is_dedicated, "run with -- --server")
    pair()
    game.players[101]["hp"] = 0
    game.players[101]["seq"] = 42
    game.players[101]["kills"] = 2
    game.players[101]["deaths"] = 3
    game.players[202]["p"] = game._map_spawns()[0]
    var camper: Vector2 = game.players[202]["p"]
    game._respawn(101)
    var spawned: Vector2 = game.players[101]["p"]
    print("OCCUPIED_RESPAWN separation=", spawned.distance_to(camper))
    check(spawned.distance_to(camper) >= 2.06, "respawn overlapped camping tank")
    check(not game._position_blocked(spawned, 101), "respawn placed tank in collision")
    check(game.players[202]["p"] == camper, "respawn moved existing tank")
    check(game.players[101]["seq"] == 42 and game.players[101]["kills"] == 2 and game.players[101]["deaths"] == 3, "respawn lost sequence/score")
    check(game.players[101]["hp"] == 100 and game.players[101]["shield"] == 1.5, "health/shield reset changed")
    game.players[101]["yaw"] = -PI / 2.0
    game.players[101]["throttle"] = 1.0
    ticks(8)
    check(spawned.distance_to(game.players[101]["p"]) > 0.5, "respawned tank cannot move")
    pair()
    game.players[101]["p"] = Vector2(-15, -14)
    game.players[202]["p"] = Vector2(-15, -14)
    game.players[101]["yaw"] = -PI / 2.0
    game.players[101]["throttle"] = 1.0
    ticks(12)
    print("EXISTING_OVERLAP separation=", game.players[101]["p"].distance_to(game.players[202]["p"]))
    check(game.players[101]["p"].distance_to(game.players[202]["p"]) >= 2.06, "existing exact overlap cannot escape")
    pair()
    game.players[101]["p"] = Vector2(0, -14)
    game.players[202]["p"] = Vector2(1, -14)
    game.players[101]["yaw"] = -PI / 2.0
    game.players[101]["throttle"] = 1.0
    ticks(3)
    check(game.players[101]["p"] == Vector2(0, -14), "overlapping tank moved deeper into another tank")
    game.players[101]["throttle"] = -1.0
    ticks(12)
    check(game.players[101]["p"].distance_to(game.players[202]["p"]) >= 2.06, "partial overlap cannot reverse out")
    game.players[101]["p"] = Vector2(0, -14)
    game.players[202]["p"] = Vector2(2.1, -14)
    game.players[101]["throttle"] = 1.0
    ticks(12)
    check(game.players[101]["p"] == Vector2(0, -14), "normal tank collision allowed entry")
    pair()
    game.players[101]["hp"] = 0
    for index in range(7):
        var id: int = 202 + index
        game.players[id] = game._initial_player(index + 1)
        game.players[id]["p"] = game._map_spawns()[index]
    game._respawn(101)
    check(game.players[101]["p"] == game._map_spawns()[7], "did not select the only free spawn among eight tanks")
    for id in game.players:
        check(not game._position_blocked(game.players[id]["p"], id), "eight-tank setup overlaps/cover")
    game.players.clear()
    game.players[202] = game._initial_player(1)
    game.players[202]["p"] = game._map_spawns()[0]
    game.active_match = false
    game._peer_connected(101)
    check(not game._position_blocked(game.players[101]["p"], 101), "joining peer overlapped existing tank")
    check(game.players[202]["p"] == game._map_spawns()[0], "join teleported existing tank")
    game.players.clear()
    game.players[101] = game._initial_player(0)
    game.players[101]["hp"] = 0
    game.players[101]["p"] = game._map_spawns()[1]
    game.active_match = false
    game._peer_connected(202)
    check(not game._position_blocked(game.players[101]["p"], 101), "round start revived dead tank inside joining peer")
    game._start_round()
    for id in game.players:
        check(game.players[id]["p"] == game._map_spawns()[int(game.players[id]["slot"])], "rematch did not restore assigned spawn")
    print("SPAWN_SAFETY checks=%d failures=%s" % [checks, failures])
    quit(0 if failures.is_empty() else 1)
