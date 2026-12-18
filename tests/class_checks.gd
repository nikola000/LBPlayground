extends SceneTree
## Tank class verification: Scout / Medium / Heavy HP, speed, fire cooldown,
## dash cooldown, repair cap, Heavy AoE splash, and respawn class switching.

var failures: Array[String] = []
var checks: int = 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func _initialize() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame

	var TC = game.TankClasses
	# 1. Medium matches legacy baseline 1:1
	check(TC.max_hp(TC.CLASS_MEDIUM) == 100, "medium max_hp != 100")
	check(absf(float(TC.get_def(TC.CLASS_MEDIUM)["move_speed"]) - game.MOVE_SPEED) < 0.001, "medium move_speed != MOVE_SPEED")
	check(TC.max_hp(TC.CLASS_SCOUT) == 85, "scout max_hp != 85")
	check(TC.max_hp(TC.CLASS_HEAVY) == 125, "heavy max_hp != 125")
	check(TC.hitbox_radius(TC.CLASS_SCOUT) < TC.hitbox_radius(TC.CLASS_MEDIUM) and TC.hitbox_radius(TC.CLASS_MEDIUM) < TC.hitbox_radius(TC.CLASS_HEAVY), "hitbox radius order wrong")
	check(TC.turret_turn_speed(TC.CLASS_HEAVY) > 0.0 and TC.turret_turn_speed(TC.CLASS_MEDIUM) == 0.0, "heavy turret slew cap missing")

	# 2. Movement speed: Scout > Medium > Heavy
	game.players.clear()
	game.shells.clear()
	game.active_match = true
	game.finished_match = false
	game.in_lobby = false
	var p_med: Dictionary = game._initial_player(0, TC.CLASS_MEDIUM)
	var p_sct: Dictionary = game._initial_player(1, TC.CLASS_SCOUT)
	var p_hvy: Dictionary = game._initial_player(2, TC.CLASS_HEAVY)
	p_med["p"] = Vector2(-4.0, 2.0)
	p_sct["p"] = Vector2(0.0, 2.0)
	p_hvy["p"] = Vector2(4.0, 2.0)
	for p in [p_med, p_sct, p_hvy]:
		p["yaw"] = 0.0
		p["turret"] = 0.0
		p["throttle"] = 1.0
		p["steer"] = 0.0
		p["shield"] = 0.0
		p["input_ms"] = Time.get_ticks_msec()
	game.players[1] = p_med
	game.players[2] = p_sct
	game.players[3] = p_hvy
	for _i in range(10):
		game._server_tick(1.0 / 30.0)
	var d_med: float = Vector2(game.players[1]["p"]).distance_to(Vector2(-4.0, 2.0))
	var d_sct: float = Vector2(game.players[2]["p"]).distance_to(Vector2(0.0, 2.0))
	var d_hvy: float = Vector2(game.players[3]["p"]).distance_to(Vector2(4.0, 2.0))
	check(d_sct > d_med + 0.3 and d_med > d_hvy + 0.3, "speed order wrong: sct=%.2f med=%.2f hvy=%.2f" % [d_sct, d_med, d_hvy])

	# 3. Repair bubble respects class max_hp (Heavy can heal above 100 up to 125; Scout caps at 85)
	game.players[3]["hp"] = 100
	game._apply_bubble_effect(3, "repair")
	check(int(game.players[3]["hp"]) == 125, "heavy repair did not cap at 125 (got %d)" % int(game.players[3]["hp"]))
	game.players[2]["hp"] = 60
	game._apply_bubble_effect(2, "repair")
	check(int(game.players[2]["hp"]) == 85, "scout repair did not cap at 85 (got %d)" % int(game.players[2]["hp"]))

	# 4. Fire cooldown & damage per class
	game.players[2]["cd"] = 0.0
	game.players[3]["cd"] = 0.0
	game._fire_shell(2)
	game._fire_shell(3)
	check(float(game.players[2]["cd"]) < float(game.players[3]["cd"]), "scout cd should be faster than heavy")
	check(game.shells.size() == 2 and int(game.shells[0]["dmg"]) == 26 and int(game.shells[1]["dmg"]) == 42, "shell damage mismatch")

	# 4b. Heavy turret slew is capped on server tick (cannot snap 180 deg in 1 tick)
	game.players[3]["turret"] = 0.0
	game.players[3]["aim"] = Vector2(0.0, 1.0)  # +Z (PI rad away from -Z)
	game.players[3]["input_ms"] = Time.get_ticks_msec()
	game._server_tick(1.0 / 30.0)
	check(absf(float(game.players[3]["turret"])) < 0.15, "heavy turret snapped too fast (yaw=%.3f)" % float(game.players[3]["turret"]))

	# 5. Heavy splash damages nearby bystander on direct hit
	game.shells.clear()
	game.players.clear()
	var shooter: Dictionary = game._initial_player(0, TC.CLASS_HEAVY)
	shooter["p"] = Vector2(-2.0, 4.5)
	shooter["turret"] = -PI * 0.5  # +X
	shooter["shield"] = 0.0
	var victim: Dictionary = game._initial_player(1, TC.CLASS_MEDIUM)
	victim["p"] = Vector2(2.0, 4.5)
	victim["shield"] = 0.0
	var bystander: Dictionary = game._initial_player(2, TC.CLASS_MEDIUM)
	bystander["p"] = Vector2(2.0, 6.2)  # 1.7 units away (< 2.1 splash radius)
	bystander["shield"] = 0.0
	game.players[10] = shooter
	game.players[11] = victim
	game.players[12] = bystander
	game._fire_shell(10)
	for _i in range(25):
		game._update_shells(1.0 / 30.0)
	check(int(game.players[11]["hp"]) == 58, "direct heavy hit should leave 58 HP (got %d)" % int(game.players[11]["hp"]))
	check(int(game.players[12]["hp"]) < 100, "heavy splash did not damage bystander (hp=%d)" % int(game.players[12]["hp"]))

	# 6. Pending class applies on respawn
	game.players[11]["pending_class_idx"] = TC.CLASS_HEAVY
	game._respawn(11)
	check(int(game.players[11]["class_idx"]) == TC.CLASS_HEAVY and int(game.players[11]["hp"]) == 125, "pending class did not apply on respawn")

	# 7. Snapshot encodes class_idx at index 24
	var snap: Dictionary = game._make_snapshot(false)
	var p11: Array = snap["p"][11]
	check(p11.size() > 24 and int(p11[24]) == TC.CLASS_HEAVY, "snapshot missing class_idx at index 24")

	print("CLASS_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
