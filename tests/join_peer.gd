extends SceneTree
var game: Node
func _initialize() -> void:
    game = load("res://scenes/main.tscn").instantiate()
    root.add_child(game)
    call_deferred("run_peer")
func run_peer() -> void:
    game.server_field.text = "127.0.0.1"
    game._connect_or_disconnect()
    await create_timer(1.8).timeout
    game._reset_connection("join peer leaving")
    await create_timer(0.3).timeout
    quit()
