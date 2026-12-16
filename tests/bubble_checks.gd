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
	if not ok:
		failures.append(message)

func fresh() -> void:
	game.players.clear()
	game.shells.clear()
	game.active_match = true
	game.finished_match = false
	game.time_left = 300.0
	game._reset_bubbles()
	game.players[101] = game._initial_player(0)
	game.players[202] = game._initial_player(1)
	game.players[101]["p"] = Vector2(-4.0, -21.0)
	game.players[202]["p"] = Vector2(4.0, -21.0)
	for s in game.players.values():
		s["shield"] = 0.0
		s["input_ms"] = Time.get_ticks_msec()
	game.players[101]["yaw"] = -PI * 0.5
	game.players[101]["turret"] = -PI * 0.5

func ticks(count: int) -> void:
	for _i in range(count):
		for s in game.players.values():
			s["input_ms"] = Time.get_ticks_msec()
		game._server_tick(DT)

func run_checks() -> void:
	check(game.is_dedicated, "bubble_checks must run with -- --server")
	fresh()
	check(game.bubbles.size() == game._map_bubble_spots().size(), "expected configured number of arena bubbles")
	var has_mystery: bool = false
	for b in game.bubbles:
		check(not game._position_blocked(Vector2(b["pos"]), 0), "bubble spawned in blocked spot")
		if bool(b["mystery"]):
			has_mystery = true
	check(has_mystery, "expected at least 1 mystery bubble")
	var snap: Dictionary = game._make_snapshot()
	check(snap.get("b", []).size() == game.bubbles.size(), "snapshot should include all active bubbles")

	# 1. REPAIR (+35 HP, clamped to 100, tracks actual healed HP)
	game.players[101]["hp"] = 50
	game._apply_bubble_effect(101, "repair")
	check(int(game.players[101]["hp"]) == 85 and int(game.players[101]["healed"]) == 35, "repair should add 35 HP and track healed")
	game._apply_bubble_effect(101, "repair")
	check(int(game.players[101]["hp"]) == 100 and int(game.players[101]["healed"]) == 50, "repair should clamp at 100 HP and add only 15 healed")

	# 2. OVERDRIVE (faster speed + 0.40s fire cooldown + 6s expiry)
	fresh()
	game.players[101]["throttle"] = 1.0
	var x0: float = float(game.players[101]["p"].x)
	ticks(10)
	var normal_dist: float = float(game.players[101]["p"].x) - x0

	fresh()
	game._apply_bubble_effect(101, "overdrive")
	game.players[101]["throttle"] = 1.0
	x0 = float(game.players[101]["p"].x)
	ticks(10)
	var od_dist: float = float(game.players[101]["p"].x) - x0
	check(od_dist > normal_dist * 1.30, "overdrive did not boost move speed")
	game._fire_shell(101)
	check(absf(float(game.players[101]["cd"]) - 0.40) < 0.001, "overdrive did not lower fire cooldown to 0.40s")
	ticks(190)
	check(str(game.players[101]["fx"]) == "", "overdrive did not expire after 6s")

	# 3. POWER SHOT (50 dmg -> 2-shot kill)
	fresh()
	game._apply_bubble_effect(101, "power")
	game._fire_shell(101)
	check(int(game.shells[0]["dmg"]) == 50, "power shot shell should carry 50 damage")
	for _s in range(60):
		game._update_shells(DT)
		if game.shells.is_empty():
			break
	check(int(game.players[202]["hp"]) == 50, "first power shot should drop enemy to 50 HP")
	game._fire_shell(101)
	for _s in range(60):
		game._update_shells(DT)
		if game.shells.is_empty():
			break
	check(int(game.players[202]["hp"]) == 0 and int(game.players[101]["kills"]) == 1, "second power shot should kill enemy")

	# 4. SHIELD (4.0s protection blocks shell damage)
	fresh()
	game._apply_bubble_effect(202, "shield")
	check(float(game.players[202]["shield"]) >= 3.99, "shield bubble did not grant 4s shield")
	game._fire_shell(101)
	for _s in range(60):
		game._update_shells(DT)
		if game.shells.is_empty():
			break
	check(int(game.players[202]["hp"]) == 100, "shield bubble did not block shell damage")

	# 5. SLOW (0.60x move speed + 4s expiry)
	fresh()
	game._apply_bubble_effect(101, "slow")
	game.players[101]["throttle"] = 1.0
	x0 = float(game.players[101]["p"].x)
	ticks(10)
	var slow_dist: float = float(game.players[101]["p"].x) - x0
	check(slow_dist < normal_dist * 0.65 and slow_dist > normal_dist * 0.50, "slow nerf did not reduce speed to 60%")
	ticks(130)
	check(str(game.players[101]["fx"]) == "", "slow nerf did not expire after 4s")

	# 6. OVERHEAT (1.15s cooldown + 4s expiry)
	fresh()
	game._apply_bubble_effect(101, "overheat")
	game._fire_shell(101)
	check(absf(float(game.players[101]["cd"]) - 1.15) < 0.001, "overheat did not raise fire cooldown to 1.15s")
	ticks(130)
	check(str(game.players[101]["fx"]) == "", "overheat did not expire after 4s")

	# 7. Physical pickup + respawn timer (with new random position) + death clears active fx
	fresh()
	var side_bubble: Dictionary = game.bubbles[2]
	var old_bid: int = int(side_bubble["id"])
	var old_bpos: Vector2 = Vector2(side_bubble["pos"])
	game.players[101]["p"] = old_bpos
	ticks(1)
	check(not bool(side_bubble["active"]), "tank walking onto bubble did not collect it")
	game.players[101]["p"] = Vector2(-22.0, -21.0)
	ticks(365)
	check(bool(side_bubble["active"]) and int(side_bubble["id"]) != old_bid, "collected bubble did not respawn after 12s with new id")
	check(not game._position_blocked(Vector2(side_bubble["pos"]), 0), "respawned bubble is in a blocked spot")

	# Mystery pickup works
	fresh()
	var center_bubble: Dictionary = game.bubbles[0]
	game.players[101]["p"] = Vector2(center_bubble["pos"])
	ticks(1)
	check(not bool(center_bubble["active"]), "mystery bubble was not collected")

	# Death clears fx
	fresh()
	game._apply_bubble_effect(202, "overdrive")
	game._damage_tank(202, 101, Vector2(4.0, -21.0), 100)
	check(str(game.players[202]["fx"]) == "" and float(game.players[202]["fx_t"]) == 0.0, "death did not clear active bubble effect")

	print("BUBBLE_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
