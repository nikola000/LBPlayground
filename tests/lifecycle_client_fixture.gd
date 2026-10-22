extends "res://scripts/main.gd"
# Drop only after real ENet delivery. This tests application state convergence,
# not ENet retransmission or actual UDP packet shaping.
var discarded_snapshots: int = 0
var duplicate_checks: int = 0
var stale_checks: int = 0
var delivery_failures: Array[String] = []
var previous_state: Dictionary = {}
var saw_result: bool = false
var saw_vote: bool = false
var saw_rematch: bool = false
var saw_waiting_after_leave: bool = false
var highest_round: int = 0

@rpc("authority", "call_remote", "unreliable_ordered", 2)
func receive_snapshot(_snapshot: Dictionary) -> void:
    discarded_snapshots += 1

@rpc("authority", "call_remote", "reliable", 4)
func receive_lifecycle(snapshot: Dictionary) -> void:
    super.receive_lifecycle(snapshot)
    var accepted: Dictionary = current_result.duplicate(true)
    var count_before: int = lifecycle_count
    super.receive_lifecycle(snapshot)
    duplicate_checks += 1
    if current_result != accepted or lifecycle_count != count_before:
        delivery_failures.append("duplicate lifecycle changed state/counter")
    if not previous_state.is_empty():
        # Simulate a delayed old snapshot and reliable baseline after newer state.
        _apply_state(previous_state)
        super.receive_lifecycle(previous_state)
        stale_checks += 1
        if current_result != accepted or lifecycle_count != count_before:
            delivery_failures.append("older state rolled back a reliable update")
    previous_state = snapshot.duplicate(true)
    var incoming_round: int = int(snapshot.get("round", 0))
    if incoming_round > highest_round and highest_round > 0: saw_rematch = true
    highest_round = maxi(highest_round, incoming_round)
    saw_result = saw_result or bool(snapshot.get("finished", false))
    saw_vote = saw_vote or int(snapshot.get("votes", 0)) == 1
    saw_waiting_after_leave = saw_waiting_after_leave or (saw_result and not snapshot.get("active", false) and not snapshot.get("finished", false))

func verify_delivery() -> Array[String]:
    if discarded_snapshots == 0 or duplicate_checks < 10 or stale_checks < 10:
        delivery_failures.append("insufficient snapshot-loss/duplicate/stale samples")
    if not saw_result: delivery_failures.append("no reliable result")
    if highest_round > 2 and (not saw_vote or not saw_rematch):
        delivery_failures.append("reliable rematch/vote coverage missing")
    if not saw_waiting_after_leave and highest_round < 2:
        delivery_failures.append("no reliable reconnect baseline")
    print("LIFECYCLE_DELIVERY dropped=%d duplicates=%d stale=%d result=%s vote=%s new_round=%s waiting=%s failures=%s" % [discarded_snapshots, duplicate_checks, stale_checks, saw_result, saw_vote, saw_rematch, saw_waiting_after_leave, delivery_failures])
    return delivery_failures
