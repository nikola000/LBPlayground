extends RefCounted
## Server-authoritative AI bot controller for LBTanks.
## Bots live in `host.players` under negative peer IDs (-1, -2, ...) and obey
## the exact same movement, collision, projectile, bubble, ability, damage, and respawn rules.

const MapData = preload("res://scripts/map_data.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")
const CoverSystem = preload("res://scripts/cover_system.gd")
const UpgradeSystem = preload("res://scripts/upgrade_system.gd")

const BOT_NAMES: Array[String] = [
	"BOT Alpha", "BOT Bravo", "BOT Charlie", "BOT Delta", "BOT Echo", "BOT Foxtrot", "BOT Golf", "BOT Hotel"
]
const MAX_BOTS: int = 7
const POSITIVE_BUBBLES: Array[String] = ["repair", "overdrive", "power", "shield"]

const DIFF_EASY: int = 0
const DIFF_NORMAL: int = 1
const DIFF_HARD: int = 2
const DIFF_INSANE: int = 3
const DIFF_NAMES: Array[String] = ["EASY", "NORMAL", "HARD", "INSANE"]
const DIFF_PROFILES: Array[Dictionary] = [
	{
		"aim_rate": 2.0, "wobble": 0.15, "lead_mult": 0.0, "fire_arc": 0.14,
		"fire_pause_min": 0.42, "fire_pause_max": 0.85, "los_range": 34.0, "radar_range": 38.0,
		"throttle_mult": 0.74, "chase_bubbles": false, "use_ability": false, "use_dash": false,
		"obj_weight": 0.35, "coop": 0.0, "flank": false, "dodge_shells": false,
		"shoot_barrels": false, "avoid_hazards": false, "memory_sec": 1.5
	},
	{
		"aim_rate": 3.2, "wobble": 0.085, "lead_mult": 0.30, "fire_arc": 0.17,
		"fire_pause_min": 0.12, "fire_pause_max": 0.28, "los_range": 42.0, "radar_range": 75.0,
		"throttle_mult": 0.90, "chase_bubbles": true, "use_ability": true, "use_dash": false,
		"obj_weight": 0.65, "coop": 0.45, "flank": false, "dodge_shells": false,
		"shoot_barrels": false, "avoid_hazards": true, "memory_sec": 3.5
	},
	{
		"aim_rate": 4.8, "wobble": 0.032, "lead_mult": 0.68, "fire_arc": 0.21,
		"fire_pause_min": 0.0, "fire_pause_max": 0.0, "los_range": 54.0, "radar_range": 180.0,
		"throttle_mult": 1.0, "chase_bubbles": true, "use_ability": true, "use_dash": true,
		"obj_weight": 0.95, "coop": 0.85, "flank": true, "dodge_shells": true,
		"shoot_barrels": true, "avoid_hazards": true, "memory_sec": 6.5
	},
	{
		"aim_rate": 6.6, "wobble": 0.012, "lead_mult": 0.90, "fire_arc": 0.25,
		"fire_pause_min": 0.0, "fire_pause_max": 0.0, "los_range": 60.0, "radar_range": 220.0,
		"throttle_mult": 1.0, "chase_bubbles": true, "use_ability": true, "use_dash": true,
		"obj_weight": 1.0, "coop": 1.0, "flank": true, "dodge_shells": true,
		"shoot_barrels": true, "avoid_hazards": true, "memory_sec": 9.0
	}
]


static func clamp_difficulty(diff: int) -> int:
	return clampi(diff, DIFF_EASY, DIFF_INSANE)


static func diff_label(diff: int) -> String:
	return DIFF_NAMES[clamp_difficulty(diff)]


static func get_profile(host: Node) -> Dictionary:
	var d: int = clamp_difficulty(int(host.get("bot_difficulty"))) if host != null else DIFF_HARD
	return DIFF_PROFILES[d]


static func get_bot_difficulty(host: Node, s: Dictionary) -> int:
	if s.has("bot_diff"):
		return clamp_difficulty(int(s["bot_diff"]))
	return clamp_difficulty(int(host.get("bot_difficulty"))) if host != null else DIFF_HARD


static func get_profile_for(host: Node, s: Dictionary) -> Dictionary:
	return DIFF_PROFILES[get_bot_difficulty(host, s)]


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


static func on_team_ping(host: Node, team: int, world_pos: Vector2) -> void:
	if host == null or team <= 0:
		return
	for id in host.players.keys():
		var bid: int = int(id)
		if bid >= 0:
			continue
		var s: Dictionary = host.players[bid]
		if int(s.get("team", 0)) != team:
			continue
		if not host.bot_brains.has(bid):
			host.bot_brains[bid] = _new_brain(Vector2(s["p"]), float(s["turret"]), bid)
		host.bot_brains[bid]["ping_pos"] = world_pos
		host.bot_brains[bid]["ping_t"] = 9.0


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
		fresh["bot_diff"] = clamp_difficulty(int(host.get("bot_difficulty")))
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
		"fire_delay_t": 0.0,
		"target_id": -1,
		"last_known_pos": pos,
		"last_known_t": 0.0,
		"ping_pos": Vector2.ZERO,
		"ping_t": 0.0,
		"ability_think_t": 0.0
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
			if host.bot_brains.has(bot_id):
				host.bot_brains[bot_id]["target_id"] = -1
			continue
		if not host.bot_brains.has(bot_id):
			host.bot_brains[bot_id] = _new_brain(Vector2(s["p"]), float(s["turret"]), bot_id)
		var brain: Dictionary = host.bot_brains[bot_id]
		_tick_bot(host, bot_id, s, brain, delta)


static func _tick_bot(host: Node, bot_id: int, s: Dictionary, brain: Dictionary, delta: float) -> void:
	var p: Vector2 = Vector2(s["p"])
	var yaw: float = float(s["yaw"])
	var prof: Dictionary = get_profile_for(host, s)
	var throttle_mult: float = float(prof["throttle_mult"])
	brain["wobble_t"] = float(brain["wobble_t"]) + delta
	brain["fire_delay_t"] = maxf(0.0, float(brain.get("fire_delay_t", 0.0)) - delta)
	brain["last_known_t"] = maxf(0.0, float(brain.get("last_known_t", 0.0)) - delta)
	brain["ping_t"] = maxf(0.0, float(brain.get("ping_t", 0.0)) - delta)
	brain["ability_think_t"] = maxf(0.0, float(brain.get("ability_think_t", 0.0)) - delta)
	brain["strafe_t"] = float(brain["strafe_t"]) - delta
	if float(brain["strafe_t"]) <= 0.0:
		brain["strafe_dir"] = -float(brain["strafe_dir"])
		brain["strafe_t"] = host.bubble_rng.randf_range(1.6, 3.2)

	# Stuck detection & short reverse recovery.
	if float(brain["reverse_t"]) > 0.0:
		brain["reverse_t"] = maxf(0.0, float(brain["reverse_t"]) - delta)
		s["throttle"] = -0.85
		s["steer"] = float(brain["reverse_turn"])
	else:
		brain["stuck_t"] = float(brain["stuck_t"]) + delta
		if float(brain["stuck_t"]) >= 1.0:
			var moved: float = p.distance_to(Vector2(brain["last_pos"]))
			brain["last_pos"] = p
			brain["stuck_t"] = 0.0
			if moved < 0.80:
				brain["reverse_t"] = 0.60
				brain["reverse_turn"] = 1.0 if host.bubble_rng.randf() > 0.5 else -1.0
				brain["has_wp"] = false
				s["throttle"] = -0.85
				s["steer"] = float(brain["reverse_turn"])
				_aim_and_fire(host, bot_id, s, brain, delta, -1, 1e9, false, prof)
				return

	var mode_str: String = str(host.get("game_mode"))
	var tc_v: Variant = host.get("team_count")
	var tc_i: int = int(tc_v) if tc_v != null else 2
	var is_team: bool = host.ModeSystem.is_team_active(mode_str, tc_i)
	var weapon_range: float = _bot_weapon_range(host, s)

	# 1. Minimap-aware & mode-prioritized target selection.
	var target_info: Dictionary = _select_target(host, bot_id, s, p, prof, mode_str, is_team, weapon_range)
	var enemy_id: int = int(target_info["id"])
	var enemy_dist: float = float(target_info["dist"])
	var enemy_los: bool = bool(target_info["los"])
	brain["target_id"] = enemy_id
	if enemy_id != -1 and host.players.has(enemy_id):
		brain["last_known_pos"] = Vector2(host.players[enemy_id]["p"])
		brain["last_known_t"] = float(prof.get("memory_sec", 4.0))

	# Detect incoming shell threat once (used for both evasive strafe and abilities).
	var threat_shell: Dictionary = _find_incoming_shell(host, bot_id, p) if (bool(prof.get("dodge_shells", false)) or bool(prof.get("use_ability", false))) else {}

	# 2. Choose tactical movement goal (mode objectives, team coop, hunting, survival).
	var goal_info: Dictionary = _choose_goal(host, bot_id, s, brain, p, prof, mode_str, is_team, enemy_id, enemy_dist, enemy_los, threat_shell, delta)
	var goal: Vector2 = Vector2(goal_info["goal"])
	var has_goal: bool = bool(goal_info["has_goal"])
	var use_nav: bool = bool(goal_info.get("use_nav", false))

	if has_goal and float(brain["reverse_t"]) <= 0.0:
		var steer_target: Vector2 = goal
		if use_nav and p.distance_to(goal) > 15.0 and not _path_clear(host, p, goal):
			steer_target = _pick_nav_step(host, p, goal, brain, delta)
		_steer_toward(host, bot_id, s, p, yaw, steer_target, throttle_mult, prof, is_team)

	# 3. Smart class ability / Dash usage.
	if bool(prof.get("use_ability", false)):
		_consider_ability(host, bot_id, s, brain, p, prof, mode_str, is_team, enemy_id, enemy_dist, enemy_los, threat_shell)

	# 4. Aim, barrel opportunism, friendly-fire check, and fire.
	_aim_and_fire(host, bot_id, s, brain, delta, enemy_id, enemy_dist, enemy_los, prof)


static func _bot_max_hp(host: Node, s: Dictionary) -> int:
	if UpgradeSystem.is_forge(host):
		return maxi(1, int(s.get("max_hp", UpgradeSystem.max_hp_for(s))))
	return maxi(1, int(s.get("max_hp", TankClasses.max_hp(int(s.get("class_idx", 0))))))


static func _bot_weapon_range(host: Node, s: Dictionary) -> float:
	if UpgradeSystem.is_forge(host):
		return UpgradeSystem.shell_speed(s) * UpgradeSystem.shell_life(s)
	return TankClasses.shell_range(int(s.get("class_idx", 0)))


static func _bot_shell_speed(host: Node, s: Dictionary) -> float:
	if UpgradeSystem.is_forge(host):
		return UpgradeSystem.shell_speed(s)
	return float(TankClasses.get_def(int(s.get("class_idx", 0)))["shell_speed"])


static func _target_move_speed(host: Node, target: Dictionary) -> float:
	var base: float = UpgradeSystem.move_speed(target) if UpgradeSystem.is_forge(host) else float(TankClasses.get_def(int(target.get("class_idx", 0)))["move_speed"])
	if str(target.get("fx", "")) == "overdrive":
		base *= 1.25
	elif str(target.get("fx", "")) == "slow":
		base *= 0.72
	if float(target.get("dash_t", 0.0)) > 0.0:
		var cdef: Dictionary = TankClasses.get_def(int(target.get("class_idx", 0)))
		base *= maxf(1.5, float(cdef.get("dash_mult", 2.0)))
	return base


static func _preferred_range(host: Node, s: Dictionary) -> Vector2:
	if UpgradeSystem.is_forge(host):
		var wr: float = _bot_weapon_range(host, s)
		return Vector2(clampf(wr * 0.35, 10.0, 20.0), clampf(wr * 0.72, 20.0, 38.0))
	match int(s.get("class_idx", 0)):
		TankClasses.CLASS_SNIPER:
			return Vector2(24.0, 44.0)
		TankClasses.CLASS_ARTILLERY:
			return Vector2(20.0, 38.0)
		TankClasses.CLASS_BRAWLER:
			return Vector2(4.5, 12.5)
		TankClasses.CLASS_SCOUT:
			return Vector2(9.0, 17.5)
		TankClasses.CLASS_HEAVY:
			return Vector2(11.0, 21.0)
		_:
			return Vector2(13.0, 24.0)


static func _select_target(host: Node, bot_id: int, s: Dictionary, p: Vector2, prof: Dictionary, mode_str: String, is_team: bool, weapon_range: float) -> Dictionary:
	var los_range: float = maxf(float(prof["los_range"]), minf(weapon_range + 4.0, 62.0))
	var radar_range: float = float(prof.get("radar_range", 60.0))
	var obj_w: float = float(prof.get("obj_weight", 0.5))
	var coop: float = float(prof.get("coop", 0.0))
	var mmap_v: Variant = host.get("minimap_enabled")
	var mmap_on: bool = true if mmap_v == null else bool(mmap_v)
	var my_tm: int = int(s.get("team", 0))
	var en_tm: int = 2 if my_tm == 1 else 1

	# Precompute mode VIP / carrier / boss info.
	var our_flag_carrier: int = 0
	var ally_flag_carrier: int = 0
	var ally_carrier_pos: Vector2 = Vector2.ZERO
	if mode_str == "ctf" and host.ctf_cores is Dictionary and not host.ctf_cores.is_empty():
		if host.ctf_cores.has(my_tm):
			our_flag_carrier = int(host.ctf_cores[my_tm].get("carrier", 0))
		if host.ctf_cores.has(en_tm):
			ally_flag_carrier = int(host.ctf_cores[en_tm].get("carrier", 0))
			if ally_flag_carrier != 0 and host.players.has(ally_flag_carrier):
				ally_carrier_pos = Vector2(host.players[ally_flag_carrier]["p"])
	var our_vip_id: int = int(host.vip_ids.get(my_tm, 0)) if mode_str == "vip" and host.vip_ids is Dictionary else 0
	var our_vip_pos: Vector2 = Vector2(host.players[our_vip_id]["p"]) if our_vip_id != 0 and host.players.has(our_vip_id) else Vector2.ZERO
	var enemy_vip_id: int = int(host.vip_ids.get(en_tm, 0)) if mode_str == "vip" and host.vip_ids is Dictionary else 0
	var boss_id: int = int(host.boss_id) if mode_str == "juggernaut" else 0

	var best_id: int = -1
	var best_dist: float = 1e9
	var best_los: bool = false
	var best_score: float = -1e9

	for oid in host.players.keys():
		var tid: int = int(oid)
		if tid == bot_id:
			continue
		var os: Dictionary = host.players[tid]
		if int(os["hp"]) <= 0:
			continue
		if not _is_hostile(host, bot_id, tid):
			continue
		var op: Vector2 = Vector2(os["p"])
		var d: float = p.distance_to(op)
		# Respect Sniper CLOAK stealth: cloaked enemies are hidden from both LOS and minimap unless bumped!
		if str(os.get("fx", "")) == "cloak" and d > 3.5:
			continue
		var los: bool = d < los_range and _has_los(host.map_data, p, op)
		var perceived: bool = los or (mmap_on and d <= radar_range) or d <= 18.0
		if not perceived:
			continue

		var score: float = -d
		if los:
			score += 48.0 if d <= (weapon_range + 4.0) else 26.0
		elif d > weapon_range + 16.0:
			score -= 10.0

		# Spawn-shielded tanks cannot be damaged yet.
		if float(os.get("shield", 0.0)) > 0.0:
			score -= 32.0

		# Mode priority bonuses.
		if mode_str == "ctf":
			if tid == our_flag_carrier:
				score += 58.0 * obj_w
			if ally_flag_carrier != 0 and ally_flag_carrier != bot_id and op.distance_to(ally_carrier_pos) < 22.0:
				score += 32.0 * obj_w * maxf(0.4, coop)
		elif mode_str == "vip":
			if tid == enemy_vip_id:
				score += 55.0 * obj_w
			if our_vip_id != 0 and op.distance_to(our_vip_pos) < 24.0:
				score += 40.0 * obj_w * maxf(0.4, coop)
		elif mode_str == "juggernaut" and boss_id != 0 and bot_id != boss_id:
			if tid == boss_id:
				score += 62.0 * obj_w
		elif mode_str == "capture" or mode_str == "koth":
			if op.distance_to(Vector2(host.capture_zone_pos)) < 11.5:
				score += 24.0 * obj_w

		# Finish off low-HP enemies on Hard/Insane (and Normal partially).
		var o_max_hp: int = _bot_max_hp(host, os)
		var o_hp_ratio: float = float(int(os["hp"])) / float(o_max_hp)
		if o_hp_ratio <= 0.38 and float(prof.get("lead_mult", 0.0)) >= 0.30:
			score += 24.0 if float(prof.get("lead_mult", 0.0)) >= 0.6 else 12.0

		# Team focus-fire: prioritize enemies already engaged by a teammate.
		if is_team and coop > 0.0:
			var ally_engaging: bool = false
			for aid in host.players.keys():
				var a_int: int = int(aid)
				if a_int == bot_id or int(host.players[a_int]["hp"]) <= 0:
					continue
				if not _is_ally(host, bot_id, a_int):
					continue
				if a_int < 0 and host.bot_brains.has(a_int) and int(host.bot_brains[a_int].get("target_id", -1)) == tid:
					ally_engaging = true
					break
				if Vector2(host.players[a_int]["p"]).distance_to(op) < 24.0:
					ally_engaging = true
					break
			if ally_engaging:
				score += 20.0 * coop

		if score > best_score:
			best_score = score
			best_id = tid
			best_dist = d
			best_los = los

	return {"id": best_id, "dist": best_dist, "los": best_los}


static func _choose_goal(host: Node, bot_id: int, s: Dictionary, brain: Dictionary, p: Vector2, prof: Dictionary, mode_str: String, is_team: bool, enemy_id: int, enemy_dist: float, enemy_los: bool, threat_shell: Dictionary, delta: float) -> Dictionary:
	var hp: int = int(s["hp"])
	var max_hp: int = _bot_max_hp(host, s)
	var hp_ratio: float = float(hp) / float(max_hp)
	var obj_w: float = float(prof.get("obj_weight", 0.5))
	var coop: float = float(prof.get("coop", 0.0))
	var chase_bubbles: bool = bool(prof.get("chase_bubbles", false))
	var my_tm: int = int(s.get("team", 1))
	var en_tm: int = 2 if my_tm == 1 else 1
	var is_instagib: bool = mode_str == "instagib"
	var am_vip: bool = mode_str == "vip" and host.vip_ids is Dictionary and int(host.vip_ids.get(my_tm, 0)) == bot_id
	var am_carrier: bool = mode_str == "ctf" and host.ctf_cores is Dictionary and host.ctf_cores.has(en_tm) and int(host.ctf_cores[en_tm].get("carrier", 0)) == bot_id

	# Priority 0: Immediate perpendicular shell dodge on Hard/Insane when in combat.
	if bool(prof.get("dodge_shells", false)) and not threat_shell.is_empty():
		var sv: Vector2 = Vector2(threat_shell["dir"])
		var perp := Vector2(-sv.y, sv.x) * float(brain["strafe_dir"])
		if _feeler_blocked(host, p, atan2(-perp.x, -perp.y), 4.0):
			perp = -perp
		return {"goal": p + perp * 8.0, "has_goal": true, "use_nav": false}

	# Priority 1: LTS shrinking storm ring survival.
	if mode_str == "lts" and p.distance_to(Vector2(host.capture_zone_pos)) > maxf(4.0, float(host.lts_ring_radius) - 6.0):
		return {"goal": Vector2(host.capture_zone_pos), "has_goal": true, "use_nav": true}

	# Priority 2: Active Supply Drop (unless already carrying flag or low-HP VIP).
	var sd_dict: Dictionary = host.get("supply_drop") if host.get("supply_drop") is Dictionary else {}
	if not sd_dict.is_empty() and str(sd_dict.get("state", "")) == "active" and not am_carrier and not (am_vip and hp_ratio < 0.65):
		var sd_pos: Vector2 = Vector2(sd_dict["pos"])
		var sd_range: float = 26.0 + 36.0 * obj_w
		if p.distance_to(sd_pos) < sd_range:
			return {"goal": sd_pos, "has_goal": true, "use_nav": true}

	# Priority 3: Urgent heal (Repair Bubble or active Repair Pad) when damaged.
	if chase_bubbles and not is_instagib and not am_carrier:
		var heal_thresh: float = 0.65 if am_vip else 0.48
		if hp_ratio < heal_thresh:
			var heal_bubble: Variant = _find_bubble_goal(host, p, true)
			var heal_pad: Variant = _find_repair_pad_goal(host, p, 44.0)
			if heal_bubble != null and heal_pad != null:
				var bp: Vector2 = Vector2(heal_bubble)
				var rp: Vector2 = Vector2(heal_pad)
				return {"goal": bp if p.distance_to(bp) <= p.distance_to(rp) else rp, "has_goal": true, "use_nav": true}
			elif heal_bubble != null:
				return {"goal": Vector2(heal_bubble), "has_goal": true, "use_nav": true}
			elif heal_pad != null:
				return {"goal": Vector2(heal_pad), "has_goal": true, "use_nav": true}

	# Priority 4: Engineer Field Medic — move to heal wounded teammate!
	if is_team and coop >= 0.45 and not UpgradeSystem.is_forge(host) and int(s.get("class_idx", 0)) == TankClasses.CLASS_ENGINEER and float(s.get("dash_cd", 0.0)) <= 2.5:
		var wounded: Dictionary = _find_wounded_ally(host, bot_id, p, 28.0)
		if not wounded.is_empty():
			var wp_ally: Vector2 = Vector2(wounded["pos"])
			if p.distance_to(wp_ally) > 5.5:
				return {"goal": wp_ally, "has_goal": true, "use_nav": true}

	# Priority 5: Mode-specific objectives (scaled by obj_weight & team cooperation).
	if mode_str == "ctf" and host.ctf_cores is Dictionary and not host.ctf_cores.is_empty():
		var ctf_goal: Dictionary = _ctf_objective_goal(host, bot_id, s, p, my_tm, en_tm, obj_w, coop, enemy_id, enemy_dist, enemy_los)
		if bool(ctf_goal.get("has_goal", false)):
			return ctf_goal

	elif mode_str == "vip" and host.vip_ids is Dictionary:
		var vip_goal: Dictionary = _vip_objective_goal(host, bot_id, s, p, my_tm, en_tm, hp_ratio, obj_w, coop, enemy_id, enemy_dist, enemy_los)
		if bool(vip_goal.get("has_goal", false)):
			return vip_goal

	elif mode_str == "koth":
		# Hard/Insane pre-rotate when the 5s next-hill warning triggers!
		if bool(host.get("koth_warned")) and obj_w >= 0.85:
			var next_hill: Vector2 = Vector2(host.get("koth_next_spot"))
			if p.distance_to(next_hill) > 6.5:
				return {"goal": next_hill, "has_goal": true, "use_nav": true}
		var hill_anchor: Vector2 = Vector2(host.capture_zone_pos) + _slot_ring_offset(bot_id, 4.5)
		if p.distance_to(Vector2(host.capture_zone_pos)) > 7.8 and (enemy_id == -1 or enemy_dist > 14.0 + 14.0 * (1.0 - obj_w)):
			return {"goal": hill_anchor, "has_goal": true, "use_nav": true}

	elif mode_str == "capture":
		var zone_pos: Vector2 = Vector2(host.capture_zone_pos)
		var zone_owner: int = int(host.get("capture_owner"))
		var ring_pos: Vector2 = zone_pos + _slot_ring_offset(bot_id, 5.5 if coop >= 0.6 else 3.0)
		var dist_zone: float = p.distance_to(zone_pos)
		if zone_owner != my_tm:
			if dist_zone > 7.5 and (enemy_id == -1 or enemy_dist > 15.0 or not enemy_los):
				return {"goal": ring_pos, "has_goal": true, "use_nav": true}
		else:
			# Own the zone: defend perimeter & intercept nearby challengers.
			if dist_zone > 10.5 and (enemy_id == -1 or enemy_dist > 22.0):
				return {"goal": ring_pos, "has_goal": true, "use_nav": true}

	elif mode_str == "juggernaut":
		var boss_id: int = int(host.boss_id)
		if boss_id != 0 and boss_id != bot_id and host.players.has(boss_id) and int(host.players[boss_id]["hp"]) > 0 and obj_w >= 0.5:
			var bp_boss: Vector2 = Vector2(host.players[boss_id]["p"])
			if p.distance_to(bp_boss) > 22.0 or not _has_los(host.map_data, p, bp_boss):
				return {"goal": bp_boss, "has_goal": true, "use_nav": true}

	# Priority 6: Respond to a teammate's tactical minimap ping.
	if is_team and coop >= 0.45 and float(brain.get("ping_t", 0.0)) > 0.0:
		var ping_p: Vector2 = Vector2(brain["ping_pos"])
		if p.distance_to(ping_p) < 8.5:
			brain["ping_t"] = 0.0
		elif not enemy_los or enemy_dist > 24.0:
			return {"goal": ping_p, "has_goal": true, "use_nav": true}

	# Priority 7: Opportunistic nearby positive powerup bubble.
	if chase_bubbles:
		var near_bubble: Variant = _find_bubble_goal(host, p, false, is_instagib)
		if near_bubble != null:
			return {"goal": Vector2(near_bubble), "has_goal": true, "use_nav": false}

	# Priority 8: Combat positioning, crossfire flanking, & active minimap hunting.
	if enemy_id != -1 and host.players.has(enemy_id):
		var ep: Vector2 = Vector2(host.players[enemy_id]["p"])
		var to_enemy: Vector2 = ep - p
		var dir_to: Vector2 = to_enemy.normalized() if to_enemy.length_squared() > 0.01 else Vector2(0.0, -1.0)
		var pref: Vector2 = _preferred_range(host, s)
		var ideal_min: float = pref.x
		var ideal_max: float = pref.y
		var side := Vector2(-dir_to.y, dir_to.x) * float(brain["strafe_dir"])

		# Team crossfire: if a teammate is close to our line of approach, push laterally to flank!
		if is_team and bool(prof.get("flank", false)):
			var ally_dir: Vector2 = _ally_crowd_vector(host, bot_id, p, ep)
			if ally_dir.length_squared() > 0.01:
				var cross_sign: float = -1.0 if side.dot(ally_dir) > 0.0 else 1.0
				side *= cross_sign

		if not enemy_los or enemy_dist > ideal_max:
			# Hunt the enemy across the map (routing around buildings if needed).
			var hunt_goal: Vector2 = ep
			if bool(prof.get("flank", false)) and enemy_dist > 14.0 and enemy_dist < 42.0:
				hunt_goal = ep + side * 7.5
			return {"goal": hunt_goal, "has_goal": true, "use_nav": true}
		elif enemy_dist < ideal_min:
			# Kite back to preferred range while strafing.
			return {"goal": p - dir_to * 10.0 + side * 6.5, "has_goal": true, "use_nav": false}
		else:
			# In ideal firing range: circle-strafe / crossfire.
			return {"goal": p + side * 11.0 + dir_to * 1.5, "has_goal": true, "use_nav": false}

	# Priority 9: Investigate last-known enemy position (especially useful when minimap is OFF).
	if float(brain.get("last_known_t", 0.0)) > 0.0:
		var lkp: Vector2 = Vector2(brain["last_known_pos"])
		if p.distance_to(lkp) < 6.0:
			brain["last_known_t"] = 0.0
		else:
			return {"goal": lkp, "has_goal": true, "use_nav": true}

	# Priority 10: Team Regroup — stick with a teammate (preferring human allies!) to cover each other.
	if is_team and coop >= 0.45:
		var buddy_pos: Variant = _find_regroup_ally(host, bot_id, p)
		if buddy_pos != null:
			var bp_ally: Vector2 = Vector2(buddy_pos)
			if p.distance_to(bp_ally) > 15.0:
				var escort_pt: Vector2 = bp_ally + _slot_ring_offset(bot_id, 7.5)
				return {"goal": escort_pt, "has_goal": true, "use_nav": true}

	# Priority 11: Patrol waypoint.
	brain["repath_t"] = float(brain["repath_t"]) - delta
	var wp: Vector2 = Vector2(brain["waypoint"])
	if not bool(brain["has_wp"]) or float(brain["repath_t"]) <= 0.0 or p.distance_to(wp) < 4.5:
		wp = _pick_waypoint(host, p, enemy_id)
		brain["waypoint"] = wp
		brain["has_wp"] = true
		brain["repath_t"] = host.bubble_rng.randf_range(3.5, 6.5)
	return {"goal": wp, "has_goal": true, "use_nav": true}


static func _ctf_objective_goal(host: Node, bot_id: int, s: Dictionary, p: Vector2, my_tm: int, en_tm: int, obj_w: float, coop: float, enemy_id: int, enemy_dist: float, enemy_los: bool) -> Dictionary:
	if not host.ctf_cores.has(my_tm) or not host.ctf_cores.has(en_tm):
		return {"has_goal": false}
	var my_core: Dictionary = host.ctf_cores[my_tm]
	var en_core: Dictionary = host.ctf_cores[en_tm]
	var my_home: Vector2 = Vector2(my_core["home"])
	var en_flag_pos: Vector2 = Vector2(en_core["pos"])
	var my_flag_pos: Vector2 = Vector2(my_core["pos"])
	var en_carrier: int = int(en_core.get("carrier", 0))
	var my_carrier: int = int(my_core.get("carrier", 0))

	# 1. Bot is carrying enemy flag -> sprint home!
	if en_carrier == bot_id:
		return {"goal": my_home, "has_goal": true, "use_nav": true}

	# 2. Our flag was stolen -> intercept enemy carrier!
	if my_carrier != 0 and host.players.has(my_carrier) and obj_w >= 0.50:
		var ec_pos: Vector2 = Vector2(host.players[my_carrier]["p"])
		if p.distance_to(ec_pos) < 65.0 or _is_closest_ally_to(host, bot_id, p, ec_pos):
			return {"goal": ec_pos, "has_goal": true, "use_nav": true}

	# 3. Our flag is dropped away from home -> return it!
	if my_carrier == 0 and my_flag_pos.distance_to(my_home) > 3.0 and obj_w >= 0.50:
		if p.distance_to(my_flag_pos) < 42.0 or _is_closest_ally_to(host, bot_id, p, my_flag_pos):
			return {"goal": my_flag_pos, "has_goal": true, "use_nav": true}

	# 4. Teammate is carrying enemy flag -> escort & screen for them!
	if en_carrier != 0 and en_carrier != bot_id and coop >= 0.45 and host.players.has(en_carrier):
		var carrier_p: Vector2 = Vector2(host.players[en_carrier]["p"])
		var to_home: Vector2 = (my_home - carrier_p)
		var lead_dir: Vector2 = to_home.normalized() if to_home.length_squared() > 1.0 else Vector2(0.0, -1.0)
		var screen_pt: Vector2 = carrier_p + lead_dir * 7.5 + _slot_ring_offset(bot_id, 4.5)
		if p.distance_to(carrier_p) > 10.0 or not enemy_los:
			return {"goal": screen_pt, "has_goal": true, "use_nav": true}

	# 5. Dynamic base defense on Hard/Insane when enemy threatens our home flag.
	if coop >= 0.75 and my_carrier == 0:
		var threat_near_home: bool = false
		for oid in host.players.keys():
			var tid: int = int(oid)
			if int(host.players[tid]["hp"]) <= 0 or not _is_hostile(host, bot_id, tid):
				continue
			if Vector2(host.players[tid]["p"]).distance_to(my_home) < 34.0:
				threat_near_home = true
				break
		if threat_near_home and _is_closest_ally_to(host, bot_id, p, my_home):
			if p.distance_to(my_home) > 10.0:
				return {"goal": my_home + _slot_ring_offset(bot_id, 5.0), "has_goal": true, "use_nav": true}

	# 6. Push to steal enemy flag.
	if en_carrier == 0 and (enemy_id == -1 or enemy_dist > 18.0 or not enemy_los):
		return {"goal": en_flag_pos, "has_goal": true, "use_nav": true}
	return {"has_goal": false}


static func _vip_objective_goal(host: Node, bot_id: int, _s: Dictionary, p: Vector2, my_tm: int, en_tm: int, hp_ratio: float, obj_w: float, coop: float, enemy_id: int, enemy_dist: float, enemy_los: bool) -> Dictionary:
	var our_vip: int = int(host.vip_ids.get(my_tm, 0))
	var en_vip: int = int(host.vip_ids.get(en_tm, 0))

	# 1. Bot IS the VIP: play smart & stay behind escorts.
	if our_vip == bot_id:
		var nearest_ally: Variant = _find_regroup_ally(host, bot_id, p)
		if hp_ratio < 0.62 and enemy_id != -1 and host.players.has(enemy_id):
			var away: Vector2 = (p - Vector2(host.players[enemy_id]["p"])).normalized()
			var retreat_pt: Vector2 = Vector2(nearest_ally) if nearest_ally != null else (p + away * 18.0)
			return {"goal": retreat_pt, "has_goal": true, "use_nav": true}
		if nearest_ally != null and p.distance_to(Vector2(nearest_ally)) > 16.0:
			return {"goal": Vector2(nearest_ally), "has_goal": true, "use_nav": true}
		return {"has_goal": false}

	# 2. Teammate IS the VIP -> bodyguard / escort screen!
	if our_vip != 0 and host.players.has(our_vip) and int(host.players[our_vip]["hp"]) > 0 and coop >= 0.45:
		var vip_p: Vector2 = Vector2(host.players[our_vip]["p"])
		var should_escort: bool = _is_closest_ally_to(host, bot_id, p, vip_p)
		if not should_escort and int(host.players[bot_id].get("class_idx", 0)) in [TankClasses.CLASS_HEAVY, TankClasses.CLASS_ENGINEER]:
			should_escort = true
		if should_escort:
			var guard_pt: Vector2 = vip_p + _slot_ring_offset(bot_id, 8.0)
			if enemy_id != -1 and host.players.has(enemy_id):
				var ep: Vector2 = Vector2(host.players[enemy_id]["p"])
				var screen_dir: Vector2 = (ep - vip_p).normalized() if ep.distance_to(vip_p) > 1.0 else Vector2(0.0, -1.0)
				guard_pt = vip_p + screen_dir * 8.5 + Vector2(-screen_dir.y, screen_dir.x) * (3.5 if (absi(bot_id) % 2 == 0) else -3.5)
			if p.distance_to(guard_pt) > 6.0 and (not enemy_los or p.distance_to(vip_p) > 14.0):
				return {"goal": guard_pt, "has_goal": true, "use_nav": true}

	# 3. Flankers / hunters push to assassinate the enemy VIP!
	if en_vip != 0 and host.players.has(en_vip) and int(host.players[en_vip]["hp"]) > 0 and obj_w >= 0.55:
		var ev_p: Vector2 = Vector2(host.players[en_vip]["p"])
		if enemy_id != en_vip or not enemy_los or enemy_dist > 26.0:
			return {"goal": ev_p, "has_goal": true, "use_nav": true}

	return {"has_goal": false}


static func _consider_ability(host: Node, bot_id: int, s: Dictionary, brain: Dictionary, p: Vector2, prof: Dictionary, mode_str: String, is_team: bool, enemy_id: int, enemy_dist: float, enemy_los: bool, threat_shell: Dictionary) -> void:
	if float(s.get("dash_cd", 0.0)) > 0.0 or float(s.get("dash_t", 0.0)) > 0.0:
		return
	if float(brain.get("ability_think_t", 0.0)) > 0.0:
		return
	var is_hard_plus: bool = bool(prof.get("use_dash", false))
	var hp: int = int(s["hp"])
	var max_hp: int = _bot_max_hp(host, s)
	var hp_ratio: float = float(hp) / float(max_hp)
	var trigger: bool = false

	if UpgradeSystem.is_forge(host):
		if not threat_shell.is_empty() or (hp_ratio < 0.45 and enemy_dist < 22.0):
			trigger = is_hard_plus
	else:
		var ab: String = TankClasses.ability_id(int(s.get("class_idx", 0)))
		match ab:
			"dash":
				var my_tm: int = int(s.get("team", 1))
				var en_tm: int = 2 if my_tm == 1 else 1
				var carrying: bool = mode_str == "ctf" and host.ctf_cores is Dictionary and host.ctf_cores.has(en_tm) and int(host.ctf_cores[en_tm].get("carrier", 0)) == bot_id
				if is_hard_plus and (not threat_shell.is_empty() or carrying or (hp_ratio < 0.45 and enemy_dist < 22.0)):
					trigger = true
			"turbo":
				if enemy_los and enemy_dist < 30.0:
					trigger = true
			"iron_shield":
				if (enemy_los and enemy_dist < 28.0) or not threat_shell.is_empty() or (hp_ratio < 0.72 and enemy_id != -1):
					trigger = true
			"cloak":
				if (hp_ratio < 0.65 and enemy_id != -1) or (enemy_id != -1 and enemy_dist < 19.0):
					trigger = true
			"shockwave":
				if (enemy_id != -1 and enemy_dist <= 5.0) or not threat_shell.is_empty():
					trigger = true
			"mine":
				var near_obj: bool = (mode_str == "capture" or mode_str == "koth") and p.distance_to(Vector2(host.capture_zone_pos)) < 8.5
				if (enemy_id != -1 and enemy_dist < 18.0) or near_obj:
					trigger = true
			"heal":
				var ally_hurt: bool = is_team and not _find_wounded_ally(host, bot_id, p, 8.2).is_empty()
				if hp_ratio < 0.75 or ally_hurt:
					trigger = true
			"bank_shot", "salvo":
				if enemy_los and enemy_dist < 42.0 and float(s.get("cd", 0.0)) <= 0.15:
					trigger = true

	if trigger:
		# Normal bots trigger abilities slightly less reliably than Hard/Insane.
		if not is_hard_plus and host.bubble_rng.randf() > 0.55:
			brain["ability_think_t"] = 1.4
			return
		brain["ability_think_t"] = 0.5
		if host.has_method("_activate_ability"):
			host._activate_ability(bot_id)
		else:
			var cdef: Dictionary = TankClasses.get_def(int(s.get("class_idx", 0)))
			s["dash_t"] = host.DASH_DURATION
			s["dash_cd"] = float(cdef["dash_cd"])


static func _find_incoming_shell(host: Node, bot_id: int, p: Vector2) -> Dictionary:
	for sh in host.shells:
		var owner_id: int = int(sh.get("owner", 0))
		if owner_id == bot_id or not _is_hostile(host, bot_id, owner_id):
			continue
		var sp: Vector2 = Vector2(sh["p"])
		var sd: Vector2 = Vector2(sh.get("dir", Vector2.ZERO))
		if sd.length_squared() < 0.01:
			continue
		var to_bot: Vector2 = p - sp
		var d2: float = to_bot.length_squared()
		if d2 < 169.0 and d2 > 0.5 and to_bot.normalized().dot(sd.normalized()) > 0.88:
			return sh
	return {}


static func _is_hostile(host: Node, id_a: int, id_b: int) -> bool:
	return host.ModeSystem.are_hostile(host, id_a, id_b, false)


static func _is_ally(host: Node, id_a: int, id_b: int) -> bool:
	return id_a != id_b and host.ModeSystem.is_same_team(host, id_a, id_b)


static func _slot_ring_offset(bot_id: int, radius: float) -> Vector2:
	var ang: float = float(absi(bot_id)) * 1.5707963 + 0.45
	return Vector2(cos(ang), sin(ang)) * radius


static func _is_closest_ally_to(host: Node, bot_id: int, p: Vector2, pt: Vector2) -> bool:
	var my_d: float = p.distance_to(pt)
	for aid in host.players.keys():
		var a_int: int = int(aid)
		if a_int == bot_id or int(host.players[a_int]["hp"]) <= 0:
			continue
		if not _is_ally(host, bot_id, a_int):
			continue
		if Vector2(host.players[a_int]["p"]).distance_to(pt) + 2.0 < my_d:
			return false
	return true


static func _find_wounded_ally(host: Node, bot_id: int, p: Vector2, max_dist: float) -> Dictionary:
	var best_pos: Vector2 = Vector2.ZERO
	var best_score: float = -1e9
	var found: bool = false
	for aid in host.players.keys():
		var a_int: int = int(aid)
		if a_int == bot_id or not _is_ally(host, bot_id, a_int):
			continue
		var ast: Dictionary = host.players[a_int]
		var ahp: int = int(ast["hp"])
		if ahp <= 0:
			continue
		var amax: int = _bot_max_hp(host, ast)
		var ratio: float = float(ahp) / float(amax)
		if ratio >= 0.74:
			continue
		var ap: Vector2 = Vector2(ast["p"])
		var d: float = p.distance_to(ap)
		if d > max_dist:
			continue
		var score: float = (1.0 - ratio) * 40.0 - d + (12.0 if a_int > 0 else 0.0)
		if score > best_score:
			best_score = score
			best_pos = ap
			found = true
	return {"pos": best_pos} if found else {}


static func _find_regroup_ally(host: Node, bot_id: int, p: Vector2) -> Variant:
	var best_pos: Variant = null
	var best_score: float = -1e9
	for aid in host.players.keys():
		var a_int: int = int(aid)
		if a_int == bot_id or not _is_ally(host, bot_id, a_int):
			continue
		var ast: Dictionary = host.players[a_int]
		if int(ast["hp"]) <= 0:
			continue
		var ap: Vector2 = Vector2(ast["p"])
		var d: float = p.distance_to(ap)
		# Prefer regrouping with human teammates so players feel bots roll with them!
		var score: float = -d + (28.0 if a_int > 0 else 0.0)
		if score > best_score:
			best_score = score
			best_pos = ap
	return best_pos


static func _ally_crowd_vector(host: Node, bot_id: int, p: Vector2, enemy_pos: Vector2) -> Vector2:
	var crowd := Vector2.ZERO
	for aid in host.players.keys():
		var a_int: int = int(aid)
		if a_int == bot_id or not _is_ally(host, bot_id, a_int):
			continue
		var ast: Dictionary = host.players[a_int]
		if int(ast["hp"]) <= 0:
			continue
		var ap: Vector2 = Vector2(ast["p"])
		if ap.distance_to(enemy_pos) < 32.0 and ap.distance_to(p) < 18.0:
			crowd += (ap - p).normalized()
	return crowd


static func _find_bubble_goal(host: Node, p: Vector2, urgent_heal: bool, skip_repair: bool = false) -> Variant:
	var best_pos: Variant = null
	var best_dist: float = 48.0 if urgent_heal else 20.0
	for b in host.bubbles:
		if not bool(b.get("active", false)):
			continue
		var kind: String = str(b.get("kind", ""))
		if skip_repair and kind == "repair":
			continue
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


static func _find_repair_pad_goal(host: Node, p: Vector2, max_dist: float) -> Variant:
	if not bool(host.get("repair_pads_enabled")):
		return null
	var pads: Variant = host.get("repair_pads")
	if not (pads is Array):
		return null
	var best_pos: Variant = null
	var best_d: float = max_dist
	for pad in pads:
		if float(pad.get("cd", 0.0)) > 0.0 or int(pad.get("burst_left", 0)) <= 0:
			continue
		var pp: Vector2 = Vector2(pad["pos"])
		var d: float = p.distance_to(pp)
		if d < best_d:
			best_d = d
			best_pos = pp
	return best_pos


static func _path_clear(host: Node, from_p: Vector2, to_p: Vector2) -> bool:
	var dist: float = from_p.distance_to(to_p)
	if dist < 2.5:
		return true
	var steps: int = clampi(int(ceilf(dist / 3.0)), 2, 14)
	var prev: Vector2 = from_p
	for i in range(1, steps + 1):
		var pt: Vector2 = from_p.lerp(to_p, float(i) / float(steps))
		if MapData.circle_hits_map(host.map_data, pt, host.TANK_RADIUS * 1.1) or MapData.step_blocked(host.map_data, prev, pt):
			return false
		prev = pt
	return true


static func _pick_nav_step(host: Node, p: Vector2, target: Vector2, brain: Dictionary, delta: float) -> Vector2:
	brain["repath_t"] = float(brain["repath_t"]) - delta
	var cur_wp: Vector2 = Vector2(brain["waypoint"])
	if bool(brain["has_wp"]) and float(brain["repath_t"]) > 0.0 and p.distance_to(cur_wp) > 4.2 and cur_wp.distance_to(target) < p.distance_to(target) + 6.0:
		return cur_wp
	var pool: Array = host.map_data.get("candidate_spots", [])
	if pool.is_empty():
		return target
	var d_now: float = p.distance_to(target)
	var best: Vector2 = target
	var best_score: float = -1e9
	var stride: int = maxi(1, int(pool.size() / 28))
	var start_idx: int = host.bubble_rng.randi_range(0, stride - 1) if host.get("bubble_rng") != null else 0
	for i in range(start_idx, pool.size(), stride):
		var cand: Vector2 = Vector2(pool[i])
		var d_self: float = p.distance_to(cand)
		if d_self < 6.0 or d_self > 34.0:
			continue
		var d_tgt: float = cand.distance_to(target)
		if d_tgt >= d_now + 4.0:
			continue
		var clear_step: bool = _path_clear(host, p, cand)
		var score: float = (d_now - d_tgt) * 1.4 - d_self * 0.25 + (18.0 if clear_step else -12.0)
		if score > best_score:
			best_score = score
			best = cand
	brain["waypoint"] = best
	brain["has_wp"] = true
	brain["repath_t"] = 1.6
	return best


static func _pick_waypoint(host: Node, p: Vector2, enemy_id: int) -> Vector2:
	var pool: Array = host.map_data.get("candidate_spots", [])
	if pool.is_empty():
		pool = host._map_spawns()
	if pool.is_empty():
		return Vector2.ZERO
	var anchor: Vector2 = Vector2(host.players[enemy_id]["p"]) if enemy_id != -1 and host.players.has(enemy_id) else Vector2.ZERO
	var best: Vector2 = Vector2(pool[host.bubble_rng.randi_range(0, pool.size() - 1)])
	var best_score: float = -1e9
	for _i in range(mini(12, pool.size())):
		var cand: Vector2 = Vector2(pool[host.bubble_rng.randi_range(0, pool.size() - 1)])
		var d_self: float = p.distance_to(cand)
		if d_self < 10.0:
			continue
		var d_anchor: float = cand.distance_to(anchor)
		var score: float = -d_anchor * 0.65 - absf(d_self - 28.0) * 0.35 + host.bubble_rng.randf_range(-5.0, 5.0)
		if score > best_score:
			best_score = score
			best = cand
	return best


static func _steer_toward(host: Node, bot_id: int, s: Dictionary, p: Vector2, yaw: float, goal: Vector2, throttle_mult: float = 1.0, prof: Dictionary = {}, is_team: bool = false) -> void:
	var to_goal: Vector2 = goal - p
	if to_goal.length_squared() < 1.0:
		s["throttle"] = 0.0
		s["steer"] = 0.0
		return

	# Apply gentle hazard avoidance (fire zones, hostile mines) & teammate separation.
	var steer_vec: Vector2 = to_goal.normalized()
	if bool(prof.get("avoid_hazards", false)):
		var fz_list: Variant = host.get("fire_zones")
		if fz_list is Array:
			for fz in fz_list:
				var fp: Vector2 = Vector2(fz["pos"])
				var d: float = p.distance_to(fp)
				if d < 5.2 and d > 0.05:
					steer_vec += ((p - fp) / d) * (1.8 * (1.0 - d / 5.2))
		for mn in host.mines:
			if not _is_hostile(host, bot_id, int(mn.get("owner", 0))):
				continue
			var mp: Vector2 = Vector2(mn["pos"])
			var d: float = p.distance_to(mp)
			if d < 6.5 and d > 0.05:
				steer_vec += ((p - mp) / d) * (2.0 * (1.0 - d / 6.5))
	if is_team and float(prof.get("coop", 0.0)) > 0.0:
		for aid in host.players.keys():
			var a_int: int = int(aid)
			if a_int == bot_id or not _is_ally(host, bot_id, a_int):
				continue
			var ast: Dictionary = host.players[a_int]
			if int(ast["hp"]) <= 0:
				continue
			var ap: Vector2 = Vector2(ast["p"])
			var d: float = p.distance_to(ap)
			if d < 4.5 and d > 0.05:
				steer_vec += ((p - ap) / d) * (1.25 * (1.0 - d / 4.5))
	if steer_vec.length_squared() < 0.01:
		steer_vec = to_goal.normalized()

	var desired_yaw: float = atan2(-steer_vec.x, -steer_vec.y)
	# Check forward feelers and deflect away from walls / buildings / ledges.
	var fwd_blocked: bool = _feeler_blocked(host, p, yaw, 3.4) or _feeler_blocked(host, p, yaw, 6.0)
	if fwd_blocked:
		var left_score: float = _feeler_clearance(host, p, yaw + 0.50) + _feeler_clearance(host, p, yaw + 1.05) + _feeler_clearance(host, p, yaw + 1.50) * 0.5
		var right_score: float = _feeler_clearance(host, p, yaw - 0.50) + _feeler_clearance(host, p, yaw - 1.05) + _feeler_clearance(host, p, yaw - 1.50) * 0.5
		if left_score <= 0.1 and right_score <= 0.1:
			s["throttle"] = -0.65
			s["steer"] = 1.0
			return
		desired_yaw = yaw + (1.05 if left_score >= right_score else -1.05)
	var diff: float = angle_difference(yaw, desired_yaw)
	# In main.gd: yaw = wrapf(yaw - steer * TURN_SPEED * delta, -PI, PI)
	# So positive steer turns toward negative yaw (right), negative steer turns left.
	s["steer"] = clampf(-diff * 2.35, -1.0, 1.0)
	var abs_diff: float = absf(diff)
	if abs_diff < 0.55:
		s["throttle"] = 1.0 * throttle_mult
	elif abs_diff < 1.25:
		s["throttle"] = 0.68 * throttle_mult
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


static func _find_barrel_shot(host: Node, bot_id: int, p: Vector2, max_range: float) -> Variant:
	var barrels: Variant = host.get("barrels")
	if not (barrels is Array):
		return null
	for b in barrels:
		if not bool(b.get("active", false)):
			continue
		var bp: Vector2 = Vector2(b["pos"])
		var bd: float = p.distance_to(bp)
		if bd < 7.2 or bd > max_range:
			continue
		# Never detonate a barrel that would hurt a teammate!
		var ally_in_blast: bool = false
		var enemy_in_blast: bool = false
		for pid in host.players.keys():
			var pid_i: int = int(pid)
			if pid_i == bot_id or int(host.players[pid_i]["hp"]) <= 0:
				continue
			var d_e: float = Vector2(host.players[pid_i]["p"]).distance_to(bp)
			if d_e > 6.3:
				continue
			if _is_ally(host, bot_id, pid_i):
				ally_in_blast = true
				break
			elif _is_hostile(host, bot_id, pid_i) and float(host.players[pid_i].get("shield", 0.0)) <= 0.0:
				enemy_in_blast = true
		if enemy_in_blast and not ally_in_blast and _has_los(host.map_data, p, bp):
			return bp
	return null


static func _ally_in_line_of_fire(host: Node, bot_id: int, p: Vector2, aim_dir: Vector2, dist_to_target: float) -> bool:
	if not bool(host.get("friendly_fire")):
		return false
	for aid in host.players.keys():
		var a_int: int = int(aid)
		if a_int == bot_id or not _is_ally(host, bot_id, a_int):
			continue
		var ast: Dictionary = host.players[a_int]
		if int(ast["hp"]) <= 0:
			continue
		var to_ally: Vector2 = Vector2(ast["p"]) - p
		var proj: float = to_ally.dot(aim_dir)
		if proj <= 0.5 or proj >= dist_to_target:
			continue
		var perp_d: float = (to_ally - aim_dir * proj).length()
		if perp_d < 1.65:
			return true
	return false


static func _aim_and_fire(host: Node, bot_id: int, s: Dictionary, brain: Dictionary, delta: float, enemy_id: int, enemy_dist: float, enemy_los: bool, prof: Dictionary = {}) -> void:
	var p: Vector2 = Vector2(s["p"])
	var aim_yaw: float = float(brain["aim_yaw"])
	var target_yaw: float = float(s["yaw"])
	var should_fire: bool = false
	var p_aim_rate: float = float(prof.get("aim_rate", 4.8))
	var p_wobble: float = float(prof.get("wobble", 0.032))
	var p_lead: float = float(prof.get("lead_mult", 0.68))
	var p_fire_arc: float = float(prof.get("fire_arc", 0.21))
	var p_los_range: float = float(prof.get("los_range", 54.0))
	var p_pause_min: float = float(prof.get("fire_pause_min", 0.0))
	var p_pause_max: float = float(prof.get("fire_pause_max", 0.0))
	var weapon_range: float = _bot_weapon_range(host, s)
	var max_fire_dist: float = minf(p_los_range - 1.5, weapon_range + 1.5)

	# Opportunistic explosive barrel detonation on Hard/Insane!
	var barrel_target: Variant = _find_barrel_shot(host, bot_id, p, max_fire_dist) if bool(prof.get("shoot_barrels", false)) else null
	if barrel_target != null:
		var bp: Vector2 = Vector2(barrel_target)
		var to_b: Vector2 = bp - p
		target_yaw = wrapf(atan2(-to_b.x, -to_b.y), -PI, PI)
		var b_diff: float = angle_difference(aim_yaw, target_yaw)
		aim_yaw = wrapf(aim_yaw + clampf(b_diff, -p_aim_rate * delta, p_aim_rate * delta), -PI, PI)
		if absf(angle_difference(aim_yaw, target_yaw)) < p_fire_arc * 0.85 and float(brain.get("fire_delay_t", 0.0)) <= 0.0:
			var aim_dir_b := Vector2(-sin(aim_yaw), -cos(aim_yaw))
			if not _ally_in_line_of_fire(host, bot_id, p, aim_dir_b, to_b.length()):
				should_fire = true
	elif enemy_id != -1 and host.players.has(enemy_id):
		var target: Dictionary = host.players[enemy_id]
		var tp: Vector2 = Vector2(target["p"])
		# Predictive lead using actual target class speed & bot's actual class shell speed.
		var t_yaw: float = float(target["yaw"])
		var t_spd: float = _target_move_speed(host, target)
		var t_vel: Vector2 = Vector2(-sin(t_yaw), -cos(t_yaw)) * float(target["throttle"]) * t_spd
		var my_sh_spd: float = maxf(10.0, _bot_shell_speed(host, s))
		var lead_t: float = clampf(enemy_dist / my_sh_spd, 0.0, 1.35) * p_lead
		var predicted: Vector2 = tp + t_vel * lead_t
		var to_target: Vector2 = predicted - p
		if to_target.length_squared() > 0.01:
			var wobble: float = sin(float(brain["wobble_t"]) * 3.1) * p_wobble
			target_yaw = wrapf(atan2(-to_target.x, -to_target.y) + wobble, -PI, PI)
		var diff: float = angle_difference(aim_yaw, target_yaw)
		var max_step: float = p_aim_rate * delta
		aim_yaw = wrapf(aim_yaw + clampf(diff, -max_step, max_step), -PI, PI)
		var shield_up: bool = float(target.get("shield", 0.0)) > 0.0
		if enemy_los and not shield_up and enemy_dist < max_fire_dist and absf(angle_difference(aim_yaw, target_yaw)) < p_fire_arc:
			if float(brain.get("fire_delay_t", 0.0)) <= 0.0:
				var aim_dir := Vector2(-sin(aim_yaw), -cos(aim_yaw))
				if not _ally_in_line_of_fire(host, bot_id, p, aim_dir, enemy_dist):
					should_fire = true
					if p_pause_max > 0.0:
						brain["fire_delay_t"] = host.bubble_rng.randf_range(p_pause_min, p_pause_max)
	else:
		var diff: float = angle_difference(aim_yaw, target_yaw)
		var max_step: float = maxf(2.2, p_aim_rate * 0.8) * delta
		aim_yaw = wrapf(aim_yaw + clampf(diff, -max_step, max_step), -PI, PI)
	brain["aim_yaw"] = aim_yaw
	s["aim"] = Vector2(-sin(aim_yaw), -cos(aim_yaw))
	s["fire"] = should_fire
