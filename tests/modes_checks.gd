extends SceneTree
## Headless verification of all 10 game modes, room mutators, Supply Drop, and Post-Match MVPs.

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
	if not ok:
		failures.append(message)

func run_checks() -> void:
	check(game.is_dedicated, "modes test must run with -- --server")
	var MS = game.ModeSystem
	var TC = game.TankClasses
	check(MS.MODES.size() == 11, "expected 11 modes, got %d" % MS.MODES.size())

	# 1. Verify all 11 modes initialize, tick, and serialize snapshots cleanly
	var room = game._create_room_internal(101, true, "ffa", 0, "normal", true)
	check(room != null and room.in_lobby, "custom room with start_in_lobby=true must open in lobby")
	for pid in [101, 102, 103, 104]:
		check(game._admit_peer_to_room(pid, room, "P%d" % pid, pid % 8, 0), "admit peer %d failed" % pid)
	check(room.in_lobby and not room.active_match, "room in lobby should not auto-start match")

	for m in MS.MODES:
		game._bind_room(room)
		game.game_mode = m
		game.match_length = "short"
		game.class_rule = "all"
		game.friendly_fire = false
		game.sudden_death_enabled = true
		game._start_round(false)
		check(game.active_match and not game.finished_match, "mode %s should start active" % m)
		check(is_equal_approx(game.time_left, 120.0), "short match length should be 120s in %s" % m)
		if m == "instagib":
			check(int(game.players[101]["hp"]) == 1, "instagib must set hp=1")
		elif m == "forge":
			check(int(game.players[101].get("up", 0)) == game.UpgradeSystem.START_POINTS, "forge must start with 5 UP")
		elif m == "evolution":
			check(int(game.players[101]["class_idx"]) == 0, "evolution must start at class 0")
		elif m == "juggernaut":
			check(game.boss_id != 0 and game.players.has(game.boss_id), "juggernaut must assign boss")
			var b_cls: int = int(game.players[game.boss_id]["class_idx"])
			check(int(game.players[game.boss_id]["hp"]) == int(round(float(TC.max_hp(b_cls)) * 3.0)), "boss must have 3x HP")
		elif m == "ctf":
			check(game.ctf_cores.has(1) and game.ctf_cores.has(2), "ctf must spawn both team cores")
		elif m == "vip":
			check(int(game.vip_ids.get(1, 0)) != 0 and int(game.vip_ids.get(2, 0)) != 0, "vip must assign both VIPs")
		game._unbind_room(room)
		for _t in range(15):
			game._server_tick(DT)
		game._bind_room(room)
		var full_snap: Dictionary = game._make_snapshot(true, true)
		var slim_snap: Dictionary = game._make_snapshot(false, false)
		check(str(full_snap.get("mode", "")) == m, "full snapshot mode mismatch for %s" % m)
		check(slim_snap.has("p"), "slim snapshot missing players for %s" % m)
		if m == "forge":
			check(full_snap.has("fg") and full_snap["fg"].has(101), "forge snapshot must include fg upgrade state")
		else:
			check(not full_snap.has("fg"), "non-forge snapshot should not include fg key for %s" % m)
		game._unbind_room(room)

	# 2. Verify Evolution upgrade on kill
	game._bind_room(room)
	game.game_mode = "evolution"
	game._start_round(false)
	game.players[102]["shield"] = 0.0
	game._damage_tank(102, 101, Vector2(game.players[102]["p"]), 999)
	check(int(game.players[101]["class_idx"]) == 1, "evolution kill must advance killer to class 1")

	# 3. Verify Class Rule (Snipers Only) + Sudden Death on tie
	game.game_mode = "ffa"
	game.class_rule = "sniper"
	game.sudden_death_enabled = true
	game._start_round(false)
	check(int(game.players[101]["class_idx"]) == TC.CLASS_SNIPER, "sniper class rule must force CLASS_SNIPER")
	game.time_left = 0.0
	game._finish_time_limit()
	check(game.sudden_death_active and not game.finished_match, "tie at 0:00 should trigger Sudden Death")
	check(int(game.players[101]["hp"]) == 1, "Sudden Death should drop alive players to 1 HP")
	game.players[102]["shield"] = 0.0
	game._damage_tank(102, 101, Vector2(game.players[102]["p"]), 1)
	check(game.finished_match and game.winner_id == 101, "Sudden Death kill should immediately win match")

	# 4. Verify Supply Drop & Post-Match MVP Awards
	game.class_rule = "all"
	game._start_round(false)
	game.supply_drop_next_t = 0.01
	MS._update_supply_drop(game, 0.05)
	check(str(game.supply_drop.get("state", "")) == "incoming", "supply drop should enter incoming state")
	MS._update_supply_drop(game, 5.5)
	check(str(game.supply_drop.get("state", "")) == "active", "supply drop should land and become active")
	game.players[101]["p"] = Vector2(game.supply_drop["pos"])
	game.players[101]["hp"] = 20
	MS._update_supply_drop(game, 0.05)
	check(game.supply_drop.is_empty() and str(game.players[101]["fx"]) == "overdrive", "supply drop pickup should grant overdrive and clear crate")
	game.players[101]["best_streak"] = 4
	game.players[101]["longest_kill_m"] = 28.0
	var mvps: Array = MS.compute_mvp_awards(game)
	check(mvps.size() >= 2, "compute_mvp_awards should produce awards, got %d" % mvps.size())
	game._unbind_room(room)

	print("MODES_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
