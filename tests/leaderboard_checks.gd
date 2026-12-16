extends SceneTree
## Persistent leaderboard verification: recording FFA/TDM matches, skipping bots
## and default slot names, JSON save/load, ranking sort order, and XP titles.

var failures: Array[String] = []
var checks: int = 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures.append(message)


func _initialize() -> void:
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame

	var LB = game.LeaderboardStore
	var tmp_path: String = "user://test_leaderboard_checks.json"
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))
	game.leaderboard_path = tmp_path
	game.leaderboard.clear()

	# 1. Name filtering
	check(LB.is_rankable_name("Nikola"), "Nikola should be rankable")
	check(not LB.is_rankable_name("P1"), "P1 should not be rankable")
	check(not LB.is_rankable_name("BOT Alpha"), "BOT Alpha should not be rankable")
	check(not LB.is_rankable_name("a"), "1-char name should not be rankable")

	# 2. Record an FFA match (Nikola wins, Marko 2nd, BOT Alpha ignored, P4 ignored)
	game.players.clear()
	var p1: Dictionary = game._initial_player(0)
	p1["name"] = "Nikola"
	p1["kills"] = 5
	p1["deaths"] = 1
	p1["dmg_dealt"] = 540
	p1["best_streak"] = 3
	var p2: Dictionary = game._initial_player(1)
	p2["name"] = "Marko"
	p2["kills"] = 3
	p2["deaths"] = 4
	p2["dmg_dealt"] = 320
	p2["best_streak"] = 2
	var p3: Dictionary = game._initial_player(2)
	p3["name"] = "P3"
	p3["kills"] = 2
	var bot: Dictionary = game._initial_player(3)
	bot["name"] = "BOT Alpha"
	bot["kills"] = 4
	game.players[10] = p1
	game.players[20] = p2
	game.players[30] = p3
	game.players[-1] = bot
	game._finish_match(10)

	check(game.leaderboard.size() == 2, "expected 2 ranked players, got %d" % game.leaderboard.size())
	check(game.leaderboard.has("nikola") and int(game.leaderboard["nikola"]["wins"]) == 1, "Nikola win not recorded")
	check(int(game.leaderboard["nikola"]["best_streak"]) == 3, "Nikola best_streak not recorded")

	# 3. Reload from disk and verify persistence
	var reloaded: Dictionary = LB.load_store(tmp_path)
	check(reloaded.size() == 2 and int(reloaded["marko"]["kills"]) == 3, "reload from disk failed")

	# 4. TDM win awards win to team members
	game.game_mode = "tdm"
	game.players[10]["team"] = 1
	game.players[20]["team"] = 2
	game.players[20]["kills"] = 6
	game.players[20]["dmg_dealt"] = 700
	game._finish_match(-102)  # Red wins -> Marko gets 1 win, total 9 kills > Nikola's 10? Wait: Nikola had 5+5=10 kills, 1 win; Marko has 3+6=9 kills, 1 win
	var rows: Array = LB.build_top_rows(game.leaderboard)
	check(rows.size() == 2, "top rows size mismatch")
	check(str(rows[0][0]) == "Nikola" and int(rows[0][3]) == 1 and int(rows[0][4]) == 10, "row 0 should be Nikola with 1W 10K (got %s)" % str(rows[0]))
	check(str(rows[1][0]) == "Marko" and int(rows[1][3]) == 1 and int(rows[1][4]) == 9, "row 1 should be Marko with 1W 9K (got %s)" % str(rows[1]))

	# 5. Profile & XP rank title
	var prof: Dictionary = LB.build_profile(game.leaderboard, "nikola")
	check(bool(prof.get("ranked", false)) and int(prof.get("pos", 0)) == 1, "profile rank pos != 1")
	check(str(prof.get("title", "")) == "SERGEANT", "expected SERGEANT rank for ~458 XP, got %s (xp=%d)" % [str(prof.get("title", "")), int(prof.get("xp", 0))])

	# Cleanup temp file
	if FileAccess.file_exists(tmp_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_path))

	print("LEADERBOARD_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
