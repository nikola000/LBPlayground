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

	# Phase 2 elevation: 8 plateaus (4 lower + 4 upper), 8 ramps, 1 gradual school hill.
	var plateaus: Array = md.get("plateaus", [])
	var ramps: Array = md.get("ramps", [])
	var hills: Array = md.get("hills", [])
	check(plateaus.size() == 8, "expected 8 plateaus, got %d" % plateaus.size())
	check(ramps.size() == 8, "expected 8 ramps, got %d" % ramps.size())
	check(hills.size() == 1, "expected 1 school hill, got %d" % hills.size())

	var MapData = game.MapData
	# Lower plateau height = -1.8, upper plateau = 0.0, school hill = +0.8.
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-40.0, -76.0)), -1.8), "yellow lower plateau height wrong")
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-15.0, -76.0)), 0.0), "yellow upper plateau height wrong")
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-14.0, -2.0)), 0.8), "school hill peak height wrong")

	# Retaining wall blocks direct step across drop-off (away from ramp).
	check(MapData.step_blocked(md, Vector2(-27.0, -65.0), Vector2(-29.0, -65.0)), "retaining wall did not block drop-off")
	check(MapData.step_blocked(md, Vector2(-29.0, -65.0), Vector2(-27.0, -65.0)), "retaining wall did not block climb-up")

	# Ramp midpoint is -0.9 and step-by-step traversal along yellow_ramp_main is never blocked.
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-28.0, -76.0)), -0.9), "ramp midpoint height wrong")
	var prev_rp := Vector2(-22.5, -76.0)
	for step_i in range(1, 25):
		var cur_rp := Vector2(lerpf(-22.5, -33.5, float(step_i) / 24.0), -76.0)
		check(not MapData.step_blocked(md, prev_rp, cur_rp), "ramp traversal blocked at step %d (%s -> %s)" % [step_i, prev_rp, cur_rp])
		prev_rp = cur_rp

	# Gradual school hill traversal is smooth and never blocked.
	var prev_hp := Vector2(20.0, -2.0)
	for step_i in range(1, 30):
		var cur_hp := Vector2(lerpf(20.0, -14.0, float(step_i) / 29.0), -2.0)
		check(not MapData.step_blocked(md, prev_hp, cur_hp), "school hill blocked at step %d" % step_i)
		prev_hp = cur_hp

	# Low-to-high shot from lower plateau (-1.8 + 0.72 = -1.08) hits retaining wall on upper plateau (0.0).
	check(MapData.projectile_hits_terrain(md, Vector2(-26.0, -65.0), -1.8 + 0.72), "low-to-high shot was not blocked by retaining wall")
	check(not MapData.projectile_hits_terrain(md, Vector2(-36.0, -65.0), -1.8 + 0.72), "lower-plateau shot wrongly hit own floor")

	# Visual meshes for terrain, ramps, schoolyard, pitches, streets, and 34 cutaway-ready buildings exist on client.
	if not game.is_dedicated:
		for node_name in ["TerrainGrass", "Ramps", "RampCurbs", "Buildings", "Schoolyard", "SoccerPitch", "TennisCourt", "Streets"]:
			check(game.world_root.get_node_or_null(node_name) != null, "missing 3D mesh node: %s" % node_name)
		var bviews: Array = game.world_root.get_meta("building_views", [])
		check(bviews.size() == 34, "expected 34 cutaway building_views, got %d" % bviews.size())

	print("MAP_LB_CHECKS buildings=%d plateaus=%d ramps=%d spawns=%d bubbles=%d failures=%s" % [buildings.size(), plateaus.size(), ramps.size(), spawns.size(), bspots.size(), failures])
	quit(0 if failures.is_empty() else 1)
