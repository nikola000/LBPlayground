extends "res://scripts/main.gd"
# Only this fixture changes spawn locations. Production arena/rules are inherited.
var match_target: int = 10
var impaired_all: bool = false
var simulation_seconds: float = 0.0
var death_sim: Dictionary = {}
var last_heartbeat: int = 0
var round_started: int = 0
var timing_samples: Array[Dictionary] = []
var result_file: String = "res://tests/combat-network-server-result.json"
var probe: Node
var round_index: int = 0
var completed: int = 0
var client_reports: Dictionary = {}
var results: Array[Dictionary] = []
var failures: Array[String] = []
var first_vote_seen: bool = false
var ending: bool = false
var rejoin_requested: bool = false
var left_seen: bool = false
var old_rejoining_id: int = 0
var phase_serial: int = 0
var test_started: int = 0
var death_clock: Dictionary = {}
var shot_clock: Dictionary = {}
var shot_sim: Dictionary = {}
var shot_sim_intervals_ms: Array[float] = []
var shot_intervals: Array[int] = []
var respawn_intervals: Array[int] = []
var hit_count: int = 0
var result_finished_at: int = 0

func _ready() -> void:
    for argument in OS.get_cmdline_user_args():
        if argument.begins_with("--matches="): match_target = int(argument.trim_prefix("--matches="))
        if argument.begins_with("--result-file="): result_file = argument.trim_prefix("--result-file=")
    impaired_all = "--impaired-all" in OS.get_cmdline_user_args()
    probe = load("res://tests/combat_probe.gd").new()
    probe.name = "CombatProbe"
    add_child(probe)
    super._ready()
    test_started = Time.get_ticks_msec()

func _initial_player(slot: int) -> Dictionary:
    var state: Dictionary = super._initial_player(slot)
    state["p"] = Vector2(-4 if slot == 0 else 4, -14)
    state["yaw"] = -PI / 2.0 if slot == 0 else PI / 2.0
    state["turret"] = state["yaw"]
    return state

func check(ok: bool, message: String) -> void:
    if not ok and not failures.has(message): failures.append(message)

func announce(mode: String) -> void:
    phase_serial += 1
    probe.set_context.rpc({"serial": phase_serial, "mode": mode, "round": round_index,
        "shooter_slot": (round_index - 1) % 2, "impaired": impaired_all or round_index > 5, "matches": match_target,
        "failures": failures})

func _start_round(keep_positions: bool = false) -> void:
    if round_index > 0 and completed < match_target:
        check(client_reports.size() == 2, "rematch started before both result audits")
        check(first_vote_seen, "single-vote wait not observed")
        check(rematch_votes.size() == 2, "rematch did not require both votes")
    super._start_round(keep_positions)
    client_reports.clear()
    first_vote_seen = false
    shot_clock.clear()
    shot_sim.clear()
    death_clock.clear()
    death_sim.clear()
    round_started = Time.get_ticks_msec()
    if completed >= match_target:
        check(left_seen, "reconnect did not leave first")
        var new_id: int = peer_for_slot(1)
        check(new_id != old_rejoining_id and new_id > 0, "reconnect did not create a new peer")
        announce("verify_rejoin")
    else:
        round_index += 1
        announce("duel")

func peer_for_slot(slot: int) -> int:
    for peer in players:
        if int(players[peer]["slot"]) == slot: return int(peer)
    return 0

func score_view() -> Dictionary:
    var view: Dictionary = {}
    for peer in players:
        var state: Dictionary = players[peer]
        view[int(peer)] = [state["hp"], state["kills"], state["deaths"], state["slot"]]
    return view

func _fire_shell(peer: int) -> void:
    var now: int = Time.get_ticks_msec()
    if shot_clock.has(peer):
        var interval: int = now - int(shot_clock[peer])
        shot_intervals.append(interval)
        var simulation_ms: float = (simulation_seconds - float(shot_sim[peer])) * 1000.0
        shot_sim_intervals_ms.append(simulation_ms)
        check(simulation_ms >= 650.0, "fire cooldown below simulation limit")
    shot_clock[peer] = now
    shot_sim[peer] = simulation_seconds
    super._fire_shell(peer)

func _damage_tank(target: int, shooter: int, point: Vector2) -> void:
    var old_hp: int = int(players[target]["hp"])
    check(float(players[target]["shield"]) <= 0.0, "shielded target damaged")
    super._damage_tank(target, shooter, point)
    hit_count += 1
    check(int(players[target]["hp"]) == maxi(0, old_hp - 34), "network hit damage not 34")
    if int(players[target]["hp"]) == 0:
        death_clock[target] = Time.get_ticks_msec()
        death_sim[target] = simulation_seconds

func _respawn(peer: int) -> void:
    check(death_clock.has(peer), "respawn without observed death")
    if death_clock.has(peer):
        var interval: int = Time.get_ticks_msec() - int(death_clock[peer])
        respawn_intervals.append(interval)
        var simulation_ms: float = (simulation_seconds - float(death_sim[peer])) * 1000.0
        timing_samples.append({"wall_ms": interval, "simulation_ms": simulation_ms})
        print("COMBAT_RESPAWN wall_ms=%d simulation_ms=%.1f" % [interval, simulation_ms])
        # Engine catch-up can shift wall time; enforce the game clock and record both.
        check(simulation_ms >= 2490.0 and simulation_ms <= 2540.0, "respawn outside simulation tolerance")
    super._respawn(peer)
    check(players[peer]["hp"] == 100 and float(players[peer]["shield"]) == 1.5, "respawn health/shield wrong")

func _finish_match(peer: int) -> void:
    super._finish_match(peer)
    result_finished_at = Time.get_ticks_msec()
    var expected_slot: int = (round_index - 1) % 2
    check(peer == peer_for_slot(expected_slot), "wrong network match winner")
    check(players[peer]["kills"] == 5, "network match did not end at five kills")
    completed = round_index
    results.append({"round": round_index, "winner": peer, "scores": score_view(), "impaired": impaired_all or round_index > 5})

func _peer_disconnected(peer: int) -> void:
    if rejoin_requested and peer == old_rejoining_id: left_seen = true
    super._peer_disconnected(peer)

func record_client_report(peer: int, value: Dictionary) -> void:
    check(players.has(peer) and int(value.get("self", 0)) == peer, "audit sender mismatch")
    for error in value.get("failures", []): check(false, "client: " + str(error))
    if value.get("kind") == "result":
        check(finished_match and int(value.get("round", 0)) == round_index, "result audit outside finished round")
        check(int(value.get("winner", 0)) == winner_id and value.get("scores", {}) == score_view(), "client/server score or HP mismatch")
        client_reports[peer] = value
        if client_reports.size() == 2:
            print("COMBAT_ROUND_AUDIT index=%d winner_slot=%d impaired=%s failures=%s" % [round_index, (round_index - 1) % 2, (impaired_all or round_index > 5), failures])
            if completed == match_target:
                rejoin_requested = true
                old_rejoining_id = peer_for_slot(1)
                client_reports.clear()
                announce("rejoin")
    elif value.get("kind") == "rejoined":
        check(left_seen and active_match and players.size() == 2, "rejoin did not restore active two-player state")
        check(value.get("scores", {}) == score_view(), "rejoined client score disagreement")
        client_reports[peer] = value

func _physics_process(delta: float) -> void:
    simulation_seconds += delta
    super._physics_process(delta)
    if ending: return
    if finished_match and Time.get_ticks_msec() - result_finished_at < 350:
        check(rematch_votes.is_empty(), "stale-round vote was accepted")
    if finished_match and rematch_votes.size() == 1: first_vote_seen = true
    if rejoin_requested and left_seen and client_reports.size() == 2 and active_match:
        var acknowledged: bool = true
        for state in players.values(): acknowledged = acknowledged and int(state["seq"]) > 0
        if acknowledged: finish_test()
    var now: int = Time.get_ticks_msec()
    if now - last_heartbeat > 5000:
        last_heartbeat = now
        var telemetry: Array = []
        for peer in players:
            var state: Dictionary = players[peer]
            telemetry.append({"slot": state["slot"], "seq": state["seq"], "fire": state["fire"], "aim": state["aim"], "hp": state["hp"], "input_age_ms": now - int(state["input_ms"])})
        print("COMBAT_HEARTBEAT round=%d state=%s" % [round_index, telemetry])
    if active_match and round_index <= match_target and now - round_started > 60000:
        check(false, "controlled duel exceeded 60 seconds")
        finish_test()
    if Time.get_ticks_msec() - test_started > 600000:
        check(false, "network combat overall timeout")
        finish_test()

func finish_test() -> void:
    ending = true
    if completed == match_target and left_seen:
        check(hit_count == match_target * 15, "expected exactly fifteen damaging hits per match")
        check(respawn_intervals.size() == match_target * 4, "expected four mid-match respawns per match")
    var summary: Dictionary = {"matches": completed, "results": results, "hits": hit_count,
        "shot_intervals_ms": shot_intervals, "shot_sim_intervals_ms": shot_sim_intervals_ms, "timing_samples": timing_samples, "respawn_intervals_ms": respawn_intervals,
        "rejoined": left_seen and client_reports.size() == 2, "failures": failures,
        "elapsed_seconds": float(Time.get_ticks_msec() - test_started) / 1000.0}
    var file := FileAccess.open(result_file, FileAccess.WRITE)
    file.store_string(JSON.stringify(summary, "  "))
    file.close()
    print("COMBAT_NETWORK matches=%d hits=%d respawns=%d rejoined=%s seconds=%.1f failures=%s" % [completed, hit_count, respawn_intervals.size(), summary["rejoined"], summary["elapsed_seconds"], failures])
    announce("done")
    await get_tree().create_timer(1.2).timeout
    get_tree().quit(0 if failures.is_empty() else 1)
