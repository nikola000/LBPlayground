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
	check(TC.max_hp(TC.CLASS_HEAVY) == 135, "heavy max_hp != 135")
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

	# 3. Repair bubble respects class max_hp (Heavy can heal above 100 up to 135; Scout caps at 85)
	game.players[3]["hp"] = 110
	game._apply_bubble_effect(3, "repair")
	check(int(game.players[3]["hp"]) == 135, "heavy repair did not cap at 135 (got %d)" % int(game.players[3]["hp"]))
	game.players[2]["hp"] = 60
	game._apply_bubble_effect(2, "repair")
	check(int(game.players[2]["hp"]) == 85, "scout repair did not cap at 85 (got %d)" % int(game.players[2]["hp"]))

	# 4. Fire cooldown & damage per class
	game.players[2]["cd"] = 0.0
	game.players[3]["cd"] = 0.0
	game._fire_shell(2)
	game._fire_shell(3)
	check(float(game.players[2]["cd"]) < float(game.players[3]["cd"]), "scout cd should be faster than heavy")
	check(game.shells.size() == 2 and int(game.shells[0]["dmg"]) == 26 and int(game.shells[1]["dmg"]) == 45, "shell damage mismatch")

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
	check(int(game.players[11]["hp"]) == 55, "direct heavy hit should leave 55 HP (got %d)" % int(game.players[11]["hp"]))
	check(int(game.players[12]["hp"]) < 100, "heavy splash did not damage bystander (hp=%d)" % int(game.players[12]["hp"]))

	# 6. Pending class applies on respawn
	game.players[11]["pending_class_idx"] = TC.CLASS_HEAVY
	game._respawn(11)
	check(int(game.players[11]["class_idx"]) == TC.CLASS_HEAVY and int(game.players[11]["hp"]) == 135, "pending class did not apply on respawn")

	# 7. Snapshot encodes class_idx at index 24
	var snap: Dictionary = game._make_snapshot(false)
	var p11: Array = snap["p"][11]
	check(p11.size() > 24 and int(p11[24]) == TC.CLASS_HEAVY, "snapshot missing class_idx at index 24")

	# 8. All 9 classes defined with valid thumbs, roles & range tiers
	check(TC.CLASS_COUNT == 9, "expected 9 classes (got %d)" % TC.CLASS_COUNT)
	check(TC.max_hp(TC.CLASS_SNIPER) == 75 and float(TC.get_def(TC.CLASS_SNIPER)["shell_speed"]) == 38.0 and TC.shell_range(TC.CLASS_SNIPER) >= 55.0, "sniper stats/range wrong")

	# 9. Brawler fires 3 spread pellets with short 16m range
	game.shells.clear()
	game.players.clear()
	var brw: Dictionary = game._initial_player(0, TC.CLASS_BRAWLER)
	brw["p"] = Vector2(0.0, 4.5)
	brw["turret"] = 0.0
	game.players[20] = brw
	game._fire_shell(20)
	check(game.shells.size() == 3 and int(game.shells[0]["dmg"]) == 18 and absf(float(game.shells[0]["life"]) - 0.80) < 0.01, "brawler 3-pellet burst failed (count=%d)" % game.shells.size())

	# 10. Artillery fires long-range 50m siege mortar with 2.6m splash
	game.shells.clear()
	var art: Dictionary = game._initial_player(1, TC.CLASS_ARTILLERY)
	art["p"] = Vector2(0.0, 4.5)
	art["turret"] = 0.0
	game.players[21] = art
	game._fire_shell(21)
	check(game.shells.size() == 1 and int(game.shells[0]["dmg"]) == 44 and absf(float(game.shells[0]["splash"]) - 2.6) < 0.01 and TC.shell_range(TC.CLASS_ARTILLERY) >= 49.5, "artillery siege mortar shell failed")

	# 11. Ricochet shell bounces off arena boundary wall and gains +14 bonus damage
	game.shells.clear()
	var ric: Dictionary = game._initial_player(2, TC.CLASS_RICOCHET)
	ric["p"] = Vector2(0.0, 4.5)
	ric["turret"] = 0.0
	game.players[22] = ric
	game._fire_shell(22)
	check(game.shells.size() == 1 and int(game.shells[0]["bounces"]) == 1 and int(game.shells[0]["dmg"]) == 30, "ricochet initial shell wrong")
	# Place right next to east arena wall heading +X to trigger a deterministic bounce
	var half_x: float = float(game.map_data.get("half_x", 60.0))
	game.shells[0]["p"] = Vector2(half_x - 0.5, 4.5)
	game.shells[0]["dir"] = Vector2(1.0, 0.0)
	game._update_shells(1.0 / 30.0)
	check(game.shells.size() == 1 and int(game.shells[0]["bounces"]) == 0 and int(game.shells[0]["dmg"]) == 44 and float(Vector2(game.shells[0]["dir"]).x) < 0.0, "ricochet bounce/bonus failed")

	# 12. Sapper dash drops proximity mines (capped at 2) and detonates on hostile
	game.mines.clear()
	game.players.clear()
	var sap: Dictionary = game._initial_player(0, TC.CLASS_SAPPER)
	sap["p"] = Vector2(-4.0, 4.5)
	sap["shield"] = 0.0
	var foe: Dictionary = game._initial_player(1, TC.CLASS_MEDIUM)
	foe["p"] = Vector2(4.0, 4.5)
	foe["shield"] = 0.0
	game.players[30] = sap
	game.players[31] = foe
	game._drop_sapper_mine(30, Vector2(0.0, 4.5))
	game._drop_sapper_mine(30, Vector2(1.0, 4.5))
	game._drop_sapper_mine(30, Vector2(3.5, 4.5))
	check(game.mines.size() == 2, "sapper mine cap failed (got %d)" % game.mines.size())
	# Arm mines and step onto mine at (3.5, 4.5)
	for m in game.mines:
		m["arm"] = 0.0
	game._update_mines(1.0 / 30.0)
	check(int(game.players[31]["hp"]) == 55 and game.mines.size() == 1, "sapper mine detonation failed (hp=%d mines=%d)" % [int(game.players[31]["hp"]), game.mines.size()])

	# 13. Engineer dash repair pulse heals self (+14) and friendly ally (+14), not hostile
	game.players.clear()
	game.game_mode = "tdm"
	var eng: Dictionary = game._initial_player(0, TC.CLASS_ENGINEER)
	eng["p"] = Vector2(0.0, 4.5)
	eng["hp"] = 80
	eng["team"] = 1
	var ally: Dictionary = game._initial_player(1, TC.CLASS_MEDIUM)
	ally["p"] = Vector2(2.0, 4.5)
	ally["hp"] = 70
	ally["team"] = 1
	var enemy: Dictionary = game._initial_player(2, TC.CLASS_MEDIUM)
	enemy["p"] = Vector2(2.0, 5.0)
	enemy["hp"] = 70
	enemy["team"] = 2
	game.players[40] = eng
	game.players[41] = ally
	game.players[42] = enemy
	game._trigger_engineer_heal(40, Vector2(0.0, 4.5))
	check(int(game.players[40]["hp"]) == 94 and int(game.players[41]["hp"]) == 84 and int(game.players[42]["hp"]) == 70, "engineer heal pulse failed")

	print("CLASS_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
