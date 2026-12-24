extends SceneTree
## Headless checks for Sprint 04 P4 server hardening:
## token-bucket rate limits, RPC arg validation, per-IP caps, and AFK transitions.

const ServerHardening = preload("res://scripts/server_hardening.gd")
const RoomState = preload("res://scripts/room_state.gd")


class MockHost:
	extends Node
	var hardening_state: Dictionary = {"buckets": {}, "peer_ips": {}, "rate_drops": {}, "invalid_args": {}}
	var rooms: Dictionary = {}
	var players: Dictionary = {}
	var active_match: bool = true
	var in_lobby: bool = false
	var finished_match: bool = false
	var prep_timer: float = 0.0
	var active_room_code: String = "TEST"
	var feed_log: Array[String] = []

	func _room_feed_event(text: String, _color_hex: String = "f0f4ec") -> void:
		feed_log.append(text)


var checks: int = 0
var failures: Array[String] = []


func _check(cond: bool, label: String) -> void:
	checks += 1
	if not cond:
		failures.append(label)


func _init() -> void:
	var host := MockHost.new()
	root.add_child(host)

	# 1. Token-bucket rate limiter (chat: cap 3, refill 0.5/s)
	_check(ServerHardening.check_rate_limit(host, 10, "chat", 1000), "chat_burst_1")
	_check(ServerHardening.check_rate_limit(host, 10, "chat", 1000), "chat_burst_2")
	_check(ServerHardening.check_rate_limit(host, 10, "chat", 1000), "chat_burst_3")
	_check(not ServerHardening.check_rate_limit(host, 10, "chat", 1000), "chat_spam_rejected")
	_check(int(host.hardening_state["rate_drops"].get(10, 0)) == 1, "chat_drop_counted")
	# Independent peer is unaffected
	_check(ServerHardening.check_rate_limit(host, 11, "chat", 1000), "chat_peer_isolated")
	# Refill after 2100ms gives >1 token
	_check(ServerHardening.check_rate_limit(host, 10, "chat", 3100), "chat_refill_allowed")
	# Unknown / input bucket is never dropped
	_check(not ServerHardening.BUCKETS.has("input"), "input_not_token_bucketed")
	_check(ServerHardening.check_rate_limit(host, 10, "input", 1000), "unknown_bucket_pass")

	# Preset bucket (cap 3)
	_check(ServerHardening.check_rate_limit(host, 12, "preset", 0), "preset_1")
	_check(ServerHardening.check_rate_limit(host, 12, "preset", 0), "preset_2")
	_check(ServerHardening.check_rate_limit(host, 12, "preset", 0), "preset_3")
	_check(not ServerHardening.check_rate_limit(host, 12, "preset", 0), "preset_spam_rejected")

	# 2. RPC argument validation
	_check(ServerHardening.is_valid_string_arg("Nikola", 32), "valid_name_ok")
	_check(not ServerHardening.is_valid_string_arg("A".repeat(120), 32), "oversized_name_rejected")
	_check(ServerHardening.is_valid_vec2(Vector2(12.5, -24.0)), "valid_vec2_ok")
	_check(not ServerHardening.is_valid_vec2(Vector2(NAN, 0.0)), "nan_vec2_rejected")
	_check(not ServerHardening.is_valid_vec2(Vector2(INF, 0.0)), "inf_vec2_rejected")
	_check(not ServerHardening.is_valid_vec2(Vector2(999.0, 0.0)), "oob_vec2_rejected")
	_check(ServerHardening.is_meaningful_input(0.5, 0.0, Vector2.ZERO, false), "meaningful_throttle")
	_check(ServerHardening.is_meaningful_input(0.0, 0.0, Vector2(0.5, 0.0), false), "meaningful_aim")
	_check(not ServerHardening.is_meaningful_input(0.0, 0.0, Vector2.ZERO, false), "idle_not_meaningful")

	# 3. Per-IP limits (loopback exempt, remote capped)
	_check(ServerHardening.is_loopback_ip("127.0.0.1"), "loopback_ipv4")
	_check(ServerHardening.is_loopback_ip("::1"), "loopback_ipv6")
	_check(ServerHardening.is_loopback_ip(""), "loopback_empty")
	_check(not ServerHardening.is_loopback_ip("203.0.113.7"), "remote_not_loopback")
	for i in range(ServerHardening.MAX_PEERS_PER_IP):
		_check(ServerHardening.can_connect_ip(host, "203.0.113.7"), "ip_peer_allow_%d" % i)
		ServerHardening.register_peer_ip(host, 100 + i, "203.0.113.7")
	_check(not ServerHardening.can_connect_ip(host, "203.0.113.7"), "ip_peer_limit_enforced")
	_check(ServerHardening.can_connect_ip(host, "127.0.0.1"), "loopback_always_allowed")

	for r in range(ServerHardening.MAX_ROOMS_PER_IP):
		var peer_id: int = 100 + r
		_check(ServerHardening.can_create_room_ip(host, peer_id), "ip_room_allow_%d" % r)
		var rm := RoomState.new("RM0%d" % r, true, peer_id)
		host.rooms[rm.code] = rm
	_check(not ServerHardening.can_create_room_ip(host, 100), "ip_room_limit_enforced")
	ServerHardening.register_peer_ip(host, 200, "127.0.0.1")
	_check(ServerHardening.can_create_room_ip(host, 200), "loopback_room_always_allowed")

	# 4. AFK transitions
	host.players = {
		1: {"name": "Alice", "hp": 100, "respawn": 0.0, "afk_t": 0.0, "afk_spectator": false},
		2: {"name": "Bob", "hp": 0, "respawn": 2.0, "afk_t": 0.0, "afk_spectator": false},
		-1: {"name": "BOT 1", "hp": 100, "respawn": 0.0, "afk_t": 0.0, "afk_spectator": false},
	}
	# Lobby: no AFK accumulation
	host.in_lobby = true
	var k0: Array[int] = ServerHardening.tick_afk(host, 100.0)
	_check(k0.is_empty() and float(host.players[1]["afk_t"]) == 0.0, "afk_paused_in_lobby")
	host.in_lobby = false
	# Prep timer: no AFK accumulation
	host.prep_timer = 5.0
	var k1: Array[int] = ServerHardening.tick_afk(host, 100.0)
	_check(k1.is_empty() and float(host.players[1]["afk_t"]) == 0.0, "afk_paused_in_prep")
	host.prep_timer = 0.0
	# Active match 59s -> no warning yet; 60s -> pre-AFK warning stage 1 with 30s countdown
	var k_pre59: Array[int] = ServerHardening.tick_afk(host, 59.0)
	var st59: Dictionary = ServerHardening.afk_status_for(host, host.players[1])
	_check(k_pre59.is_empty() and int(st59["stage"]) == 0, "afk_no_warning_at_59s")
	ServerHardening.tick_afk(host, 1.0)
	var st60: Dictionary = ServerHardening.afk_status_for(host, host.players[1])
	_check(int(st60["stage"]) == 1 and is_equal_approx(float(st60["rem"]), 30.0), "afk_warning_30s_at_60s")
	# Active match +30s (total 90s) -> Alice becomes spectator; Bob (dead/cooldown) does not; Bot does not
	var k2: Array[int] = ServerHardening.tick_afk(host, 30.0)
	_check(k2.is_empty(), "afk_no_kick_at_90s")
	_check(bool(host.players[1]["afk_spectator"]) and int(host.players[1]["hp"]) == 0, "alice_moved_to_spectator")
	var st90: Dictionary = ServerHardening.afk_status_for(host, host.players[1])
	_check(int(st90["stage"]) == 2 and is_equal_approx(float(st90["rem"]), 90.0), "afk_spectator_kick_countdown_90s")
	_check(not bool(host.players[2]["afk_spectator"]) and float(host.players[2]["afk_t"]) == 0.0, "bob_skipped_death_cooldown")
	_check(not bool(host.players[-1]["afk_spectator"]), "bot_never_afk")
	# Meaningful input restores spectator before kick
	ServerHardening.mark_active(host.players[1])
	_check(not bool(host.players[1]["afk_spectator"]) and float(host.players[1]["afk_t"]) == 0.0, "alice_returned_on_input")
	# Simulate completed respawn before going AFK again (90s -> spectator, +90s -> kicked in public multi-human room)
	host.players[1]["hp"] = 100
	ServerHardening.tick_afk(host, 90.0)
	var k3: Array[int] = ServerHardening.tick_afk(host, 90.0)
	_check(k3.size() == 1 and k3[0] == 1, "alice_kicked_after_180s")
	# Private room: moves to spectator at 90s, but never kicks (rem = -1)
	ServerHardening.reset_room_afk(host.players)
	host.players[1]["hp"] = 100
	host.set_meta("active_room_private_test", true)
	# Solo (1 human + bot) room: moves to spectator at 90s, never kicks
	host.players.erase(2)
	ServerHardening.tick_afk(host, 90.0)
	var st_solo: Dictionary = ServerHardening.afk_status_for(host, host.players[1])
	var k_solo: Array[int] = ServerHardening.tick_afk(host, 180.0)
	_check(int(st_solo["stage"]) == 2 and float(st_solo["rem"]) < 0.0 and k_solo.is_empty(), "solo_room_no_afk_kick")
	# reset_room_afk clears state
	ServerHardening.reset_room_afk(host.players)
	_check(not bool(host.players[1]["afk_spectator"]) and float(host.players[1]["afk_t"]) == 0.0, "reset_room_afk_clears")

	host.free()
	print("HARDENING_CHECKS checks=%d failures=%s" % [checks, str(failures)])
	quit(0 if failures.is_empty() else 1)
