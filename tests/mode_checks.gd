extends SceneTree

const ModeSystem = preload("res://scripts/mode_system.gd")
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

func run_checks() -> void:
	check(game.is_dedicated, "mode test must run with -- --server")
	# 1. TDM team balancing & no friendly fire
	game.players.clear()
	game.shells.clear()
	game.game_mode = "tdm"
	game.active_match = true
	game.finished_match = false
	game.players[101] = game._initial_player(0)
	game.players[202] = game._initial_player(1)
	game.players[303] = game._initial_player(2)
	ModeSystem.rebalance_teams(game)
	check(int(game.players[101]["team"]) in [1, 2], "player 101 missing team")
	check(int(game.players[202]["team"]) in [1, 2], "player 202 missing team")
	# Put 101 and 303 on same team, verify friendly fire blocked.
	game.players[101]["team"] = 1
	game.players[303]["team"] = 1
	game.players[202]["team"] = 2
	game.players[101]["p"] = Vector2(-4.0, -14.0)
	game.players[101]["turret"] = -PI / 2.0
	game.players[101]["shield"] = 0.0
	game.players[303]["p"] = Vector2(2.0, -14.0)
	game.players[303]["hp"] = 100
	game.players[303]["shield"] = 0.0
	game._fire_shell(101)
	for _s in range(30):
		game._update_shells(DT)
		if game.shells.is_empty():
			break
	check(int(game.players[303]["hp"]) == 100, "friendly fire damaged teammate in TDM")

	# 2. TDM win at TDM_SCORE_TO_WIN
	game.team_scores = {1: 9.0, 2: 0.0}
	game.players[202]["p"] = Vector2(2.0, -14.0)
	game.players[202]["hp"] = 30
	game.players[202]["shield"] = 0.0
	game._damage_tank(202, 101, Vector2(2.0, -14.0), 34)
	check(game.finished_match and game.winner_id == ModeSystem.TEAM_BLUE_WIN_ID, "TDM win did not trigger for Blue team")

	# 3. Capture Zone: single team scores, both teams contested, reaching 60 wins.
	game.game_mode = "capture"
	game.active_match = true
	game.finished_match = false
	game.winner_id = 0
	game.team_scores = {1: 0.0, 2: 0.0}
	var cz: Vector2 = game.capture_zone_pos
	game.players[101]["p"] = cz
	game.players[101]["hp"] = 100
	game.players[303]["p"] = Vector2(40.0, 40.0)
	game.players[202]["p"] = Vector2(45.0, 45.0)
	game.players[202]["hp"] = 100
	ModeSystem.update_capture_zone(game, 2.0)
	check(game.capture_owner == 1 and float(game.team_scores[1]) >= 1.9, "Blue team failed to score in Capture Zone")
	game.players[202]["p"] = cz + Vector2(2.0, 0.0)
	var before_score: float = float(game.team_scores[1])
	ModeSystem.update_capture_zone(game, 2.0)
	check(game.capture_owner == -1 and absf(float(game.team_scores[1]) - before_score) < 0.01, "Contested zone should not score")
	game.players[202]["p"] = Vector2(45.0, 45.0)
	ModeSystem.update_capture_zone(game, 60.0)
	check(game.finished_match and game.winner_id == ModeSystem.TEAM_BLUE_WIN_ID, "Capture Zone win did not trigger")

	# 4. Lobby pauses simulation until all humans are ready.
	game.in_lobby = true
	game.active_match = false
	game.finished_match = false
	game.lobby_ready.clear()
	game.players[101]["throttle"] = 1.0
	var lp0: Vector2 = Vector2(game.players[101]["p"])
	game._server_tick(DT)
	check(Vector2(game.players[101]["p"]) == lp0, "tank moved while in lobby")
	game.lobby_ready[101] = true
	game.lobby_ready[202] = true
	game.lobby_ready[303] = true
	check(game._all_humans_ready_lobby(), "all humans ready lobby check failed")

	print("MODE_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
