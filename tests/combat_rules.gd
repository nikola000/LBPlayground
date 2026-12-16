extends SceneTree
var game: Node
var failures: Array[String] = []
var checks: int = 0
const DT: float = 1.0 / 30.0

func _initialize() -> void:
    game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_physics_process(false)
    call_deferred("run_checks")

func check(ok: bool, message: String) -> void:
    checks += 1
    if not ok: failures.append(message)

func fresh() -> void:
    game.players.clear()
    game.shells.clear()
    game.rematch_votes.clear()
    game.active_match = true
    game.finished_match = false
    game.winner_id = 0
    game.time_left = 300.0
    game.players[101] = game._initial_player(0)
    game.players[202] = game._initial_player(1)
    game.players[101]["p"] = Vector2(-4, -14)
    game.players[202]["p"] = Vector2(4, -14)
    for state in game.players.values():
        state["shield"] = 0.0
        state["input_ms"] = Time.get_ticks_msec()
    game.players[101]["yaw"] = -PI / 2.0
    game.players[101]["turret"] = -PI / 2.0

func ticks(count: int) -> void:
    for _tick in range(count):
        for state in game.players.values(): state["input_ms"] = Time.get_ticks_msec()
        game._server_tick(DT)

func shot() -> void:
    game._fire_shell(101)
    for _step in range(60):
        game._update_shells(DT)
        if game.shells.is_empty(): break

func run_checks() -> void:
    check(game.is_dedicated, "rules test must run with -- --server")
    fresh()
    game.players[202]["p"] = Vector2(15, 14)
    game.players[101]["fire"] = true
    var previous_shot: int = game.next_shell_id
    var shot_times: Array[float] = []
    for tick in range(90):
        ticks(1)
        if game.next_shell_id != previous_shot:
            shot_times.append(float(tick + 1) * DT)
            previous_shot = game.next_shell_id
    check(shot_times.size() >= 4, "held FIRE did not repeat")
    for index in range(1, shot_times.size()):
        var interval: float = shot_times[index] - shot_times[index - 1]
        check(interval >= 0.649 and interval <= 0.684, "fire cadence outside 0.65s plus one physics tick")

    fresh()
    game.players[202]["p"] = Vector2(15, 14)
    game._fire_shell(101)
    var shell_origin: Vector2 = game.shells[0]["p"]
    game._update_shells(DT)
    check(absf(shell_origin.distance_to(game.shells[0]["p"]) - 0.8) < 0.001, "shell velocity not 24 units/s")
    game._update_shells(2.2)
    check(game.shells.is_empty(), "expired shell remained")
    check(game.players[101]["hp"] == 100, "shell damaged its owner")

    fresh()
    for expected_hp in [66, 32, 0]:
        shot()
        check(game.players[202]["hp"] == expected_hp, "direct hit HP sequence 100/66/32/0")
    check(game.players[101]["kills"] == 1 and game.players[202]["deaths"] == 1, "kill/death not awarded exactly once")
    check(int(game.players[101]["dmg_dealt"]) == 100 and int(game.players[202]["dmg_taken"]) == 100, "actual damage dealt/taken should sum to 100 on 3-shot kill")
    ticks(74)
    check(game.players[202]["hp"] == 0, "respawn before 2.5 seconds")
    ticks(2)
    check(game.players[202]["hp"] == 100, "respawn missing after 2.5s plus one tick")
    check(game.players[202]["deaths"] == 1 and game.players[101]["kills"] == 1, "respawn reset score")
    check(int(game.players[202]["dmg_taken"]) == 100 and int(game.players[101]["dmg_dealt"]) == 100, "respawn reset damage stats")
    check(float(game.players[202]["shield"]) > 1.4, "respawn protection missing")

    fresh()
    game.players[202]["shield"] = 1.5
    shot()
    check(game.players[202]["hp"] == 100, "spawn protection allowed damage")
    ticks(46)
    shot()
    check(game.players[202]["hp"] == 66, "spawn protection did not expire")

    fresh()
    var cover: Rect2 = game.map_data["buildings"][0]["aabb"]
    var cover_mid_y: float = cover.position.y + cover.size.y * 0.5
    game.players[101]["p"] = Vector2(cover.position.x - 3.0, cover_mid_y)
    game.players[202]["p"] = Vector2(cover.position.x + cover.size.x + 3.0, cover_mid_y)
    shot()
    check(game.players[202]["hp"] == 100 and game.shells.is_empty(), "shell passed through cover")
    game._fire_shell(101)
    game._update_shells(0.3)
    check(game.players[202]["hp"] == 100 and game.shells.is_empty(), "swept shell tunneled through cover on long step")

    fresh()
    var stop_x: float = cover.position.x - game.TANK_RADIUS
    game.players[101]["p"] = Vector2(stop_x - 1.0, cover_mid_y)
    game.players[101]["throttle"] = 1.0
    ticks(45)
    check(not game._position_blocked(game.players[101]["p"], 101) and float(game.players[101]["p"].x) < cover.get_center().x, "tank entered cover")
    var map_hx: float = float(game.map_data["half_x"])
    var wall_limit: float = map_hx - game.TANK_RADIUS
    game.players[101]["p"] = Vector2(wall_limit - 0.1, 0.0)
    ticks(30)
    check(float(game.players[101]["p"].x) <= wall_limit + 0.001, "tank crossed arena boundary")
    game.players[101]["p"] = Vector2(0, -14)
    game.players[202]["p"] = Vector2(2.1, -14)
    ticks(30)
    check(game.players[101]["p"].distance_to(game.players[202]["p"]) >= 2.06, "tank overlap")
    game.players[101]["throttle"] = -1.0
    game.players[101]["aim"] = Vector2.UP
    ticks(1)
    check(float(game.players[101]["p"].x) < -0.2, "reverse did not move away")
    check(absf(float(game.players[101]["yaw"]) + PI / 2.0) < 0.001 and absf(float(game.players[101]["turret"])) < 0.001, "turret aim changed hull yaw")

    fresh()
    game.players[101]["p"] = Vector2(map_hx - 2.0, 0.0)
    game._fire_shell(101)
    ticks(2)
    check(game.shells.is_empty(), "shell did not impact arena boundary")

    fresh()
    for kill in range(5):
        game.players[202]["hp"] = 100
        for _hit in range(3): game._damage_tank(202, 101, Vector2(4, -14))
        check(bool(game.finished_match) == (kill == 4), "match ended before/after fifth kill")
    check(game.winner_id == 101 and game.players[101]["kills"] == 5 and game.players[202]["deaths"] == 5, "five-kill result wrong")
    var end_position: Vector2 = game.players[101]["p"]
    game.players[101]["throttle"] = 1.0
    game.players[101]["fire"] = true
    ticks(60)
    check(game.players[101]["p"] == end_position and game.shells.is_empty(), "simulation continued after match end")

    fresh()
    game.players[101]["kills"] = 2
    game.players[202]["kills"] = 1
    ticks(8999)
    check(not game.finished_match, "five-minute match ended early")
    ticks(2)
    check(game.finished_match and game.winner_id == 101, "time-limit leader result wrong")
    fresh()
    game.players[101]["kills"] = 1
    game.players[202]["kills"] = 1
    ticks(9001)
    check(game.finished_match and game.winner_id == 0, "time-limit tie not draw")

    fresh()
    var stale: Dictionary = game.players[101]
    stale["input_ms"] = Time.get_ticks_msec() - 501
    stale["throttle"] = 1.0
    stale["steer"] = 1.0
    stale["fire"] = true
    game._server_tick(DT)
    check(stale["throttle"] == 0.0 and stale["steer"] == 0.0 and not stale["fire"], "stale movement/fire not cleared")
    print("COMBAT_RULES checks=%d shot_times=%s failures=%s" % [checks, shot_times, failures])
    quit(0 if failures.is_empty() else 1)
