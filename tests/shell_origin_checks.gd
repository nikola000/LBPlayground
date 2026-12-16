extends SceneTree
var failures: Array[String] = []
func check(ok: bool, message: String) -> void:
    if not ok: failures.append(message)
func _initialize() -> void:
    call_deferred("run_checks")
func run_checks() -> void:
    var game: Node = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    game.set_process(false)
    await process_frame
    var state: Array = [Vector2.ZERO, 0.0, 0.0, 100, 0, 0, 0, 0.0, 0.0, 1, 0.0, 0.0]
    game.receive_snapshot({"proto": game.PROTOCOL_VERSION, "serial": 1, "p": {11: state}, "s": []})
    var view: Dictionary = game.visual_tanks[11]
    var muzzle: Vector3 = view["turret"].global_transform * Vector3(0, 0, -1.90)
    state = state.duplicate()
    state[0] = Vector2(0, -0.6)
    var shot_position := Vector2(0, -2.74)
    game.receive_snapshot({"proto": game.PROTOCOL_VERSION, "serial": 2, "p": {11: state}, "s": [[101, shot_position, 11, 0.033]]})
    var gap: float = game.visual_shells[101].position.distance_to(muzzle)
    print("SHELL_ORIGIN moving_spawn_gap=", gap)
    check(gap < 0.001, "fresh moving shot did not begin at rendered muzzle")
    game._process(0.01)
    check(game.visual_shells[101].position.distance_to(muzzle) < 0.03, "first visible frame jumped away from muzzle")
    game._process(0.10)
    check(not game.shell_launches.has(101), "launch bridge never expired")
    check(game.visual_shells[101].position.distance_to(Vector3(shot_position.x, 0.9, shot_position.y)) < 0.001, "launch did not converge to authoritative path")
    view["root"].position = Vector3(2, 0.38, 3)
    view["root"].rotation.y = PI / 2.0
    view["turret"].rotation.y = -PI / 4.0
    muzzle = view["turret"].global_transform * Vector3(0, 0, -1.90)
    game._create_shell(102, Vector2(5, 5), 11, 0.0)
    check(game.visual_shells[102].position.distance_to(muzzle) < 0.001, "turned independent turret origin incorrect")
    check(game._rendered_muzzle(11, Vector3.ZERO).distance_to(muzzle) < 0.001, "flash muzzle does not use rendered turret")
    game._create_shell(103, Vector2(5, 5), 11, 0.8)
    check(not game.shell_launches.has(103) and game.visual_shells[103].position == Vector3(5, 0.9, 5), "old shell replayed from muzzle")
    game._create_shell(104, Vector2(5, 5), 999, 0.0)
    check(not game.shell_launches.has(104), "unknown owner created a launch bridge")
    game.receive_snapshot({"proto": game.PROTOCOL_VERSION, "serial": 3, "p": {11: state}, "s": []})
    check(game.shell_launches.is_empty() and game.visual_shells.is_empty(), "removed shell retained its cosmetic launch")
    game._create_shell(105, Vector2(5, 5), 11, 0.0)
    game._reset_connection("launch cleanup")
    check(game.shell_launches.is_empty(), "disconnect retained launch state")
    print("SHELL_ORIGIN failures=", failures)
    quit(0 if failures.is_empty() else 1)
