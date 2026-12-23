extends SceneTree
## Headless server multi-room verification: isolation, 4-digit codes, Quick Play fallback, privacy, host transfer, cleanup, cap.

var game: Node
var failures: Array[String] = []
var checks: int = 0
const DT: float = 1.0 / 30.0

func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	game.set_physics_process(false)
	call_deferred("run_checks")

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)

func run_checks() -> void:
	check(game.is_dedicated, "rooms test must run with -- --server")
	check(game.PROTOCOL_VERSION == 10, "protocol version should be 10")

	# 1. Create Public Room A (FFA) and admit peers 101 & 102
	var room_a = game._create_room_internal(101, false, "ffa", 0)
	check(room_a != null, "failed to create public room A")
	check(room_a.code.length() == 4 and room_a.code.is_valid_int(), "room A code must be 4 digits")
	var code_int: int = int(room_a.code)
	check(code_int >= 1000 and code_int <= 9999, "room A code out of 1000..9999 range")
	check(game._admit_peer_to_room(101, room_a, "Alpha", 0, 0), "admit peer 101 to room A failed")
	check(game._admit_peer_to_room(102, room_a, "Bravo", 1, 1), "admit peer 102 to room A failed")
	check(room_a.human_count() == 2, "room A should have 2 humans")
	check(room_a.active_match, "room A should auto-start with 2 players")
	check(room_a.host_id == 101, "room A host should be creator 101")

	# 2. Create Private Room B (TDM, 1 bot) and admit peer 201
	var room_b = game._create_room_internal(201, true, "tdm", 1)
	check(room_b != null and room_b.code != room_a.code, "room B should have distinct 4-digit code")
	check(game._admit_peer_to_room(201, room_b, "SoloPriv", 2, 2), "admit peer 201 to room B failed")
	check(room_b.human_count() == 1 and room_b.bot_count() == 1, "room B should have 1 human + 1 bot")
	check(game.rooms.size() == 2, "server should hold 2 active rooms")

	# 3. Public room list hides Private Room B
	var pub_list: Array = game._build_public_room_list()
	check(pub_list.size() == 1, "public room list should only show 1 public room")
	check(pub_list.size() == 1 and str(pub_list[0]["code"]) == room_a.code, "public room list should return room A")

	# 4. Isolation: tick both rooms, fire shell in A, verify B untouched
	game._bind_room(room_a)
	game._fire_shell(101)
	var a_shells_before: int = game.shells.size()
	game._unbind_room(room_a)
	check(a_shells_before == 1, "room A should have 1 shell")
	check(room_b.shells.is_empty(), "room B must not receive room A shells")
	for _t in range(10):
		game._server_tick(DT)
	check(room_a.players.has(101) and not room_a.players.has(201), "room A players isolated from B")
	check(room_b.players.has(201) and not room_b.players.has(101), "room B players isolated from A")

	# 5. Quick Play matching + fallback
	var qp_ffa = game._find_quick_play_room("ffa")
	check(qp_ffa != null and qp_ffa.code == room_a.code, "Quick Play FFA should match room A")
	var qp_tdm_fallback = game._find_quick_play_room("tdm")
	check(qp_tdm_fallback != null and qp_tdm_fallback.code == room_a.code, "Quick Play TDM should fall back to open public room A instead of fragmenting")
	# Now add a public TDM room C and verify TDM prefers C
	var room_c = game._create_room_internal(301, false, "tdm", 0)
	check(game._admit_peer_to_room(301, room_c, "Charlie", 3, 0), "admit peer 301 to room C failed")
	var qp_tdm_exact = game._find_quick_play_room("tdm")
	check(qp_tdm_exact != null and qp_tdm_exact.code == room_c.code, "Quick Play TDM should prefer exact-mode public room C")

	# 6. Host transfer on disconnect
	game._remove_peer_from_room(101)
	check(room_a.host_id == 102, "host should transfer to peer 102 when 101 leaves")
	check(room_a.human_count() == 1, "room A should have 1 human left")

	# 7. Empty room cleanup (including bot cleanup)
	game._remove_peer_from_room(201)
	check(not game.rooms.has(room_b.code), "private room B should be deleted when last human leaves")
	check(room_b.bot_count() == 0, "bots should be cleared when room closes")

	# 8. Sanitize room code helper
	check(game._sanitize_room_code("#48-29x") == "4829", "sanitize room code should keep 4 digits")

	# 9. Max rooms cap (MAX_ROOMS = 8)
	var extra_rooms: Array = []
	while game.rooms.size() < game.MAX_ROOMS:
		var r = game._create_room_internal(400 + extra_rooms.size(), false, "ffa", 0)
		check(r != null, "should allow up to MAX_ROOMS")
		extra_rooms.append(r)
	var over_cap = game._create_room_internal(999, false, "ffa", 0)
	check(over_cap == null, "creating room above MAX_ROOMS must return null")

	print("ROOMS_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
