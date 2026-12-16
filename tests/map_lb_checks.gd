extends SceneTree
## Verification for the real Labudovo Brdo OSM map (4x8 residential groups + school + schoolyard).

var failures: Array[String] = []
var game: Node

func check(ok: bool, message: String) -> void:
	if not ok:
		failures.append(message)

func _initialize() -> void:
	game = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	call_deferred("run_checks")

func run_checks() -> void:
	await process_frame
	var md: Dictionary = game.map_data
	var buildings: Array = md.get("buildings", [])
	check(buildings.size() == 34, "expected 34 OSM buildings, got %d" % buildings.size())

	var counts: Dictionary = {}
	for b in buildings:
		var g: String = str(b.get("group", ""))
		counts[g] = int(counts.get(g, 0)) + 1
	for grp in ["yellow", "blue", "red", "green"]:
		check(int(counts.get(grp, 0)) == 8, "group %s should have 8 buildings, got %d" % [grp, int(counts.get(grp, 0))])
	check(int(counts.get("school", 0)) == 1, "school building missing")
	check(md.get("areas", []).size() >= 3, "schoolyard and pitches missing")
	check(md.get("roads", []).size() >= 20, "OSM streets missing")

	# Every spawn point must be unblocked for TANK_RADIUS and well inside map bounds.
	var spawns: Array = game._map_spawns()
	check(spawns.size() == 8, "expected 8 spawns")
	for i in range(spawns.size()):
		var sp: Vector2 = spawns[i]
		check(not game._position_blocked(sp, 0), "spawn %d at %s is blocked" % [i, sp])

	# Every bubble spot must be unblocked for TANK_RADIUS.
	var bspots: Array = game._map_bubble_spots()
	check(bspots.size() == 5, "expected 5 bubble spots")
	for i in range(bspots.size()):
		var bp: Vector2 = bspots[i]["pos"]
		check(not game._position_blocked(bp, 0), "bubble spot %d at %s is blocked" % [i, bp])

	# Center of any building must be blocked; outside map bounds must be blocked.
	var sample_b: Dictionary = buildings[0]
	var sample_center: Vector2 = sample_b["aabb"].get_center()
	check(game._position_blocked(sample_center, 0), "building interior was not blocked")
	var hx: float = float(md["half_x"])
	var hz: float = float(md["half_z"])
	check(game._position_blocked(Vector2(hx + 2.0, 0.0), 0), "east boundary was not enforced")
	check(game._position_blocked(Vector2(0.0, hz + 2.0), 0), "south boundary was not enforced")

	# Visual meshes for all 4 groups, school, schoolyard, pitches, and streets exist on client.
	if not game.is_dedicated:
		for node_name in ["Buildings_yellow", "Buildings_blue", "Buildings_red", "Buildings_green", "Buildings_school", "Schoolyard", "SoccerPitch", "TennisCourt", "Streets"]:
			check(game.world_root.get_node_or_null(node_name) != null, "missing 3D mesh node: %s" % node_name)

	print("MAP_LB_CHECKS buildings=%d spawns=%d bubbles=%d failures=%s" % [buildings.size(), spawns.size(), bspots.size(), failures])
	quit(0 if failures.is_empty() else 1)
