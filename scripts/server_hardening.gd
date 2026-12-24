extends RefCounted
## Server-side hardening helpers for LBTanks:
## - Per-peer token-bucket rate limiting (chat, team ping, lobby presets, lobby rules, room requests)
## - Strict RPC argument validation (string lengths, finite Vector2 bounds, mode/room sanitization)
## - Per-IP concurrent player and room caps (loopback exempted for local testing)
## - Active-match AFK detection (60s -> 30s live countdown warning, 90s -> spectator, +90s -> kick in public multi-human rooms; skipped in lobby and death cooldown)

const AFK_TO_SPECTATOR_SEC: float = 90.0
const AFK_WARN_BEFORE_SEC: float = 30.0
const AFK_TO_KICK_SEC: float = 90.0

const MAX_PEERS_PER_IP: int = 6
const MAX_ROOMS_PER_IP: int = 3

const MAX_NAME_ARG_LEN: int = 32
const MAX_CODE_ARG_LEN: int = 12
const MAX_TOKEN_ARG_LEN: int = 64
const MAX_MODE_ARG_LEN: int = 32
const MAX_PRESET_ARG_LEN: int = 24
const MAX_RULE_ARG_LEN: int = 24
const MAX_COORD_ABS: float = 500.0

const BUCKETS: Dictionary = {
	"chat": {"capacity": 3.0, "refill": 0.5},
	"ping": {"capacity": 3.0, "refill": 0.67},
	"preset": {"capacity": 3.0, "refill": 0.5},
	"lobby": {"capacity": 8.0, "refill": 2.0},
	"room_req": {"capacity": 4.0, "refill": 0.5},
}


static func ensure_state(host: Node) -> Dictionary:
	if not host.get("hardening_state") is Dictionary:
		host.set("hardening_state", {
			"buckets": {},
			"peer_ips": {},
			"rate_drops": {},
			"invalid_args": {},
		})
	return host.hardening_state


static func clear_peer(host: Node, peer_id: int) -> void:
	var st: Dictionary = ensure_state(host)
	st["buckets"].erase(peer_id)
	st["peer_ips"].erase(peer_id)
	st["rate_drops"].erase(peer_id)
	st["invalid_args"].erase(peer_id)


static func is_loopback_ip(ip: String) -> bool:
	var trimmed: String = ip.strip_edges()
	return trimmed.is_empty() or trimmed == "127.0.0.1" or trimmed == "::1" or trimmed == "::ffff:127.0.0.1" or trimmed == "localhost"


static func get_enet_peer_ip(host: Node, peer_id: int) -> String:
	if peer_id <= 0 or host.multiplayer == null or host.multiplayer.multiplayer_peer == null:
		return ""
	var enet: ENetMultiplayerPeer = host.multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return ""
	var peer_obj: ENetPacketPeer = enet.get_peer(peer_id)
	if peer_obj == null:
		return ""
	return str(peer_obj.get_remote_address())


static func register_peer_ip(host: Node, peer_id: int, ip: String) -> void:
	var st: Dictionary = ensure_state(host)
	st["peer_ips"][peer_id] = ip.strip_edges()


static func count_peers_for_ip(host: Node, ip: String) -> int:
	var st: Dictionary = ensure_state(host)
	var target: String = ip.strip_edges()
	if target.is_empty():
		return 0
	var count: int = 0
	for pid in st["peer_ips"].keys():
		if str(st["peer_ips"][pid]) == target:
			count += 1
	return count


static func can_connect_ip(host: Node, ip: String) -> bool:
	if is_loopback_ip(ip):
		return true
	return count_peers_for_ip(host, ip) < MAX_PEERS_PER_IP


static func count_rooms_for_ip(host: Node, ip: String) -> int:
	var target: String = ip.strip_edges()
	if target.is_empty():
		return 0
	var st: Dictionary = ensure_state(host)
	var count: int = 0
	for code in host.rooms.keys():
		var room = host.rooms[code]
		if room == null:
			continue
		var hid: int = int(room.host_id)
		if hid > 0 and str(st["peer_ips"].get(hid, "")) == target:
			count += 1
	return count


static func can_create_room_ip(host: Node, peer_id: int) -> bool:
	var st: Dictionary = ensure_state(host)
	var ip: String = str(st["peer_ips"].get(peer_id, ""))
	if ip.is_empty():
		ip = get_enet_peer_ip(host, peer_id)
		if not ip.is_empty():
			st["peer_ips"][peer_id] = ip
	if is_loopback_ip(ip):
		return true
	return count_rooms_for_ip(host, ip) < MAX_ROOMS_PER_IP


static func check_rate_limit(host: Node, peer_id: int, bucket_name: String, now_ms: int = -1) -> bool:
	if peer_id <= 0:
		return true
	if not BUCKETS.has(bucket_name):
		return true
	var cfg: Dictionary = BUCKETS[bucket_name]
	var capacity: float = float(cfg["capacity"])
	var refill: float = float(cfg["refill"])
	var t_ms: int = now_ms if now_ms >= 0 else Time.get_ticks_msec()
	var st: Dictionary = ensure_state(host)
	if not st["buckets"].has(peer_id):
		st["buckets"][peer_id] = {}
	var peer_buckets: Dictionary = st["buckets"][peer_id]
	var entry: Dictionary
	if not peer_buckets.has(bucket_name):
		entry = {"tokens": capacity - 1.0, "last_ms": t_ms}
		peer_buckets[bucket_name] = entry
		return true
	entry = peer_buckets[bucket_name]
	var elapsed_sec: float = maxf(0.0, float(t_ms - int(entry["last_ms"])) / 1000.0)
	var tokens: float = minf(capacity, float(entry["tokens"]) + elapsed_sec * refill)
	entry["last_ms"] = t_ms
	if tokens < 1.0:
		entry["tokens"] = tokens
		st["rate_drops"][peer_id] = int(st["rate_drops"].get(peer_id, 0)) + 1
		return false
	entry["tokens"] = tokens - 1.0
	return true


static func record_invalid_arg(host: Node, peer_id: int) -> void:
	var st: Dictionary = ensure_state(host)
	st["invalid_args"][peer_id] = int(st["invalid_args"].get(peer_id, 0)) + 1


static func is_valid_string_arg(val: String, max_len: int = MAX_NAME_ARG_LEN) -> bool:
	return val.length() <= max_len


static func is_valid_vec2(val: Vector2, max_abs: float = MAX_COORD_ABS) -> bool:
	return is_finite(val.x) and is_finite(val.y) and absf(val.x) <= max_abs and absf(val.y) <= max_abs


static func is_meaningful_input(throttle: float, steer: float, aim: Vector2, firing: bool) -> bool:
	return absf(throttle) > 0.05 or absf(steer) > 0.05 or aim.length_squared() > 0.04 or firing


static func mark_active(state: Dictionary) -> void:
	state["afk_t"] = 0.0
	if bool(state.get("afk_spectator", false)):
		state["afk_spectator"] = false
		if int(state.get("hp", 0)) <= 0:
			state["respawn"] = minf(float(state.get("respawn", 1.0)), 1.0)


static func reset_room_afk(players: Dictionary) -> void:
	for pid in players.keys():
		var s: Dictionary = players[pid]
		s["afk_t"] = 0.0
		s["afk_spectator"] = false


static func _should_kick_afk(host: Node) -> bool:
	var priv_v: Variant = host.get("active_room_private")
	if priv_v is bool and priv_v:
		return false
	var humans: int = 0
	for pid_v in host.players.keys():
		if int(pid_v) > 0:
			humans += 1
	return humans >= 2


## Returns AFK UI status for a player state:
## stage 0 = normal, stage 1 = pre-AFK warning (rem = 30..1s), stage 2 = AFK spectator (rem = 90..1s or -1 if kick disabled).
static func afk_status_for(host: Node, state: Dictionary) -> Dictionary:
	if not host.active_match or host.in_lobby or host.finished_match or float(host.prep_timer) > 0.0:
		return {"stage": 0, "rem": 0.0}
	if bool(state.get("afk_spectator", false)):
		var kick_enabled: bool = _should_kick_afk(host)
		var rem_kick: float = maxf(0.0, AFK_TO_KICK_SEC - float(state.get("afk_t", 0.0))) if kick_enabled else -1.0
		return {"stage": 2, "rem": rem_kick}
	if int(state.get("hp", 0)) <= 0:
		return {"stage": 0, "rem": 0.0}
	var afk_t: float = float(state.get("afk_t", 0.0))
	var warn_at: float = AFK_TO_SPECTATOR_SEC - AFK_WARN_BEFORE_SEC
	if afk_t >= warn_at:
		return {"stage": 1, "rem": maxf(0.0, AFK_TO_SPECTATOR_SEC - afk_t)}
	return {"stage": 0, "rem": 0.0}


static func tick_afk(host: Node, delta: float) -> Array[int]:
	var kicked: Array[int] = []
	if not host.active_match or host.in_lobby or host.finished_match or float(host.prep_timer) > 0.0:
		return kicked
	var allow_kick: bool = _should_kick_afk(host)
	for pid_v in host.players.keys():
		var pid: int = int(pid_v)
		if pid <= 0:
			continue
		var s: Dictionary = host.players[pid_v]
		var pname: String = str(s.get("name", "Player"))
		if bool(s.get("afk_spectator", false)):
			if not allow_kick:
				continue
			var spec_t: float = float(s.get("afk_t", 0.0)) + delta
			s["afk_t"] = spec_t
			if spec_t >= AFK_TO_KICK_SEC:
				kicked.append(pid)
				host._room_feed_event("%s kicked (AFK)" % pname, "ff8a7a")
				print("AFK_KICK peer=%d room=%s name=%s" % [pid, str(host.active_room_code), pname])
		else:
			# Do not count AFK during death cooldown.
			if int(s.get("hp", 0)) <= 0:
				continue
			var afk_t: float = float(s.get("afk_t", 0.0)) + delta
			s["afk_t"] = afk_t
			if afk_t >= AFK_TO_SPECTATOR_SEC:
				s["afk_spectator"] = true
				s["afk_t"] = 0.0
				s["hp"] = 0
				s["respawn"] = 999.0
				s["throttle"] = 0.0
				s["steer"] = 0.0
				s["fire"] = false
				host._room_feed_event("%s moved to spectator (AFK)" % pname, "ffcf70")
				print("AFK_SPECTATOR peer=%d room=%s name=%s" % [pid, str(host.active_room_code), pname])
	return kicked
