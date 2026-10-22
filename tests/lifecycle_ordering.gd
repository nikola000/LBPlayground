extends SceneTree
var failures: Array[String] = []
func check(ok: bool, message: String) -> void:
    if not ok: failures.append(message)
func _initialize() -> void:
    call_deferred("run_checks")
func run_checks() -> void:
    var game: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    await process_frame
    var base: Dictionary = {"serial": 10, "round": 1, "p": {}, "s": [], "finished": true, "winner": 22, "votes": 1}
    game.receive_lifecycle(base)
    check(game.current_result == base and game.lifecycle_count == 1, "reliable baseline not applied")
    game.receive_lifecycle(base.duplicate(true))
    check(game.lifecycle_count == 1, "duplicate counted twice")
    var newer: Dictionary = {"serial": 12, "round": 2, "p": {}, "s": [], "active": true, "finished": false, "votes": 0}
    game.receive_snapshot(newer)
    var delayed: Dictionary = base.duplicate(true)
    delayed["serial"] = 11
    game.receive_lifecycle(delayed)
    check(game.current_result == newer, "delayed reliable result rolled back newer snapshot/rematch")
    game.receive_snapshot(base)
    check(game.current_result == newer, "old snapshot rolled back current round")
    newer = newer.duplicate(true)
    newer["serial"] = 14
    game.receive_lifecycle(newer)
    delayed["serial"] = 13
    game.receive_snapshot(delayed)
    check(game.current_result == newer and game.last_state_serial == 14, "old snapshot rolled back newer reliable state")
    game._reset_connection("ordering reset")
    base["serial"] = 1
    game.receive_lifecycle(base)
    check(game.current_result == base and game.lifecycle_count == 1, "new connection rejected restarted serial")
    print("LIFECYCLE_ORDERING failures=", failures)
    quit(0 if failures.is_empty() else 1)
