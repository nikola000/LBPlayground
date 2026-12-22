extends SceneTree
var finishing: bool = false
var game: Node
var probe: Node
var launched: int = 0
var serial: int = -1
var armed: bool = false
var result_sent: bool = false
var finished_at: int = 0
var last_generate: int = 0
var last_ping: int = 0
var pending: Array[Dictionary] = []
var completed: int = 0
var rejoin_started: bool = false
var rejoin_reported: bool = false
var failures: Array[String] = []
var dropped: int = 0
var generated: int = 0
var last_heartbeat: int = 0
var sent_fire: int = 0
var observed_hp: Dictionary = {}
var saw_shell: bool = false
var saw_audio_event: bool = false
var saw_shield: bool = false

func _initialize() -> void:
    game = load("res://scenes/main.tscn").instantiate()
    if "--snapshot-loss" in OS.get_cmdline_user_args():
        game.set_script(load("res://tests/lifecycle_client_fixture.gd"))
    probe = load("res://tests/combat_probe.gd").new()
    probe.name = "CombatProbe"
    game.add_child(probe)
    root.add_child(game)
    call_deferred("connect_game")

func connect_game() -> void:
    # SceneTree initialization can enable callbacks after _initialize returns.
    game.set_physics_process(false)
    launched = Time.get_ticks_msec()
    game.server_field.text = "127.0.0.1"
    game._connect_or_disconnect()

func score_view() -> Dictionary:
    var view: Dictionary = {}
    for peer in game.targets:
        var state: Array = game.targets[peer]
        view[int(peer)] = [state[3], state[4], state[5], state[6]]
    return view

func perform_rejoin() -> void:
    launched = Time.get_ticks_msec()
    game._reset_connection("combat test reconnect")
    pending.clear()
    await create_timer(0.4).timeout
    connect_game()

func _process(_delta: float) -> bool:
    if finishing: return false
    var now: int = Time.get_ticks_msec()
    if not game.connected or not game.targets.has(game.multiplayer.get_unique_id()):
        if now - launched > 15000:
            failures.append("connection/snapshot timeout")
            finish()
        return false
    if game.is_physics_processing():
        failures.append("normal input loop unexpectedly enabled")
        finish()
        return false
    for state in game.targets.values():
        observed_hp[int(state[3])] = true
        saw_shield = saw_shield or float(state[8]) > 0.0
    saw_shell = saw_shell or not game.visual_shells.is_empty()
    for child in game.get_children():
        if child is AudioStreamPlayer: saw_audio_event = true
    var context: Dictionary = probe.context
    if context.is_empty(): return false
    if int(context["serial"]) != serial:
        serial = int(context["serial"])
        armed = false
        result_sent = false
        finished_at = 0
        pending.clear()
    var mode: String = context["mode"]
    var mine: Array = game.targets[game.multiplayer.get_unique_id()]
    var slot: int = int(mine[6])
    var firing: bool = false
    var aim: Vector2 = Vector2.RIGHT if slot == 0 else Vector2.LEFT
    if mode == "duel":
        if game.current_result.get("active", false): armed = true
        firing = armed and bool(game.current_result.get("active", false)) and slot == int(context["shooter_slot"])
        if armed and game.current_result.get("finished", false):
            if not result_sent:
                result_sent = true
                if not game.end_panel.visible or game.match_label.text != "MATCH FINISHED":
                    failures.append("reliable result did not update match HUD")
                completed += 1
                finished_at = now
                # A vote from a previous round must never count in this result.
                game.request_rematch.rpc_id(1, int(game.current_result["round"]) - 1)
                var winner: int = int(game.current_result.get("winner", 0))
                if not game.targets.has(winner) or int(game.targets[winner][4]) != 5:
                    failures.append("client did not observe five-kill winner")
                probe.report.rpc_id(1, {"kind": "result", "self": game.multiplayer.get_unique_id(), "round": context["round"], "winner": winner, "scores": score_view(), "failures": failures})
            if int(context["round"]) < int(context["matches"]) and now - finished_at > (500 if slot == 0 else 1100):
                if not game.my_vote:
                    game._vote_rematch()
                    game.request_rematch.rpc_id(1, int(game.current_result["round"])) # duplicate
    elif mode == "rejoin" and slot == 1 and not rejoin_started:
        rejoin_started = true
        call_deferred("perform_rejoin")
        return false
    elif mode == "verify_rejoin" and not rejoin_reported and game.current_result.get("active", false) and game.targets.size() == 2:
        rejoin_reported = true
        probe.report.rpc_id(1, {"kind": "rejoined", "self": game.multiplayer.get_unique_id(), "scores": score_view(), "failures": failures})
    elif mode == "done":
        for hp in [100, 66, 32, 0]:
            if not observed_hp.has(hp): failures.append("missing replicated HP: " + str(hp))
        if not saw_shell or not saw_audio_event or not saw_shield: failures.append("projectile/event/shield replication missing")
        for error in context.get("failures", []): failures.append(str(error))
        if completed != int(context["matches"]): failures.append("client did not observe ten match results")
        finish()
        return false
    if now - last_generate >= 50:
        last_generate = now
        game.input_sequence += 1
        generated += 1
        var sequence: int = game.input_sequence
        var impaired: bool = mode == "duel" and bool(context.get("impaired", false))
        if impaired and sequence % 10 == 0:
            dropped += 1
        else:
            var delay: int = 80 + (sequence % 5 - 2) * 20 if impaired else 0
            pending.append({"due": now + delay, "seq": sequence, "fire": firing, "aim": aim})
    for index in range(pending.size() - 1, -1, -1):
        var packet: Dictionary = pending[index]
        if now >= int(packet["due"]):
            if packet["fire"]: sent_fire += 1
            game.submit_input.rpc_id(1, 0.0, 0.0, packet["aim"], packet["fire"], packet["seq"], -1.0)
            pending.remove_at(index)
    if now - last_heartbeat > 5000:
        last_heartbeat = now
        print("COMBAT_CLIENT_HEARTBEAT round=%d slot=%d mode=%s active=%s armed=%s firing=%s seq=%d ack=%d pending=%d sent_fire=%d" % [context["round"], slot, mode, game.current_result.get("active", false), armed, firing, game.input_sequence, int(mine[9]), pending.size(), sent_fire])
    if now - last_ping > 1000:
        last_ping = now
        game.probe_ping.rpc_id(1, now)
    return false

func finish() -> void:
    if finishing: return
    finishing = true
    if game.has_method("verify_delivery"): failures.append_array(game.verify_delivery())
    print("COMBAT_CLIENT matches=%d generated=%d dropped=%d rejoined=%s hp=%s shell=%s audio_event=%s shield=%s failures=%s" % [completed, generated, dropped, rejoin_started or rejoin_reported, observed_hp.keys(), saw_shell, saw_audio_event, saw_shield, failures])
    var mine: Array = game.targets.get(game.multiplayer.get_unique_id(), [])
    var slot: int = int(mine[6]) if mine.size() > 6 else 0
    # Drain final reliable acknowledgements; optionally close both peers together.
    var offset: float = 0.0 if "--simultaneous-leave" in OS.get_cmdline_user_args() else float(slot) * 0.3
    await create_timer(0.4 + offset).timeout
    if game.connected: game._reset_connection("combat verification complete")
    await create_timer(0.1).timeout
    quit(0 if failures.is_empty() else 1)
