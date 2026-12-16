extends SceneTree

const BarrelSystem = preload("res://scripts/barrel_system.gd")
const DT: float = 1.0 / 30.0

var game: Node
var failures: Array[String] = []
var checks: int = 0

func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	call_deferred("run_checks")

func check(ok: bool, msg: String) -> void:
	checks += 1
	if not ok:
		failures.append(msg)

func ticks(count: int) -> void:
	for _i in range(count):
		for state in game.players.values():
			state["input_ms"] = Time.get_ticks_msec()
		game._server_tick(DT)

func run_checks() -> void:
	check(game.is_dedicated, "tactical test must run with -- --server")
	game.players.clear()
	game.shells.clear()
	game.active_match = true
	game.finished_match = false
	game.players[101] = game._initial_player(0)
	game.players[202] = game._initial_player(1)
	game.players[101]["p"] = Vector2(-4.0, -14.0)
	game.players[101]["yaw"] = -PI / 2.0
	game.players[101]["turret"] = -PI / 2.0
	game.players[101]["shield"] = 0.0
	game.players[202]["p"] = Vector2(18.0, 18.0)
	game.players[202]["shield"] = 0.0

	# 1. Dash burst moves significantly faster than normal drive and sets cooldown.
	var p0: Vector2 = Vector2(game.players[101]["p"])
	game.players[101]["dash_t"] = game.DASH_DURATION
	game.players[101]["dash_cd"] = game.DASH_COOLDOWN
	ticks(9)
	var p1: Vector2 = Vector2(game.players[101]["p"])
	var dash_dist: float = p0.distance_to(p1)
	check(dash_dist > 4.2, "dash burst distance too short: %.2f" % dash_dist)
	check(float(game.players[101]["dash_cd"]) > 3.5, "dash cooldown not tracking")

	# 2. Barrels spawn and detonate on shell impact, dealing AoE damage.
	check(game.barrels.size() >= 4, "barrels did not initialize")
	game.barrels.clear()
	game.barrels.append({"id": 1, "pos": Vector2(0.0, -14.0), "active": true, "respawn": 0.0})
	game.barrels.append({"id": 2, "pos": Vector2(4.0, -14.0), "active": true, "respawn": 0.0})
	game.players[101]["p"] = Vector2(-5.5, -14.0)
	game.players[101]["turret"] = -PI / 2.0
	game.players[202]["p"] = Vector2(2.0, -14.0)
	game.players[202]["hp"] = 100
	game.players[202]["shield"] = 0.0
	game._fire_shell(101)
	for _s in range(30):
		game._update_shells(DT)
		if game.shells.is_empty():
			break
	check(not bool(game.barrels[0]["active"]), "barrel 1 did not detonate on shell hit")
	check(not bool(game.barrels[1]["active"]), "barrel 2 did not chain-react")
	check(int(game.players[202]["hp"]) < 50, "barrel AoE did not damage nearby tank (hp=%d)" % int(game.players[202]["hp"]))

	# 3. Barrels respawn after BARREL_RESPAWN seconds when clear.
	game.players[202]["p"] = Vector2(22.0, 22.0)
	BarrelSystem.update_barrels(game, BarrelSystem.BARREL_RESPAWN + 0.5)
	check(bool(game.barrels[0]["active"]) and bool(game.barrels[1]["active"]), "barrels did not respawn")

	print("TACTICAL_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
