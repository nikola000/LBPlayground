extends RefCounted
## Server-side room state binding, room code generation, and room lookup helpers.

const RoomState = preload("res://scripts/room_state.gd")
const ModeSystem = preload("res://scripts/mode_system.gd")
const BubbleSystem = preload("res://scripts/bubble_system.gd")
const BotAI = preload("res://scripts/bot_ai.gd")
const BarrelSystem = preload("res://scripts/barrel_system.gd")
const CoverSystem = preload("res://scripts/cover_system.gd")
const RepairPadSystem = preload("res://scripts/repair_pad_system.gd")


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


static func find_quick_play_room(host: Node, preferred_mode_name: String) -> RoomState:
	var best_match: RoomState = null
	var best_match_humans: int = -1
	var best_any: RoomState = null
	var best_any_humans: int = -1
	for code in host.rooms.keys():
		var r: RoomState = host.rooms[code]
		if r.is_private:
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
