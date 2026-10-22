extends SceneTree
func _initialize() -> void:
    var game: Node = load("res://tests/combat_server_fixture.gd").new()
    game.name = "Main"
    root.add_child(game)
