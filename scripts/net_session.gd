extends RefCounted
## Client/Server session lifecycle, ENet connect/disconnect, 90s reconnect grace seats,
## cold-start rejoin, and room-browser connection actions. Extracted from main.gd.

const RoomState = preload("res://scripts/room_state.gd")


static func admit_peer_to_room(host: Node, id: int, room: RoomState, req_name: String = "", req_color: int = -1, req_class: int = 0) -> bool:
	if host.peer_room.has(id):
		remove_peer_from_room(host, id)
	host._bind_room(room)
	var slot: int = host._available_slot()
	if slot == -1:
		for oid in host.players.keys():
			if int(oid) < 0:
				host.BotAI._remove_bot(host, int(oid))
				slot = host._available_slot()
				break
	if slot == -1:
		host._unbind_room(room)
		return false
	var cidx: int = host.TankClasses.clamp_class(req_class)
	var fresh: Dictionary = host._initial_player(slot, cidx)
	var clean_name: String = host._sanitize_name(req_name, slot)
	if not clean_name.is_empty():
		fresh["name"] = clean_name
	if req_color >= 0 and req_color < host.COLORS.size():
		fresh["color_idx"] = req_color
	fresh["rank"] = host.ProgressionSystem.clamp_rank(int(host.peer_ranks.get(id, 0)))
	fresh["skin"] = host.ProgressionSystem.clamp_skin(int(host.peer_skins.get(id, 0)))
	if host.ModeSystem.is_team_active(host.game_mode, host.team_count):
		fresh["team"] = host.ModeSystem.assign_team(host, id)
	if host.UpgradeSystem.is_forge(host):
		host.UpgradeSystem.init_player(fresh, true)
	if not host._place_player_at_free_spawn(fresh, id):
		host._unbind_room(room)
		return false
	var tok: String = str(host.peer_session_tokens.get(id, ""))
	if not tok.is_empty():
		fresh["token"] = tok
		host.disconnected_seats.erase(tok)
	host.players[id] = fresh
	host.peer_room[id] = room.code
	if host.active_room_host_id == 0:
		host.active_room_host_id = id
	host.rematch_votes.clear()
	print("JOIN peer=%d room=%s slot=%d clients=%d" % [id, room.code, slot, host.players.size()])
	if host._is_connected_enet_peer(id):
		host.room_joined.rpc_id(id, room.code, host.active_room_private, host.active_room_host_id)
	if not host.BotAI.sync_bots(host):
		if host.players.size() >= 2 and not host.active_match and not host.finished_match and not host.in_lobby:
			host._start_round(true)
		else:
			host._send_lifecycle()
	host._unbind_room(room)
	return true


static func sanitize_session_token(raw: String) -> String:
	var out: String = ""
	for i in range(raw.length()):
		var ch: String = raw.substr(i, 1)
		var c: int = ch.unicode_at(0)
		var is_alnum: bool = (c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c == 45 or c == 95
		if is_alnum:
			out += ch
			if out.length() >= 32:
				break
	return out


static func restore_disconnected_seat(host: Node, id: int, room: RoomState, raw_tok: String) -> bool:
	var tok: String = sanitize_session_token(raw_tok)
	if tok.is_empty() or room == null:
		return false
	if host.peer_room.has(id):
		remove_peer_from_room(host, id, false)
	host._bind_room(room)
	if not host.disconnected_seats.has(tok):
		host._unbind_room(room)
		return false
	var seat: Dictionary = host.disconnected_seats[tok]
	host.disconnected_seats.erase(tok)
	var saved_state: Dictionary = seat.get("state", {})
	var slot: int = host._available_slot()
	if slot == -1:
		for oid in host.players.keys():
			if int(oid) < 0:
				host.BotAI._remove_bot(host, int(oid))
				slot = host._available_slot()
				break
	if slot == -1:
		host._unbind_room(room)
		return false
	var cidx: int = host.TankClasses.clamp_class(int(saved_state.get("class_idx", 0)))
	var fresh: Dictionary = host._initial_player(slot, cidx)
	fresh["token"] = tok
	fresh["name"] = str(saved_state.get("name", fresh["name"]))
	fresh["color_idx"] = int(saved_state.get("color_idx", -1))
	fresh["rank"] = host.ProgressionSystem.clamp_rank(int(saved_state.get("rank", int(host.peer_ranks.get(id, 0)))))
	fresh["skin"] = host.ProgressionSystem.clamp_skin(int(saved_state.get("skin", int(host.peer_skins.get(id, 0)))))
	fresh["team"] = int(saved_state.get("team", 0))
	fresh["kills"] = int(saved_state.get("kills", 0))
	fresh["deaths"] = int(saved_state.get("deaths", 0))
	fresh["dmg_dealt"] = int(saved_state.get("dmg_dealt", 0))
	fresh["dmg_taken"] = int(saved_state.get("dmg_taken", 0))
	fresh["healed"] = int(saved_state.get("healed", 0))
	fresh["shots_fired"] = int(saved_state.get("shots_fired", 0))
	fresh["shots_hit"] = int(saved_state.get("shots_hit", 0))
	fresh["streak"] = int(saved_state.get("streak", 0))
	fresh["best_streak"] = int(saved_state.get("best_streak", 0))
	fresh["pending_class_idx"] = host.TankClasses.clamp_class(int(saved_state.get("pending_class_idx", cidx)))
	if saved_state.has("mode_pts"):
		fresh["mode_pts"] = float(saved_state.get("mode_pts", 0.0))
	if saved_state.has("evo_step"):
		fresh["evo_step"] = int(saved_state.get("evo_step", 0))
	if host.UpgradeSystem.is_forge(host):
		host.UpgradeSystem.preserve_on_respawn(saved_state, fresh)
	else:
		fresh["hp"] = host.TankClasses.max_hp(cidx)
	fresh["shield"] = host.SPAWN_PROTECTION
	fresh["respawn"] = 0.0
	if not host._place_player_at_free_spawn(fresh, id):
		host._unbind_room(room)
		return false
	host.players[id] = fresh
	host.peer_room[id] = room.code
	host.peer_session_tokens[id] = tok
	if host.active_room_host_id == 0 or (bool(seat.get("was_host", false)) and not host.players.has(host.active_room_host_id)):
		host.active_room_host_id = id
	print("RECONNECT peer=%d room=%s slot=%d name=%s kills=%d" % [id, room.code, slot, str(fresh["name"]), int(fresh["kills"])])
	if host._is_connected_enet_peer(id):
		host.room_joined.rpc_id(id, room.code, host.active_room_private, host.active_room_host_id)
	host._room_feed_event("%s reconnected!" % str(fresh["name"]), "6ef0a8")
	if not host.BotAI.sync_bots(host):
		host._send_lifecycle()
	host._unbind_room(room)
	return true


static func expire_disconnected_seats(host: Node, room: RoomState, delta: float) -> bool:
	if host.disconnected_seats.is_empty():
		return false
	var expired_keys: Array[String] = []
	for k in host.disconnected_seats.keys():
		var seat: Dictionary = host.disconnected_seats[k]
		var next_ttl: float = float(seat.get("ttl", 0.0)) - delta
		if next_ttl <= 0.0:
			expired_keys.append(str(k))
		else:
			seat["ttl"] = next_ttl
	for ek in expired_keys:
		var es: Dictionary = host.disconnected_seats[ek]
		var ename: String = str(es.get("state", {}).get("name", "Player"))
		host.disconnected_seats.erase(ek)
		if host.BotAI.human_count(host) > 0:
			host._room_feed_event("%s reconnect window expired" % ename, "9cb8c9")
	if not expired_keys.is_empty():
		if host.BotAI.human_count(host) == 0 and host.disconnected_seats.is_empty():
			host.BotAI.clear_bots(host)
			host.in_lobby = false
			host.lobby_ready.clear()
			var closed_code: String = room.code
			host._unbind_room(room)
			host.rooms.erase(closed_code)
			print("ROOM_CLOSED code=%s remaining=%d reason=grace_expired" % [closed_code, host.rooms.size()])
			return true
		if host.players.size() < 2 and host.disconnected_seats.is_empty():
			host.active_match = false
			host.finished_match = false
			host.winner_id = 0
			host.time_left = host.ROUND_LENGTH
			host.rematch_votes.clear()
			host._send_lifecycle()
	return false


static func remove_peer_from_room(host: Node, id: int, allow_grace: bool = false) -> void:
	var room: RoomState = host._get_peer_room(id)
	if room == null:
		return
	host.peer_room.erase(id)
	host._bind_room(room)
	var departing: Dictionary = host.players.get(id, {})
	var tok: String = sanitize_session_token(str(departing.get("token", host.peer_session_tokens.get(id, ""))))
	var saved_grace: bool = false
	if allow_grace and not tok.is_empty() and not departing.is_empty() and not host.finished_match:
		host.disconnected_seats[tok] = {
			"state": departing.duplicate(true),
			"was_host": (host.active_room_host_id == id),
			"ttl": host.RECONNECT_GRACE_SECONDS
		}
		saved_grace = true
	host.players.erase(id)
	host.rematch_votes.erase(id)
	host.lobby_ready.erase(id)
	for i in range(host.shells.size() - 1, -1, -1):
		if int(host.shells[i]["owner"]) == id:
			host.shells.remove_at(i)
	if host.BotAI.human_count(host) == 0:
		if host.disconnected_seats.is_empty():
			host.BotAI.clear_bots(host)
			host.in_lobby = false
			host.lobby_ready.clear()
			var closed_code: String = room.code
			host._unbind_room(room)
			host.rooms.erase(closed_code)
			print("ROOM_CLOSED code=%s remaining=%d" % [closed_code, host.rooms.size()])
			return
		host.active_room_host_id = 0
		print("LEFT peer=%d room=%s clients=%d grace_seats=%d" % [id, room.code, host.players.size(), host.disconnected_seats.size()])
		host._unbind_room(room)
		return
	if saved_grace:
		var dname: String = str(departing.get("name", "Player"))
		host._room_feed_event("%s disconnected (%ds to reconnect)" % [dname, int(host.RECONNECT_GRACE_SECONDS)], "ffd166")
	if host.active_room_host_id == id:
		var next_host: int = 0
		for pid in host.players.keys():
			if int(pid) > 0 and (next_host == 0 or int(pid) < next_host):
				next_host = int(pid)
		host.active_room_host_id = next_host
		if host.players.has(next_host):
			host._room_feed_event("%s is now the Room Host" % str(host.players[next_host].get("name", "Player")), "ffd166")
	if host.players.size() < 2 and host.disconnected_seats.is_empty():
		host.active_match = false
		host.finished_match = false
		host.winner_id = 0
		host.time_left = host.ROUND_LENGTH
		host.rematch_votes.clear()
	elif host.finished_match and host._all_humans_voted_rematch():
		host._start_round()
	elif host.in_lobby and host._all_humans_ready_lobby():
		host._start_round()
	print("LEFT peer=%d room=%s clients=%d" % [id, room.code, host.players.size()])
	host._send_lifecycle()
	host._unbind_room(room)


static func on_connected_to_server(host: Node) -> void:
	host.connected = true
	host.peak_frame_ms = 0.0
	host.peak_snapshot_gap_ms = 0
	host.net_snap_interval_ms = 67.0
	host.net_jitter_ms = 0.0
	host.peak_snapshot_work_us = 0
	if is_instance_valid(host.name_field):
		host.player_name = host._sanitize_name(host.name_field.text, -1)
		host.name_field.text = host.player_name
		host._save_settings()
	var my_rank: int = host._local_rank_idx()
	var my_skin: int = host._local_effective_skin_idx()
	host.hello_client.rpc_id(1, host.PROTOCOL_VERSION, my_rank, my_skin)
	if not host.session_token.is_empty():
		host.register_session_token.rpc_id(1, host.session_token)
	if host.pending_room_action == "list_rooms":
		if is_instance_valid(host.rooms_panel):
			host.rooms_panel.visible = true
		host.request_room_list.rpc_id(1)
	elif host.pending_room_action == "reconnect":
		host.request_reconnect.rpc_id(1, host.pending_room_code, host.session_token, host.player_name, host.preferred_color_idx, host.preferred_class_idx)
	elif host.pending_room_action == "tutorial":
		host.request_create_room.rpc_id(1, true, "ffa", 1, host.player_name, host.preferred_color_idx, host.TankClasses.CLASS_SCOUT, "off", my_rank, my_skin)
	elif host.pending_room_action == "create_private":
		host.request_create_room.rpc_id(1, true, host.preferred_mode, host.preferred_bots, host.player_name, host.preferred_color_idx, host.preferred_class_idx, host.preferred_powerup_freq, my_rank, my_skin)
	elif host.pending_room_action == "create_public":
		host.request_create_room.rpc_id(1, false, host.preferred_mode, host.preferred_bots, host.player_name, host.preferred_color_idx, host.preferred_class_idx, host.preferred_powerup_freq, my_rank, my_skin)
	elif host.pending_room_action == "join_code":
		host.request_join_room.rpc_id(1, host.pending_room_code, host.player_name, host.preferred_color_idx, host.preferred_class_idx, my_rank, my_skin)
	else:
		host.request_quick_play.rpc_id(1, host.preferred_mode, host.preferred_bots, host.player_name, host.preferred_color_idx, host.preferred_class_idx, host.preferred_powerup_freq, my_rank, my_skin, active_avoid_room_code(host))
	print("CLIENT_CONNECTED peer=%d action=%s" % [host.multiplayer.get_unique_id(), host.pending_room_action])
	host._device_log("NET", "connected peer=%d action=%s" % [host.multiplayer.get_unique_id(), host.pending_room_action])


static func on_connection_failed(host: Node) -> void:
	host._device_log("NET", "connection_failed reconnecting=%s attempt=%d" % [str(host.reconnecting), host.reconnect_attempts])
	if host.reconnecting:
		host.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		host.connected = false
		host.reconnect_timer = 2.0
		return
	if host.tutorial_active:
		host.TutorialController.stop_tutorial(host, false)
	reset_connection(host, "Connection failed. Check the IP and UDP 2456.")


static func on_server_disconnected(host: Node) -> void:
	host._device_log("NET", "server_disconnected in_room=%s room=%s intentional=%s" % [str(host.in_room), host.current_room_code, str(host.intentional_disconnect)])
	if not host.pending_kick_reason.is_empty():
		var kick_msg: String = host.pending_kick_reason
		host.pending_kick_reason = ""
		clear_active_session(host)
		reset_connection(host, kick_msg)
		return
	if host.tutorial_active:
		host.TutorialController.stop_tutorial(host, false)
		reset_connection(host, "Disconnected from tutorial.")
		return
	if not host.is_dedicated and host.in_room and not host.current_room_code.is_empty() and not host.intentional_disconnect and DisplayServer.get_name() != "headless":
		var lost_code: String = host.current_room_code
		reset_connection(host, "Connection lost. Reconnecting...")
		begin_auto_reconnect(host, lost_code, false)
		return
	if host.reconnecting:
		host.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
		host.connected = false
		host.reconnect_timer = 2.0
		return
	reset_connection(host, "Server disconnected. Reconnect to play.")


static func ensure_session_token(host: Node) -> void:
	if host.is_dedicated or DisplayServer.get_name() == "headless":
		return
	host.session_token = sanitize_session_token(host.session_token)
	if host.session_token.length() < 8:
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		host.session_token = "%08x%08x" % [rng.randi(), rng.randi()]
		host._save_settings()


static func save_active_session(host: Node, code: String, path_override: String = "") -> void:
	if host.is_dedicated or (DisplayServer.get_name() == "headless" and path_override.is_empty()):
		return
	var clean_code: String = host._sanitize_room_code(code)
	if clean_code.length() != 4 or host.session_token.is_empty():
		return
	var cfg := ConfigFile.new()
	cfg.set_value("session", "room_code", clean_code)
	cfg.set_value("session", "token", host.session_token)
	cfg.set_value("session", "server", host.server_field.text.strip_edges() if is_instance_valid(host.server_field) else resolve_server_address(host))
	cfg.set_value("session", "saved_unix", int(Time.get_unix_time_from_system()))
	cfg.save(host.SESSION_PATH if path_override.is_empty() else path_override)


static func clear_active_session(host: Node, path_override: String = "") -> void:
	if host.is_dedicated or (DisplayServer.get_name() == "headless" and path_override.is_empty()):
		return
	var target: String = host.SESSION_PATH if path_override.is_empty() else path_override
	var abs_p: String = ProjectSettings.globalize_path(target)
	if FileAccess.file_exists(target):
		DirAccess.remove_absolute(abs_p)


static func load_recent_session(host: Node, path_override: String = "") -> Dictionary:
	if host.is_dedicated or (DisplayServer.get_name() == "headless" and path_override.is_empty()):
		return {}
	var target: String = host.SESSION_PATH if path_override.is_empty() else path_override
	var cfg := ConfigFile.new()
	if cfg.load(target) != OK:
		return {}
	var code: String = host._sanitize_room_code(str(cfg.get_value("session", "room_code", "")))
	var tok: String = sanitize_session_token(str(cfg.get_value("session", "token", "")))
	var saved_u: int = int(cfg.get_value("session", "saved_unix", 0))
	var now_u: int = int(Time.get_unix_time_from_system())
	if code.length() != 4 or tok.is_empty() or saved_u <= 0 or (now_u - saved_u) > int(host.RECONNECT_GRACE_SECONDS):
		clear_active_session(host, path_override)
		return {}
	return {
		"room_code": code,
		"token": tok,
		"server": str(cfg.get_value("session", "server", "")),
		"age_s": maxi(0, now_u - saved_u)
	}


static func try_cold_start_reconnect(host: Node) -> void:
	if host.is_dedicated or host.connected or host.in_room or host.reconnecting:
		return
	var sess: Dictionary = load_recent_session(host)
	if sess.is_empty():
		return
	host.session_token = str(sess["token"])
	var saved_srv: String = str(sess.get("server", "")).strip_edges()
	if not saved_srv.is_empty() and is_instance_valid(host.server_field):
		host.server_field.text = saved_srv
	var code: String = str(sess["room_code"])
	var rem_s: int = maxi(1, int(host.RECONNECT_GRACE_SECONDS) - int(sess.get("age_s", 0)))
	host.reconnect_prompt_room_code = code
	if is_instance_valid(host.reconnect_prompt_label):
		host.reconnect_prompt_label.text = "You were recently in Room #%s (%ds left).\nDo you want to reconnect?" % [code, rem_s]
	if is_instance_valid(host.reconnect_prompt_overlay):
		host.reconnect_prompt_overlay.visible = true
		var p: Node = host.reconnect_prompt_overlay.get_parent()
		if p != null:
			p.move_child(host.reconnect_prompt_overlay, p.get_child_count() - 1)
	host._device_log("NET", "reconnect_prompt room=%s rem=%ds" % [code, rem_s])


static func accept_reconnect_prompt(host: Node) -> void:
	var code: String = host.reconnect_prompt_room_code
	host.reconnect_prompt_room_code = ""
	if is_instance_valid(host.reconnect_prompt_overlay):
		host.reconnect_prompt_overlay.visible = false
	host._play_sound("ui_click", 0.04)
	if not code.is_empty():
		begin_auto_reconnect(host, code, true)


static func dismiss_reconnect_prompt(host: Node) -> void:
	host.reconnect_prompt_room_code = ""
	if is_instance_valid(host.reconnect_prompt_overlay):
		host.reconnect_prompt_overlay.visible = false
	clear_active_session(host)
	host._play_sound("ui_click", -0.04)


static func begin_auto_reconnect(host: Node, code: String, is_cold_start: bool) -> void:
	var clean_code: String = host._sanitize_room_code(code)
	if clean_code.length() != 4:
		return
	host.reconnect_prompt_room_code = ""
	if is_instance_valid(host.reconnect_prompt_overlay):
		host.reconnect_prompt_overlay.visible = false
	host.reconnecting = true
	host.reconnect_room_code = clean_code
	host.reconnect_cold_start = is_cold_start
	host.reconnect_attempts = 0
	host.reconnect_timer = 0.25
	host.reconnect_deadline_ms = Time.get_ticks_msec() + int(host.RECONNECT_GRACE_SECONDS * 1000.0)
	if is_instance_valid(host.reconnect_overlay):
		host.reconnect_overlay.visible = true
	if is_instance_valid(host.reconnect_status_label):
		host.reconnect_status_label.text = "Returning to Room #%s..." % clean_code
	host._device_log("NET", "reconnect_start room=%s cold=%s" % [clean_code, str(is_cold_start)])


static func cancel_auto_reconnect(host: Node) -> void:
	host.reconnecting = false
	host.reconnect_cold_start = false
	host.reconnect_room_code = ""
	host.reconnect_prompt_room_code = ""
	clear_active_session(host)
	if is_instance_valid(host.reconnect_overlay):
		host.reconnect_overlay.visible = false
	if is_instance_valid(host.reconnect_prompt_overlay):
		host.reconnect_prompt_overlay.visible = false
	host._play_sound("ui_click", -0.04)
	reset_connection(host, "Returned to Main Menu.")


static func resolve_server_address(host: Node) -> String:
	var env_host: String = OS.get_environment("LBTANKS_SERVER").strip_edges()
	if not env_host.is_empty():
		return env_host
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--server-host="):
			var cli_host: String = arg.trim_prefix("--server-host=").strip_edges()
			if not cli_host.is_empty():
				return cli_host
	var cfg := ConfigFile.new()
	if cfg.load(host.ENV_CONFIG_PATH) == OK:
		var cfg_host: String = str(cfg.get_value("server", "host", host.DEFAULT_SERVER)).strip_edges()
		if not cfg_host.is_empty():
			return cfg_host
	return host.DEFAULT_SERVER


static func resolve_server_port(host: Node) -> int:
	var env_port: String = OS.get_environment("LBTANKS_PORT").strip_edges()
	if env_port.is_valid_int():
		return clampi(int(env_port), 1, 65535)
	var cfg := ConfigFile.new()
	if cfg.load(host.ENV_CONFIG_PATH) == OK:
		return clampi(int(cfg.get_value("server", "port", host.PORT)), 1, 65535)
	return host.PORT


static func active_avoid_room_code(host: Node) -> String:
	if host.last_left_room_code.is_empty():
		return ""
	if Time.get_ticks_msec() >= host.last_left_room_until_ms:
		host.last_left_room_code = ""
		host.last_left_room_until_ms = 0
		return ""
	return host.last_left_room_code


static func connect_or_disconnect(host: Node) -> void:
	if host.connected:
		host.intentional_disconnect = true
		clear_active_session(host)
		if host.in_room and not host.tutorial_active and not host.current_room_code.is_empty():
			host.last_left_room_code = host.current_room_code
			host.last_left_room_until_ms = Time.get_ticks_msec() + 60000
		if host.in_room and host.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
			host.request_leave_room.rpc_id(1)
			var enet_p: ENetMultiplayerPeer = host.multiplayer.multiplayer_peer as ENetMultiplayerPeer
			if enet_p.host != null:
				enet_p.host.flush()
		reset_connection(host, "Disconnected")
		host.intentional_disconnect = false
		return
	host.pending_room_action = "quick_play"
	host.pending_room_code = ""
	start_client_connect(host)


static func start_client_connect(host: Node) -> void:
	host.reconnect_prompt_room_code = ""
	if is_instance_valid(host.reconnect_prompt_overlay):
		host.reconnect_prompt_overlay.visible = false
	if host.connected:
		var my_rank: int = host._local_rank_idx()
		var my_skin: int = host._local_effective_skin_idx()
		if host.pending_room_action == "list_rooms":
			host.request_room_list.rpc_id(1)
		elif host.pending_room_action == "tutorial":
			host.request_create_room.rpc_id(1, true, "ffa", 1, host.player_name, host.preferred_color_idx, host.TankClasses.CLASS_SCOUT, "off", my_rank, my_skin)
		elif host.pending_room_action == "create_private":
			host.request_create_room.rpc_id(1, true, host.preferred_mode, host.preferred_bots, host.player_name, host.preferred_color_idx, host.preferred_class_idx, host.preferred_powerup_freq, my_rank, my_skin)
		elif host.pending_room_action == "create_public":
			host.request_create_room.rpc_id(1, false, host.preferred_mode, host.preferred_bots, host.player_name, host.preferred_color_idx, host.preferred_class_idx, host.preferred_powerup_freq, my_rank, my_skin)
		elif host.pending_room_action == "join_code":
			host.request_join_room.rpc_id(1, host.pending_room_code, host.player_name, host.preferred_color_idx, host.preferred_class_idx, my_rank, my_skin)
		else:
			host.request_quick_play.rpc_id(1, host.preferred_mode, host.preferred_bots, host.player_name, host.preferred_color_idx, host.preferred_class_idx, host.preferred_powerup_freq, my_rank, my_skin, active_avoid_room_code(host))
		return
	var address: String = host.server_field.text.strip_edges() if is_instance_valid(host.server_field) else resolve_server_address(host)
	if address.is_empty():
		address = resolve_server_address(host)
	var port: int = resolve_server_port(host)
	var enet := ENetMultiplayerPeer.new()
	var err: Error = enet.create_client(address, port)
	if err != OK:
		host.menu_status.text = "ENet error: %s" % error_string(err)
		return
	enet.host.compress(ENetConnection.COMPRESS_RANGE_CODER)
	host.multiplayer.multiplayer_peer = enet
	host.menu_status.text = "Connecting to %s:%d ..." % [address, port]


static func join_room_by_code(host: Node, code_override: String = "") -> void:
	var raw: String = code_override if not code_override.is_empty() else (host.room_code_field.text if is_instance_valid(host.room_code_field) else "")
	var code: String = host._sanitize_room_code(raw)
	if code.length() != 4:
		if is_instance_valid(host.rooms_panel) and host.rooms_panel.visible and is_instance_valid(host.rooms_empty_label):
			host.rooms_empty_label.text = "Enter a 4-digit room code (e.g. 4829)."
			host.rooms_empty_label.visible = true
		elif is_instance_valid(host.menu_status):
			host.menu_status.text = "Enter a 4-digit room code (e.g. 4829)."
		return
	if is_instance_valid(host.rooms_panel):
		host.rooms_panel.visible = false
	host.pending_room_action = "join_code"
	host.pending_room_code = code
	host._play_sound("ui_click", 0.02)
	start_client_connect(host)


static func open_rooms_browser(host: Node) -> void:
	host.pending_room_action = "list_rooms"
	host.pending_room_code = ""
	if is_instance_valid(host.rooms_panel):
		host.rooms_panel.visible = true
	if is_instance_valid(host.rooms_empty_label):
		host.rooms_empty_label.text = "Loading public rooms..."
		host.rooms_empty_label.visible = true
	host._play_sound("ui_click", 0.02)
	start_client_connect(host)


static func reset_connection(host: Node, message: String) -> void:
	host.connected = false
	host.in_room = false
	host.lobby_overlay_open = false
	host.current_room_code = ""
	host.current_room_private = false
	host.current_room_host_id = 0
	host.public_rooms_cache.clear()
	host.input_sequence = 0
	host.ping_ms = -1
	host.local_afk_stage = 0
	host.local_afk_rem = 0
	host.last_snapshot_ms = 0
	host.snapshot_count = 0
	host.last_state_serial = -1
	host.last_lifecycle_serial = -1
	host.lifecycle_count = 0
	host._clear_controls()
	host.multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id in host.visual_tanks.keys():
		host._release_tank(int(id))
	for shot in host.visual_shells.values():
		if is_instance_valid(shot):
			shot.queue_free()
	host.visual_shells.clear()
	for ring in host.visual_arty_rings.values():
		if is_instance_valid(ring):
			ring.queue_free()
	host.visual_arty_rings.clear()
	host.damage_popups.clear()
	host.dash_was_cooling = false
	host.dash_ready_pulse = 0.0
	for b in host.visual_bubbles.values():
		if is_instance_valid(b["root"]):
			b["root"].queue_free()
	host.visual_bubbles.clear()
	for br in host.visual_barrels.values():
		if is_instance_valid(br):
			br.queue_free()
	host.visual_barrels.clear()
	for cv in host.visual_covers.values():
		var croot: Node3D = cv.get("root") as Node3D
		if is_instance_valid(croot):
			croot.queue_free()
	host.visual_covers.clear()
	for rp in host.visual_repair_pads.values():
		var rroot: Node3D = rp.get("root") as Node3D
		if is_instance_valid(rroot):
			rroot.queue_free()
	host.visual_repair_pads.clear()
	for mn in host.visual_mines.values():
		if is_instance_valid(mn):
			mn.queue_free()
	host.visual_mines.clear()
	host.local_dash_cd = 0.0
	host.targets.clear()
	host.tank_motion.clear()
	host.interp_bufs.clear()
	host.shell_interp.clear()
	host.shell_dying.clear()
	host.interp_clock.clear()
	host.interp_delay_ms = 0.0
	host.interp_render_tick = -1.0
	host.interp_depth = 0
	host.interp_frames = 0
	host.interp_extrap_frames = 0
	host.sim_queue.clear()
	host.turret_world_yaws.clear()
	host.camera_anchor_init = false
	host.local_turret_initialized = false
	host.local_pred_init = false
	host.local_pred_dash_t = 0.0
	host.local_auth_valid = false
	host.pending_inputs.clear()
	host.idle_input_ticks = 0
	host.last_sent_active = false
	host.local_aim_active = false
	host.mouse_aim_used = false
	host.shell_targets.clear()
	host.shell_motion.clear()
	host.shell_launches.clear()
	host.camera_shake = 0.0
	host.reload_timer = 0.0
	host.reload_duration = host.FIRE_COOLDOWN
	host.damage_flash = 0.0
	host.rear_hit_pulse = 0.0
	host.special_hit_audio_t = 0.0
	host.low_hp_pulse = 0.0
	host.low_hp_phase = 0.0
	host.hit_indicators.clear()
	host.minimap_pings.clear()
	if is_instance_valid(host.combat_overlay):
		host.combat_overlay.queue_redraw()
	host.feed_entries.clear()
	host.hit_marker_timer = 0.0
	host.hit_marker_kill = false
	if is_instance_valid(host.feed_label):
		host.feed_label.text = ""
		host.feed_label.visible = false
	if is_instance_valid(host.hit_marker_label):
		host.hit_marker_label.visible = false
	host.streak_banner_timer = 0.0
	host.streak_banner_age = 0.0
	host.last_announced_round = 0
	if is_instance_valid(host.streak_banner_label):
		host.streak_banner_label.visible = false
		host.streak_banner_label.scale = Vector2.ONE
	host.killer_cam_id = 0
	host.killer_cam_name = ""
	host.killer_cam_class = -1
	host.killer_cam_dmg = 0
	host.killer_cam_hp = -1
	host.killer_cam_focus = Vector3.ZERO
	host.profile_active_round = -1
	host.profile_recorded_round = -1
	host.profile_last_kills = 0
	host.profile_last_deaths = 0
	host.profile_last_dmg = 0
	host.profile_live_streak = 0
	if is_instance_valid(host.profile_modal):
		host.profile_modal.visible = false
	if is_instance_valid(host.killer_banner):
		host.killer_banner.visible = false
	host.class_picker_deploy_hold = false
	if is_instance_valid(host.class_picker_modal):
		host.class_picker_modal.visible = false
	if is_instance_valid(host.death_change_tank_btn):
		host.death_change_tank_btn.visible = false
	if is_instance_valid(host.respawn_class_bar):
		host.respawn_class_bar.visible = false
	if is_instance_valid(host.solo_practice_bar):
		host.solo_practice_bar.visible = false
	elif is_instance_valid(host.solo_bot_btn):
		host.solo_bot_btn.visible = false
	if is_instance_valid(host.spectate_bar):
		host.spectate_bar.visible = false
	host.spectate_target_id = 0
	host.practice_last_dmg = 0
	host.practice_last_dist = 0.0
	host.practice_hit_log.clear()
	host.chat_bubble_timers.clear()
	if is_instance_valid(host.chat_button):
		host.chat_button.button_pressed = false
	if is_instance_valid(host.quick_chat_bar):
		host.quick_chat_bar.visible = false
	if is_instance_valid(host.engine_player) and host.engine_player.playing:
		host.engine_player.stop()
	host.last_tread_pos.clear()
	host.BattlefieldFx.clear_tracks(host.track_sys)
	host.BattlefieldFx.clear_wrecks(host)
	for sc in host.scorch_pool:
		if is_instance_valid(sc):
			sc.visible = false
	host.current_result.clear()
	host.my_vote = false
	host.menu_panel.visible = true
	if is_instance_valid(host.menu_tank_preview):
		host.menu_tank_preview.call("set_active", true)
	host.hud.visible = false
	host.end_panel.visible = false
	if is_instance_valid(host.settings_panel):
		host.settings_panel.visible = false
	if is_instance_valid(host.leave_confirm_panel):
		host.leave_confirm_panel.visible = false
	if is_instance_valid(host.tank_stats_panel):
		host.tank_stats_panel.visible = false
	host._close_mobile_sheets()
	if is_instance_valid(host.settings_button):
		host.settings_button.button_pressed = false
	if is_instance_valid(host.minimap_overlay):
		host.minimap_overlay.visible = false
	if is_instance_valid(host.minimap):
		host.minimap.visible = true
	if is_instance_valid(host.scoreboard_overlay):
		host.scoreboard_overlay.visible = false
	if is_instance_valid(host.lobby_panel):
		host.lobby_panel.visible = false
	if is_instance_valid(host.rooms_panel):
		host.rooms_panel.visible = false
	if is_instance_valid(host.leaderboard_panel):
		host.leaderboard_panel.visible = false
	host.tutorial_active = false
	if is_instance_valid(host.tutorial_banner):
		host.tutorial_banner.visible = false
	if is_instance_valid(host.tutorial_complete_panel):
		host.tutorial_complete_panel.visible = false
	if is_instance_valid(host.tutorial_highlight):
		host.tutorial_highlight.active = false
		host.tutorial_highlight.visible = false
	if is_instance_valid(host.scores_panel):
		host.scores_panel.visible = true
	host.ArenaVisuals.update_capture_zone_view(host.capture_zone_view, false, 0, 0.0)
	host.scoreboard_tab_held = false
	var msg_low: String = message.to_lower()
	if message.is_empty() or "disconnect" in msg_low or "left room" in msg_low or "connection lost" in msg_low or "expired" in msg_low:
		host.set_menu_status_transient(message, 4.0)
	else:
		host.menu_status_clear_timer = 0.0
		host.menu_status.text = message
