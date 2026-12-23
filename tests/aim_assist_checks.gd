extends SceneTree
## Sprint 04 P7: unit checks for touch aim assist (cone, range, LOS, team/cloak/dead filter,
## scope >50% guard, OFF passthrough, friction + pull math) and per-class / proximity camera shake.

const AimAssist = preload("res://scripts/aim_assist.gd")
const MapData = preload("res://scripts/map_data.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")

var checks: int = 0
var failures: Array[String] = []


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _initialize() -> void:
	_test_cone_and_range()
	_test_filters()
	_test_los_real_map()
	_test_apply_assist()
	_test_camera_shake()
	print("AIM_ASSIST_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)


func _cand(id: int, pos: Vector2, alive: bool = true, team: int = 0, cloaked: bool = false) -> Dictionary:
	return {"id": id, "pos": pos, "alive": alive, "team": team, "cloaked": cloaked}


func _test_cone_and_range() -> void:
	var origin := Vector2.ZERO
	var aim_yaw: float = 0.0  # facing -Z (0, -1)
	var empty_map: Dictionary = {}
	var t0 := AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(2, Vector2(0, -15))], empty_map)
	check(int(t0.get("id", 0)) == 2, "0 deg enemy must be acquired")

	var a6 := deg_to_rad(6.0)
	var p6 := Vector2(-sin(a6), -cos(a6)) * 15.0
	var t6 := AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(2, p6)], empty_map)
	check(int(t6.get("id", 0)) == 2, "+6 deg enemy inside 8 deg cone must be acquired")

	var a75 := deg_to_rad(-7.5)
	var p75 := Vector2(-sin(a75), -cos(a75)) * 15.0
	var t75 := AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(2, p75)], empty_map)
	check(int(t75.get("id", 0)) == 2, "-7.5 deg enemy inside 8 deg cone must be acquired")

	var a95 := deg_to_rad(9.5)
	var p95 := Vector2(-sin(a95), -cos(a95)) * 15.0
	var t95 := AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(2, p95)], empty_map)
	check(t95.is_empty(), "+9.5 deg enemy outside 8 deg cone must be rejected")

	var a_neg15 := deg_to_rad(-15.0)
	var p15 := Vector2(-sin(a_neg15), -cos(a_neg15)) * 15.0
	var t15 := AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(2, p15)], empty_map)
	check(t15.is_empty(), "-15 deg enemy outside 8 deg cone must be rejected")

	var t_far := AimAssist.find_target(origin, aim_yaw, 20.0, 1, "ffa", 0, [_cand(2, Vector2(0, -25))], empty_map)
	check(t_far.is_empty(), "enemy beyond max_range must be rejected")

	var t_close := AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(2, Vector2(0, -0.4))], empty_map)
	check(t_close.is_empty(), "enemy closer than MIN_TARGET_DIST must be rejected")


func _test_filters() -> void:
	var origin := Vector2.ZERO
	var aim_yaw: float = 0.0
	var empty_map: Dictionary = {}
	# Self
	check(AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(1, Vector2(0, -10))], empty_map).is_empty(), "self must be ignored")
	# Dead
	check(AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(2, Vector2(0, -10), false)], empty_map).is_empty(), "dead enemy must be ignored")
	# Cloaked
	check(AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 0, [_cand(2, Vector2(0, -10), true, 0, true)], empty_map).is_empty(), "cloaked enemy must be ignored")
	# Teammate in TDM
	check(AimAssist.find_target(origin, aim_yaw, 30.0, 1, "tdm", 1, [_cand(2, Vector2(0, -10), true, 1)], empty_map, true).is_empty(), "teammate in TDM must be ignored")
	# Enemy in TDM
	check(int(AimAssist.find_target(origin, aim_yaw, 30.0, 1, "tdm", 1, [_cand(2, Vector2(0, -10), true, 2)], empty_map, true).get("id", 0)) == 2, "enemy in TDM must be acquired")
	# Same team number in FFA is still an enemy
	check(int(AimAssist.find_target(origin, aim_yaw, 30.0, 1, "ffa", 1, [_cand(2, Vector2(0, -10), true, 1)], empty_map, false).get("id", 0)) == 2, "FFA must ignore team numbers")
	# Forge teams vs Forge FFA
	check(AimAssist.find_target(origin, aim_yaw, 30.0, 1, "forge", 1, [_cand(2, Vector2(0, -10), true, 1)], empty_map, true).is_empty(), "Forge Teams must ignore teammates")
	check(int(AimAssist.find_target(origin, aim_yaw, 30.0, 1, "forge", 1, [_cand(2, Vector2(0, -10), true, 1)], empty_map, false).get("id", 0)) == 2, "Forge FFA must acquire all opponents")


func _test_los_real_map() -> void:
	var md: Dictionary = MapData.load_map()
	check(not md.is_empty(), "Labudovo Brdo map must load")
	if md.is_empty():
		return
	var open_found: bool = false
	var blocked_found: bool = false
	var open_a := Vector2.ZERO
	var open_b := Vector2.ZERO
	var blk_a := Vector2.ZERO
	var blk_b := Vector2.ZERO
	var spots: Array = md.get("candidate_spots", [])
	for i in range(0, mini(spots.size(), 180), 3):
		var a: Vector2 = spots[i]
		if MapData.circle_hits_map(md, a, 1.0):
			continue
		for j in range(i + 1, mini(spots.size(), 180), 3):
			var b: Vector2 = spots[j]
			var d: float = a.distance_to(b)
			if d < 10.0 or d > 28.0:
				continue
			if MapData.circle_hits_map(md, b, 1.0):
				continue
			var clear: bool = AimAssist.has_los(md, a, b)
			if clear and not open_found:
				open_found = true
				open_a = a
				open_b = b
			elif not clear and not blocked_found:
				var gy_diff: float = absf(MapData.get_ground_height(md, a) - MapData.get_ground_height(md, b))
				if gy_diff < 0.8:
					blocked_found = true
					blk_a = a
					blk_b = b
			if open_found and blocked_found:
				break
		if open_found and blocked_found:
			break
	check(open_found, "must find a real open LOS pair on Labudovo Brdo")
	check(blocked_found, "must find a real blocked LOS pair on Labudovo Brdo")
	if open_found:
		var yaw_open: float = atan2(-(open_b.x - open_a.x), -(open_b.y - open_a.y))
		var t_open := AimAssist.find_target(open_a, yaw_open, 35.0, 1, "ffa", 0, [_cand(2, open_b)], md)
		check(int(t_open.get("id", 0)) == 2, "open LOS target on real map must be acquired")
	if blocked_found:
		var yaw_blk: float = atan2(-(blk_b.x - blk_a.x), -(blk_b.y - blk_a.y))
		var t_blk := AimAssist.find_target(blk_a, yaw_blk, 35.0, 1, "ffa", 0, [_cand(2, blk_b)], md)
		check(t_blk.is_empty(), "target behind real map wall/building must be rejected")


func _test_apply_assist() -> void:
	var target := {"id": 2, "yaw": deg_to_rad(5.0), "err": deg_to_rad(5.0), "dist": 15.0}
	var cur: float = 0.0
	var raw_next: float = deg_to_rad(-2.0)  # moving away across cone
	# OFF must never change raw_next
	var off_res: float = AimAssist.apply_assist(cur, raw_next, 0.033, AimAssist.MODE_OFF, 0.0, target)
	check(is_equal_approx(off_res, raw_next), "MODE_OFF must not alter aim input")
	# Scope > 50% must never change raw_next
	var scoped_res: float = AimAssist.apply_assist(cur, raw_next, 0.033, AimAssist.MODE_MEDIUM, 0.51, target)
	check(is_equal_approx(scoped_res, raw_next), "scope > 50% must disable aim assist")
	# Scope == 50% still active
	var half_scoped: float = AimAssist.apply_assist(cur, raw_next, 0.033, AimAssist.MODE_MEDIUM, 0.50, target)
	check(not is_equal_approx(half_scoped, raw_next), "scope == 50% must still allow aim assist")
	# Empty target never changes raw_next
	check(is_equal_approx(AimAssist.apply_assist(cur, raw_next, 0.033, AimAssist.MODE_MEDIUM, 0.0, {}), raw_next), "empty target must not alter aim")
	# Holding steady: LOW pulls toward target, MEDIUM pulls stronger than LOW, neither overshoots
	var low_pull: float = AimAssist.apply_assist(cur, cur, 0.05, AimAssist.MODE_LOW, 0.0, target)
	var med_pull: float = AimAssist.apply_assist(cur, cur, 0.05, AimAssist.MODE_MEDIUM, 0.0, target)
	check(low_pull > 0.0 and low_pull < float(target["yaw"]), "LOW must pull gently without overshoot (got %.4f)" % low_pull)
	check(med_pull > low_pull and med_pull <= float(target["yaw"]), "MEDIUM must pull stronger than LOW without overshoot (low=%.4f med=%.4f)" % [low_pull, med_pull])
	# Turning past target: friction slows turning delta
	var turn_away := deg_to_rad(-10.0)
	var low_turn: float = AimAssist.apply_assist(cur, turn_away, 0.016, AimAssist.MODE_LOW, 0.0, target)
	var med_turn: float = AimAssist.apply_assist(cur, turn_away, 0.016, AimAssist.MODE_MEDIUM, 0.0, target)
	check(absf(low_turn) < absf(turn_away), "LOW friction must slow turn across target")
	check(absf(med_turn) < absf(low_turn), "MEDIUM friction must slow more than LOW")


func _test_camera_shake() -> void:
	check(AimAssist.shot_shake(TankClasses.CLASS_ARTILLERY, true, AimAssist.SHAKE_OFF) == 0.0, "SHAKE_OFF shot must be 0")
	check(AimAssist.hit_received_shake(TankClasses.CLASS_HEAVY, AimAssist.SHAKE_OFF) == 0.0, "SHAKE_OFF hit must be 0")
	check(AimAssist.explosion_shake(2.0, 28.0, 0.36, AimAssist.SHAKE_OFF) == 0.0, "SHAKE_OFF explosion must be 0")
	var med_low: float = AimAssist.shot_shake(TankClasses.CLASS_MEDIUM, false, AimAssist.SHAKE_LOW)
	var med_full: float = AimAssist.shot_shake(TankClasses.CLASS_MEDIUM, false, AimAssist.SHAKE_FULL)
	check(med_low > 0.0 and is_equal_approx(med_low, med_full * 0.45), "SHAKE_LOW must be 0.45x of SHAKE_FULL")
	var s_scout: float = AimAssist.shot_shake(TankClasses.CLASS_SCOUT, false, AimAssist.SHAKE_FULL)
	var s_med: float = AimAssist.shot_shake(TankClasses.CLASS_MEDIUM, false, AimAssist.SHAKE_FULL)
	var s_braw: float = AimAssist.shot_shake(TankClasses.CLASS_BRAWLER, false, AimAssist.SHAKE_FULL)
	var s_heavy: float = AimAssist.shot_shake(TankClasses.CLASS_HEAVY, false, AimAssist.SHAKE_FULL)
	var s_art: float = AimAssist.shot_shake(TankClasses.CLASS_ARTILLERY, false, AimAssist.SHAKE_FULL)
	check(s_scout < s_med and s_med < s_braw and s_braw < s_heavy and s_heavy < s_art, "per-class shake order SCOUT < MED < BRAWLER < HEAVY < ARTILLERY failed")
	check(AimAssist.shot_shake(TankClasses.CLASS_MEDIUM, true, AimAssist.SHAKE_FULL) > s_med, "powered shot must shake more than normal")
	var e_near: float = AimAssist.explosion_shake(3.0, 28.0, 0.36, AimAssist.SHAKE_FULL)
	var e_mid: float = AimAssist.explosion_shake(14.0, 28.0, 0.36, AimAssist.SHAKE_FULL)
	var e_far: float = AimAssist.explosion_shake(30.0, 28.0, 0.36, AimAssist.SHAKE_FULL)
	check(e_near > e_mid and e_mid > 0.0 and e_far == 0.0, "explosion shake must fall off with distance and hit 0 past max_dist")
	check(AimAssist.hit_received_shake(TankClasses.CLASS_ARTILLERY, AimAssist.SHAKE_FULL) > AimAssist.hit_received_shake(TankClasses.CLASS_SCOUT, AimAssist.SHAKE_FULL), "heavy/artillery hit received must shake more than scout")
