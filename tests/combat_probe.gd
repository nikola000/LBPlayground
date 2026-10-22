extends Node
# Test-only metadata/audit channel. No production movement or hit authority.
var context: Dictionary = {}

@rpc("authority", "call_remote", "reliable")
func set_context(value: Dictionary) -> void:
    context = value

@rpc("any_peer", "call_remote", "reliable")
func report(value: Dictionary) -> void:
    if get_parent().is_dedicated:
        get_parent().record_client_report(multiplayer.get_remote_sender_id(), value)
