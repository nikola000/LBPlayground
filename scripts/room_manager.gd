extends RefCounted
## Server-side room state binding, room code generation, and room lookup helpers.

const RoomState = preload("res://scripts/room_state.gd")
const ModeSystem = preload("res://scripts/mode_system.gd")
const BubbleSystem = preload("res://scripts/bubble_system.gd")
const BotAI = preload("res://scripts/bot_ai.gd")
const BarrelSystem = preload("res://scripts/barrel_system.gd")
const CoverSystem = preload("res://scripts/cover_system.gd")
const RepairPadSystem = preload("res://scripts/repair_pad_system.gd")
const ServerHardening = preload("res://scripts/server_hardening.gd")


static func bind_room(host: Node, room: RoomState) -> void:
	host.active_room_code = room.code
	host.active_room_private = room.is_private
	host.active_room_host_id = room.host_id
	host.players = room.players
	host.shells = room.shells
	host.mines = room.mines
	host.bubbles = room.bubbles
	host.barrels = room.barrels
	host.fire_zones = room.fire_zones
	host.covers = room.covers
	host.repair_pads = room.repair_pads
	host.bot_brains = room.bot_brains
	host.lag_hist = room.lag_hist
	host.bot_target_count = room.bot_target_count
	host.bot_difficulty = room.bot_difficulty
	host.next_shell_id = room.next_shell_id
	host.next_mine_id = room.next_mine_id
	host.next_bubble_id = room.next_bubble_id
	host.active_match = room.active_match
	host.finished_match = room.finished_match
	host.winner_id = room.winner_id
	host.time_left = room.time_left
	host.rematch_votes = room.rematch_votes
	host.rematch_countdown = room.rematch_countdown
	host.snapshot_clock = room.snapshot_clock
	host.state_serial = room.state_serial
	host.round_id = room.round_id
	host.game_mode = room.game_mode
	host.powerup_freq = room.powerup_freq
	host.match_length = room.match_length
	host.win_rule = room.win_rule
	host.score_target = room.score_target
	host.class_rule = room.class_rule
	host.friendly_fire = room.friendly_fire
	host.sudden_death_enabled = room.sudden_death_enabled
	host.sudden_death_active = room.sudden_death_active
	host.sd_contenders = room.sd_contenders
	host.prep_timer = room.prep_timer
	host.prep_ready = room.prep_ready
	host.room_time_of_day = room.time_of_day
	host.minimap_enabled = room.minimap_enabled
	host.arena_layout = room.arena_layout
	host.repair_pads_enabled = room.repair_pads_enabled
	host.team_count = room.team_count
	host.team_colors = room.team_colors
	host.in_lobby = room.in_lobby
	host.lobby_ready = room.lobby_ready
	host.team_scores = room.team_scores
	host.capture_owner = room.capture_owner
	host.capture_zone_pos = room.capture_zone_pos
	host.koth_timer = room.koth_timer
	host.koth_spot_idx = room.koth_spot_idx
	host.koth_next_spot = room.koth_next_spot
	host.koth_warned = room.koth_warned
	host.lts_round_timer = room.lts_round_timer
	host.lts_ring_radius = room.lts_ring_radius
	host.lts_round_pause = room.lts_round_pause
	host.vip_round_pause = room.vip_round_pause
	host.boss_id = room.boss_id
	host.vip_ids = room.vip_ids
	host.ctf_cores = room.ctf_cores
	host.supply_drop = room.supply_drop
	host.supply_drop_next_t = room.supply_drop_next_t
	host.mvp_awards = room.mvp_awards
	host.disconnected_seats = room.disconnected_seats


static func unbind_room(host: Node, room: RoomState) -> void:
	room.is_private = host.active_room_private
	room.host_id = host.active_room_host_id
	room.players = host.players
	room.shells = host.shells
	room.mines = host.mines
	room.bubbles = host.bubbles
	room.barrels = host.barrels
	room.fire_zones = host.fire_zones
	room.covers = host.covers
	room.repair_pads = host.repair_pads
	room.bot_brains = host.bot_brains
	room.lag_hist = host.lag_hist
	room.bot_target_count = host.bot_target_count
	room.bot_difficulty = host.bot_difficulty
	room.next_shell_id = host.next_shell_id
	room.next_mine_id = host.next_mine_id
	room.next_bubble_id = host.next_bubble_id
	room.active_match = host.active_match
	room.finished_match = host.finished_match
	room.winner_id = host.winner_id
	room.time_left = host.time_left
	room.rematch_votes = host.rematch_votes
	room.rematch_countdown = host.rematch_countdown
	room.snapshot_clock = host.snapshot_clock
	room.state_serial = host.state_serial
	room.round_id = host.round_id
	room.game_mode = host.game_mode
	room.powerup_freq = host.powerup_freq
	room.match_length = host.match_length
	room.win_rule = host.win_rule
	room.score_target = host.score_target
	room.class_rule = host.class_rule
	room.friendly_fire = host.friendly_fire
	room.sudden_death_enabled = host.sudden_death_enabled
	room.sudden_death_active = host.sudden_death_active
	room.sd_contenders = host.sd_contenders
	room.prep_timer = host.prep_timer
	room.prep_ready = host.prep_ready
	room.time_of_day = host.room_time_of_day
	room.minimap_enabled = host.minimap_enabled
	room.arena_layout = host.arena_layout
	room.repair_pads_enabled = host.repair_pads_enabled
	room.team_count = host.team_count
	room.team_colors = host.team_colors
	room.in_lobby = host.in_lobby
	room.lobby_ready = host.lobby_ready
	room.team_scores = host.team_scores
	room.capture_owner = host.capture_owner
	room.capture_zone_pos = host.capture_zone_pos
	room.koth_timer = host.koth_timer
	room.koth_spot_idx = host.koth_spot_idx
	room.koth_next_spot = host.koth_next_spot
	room.koth_warned = host.koth_warned
	room.lts_round_timer = host.lts_round_timer
	room.lts_ring_radius = host.lts_ring_radius
	room.lts_round_pause = host.lts_round_pause
	room.vip_round_pause = host.vip_round_pause
	room.boss_id = host.boss_id
	room.vip_ids = host.vip_ids
	room.ctf_cores = host.ctf_cores
	room.supply_drop = host.supply_drop
	room.supply_drop_next_t = host.supply_drop_next_t
	room.mvp_awards = host.mvp_awards
	room.disconnected_seats = host.disconnected_seats
	host.active_room_code = ""
	host.active_room_private = false
	host.active_room_host_id = 0


static func generate_room_code(host: Node) -> String:
	for _attempt in range(64):
		var code: String = "%04d" % host.bubble_rng.randi_range(1000, 9999)
		if not host.rooms.has(code):
			return code
	for n in range(1000, 10000):
		var code: String = "%04d" % n
		if not host.rooms.has(code):
			return code
	return "9999"


static func sanitize_room_code(raw: String) -> String:
	var out: String = ""
	for i in range(raw.length()):
		var ch: String = raw.substr(i, 1)
		var c: int = ch.unicode_at(0)
		if c >= 48 and c <= 57:
			out += ch
			if out.length() >= 4:
				break
	return out


static func create_room_internal(host: Node, creator_id: int, is_private: bool, mode_name: String, bots: int, pfreq: String = "normal", start_in_lobby: bool = false) -> RoomState:
	if host.rooms.size() >= host.MAX_ROOMS:
		return null
	var valid_mode: String = mode_name if ModeSystem.MODES.has(mode_name) else "ffa"
	var valid_pfreq: String = BubbleSystem.sanitize_freq(pfreq)
	var clamped_bots: int = clampi(bots, 0, BotAI.MAX_BOTS)
	var code: String = generate_room_code(host)
	var room := RoomState.new(code, is_private, creator_id, valid_mode, clamped_bots, host.ROUND_LENGTH, valid_pfreq, start_in_lobby)
	room.capture_zone_pos = ModeSystem.get_capture_zone_center(host.map_data)
	host.rooms[code] = room
	bind_room(host, room)
	host._reset_bubbles()
	BarrelSystem.reset_barrels(host)
	CoverSystem.reset_covers(host)
	RepairPadSystem.reset_pads(host)
	unbind_room(host, room)
	print("ROOM_CREATED code=%s priv=%s mode=%s bots=%d pfreq=%s host=%d rooms=%d" % [code, str(is_private), valid_mode, clamped_bots, valid_pfreq, creator_id, host.rooms.size()])
	return room


static func find_quick_play_room(host: Node, preferred_mode_name: String, avoid_code: String = "") -> RoomState:
	var best_match: RoomState = null
	var best_match_humans: int = -1
	var best_any: RoomState = null
	var best_any_humans: int = -1
	var clean_avoid: String = host._sanitize_room_code(avoid_code) if not avoid_code.is_empty() else ""
	for code in host.rooms.keys():
		var r: RoomState = host.rooms[code]
		if r.is_private:
			continue
		if not clean_avoid.is_empty() and str(r.code) == clean_avoid:
			continue
		var h: int = r.human_count()
		if h >= host.MAX_CLIENTS:
			continue
		if r.game_mode == preferred_mode_name and h > best_match_humans:
			best_match = r
			best_match_humans = h
		if h > best_any_humans:
			best_any = r
			best_any_humans = h
	return best_match if best_match != null else best_any


static func build_public_room_list(host: Node) -> Array:
	var out: Array = []
	for code in host.rooms.keys():
		var r: RoomState = host.rooms[code]
		if r.is_private:
			continue
		out.append({
			"code": r.code,
			"mode": r.game_mode,
			"humans": r.human_count(),
			"bots": r.bot_count(),
			"max": host.MAX_CLIENTS,
			"active": r.active_match,
			"host": r.host_name(),
			"tod": r.time_of_day,
			"bdiff": r.bot_difficulty
		})
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["humans"]) > int(b["humans"]))
	return out


static func pick_smart_spawn(host: Node, spawning_id: int, team_override: int = -1) -> Dictionary:
	var pool: Array = host.map_data.get("candidate_spots", [])
	if pool.is_empty():
		pool = host._map_spawns()
	var my_team: int = team_override
	if my_team < 0 and host.players.has(spawning_id):
		my_team = int(host.players[spawning_id].get("team", 0))
	var is_team_now: bool = ModeSystem.is_team_active(host.game_mode, host.team_count) and my_team >= 1
	var alive_hostiles: Array[Vector2] = []
	for oid in host.players.keys():
		if oid == spawning_id:
			continue
		var os: Dictionary = host.players[oid]
		if int(os.get("hp", 0)) <= 0:
			continue
		if is_team_now and int(os.get("team", 0)) == my_team:
			continue
		alive_hostiles.append(Vector2(os["p"]))
	# In team modes, prefer spawning on the team's own sector plateau (upper, then lower) when safe.
	if is_team_now:
		for pkind in ["upper", "lower"]:
			var base_c: Vector2 = ModeSystem.get_team_base_pos(host.map_data, my_team, host.team_colors, pkind)
			var base_spots: Array[Dictionary] = []
			for raw_p in pool:
				var bp: Vector2 = Vector2(raw_p)
				var bd: float = bp.distance_to(base_c)
				if bd > 16.0:
					continue
				if host._position_blocked(bp, spawning_id):
					continue
				var min_en: float = 1e9
				for ep in alive_hostiles:
					min_en = minf(min_en, bp.distance_to(ep))
				if min_en >= 18.0:
					base_spots.append({"pos": bp, "score": min_en - bd * 0.6})
			if not base_spots.is_empty():
				base_spots.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
				var top_b: int = mini(6, base_spots.size())
				return {"ok": true, "pos": Vector2(base_spots[host.bubble_rng.randi_range(0, top_b - 1)]["pos"])}
	var safe_candidates: Array[Dictionary] = []
	var fallback_candidates: Array[Dictionary] = []
	var boss_pos := Vector2.ZERO
	var avoid_boss: bool = (host.game_mode == "juggernaut" and host.boss_id != 0 and spawning_id != host.boss_id and host.players.has(host.boss_id) and int(host.players[host.boss_id].get("hp", 0)) > 0)
	if avoid_boss:
		boss_pos = Vector2(host.players[host.boss_id]["p"])
	for raw_p in pool:
		var p: Vector2 = Vector2(raw_p)
		if host._position_blocked(p, spawning_id):
			continue
		if alive_hostiles.is_empty():
			safe_candidates.append({"pos": p, "score": 0.0})
			continue
		var min_dist: float = 1e9
		for ep in alive_hostiles:
			min_dist = minf(min_dist, p.distance_to(ep))
		if avoid_boss and p.distance_to(boss_pos) < 26.0:
			fallback_candidates.append({"pos": p, "score": min_dist * 0.5})
			continue
		var band_score: float = min_dist if min_dist <= 75.0 else (75.0 - (min_dist - 75.0) * 0.25)
		if min_dist >= 22.0:
			safe_candidates.append({"pos": p, "score": band_score})
		else:
			fallback_candidates.append({"pos": p, "score": min_dist})
	var chosen_pool: Array[Dictionary] = safe_candidates if not safe_candidates.is_empty() else fallback_candidates
	if chosen_pool.is_empty():
		return {"ok": false, "pos": Vector2.ZERO}
	if not alive_hostiles.is_empty():
		chosen_pool.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["score"]) > float(b["score"]))
	var top_count: int = chosen_pool.size() if alive_hostiles.is_empty() else mini(48, chosen_pool.size())
	var idx: int = host.bubble_rng.randi_range(0, top_count - 1)
	return {"ok": true, "pos": Vector2(chosen_pool[idx]["pos"])}


static func place_player_at_free_spawn(host: Node, state: Dictionary, spawning_id: int) -> bool:
	var pick: Dictionary = pick_smart_spawn(host, spawning_id, int(state.get("team", 0)))
	var chosen := Vector2.ZERO
	var found: bool = bool(pick["ok"])
	if found:
		chosen = Vector2(pick["pos"])
	else:
		var sp_list: Array = host._map_spawns()
		for offset in range(sp_list.size()):
			var spawn_point: Vector2 = sp_list[(int(state["slot"]) + offset) % sp_list.size()]
			if not host._position_blocked(spawn_point, spawning_id):
				chosen = spawn_point
				found = true
				break
	if not found:
		return false
	var facing: Vector2 = -chosen.normalized() if chosen.length_squared() > 0.01 else Vector2(0.0, -1.0)
	var angle: float = atan2(-facing.x, -facing.y)
	state["yaw"] = angle
	state["turret"] = angle
	state["p"] = chosen
	state["spawn_p"] = chosen
	state["spawn_swap_ok"] = true
	return true


static func place_all_players_for_round_start(host: Node) -> void:
	var is_tm: bool = ModeSystem.is_team_active(host.game_mode, host.team_count)
	if not is_tm:
		var ids: Array = host.players.keys()
		ids.sort()
		if host.game_mode == "juggernaut" and host.boss_id != 0 and ids.has(host.boss_id):
			ids.erase(host.boss_id)
			ids.push_front(host.boss_id)
		for id in ids:
			place_player_at_free_spawn(host, host.players[id], int(id))
		return
	var tc: int = ModeSystem.effective_team_count(host.game_mode, host.team_count)
	for tm in range(1, tc + 1):
		var members: Array[int] = []
		for id in host.players.keys():
			if int(host.players[id].get("team", 0)) == tm:
				members.append(int(id))
		members.sort()
		if members.is_empty():
			continue
		if host.game_mode == "vip":
			var vid: int = int(host.vip_ids.get(tm, 0))
			if vid != 0 and members.has(vid):
				members.erase(vid)
				members.insert(members.size() / 2, vid)
		var base_c: Vector2 = ModeSystem.get_team_base_pos(host.map_data, tm, host.team_colors, "upper")
		var fwd: Vector2 = (-base_c).normalized() if base_c.length_squared() > 1.0 else Vector2(0.0, -1.0)
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var angle: float = atan2(-fwd.x, -fwd.y)
		var n: int = members.size()
		for mi in range(n):
			var pid: int = members[mi]
			var st: Dictionary = host.players[pid]
			var lateral: float = (float(mi) - float(n - 1) * 0.5) * 4.2
			var placed: bool = false
			var try_offsets: Array[Vector2] = [
				right * lateral,
				right * lateral - fwd * 3.8,
				right * lateral + fwd * 3.8,
				Vector2(lateral * 0.7, 0.0),
				Vector2(0.0, lateral * 0.7)
			]
			for off in try_offsets:
				var cand: Vector2 = base_c + off
				if not host._position_blocked(cand, pid) and not host.MapData.step_blocked(host.map_data, base_c, cand):
					st["p"] = cand
					st["yaw"] = angle
					st["turret"] = angle
					st["spawn_p"] = cand
					st["spawn_swap_ok"] = true
					placed = true
					break
			if not placed:
				place_player_at_free_spawn(host, st, pid)


static func start_round(host: Node, keep_positions: bool = false) -> void:
	host.round_id += 1
	host.shells.clear()
	host.mines.clear()
	host._reset_bubbles()
	BarrelSystem.reset_barrels(host)
	CoverSystem.reset_covers(host)
	RepairPadSystem.reset_pads(host)
	host.rematch_votes.clear()
	host.rematch_countdown = 0.0
	host.in_lobby = false
	host.team_scores = {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
	host.capture_owner = 0
	host.active_match = true
	host.finished_match = false
	host.winner_id = 0
	host.time_left = ModeSystem.match_length_seconds(host.match_length) if ModeSystem.is_time_limit_active(host.match_length, host.win_rule) else 300.0
	ServerHardening.reset_room_afk(host.players)
	ModeSystem.rebalance_teams(host)
	for id in host.players.keys():
		var slot: int = int(host.players[id]["slot"])
		var cidx: int = host.TankClasses.clamp_class(int(host.players[id].get("pending_class_idx", host.players[id].get("class_idx", 0))))
		if host.game_mode == "evolution":
			cidx = 0
		elif host.class_rule != "all":
			cidx = ModeSystem.forced_class_for_rule(host.class_rule, host.bubble_rng, cidx)
		var fresh: Dictionary = host._initial_player(slot, cidx)
		if host.UpgradeSystem.is_forge(host):
			host.UpgradeSystem.init_player(fresh, true)
		elif host.game_mode == "instagib":
			fresh["hp"] = 1
			fresh["max_hp"] = 1
			fresh["shield"] = 0.7
		else:
			fresh["max_hp"] = host.TankClasses.max_hp(cidx)
		fresh["mode_pts"] = 0.0
		fresh["zone_t"] = 0.0
		fresh["captures"] = 0
		fresh["longest_kill_m"] = 0.0
		fresh["seq"] = host.players[id]["seq"]
		fresh["name"] = host.players[id].get("name", "P%d" % (slot + 1))
		fresh["rate_drops"] = host.players[id].get("rate_drops", 0)
		fresh["ping_ms"] = int(host.players[id].get("ping_ms", -1))
		fresh["color_idx"] = int(host.players[id].get("color_idx", -1))
		fresh["rank"] = int(host.players[id].get("rank", 0))
		fresh["skin"] = int(host.players[id].get("skin", 0))
		fresh["team"] = int(host.players[id].get("team", 0))
		fresh["is_bot"] = bool(host.players[id].get("is_bot", int(id) < 0))
		if keep_positions and int(host.players[id]["hp"]) > 0:
			for field in ["p", "yaw", "turret", "throttle", "steer", "aim", "fire", "input_ms"]:
				fresh[field] = host.players[id][field]
		host.players[id] = fresh
		if int(id) < 0:
			if host.UpgradeSystem.is_forge(host):
				host.UpgradeSystem.bot_spend_points(host, int(id))
	ModeSystem.init_round_mode_state(host)
	if not keep_positions:
		place_all_players_for_round_start(host)
	else:
		for id in host.players.keys():
			if int(host.players[id]["hp"]) <= 0:
				place_player_at_free_spawn(host, host.players[id], int(id))
	for id in host.players.keys():
		if int(id) < 0:
			host.bot_brains[id] = BotAI._new_brain(Vector2(host.players[id]["p"]), float(host.players[id]["turret"]), int(id))
	host.prep_ready.clear()
	host.prep_timer = ModeSystem.prep_duration_for(host.game_mode) if (not keep_positions and host.players.size() >= 2) else 0.0
	print("ROUND_START mode=%s clients=%d prep=%.1fs" % [host.game_mode, host.players.size(), host.prep_timer])
	host._send_lifecycle()


static func make_snapshot(host: Node, include_static: bool = true, include_player_meta: bool = true) -> Dictionary:
	host.state_serial += 1
	var full_players: bool = include_static or include_player_meta
	var player_data: Dictionary = {}
	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		if full_players:
			player_data[id] = [
				s["p"], s["yaw"], s["turret"], s["hp"], s["kills"], s["deaths"], s["slot"],
				s["respawn"], s["shield"], s["seq"], s["throttle"], s["steer"], s["fx"], s["fx_t"],
				s.get("name", "P%d" % (int(s["slot"]) + 1)), (host.rematch_votes.has(id) or (int(id) < 0 and host.finished_match)),
				int(s.get("dmg_dealt", 0)), int(s.get("dmg_taken", 0)), int(s.get("healed", 0)),
				int(s.get("ping_ms", -1)), int(s.get("color_idx", -1)),
				float(s.get("dash_cd", 0.0)), int(s.get("team", 0)),
				host.lobby_ready.has(id), int(s.get("class_idx", 0)),
				(clampi(int(round(100.0 * float(int(s.get("shots_hit", 0))) / float(int(s.get("shots_fired", 0))))), 0, 100) if int(s.get("shots_fired", 0)) > 0 else -1),
				clampi(int(s.get("rank", 0)), 0, 9),
				clampi(int(s.get("skin", 0)), 0, 5)
			]
		else:
			# Slim 15 Hz dynamic tuple (15 fields); client merges into cached 25-field player record.
			player_data[id] = [
				s["p"], s["yaw"], s["turret"], s["hp"], s["kills"], s["deaths"], s["slot"],
				s["respawn"], s["shield"], s["seq"], s["throttle"], s["steer"], s["fx"], s["fx_t"],
				float(s.get("dash_cd", 0.0))
			]
	var shell_data: Array = []
	for s in host.shells:
		var ml: float = float(s.get("max_life", 2.1))
		shell_data.append([s["id"], s["p"], s["owner"], ml - float(s["life"]), int(s.get("dmg", host.SHELL_DAMAGE)) > host.SHELL_DAMAGE, bool(s.get("rail", false)), bool(s.get("he", false))])
	var out: Dictionary = {
		"proto": host.PROTOCOL_VERSION,
		"serial": host.state_serial, "round": host.round_id,
		"st": host.server_phys_tick,
		"p": player_data, "s": shell_data, "active": host.active_match,
		"finished": host.finished_match, "winner": host.winner_id,
		"time": host.time_left, "votes": host.rematch_votes.size(),
		"rematch_t": snappedf(host.rematch_countdown, 0.1) if host.finished_match else 0.0,
		"lobby": host.in_lobby
	}
	var afk_map: Dictionary = {}
	for pid_v in host.players.keys():
		if int(pid_v) <= 0:
			continue
		var st_afk: Dictionary = ServerHardening.afk_status_for(host, host.players[pid_v])
		if int(st_afk["stage"]) > 0:
			var rem_val: float = float(st_afk["rem"])
			afk_map[int(pid_v)] = [int(st_afk["stage"]), (-1 if rem_val < 0.0 else maxi(1, int(ceil(rem_val))))]
	if not afk_map.is_empty():
		out["afk"] = afk_map
	if full_players:
		out["bots"] = host.bot_target_count
		out["bdiff"] = host.bot_difficulty
		var bdiffs_map: Dictionary = {}
		for b_pid in host.players.keys():
			if int(b_pid) < 0:
				bdiffs_map[int(b_pid)] = BotAI.get_bot_difficulty(host, host.players[b_pid])
		if not bdiffs_map.is_empty():
			out["bdiffs"] = bdiffs_map
		out["humans"] = BotAI.human_count(host)
		out["mode"] = host.game_mode
		out["pfreq"] = host.powerup_freq
		out["mlen"] = host.match_length
		out["wrule"] = host.win_rule
		out["stgt"] = host.score_target
		out["crule"] = host.class_rule
		out["ff"] = host.friendly_fire
		out["sd"] = host.sudden_death_enabled
		out["tod"] = host.room_time_of_day
		out["mmap"] = host.minimap_enabled
		out["lay"] = host.arena_layout
		out["rpad"] = host.repair_pads_enabled
		out["tc"] = ModeSystem.effective_team_count(host.game_mode, host.team_count) if ModeSystem.is_team_active(host.game_mode, host.team_count) else (0 if host.game_mode == "forge" else 2)
		out["tcol"] = host.team_colors.duplicate()
		out["room"] = host.active_room_code
		out["priv"] = host.active_room_private
		out["host"] = host.active_room_host_id
	if host.game_mode == "forge":
		var fg_data: Dictionary = {}
		for id in host.players.keys():
			var s_fg: Dictionary = host.players[id]
			fg_data[id] = [
				int(s_fg.get("up", 0)),
				host.UpgradeSystem.get_levels(s_fg),
				int(round(float(s_fg.get("es", 0.0)))),
				int(s_fg.get("esm", 0)),
				int(s_fg.get("max_hp", host.UpgradeSystem.BASE_HP))
			]
		out["fg"] = fg_data
	if host.prep_timer > 0.0:
		out["prep_t"] = snappedf(host.prep_timer, 0.1)
		out["prep_r"] = host.prep_ready.size()
	if ModeSystem.can_choose_class(host.game_mode, host.class_rule):
		var sswap_ids: Array[int] = []
		for id in host.players.keys():
			var sp_s: Dictionary = host.players[id]
			if int(sp_s.get("hp", 0)) > 0 and bool(sp_s.get("spawn_swap_ok", false)):
				sswap_ids.append(int(id))
		if not sswap_ids.is_empty():
			out["sswap"] = sswap_ids
	if host.sudden_death_active:
		out["sda"] = true
		out["sdc"] = host.sd_contenders.duplicate()
	if not host.mines.is_empty():
		var mine_data: Array = []
		for m in host.mines:
			mine_data.append([m["id"], m["pos"], m["owner"], float(m["arm"]) <= 0.0])
		out["mn"] = mine_data
	if host.in_lobby:
		out["lvotes"] = host.lobby_ready.size()
	if ModeSystem.is_team_active(host.game_mode, host.team_count):
		out["ts1"] = float(host.team_scores.get(1, 0.0))
		out["ts2"] = float(host.team_scores.get(2, 0.0))
		out["ts"] = [
			float(host.team_scores.get(1, 0.0)),
			float(host.team_scores.get(2, 0.0)),
			float(host.team_scores.get(3, 0.0)),
			float(host.team_scores.get(4, 0.0))
		]
		var tbases_arr: Array = []
		var tc_b: int = ModeSystem.effective_team_count(host.game_mode, host.team_count)
		for tm_b in range(1, tc_b + 1):
			tbases_arr.append([tm_b, ModeSystem.team_sector_idx(tm_b, host.team_colors), ModeSystem.get_team_base_pos(host.map_data, tm_b, host.team_colors, "upper")])
		out["tbases"] = tbases_arr
	if host.game_mode == "capture" or host.game_mode == "koth":
		out["cz_pos"] = host.capture_zone_pos
		out["cz_own"] = host.capture_owner
		if host.game_mode == "koth" and host.koth_warned:
			out["koth_next"] = host.koth_next_spot
	if host.game_mode == "lts":
		out["cz_pos"] = host.capture_zone_pos
		out["lts_r"] = snappedf(host.lts_ring_radius, 0.1)
	if host.game_mode == "juggernaut":
		out["boss"] = host.boss_id
	if host.game_mode == "vip":
		out["vip"] = [int(host.vip_ids.get(1, 0)), int(host.vip_ids.get(2, 0))]
	if host.game_mode == "ctf" and not host.ctf_cores.is_empty():
		var ctf_arr: Array = []
		for tm in [1, 2]:
			if host.ctf_cores.has(tm):
				var cc: Dictionary = host.ctf_cores[tm]
				ctf_arr.append([tm, cc["home"], cc["pos"], int(cc.get("carrier", 0))])
		out["ctf"] = ctf_arr
	if host.game_mode in ["koth", "lts", "juggernaut"]:
		var pts_map: Dictionary = {}
		for id in host.players.keys():
			pts_map[id] = snappedf(float(host.players[id].get("mode_pts", 0.0)), 0.1)
		out["pts"] = pts_map
	if not host.supply_drop.is_empty():
		out["sdrop"] = [host.supply_drop["pos"], str(host.supply_drop.get("state", "incoming")), snappedf(float(host.supply_drop.get("timer", 0.0)), 0.1)]
	if host.finished_match and not host.mvp_awards.is_empty():
		out["mvp"] = host.mvp_awards
	if include_static:
		var bubble_data: Array = []
		for b in host.bubbles:
			if bool(b["active"]):
				bubble_data.append([b["id"], b["pos"], b["kind"], b["mystery"]])
		var barrel_data: Array = []
		for br in host.barrels:
			if bool(br["active"]):
				barrel_data.append([br["id"], br["pos"]])
		var cover_data: Array = []
		for cv in host.covers:
			if int(cv["hp"]) > 0:
				cover_data.append([cv["id"], cv["pos"], cv["kind"], cv["hp"], cv["max_hp"]])
		out["b"] = bubble_data
		out["br"] = barrel_data
		out["cv"] = cover_data
		out["rpads"] = RepairPadSystem.pack_pads(host)
	return out
