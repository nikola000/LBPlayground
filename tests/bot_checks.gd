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

	# 6. Difficulty profile scaling: EASY < NORMAL < HARD < INSANE.
	var p_easy: Dictionary = BotAI.DIFF_PROFILES[BotAI.DIFF_EASY]
	var p_norm: Dictionary = BotAI.DIFF_PROFILES[BotAI.DIFF_NORMAL]
	var p_hard: Dictionary = BotAI.DIFF_PROFILES[BotAI.DIFF_HARD]
	var p_ins: Dictionary = BotAI.DIFF_PROFILES[BotAI.DIFF_INSANE]
	check(float(p_easy["radar_range"]) < float(p_norm["radar_range"]) and float(p_norm["radar_range"]) < float(p_hard["radar_range"]), "radar_range should scale EASY < NORMAL < HARD")
	check(float(p_easy["coop"]) < float(p_norm["coop"]) and float(p_norm["coop"]) < float(p_hard["coop"]) and float(p_hard["coop"]) < float(p_ins["coop"]), "coop should scale EASY < NORMAL < HARD < INSANE")
	check(float(p_hard["lead_mult"]) >= 0.65 and bool(p_hard["use_ability"]) and bool(p_hard["dodge_shells"]) and bool(p_hard["shoot_barrels"]), "HARD profile must enable predictive lead, abilities, shell dodge, and barrel shots")

	# 7. Minimap awareness & Sniper CLOAK stealth respect.
	game.finished_match = false
	game.active_match = true
	game.game_mode = "ffa"
	game.minimap_enabled = true
	game.bot_difficulty = BotAI.DIFF_HARD
	game.players[101]["p"] = Vector2(35.0, 30.0)
	game.players[101]["hp"] = 100
	game.players[101]["shield"] = 0.0
	game.players[101]["fx"] = ""
	game.players[bot_id]["p"] = Vector2(-30.0, -25.0)
	game.players[bot_id]["hp"] = 100
	game.players[bot_id]["shield"] = 0.0
	var tgt_mmap: Dictionary = BotAI._select_target(game, bot_id, game.players[bot_id], Vector2(-30.0, -25.0), p_hard, "ffa", false, 30.0)
	check(int(tgt_mmap["id"]) == 101, "HARD bot should detect distant enemy via minimap when minimap_enabled=true")
	game.players[101]["fx"] = "cloak"
	var tgt_cloak: Dictionary = BotAI._select_target(game, bot_id, game.players[bot_id], Vector2(-30.0, -25.0), p_hard, "ffa", false, 30.0)
	check(int(tgt_cloak["id"]) == -1, "bot must respect Sniper CLOAK stealth and not see cloaked enemy")
	game.players[101]["fx"] = ""

	# 8. KOTH pre-rotation on HARD when koth_warned=true.
	game.game_mode = "koth"
	game.koth_warned = true
	game.koth_next_spot = Vector2(22.0, -18.0)
	game.capture_zone_pos = Vector2(-20.0, 18.0)
	var koth_goal: Dictionary = BotAI._choose_goal(game, bot_id, game.players[bot_id], game.bot_brains[bot_id], Vector2(-20.0, 18.0), p_hard, "koth", false, -1, 1e9, false, {}, DT)
	check(Vector2(koth_goal["goal"]).distance_to(Vector2(22.0, -18.0)) < 0.5, "HARD bot should pre-rotate to koth_next_spot on 5s warning")
	game.koth_warned = false

	# 9. CTF flag carrier escort & return + Team Ping + Friendly Fire hold.
	game.game_mode = "ctf"
	game.team_count = 2
	game.players[101]["team"] = 1
	game.players[bot_id]["team"] = 1
	game.ctf_cores = {
		1: {"home": Vector2(-30.0, 0.0), "pos": Vector2(-30.0, 0.0), "carrier": 0, "drop_t": 0.0},
		2: {"home": Vector2(30.0, 0.0), "pos": Vector2(10.0, 0.0), "carrier": bot_id, "drop_t": 0.0}
	}
	var ctf_carry_goal: Dictionary = BotAI._choose_goal(game, bot_id, game.players[bot_id], game.bot_brains[bot_id], Vector2(10.0, 0.0), p_hard, "ctf", true, -1, 1e9, false, {}, DT)
	check(Vector2(ctf_carry_goal["goal"]).distance_to(Vector2(-30.0, 0.0)) < 0.5, "CTF bot carrying enemy flag must sprint to own home base")

	BotAI.on_team_ping(game, 1, Vector2(14.0, 12.0))
	check(Vector2(game.bot_brains[bot_id]["ping_pos"]).distance_to(Vector2(14.0, 12.0)) < 0.1 and float(game.bot_brains[bot_id]["ping_t"]) > 5.0, "on_team_ping should register tactical ping on allied bots")

	# Friendly-fire line-of-fire safety check.
	game.friendly_fire = true
	game.players[101]["p"] = Vector2(0.0, -6.0)
	game.players[101]["hp"] = 100
	var ff_blocked: bool = BotAI._ally_in_line_of_fire(game, bot_id, Vector2(0.0, 0.0), Vector2(0.0, -1.0), 14.0)
	check(ff_blocked, "bot should detect teammate in line of fire when friendly_fire=true")
	game.friendly_fire = false

	# 10. Engineer bot activates Repair Pulse to heal wounded ally.
	game.game_mode = "tdm"
	game.players[bot_id]["class_idx"] = 8  # ENGINEER
	game.players[bot_id]["p"] = Vector2(0.0, 0.0)
	game.players[bot_id]["hp"] = 110
	game.players[bot_id]["dash_cd"] = 0.0
	game.players[bot_id]["dash_t"] = 0.0
	game.bot_brains[bot_id]["ability_think_t"] = 0.0
	game.players[101]["p"] = Vector2(4.0, 0.0)
	game.players[101]["hp"] = 45
	BotAI._consider_ability(game, bot_id, game.players[bot_id], game.bot_brains[bot_id], Vector2(0.0, 0.0), p_hard, "tdm", true, -1, 1e9, false, {})
	check(int(game.players[101]["hp"]) > 45 and float(game.players[bot_id]["dash_cd"]) > 0.0, "Engineer bot should trigger Repair Pulse to heal nearby wounded ally")

	# 11. MAX_BOTS supports 6+ bots, add_one_bot adds 1, per-bot difficulty overrides global, and 4 factions selectable in TDM.
	check(BotAI.MAX_BOTS >= 7, "MAX_BOTS should allow up to 7 bots (1 human + 7 bots = 8)")
	var added_ok: bool = game.RoomLobbyController.add_one_bot_in_bound_room(game)
	check(added_ok and BotAI.bot_count(game) == 2, "add_one_bot_in_bound_room should add 1 bot")
	var diff_ok: bool = game.RoomLobbyController.set_single_bot_difficulty_in_bound_room(game, bot_id, BotAI.DIFF_EASY)
	check(diff_ok and BotAI.get_bot_difficulty(game, game.players[bot_id]) == BotAI.DIFF_EASY, "per-bot difficulty should override room default")
	game.team_count = 2
	game.active_room_host_id = 101
	var pick_f4: bool = game.RoomLobbyController.set_player_team_in_bound_room(game, 101, 101, 4)
	check(pick_f4 and int(game.players[101]["team"]) == 4 and game.team_count == 4, "TDM player should be able to pick any of the 4 factions")

	# 12. Clearing last human clears all bots.
	game.players.erase(101)
	BotAI.sync_bots(game)
	check(game.players.is_empty(), "bots not cleared when last human left")
	check(not game.active_match, "match stayed active with zero players")

	print("BOT_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
