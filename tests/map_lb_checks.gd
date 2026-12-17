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
	check(buildings.size() == 37, "expected 37 OSM buildings, got %d" % buildings.size())

	var counts: Dictionary = {}
	var school_heights: Dictionary = {}
	for b in buildings:
		var g: String = str(b.get("group", ""))
		counts[g] = int(counts.get(g, 0)) + 1
		if g == "school":
			school_heights[str(b.get("id", ""))] = float(b.get("height", 0.0))
	for grp in ["yellow", "blue", "red", "green"]:
		check(int(counts.get(grp, 0)) == 8, "group %s should have 8 buildings, got %d" % [grp, int(counts.get(grp, 0))])
	check(int(counts.get("school", 0)) == 4, "expected 4 school wings, got %d" % int(counts.get("school", 0)))
	check(float(school_heights.get("394509275_main", 0.0)) > float(school_heights.get("394509275_music", 0.0)), "school main must be taller than music wing")
	check(float(school_heights.get("394509275_music", 0.0)) > float(school_heights.get("394509275_gym", 0.0)), "school music wing must be taller than gym")
	check(md.get("areas", []).size() >= 3, "schoolyard and pitches missing")
	check(md.get("roads", []).size() >= 8, "cleaned Labudovo Brdo streets missing")

	# Every spawn point must be unblocked for TANK_RADIUS and well inside map bounds.
	var spawns: Array = game._map_spawns()
	check(spawns.size() == 8, "expected 8 spawns")
	for i in range(spawns.size()):
		var sp: Vector2 = spawns[i]
		check(not game._position_blocked(sp, 0), "spawn %d at %s is blocked" % [i, sp])

	# Every bubble spot must be unblocked for TANK_RADIUS.
	var bspots: Array = game._map_bubble_spots()
	check(bspots.size() == 7, "expected 7 bubble spots, got %d" % bspots.size())
	for i in range(bspots.size()):
		var bp: Vector2 = bspots[i]["pos"]
		check(not game._position_blocked(bp, 0), "bubble spot %d at %s is blocked" % [i, bp])

	# Candidate spots grid across entire map must contain >= 100 valid flat unblocked spots.
	var MapData = game.MapData
	var cspots: Array = md.get("candidate_spots", [])
	check(cspots.size() >= 100, "expected >= 100 candidate spots, got %d" % cspots.size())
	for c_raw in cspots:
		var cp: Vector2 = Vector2(c_raw)
		check(not game._position_blocked(cp, 0), "candidate spot %s is blocked" % cp)
		for dir in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
			check(not MapData.step_blocked(md, cp, cp + dir * 2.2), "candidate spot %s is not flat" % cp)

	# Center of any building must be blocked; outside map bounds must be blocked.
	var sample_b: Dictionary = buildings[0]
	var sample_center: Vector2 = sample_b["aabb"].get_center()
	check(game._position_blocked(sample_center, 0), "building interior was not blocked")
	var hx: float = float(md["half_x"])
	var hz: float = float(md["half_z"])
	check(game._position_blocked(Vector2(hx + 2.0, 0.0), 0), "east boundary was not enforced")
	check(game._position_blocked(Vector2(0.0, hz + 2.0), 0), "south boundary was not enforced")

	# Phase 2 elevation: 8 plateaus (4 lower + 4 upper), 8 ramps (4 central + 4 outer entrance), 2+ smooth hills.
	var plateaus: Array = md.get("plateaus", [])
	var ramps: Array = md.get("ramps", [])
	var hills: Array = md.get("hills", [])
	check(plateaus.size() == 8, "expected 8 plateaus, got %d" % plateaus.size())
	check(ramps.size() == 8, "expected 8 ramps (4 central + 4 outer), got %d" % ramps.size())
	check(hills.size() >= 2, "expected >= 2 hills (central + school), got %d" % hills.size())
	for b in buildings:
		if str(b.get("group", "")) in ["yellow", "blue", "red", "green"]:
			var bh: float = float(b.get("height", 0.0))
			check(bh >= 11.0 and bh <= 20.0, "soliter %s height %.2f outside 8-13F range" % [str(b.get("id", "")), bh])

	# Lower plateau height = -1.8 (outer 4 buildings), upper plateau = 0.0 (inner 4 closer to school), school hill = +0.8.
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-35.0, -90.0)), -1.8), "yellow outer/lower plateau height wrong")
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-24.0, -62.0)), 0.0), "yellow inner/upper plateau height wrong")
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-35.0, 90.0)), -1.8), "green outer/lower plateau height wrong")
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-24.0, 64.0)), 0.0), "green inner/upper plateau height wrong")
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-29.0, -2.0)), 0.8), "school center height wrong")
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-29.0, -30.0)), 0.8), "school north wing height wrong")
	check(is_equal_approx(MapData.get_ground_height(md, Vector2(-29.0, 26.0)), 0.8), "school south wing height wrong")
	for ar in md.get("areas", []):
		if str(ar.get("kind", "")) == "pitch":
			for pt in ar["poly"]:
				check(is_equal_approx(MapData.get_ground_height(md, pt), 0.8), "pitch vertex %s is tilted (not flat at +0.8)" % pt)

	# Retaining wall blocks direct step across drop-off (away from central ramp, across yellow upper/lower shared edge).
	var lower_pl: Dictionary = plateaus[1]  # yellow_lower
	var lp: PackedVector2Array = lower_pl["poly"]
	var edge_mid: Vector2 = lp[lp.size() - 1].lerp(lp[0], 0.12)
	var pl_center := Vector2.ZERO
	for pt in lp:
		pl_center += pt
	pl_center /= float(lp.size())
	var inward: Vector2 = (pl_center - edge_mid).normalized()
	var inside_pt: Vector2 = edge_mid + inward * 2.5
	var outside_pt: Vector2 = edge_mid - inward * 2.5
	check(MapData.step_blocked(md, outside_pt, inside_pt), "retaining wall did not block drop-off")
	check(MapData.step_blocked(md, inside_pt, outside_pt), "retaining wall did not block climb-up")

	# Every ramp midpoint matches lerpf(y0, y1, 0.5) and step-by-step traversal along every ramp is never blocked.
	for rm in ramps:
		var s: Vector2 = rm["start"]
		var e: Vector2 = rm["end"]
		var mid: Vector2 = s.lerp(e, 0.5)
		var expected_mid: float = lerpf(float(rm["y0"]), float(rm["y1"]), 0.5)
		check(is_equal_approx(MapData.get_ground_height(md, mid), expected_mid), "ramp %s midpoint height wrong" % rm["id"])
		var prev_rp: Vector2 = s
		for step_i in range(1, 21):
			var cur_rp: Vector2 = s.lerp(e, float(step_i) / 20.0)
			check(not MapData.step_blocked(md, prev_rp, cur_rp), "ramp %s blocked at step %d" % [rm["id"], step_i])
			prev_rp = cur_rp

	# Gradual school hill traversal is smooth and never blocked.
	var prev_hp := Vector2(22.0, -2.0)
	for step_i in range(1, 30):
		var cur_hp := Vector2(lerpf(22.0, -22.0, float(step_i) / 29.0), -2.0)
		check(not MapData.step_blocked(md, prev_hp, cur_hp), "school hill blocked at step %d" % step_i)
		prev_hp = cur_hp

	# Low-to-high shot from lower plateau (-1.8 + 0.72 = -1.08) hits retaining wall on upper plateau (0.0).
	check(MapData.projectile_hits_terrain(md, Vector2(-10.0, 74.0), -1.8 + 0.72), "low-to-high shot was not blocked by retaining wall")
	check(not MapData.projectile_hits_terrain(md, Vector2(-10.0, 84.0), -1.8 + 0.72), "lower-plateau shot wrongly hit own floor")

	# Center tactical cover obstacles must exist and block movement/shells.
	var obstacles: Array = md.get("obstacles", [])
	check(obstacles.size() >= 8, "expected >= 8 center cover obstacles, got %d" % obstacles.size())
	for ob in obstacles:
		check(game._position_blocked(ob["aabb"].get_center(), 0), "obstacle %s center was not blocked" % str(ob.get("id", "")))

	# Visual meshes for terrain, ramps, schoolyard, pitches, streets, obstacles, and 37 cutaway-ready buildings exist on client.
	if not game.is_dedicated:
		for node_name in ["TerrainGrass", "LowerPlateaus", "UpperPlateaus", "RetainingWalls", "Ramps", "RampCurbs", "Buildings", "Obstacles", "SoccerPitch", "TennisCourt", "Streets"]:
			check(game.world_root.get_node_or_null(node_name) != null, "missing 3D mesh node: %s" % node_name)
		var bviews: Array = game.world_root.get_meta("building_views", [])
		check(bviews.size() == 37, "expected 37 cutaway building_views, got %d" % bviews.size())

	print("MAP_LB_CHECKS buildings=%d plateaus=%d ramps=%d spawns=%d bubbles=%d failures=%s" % [buildings.size(), plateaus.size(), ramps.size(), spawns.size(), bspots.size(), failures])
	quit(0 if failures.is_empty() else 1)
