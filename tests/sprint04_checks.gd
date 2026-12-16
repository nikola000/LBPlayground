extends SceneTree
## Sprint 04 checks: nicknames, kill/bubble feed, hit marker, lobby ready list, and server rate-limit guard.

var failures: Array[String] = []
var game: Node

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	call_deferred("run_checks")

func run_checks() -> void:
	await process_frame

	# 1. Nickname sanitization
	check(game._sanitize_name("  Bogdan_01!@#  ", 0) == "Bogdan_01", "nickname sanitization failed")
	check(game._sanitize_name("   !!!   ", 2) == "P3", "empty nickname fallback failed")
	check(game._sanitize_name("VeryLongNicknameBeyondLimit", 0).length() == game.NAME_MAX_LEN, "nickname max length failed")

	# 2. Default settings: OVER-TURRET and Aim Guide OFF
	check(game.camera_preset_index == 0 and game._is_turret_camera(), "default camera must be OVER-TURRET")
	check(not game.aim_guide_enabled, "default aim guide must be OFF")

	# 3. Kill / bubble feed and hit marker lifecycle
	game.connected = true
	game.hud.show()
	game._push_feed("Bogdan destroyed P2", Color("ff9a62"))
	check(game.feed_label.visible and "Bogdan destroyed P2" in game.feed_label.text, "feed did not display")
	game._update_feed_and_markers(5.5)
	check(not game.feed_label.visible and game.feed_entries.is_empty(), "feed did not expire after TTL")
	game._show_hit_marker("HIT", Color("fff0a6"))
	check(game.hit_marker_label.visible and game.hit_marker_label.text == "HIT", "hit marker did not show")
	game._update_feed_and_markers(0.35)
	check(not game.hit_marker_label.visible, "hit marker did not hide after timer")

	# 4. Snapshot nickname + ready status rendering in HUD / end_panel
	var my_id: int = game.multiplayer.get_unique_id()
	var enemy_id: int = my_id + 1
	var snap: Dictionary = {
		"proto": game.PROTOCOL_VERSION,
		"serial": 1,
		"round": 1,
		"p": {
			my_id: [Vector2(-5, 0), 0.0, 0.0, 100, 5, 1, 0, 0.0, 0.0, 1, 0.0, 0.0, "", 0.0, "Bogdan", true],
			enemy_id: [Vector2(5, 0), 0.0, 0.0, 100, 2, 5, 1, 0.0, 0.0, 1, 0.0, 0.0, "", 0.0, "Marko", false]
		},
		"s": [],
		"b": [],
		"active": false,
		"finished": true,
		"winner": my_id,
		"time": 120.0,
		"votes": 1
	}
	game._apply_state(snap)
	check("Bogdan" in game.scoreboard.text and "Marko" in game.scoreboard.text, "scoreboard did not show nicknames")
	check(game.visual_tanks[my_id]["tag"].text == "Bogdan" and game.visual_tanks[enemy_id]["tag"].text == "Marko", "3D nametags did not update to nicknames")
	check(game.end_panel.visible and "Bogdan (5 K)  [READY]" in game.result_label.text and "Marko (2 K)  [WAITING]" in game.result_label.text, "end panel lobby ready status missing")

	# 5. Server rate-limit state fields
	var pstate: Dictionary = game._initial_player(0)
	check(pstate["name"] == "P1" and int(pstate["rate_drops"]) == 0, "initial player missing Sprint 04 fields")

	print("SPRINT04_CHECKS failures=", failures)
	quit(0 if failures.is_empty() else 1)
