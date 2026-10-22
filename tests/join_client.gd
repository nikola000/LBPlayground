extends SceneTree
var game: Node
var started: int = 0
var launched: int = 0
var previous_snapshot: int = 0
var previous_position: Vector2
var max_step: float = 0.0
var max_gap: int = 0
var max_frame_ms: float = 0.0
var previous_count: int = 0
var joins: int = 0
var leaves: int = 0
var failures: Array[String] = []

func _initialize() -> void:
    game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    call_deferred("begin")

func begin() -> void:
    launched = Time.get_ticks_msec()
    game.server_field.text = "127.0.0.1"
    game._connect_or_disconnect()

func _process(delta: float) -> bool:
    var now: int = Time.get_ticks_msec()
    if now - launched > 20000:
        failures.append("overall timeout")
        finish()
        return false
    if not game.connected or not game.targets.has(game.multiplayer.get_unique_id()):
        return false
    var mine: Array = game.targets[game.multiplayer.get_unique_id()]
    var pos: Vector2 = mine[0]
    if started == 0:
        started = now
        previous_position = pos
        print("JOIN_OBSERVER_READY")
    var elapsed: float = float(now - started) / 1000.0
    if elapsed < 5.0: Input.action_press("tank_forward", 0.35)
    else: Input.action_release("tank_forward")
    if elapsed > 1.0: max_frame_ms = maxf(max_frame_ms, delta * 1000.0)
    if previous_snapshot != game.last_snapshot_ms:
        if previous_snapshot > 0:
            max_step = maxf(max_step, pos.distance_to(previous_position))
            max_gap = maxi(max_gap, game.last_snapshot_ms - previous_snapshot)
        previous_snapshot = game.last_snapshot_ms
        previous_position = pos
        var count: int = game.targets.size()
        if count != previous_count:
            print("JOIN_ROSTER count=%d elapsed=%.2f position=%s" % [count, elapsed, pos])
            if count == 2: joins += 1
            elif previous_count == 2 and count == 1: leaves += 1
            previous_count = count
    if elapsed > 13.0:
        if joins < 2 or leaves < 2: failures.append("join/leave cycles missing")
        if max_step > 1.2: failures.append("existing player teleported at join")
        if max_gap > 500: failures.append("snapshots stalled around join")
        finish()
    return false

func finish() -> void:
    Input.action_release("tank_forward")
    print("JOIN_TEST joins=%d leaves=%d max_step=%.3f max_snapshot_gap_ms=%d max_frame_ms=%.1f failures=%s" % [joins, leaves, max_step, max_gap, max_frame_ms, failures])
    if game.connected: game._reset_connection("join regression complete")
    quit(0 if failures.is_empty() else 1)
