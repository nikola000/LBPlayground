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
var bot_brains: Dictionary = {}
var bot_target_count: int = 0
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
var in_lobby: bool = false
var lobby_ready: Dictionary = {}
var team_scores: Dictionary = {1: 0.0, 2: 0.0}
var capture_owner: int = 0

func _init(room_code: String, priv: bool, creator_id: int, mode_name: String = "ffa", bots: int = 0, round_len: float = 300.0) -> void:
	code = room_code
	is_private = priv
	host_id = creator_id
	created_ms = Time.get_ticks_msec()
	game_mode = mode_name
	bot_target_count = bots
	time_left = round_len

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
