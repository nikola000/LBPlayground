extends Node3D
## LBPlayground / LBTanks v0.2: one authoritative headless server, one shared match.
## All damage, movement, cooldowns, respawns and results run on the server.

const PORT: int = 2456
const PROTOCOL_VERSION: int = 3
const MAX_CLIENTS: int = 8
const DEFAULT_SERVER: String = "87.106.165.69"
const ARENA_HALF: float = 28.0
const TANK_RADIUS: float = 1.03
const MOVE_SPEED: float = 7.8
const TURN_SPEED: float = 2.75
const SHELL_SPEED: float = 24.0
const SHELL_RADIUS: float = 0.19
const SHELL_DAMAGE: int = 34
const POWER_SHELL_DAMAGE: int = 50
const FIRE_COOLDOWN: float = 0.65
const OVERDRIVE_COOLDOWN: float = 0.40
const OVERHEAT_COOLDOWN: float = 1.15
const RESPAWN_SECONDS: float = 2.5
const SPAWN_PROTECTION: float = 1.5
const ROUND_LENGTH: float = 300.0
const SCORE_TO_WIN: int = 5
const INPUT_HZ: float = 20.0
const SNAPSHOT_HZ: float = 15.0
const BUBBLE_RADIUS: float = 0.95
const BUBBLE_RESPAWN_SIDE: float = 12.0
const BUBBLE_RESPAWN_CENTER: float = 14.0
const BUBBLE_SPOTS = [
	{"pos": Vector2(0.0, 0.0), "mystery": true, "respawn": BUBBLE_RESPAWN_CENTER},
	{"pos": Vector2(-14.0, -14.0), "mystery": false, "respawn": BUBBLE_RESPAWN_SIDE},
	{"pos": Vector2(14.0, 14.0), "mystery": false, "respawn": BUBBLE_RESPAWN_SIDE},
	{"pos": Vector2(14.0, -14.0), "mystery": false, "respawn": BUBBLE_RESPAWN_SIDE},
	{"pos": Vector2(-14.0, 14.0), "mystery": false, "respawn": BUBBLE_RESPAWN_SIDE}
]
const SIDE_BUFF_KINDS = ["repair", "overdrive", "power", "shield"]
const MYSTERY_OUTCOMES = ["overdrive", "power", "shield", "repair", "slow", "overheat", "slow", "overheat"]
const BUBBLE_META = {
	"repair": {"label": "REPAIR", "color": Color("4ce38a"), "hud": "REPAIR +35 HP"},
	"overdrive": {"label": "OVERDRIVE", "color": Color("4ad7ff"), "hud": "OVERDRIVE"},
	"power": {"label": "POWER", "color": Color("ffae3d"), "hud": "POWER SHOT"},
	"shield": {"label": "SHIELD", "color": Color("8cf0ff"), "hud": "SHIELD"},
	"slow": {"label": "SLOW", "color": Color("b87bff"), "hud": "SLOWED"},
	"overheat": {"label": "OVERHEAT", "color": Color("ff6557"), "hud": "OVERHEAT"},
	"mystery": {"label": "?", "color": Color("ffd859"), "hud": "MYSTERY"}
}

const CAMERA_PRESETS = [
	{"name": "OVER-TURRET", "mode": "turret", "back": 10.5, "height": 8.8, "look_ahead": 5.0, "fov": 64.0},
	{"name": "TOP-DOWN", "mode": "top_down", "offset": Vector3(0.0, 34.0, 0.8), "look_ahead": 3.5, "fov": 60.0},
	{"name": "TACTICAL", "mode": "fixed", "offset": Vector3(0.0, 36.0, 12.0), "fov": 62.0},
	{"name": "ANGLED", "mode": "fixed", "offset": Vector3(0.0, 25.0, 17.0), "fov": 63.0}
]
const TURRET_CAM_AIM_SPEED: float = 2.6
const MOUSE_TURRET_SENSITIVITY: float = 0.0055
const DEADZONE_PRESETS = [
	{"name": "LOW (8%)", "value": 0.08},
	{"name": "NORMAL (12%)", "value": 0.12},
	{"name": "HIGH (20%)", "value": 0.20}
]
const SETTINGS_PATH: String = "user://settings.cfg"

const COLORS = [
	Color("ffd166"), Color("67d9ff"), Color("ff738a"), Color("a9f18b"),
	Color("b7a0f8"), Color("ffaa69"), Color("ff91d3"), Color("eeeeee")
]
const SPAWNS = [
	Vector2(-22, -21), Vector2(22, 21), Vector2(22, -21), Vector2(-22, 21),
	Vector2(0, -23), Vector2(0, 23), Vector2(-23, 0), Vector2(23, 0)
]
# Shared by server collision and client visualization. Coordinates are X,Z.
const COVER_BOXES = [
	Rect2(-11.0, -10.5, 3.2, 6.2),
	Rect2(7.8, 4.3, 3.2, 6.2),
	Rect2(7.8, -10.5, 3.2, 6.2),
	Rect2(-11.0, 4.3, 3.2, 6.2),
	Rect2(-3.2, -18.5, 6.4, 2.4),
	Rect2(-3.2, 16.1, 6.4, 2.4),
	Rect2(-18.5, -2.8, 2.6, 5.6),
	Rect2(15.9, -2.8, 2.6, 5.6)
]

# Server state only; never authoritative on a client.
var players: Dictionary = {}        # id -> {p,yaw,turret,hp,kills,deaths,slot,respawn,shield,cd,throttle,steer,aim,fire,fx,fx_t}
var shells: Array[Dictionary] = [] # {id,p,dir,owner,life,dmg}
var bubbles: Array[Dictionary] = [] # {id,spot,pos,kind,mystery,active,respawn}
var bubble_rng := RandomNumberGenerator.new()
var next_shell_id: int = 1
var next_bubble_id: int = 1
var active_match: bool = false
var finished_match: bool = false
var winner_id: int = 0
var time_left: float = ROUND_LENGTH
var rematch_votes: Dictionary = {}
var snapshot_clock: float = 0.0
var state_serial: int = 0
var round_id: int = 0

# Client visuals only.
var is_dedicated: bool = false
var connected: bool = false
var tank_pool: Array[Dictionary] = []
var visual_tanks: Dictionary = {}   # peer -> {root,turret,barrel,health,tag,shield,aim_guide,peer}
var visual_shells: Dictionary = {}  # shell_id -> Node3D
var visual_bubbles: Dictionary = {} # bubble_id -> {root,orb,ring,label,base_y}
var targets: Dictionary = {}       # peer -> [Vector2,hull_angle,turret_angle,hp,...]
var shell_targets: Dictionary = {}
var shell_launches: Dictionary = {} # Short cosmetic bridge; never used for hits.
var current_result: Dictionary = {}
var last_state_serial: int = -1
var last_lifecycle_serial: int = -1
var lifecycle_count: int = 0
var input_clock: float = 0.0
var my_vote: bool = false
var last_aim: Vector2 = Vector2(0, -1)
var world_root: Node3D
var camera: Camera3D
var local_drive: Control
var local_aim: Control
var menu_panel: PanelContainer
var server_field: LineEdit
var server_online_btn: Button
var server_local_btn: Button
var connect_btn: Button
var menu_status: Label
var hud: Control
var scoreboard: Label
var health_label: Label
var timer_label: Label
var match_label: Label
var end_panel: PanelContainer
var result_label: Label
var rematch_btn: Button
var disconnect_btn: Button
var sound_cache: Dictionary = {}
var debug_label: Label
var debug_panel: PanelContainer
var debug_button: Button
var hud_safe: Control
var settings_button: Button
var settings_panel: PanelContainer
var camera_mode_btn: Button
var sound_toggle_btn: Button
var aim_guide_btn: Button
var deadzone_btn: Button
var shake_toggle_btn: Button
var effect_label: Label
var camera_preset_index: int = 0
var sound_enabled: bool = true
var stick_deadzone: float = 0.12
var aim_guide_enabled: bool = true
var camera_shake_enabled: bool = true
var camera_shake: float = 0.0
var bubble_anim_time: float = 0.0
var connection_label: Label
var health_bar: ProgressBar
var input_sequence: int = 0
var last_input: Vector2 = Vector2.ZERO
var last_snapshot_ms: int = 0
var ping_ms: int = -1
var ping_clock: float = 0.0
var input_focused: bool = true
var camera_follow_target: Vector3 = Vector3.ZERO
var camera_yaw: float = 0.0
var camera_look_offset: Vector3 = Vector3.ZERO
var turret_world_yaws: Dictionary = {}
var local_turret_yaw: float = 0.0
var local_turret_initialized: bool = false
var local_aim_active: bool = false
var pending_mouse_dx: float = 0.0
var mouse_aim_used: bool = false
var snapshot_count: int = 0
var peak_snapshot_gap_ms: int = 0
var frame_ms: float = 0.0
var peak_frame_ms: float = 0.0
var peak_snapshot_work_us: int = 0

func _ready() -> void:
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connected_to_server.connect(_connected_to_server)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)
	is_dedicated = OS.has_feature("dedicated_server") or "--server" in OS.get_cmdline_user_args()
	if is_dedicated:
		_launch_server()
		return
	_configure_input()
	_load_settings()
	_build_world()
	_prepare_tank_pool()
	_build_ui()
	_apply_settings()
	_update_safe_area()
	get_viewport().size_changed.connect(_update_safe_area)
	_warm_tank_pool()
	for key in ["shoot", "impact", "boom"]:
		sound_cache[key] = load("res://assets/audio/%s.wav" % key)

# ----------------------------- SERVER ------------------------------

func _launch_server() -> void:
	var enet := ENetMultiplayerPeer.new()
	var err: Error = enet.create_server(PORT, MAX_CLIENTS)
	if err != OK:
		push_error("Cannot bind UDP %d: %s" % [PORT, error_string(err)])
		get_tree().quit(1)
		return
	multiplayer.multiplayer_peer = enet
	bubble_rng.randomize()
	_reset_bubbles()
	print("LBPLAYGROUND_READY udp=%d max_clients=%d physics_fps=%d" % [PORT, MAX_CLIENTS, Engine.physics_ticks_per_second])

func _peer_connected(id: int) -> void:
	if not is_dedicated:
		return
	var slot: int = _available_slot()
	if slot == -1:
		return
	var fresh: Dictionary = _initial_player(slot)
	if not _place_player_at_free_spawn(fresh, id):
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	players[id] = fresh
	rematch_votes.clear()
	print("JOIN peer=%d slot=%d clients=%d" % [id, slot, players.size()])
	if players.size() >= 2 and not active_match and not finished_match:
		_start_round(true)
	else:
		_send_lifecycle()

func _peer_disconnected(id: int) -> void:
	if not is_dedicated:
		return
	players.erase(id)
	rematch_votes.erase(id)
	for i in range(shells.size() - 1, -1, -1):
		if int(shells[i]["owner"]) == id:
			shells.remove_at(i)
	if players.size() < 2:
		active_match = false
		finished_match = false
		winner_id = 0
		time_left = ROUND_LENGTH
		rematch_votes.clear()
	elif finished_match and rematch_votes.size() >= players.size():
		_start_round()
	print("LEFT peer=%d clients=%d" % [id, players.size()])
	_send_lifecycle()

func _available_slot() -> int:
	for slot in range(MAX_CLIENTS):
		var used: bool = false
		for state in players.values():
			if int(state["slot"]) == slot:
				used = true
				break
		if not used:
			return slot
	return -1

func _initial_player(slot: int) -> Dictionary:
	var pos: Vector2 = SPAWNS[slot]
	var facing: Vector2 = -pos.normalized()
	var direction_angle: float = atan2(-facing.x, -facing.y)
	return {
		"slot": slot, "p": pos, "yaw": direction_angle, "turret": direction_angle,
		"hp": 100, "kills": 0, "deaths": 0, "respawn": 0.0, "shield": SPAWN_PROTECTION,
		"cd": 0.0, "throttle": 0.0, "steer": 0.0, "aim": Vector2.ZERO, "fire": false,
		"seq": -1, "input_ms": 0, "fx": "", "fx_t": 0.0
	}

func _place_player_at_free_spawn(state: Dictionary, spawning_id: int) -> bool:
	# Prefer the assigned spawn, then scan the existing spawn points in order.
	# Strict collision checks here never use movement's overlap-escape exception.
	for offset in range(SPAWNS.size()):
		var spawn_point: Vector2 = state["p"] if offset == 0 else SPAWNS[(int(state["slot"]) + offset) % SPAWNS.size()]
		if _position_blocked(spawn_point, spawning_id):
			continue
		if spawn_point != state["p"]:
			var facing: Vector2 = -spawn_point.normalized()
			var angle: float = atan2(-facing.x, -facing.y)
			state["yaw"] = angle
			state["turret"] = angle
		state["p"] = spawn_point
		return true
	# Never put a tank inside another if no safe spawn is available.
	return false

func _start_round(keep_positions: bool = false) -> void:
	round_id += 1
	shells.clear()
	_reset_bubbles()
	rematch_votes.clear()
	active_match = true
	finished_match = false
	winner_id = 0
	time_left = ROUND_LENGTH
	for id in players.keys():
		var slot: int = int(players[id]["slot"])
		var fresh: Dictionary = _initial_player(slot)
		fresh["seq"] = players[id]["seq"]
		# Joining starts the timer without teleporting or interrupting held input.
		# An explicit rematch still resets tanks to their spawns.
		if keep_positions:
			if int(players[id]["hp"]) > 0:
				for field in ["p", "yaw", "turret", "throttle", "steer", "aim", "fire", "input_ms"]:
					fresh[field] = players[id][field]
			elif not _place_player_at_free_spawn(fresh, id):
				continue
		players[id] = fresh
	print("ROUND_START clients=%d" % players.size())
	_send_lifecycle()

@rpc("any_peer", "call_remote", "unreliable_ordered", 1)
func submit_input(throttle: float, steer: float, aim: Vector2, firing: bool, sequence: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if not players.has(id):
		return
	if not is_finite(throttle) or not is_finite(steer) or not is_finite(aim.x) or not is_finite(aim.y):
		return
	var state: Dictionary = players[id]
	if sequence <= int(state["seq"]):
		return
	state["seq"] = sequence
	state["input_ms"] = Time.get_ticks_msec()
	state["throttle"] = clampf(throttle, -1.0, 1.0)
	state["steer"] = clampf(steer, -1.0, 1.0)
	state["aim"] = aim.limit_length(1.0) if aim.length_squared() > 0.01 else Vector2.ZERO
	state["fire"] = firing

@rpc("any_peer", "call_remote", "reliable")
func request_rematch(voted_round: int) -> void:
	if not is_dedicated or not finished_match or voted_round != round_id:
		return
	var id: int = multiplayer.get_remote_sender_id()
	if not players.has(id) or rematch_votes.has(id):
		return
	rematch_votes[id] = true
	if players.size() >= 2 and rematch_votes.size() >= players.size():
		_start_round()
	else:
		_send_lifecycle()

func _physics_process(delta: float) -> void:
	if is_dedicated:
		_server_tick(delta)
		return
	if not connected:
		return
	input_clock += delta
	if input_clock >= 1.0 / INPUT_HZ:
		input_clock -= 1.0 / INPUT_HZ
		_send_input()
	ping_clock += delta
	if ping_clock >= 1.0:
		ping_clock = 0.0
		probe_ping.rpc_id(1, Time.get_ticks_msec())

func _server_tick(delta: float) -> void:
	if active_match or (players.size() == 1 and not finished_match):
		if active_match:
			time_left = maxf(0.0, time_left - delta)
		for id in players.keys():
			var s: Dictionary = players[id]
			if Time.get_ticks_msec() - int(s["input_ms"]) > 500:
				s["throttle"] = 0.0
				s["steer"] = 0.0
				s["fire"] = false
			s["cd"] = maxf(0.0, float(s["cd"]) - delta)
			if int(s["hp"]) <= 0:
				s["respawn"] = maxf(0.0, float(s["respawn"]) - delta)
				if float(s["respawn"]) <= 0.0:
					_respawn(id)
				continue
			s["shield"] = maxf(0.0, float(s["shield"]) - delta)
			if float(s["fx_t"]) > 0.0:
				s["fx_t"] = maxf(0.0, float(s["fx_t"]) - delta)
				if float(s["fx_t"]) <= 0.0:
					s["fx"] = ""
			var fx: String = str(s["fx"])
			var speed_mult: float = 1.35 if fx == "overdrive" else (0.60 if fx == "slow" else 1.0)
			var steer: float = float(s["steer"])
			var throttle: float = float(s["throttle"])
			var yaw: float = wrapf(float(s["yaw"]) - steer * TURN_SPEED * delta, -PI, PI)
			s["yaw"] = yaw
			var heading: Vector2 = Vector2(-sin(yaw), -cos(yaw))
			var move: Vector2 = heading * throttle * MOVE_SPEED * speed_mult * delta
			var p: Vector2 = s["p"]
			var candidate: Vector2 = Vector2(p.x + move.x, p.y)
			if not _position_blocked(candidate, id, true):
				p = candidate
			candidate = Vector2(p.x, p.y + move.y)
			if not _position_blocked(candidate, id, true):
				p = candidate
			s["p"] = p
			var aim: Vector2 = s["aim"]
			if aim.length_squared() > 0.03:
				s["turret"] = atan2(-aim.x, -aim.y)
			if bool(s["fire"]) and float(s["cd"]) <= 0.0:
				_fire_shell(id)
		_update_shells(delta)
		_update_bubbles(delta)
		if active_match and time_left <= 0.0:
			_finish_time_limit()
	snapshot_clock += delta
	if snapshot_clock >= 1.0 / SNAPSHOT_HZ:
		snapshot_clock = 0.0
		_send_snapshot()

func _position_blocked(p: Vector2, moving_id: int, allow_escape: bool = false) -> bool:
	if absf(p.x) > ARENA_HALF - TANK_RADIUS or absf(p.y) > ARENA_HALF - TANK_RADIUS:
		return true
	for box in COVER_BOXES:
		if box.grow(TANK_RADIUS).has_point(p):
			return true
	for other_id in players.keys():
		if other_id == moving_id:
			continue
		var other: Dictionary = players[other_id]
		if int(other["hp"]) > 0 and p.distance_squared_to(other["p"]) < pow(TANK_RADIUS * 2.0, 2.0):
			# A legacy overlap may move outward, but cannot get deeper or admit
			# a tank that was outside collision range at the start of this tick.
			if allow_escape and players.has(moving_id):
				var old_distance: float = Vector2(players[moving_id]["p"]).distance_squared_to(other["p"])
				if old_distance < pow(TANK_RADIUS * 2.0, 2.0) and p.distance_squared_to(other["p"]) > old_distance + 0.000001:
					continue
			return true
	return false

func _fire_shell(id: int) -> void:
	var s: Dictionary = players[id]
	var fx: String = str(s["fx"])
	s["cd"] = OVERDRIVE_COOLDOWN if fx == "overdrive" else (OVERHEAT_COOLDOWN if fx == "overheat" else FIRE_COOLDOWN)
	var dmg: int = POWER_SHELL_DAMAGE if fx == "power" else SHELL_DAMAGE
	var angle: float = float(s["turret"])
	var d: Vector2 = Vector2(-sin(angle), -cos(angle))
	var p: Vector2 = s["p"] + d * 1.34
	var shell: Dictionary = {"id": next_shell_id, "p": p, "dir": d, "owner": id, "life": 2.1, "dmg": dmg}
	next_shell_id += 1
	shells.append(shell)
	combat_event.rpc(0, p, id)

func _update_shells(delta: float) -> void:
	for i in range(shells.size() - 1, -1, -1):
		var shell: Dictionary = shells[i]
		shell["life"] = float(shell["life"]) - delta
		if float(shell["life"]) <= 0.0:
			shells.remove_at(i)
			continue
		var old: Vector2 = shell["p"]
		var d: Vector2 = shell["dir"]
		var step_count: int = maxi(1, int(ceilf(SHELL_SPEED * delta / 0.16)))
		var hit: bool = false
		for j in range(step_count):
			var point: Vector2 = old + d * SHELL_SPEED * delta * float(j + 1) / float(step_count)
			if absf(point.x) > ARENA_HALF - SHELL_RADIUS or absf(point.y) > ARENA_HALF - SHELL_RADIUS:
				combat_event.rpc(1, point)
				hit = true
				break
			var cover_hit: bool = false
			for box in COVER_BOXES:
				if box.grow(SHELL_RADIUS).has_point(point):
					cover_hit = true
					break
			if cover_hit:
				combat_event.rpc(1, point)
				hit = true
				break
			for target_id in players.keys():
				if target_id == int(shell["owner"]):
					continue
				var target: Dictionary = players[target_id]
				if int(target["hp"]) <= 0 or float(target["shield"]) > 0.0:
					continue
				if point.distance_squared_to(target["p"]) <= pow(TANK_RADIUS + SHELL_RADIUS, 2.0):
					_damage_tank(target_id, int(shell["owner"]), point, int(shell.get("dmg", SHELL_DAMAGE)))
					hit = true
					break
			if hit:
				break
		if finished_match:
			return  # _finish_match() cleared all projectiles during this impact.
		if hit:
			shells.remove_at(i)
		else:
			shell["p"] = old + d * SHELL_SPEED * delta

func _damage_tank(target_id: int, shooter_id: int, point: Vector2, damage: int = SHELL_DAMAGE) -> void:
	var t: Dictionary = players[target_id]
	t["hp"] = maxi(0, int(t["hp"]) - damage)
	if int(t["hp"]) > 0:
		combat_event.rpc(1, point)
		_send_lifecycle()
		return
	t["deaths"] = int(t["deaths"]) + 1
	t["respawn"] = RESPAWN_SECONDS
	t["fx"] = ""
	t["fx_t"] = 0.0
	combat_event.rpc(2, t["p"])
	if players.has(shooter_id):
		var killer: Dictionary = players[shooter_id]
		killer["kills"] = int(killer["kills"]) + 1
		print("KILL shooter=%d target=%d score=%d" % [shooter_id, target_id, int(killer["kills"])])
		if int(killer["kills"]) >= SCORE_TO_WIN:
			_finish_match(shooter_id)
			return
	_send_lifecycle()

func _respawn(id: int) -> void:
	var state: Dictionary = players[id]
	var slot: int = int(state["slot"])
	# Preserve kills and deaths, but reset all movement, health and cooldowns.
	var fresh: Dictionary = _initial_player(slot)
	if not _place_player_at_free_spawn(fresh, id):
		return  # Remain dead and retry next physics tick instead of overlapping.
	fresh["seq"] = state["seq"]
	fresh["kills"] = state["kills"]
	fresh["deaths"] = state["deaths"]
	players[id] = fresh
	_send_lifecycle()

func _finish_time_limit() -> void:
	var leading: int = -1
	var best: int = -1
	var tie: bool = false
	for id in players.keys():
		var score: int = int(players[id]["kills"])
		if score > best:
			leading = int(id)
			best = score
			tie = false
		elif score == best:
			tie = true
	_finish_match(0 if tie else leading)

func _finish_match(id: int) -> void:
	active_match = false
	finished_match = true
	winner_id = id
	rematch_votes.clear()
	shells.clear()
	print("ROUND_OVER winner=%d" % winner_id)
	_send_lifecycle()

func _send_snapshot() -> void:
	if not is_dedicated or players.is_empty():
		return
	receive_snapshot.rpc(_make_snapshot())

func _send_lifecycle() -> void:
	if not is_dedicated or players.is_empty():
		return
	# Infrequent full authoritative baselines; never accumulate score on clients.
	var snapshot: Dictionary = _make_snapshot()
	var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
	for peer in multiplayer.get_peers():
		# Several disconnect signals can arrive in one poll. Do not send to a
		# transport that is already closing but still awaits its scene signal.
		if enet.get_peer(peer).get_state() == ENetPacketPeer.STATE_CONNECTED:
			receive_lifecycle.rpc_id(peer, snapshot)

func _reset_bubbles() -> void:
	bubbles.clear()
	for idx in range(BUBBLE_SPOTS.size()):
		var spot: Dictionary = BUBBLE_SPOTS[idx]
		var is_mystery: bool = bool(spot["mystery"])
		var kind: String = "mystery" if is_mystery else str(SIDE_BUFF_KINDS[(idx - 1) % SIDE_BUFF_KINDS.size()])
		bubbles.append({
			"id": next_bubble_id, "spot": idx, "pos": Vector2(spot["pos"]),
			"kind": kind, "mystery": is_mystery, "active": true, "respawn": 0.0
		})
		next_bubble_id += 1

func _update_bubbles(delta: float) -> void:
	if bubbles.is_empty():
		_reset_bubbles()
	var pickup_dist_sq: float = pow(TANK_RADIUS + BUBBLE_RADIUS, 2.0)
	for b in bubbles:
		if not bool(b["active"]):
			b["respawn"] = maxf(0.0, float(b["respawn"]) - delta)
			if float(b["respawn"]) <= 0.0:
				b["id"] = next_bubble_id
				next_bubble_id += 1
				b["active"] = true
				if not bool(b["mystery"]):
					b["kind"] = str(SIDE_BUFF_KINDS[bubble_rng.randi_range(0, SIDE_BUFF_KINDS.size() - 1)])
			continue
		var bpos: Vector2 = b["pos"]
		for id in players.keys():
			var s: Dictionary = players[id]
			if int(s["hp"]) <= 0:
				continue
			if Vector2(s["p"]).distance_squared_to(bpos) <= pickup_dist_sq:
				var chosen: String = str(b["kind"])
				if bool(b["mystery"]):
					chosen = str(MYSTERY_OUTCOMES[bubble_rng.randi_range(0, MYSTERY_OUTCOMES.size() - 1)])
				_apply_bubble_effect(id, chosen)
				b["active"] = false
				b["respawn"] = float(BUBBLE_SPOTS[int(b["spot"])]["respawn"])
				combat_event.rpc(3, bpos, id)
				_send_lifecycle()
				break

func _apply_bubble_effect(id: int, effect: String) -> void:
	if not players.has(id):
		return
	var s: Dictionary = players[id]
	match effect:
		"repair":
			s["hp"] = mini(100, int(s["hp"]) + 35)
		"overdrive":
			s["fx"] = "overdrive"
			s["fx_t"] = 6.0
		"power":
			s["fx"] = "power"
			s["fx_t"] = 6.0
		"shield":
			s["shield"] = maxf(float(s["shield"]), 4.0)
		"slow":
			s["fx"] = "slow"
			s["fx_t"] = 4.0
		"overheat":
			s["fx"] = "overheat"
			s["fx_t"] = 4.0

func _make_snapshot() -> Dictionary:
	state_serial += 1
	var player_data: Dictionary = {}
	for id in players.keys():
		var s: Dictionary = players[id]
		player_data[id] = [s["p"], s["yaw"], s["turret"], s["hp"], s["kills"], s["deaths"], s["slot"], s["respawn"], s["shield"], s["seq"], s["throttle"], s["steer"], s["fx"], s["fx_t"]]
	var shell_data: Array = []
	for s in shells:
		shell_data.append([s["id"], s["p"], s["owner"], 2.1 - float(s["life"]), int(s.get("dmg", SHELL_DAMAGE)) > SHELL_DAMAGE])
	var bubble_data: Array = []
	for b in bubbles:
		if bool(b["active"]):
			bubble_data.append([b["id"], b["pos"], b["kind"], b["mystery"]])
	return {
		"proto": PROTOCOL_VERSION,
		"serial": state_serial, "round": round_id,
		"p": player_data, "s": shell_data, "b": bubble_data, "active": active_match,
		"finished": finished_match, "winner": winner_id,
		"time": time_left, "votes": rematch_votes.size()
	}

# ----------------------------- CLIENT NETWORK ------------------------------

func _connected_to_server() -> void:
	connected = true
	peak_frame_ms = 0.0
	peak_snapshot_gap_ms = 0
	peak_snapshot_work_us = 0
	get_viewport().gui_release_focus()
	menu_panel.visible = false
	hud.visible = true
	my_vote = false
	hello_client.rpc_id(1, PROTOCOL_VERSION)
	print("CLIENT_CONNECTED peer=%d" % multiplayer.get_unique_id())

func _connection_failed() -> void:
	_reset_connection("Connection failed. Check the IP and UDP 2456.")

func _server_disconnected() -> void:
	_reset_connection("Server disconnected. Reconnect to play.")

func _select_server(address: String) -> void:
	server_field.text = address
	get_viewport().gui_release_focus()

func _connect_or_disconnect() -> void:
	if connected:
		_reset_connection("Disconnected")
		return
	var address: String = server_field.text.strip_edges()
	if address.is_empty():
		menu_status.text = "Enter a server IP or hostname"
		return
	var enet := ENetMultiplayerPeer.new()
	var err: Error = enet.create_client(address, PORT)
	if err != OK:
		menu_status.text = "ENet error: %s" % error_string(err)
		return
	multiplayer.multiplayer_peer = enet
	menu_status.text = "Connecting to %s:%d ..." % [address, PORT]

func _reset_connection(message: String) -> void:
	connected = false
	input_sequence = 0
	ping_ms = -1
	last_snapshot_ms = 0
	snapshot_count = 0
	last_state_serial = -1
	last_lifecycle_serial = -1
	lifecycle_count = 0
	_clear_controls()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	for id in visual_tanks.keys():
		_release_tank(int(id))
	for shot in visual_shells.values():
		if is_instance_valid(shot):
			shot.queue_free()
	visual_shells.clear()
	for b in visual_bubbles.values():
		if is_instance_valid(b["root"]):
			b["root"].queue_free()
	visual_bubbles.clear()
	targets.clear()
	turret_world_yaws.clear()
	local_turret_initialized = false
	local_aim_active = false
	pending_mouse_dx = 0.0
	mouse_aim_used = false
	shell_targets.clear()
	shell_launches.clear()
	camera_shake = 0.0
	current_result.clear()
	my_vote = false
	menu_panel.visible = true
	hud.visible = false
	end_panel.visible = false
	if is_instance_valid(settings_panel):
		settings_panel.visible = false
	if is_instance_valid(settings_button):
		settings_button.button_pressed = false
	menu_status.text = message

@rpc("authority", "call_remote", "unreliable_ordered", 2)
func receive_snapshot(snapshot: Dictionary) -> void:
	if is_dedicated:
		return
	var work_started: int = Time.get_ticks_usec()
	var received_ms: int = Time.get_ticks_msec()
	if last_snapshot_ms > 0:
		peak_snapshot_gap_ms = maxi(peak_snapshot_gap_ms, received_ms - last_snapshot_ms)
	last_snapshot_ms = received_ms
	snapshot_count += 1
	_apply_state(snapshot)
	peak_snapshot_work_us = maxi(peak_snapshot_work_us, Time.get_ticks_usec() - work_started)

@rpc("authority", "call_remote", "reliable", 4)
func receive_lifecycle(snapshot: Dictionary) -> void:
	if is_dedicated:
		return
	var serial: int = int(snapshot.get("serial", -1))
	if serial <= last_lifecycle_serial:
		return
	last_lifecycle_serial = serial
	lifecycle_count += 1
	_apply_state(snapshot)

func _apply_state(snapshot: Dictionary) -> void:
	var server_proto: int = int(snapshot.get("proto", 0))
	if server_proto != PROTOCOL_VERSION:
		_reset_connection("Version mismatch (client v%d, server v%d). Update LBTanks." % [PROTOCOL_VERSION, server_proto])
		return
	var serial: int = int(snapshot.get("serial", -1))
	if serial <= last_state_serial:
		return
	last_state_serial = serial
	current_result = snapshot
	var raw_players: Dictionary = snapshot.get("p", {})
	var visible_now: Dictionary = {}
	for key in raw_players.keys():
		var id: int = int(key)
		var data: Array = raw_players[key]
		if data.size() < 9:
			continue
		visible_now[id] = true
		targets[id] = data
		if not visual_tanks.has(id):
			_create_tank(id, int(data[6]), data[0])
			visual_tanks[id]["root"].rotation.y = float(data[1])
			turret_world_yaws[id] = float(data[2])
			visual_tanks[id]["turret"].rotation.y = wrapf(float(data[2]) - float(data[1]), -PI, PI)
	for id in visual_tanks.keys():
		if not visible_now.has(id):
			_release_tank(int(id))
	var seen_shells: Dictionary = {}
	var incoming_shells: Array = snapshot.get("s", [])
	for entry in incoming_shells:
		var shell_id: int = int(entry[0])
		var p: Vector2 = entry[1]
		seen_shells[shell_id] = true
		shell_targets[shell_id] = p
		if not visual_shells.has(shell_id):
			_create_shell(shell_id, p, int(entry[2]) if entry.size() > 2 else 0, float(entry[3]) if entry.size() > 3 else 2.1, bool(entry[4]) if entry.size() > 4 else false)
	for shell_id in visual_shells.keys():
		if not seen_shells.has(shell_id):
			visual_shells[shell_id].queue_free()
			visual_shells.erase(shell_id)
			shell_targets.erase(shell_id)
			shell_launches.erase(shell_id)
	var seen_bubbles: Dictionary = {}
	var incoming_bubbles: Array = snapshot.get("b", [])
	for entry in incoming_bubbles:
		var bid: int = int(entry[0])
		var bpos: Vector2 = entry[1]
		var bkind: String = str(entry[2])
		var is_mystery: bool = bool(entry[3]) if entry.size() > 3 else false
		seen_bubbles[bid] = true
		if not visual_bubbles.has(bid):
			_create_bubble(bid, bpos, bkind, is_mystery)
	for bid in visual_bubbles.keys():
		if not seen_bubbles.has(bid):
			if is_instance_valid(visual_bubbles[bid]["root"]):
				visual_bubbles[bid]["root"].queue_free()
			visual_bubbles.erase(bid)
	_update_hud()

@rpc("authority", "call_remote", "reliable")
func combat_event(kind: int, pos: Vector2, owner: int = 0) -> void:
	if is_dedicated:
		return
	var my_id: int = multiplayer.get_unique_id() if connected else 0
	var c: Color = Color("ffe6a0")
	var effect_size: float = 0.55
	var audio_key: String = "shoot"
	var height: float = 0.84
	if kind == 0:
		var muzzle: Vector3 = _rendered_muzzle(owner, Vector3(pos.x, 0.89, pos.y))
		pos = Vector2(muzzle.x, muzzle.z)
		height = muzzle.y
		if visual_tanks.has(owner) and visual_tanks[owner].has("barrel"):
			visual_tanks[owner]["barrel"].position.z = 0.28
		if owner == my_id:
			_add_camera_shake(0.11)
	elif kind == 1:
		c = Color("fff0c2")
		effect_size = 0.9
		audio_key = "impact"
		_spawn_sparks(pos, Color("ffd27d"), 4, height)
	elif kind == 2:
		c = Color("ff7049")
		effect_size = 2.7
		audio_key = "boom"
		_spawn_flash(pos, Color("fff3c4"), 1.6, height + 0.1)
		_spawn_sparks(pos, Color("ff934f"), 6, height)
		_add_camera_shake(0.32)
	elif kind == 3:
		c = Color("74f2ce")
		effect_size = 1.6
		audio_key = "impact"
		_spawn_sparks(pos, Color("a8ffec"), 5, 0.95)
	_spawn_flash(pos, c, effect_size, height)
	_play_sound(audio_key)

func _send_input() -> void:
	var keyboard_steer: float = Input.get_axis("tank_left", "tank_right")
	var keyboard_throttle: float = Input.get_axis("tank_reverse", "tank_forward")
	var drive: Vector2 = local_drive.get("value")
	var drive_intent := Vector2.ZERO
	var my_id: int = multiplayer.get_unique_id()
	var turret_cam: bool = _is_turret_camera()
	if targets.has(my_id):
		var drive_dir: Vector2 = _camera_relative_stick(drive, camera_yaw) if turret_cam else drive
		drive_intent = _directional_drive_intent(drive_dir, float(targets[my_id][1]))
	var throttle: float = clampf(keyboard_throttle + drive_intent.x, -1.0, 1.0)
	var steer: float = clampf(keyboard_steer + drive_intent.y, -1.0, 1.0)
	var analog_aim: Vector2 = local_aim.get("value")
	var arrows: Vector2 = Vector2(
		float(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT))),
		float(int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	)
	var aim: Vector2 = Vector2.ZERO
	if local_turret_initialized and local_aim_active:
		aim = Vector2(-sin(local_turret_yaw), -cos(local_turret_yaw))
	elif not turret_cam:
		if analog_aim.length_squared() > stick_deadzone * stick_deadzone:
			aim = analog_aim.normalized()
		elif arrows.length_squared() > 0.01:
			aim = arrows.normalized()
		elif not OS.has_feature("mobile") and mouse_aim_used:
			aim = _mouse_aim()
	if aim.length_squared() > 0.01:
		last_aim = aim
	# Server keeps the last turret angle if the aim stick returns to center.
	var fire: bool = _wants_fire()
	if not input_focused:
		throttle = 0.0
		steer = 0.0
		aim = Vector2.ZERO
		fire = false
	last_input = Vector2(throttle, steer)
	input_sequence += 1
	submit_input.rpc_id(1, throttle, steer, aim, fire, input_sequence)

func _wants_fire() -> bool:
	if not connected or not input_focused:
		return false
	# Finger ownership keeps firing at the last aim even inside the dead zone.
	var aiming_touch: bool = local_aim.is_visible_in_tree() and int(local_aim.get("touch_index")) != -1
	var firing: bool = aiming_touch or Input.is_action_pressed("tank_fire")
	if not OS.has_feature("mobile") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not local_drive.get("mouse_active") and not local_aim.get("mouse_active") and get_viewport().gui_get_hovered_control() == null:
		firing = true
	return firing

func _directional_drive_intent(stick: Vector2, hull_yaw: float) -> Vector2:
	# Point in map direction; send bounded throttle/steer intent to the server.
	var strength: float = clampf(stick.length(), 0.0, 1.0)
	if strength <= stick_deadzone:
		return Vector2.ZERO
	var desired_yaw: float = atan2(-stick.x, -stick.y)
	var error: float = angle_difference(hull_yaw, desired_yaw)
	var drive_sign: float = 1.0
	# Reverse when that reaches the direction with less hull rotation.
	if absf(error) > PI * 0.5:
		drive_sign = -1.0
		desired_yaw = wrapf(desired_yaw + PI, -PI, PI)
		error = angle_difference(hull_yaw, desired_yaw)
	var throttle: float = drive_sign * strength * maxf(0.0, cos(error))
	var steer: float = -clampf(error / (TURN_SPEED * 0.30), -1.0, 1.0)
	return Vector2(throttle, steer)

func _mouse_aim() -> Vector2:
	var my_id: int = multiplayer.get_unique_id()
	if not targets.has(my_id):
		return Vector2.ZERO
	var origin: Vector3 = camera.project_ray_origin(get_viewport().get_mouse_position())
	var direction: Vector3 = camera.project_ray_normal(get_viewport().get_mouse_position())
	if absf(direction.y) < 0.0001:
		var flat := Vector2(direction.x, direction.z)
		return flat.normalized() if flat.length_squared() > 0.0001 else Vector2.ZERO
	var t: float = (0.7 - origin.y) / direction.y
	if t <= 0.0:
		var flat := Vector2(direction.x, direction.z)
		return flat.normalized() if flat.length_squared() > 0.0001 else Vector2.ZERO
	var ground_hit: Vector3 = origin + direction * t
	var mine: Vector2 = targets[my_id][0]
	if visual_tanks.has(my_id):
		var rpos: Vector3 = visual_tanks[my_id]["root"].position
		mine = Vector2(rpos.x, rpos.z)
	return Vector2(ground_hit.x - mine.x, ground_hit.z - mine.y).normalized()

func _is_turret_camera() -> bool:
	return str(CAMERA_PRESETS[camera_preset_index].get("mode", "fixed")) == "turret"

func _camera_relative_stick(stick: Vector2, cam_yaw: float) -> Vector2:
	if stick == Vector2.ZERO:
		return Vector2.ZERO
	var c: float = cos(cam_yaw)
	var s: float = sin(cam_yaw)
	return Vector2(c * stick.x + s * stick.y, -s * stick.x + c * stick.y)

func _input(event: InputEvent) -> void:
	if is_dedicated or OS.has_feature("mobile") or not connected or not input_focused:
		return
	if (is_instance_valid(settings_panel) and settings_panel.visible) or (is_instance_valid(end_panel) and end_panel.visible):
		return
	if event is InputEventMouseMotion:
		if event.device == InputEvent.DEVICE_ID_EMULATION:
			return
		mouse_aim_used = true
		if _is_turret_camera() and not local_drive.get("mouse_active") and not local_aim.get("mouse_active"):
			pending_mouse_dx += event.relative.x

func _update_local_aim(delta: float, my_id: int) -> void:
	if not connected or not targets.has(my_id):
		pending_mouse_dx = 0.0
		return
	var my_data: Array = targets[my_id]
	if int(my_data[3]) <= 0:
		local_turret_yaw = float(my_data[2])
		local_turret_initialized = true
		local_aim_active = false
		pending_mouse_dx = 0.0
		return
	if not local_turret_initialized:
		local_turret_yaw = float(my_data[2])
		local_turret_initialized = true
	if not input_focused:
		pending_mouse_dx = 0.0
		return
	var analog_aim: Vector2 = local_aim.get("value")
	var arrows: Vector2 = Vector2(
		float(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT))),
		float(int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	)
	var active_aim: bool = false
	if _is_turret_camera():
		var turn_input: float = analog_aim.x if absf(analog_aim.x) > stick_deadzone else arrows.x
		if absf(turn_input) > 0.01:
			local_turret_yaw = wrapf(local_turret_yaw - turn_input * TURRET_CAM_AIM_SPEED * delta, -PI, PI)
			active_aim = true
		if absf(pending_mouse_dx) > 0.001:
			local_turret_yaw = wrapf(local_turret_yaw - pending_mouse_dx * MOUSE_TURRET_SENSITIVITY, -PI, PI)
			pending_mouse_dx = 0.0
			active_aim = true
		elif not OS.has_feature("mobile") and mouse_aim_used and not (is_instance_valid(settings_panel) and settings_panel.visible) and get_viewport().gui_get_hovered_control() == null:
			var vp_w: float = get_viewport().get_visible_rect().size.x
			if vp_w > 1.0:
				var mx: float = get_viewport().get_mouse_position().x / vp_w
				if mx < 0.08:
					var edge: float = clampf((0.08 - mx) / 0.08, 0.0, 1.0)
					local_turret_yaw = wrapf(local_turret_yaw + edge * TURRET_CAM_AIM_SPEED * delta, -PI, PI)
					active_aim = true
				elif mx > 0.92:
					var edge: float = clampf((mx - 0.92) / 0.08, 0.0, 1.0)
					local_turret_yaw = wrapf(local_turret_yaw - edge * TURRET_CAM_AIM_SPEED * delta, -PI, PI)
					active_aim = true
	else:
		pending_mouse_dx = 0.0
		var desired_aim := Vector2.ZERO
		if analog_aim.length_squared() > stick_deadzone * stick_deadzone:
			desired_aim = analog_aim.normalized()
		elif arrows.length_squared() > 0.01:
			desired_aim = arrows.normalized()
		elif not OS.has_feature("mobile") and mouse_aim_used:
			desired_aim = _mouse_aim()
		if desired_aim.length_squared() > 0.01:
			local_turret_yaw = lerp_angle(local_turret_yaw, atan2(-desired_aim.x, -desired_aim.y), 1.0 - exp(-24.0 * delta))
			active_aim = true
	if active_aim:
		local_aim_active = true
		last_aim = Vector2(-sin(local_turret_yaw), -cos(local_turret_yaw))

# ----------------------------- VISUALS ------------------------------

func _process(delta: float) -> void:
	if is_dedicated:
		return
	frame_ms = delta * 1000.0
	if connected:
		peak_frame_ms = maxf(peak_frame_ms, frame_ms)
	_update_debug()
	var my_id: int = multiplayer.get_unique_id() if connected else 0
	_update_local_aim(delta, my_id)
	var pos_weight: float = 1.0 - exp(-13.0 * delta)
	var hull_weight: float = 1.0 - exp(-16.0 * delta)
	var remote_turret_weight: float = 1.0 - exp(-12.0 * delta)
	for id in visual_tanks.keys():
		if not targets.has(id):
			continue
		var data: Array = targets[id]
		var v: Dictionary = visual_tanks[id]
		var root: Node3D = v["root"]
		var turret: Node3D = v["turret"]
		var target_pos: Vector2 = data[0]
		var target_height: float = -1.3 if int(data[3]) <= 0 else 0.38
		var target_3d: Vector3 = Vector3(target_pos.x, target_height, target_pos.y)
		root.position = root.position.lerp(target_3d, pos_weight)
		root.rotation.y = lerp_angle(root.rotation.y, float(data[1]), hull_weight)
		var cur_world_turret: float = float(turret_world_yaws.get(id, float(data[2])))
		if id == my_id and local_turret_initialized and local_aim_active and int(data[3]) > 0:
			cur_world_turret = lerp_angle(cur_world_turret, local_turret_yaw, 1.0 - exp(-35.0 * delta))
		else:
			cur_world_turret = lerp_angle(cur_world_turret, float(data[2]), remote_turret_weight)
			if id == my_id and local_turret_initialized and not local_aim_active:
				local_turret_yaw = cur_world_turret
		turret_world_yaws[id] = cur_world_turret
		turret.rotation.y = wrapf(cur_world_turret - root.rotation.y, -PI, PI)
		var bar: Label3D = v["health"]
		var alive: bool = int(data[3]) > 0
		var has_shield: bool = float(data[8]) > 0.0 and alive
		bar.text = "%d HP" % int(data[3]) if alive else "RESPAWNING"
		bar.modulate = Color("a2f3bd") if int(data[3]) > 35 else Color("ff8b79")
		root.visible = alive
		if has_shield:
			bar.text += " SHIELD"
		var shield_ring: MeshInstance3D = v["shield"]
		shield_ring.visible = has_shield
		if has_shield:
			shield_ring.rotation.y = wrapf(shield_ring.rotation.y + delta * 2.2, -PI, PI)
		var aim_guide: Node3D = v["aim_guide"]
		aim_guide.visible = aim_guide_enabled and alive and id == my_id
		if v.has("barrel"):
			var barrel: Node3D = v["barrel"]
			barrel.position.z = lerpf(barrel.position.z, 0.0, minf(1.0, delta * 14.0))
	bubble_anim_time += delta
	for b in visual_bubbles.values():
		var broot: Node3D = b["root"]
		broot.position.y = float(b["base_y"]) + sin(bubble_anim_time * 3.0 + float(b["phase"])) * 0.16
		b["ring"].rotation.y = wrapf(b["ring"].rotation.y + delta * 1.9, -PI, PI)
		b["orb"].rotation.y = wrapf(b["orb"].rotation.y - delta * 1.2, -PI, PI)
	for shell_id in visual_shells.keys():
		if not shell_targets.has(shell_id):
			continue
		var shot: Node3D = visual_shells[shell_id]
		var p: Vector2 = shell_targets[shell_id]
		var destination := Vector3(p.x, 0.9, p.y)
		var prev_pos: Vector3 = shot.position
		if shell_launches.has(shell_id):
			var launch: Dictionary = shell_launches[shell_id]
			launch["elapsed"] = float(launch["elapsed"]) + delta
			var weight: float = smoothstep(0.0, 0.10, float(launch["elapsed"]))
			shot.position = Vector3(launch["start"]).lerp(destination, weight)
			if float(launch["elapsed"]) >= 0.10:
				shell_launches.erase(shell_id)
		else:
			shot.position = shot.position.lerp(destination, minf(1.0, delta * 22.0))
		var step_dir: Vector3 = shot.position - prev_pos
		if Vector2(step_dir.x, step_dir.z).length_squared() > 0.0001:
			shot.rotation.y = atan2(-step_dir.x, -step_dir.z)
	camera_shake = maxf(0.0, camera_shake - delta * 1.8)
	var shake_vec := Vector3.ZERO
	if camera_shake_enabled and camera_shake > 0.001:
		shake_vec = Vector3(sin(bubble_anim_time * 55.0), cos(bubble_anim_time * 63.0), sin(bubble_anim_time * 47.0)) * camera_shake * 0.45
	if connected and targets.has(my_id) and visual_tanks.has(my_id):
		var rendered_tank: Node3D = visual_tanks[my_id]["root"]
		var rendered_turret: Node3D = visual_tanks[my_id]["turret"]
		var turret_world_yaw: float = wrapf(rendered_tank.rotation.y + rendered_turret.rotation.y, -PI, PI)
		var cam_preset: Dictionary = CAMERA_PRESETS[camera_preset_index]
		var cam_mode: String = str(cam_preset.get("mode", "fixed"))
		if cam_mode == "turret":
			camera_yaw = lerp_angle(camera_yaw, turret_world_yaw, 1.0 - exp(-9.0 * delta))
			var forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
			camera_follow_target = rendered_tank.position + forward * float(cam_preset["look_ahead"]) + Vector3(0.0, 0.7, 0.0)
			var desired_pos: Vector3 = rendered_tank.position - forward * float(cam_preset["back"]) + Vector3(0.0, float(cam_preset["height"]), 0.0)
			camera.position = desired_pos + shake_vec
			camera.look_at(camera_follow_target)
		elif cam_mode == "top_down":
			camera_yaw = 0.0
			var aim_forward := Vector3(-sin(turret_world_yaw), 0.0, -cos(turret_world_yaw))
			camera_look_offset = camera_look_offset.lerp(aim_forward * float(cam_preset["look_ahead"]), minf(1.0, delta * 5.0))
			camera_follow_target = rendered_tank.position + camera_look_offset
			camera.position = camera_follow_target + Vector3(cam_preset["offset"]) + shake_vec
			camera.look_at(camera_follow_target)
		else:
			camera_yaw = 0.0
			camera_look_offset = Vector3.ZERO
			camera_follow_target = rendered_tank.position
			camera.position = camera_follow_target + Vector3(cam_preset["offset"]) + shake_vec
			camera.look_at(camera_follow_target)

func _build_world() -> void:
	world_root = Node3D.new()
	world_root.name = "Arena"
	add_child(world_root)
	var span: float = ARENA_HALF * 2.0 + 2.0
	var ground: StandardMaterial3D = _material(Color("243638"))
	_make_cube(world_root, Vector3(span, 0.35, span), Vector3(0, -0.21, 0), ground)
	var lane_mat: StandardMaterial3D = _material(Color("2c4144"))
	_make_cube(world_root, Vector3(span - 4.0, 0.015, 7.6), Vector3(0, 0.008, 0), lane_mat)
	_make_cube(world_root, Vector3(7.6, 0.015, span - 4.0), Vector3(0, 0.009, 0), lane_mat)
	var plaza_mat: StandardMaterial3D = _material(Color("344e4f"))
	_make_cube(world_root, Vector3(11.0, 0.02, 11.0), Vector3(0, 0.012, 0), plaza_mat)
	var accent_line: StandardMaterial3D = _material(Color("c9a45c"))
	for side in [-5.5, 5.5]:
		_make_cube(world_root, Vector3(11.2, 0.03, 0.16), Vector3(0, 0.018, side), accent_line)
		_make_cube(world_root, Vector3(0.16, 0.03, 11.2), Vector3(side, 0.018, 0), accent_line)
	var line_mat: StandardMaterial3D = _material(Color("385457"))
	for coord in [-21.0, -14.0, -7.0, 7.0, 14.0, 21.0]:
		_make_cube(world_root, Vector3(0.06, 0.02, ARENA_HALF * 2.0 - 2.0), Vector3(coord, 0.014, 0), line_mat)
		_make_cube(world_root, Vector3(ARENA_HALF * 2.0 - 2.0, 0.02, 0.06), Vector3(0, 0.014, coord), line_mat)
	var wall_base: StandardMaterial3D = _material(Color("3b4d5a"))
	var wall_trim: StandardMaterial3D = _material(Color("688192"))
	var wall_offset: float = ARENA_HALF + 0.7
	for x in [-wall_offset, wall_offset]:
		_make_cube(world_root, Vector3(1.4, 2.2, span), Vector3(x, 0.95, 0), wall_base)
		_make_cube(world_root, Vector3(1.55, 0.28, span), Vector3(x, 2.15, 0), wall_trim)
	for z in [-wall_offset, wall_offset]:
		_make_cube(world_root, Vector3(span, 2.2, 1.4), Vector3(0, 0.95, z), wall_base)
		_make_cube(world_root, Vector3(span, 0.28, 1.55), Vector3(0, 2.15, z), wall_trim)
	var pillar_mat: StandardMaterial3D = _material(Color("526877"))
	for cx in [-wall_offset, wall_offset]:
		for cz in [-wall_offset, wall_offset]:
			_make_cube(world_root, Vector3(2.2, 2.8, 2.2), Vector3(cx, 1.25, cz), pillar_mat)
	var cover_body: StandardMaterial3D = _material(Color("9d9685"))
	var cover_cap: StandardMaterial3D = _material(Color("c4bba6"))
	var cover_band: StandardMaterial3D = _material(Color("46545d"))
	for box in COVER_BOXES:
		var cx: float = box.position.x + box.size.x * 0.5
		var cz: float = box.position.y + box.size.y * 0.5
		_make_cube(world_root, Vector3(box.size.x, 1.85, box.size.y), Vector3(cx, 0.90, cz), cover_body)
		_make_cube(world_root, Vector3(box.size.x + 0.08, 0.24, box.size.y + 0.08), Vector3(cx, 0.95, cz), cover_band)
		_make_cube(world_root, Vector3(maxf(0.4, box.size.x - 0.16), 0.22, maxf(0.4, box.size.y - 0.16)), Vector3(cx, 1.92, cz), cover_cap)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56, -32, 0)
	sun.light_color = Color("fff6e5")
	sun.light_energy = 1.22
	world_root.add_child(sun)
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("13222e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9ebcd0")
	env.ambient_light_energy = 0.88
	sky.environment = env
	world_root.add_child(sky)
	camera = Camera3D.new()
	camera.position = Vector3(0, 25, 17)
	camera.fov = 63.0
	camera.far = 190.0
	world_root.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true

func _material(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.86
	return mat

func _make_cube(parent: Node3D, cube_size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = cube_size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	parent.add_child(part)
	return part

func _prepare_tank_pool() -> void:
	for slot in range(MAX_CLIENTS):
		tank_pool.append(_build_tank_view(slot))

func _warm_tank_pool() -> void:
	connect_btn.disabled = true
	menu_status.text = "Preparing tank visuals..."
	# Draw all slot colors and label glyphs behind the menu before joining.
	for _frame in range(3):
		await get_tree().process_frame
	for view in tank_pool:
		var active_view: bool = int(view["peer"]) != 0
		view["root"].visible = active_view
		if not active_view:
			view["shield"].visible = false
			view["aim_guide"].visible = false
	connect_btn.disabled = false
	if menu_status.text == "Preparing tank visuals...":
		menu_status.text = "Solo practice is available; two players start a match."

func _create_tank(id: int, slot: int, initial: Vector2) -> void:
	var view: Dictionary = tank_pool[slot]
	view["peer"] = id
	view["root"].position = Vector3(initial.x, 0.38, initial.y)
	view["root"].visible = true
	view["tag"].text = "YOU" if id == multiplayer.get_unique_id() else "P%d" % (slot + 1)
	view["health"].text = "100 HP"
	visual_tanks[id] = view

func _release_tank(id: int) -> void:
	var view: Dictionary = visual_tanks[id]
	view["root"].visible = false
	view["shield"].visible = false
	view["aim_guide"].visible = false
	view["peer"] = 0
	visual_tanks.erase(id)
	targets.erase(id)
	turret_world_yaws.erase(id)

func _build_tank_view(slot: int) -> Dictionary:
	var root := Node3D.new()
	root.name = "TankSlot_%d" % slot
	var initial := Vector2(-6.0 + float(slot) * 1.7, 0.0)
	root.position = Vector3(initial.x, 0.38, initial.y)
	world_root.add_child(root)
	var c: Color = COLORS[slot % COLORS.size()]
	var body_mat: StandardMaterial3D = _material(c)
	var trim_mat: StandardMaterial3D = _material(c.darkened(0.24))
	var track_mat: StandardMaterial3D = _material(Color("1b2831"))
	var metal_mat: StandardMaterial3D = _material(Color("63747c"))
	_make_cube(root, Vector3(1.65, 0.56, 2.24), Vector3(0, -0.02, 0), body_mat)
	var glacis: MeshInstance3D = _make_cube(root, Vector3(1.48, 0.24, 0.62), Vector3(0, 0.22, -0.82), trim_mat)
	glacis.rotation_degrees.x = 18.0
	_make_cube(root, Vector3(0.45, 0.54, 2.52), Vector3(-0.96, -0.08, 0.0), track_mat)
	_make_cube(root, Vector3(0.45, 0.54, 2.52), Vector3(0.96, -0.08, 0.0), track_mat)
	_make_cube(root, Vector3(0.48, 0.10, 2.40), Vector3(-0.96, 0.23, 0.0), trim_mat)
	_make_cube(root, Vector3(0.48, 0.10, 2.40), Vector3(0.96, 0.23, 0.0), trim_mat)
	_make_cube(root, Vector3(1.10, 0.14, 0.42), Vector3(0, 0.24, 0.80), track_mat)
	_make_cube(root, Vector3(0.18, 0.18, 0.26), Vector3(-0.42, 0.08, 1.15), metal_mat)
	_make_cube(root, Vector3(0.18, 0.18, 0.26), Vector3(0.42, 0.08, 1.15), metal_mat)
	_make_cube(root, Vector3(0.05, 0.85, 0.05), Vector3(0.68, 0.65, 0.92), metal_mat)
	var turret := Node3D.new()
	turret.position.y = 0.50
	root.add_child(turret)
	var turret_mesh := CylinderMesh.new()
	turret_mesh.top_radius = 0.52
	turret_mesh.bottom_radius = 0.74
	turret_mesh.height = 0.42
	var dome := MeshInstance3D.new()
	dome.mesh = turret_mesh
	dome.material_override = body_mat
	turret.add_child(dome)
	_make_cube(turret, Vector3(0.44, 0.14, 0.44), Vector3(-0.14, 0.24, 0.14), trim_mat)
	var barrel := Node3D.new()
	barrel.name = "Barrel"
	turret.add_child(barrel)
	_make_cube(barrel, Vector3(0.32, 0.30, 0.42), Vector3(0, 0.0, -0.58), trim_mat)
	_make_cube(barrel, Vector3(0.22, 0.22, 1.56), Vector3(0, 0.0, -1.04), metal_mat)
	_make_cube(barrel, Vector3(0.32, 0.32, 0.36), Vector3(0, 0.0, -1.78), track_mat)
	var aim_guide := Node3D.new()
	aim_guide.name = "AimGuide"
	turret.add_child(aim_guide)
	var aim_mat := StandardMaterial3D.new()
	aim_mat.albedo_color = Color(1.0, 0.94, 0.65, 0.58)
	aim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for z_offset in [-3.4, -5.6, -7.8]:
		_make_cube(aim_guide, Vector3(0.09, 0.03, 0.9), Vector3(0, -0.10, z_offset), aim_mat)
	_make_cube(aim_guide, Vector3(0.20, 0.04, 0.20), Vector3(0, -0.10, -9.6), aim_mat)
	var shield_mesh := TorusMesh.new()
	shield_mesh.inner_radius = 1.24
	shield_mesh.outer_radius = 1.44
	shield_mesh.rings = 24
	shield_mesh.ring_segments = 12
	var shield_mat := StandardMaterial3D.new()
	shield_mat.albedo_color = Color(0.42, 0.90, 1.0, 0.56)
	shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shield_ring := MeshInstance3D.new()
	shield_ring.name = "ShieldRing"
	shield_ring.mesh = shield_mesh
	shield_ring.material_override = shield_mat
	shield_ring.position = Vector3(0, 0.16, 0)
	root.add_child(shield_ring)
	var nametag := Label3D.new()
	nametag.text = "YOU P1 P2 P3 P4 P5 P6 P7 P8"
	nametag.font_size = 42
	nametag.pixel_size = 0.011
	nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nametag.position.y = 1.75
	root.add_child(nametag)
	var health := Label3D.new()
	health.text = "0123456789 HP SHIELD RESPAWNING"
	health.font_size = 32
	health.pixel_size = 0.011
	health.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health.position.y = 1.29
	root.add_child(health)
	return {"root": root, "turret": turret, "barrel": barrel, "health": health, "tag": nametag, "shield": shield_ring, "aim_guide": aim_guide, "peer": 0}

func _rendered_muzzle(owner: int, fallback: Vector3) -> Vector3:
	if not visual_tanks.has(owner) or not targets.has(owner) or int(targets[owner][3]) <= 0:
		return fallback
	# Turret-local barrel cap reaches 1.90 units; use the actually rendered pose.
	var turret: Node3D = visual_tanks[owner]["turret"]
	return turret.global_transform * Vector3(0, 0, -1.90)

func _create_shell(id: int, p: Vector2, owner: int = 0, age: float = 2.1, powered: bool = false) -> void:
	var shot := Node3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.25 if powered else 0.20
	core_mesh.height = 0.50 if powered else 0.40
	var core := MeshInstance3D.new()
	core.mesh = core_mesh
	var core_color: Color = Color("ff8a3d") if powered else Color("fff2ad")
	var m: StandardMaterial3D = _material(core_color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = m
	shot.add_child(core)
	var tail_mat: StandardMaterial3D = _material(Color(core_color.r, core_color.g, core_color.b, 0.55))
	tail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_make_cube(shot, Vector3(0.14 if powered else 0.10, 0.14 if powered else 0.10, 1.25 if powered else 0.90), Vector3(0, 0, 0.55), tail_mat)
	shot.position = Vector3(p.x, 0.9, p.y)
	world_root.add_child(shot)
	# Older shells seen on join/reconnect already belong along their path.
	if age <= 0.20 and visual_tanks.has(owner) and targets.has(owner) and int(targets[owner][3]) > 0:
		shot.position = _rendered_muzzle(owner, shot.position)
		shell_launches[id] = {"start": shot.position, "elapsed": 0.0}
	visual_shells[id] = shot

func _create_bubble(id: int, p: Vector2, kind: String, is_mystery: bool) -> void:
	var meta_key: String = "mystery" if is_mystery else kind
	var meta: Dictionary = BUBBLE_META.get(meta_key, BUBBLE_META["mystery"])
	var col: Color = meta["color"]
	var root := Node3D.new()
	root.position = Vector3(p.x, 1.05, p.y)
	world_root.add_child(root)
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.62
	orb_mesh.height = 1.24
	var orb := MeshInstance3D.new()
	orb.mesh = orb_mesh
	var orb_mat: StandardMaterial3D = _material(Color(col.r, col.g, col.b, 0.72))
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb.material_override = orb_mat
	root.add_child(orb)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.78
	ring_mesh.outer_radius = 0.92
	ring_mesh.rings = 20
	ring_mesh.ring_segments = 10
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	var ring_mat: StandardMaterial3D = _material(Color(col.r, col.g, col.b, 0.85))
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = ring_mat
	root.add_child(ring)
	var lbl := Label3D.new()
	lbl.text = str(meta["label"])
	lbl.font_size = 48 if is_mystery else 34
	lbl.pixel_size = 0.013
	lbl.modulate = col.lightened(0.25)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position.y = 1.15
	root.add_child(lbl)
	visual_bubbles[id] = {"root": root, "orb": orb, "ring": ring, "label": lbl, "base_y": 1.05, "phase": float(id) * 1.1}

func _spawn_sparks(p: Vector2, color: Color, count: int, height: float = 0.84) -> void:
	for i in range(count):
		var angle: float = TAU * float(i) / float(maxi(1, count)) + float(i) * 0.37
		var spark := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.18, 0.18, 0.18)
		spark.mesh = mesh
		var m: StandardMaterial3D = _material(color)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		spark.material_override = m
		spark.position = Vector3(p.x, height, p.y)
		world_root.add_child(spark)
		var dest := Vector3(p.x + cos(angle) * 1.9, height + 0.7, p.y + sin(angle) * 1.9)
		var tween := create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "position", dest, 0.24)
		tween.tween_property(spark, "scale", Vector3.ONE * 0.1, 0.24)
		var clear_color: Color = color
		clear_color.a = 0.0
		tween.tween_property(m, "albedo_color", clear_color, 0.24)
		tween.finished.connect(spark.queue_free)

func _add_camera_shake(amount: float) -> void:
	if camera_shake_enabled:
		camera_shake = minf(0.45, camera_shake + amount)

func _spawn_flash(p: Vector2, color: Color, final_size: float, height: float = 0.84) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.38
	mesh.height = 0.76
	var effect := MeshInstance3D.new()
	effect.mesh = mesh
	var m: StandardMaterial3D = _material(color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	effect.material_override = m
	effect.position = Vector3(p.x, height, p.y)
	effect.scale = Vector3.ONE * 0.3
	world_root.add_child(effect)
	var tween := create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE * final_size, 0.24)
	var clear_color: Color = color
	clear_color.a = 0.0
	tween.tween_property(m, "albedo_color", clear_color, 0.24)
	tween.finished.connect(effect.queue_free)

func _play_sound(sound_name: String) -> void:
	if not sound_enabled or not sound_cache.has(sound_name) or sound_cache[sound_name] == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = sound_cache[sound_name]
	player.volume_db = -6.0
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()

# ----------------------------- INTERFACE ------------------------------

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var screen := Control.new()
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	screen.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(screen)

	menu_panel = PanelContainer.new()
	menu_panel.position = Vector2(32, 27)
	menu_panel.custom_minimum_size = Vector2(440, 0)
	menu_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.12, 0.18, 0.94)))
	screen.add_child(menu_panel)
	var menu := VBoxContainer.new()
	menu.add_theme_constant_override("separation", 10)
	menu_panel.add_child(menu)
	menu.add_child(_make_label("LBPLAYGROUND / LBTANKS", 30, Color("ffcf70")))
	menu.add_child(_make_label("LABUDOVO BRDO | ONLINE BATTLE v0.4", 16, Color("b1c6d5")))
	var server_choices := HBoxContainer.new()
	server_choices.add_theme_constant_override("separation", 10)
	menu.add_child(server_choices)
	server_online_btn = Button.new()
	server_online_btn.text = "ONLINE (VPS)"
	server_online_btn.custom_minimum_size = Vector2(185, 42)
	server_online_btn.pressed.connect(_select_server.bind(DEFAULT_SERVER))
	server_choices.add_child(server_online_btn)
	server_local_btn = Button.new()
	server_local_btn.text = "LOCAL / LAN"
	server_local_btn.custom_minimum_size = Vector2(185, 42)
	var local_address: String = "192.168.137.1" if OS.has_feature("android") else "127.0.0.1"
	server_local_btn.pressed.connect(_select_server.bind(local_address))
	server_choices.add_child(server_local_btn)
	menu.add_child(_make_label("Server IP (editable)", 16, Color.WHITE))
	server_field = LineEdit.new()
	server_field.text = DEFAULT_SERVER
	server_field.placeholder_text = "Server IP or hostname"
	server_field.virtual_keyboard_enabled = true
	server_field.select_all_on_focus = true
	server_field.clear_button_enabled = true
	server_field.custom_minimum_size = Vector2(380, 48)
	menu.add_child(server_field)
	connect_btn = Button.new()
	connect_btn.text = "CONNECT TO SERVER"
	connect_btn.custom_minimum_size.y = 56
	connect_btn.pressed.connect(_connect_or_disconnect)
	menu.add_child(connect_btn)
	menu_status = _make_label("Solo practice is available; two players start a match.", 17, Color("c5d6df"))
	menu.add_child(menu_status)
	menu.add_child(_make_label("W/S throttle | A/D turn | mouse aim | click/Space fire\nAndroid: left stick = move direction; hold right stick = aim + fire; release = stop", 15, Color("adc0c7")))

	hud = Control.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.visible = false
	screen.add_child(hud)
	hud_safe = Control.new()
	hud_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_safe.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.add_child(hud_safe)
	var top := PanelContainer.new()
	top.position = Vector2(20, 14)
	top.custom_minimum_size = Vector2(330, 0)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.12, 0.19, 0.85)))
	hud_safe.add_child(top)
	var left_info := VBoxContainer.new()
	left_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_info.add_theme_constant_override("separation", 5)
	top.add_child(left_info)
	left_info.add_child(_make_label("LBTANKS  |  FIRST TO 5", 19, Color("ffcf70")))
	match_label = _make_label("Waiting for players", 18, Color("d7e5e8"))
	left_info.add_child(match_label)
	health_label = _make_label("100 HP", 26, Color("9bf3bd"))
	left_info.add_child(health_label)
	health_bar = ProgressBar.new()
	health_bar.custom_minimum_size = Vector2(0, 12)
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar.show_percentage = false
	health_bar.value = 100
	var bar_bg := StyleBoxFlat.new()
	bar_bg.bg_color = Color("253844")
	health_bar.add_theme_stylebox_override("background", bar_bg)
	var bar_fill := StyleBoxFlat.new()
	bar_fill.bg_color = Color("9bf3bd")
	health_bar.add_theme_stylebox_override("fill", bar_fill)
	left_info.add_child(health_bar)
	effect_label = _make_label("", 16, Color("ffd859"))
	effect_label.visible = false
	left_info.add_child(effect_label)
	connection_label = _make_label("Connected | measuring ping...", 15, Color("b1c6d5"))
	left_info.add_child(connection_label)

	var scores := PanelContainer.new()
	scores.anchor_left = 0.5
	scores.anchor_right = 0.5
	scores.offset_left = -190.0
	scores.offset_right = 190.0
	scores.offset_top = 14.0
	scores.custom_minimum_size = Vector2(380, 0)
	scores.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scores.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.12, 0.19, 0.77)))
	hud_safe.add_child(scores)
	var score_info := VBoxContainer.new()
	score_info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	scores.add_child(score_info)
	timer_label = _make_label("05:00", 24, Color.WHITE)
	score_info.add_child(timer_label)
	scoreboard = _make_label("", 17, Color("eff5f5"))
	score_info.add_child(scoreboard)

	settings_button = Button.new()
	settings_button.text = "SETTINGS"
	settings_button.toggle_mode = true
	settings_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	settings_button.offset_left = -190
	settings_button.offset_right = -20
	settings_button.offset_top = 84
	settings_button.offset_bottom = 136
	settings_button.focus_mode = Control.FOCUS_NONE
	hud_safe.add_child(settings_button)

	debug_button = Button.new()
	debug_button.text = "DEBUG"
	debug_button.toggle_mode = true
	debug_button.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	debug_button.offset_left = -190
	debug_button.offset_right = -20
	debug_button.offset_top = 148
	debug_button.offset_bottom = 200
	debug_button.focus_mode = Control.FOCUS_NONE
	hud_safe.add_child(debug_button)
	debug_panel = PanelContainer.new()
	debug_panel.position = Vector2(20, 250)
	debug_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	debug_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.03, 0.08, 0.13, 0.93)))
	debug_panel.visible = false
	hud_safe.add_child(debug_panel)
	debug_label = _make_label("", 14, Color("b1c6d5"))
	debug_panel.add_child(debug_label)
	debug_button.toggled.connect(func(enabled: bool) -> void:
		debug_panel.visible = enabled
		debug_button.text = "HIDE DEBUG" if enabled else "DEBUG"
	)

	disconnect_btn = Button.new()
	disconnect_btn.text = "LEAVE SERVER"
	disconnect_btn.anchor_left = 1.0
	disconnect_btn.anchor_right = 1.0
	disconnect_btn.offset_left = -190.0
	disconnect_btn.offset_right = -20.0
	disconnect_btn.offset_top = 20.0
	disconnect_btn.offset_bottom = 72.0
	disconnect_btn.pressed.connect(_connect_or_disconnect)
	hud_safe.add_child(disconnect_btn)

	var joystick_script: Script = load("res://scripts/virtual_stick.gd")
	local_drive = Control.new()
	local_drive.set_script(joystick_script)
	local_drive.anchor_top = 1.0
	local_drive.anchor_bottom = 1.0
	local_drive.offset_left = 25.0
	local_drive.offset_right = 215.0
	local_drive.offset_top = -210.0
	local_drive.offset_bottom = -20.0
	hud_safe.add_child(local_drive)
	var drive_hint := _make_label("MOVE", 17, Color("f0f4ec"))
	drive_hint.anchor_top = 1.0
	drive_hint.anchor_bottom = 1.0
	drive_hint.offset_left = 94.0
	drive_hint.offset_right = 184.0
	drive_hint.offset_top = -237.0
	drive_hint.offset_bottom = -207.0
	drive_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_safe.add_child(drive_hint)

	local_aim = Control.new()
	local_aim.set_script(joystick_script)
	local_aim.anchor_left = 1.0
	local_aim.anchor_top = 1.0
	local_aim.anchor_right = 1.0
	local_aim.anchor_bottom = 1.0
	local_aim.offset_left = -215.0
	local_aim.offset_right = -25.0
	local_aim.offset_top = -210.0
	local_aim.offset_bottom = -20.0
	hud_safe.add_child(local_aim)
	var aim_hint := _make_label("AIM + FIRE", 17, Color("f0f4ec"))
	aim_hint.anchor_left = 1.0
	aim_hint.anchor_right = 1.0
	aim_hint.anchor_top = 1.0
	aim_hint.anchor_bottom = 1.0
	aim_hint.offset_left = -170.0
	aim_hint.offset_right = -30.0
	aim_hint.offset_top = -239.0
	aim_hint.offset_bottom = -210.0
	aim_hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_safe.add_child(aim_hint)

	settings_panel = PanelContainer.new()
	settings_panel.set_anchors_preset(Control.PRESET_CENTER)
	settings_panel.offset_left = -210
	settings_panel.offset_top = -205
	settings_panel.offset_right = 210
	settings_panel.offset_bottom = 205
	settings_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	settings_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.05, 0.11, 0.17, 0.96)))
	settings_panel.visible = false
	hud_safe.add_child(settings_panel)
	var settings_stack := VBoxContainer.new()
	settings_stack.add_theme_constant_override("separation", 12)
	settings_panel.add_child(settings_stack)
	var settings_title := _make_label("SETTINGS", 24, Color("ffcf70"))
	settings_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	settings_stack.add_child(settings_title)
	camera_mode_btn = Button.new()
	camera_mode_btn.custom_minimum_size.y = 48
	camera_mode_btn.focus_mode = Control.FOCUS_NONE
	camera_mode_btn.pressed.connect(_cycle_camera_preset)
	settings_stack.add_child(camera_mode_btn)
	sound_toggle_btn = Button.new()
	sound_toggle_btn.custom_minimum_size.y = 48
	sound_toggle_btn.focus_mode = Control.FOCUS_NONE
	sound_toggle_btn.pressed.connect(_toggle_sound)
	settings_stack.add_child(sound_toggle_btn)
	aim_guide_btn = Button.new()
	aim_guide_btn.custom_minimum_size.y = 48
	aim_guide_btn.focus_mode = Control.FOCUS_NONE
	aim_guide_btn.pressed.connect(_toggle_aim_guide)
	settings_stack.add_child(aim_guide_btn)
	deadzone_btn = Button.new()
	deadzone_btn.custom_minimum_size.y = 48
	deadzone_btn.focus_mode = Control.FOCUS_NONE
	deadzone_btn.pressed.connect(_cycle_deadzone)
	settings_stack.add_child(deadzone_btn)
	shake_toggle_btn = Button.new()
	shake_toggle_btn.custom_minimum_size.y = 48
	shake_toggle_btn.focus_mode = Control.FOCUS_NONE
	shake_toggle_btn.pressed.connect(_toggle_shake)
	settings_stack.add_child(shake_toggle_btn)
	var close_settings_btn := Button.new()
	close_settings_btn.text = "CLOSE"
	close_settings_btn.custom_minimum_size.y = 48
	close_settings_btn.focus_mode = Control.FOCUS_NONE
	close_settings_btn.pressed.connect(func() -> void: settings_button.button_pressed = false)
	settings_stack.add_child(close_settings_btn)
	settings_button.toggled.connect(func(enabled: bool) -> void:
		settings_panel.visible = enabled
		settings_button.text = "CLOSE SETTINGS" if enabled else "SETTINGS"
		if enabled:
			_clear_controls()
	)

	end_panel = PanelContainer.new()
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.offset_left = -220
	end_panel.offset_top = -135
	end_panel.offset_right = 220
	end_panel.offset_bottom = 135
	end_panel.add_theme_stylebox_override("panel", _panel_style(Color(0.06, 0.12, 0.19, 0.95)))
	end_panel.visible = false
	hud_safe.add_child(end_panel)
	var end_stack := VBoxContainer.new()
	end_stack.add_theme_constant_override("separation", 20)
	end_panel.add_child(end_stack)
	result_label = _make_label("ROUND OVER", 26, Color("ffcf70"))
	result_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_stack.add_child(result_label)
	rematch_btn = Button.new()
	rematch_btn.text = "VOTE REMATCH"
	rematch_btn.custom_minimum_size.y = 56
	rematch_btn.pressed.connect(_vote_rematch)
	end_stack.add_child(rematch_btn)

func _panel_style(bg: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.corner_radius_top_left = 15
	style.corner_radius_top_right = 15
	style.corner_radius_bottom_left = 15
	style.corner_radius_bottom_right = 15
	style.content_margin_left = 18
	style.content_margin_right = 18
	style.content_margin_top = 14
	style.content_margin_bottom = 14
	return style

func _make_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label

func _vote_rematch() -> void:
	if not connected or my_vote:
		return
	my_vote = true
	rematch_btn.disabled = true
	rematch_btn.text = "VOTE SENT"
	request_rematch.rpc_id(1, int(current_result.get("round", -1)))

func _update_hud() -> void:
	if not connected or current_result.is_empty():
		return
	var players_data: Dictionary = current_result.get("p", {})
	var is_active: bool = current_result.get("active", false)
	var is_done: bool = current_result.get("finished", false)
	var remain: int = int(ceilf(float(current_result.get("time", ROUND_LENGTH))))
	timer_label.text = "%02d:%02d" % [floori(float(remain) / 60.0), remain % 60]
	if not is_active and not is_done:
		timer_label.text = "TIMER PAUSED"
	var my_id: int = multiplayer.get_unique_id()
	if players_data.has(my_id):
		var mine: Array = players_data[my_id]
		health_label.text = "%d HP" % int(mine[3])
		if int(mine[3]) <= 0 and not is_done:
			health_label.text = "RESPAWN IN %.1f s" % maxf(float(mine[7]), 0.0)
		elif int(mine[3]) > 0 and float(mine[8]) > 0:
			health_label.text += " | SHIELD"
		health_bar.value = int(mine[3])
		var fill: StyleBoxFlat = health_bar.get_theme_stylebox("fill") as StyleBoxFlat
		fill.bg_color = Color("9bf3bd") if int(mine[3]) > 35 else Color("ff9d91")
		health_label.add_theme_color_override("font_color", Color("9bf3bd") if int(mine[3]) > 35 else Color("ff9d91"))
		var active_fx: String = str(mine[12]) if mine.size() > 12 else ""
		var active_fx_t: float = float(mine[13]) if mine.size() > 13 else 0.0
		if not active_fx.is_empty() and active_fx_t > 0.0 and int(mine[3]) > 0:
			var meta: Dictionary = BUBBLE_META.get(active_fx, BUBBLE_META["mystery"])
			effect_label.text = "%s  %.1fs" % [str(meta["hud"]), active_fx_t]
			effect_label.add_theme_color_override("font_color", meta["color"])
			effect_label.visible = true
		else:
			effect_label.visible = false
	else:
		health_label.text = "Joining the arena..."
		health_bar.value = 0
		effect_label.visible = false
	var lines: Array[String] = []
	for id in players_data.keys():
		var entry: Array = players_data[id]
		var caption: String = "YOU" if int(id) == my_id else "P%d" % (int(entry[6]) + 1)
		lines.append("%s  %d/%d  (%d D)" % [caption, int(entry[4]), SCORE_TO_WIN, int(entry[5])])
	var rows: Array[String] = []
	for i in range(0, lines.size(), 2):
		rows.append(lines[i] + ("    |    " + lines[i + 1] if i + 1 < lines.size() else ""))
	scoreboard.text = "\n".join(rows)
	if is_done:
		match_label.text = "MATCH FINISHED"
		end_panel.visible = true
		var win_id: int = int(current_result.get("winner", 0))
		var title: String = "DRAW"
		if win_id == my_id:
			title = "VICTORY!"
		elif win_id != 0:
			title = "P%d WINS" % (int(players_data[win_id][6]) + 1) if players_data.has(win_id) else "OPPONENT WINS"
		result_label.text = "%s\nRematch votes: %d / %d" % [title, int(current_result.get("votes", 0)), players_data.size()]
		rematch_btn.disabled = my_vote
		rematch_btn.text = "VOTE SENT" if my_vote else "VOTE REMATCH"
	elif is_active:
		match_label.text = "BATTLE IN PROGRESS"
		end_panel.visible = false
		my_vote = false
	else:
		match_label.text = "SOLO PRACTICE (%d/%d)" % [players_data.size(), MAX_CLIENTS]
		end_panel.visible = false
		my_vote = false

func _clear_controls() -> void:
	if is_instance_valid(local_drive):
		local_drive.call("reset")
	if is_instance_valid(local_aim):
		local_aim.call("reset")

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT:
		input_focused = false
		_clear_controls()
	elif what == NOTIFICATION_APPLICATION_FOCUS_IN:
		input_focused = true

@rpc("any_peer", "call_remote", "unreliable", 3)
func probe_ping(sent_ms: int) -> void:
	if is_dedicated and players.has(multiplayer.get_remote_sender_id()):
		pong.rpc_id(multiplayer.get_remote_sender_id(), sent_ms)

@rpc("authority", "call_remote", "unreliable", 3)
func pong(sent_ms: int) -> void:
	ping_ms = Time.get_ticks_msec() - sent_ms

@rpc("any_peer", "call_remote", "reliable", 4)
func hello_client(client_proto: int) -> void:
	if not is_dedicated or not multiplayer.is_server():
		return
	var id: int = multiplayer.get_remote_sender_id()
	if client_proto != PROTOCOL_VERSION:
		print("PROTO_MISMATCH peer=%d client=%d server=%d" % [id, client_proto, PROTOCOL_VERSION])
		protocol_mismatch.rpc_id(id, PROTOCOL_VERSION)
		var enet: ENetMultiplayerPeer = multiplayer.multiplayer_peer as ENetMultiplayerPeer
		if enet != null:
			enet.disconnect_peer(id)

@rpc("authority", "call_remote", "reliable", 4)
func protocol_mismatch(server_proto: int) -> void:
	if is_dedicated:
		return
	_reset_connection("Version mismatch (client v%d, server v%d). Update LBTanks." % [PROTOCOL_VERSION, server_proto])

func _update_debug() -> void:
	if not connected:
		return
	connection_label.text = "Connected | %s | %d/%d players" % ["%d ms" % ping_ms if ping_ms >= 0 else "ping...", targets.size(), MAX_CLIENTS]
	if not debug_panel.visible:
		return
	var mine: Array = targets.get(multiplayer.get_unique_id(), [])
	var ack: int = int(mine[9]) if mine.size() > 9 else -1
	var accepted := Vector2(float(mine[10]), float(mine[11])) if mine.size() > 11 else Vector2.ZERO
	debug_label.text = "CONNECTED peer=%d UDP %d | ping %d ms | players %d\nInput T/S %.2f / %.2f | sent %d ack %d\nServer T/S %.2f / %.2f | snapshot age %d ms" % [multiplayer.get_unique_id(), PORT, ping_ms, targets.size(), last_input.x, last_input.y, input_sequence, ack, accepted.x, accepted.y, Time.get_ticks_msec() - last_snapshot_ms]

	debug_label.text += "\nRound %d | state %d | reliable updates %d" % [int(current_result.get("round", 0)), last_state_serial, lifecycle_count]
	debug_label.text += "\nFPS %d | frame %.1f ms max %.1f\nSnapshots %d | gap max %d ms | update max %.2f ms" % [Engine.get_frames_per_second(), frame_ms, peak_frame_ms, snapshot_count, peak_snapshot_gap_ms, float(peak_snapshot_work_us) / 1000.0]

func _configure_input() -> void:
	var bindings: Dictionary = {"tank_forward": KEY_W, "tank_reverse": KEY_S, "tank_left": KEY_A, "tank_right": KEY_D, "tank_fire": KEY_SPACE}
	for action in bindings:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
			var key := InputEventKey.new()
			key.physical_keycode = bindings[action]
			InputMap.action_add_event(action, key)

func _load_settings() -> void:
	if is_dedicated:
		return
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	camera_preset_index = clampi(int(cfg.get_value("camera", "preset", 0)), 0, CAMERA_PRESETS.size() - 1)
	sound_enabled = bool(cfg.get_value("audio", "sound_enabled", true))
	aim_guide_enabled = bool(cfg.get_value("visuals", "aim_guide_enabled", true))
	camera_shake_enabled = bool(cfg.get_value("visuals", "camera_shake_enabled", true))
	stick_deadzone = clampf(float(cfg.get_value("controls", "stick_deadzone", 0.12)), 0.06, 0.25)

func _save_settings() -> void:
	if is_dedicated:
		return
	var cfg := ConfigFile.new()
	cfg.set_value("camera", "preset", camera_preset_index)
	cfg.set_value("audio", "sound_enabled", sound_enabled)
	cfg.set_value("visuals", "aim_guide_enabled", aim_guide_enabled)
	cfg.set_value("visuals", "camera_shake_enabled", camera_shake_enabled)
	cfg.set_value("controls", "stick_deadzone", stick_deadzone)
	cfg.save(SETTINGS_PATH)

func _apply_settings() -> void:
	var cam_preset: Dictionary = CAMERA_PRESETS[camera_preset_index]
	if is_instance_valid(camera):
		camera.fov = float(cam_preset["fov"])
		if not connected:
			var menu_offset: Vector3 = Vector3(cam_preset["offset"]) if cam_preset.has("offset") else Vector3(0.0, float(cam_preset["height"]), float(cam_preset["back"]))
			camera.position = menu_offset
			camera.look_at(Vector3.ZERO)
		elif str(cam_preset.get("mode", "fixed")) == "turret":
			var my_id: int = multiplayer.get_unique_id()
			if visual_tanks.has(my_id):
				var tank_root: Node3D = visual_tanks[my_id]["root"]
				var tank_turret: Node3D = visual_tanks[my_id]["turret"]
				camera_yaw = wrapf(tank_root.rotation.y + tank_turret.rotation.y, -PI, PI)
				var forward := Vector3(-sin(camera_yaw), 0.0, -cos(camera_yaw))
				camera.position = tank_root.position - forward * float(cam_preset["back"]) + Vector3(0.0, float(cam_preset["height"]), 0.0)
				camera.look_at(tank_root.position + forward * float(cam_preset["look_ahead"]) + Vector3(0.0, 0.7, 0.0))
	if is_instance_valid(local_drive):
		local_drive.call("set_deadzone", stick_deadzone)
	if is_instance_valid(local_aim):
		local_aim.call("set_deadzone", stick_deadzone)
	if is_instance_valid(camera_mode_btn):
		camera_mode_btn.text = "CAMERA: %s" % str(cam_preset["name"])
	if is_instance_valid(sound_toggle_btn):
		sound_toggle_btn.text = "SOUND: %s" % ("ON" if sound_enabled else "OFF")
	if is_instance_valid(aim_guide_btn):
		aim_guide_btn.text = "AIM GUIDE: %s" % ("ON" if aim_guide_enabled else "OFF")
	if is_instance_valid(deadzone_btn):
		deadzone_btn.text = "DEADZONE: %s" % _deadzone_label()
	if is_instance_valid(shake_toggle_btn):
		shake_toggle_btn.text = "CAMERA SHAKE: %s" % ("ON" if camera_shake_enabled else "OFF")

func _deadzone_label() -> String:
	for preset in DEADZONE_PRESETS:
		if absf(float(preset["value"]) - stick_deadzone) < 0.015:
			return str(preset["name"])
	return "%d%%" % int(round(stick_deadzone * 100.0))

func _cycle_camera_preset() -> void:
	camera_preset_index = (camera_preset_index + 1) % CAMERA_PRESETS.size()
	_apply_settings()
	_save_settings()

func _toggle_sound() -> void:
	sound_enabled = not sound_enabled
	_apply_settings()
	_save_settings()

func _toggle_aim_guide() -> void:
	aim_guide_enabled = not aim_guide_enabled
	_apply_settings()
	_save_settings()

func _toggle_shake() -> void:
	camera_shake_enabled = not camera_shake_enabled
	if not camera_shake_enabled:
		camera_shake = 0.0
	_apply_settings()
	_save_settings()

func _cycle_deadzone() -> void:
	var next_index: int = 0
	for i in range(DEADZONE_PRESETS.size()):
		if absf(float(DEADZONE_PRESETS[i]["value"]) - stick_deadzone) < 0.015:
			next_index = (i + 1) % DEADZONE_PRESETS.size()
			break
	stick_deadzone = float(DEADZONE_PRESETS[next_index]["value"])
	_apply_settings()
	_save_settings()

func _update_safe_area() -> void:
	if not is_instance_valid(hud_safe):
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size
	var win_size: Vector2i = DisplayServer.window_get_size()
	var left_pad: float = 0.0
	var top_pad: float = 0.0
	var right_pad: float = 0.0
	var bottom_pad: float = 0.0
	if win_size.x > 0 and win_size.y > 0 and vp_size.x > 0.0 and vp_size.y > 0.0:
		var safe: Rect2i = DisplayServer.get_display_safe_area()
		if safe.size.x > 0 and safe.size.y > 0:
			var scale_x: float = vp_size.x / float(win_size.x)
			var scale_y: float = vp_size.y / float(win_size.y)
			left_pad = clampf(float(safe.position.x) * scale_x, 0.0, vp_size.x * 0.15)
			top_pad = clampf(float(safe.position.y) * scale_y, 0.0, vp_size.y * 0.15)
			right_pad = clampf(float(win_size.x - (safe.position.x + safe.size.x)) * scale_x, 0.0, vp_size.x * 0.15)
			bottom_pad = clampf(float(win_size.y - (safe.position.y + safe.size.y)) * scale_y, 0.0, vp_size.y * 0.15)
	hud_safe.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_safe.offset_left = left_pad
	hud_safe.offset_top = top_pad
	hud_safe.offset_right = -right_pad
	hud_safe.offset_bottom = -bottom_pad
