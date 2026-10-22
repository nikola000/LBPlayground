extends SceneTree
func _initialize() -> void:
	var game: Node = load("res://scripts/main.gd").new()
	var failures: Array[String] = []
	var cases: Array = [
		[Vector2.UP, 0.0, Vector2(1, 0)],
		[Vector2.DOWN, 0.0, Vector2(-1, 0)],
		[Vector2.RIGHT, -PI * 0.5, Vector2(1, 0)],
		[Vector2.LEFT, -PI * 0.5, Vector2(-1, 0)],
		[Vector2.RIGHT * 0.4, -PI * 0.5, Vector2(0.4, 0)],
		[Vector2.ZERO, 1.2, Vector2.ZERO]
	]
	for entry in cases:
		var actual: Vector2 = game._directional_drive_intent(entry[0], entry[1])
		if actual.distance_to(entry[2]) > 0.001:
			failures.append("unexpected intent: " + str(entry) + " -> " + str(actual))
	var turn: Vector2 = game._directional_drive_intent(Vector2.RIGHT, 0.0)
	if turn.y <= 0.0: failures.append("rightward direction must turn right")
	game.free()
	print("DIRECTIONAL_MATH failures=", failures)
	quit(0 if failures.is_empty() else 1)
