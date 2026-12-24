extends RefCounted
## Server-side room/lobby RPC logic (presets, rules, teams, bots, Forge upgrades)
## and client-side lobby UI action handlers. Extracted from main.gd.

const RoomState = preload("res://scripts/room_state.gd")


static func _host_room_check(host: Node, sender_id: int, deny_msg: String = "") -> RoomState:
	if not host.ServerHardening.check_rate_limit(host, sender_id, "lobby"):
		return null
	var room: RoomState = host._get_peer_room(sender_id)
	if room == null:
		return null
	host._bind_room(room)
	if host.active_room_host_id != 0 and sender_id != host.active_room_host_id:
		if not deny_msg.is_empty() and host._is_connected_enet_peer(sender_id):
			host.feed_event.rpc_id(sender_id, deny_msg, "ffcf70")
		host._unbind_room(room)
		return null
	return room


static func set_bot_count(host: Node, count: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id, "Only the Room Host can change AI bots.")
	if room == null:
		return
	if not host.players.has(sender_id):
		host._unbind_room(room)
		return
	var clamped: int = clampi(count, 0, host.BotAI.MAX_BOTS)
	if clamped == host.bot_target_count:
		host._unbind_room(room)
		return
	host.bot_target_count = clamped
	host.BotAI.sync_bots(host)
	if host.finished_match:
		host.rematch_countdown = host.AUTO_REMATCH_SECONDS
		host._send_lifecycle()
	var pname: String = str(host.players[sender_id].get("name", "Player"))
	host._room_feed_event("%s set AI Bots: %s" % [pname, "OFF" if clamped == 0 else str(clamped)], "7fd4ff")
	host._unbind_room(room)


static func set_bot_difficulty(host: Node, diff: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id, "Only the Room Host can change AI difficulty.")
	if room == null:
		return
	if not host.players.has(sender_id):
		host._unbind_room(room)
		return
	var clamped: int = host.BotAI.clamp_difficulty(diff)
	var changed_any: bool = (clamped != host.bot_difficulty)
	host.bot_difficulty = clamped
	for pid in host.players.keys():
		if int(pid) < 0:
			if int(host.players[pid].get("bot_diff", clamped)) != clamped:
				changed_any = true
			host.players[pid]["bot_diff"] = clamped
	if not changed_any:
		host._unbind_room(room)
		return
	if host.finished_match:
		host.rematch_countdown = host.AUTO_REMATCH_SECONDS
	var pname: String = str(host.players[sender_id].get("name", "Player"))
	host._room_feed_event("%s set AI Difficulty: %s" % [pname, host.BotAI.diff_label(host.bot_difficulty)], "7fd4ff")
	host._send_lifecycle()
	host._unbind_room(room)


static func add_one_bot_in_bound_room(host: Node) -> bool:
	var humans: int = host.BotAI.human_count(host)
	var cur_bots: int = host.BotAI.bot_count(host)
	var max_allowed: int = mini(host.BotAI.MAX_BOTS, host.MAX_CLIENTS - humans)
	if cur_bots >= max_allowed or host.players.size() >= host.MAX_CLIENTS:
		return false
	host.bot_target_count = cur_bots + 1
	host.BotAI.sync_bots(host)
	if host.ModeSystem.is_team_active(host.game_mode, host.team_count):
		host.ModeSystem.rebalance_teams(host)
	return host.BotAI.bot_count(host) > cur_bots


static func add_one_bot(host: Node) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id, "Only the Room Host can add bots.")
	if room == null:
		return
	if add_one_bot_in_bound_room(host):
		if host.finished_match:
			host.rematch_countdown = host.AUTO_REMATCH_SECONDS
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s added a bot (%d bots in room)." % [pname, host.BotAI.bot_count(host)], "74f2ce")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_single_bot_difficulty_in_bound_room(host: Node, bot_id: int, diff: int) -> bool:
	if bot_id >= 0 or not host.players.has(bot_id):
		return false
	var clamped: int = host.BotAI.clamp_difficulty(diff)
	if int(host.players[bot_id].get("bot_diff", host.bot_difficulty)) == clamped:
		return false
	host.players[bot_id]["bot_diff"] = clamped
	return true


static func set_single_bot_difficulty(host: Node, bot_id: int, diff: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id, "Only the Room Host can change bot difficulty.")
	if room == null:
		return
	if set_single_bot_difficulty_in_bound_room(host, bot_id, diff):
		var bname: String = str(host.players.get(bot_id, {}).get("name", "BOT"))
		host._room_feed_event("%s difficulty: %s" % [bname, host.BotAI.diff_label(diff)], "7fd4ff")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_powerup_freq(host: Node, freq: String) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	if not host.ServerHardening.is_valid_string_arg(freq, host.ServerHardening.MAX_RULE_ARG_LEN):
		host.ServerHardening.record_invalid_arg(host, sender_id)
		return
	var room: RoomState = _host_room_check(host, sender_id, "Only the Room Host can change powerup frequency.")
	if room == null:
		return
	if not host.players.has(sender_id):
		host._unbind_room(room)
		return
	var valid_freq: String = host.BubbleSystem.sanitize_freq(freq)
	if valid_freq == host.powerup_freq:
		host._unbind_room(room)
		return
	host.powerup_freq = valid_freq
	host._reset_bubbles()
	if host.finished_match:
		host.rematch_countdown = host.AUTO_REMATCH_SECONDS
	var pname: String = str(host.players[sender_id].get("name", "Player"))
	host._room_feed_event("%s set Powerups: %s" % [pname, host.BubbleSystem.freq_label(host.powerup_freq)], "ffd859")
	host._send_lifecycle()
	host._unbind_room(room)


static func set_game_mode(host: Node, mode_name: String) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	if not host.ServerHardening.is_valid_string_arg(mode_name, host.ServerHardening.MAX_MODE_ARG_LEN):
		host.ServerHardening.record_invalid_arg(host, sender_id)
		return
	var room: RoomState = _host_room_check(host, sender_id, "Only the Room Host can change game mode.")
	if room == null:
		return
	if not host.players.has(sender_id) or not host.ModeSystem.MODES.has(mode_name):
		host._unbind_room(room)
		return
	if mode_name == host.game_mode:
		host._unbind_room(room)
		return
	host.game_mode = mode_name
	host.score_target = -1
	if host.game_mode == "forge":
		host.team_count = 0
		for pid in host.players.keys():
			host.UpgradeSystem.init_player(host.players[pid], true)
			if int(pid) < 0:
				host.UpgradeSystem.bot_spend_points(host, int(pid))
	elif host.ModeSystem.is_team_mode(host.game_mode) and host.team_count < 2:
		host.team_count = 2
	host.ModeSystem.rebalance_teams(host)
	host.team_scores = {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
	host.capture_owner = 0
	var pname: String = str(host.players[sender_id].get("name", "Player"))
	host._room_feed_event("%s switched mode to %s" % [pname, host.ModeSystem.mode_label(host.game_mode)], "ffcf70")
	if host.active_match and not host.in_lobby:
		host._start_round()
	else:
		if host.finished_match:
			host.rematch_countdown = host.AUTO_REMATCH_SECONDS
		host._send_lifecycle()
	host._unbind_room(room)


static func open_lobby(host: Node) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id, "Only the Room Host can open the Lobby.")
	if room == null:
		return
	if not host.players.has(sender_id):
		host._unbind_room(room)
		return
	host.in_lobby = true
	host.active_match = false
	host.finished_match = false
	host.rematch_votes.clear()
	host.rematch_countdown = 0.0
	host.shells.clear()
	host.mines.clear()
	host.lobby_ready.clear()
	host.ModeSystem.rebalance_teams(host)
	var pname: String = str(host.players[sender_id].get("name", "Host"))
	host._room_feed_event("%s opened Match Lobby" % pname, "ffcf70")
	host._send_lifecycle()
	host._unbind_room(room)


static func toggle_lobby_ready(host: Node) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = host._get_peer_room(sender_id)
	if room == null:
		return
	host._bind_room(room)
	if not host.in_lobby or not host.players.has(sender_id):
		host._unbind_room(room)
		return
	if host.lobby_ready.has(sender_id):
		host.lobby_ready.erase(sender_id)
	else:
		host.lobby_ready[sender_id] = true
	var req_p: int = host.ModeSystem.min_players(host.game_mode)
	if host.players.size() >= req_p and host._all_humans_ready_lobby():
		host._start_round()
	else:
		if host._all_humans_ready_lobby() and host.players.size() < req_p:
			host._room_feed_event("%s needs %d+ players (%d in room). Click FILL BOTS or wait." % [
				host.ModeSystem.mode_label(host.game_mode), req_p, host.players.size()
			], "ffcf70")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_match_length(host: Node, ml: String) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var valid: String = host.ModeSystem.sanitize_match_length(ml)
	if valid != host.match_length:
		host.match_length = valid
		if host.match_length == "off" and host.score_target == 0:
			host.score_target = -1
		if host.win_rule == "time" and host.match_length == "off":
			host.win_rule = "both"
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Time Limit: %s" % [pname, host.ModeSystem.match_length_label(valid)], "ffd166")
		if host.finished_match:
			host.rematch_countdown = host.AUTO_REMATCH_SECONDS
		host._send_lifecycle()
	host._unbind_room(room)


static func set_score_target(host: Node, target_val: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var valid: int = -1 if target_val < 0 else clampi(target_val, 0, 200)
	if valid != host.score_target:
		host.score_target = valid
		if host.score_target == 0 and host.match_length == "off":
			host.match_length = "normal"
		if host.win_rule == "score" and host.score_target == 0:
			host.win_rule = "both"
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		var unit_s: String = host.ModeSystem.score_target_unit(host.game_mode)
		var lbl: String = "OFF" if valid == 0 else ("AUTO" if valid < 0 else ("%d%s" % [valid, unit_s]))
		host._room_feed_event("%s set Target: %s" % [pname, lbl], "ffd166")
		if host.finished_match:
			host.rematch_countdown = host.AUTO_REMATCH_SECONDS
		host._send_lifecycle()
	host._unbind_room(room)


static func set_win_rule(host: Node, wr: String) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var valid: String = host.ModeSystem.sanitize_win_rule(wr)
	if valid != host.win_rule:
		host.win_rule = valid
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Win Rule: %s" % [pname, host.ModeSystem.win_rule_label(valid)], "ffd166")
		if host.finished_match:
			host.rematch_countdown = host.AUTO_REMATCH_SECONDS
		host._send_lifecycle()
	host._unbind_room(room)


static func set_prep_ready(host: Node, ready: bool = true) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = host._get_peer_room(sender_id)
	if room == null:
		return
	host._bind_room(room)
	if host.active_match and host.prep_timer > 0.0 and host.players.has(sender_id):
		if ready:
			host.prep_ready[sender_id] = true
		else:
			host.prep_ready.erase(sender_id)
		var humans: Array = host._room_human_peers()
		var all_ready: bool = not humans.is_empty()
		for hid in humans:
			if not host.prep_ready.has(hid):
				all_ready = false
				break
		if all_ready:
			host.prep_timer = minf(host.prep_timer, 0.5)
		host._send_lifecycle()
	host._unbind_room(room)


static func set_class_rule(host: Node, cr: String) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var valid: String = host.ModeSystem.sanitize_class_rule(cr)
	if valid != host.class_rule:
		host.class_rule = valid
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Class Rule: %s" % [pname, host.ModeSystem.class_rule_label(valid)], "ffd166")
		if host.finished_match:
			host.rematch_countdown = host.AUTO_REMATCH_SECONDS
		host._send_lifecycle()
	host._unbind_room(room)


static func set_friendly_fire(host: Node, ff: bool) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	if host.friendly_fire != ff:
		host.friendly_fire = ff
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Friendly Fire: %s" % [pname, "ON" if ff else "OFF"], "ffd166")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_sudden_death(host: Node, sd: bool) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	if host.sudden_death_enabled != sd:
		host.sudden_death_enabled = sd
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Sudden Death: %s" % [pname, "ON" if sd else "OFF"], "ffd166")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_time_of_day(host: Node, tod_idx: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var valid: int = clampi(tod_idx, 0, host.ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)
	if host.room_time_of_day != valid:
		host.room_time_of_day = valid
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Time of Day: %s" % [pname, host.ArenaVisuals.TIME_OF_DAY_NAMES[valid]], "ffd166")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_minimap_enabled(host: Node, enabled: bool) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	if host.minimap_enabled != enabled:
		host.minimap_enabled = enabled
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Minimap: %s" % [pname, "ON" if enabled else "OFF"], "ffd166")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_arena_layout(host: Node, layout_idx: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var next_lay: int = clampi(layout_idx, 0, host.CoverSystem.LAYOUT_NAMES.size() - 1)
	if host.arena_layout != next_lay:
		host.arena_layout = next_lay
		host.BarrelSystem.reset_barrels(host)
		host.CoverSystem.reset_covers(host)
		host.RepairPadSystem.reset_pads(host)
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Arena Layout: %s" % [pname, host.CoverSystem.layout_name(host.arena_layout)], "ffd166")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_repair_pads_enabled(host: Node, enabled: bool) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	if host.repair_pads_enabled != enabled:
		host.repair_pads_enabled = enabled
		host.RepairPadSystem.reset_pads(host)
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Repair Pads: %s" % [pname, "ON" if enabled else "OFF"], "6effb0")
		host._send_lifecycle()
	host._unbind_room(room)


static func apply_lobby_preset_to_bound_room(host: Node, preset_id: String) -> Dictionary:
	var cfg: Dictionary = host.ModeSystem.lobby_preset_config(preset_id)
	if cfg.is_empty():
		return {}
	host.match_length = host.ModeSystem.sanitize_match_length(str(cfg["match_length"]))
	host.win_rule = host.ModeSystem.sanitize_win_rule(str(cfg["win_rule"]))
	host.score_target = int(cfg["score_target"])
	host.powerup_freq = host.BubbleSystem.sanitize_freq(str(cfg["powerup_freq"]))
	host.minimap_enabled = bool(cfg["minimap_enabled"])
	host.friendly_fire = bool(cfg["friendly_fire"])
	host.repair_pads_enabled = bool(cfg["repair_pads_enabled"])
	host.arena_layout = clampi(int(cfg["arena_layout"]), 0, host.CoverSystem.LAYOUT_NAMES.size() - 1)
	host.sudden_death_enabled = bool(cfg["sudden_death_enabled"])
	host._reset_bubbles()
	host.BarrelSystem.reset_barrels(host)
	host.CoverSystem.reset_covers(host)
	host.RepairPadSystem.reset_pads(host)
	if host.finished_match:
		host.rematch_countdown = host.AUTO_REMATCH_SECONDS
	return cfg


static func apply_lobby_preset(host: Node, preset_id: String) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	if not host.ServerHardening.check_rate_limit(host, sender_id, "preset"):
		return
	if not host.ServerHardening.is_valid_string_arg(preset_id, host.ServerHardening.MAX_PRESET_ARG_LEN):
		host.ServerHardening.record_invalid_arg(host, sender_id)
		return
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var cfg: Dictionary = apply_lobby_preset_to_bound_room(host, preset_id)
	if not cfg.is_empty():
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s applied preset: %s" % [pname, str(cfg["label"])], str(cfg.get("color", "ffd859")))
		host._send_lifecycle()
	host._unbind_room(room)


static func fill_bots_for_mode(host: Node) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var humans: int = host.BotAI.human_count(host)
	var needed_total: int = host.ModeSystem.min_players(host.game_mode)
	if host.ModeSystem.is_team_mode(host.game_mode) and needed_total % 2 == 1:
		needed_total += 1
	var target_bots: int = clampi(needed_total - humans, 0, mini(host.BotAI.MAX_BOTS, host.MAX_CLIENTS - humans))
	if host.ModeSystem.is_team_mode(host.game_mode) and (humans + target_bots) % 2 == 1 and target_bots < host.BotAI.MAX_BOTS and (humans + target_bots) < host.MAX_CLIENTS:
		target_bots += 1
	host.bot_target_count = maxi(host.bot_target_count, target_bots)
	host.BotAI.sync_bots(host)
	host.ModeSystem.rebalance_teams(host)
	host._room_feed_event("Filled room with %d bots for %s!" % [host.BotAI.bot_count(host), host.ModeSystem.mode_label(host.game_mode)], "74f2ce")
	host._send_lifecycle()
	host._unbind_room(room)


static func swap_team(host: Node) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = host._get_peer_room(sender_id)
	if room == null:
		return
	host._bind_room(room)
	if not host.ModeSystem.is_team_active(host.game_mode, host.team_count) or not host.players.has(sender_id):
		host._unbind_room(room)
		return
	var cur: int = int(host.players[sender_id].get("team", 1))
	var tc: int = host.ModeSystem.effective_team_count(host.game_mode, host.team_count)
	host.players[sender_id]["team"] = (cur % maxi(2, tc)) + 1
	host._send_lifecycle()
	host._unbind_room(room)


static func set_team_count(host: Node, count: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	var next_tc: int = (0 if count < 2 else clampi(count, 2, host.ModeSystem.MAX_TEAMS)) if host.game_mode == "forge" else clampi(count, 2, host.ModeSystem.MAX_TEAMS)
	if host.team_count != next_tc:
		host.team_count = next_tc
		host.ModeSystem.rebalance_teams(host)
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		var lbl_tc: String = "FFA" if host.team_count < 2 else str(host.team_count)
		host._room_feed_event("%s set Teams: %s" % [pname, lbl_tc], "74f2ce")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_team_color(host: Node, team_id: int, sector_idx: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	if team_id < 1 or team_id > host.ModeSystem.MAX_TEAMS:
		host._unbind_room(room)
		return
	while host.team_colors.size() < host.ModeSystem.MAX_TEAMS:
		host.team_colors.append(host.ModeSystem.DEFAULT_TEAM_COLORS[host.team_colors.size()])
	var next_sec: int = clampi(sector_idx, 0, host.ModeSystem.TEAM_SECTOR_NAMES.size() - 1)
	var old_sec: int = int(host.team_colors[team_id - 1])
	if old_sec != next_sec:
		for oi in range(host.team_colors.size()):
			if oi != team_id - 1 and int(host.team_colors[oi]) == next_sec:
				host.team_colors[oi] = old_sec
				break
		host.team_colors[team_id - 1] = next_sec
		var pname: String = str(host.players.get(sender_id, {}).get("name", "Host"))
		host._room_feed_event("%s set Team %d -> %s zgrade" % [pname, team_id, host.ModeSystem.TEAM_SECTOR_NAMES[next_sec]], "ffd166")
		host._send_lifecycle()
	host._unbind_room(room)


static func set_player_team_in_bound_room(host: Node, sender_id: int, target_id: int, team_id: int) -> bool:
	if not host.ModeSystem.is_team_active(host.game_mode, host.team_count) or not host.players.has(target_id):
		return false
	var is_host_req: bool = (host.active_room_host_id == 0 or sender_id == host.active_room_host_id)
	if target_id != sender_id and not is_host_req:
		return false
	var can_multi_team: bool = host.game_mode == "tdm" or host.game_mode == "capture" or host.game_mode == "forge"
	var max_tm: int = host.ModeSystem.MAX_TEAMS if can_multi_team else maxi(2, host.ModeSystem.effective_team_count(host.game_mode, host.team_count))
	var clamped_tm: int = clampi(team_id, 1, max_tm)
	var changed: bool = false
	if can_multi_team and clamped_tm > host.team_count:
		host.team_count = clamped_tm
		changed = true
	if int(host.players[target_id].get("team", 1)) != clamped_tm:
		host.players[target_id]["team"] = clamped_tm
		changed = true
	return changed


static func set_player_team(host: Node, target_id: int, team_id: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = host._get_peer_room(sender_id)
	if room == null:
		return
	host._bind_room(room)
	if set_player_team_in_bound_room(host, sender_id, target_id, team_id):
		host._send_lifecycle()
	host._unbind_room(room)


static func kick_bot_in_bound_room(host: Node, sender_id: int, target_id: int) -> Dictionary:
	if target_id >= 0 or target_id == sender_id or not host.players.has(target_id):
		return {"ok": false}
	var is_host_req: bool = (host.active_room_host_id == 0 or sender_id == host.active_room_host_id)
	if not is_host_req:
		return {"ok": false}
	var kicked_name: String = str(host.players[target_id].get("name", "BOT"))
	host.BotAI.remove_bot(host, target_id)
	host.bot_target_count = maxi(0, host.BotAI.bot_count(host))
	if host.players.size() < 2 and host.disconnected_seats.is_empty() and (host.active_match or host.finished_match):
		host.active_match = false
		host.finished_match = false
		host.winner_id = 0
		host.time_left = host.ROUND_LENGTH
		host.rematch_votes.clear()
	return {"ok": true, "name": kicked_name}


static func kick_player(host: Node, target_id: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = _host_room_check(host, sender_id)
	if room == null:
		return
	if target_id == 0 or target_id == sender_id or not host.players.has(target_id):
		host._unbind_room(room)
		return
	if target_id < 0:
		var bot_res: Dictionary = kick_bot_in_bound_room(host, sender_id, target_id)
		if bool(bot_res.get("ok", false)):
			host._room_feed_event("Host removed %s from the room." % str(bot_res.get("name", "BOT")), "ff8a8a")
			host._send_lifecycle()
		host._unbind_room(room)
		return
	var kicked_name: String = str(host.players[target_id].get("name", "Player"))
	if host._is_connected_enet_peer(target_id):
		host.room_join_error.rpc_id(target_id, "Removed from room by host.")
	host._unbind_room(room)
	host._remove_peer_from_room(target_id)
	var room_after: RoomState = host._get_peer_room(sender_id)
	if room_after != null:
		host._bind_room(room_after)
		host._room_feed_event("Host removed %s from the room." % kicked_name, "ff8a8a")
		host._send_lifecycle()
		host._unbind_room(room_after)


static func request_upgrade(host: Node, stat_idx: int) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = host._get_peer_room(sender_id)
	if room == null:
		return
	host._bind_room(room)
	if host.players.has(sender_id):
		host.ServerHardening.mark_active(host.players[sender_id])
	if host.UpgradeSystem.spend_point(host, sender_id, stat_idx):
		host._send_lifecycle()
	host._unbind_room(room)


static func request_reset_upgrades(host: Node) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = host._get_peer_room(sender_id)
	if room == null:
		return
	host._bind_room(room)
	if host.players.has(sender_id):
		host.ServerHardening.mark_active(host.players[sender_id])
	if host.UpgradeSystem.reset_build(host, sender_id):
		host._send_lifecycle()
	host._unbind_room(room)


static func request_practice_up(host: Node) -> void:
	if not host.is_dedicated or not host.multiplayer.is_server():
		return
	var sender_id: int = host.multiplayer.get_remote_sender_id()
	var room: RoomState = host._get_peer_room(sender_id)
	if room == null:
		return
	host._bind_room(room)
	if host.UpgradeSystem.grant_practice_points(host, sender_id, 5):
		host._send_lifecycle()
	host._unbind_room(room)


# -------------------- CLIENT LOBBY & FORGE UI HANDLERS --------------------

static func current_lobby_target_spec(host: Node) -> Dictionary:
	var cur_mode: String = str(host.current_result.get("mode", "ffa"))
	var raw_tc: int = int(host.current_result.get("tc", 0 if cur_mode == "forge" else 2))
	var is_tm: bool = host.ModeSystem.is_team_active(cur_mode, raw_tc)
	return host.ModeSystem.score_target_slider_spec(cur_mode, raw_tc if is_tm else 0)


static func current_lobby_target_val(host: Node) -> int:
	var cur_mode: String = str(host.current_result.get("mode", "ffa"))
	var ml_cur: String = str(host.current_result.get("mlen", "normal"))
	var stgt_cur: int = int(host.current_result.get("stgt", -1))
	var wr_cur: String = str(host.current_result.get("wrule", "both"))
	var raw_tc: int = int(host.current_result.get("tc", 0 if cur_mode == "forge" else 2))
	var is_tm: bool = host.ModeSystem.is_team_active(cur_mode, raw_tc)
	if stgt_cur == 0 or not host.ModeSystem.is_score_target_active(stgt_cur, wr_cur):
		return 0
	return int(round(host.ModeSystem.effective_score_target(cur_mode, ml_cur, raw_tc if is_tm else 0, stgt_cur)))


static func step_lobby_score_target(host: Node, delta_steps: int) -> void:
	var spec: Dictionary = current_lobby_target_spec(host)
	var min_v: int = int(spec["min"])
	var max_v: int = int(spec["max"])
	var step_v: int = int(spec["step"])
	var cur_v: int = current_lobby_target_val(host)
	var next_v: int = cur_v
	if delta_steps > 0:
		next_v = min_v if cur_v == 0 else mini(max_v, cur_v + step_v * delta_steps)
	elif delta_steps < 0:
		next_v = 0 if cur_v <= min_v else maxi(min_v, cur_v + step_v * delta_steps)
	host._set_lobby_score_target(next_v)


static func on_lobby_target_slider_changed(host: Node, v: float) -> void:
	var spec: Dictionary = current_lobby_target_spec(host)
	var min_v: int = int(spec["min"])
	var max_v: int = int(spec["max"])
	var raw: int = int(round(v))
	var val: int = 0 if raw <= 0 else clampi(raw, min_v, max_v)
	var cur_mode: String = str(host.current_result.get("mode", "ffa"))
	var unit_s: String = host.ModeSystem.score_target_unit(cur_mode)
	if is_instance_valid(host.lobby_target_val_lbl):
		host.lobby_target_val_lbl.text = "OFF" if val == 0 else ("%d %s" % [val, unit_s])


static func on_lobby_target_slider_drag_ended(host: Node) -> void:
	host.lobby_target_dragging = false
	if is_instance_valid(host.lobby_target_slider):
		var spec: Dictionary = current_lobby_target_spec(host)
		var min_v: int = int(spec["min"])
		var max_v: int = int(spec["max"])
		var raw: int = int(round(host.lobby_target_slider.value))
		var val: int = 0 if raw <= 0 else clampi(raw, min_v, max_v)
		host._set_lobby_score_target(val)


static func set_lobby_tab(host: Node, tab_idx: int) -> void:
	host.lobby_tab_idx = clampi(tab_idx, 0, maxi(0, host.lobby_tab_pages.size() - 1))
	for i in range(host.lobby_tab_pages.size()):
		if is_instance_valid(host.lobby_tab_pages[i]):
			host.lobby_tab_pages[i].visible = (i == host.lobby_tab_idx)
	for i in range(host.lobby_tab_btns.size()):
		var tb: Button = host.lobby_tab_btns[i]
		if is_instance_valid(tb):
			var active_t: bool = (i == host.lobby_tab_idx)
			tb.modulate = Color(1.0, 1.0, 1.0, 1.0) if active_t else Color(0.75, 0.84, 0.92, 0.85)
			host.HudBuilder._apply_slice_btn_styles(tb, "chip_selected" if active_t else "chip_default", "chip_selected_hover" if active_t else "chip_hover", 12.0, 8.0, 4.0)
	host._play_sound("ui_click", 0.02)


static func cycle_team_count(host: Node) -> void:
	var cur_mode: String = str(host.current_result.get("mode", "ffa"))
	var next_tc: int = 2
	if cur_mode == "forge":
		var cur_f: int = int(host.current_result.get("tc", 0))
		if cur_f < 2:
			next_tc = 2
		elif cur_f >= host.ModeSystem.MAX_TEAMS:
			next_tc = 0
		else:
			next_tc = cur_f + 1
	else:
		var cur: int = clampi(int(host.current_result.get("tc", 2)), 2, host.ModeSystem.MAX_TEAMS)
		next_tc = 2 if cur >= host.ModeSystem.MAX_TEAMS else (cur + 1)
	if host.connected:
		host.set_team_count.rpc_id(1, next_tc)
	host._play_sound("ui_click", 0.02)
