extends RefCounted
## Server-authoritative AI bot controller for LBTanks.
## Bots live in `host.players` under negative peer IDs (-1, -2, ...) and obey
## the exact same movement, collision, projectile, bubble, damage, and respawn rules.

const MapData = preload("res://scripts/map_data.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")
const CoverSystem = preload("res://scripts/cover_system.gd")
const UpgradeSystem = preload("res://scripts/upgrade_system.gd")

const BOT_NAMES: Array[String] = [
	"BOT Alpha", "BOT Bravo", "BOT Charlie", "BOT Delta", "BOT Echo", "BOT Foxtrot"
]
const MAX_BOTS: int = 4
const POSITIVE_BUBBLES: Array[String] = ["repair", "overdrive", "power", "shield"]

const DIFF_EASY: int = 0
const DIFF_NORMAL: int = 1
const DIFF_HARD: int = 2
const DIFF_INSANE: int = 3
const DIFF_NAMES: Array[String] = ["EASY", "NORMAL", "HARD", "INSANE"]
const DIFF_PROFILES: Array[Dictionary] = [
	{
		"aim_rate": 1.9, "wobble": 0.16, "lead_mult": 0.0, "fire_arc": 0.14,
		"fire_pause_min": 0.45, "fire_pause_max": 0.95, "los_range": 34.0,
		"throttle_mult": 0.72, "chase_bubbles": false, "use_dash": false
	},
	{
		"aim_rate": 3.0, "wobble": 0.095, "lead_mult": 0.22, "fire_arc": 0.17,
		"fire_pause_min": 0.14, "fire_pause_max": 0.34, "los_range": 40.0,
		"throttle_mult": 0.88, "chase_bubbles": true, "use_dash": false
	},
	{
		"aim_rate": 4.0, "wobble": 0.055, "lead_mult": 0.42, "fire_arc": 0.20,
		"fire_pause_min": 0.0, "fire_pause_max": 0.0, "los_range": 46.0,
		"throttle_mult": 1.0, "chase_bubbles": true, "use_dash": false
	},
	{
		"aim_rate": 5.8, "wobble": 0.018, "lead_mult": 0.72, "fire_arc": 0.24,
		"fire_pause_min": 0.0, "fire_pause_max": 0.0, "los_range": 54.0,
		"throttle_mult": 1.0, "chase_bubbles": true, "use_dash": true
	}
]


static func clamp_difficulty(diff: int) -> int:
	return clampi(diff, DIFF_EASY, DIFF_INSANE)


static func diff_label(diff: int) -> String:
	return DIFF_NAMES[clamp_difficulty(diff)]


static func get_profile(host: Node) -> Dictionary:
	var d: int = clamp_difficulty(int(host.get("bot_difficulty"))) if host != null else DIFF_HARD
	return DIFF_PROFILES[d]


static func is_bot(id: int) -> bool:
	return id < 0


static func human_count(host: Node) -> int:
	var count: int = 0
	for id in host.players.keys():
		if int(id) > 0:
			count += 1
	return count


static func bot_count(host: Node) -> int:
	var count: int = 0
	for id in host.players.keys():
		if int(id) < 0:
			count += 1
	return count


static func clear_bots(host: Node) -> void:
	var removed: bool = false
	for id in host.players.keys():
		if int(id) < 0:
			_remove_bot(host, int(id))
			removed = true
	host.bot_brains.clear()
	if removed and host.players.size() < 2:
		host.active_match = false
		host.finished_match = false
		host.winner_id = 0
		host.time_left = host.ROUND_LENGTH
		host.rematch_votes.clear()


static func sync_bots(host: Node) -> bool:
	if not host.is_dedicated:
		return false
	var humans: int = human_count(host)
	if humans <= 0:
		var had_bots: bool = bot_count(host) > 0
		if had_bots:
			clear_bots(host)
		return had_bots
	var target: int = clampi(int(host.bot_target_count), 0, mini(MAX_BOTS, host.MAX_CLIENTS - humans))
	var changed: bool = false
	var cur_bots: Array[int] = []
	for id in host.players.keys():
		if int(id) < 0:
			cur_bots.append(int(id))
	cur_bots.sort()  # e.g. [-3, -2, -1]
	# Remove excess bots (most negative IDs first).
	while cur_bots.size() > target:
		var drop_id: int = cur_bots.pop_front()
		_remove_bot(host, drop_id)
		changed = true
	# Add missing bots.
	var next_neg: int = -1
	while cur_bots.size() < target:
		while host.players.has(next_neg):
			next_neg -= 1
		var slot: int = host._available_slot()
		if slot == -1:
			break
		var bot_class: int = host.bubble_rng.randi_range(0, TankClasses.CLASS_COUNT - 1) if host.get("bubble_rng") != null else ((absi(next_neg) - 1) % TankClasses.CLASS_COUNT)
		var fresh: Dictionary = host._initial_player(slot, bot_class)
		fresh["is_bot"] = true
		fresh["ping_ms"] = 0
		fresh["name"] = BOT_NAMES[(absi(next_neg) - 1) % BOT_NAMES.size()]
		fresh["input_ms"] = Time.get_ticks_msec()
		if not host._place_player_at_free_spawn(fresh, next_neg):
			break
		if UpgradeSystem.is_forge(host):
			UpgradeSystem.init_player(fresh, true)
		host.players[next_neg] = fresh
		if UpgradeSystem.is_forge(host):
			UpgradeSystem.bot_spend_points(host, next_neg)
		host.bot_brains[next_neg] = _new_brain(fresh["p"], float(fresh["turret"]), next_neg)
		cur_bots.append(next_neg)
		changed = true
		print("BOT_JOIN id=%d slot=%d name=%s clients=%d" % [next_neg, slot, fresh["name"], host.players.size()])
	if host.players.size() >= 2 and not host.active_match and not host.finished_match and not host.in_lobby:
		host._start_round(true)
		return true
	if changed and host.game_mode != "ffa":
		host.ModeSystem.rebalance_teams(host)
	if host.players.size() < 2 and (host.active_match or host.finished_match):
		host.active_match = false
		host.finished_match = false
		host.winner_id = 0
		host.time_left = host.ROUND_LENGTH
		host.rematch_votes.clear()
		changed = true
	if changed:
		host._send_lifecycle()
	return changed


static func remove_bot(host: Node, bot_id: int) -> void:
	_remove_bot(host, bot_id)


static func _remove_bot(host: Node, bot_id: int) -> void:
	var departing: Dictionary = host.players.get(bot_id, {})
	host.players.erase(bot_id)
	host.rematch_votes.erase(bot_id)
	host.lobby_ready.erase(bot_id)
	host.bot_brains.erase(bot_id)
	for i in range(host.shells.size() - 1, -1, -1):
		if int(host.shells[i]["owner"]) == bot_id:
			host.shells.remove_at(i)
	for i in range(host.mines.size() - 1, -1, -1):
		if int(host.mines[i].get("owner", 0)) == bot_id:
			host.mines.remove_at(i)
	for tm_k in host.ctf_cores.keys():
		if int(host.ctf_cores[tm_k].get("carrier", 0)) == bot_id:
			host.ctf_cores[tm_k]["carrier"] = 0
			host.ctf_cores[tm_k]["pos"] = Vector2(departing.get("p", host.ctf_cores[tm_k].get("home", Vector2.ZERO)))
			host.ctf_cores[tm_k]["drop_t"] = host.ModeSystem.CTF_DROP_RETURN_SECONDS
	if int(host.boss_id) == bot_id:
		host.boss_id = 0
	for v_tm in host.vip_ids.keys():
		if int(host.vip_ids[v_tm]) == bot_id:
			host.vip_ids[v_tm] = 0
	print("BOT_LEFT id=%d clients=%d" % [bot_id, host.players.size()])


static func _new_brain(pos: Vector2, turret_yaw: float, seed_id: int) -> Dictionary:
	return {
		"waypoint": pos,
		"has_wp": false,
		"repath_t": 0.2,
		"strafe_dir": 1.0 if (absi(seed_id) % 2 == 0) else -1.0,
		"strafe_t": 2.2,
		"stuck_t": 0.0,
		"last_pos": pos,
		"reverse_t": 0.0,
		"reverse_turn": 1.0,
		"aim_yaw": turret_yaw,
		"wobble_t": float(absi(seed_id)) * 1.7,
		"fire_delay_t": 0.0
	}


static func update_bots(host: Node, delta: float) -> void:
	var now_ms: int = Time.get_ticks_msec()
	for id in host.players.keys():
		if int(id) >= 0:
			continue
		var bot_id: int = int(id)
		var s: Dictionary = host.players[bot_id]
		s["input_ms"] = now_ms
		if int(s["hp"]) <= 0:
			s["throttle"] = 0.0
			s["steer"] = 0.0
			s["fire"] = false
			continue
		if not host.bot_brains.has(bot_id):
			host.bot_brains[bot_id] = _new_brain(Vector2(s["p"]), float(s["turret"]), bot_id)
		var brain: Dictionary = host.bot_brains[bot_id]
		_tick_bot(host, bot_id, s, brain, delta)


static func _tick_bot(host: Node, bot_id: int, s: Dictionary, brain: Dictionary, delta: float) -> void:
	var p: Vector2 = Vector2(s["p"])
	var yaw: float = float(s["yaw"])
	var prof: Dictionary = get_profile(host)
	var los_range: float = float(prof["los_range"])
	var throttle_mult: float = float(prof["throttle_mult"])
	var chase_bubbles: bool = bool(prof["chase_bubbles"])
	var use_dash: bool = bool(prof["use_dash"])
	brain["wobble_t"] = float(brain["wobble_t"]) + delta
	brain["fire_delay_t"] = maxf(0.0, float(brain.get("fire_delay_t", 0.0)) - delta)
	brain["strafe_t"] = float(brain["strafe_t"]) - delta
	if float(brain["strafe_t"]) <= 0.0:
		brain["strafe_dir"] = -float(brain["strafe_dir"])
		brain["strafe_t"] = host.bubble_rng.randf_range(1.8, 3.6)

	# Stuck detection & short reverse recovery.
	if float(brain["reverse_t"]) > 0.0:
		brain["reverse_t"] = maxf(0.0, float(brain["reverse_t"]) - delta)
		s["throttle"] = -0.85
		s["steer"] = float(brain["reverse_turn"])
	else:
		brain["stuck_t"] = float(brain["stuck_t"]) + delta
		if float(brain["stuck_t"]) >= 1.1:
			var moved: float = p.distance_to(Vector2(brain["last_pos"]))
			brain["last_pos"] = p
			brain["stuck_t"] = 0.0
			if moved < 0.85:
				brain["reverse_t"] = 0.65
				brain["reverse_turn"] = 1.0 if host.bubble_rng.randf() > 0.5 else -1.0
				brain["has_wp"] = false
				s["throttle"] = -0.85
				s["steer"] = float(brain["reverse_turn"])
				_aim_and_fire(host, bot_id, s, brain, delta, -1, 1e9, false)
				return

	# Find nearest living enemy and check LOS.
	var enemy_id: int = -1
	var enemy_dist: float = 1e9
	var enemy_los: bool = false
	for oid in host.players.keys():
		if int(oid) == bot_id:
			continue
		var os: Dictionary = host.players[oid]
		if int(os["hp"]) <= 0:
			continue
		if not _is_hostile(host, bot_id, int(oid)):
			continue
		var d: float = p.distance_to(Vector2(os["p"]))
		var los: bool = d < los_range and _has_los(host.map_data, p, Vector2(os["p"]))
		var better: bool = false
		if enemy_id == -1:
			better = true
		elif los and not enemy_los and d < (los_range - 4.0):
			better = true
		elif los == enemy_los and d < enemy_dist:
			better = true
		if better:
			enemy_id = int(oid)
			enemy_dist = d
			enemy_los = los

	# Pick movement goal: low-HP repair > nearby buff > combat positioning > patrol waypoint.
	var goal: Vector2 = p
	var has_goal: bool = false
	var hp: int = int(s["hp"])
	var bubble_pos: Variant = _find_bubble_goal(host, p, hp < 55) if chase_bubbles else null
	var mode_str: String = str(host.get("game_mode"))
	var sd_dict: Dictionary = host.get("supply_drop") if host.get("supply_drop") is Dictionary else {}
	if not sd_dict.is_empty() and str(sd_dict.get("state", "")) == "active" and p.distance_to(Vector2(sd_dict["pos"])) < 38.0:
		goal = Vector2(sd_dict["pos"])
		has_goal = true
	elif mode_str == "lts" and p.distance_to(Vector2(host.capture_zone_pos)) > maxf(4.0, float(host.lts_ring_radius) - 5.0):
		goal = Vector2(host.capture_zone_pos)
		has_goal = true
	elif bubble_pos != null:
		goal = Vector2(bubble_pos)
		has_goal = true
	elif (mode_str == "capture" or mode_str == "koth") and p.distance_to(Vector2(host.capture_zone_pos)) > 7.5 and (enemy_id == -1 or enemy_dist > 22.0):
		goal = Vector2(host.capture_zone_pos)
		has_goal = true
	elif mode_str == "ctf" and not (host.ctf_cores as Dictionary).is_empty():
		var my_tm: int = int(s.get("team", 1))
		var en_tm: int = 2 if my_tm == 1 else 1
		if host.ctf_cores.has(en_tm) and int(host.ctf_cores[en_tm].get("carrier", 0)) == bot_id:
			goal = Vector2(host.ctf_cores[my_tm]["home"])
			has_goal = true
		elif host.ctf_cores.has(en_tm) and (enemy_id == -1 or enemy_dist > 20.0):
			goal = Vector2(host.ctf_cores[en_tm]["pos"])
			has_goal = true
	elif enemy_id != -1 and enemy_dist < 52.0:
		var ep: Vector2 = Vector2(host.players[enemy_id]["p"])
		var to_enemy: Vector2 = ep - p
		var dir_to: Vector2 = to_enemy.normalized() if to_enemy.length_squared() > 0.01 else Vector2(0, -1)
		if enemy_dist > 23.0 or not enemy_los:
			goal = ep
		elif enemy_dist < 11.0:
			goal = p - dir_to * 10.0 + Vector2(-dir_to.y, dir_to.x) * float(brain["strafe_dir"]) * 6.0
		else:
			var side := Vector2(-dir_to.y, dir_to.x) * float(brain["strafe_dir"])
			goal = p + side * 12.0 + dir_to * 2.5
		has_goal = true
	else:
		brain["repath_t"] = float(brain["repath_t"]) - delta
		var wp: Vector2 = Vector2(brain["waypoint"])
		if not bool(brain["has_wp"]) or float(brain["repath_t"]) <= 0.0 or p.distance_to(wp) < 4.5:
			wp = _pick_waypoint(host, p, enemy_id)
			brain["waypoint"] = wp
			brain["has_wp"] = true
			brain["repath_t"] = host.bubble_rng.randf_range(4.0, 7.5)
		goal = wp
		has_goal = true

	if has_goal and float(brain["reverse_t"]) <= 0.0:
		_steer_toward(host, s, p, yaw, goal, throttle_mult)

	if use_dash and float(s.get("dash_cd", 0.0)) <= 0.0 and float(s.get("dash_t", 0.0)) <= 0.0 and enemy_id != -1:
		var incoming_threat: bool = false
		for sh in host.shells:
			if int(sh.get("owner", 0)) == bot_id:
				continue
			var sp: Vector2 = Vector2(sh["p"])
			var sv: Vector2 = Vector2(sh["v"])
			var to_bot: Vector2 = p - sp
			if to_bot.length_squared() < 121.0 and sv.length_squared() > 1.0 and to_bot.normalized().dot(sv.normalized()) > 0.85:
				incoming_threat = true
				break
		if incoming_threat or (hp < 45 and enemy_dist < 22.0):
			var cdef: Dictionary = TankClasses.get_def(int(s.get("class_idx", 0)))
			s["dash_t"] = host.DASH_DURATION
			if UpgradeSystem.is_forge(host):
				s["dash_cd"] = UpgradeSystem.dash_cooldown(s)
				UpgradeSystem.on_dash_triggered(s)
			else:
				s["dash_cd"] = float(cdef["dash_cd"])
			host._room_combat_event(4, p, bot_id)

	_aim_and_fire(host, bot_id, s, brain, delta, enemy_id, enemy_dist, enemy_los, prof)


static func _is_hostile(host: Node, id_a: int, id_b: int) -> bool:
	return host.ModeSystem.are_hostile(host, id_a, id_b, false)


static func _find_bubble_goal(host: Node, p: Vector2, urgent_heal: bool) -> Variant:
	var best_pos: Variant = null
	var best_dist: float = 48.0 if urgent_heal else 20.0
	for b in host.bubbles:
		if not bool(b.get("active", false)):
			continue
		var kind: String = str(b.get("kind", ""))
		if urgent_heal:
			if kind != "repair" and kind != "shield":
				continue
		else:
			if not POSITIVE_BUBBLES.has(kind):
				continue
		var bp: Vector2 = Vector2(b["pos"])
		var d: float = p.distance_to(bp)
		if d < best_dist:
			best_dist = d
			best_pos = bp
	return best_pos


static func _pick_waypoint(host: Node, p: Vector2, enemy_id: int) -> Vector2:
	var pool: Array = host.map_data.get("candidate_spots", [])
	if pool.is_empty():
		pool = host._map_spawns()
	if pool.is_empty():
		return Vector2.ZERO
	# Bias toward enemy if one exists, otherwise roam toward center / random spots.
	var anchor: Vector2 = Vector2(host.players[enemy_id]["p"]) if enemy_id != -1 and host.players.has(enemy_id) else Vector2.ZERO
	var best: Vector2 = Vector2(pool[host.bubble_rng.randi_range(0, pool.size() - 1)])
	var best_score: float = -1e9
	for _i in range(mini(10, pool.size())):
		var cand: Vector2 = Vector2(pool[host.bubble_rng.randi_range(0, pool.size() - 1)])
		var d_self: float = p.distance_to(cand)
		if d_self < 10.0:
			continue
		var d_anchor: float = cand.distance_to(anchor)
		var score: float = -d_anchor * 0.65 - absf(d_self - 28.0) * 0.35 + host.bubble_rng.randf_range(-6.0, 6.0)
		if score > best_score:
			best_score = score
			best = cand
	return best


static func _steer_toward(host: Node, s: Dictionary, p: Vector2, yaw: float, goal: Vector2, throttle_mult: float = 1.0) -> void:
	var to_goal: Vector2 = goal - p
	if to_goal.length_squared() < 1.0:
		s["throttle"] = 0.0
		s["steer"] = 0.0
		return
	var desired_yaw: float = atan2(-to_goal.x, -to_goal.y)
	# Check forward feelers and deflect away from walls / buildings / ledges.
	var fwd_blocked: bool = _feeler_blocked(host, p, yaw, 3.4) or _feeler_blocked(host, p, yaw, 6.0)
	if fwd_blocked:
		var left_score: float = _feeler_clearance(host, p, yaw + 0.55) + _feeler_clearance(host, p, yaw + 1.1)
		var right_score: float = _feeler_clearance(host, p, yaw - 0.55) + _feeler_clearance(host, p, yaw - 1.1)
		if left_score <= 0.1 and right_score <= 0.1:
			s["throttle"] = -0.65
			s["steer"] = 1.0
			return
		desired_yaw = yaw + (1.05 if left_score >= right_score else -1.05)
	var diff: float = angle_difference(yaw, desired_yaw)
	# In main.gd: yaw = wrapf(yaw - steer * TURN_SPEED * delta, -PI, PI)
	# So positive steer turns toward negative yaw (right), negative steer turns left.
	s["steer"] = clampf(-diff * 2.2, -1.0, 1.0)
	var abs_diff: float = absf(diff)
	if abs_diff < 0.55:
		s["throttle"] = 1.0 * throttle_mult
	elif abs_diff < 1.25:
		s["throttle"] = 0.65 * throttle_mult
	else:
		s["throttle"] = 0.25 * throttle_mult


static func _feeler_blocked(host: Node, p: Vector2, angle: float, dist: float) -> bool:
	var heading := Vector2(-sin(angle), -cos(angle))
	var pt: Vector2 = p + heading * dist
	if MapData.circle_hits_map(host.map_data, pt, host.TANK_RADIUS * 1.15):
		return true
	if CoverSystem.circle_hits_cover(host, pt, host.TANK_RADIUS * 1.15):
		return true
	if MapData.step_blocked(host.map_data, p, pt):
		return true
	return false


static func _feeler_clearance(host: Node, p: Vector2, angle: float) -> float:
	var score: float = 0.0
	if not _feeler_blocked(host, p, angle, 3.2):
		score += 1.0
	if not _feeler_blocked(host, p, angle, 6.2):
		score += 1.0
	return score


static func _has_los(map_data: Dictionary, from_p: Vector2, to_p: Vector2) -> bool:
	var dist: float = from_p.distance_to(to_p)
	if dist < 1.5:
		return true
	var shell_y: float = MapData.get_ground_height(map_data, from_p) + 0.72
	var target_gy: float = MapData.get_ground_height(map_data, to_p)
	if absf(shell_y - (target_gy + 0.65)) > 1.05:
		return false
	var steps: int = maxi(2, int(ceilf(dist / 1.4)))
	for i in range(1, steps):
		var t: float = float(i) / float(steps)
		var pt: Vector2 = from_p.lerp(to_p, t)
		if MapData.circle_hits_map(map_data, pt, 0.25) or MapData.projectile_hits_terrain(map_data, pt, shell_y):
			return false
	return true


static func _aim_and_fire(host: Node, _bot_id: int, s: Dictionary, brain: Dictionary, delta: float, enemy_id: int, enemy_dist: float, enemy_los: bool, prof: Dictionary = {}) -> void:
	var p: Vector2 = Vector2(s["p"])
	var aim_yaw: float = float(brain["aim_yaw"])
	var target_yaw: float = float(s["yaw"])
	var should_fire: bool = false
	var p_aim_rate: float = float(prof.get("aim_rate", 4.0))
	var p_wobble: float = float(prof.get("wobble", 0.055))
	var p_lead: float = float(prof.get("lead_mult", 0.42))
	var p_fire_arc: float = float(prof.get("fire_arc", 0.20))
	var p_los_range: float = float(prof.get("los_range", 46.0))
	var p_pause_min: float = float(prof.get("fire_pause_min", 0.0))
	var p_pause_max: float = float(prof.get("fire_pause_max", 0.0))
	if enemy_id != -1 and host.players.has(enemy_id):
		var target: Dictionary = host.players[enemy_id]
		var tp: Vector2 = Vector2(target["p"])
		# Lead scaled by difficulty profile (0 on Easy, 0.42 on Hard, 0.72 on Insane).
		var t_yaw: float = float(target["yaw"])
		var t_vel: Vector2 = Vector2(-sin(t_yaw), -cos(t_yaw)) * float(target["throttle"]) * host.MOVE_SPEED
		var lead_t: float = clampf(enemy_dist / host.SHELL_SPEED, 0.0, 1.2) * p_lead
		var predicted: Vector2 = tp + t_vel * lead_t
		var to_target: Vector2 = predicted - p
		if to_target.length_squared() > 0.01:
			var wobble: float = sin(float(brain["wobble_t"]) * 3.1) * p_wobble
			target_yaw = wrapf(atan2(-to_target.x, -to_target.y) + wobble, -PI, PI)
		var diff: float = angle_difference(aim_yaw, target_yaw)
		var max_step: float = p_aim_rate * delta
		aim_yaw = wrapf(aim_yaw + clampf(diff, -max_step, max_step), -PI, PI)
		var shield_up: bool = float(target.get("shield", 0.0)) > 0.0
		if enemy_los and not shield_up and enemy_dist < (p_los_range - 2.0) and absf(angle_difference(aim_yaw, target_yaw)) < p_fire_arc:
			if float(brain.get("fire_delay_t", 0.0)) <= 0.0:
				should_fire = true
				if p_pause_max > 0.0:
					brain["fire_delay_t"] = host.bubble_rng.randf_range(p_pause_min, p_pause_max)
	else:
		var diff: float = angle_difference(aim_yaw, target_yaw)
		var max_step: float = maxf(2.0, p_aim_rate * 0.8) * delta
		aim_yaw = wrapf(aim_yaw + clampf(diff, -max_step, max_step), -PI, PI)
	brain["aim_yaw"] = aim_yaw
	s["aim"] = Vector2(-sin(aim_yaw), -cos(aim_yaw))
	s["fire"] = should_fire
