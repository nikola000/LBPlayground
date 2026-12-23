extends RefCounted
## Isolated per-room authoritative match state for LBTanks multi-room server.

var code: String = ""
var is_private: bool = false
var host_id: int = 0
var created_ms: int = 0

var players: Dictionary = {}
var shells: Array[Dictionary] = []
var mines: Array[Dictionary] = []
var bubbles: Array[Dictionary] = []
var barrels: Array[Dictionary] = []
var fire_zones: Array[Dictionary] = []
var covers: Array[Dictionary] = []
var repair_pads: Array[Dictionary] = []
var bot_brains: Dictionary = {}
var lag_hist: Dictionary = {}  # Sprint 04 P6: id -> [[tick, p, alive], ...] (1 s)
var bot_target_count: int = 0
var bot_difficulty: int = 2
var next_shell_id: int = 1
var next_mine_id: int = 1
var next_bubble_id: int = 1

var active_match: bool = false
var finished_match: bool = false
var winner_id: int = 0
var time_left: float = 300.0
var rematch_votes: Dictionary = {}
var rematch_countdown: float = 0.0
var snapshot_clock: float = 0.0
var state_serial: int = 0
var round_id: int = 0

var game_mode: String = "ffa"
var powerup_freq: String = "normal"
var match_length: String = "normal"
var win_rule: String = "both"
var score_target: int = -1
var class_rule: String = "all"
var friendly_fire: bool = false
var sudden_death_enabled: bool = true
var sudden_death_active: bool = false
var sd_contenders: Array[int] = []
var prep_timer: float = 0.0
var prep_ready: Dictionary = {}
var time_of_day: int = 0
var minimap_enabled: bool = true
var arena_layout: int = 0
var repair_pads_enabled: bool = false
var team_count: int = 2
var team_colors: Array[int] = [1, 2, 0, 3]

var in_lobby: bool = false
var lobby_ready: Dictionary = {}
var team_scores: Dictionary = {1: 0.0, 2: 0.0, 3: 0.0, 4: 0.0}
var capture_owner: int = 0
var capture_zone_pos: Vector2 = Vector2(-2.3, 4.5)
var koth_timer: float = 0.0
var koth_spot_idx: int = 0
var koth_next_spot: Vector2 = Vector2.ZERO
var koth_warned: bool = false

# Mode-specific state: LTS shrinking ring, Boss Hunt, VIP Escort, CTF flags
var lts_round_timer: float = 0.0
var lts_ring_radius: float = 110.0
var lts_round_pause: float = 0.0
var vip_round_pause: float = 0.0
var boss_id: int = 0
var vip_ids: Dictionary = {1: 0, 2: 0}
var ctf_cores: Dictionary = {}

# Mid-match Supply Drop
var supply_drop: Dictionary = {}
var supply_drop_next_t: float = 0.0

# Post-match MVP awards
var mvp_awards: Array[Dictionary] = []

# Disconnected player seats held during the 90s reconnect grace window (token -> seat dict)
var disconnected_seats: Dictionary = {}

func _init(room_code: String, priv: bool, creator_id: int, mode_name: String = "ffa", bots: int = 0, round_len: float = 300.0, pfreq: String = "normal", start_in_lobby: bool = false) -> void:
	code = room_code
	is_private = priv
	host_id = creator_id
	created_ms = Time.get_ticks_msec()
	game_mode = mode_name
	bot_target_count = bots
	time_left = round_len
	powerup_freq = pfreq
	in_lobby = start_in_lobby

func human_count() -> int:
	var n: int = 0
	for id in players.keys():
		if int(id) > 0:
			n += 1
	return n

func bot_count() -> int:
	var n: int = 0
	for id in players.keys():
		if int(id) < 0:
			n += 1
	return n

func host_name() -> String:
	if players.has(host_id):
		return str(players[host_id].get("name", "Host"))
	for id in players.keys():
		if int(id) > 0:
			return str(players[id].get("name", "Host"))
	return "Host"
