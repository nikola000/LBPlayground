extends SceneTree

const BotAI = preload("res://scripts/bot_ai.gd")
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
		for id in game.players.keys():
			if int(id) > 0:
				game.players[id]["input_ms"] = Time.get_ticks_msec()
		game._server_tick(DT)

func run_checks() -> void:
	check(game.is_dedicated, "bot test must run with -- --server")
	# 1. With 0 humans, sync_bots keeps 0 bots.
	game.players.clear()
	game.bot_target_count = 2
	BotAI.sync_bots(game)
	check(game.players.size() == 0, "bots spawned with zero humans")

	# 2. Add 1 human -> sync_bots spawns 2 bots and starts active match.
	game.players[101] = game._initial_player(0)
	game._place_player_at_free_spawn(game.players[101], 101)
	BotAI.sync_bots(game)
	check(BotAI.bot_count(game) == 2, "expected 2 bots after sync")
	check(game.players.size() == 3, "expected 3 total tanks")
	check(game.active_match, "match should be active with human + bots")

	# 3. Bots move and stay unblocked over 90 ticks (3 seconds).
	var start_pos: Dictionary = {}
	for id in game.players.keys():
		if int(id) < 0:
			start_pos[id] = Vector2(game.players[id]["p"])
			game.players[id]["shield"] = 0.0
	game.players[101]["shield"] = 0.0
	ticks(90)
	var moved_any: bool = false
	for id in start_pos.keys():
		var p: Vector2 = Vector2(game.players[id]["p"])
		check(not game._position_blocked(p, int(id)), "bot entered blocked position")
		if p.distance_to(start_pos[id]) > 1.5:
			moved_any = true
	check(moved_any, "bots did not move during 3s simulation")

	# 4. Bot with clear LOS aims and fires at human target.
	game.shells.clear()
	game.bot_target_count = 1
	BotAI.sync_bots(game)
	check(BotAI.bot_count(game) == 1, "sync_bots failed to scale down to 1")
	var bot_id: int = -1
	for id in game.players.keys():
		if int(id) < 0:
			bot_id = int(id)
	game.players[101]["p"] = Vector2(-4.0, -14.0)
	game.players[101]["hp"] = 100
	game.players[101]["shield"] = 0.0
	game.players[bot_id]["p"] = Vector2(4.0, -14.0)
	game.players[bot_id]["hp"] = 100
	game.players[bot_id]["shield"] = 0.0
	game.players[bot_id]["cd"] = 0.0
	game.bot_brains[bot_id]["reverse_t"] = 0.0
	var before_shell_id: int = game.next_shell_id
	ticks(60)
	check(game.next_shell_id > before_shell_id, "bot did not fire with clear line of sight")

	# 5. Rematch with bots requires only human votes.
	game._finish_match(101)
	check(game.finished_match, "match not finished")
	game.rematch_votes[101] = true
	check(game._all_humans_voted_rematch(), "human rematch vote should suffice with bots")

	# 6. Clearing last human clears all bots.
	game.players.erase(101)
	BotAI.sync_bots(game)
	check(game.players.is_empty(), "bots not cleared when last human left")
	check(not game.active_match, "match stayed active with zero players")

	print("BOT_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
