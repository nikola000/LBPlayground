extends RefCounted
## Pure 3D arena, tank, shell, bubble geometry and transient VFX builders.

const MapData = preload("res://scripts/map_data.gd")


static func material(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.86
	return mat


static func make_cube(parent: Node3D, cube_size: Vector3, at: Vector3, mat: Material) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = cube_size
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.material_override = mat
	part.position = at
	parent.add_child(part)
	return part


static func _ensure_ccw_xz(poly: PackedVector2Array) -> PackedVector2Array:
	var area2: float = 0.0
	var n: int = poly.size()
	for i in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		area2 += a.x * b.y - b.x * a.y
	if area2 < 0.0:
		var rev := PackedVector2Array()
		for i in range(n - 1, -1, -1):
			rev.append(poly[i])
		return rev
	return poly


static func _add_flat_polygon(st: SurfaceTool, poly: PackedVector2Array, y: float) -> void:
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	if tris.size() < 3:
		return
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	for i in range(0, tris.size(), 3):
		var p0: Vector2 = poly[tris[i]]
		var p1: Vector2 = poly[tris[i + 1]]
		var p2: Vector2 = poly[tris[i + 2]]
		st.add_vertex(Vector3(p0.x, y, p0.y))
		st.add_vertex(Vector3(p1.x, y, p1.y))
		st.add_vertex(Vector3(p2.x, y, p2.y))


static func _subdivide_terrain_tri(st: SurfaceTool, p0: Vector2, p1: Vector2, p2: Vector2, map_data: Dictionary, y_offset: float, depth: int) -> void:
	var max_e2: float = maxf(p0.distance_squared_to(p1), maxf(p1.distance_squared_to(p2), p2.distance_squared_to(p0)))
	if depth < 4 and max_e2 > 6.25:
		var m01: Vector2 = p0.lerp(p1, 0.5)
		var m12: Vector2 = p1.lerp(p2, 0.5)
		var m20: Vector2 = p2.lerp(p0, 0.5)
		_subdivide_terrain_tri(st, p0, m01, m20, map_data, y_offset, depth + 1)
		_subdivide_terrain_tri(st, m01, p1, m12, map_data, y_offset, depth + 1)
		_subdivide_terrain_tri(st, m20, m12, p2, map_data, y_offset, depth + 1)
		_subdivide_terrain_tri(st, m01, m12, m20, map_data, y_offset, depth + 1)
		return
	st.add_vertex(Vector3(p0.x, MapData.get_ground_height(map_data, p0) + y_offset, p0.y))
	st.add_vertex(Vector3(p1.x, MapData.get_ground_height(map_data, p1) + y_offset, p1.y))
	st.add_vertex(Vector3(p2.x, MapData.get_ground_height(map_data, p2) + y_offset, p2.y))


static func _add_terrain_polygon(st: SurfaceTool, poly: PackedVector2Array, map_data: Dictionary, y_offset: float) -> void:
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	if tris.size() < 3:
		return
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	for i in range(0, tris.size(), 3):
		_subdivide_terrain_tri(st, poly[tris[i]], poly[tris[i + 1]], poly[tris[i + 2]], map_data, y_offset, 0)


static func _add_building_walls(st: SurfaceTool, poly_in: PackedVector2Array, base_y: float, h: float) -> void:
	var poly: PackedVector2Array = _ensure_ccw_xz(poly_in)
	var n: int = poly.size()
	var bottom_y: float = base_y - 1.2
	var top_y: float = base_y + h
	for i in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var edge: Vector2 = b - a
		if edge.length_squared() < 0.0001:
			continue
		var outward := Vector3(edge.y, 0.0, -edge.x).normalized()
		st.set_normal(outward)
		var v0 := Vector3(a.x, bottom_y, a.y)
		var v1 := Vector3(b.x, bottom_y, b.y)
		var v2 := Vector3(b.x, top_y, b.y)
		var v3 := Vector3(a.x, top_y, a.y)
		st.add_vertex(v0)
		st.add_vertex(v1)
		st.add_vertex(v2)
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v3)


static func _point_in_any_plateau(map_data: Dictionary, p: Vector2) -> bool:
	for pl in map_data.get("plateaus", []):
		var ab: Rect2 = pl["aabb"]
		if ab.has_point(p) and Geometry2D.is_point_in_polygon(p, pl["poly"]):
			return true
	return false


static func _add_road_strip(st: SurfaceTool, pts: PackedVector2Array, width: float, map_data: Dictionary, y_offset: float, is_footpath: bool = false) -> void:
	var n_pts: int = pts.size()
	if n_pts < 2:
		return
	var half_w: float = width * 0.5
	var vertex_perps: Array[Vector2] = []
	for i in range(n_pts):
		var t_prev: Vector2 = (pts[i] - pts[i - 1]).normalized() if i > 0 and pts[i].distance_squared_to(pts[i - 1]) > 0.001 else Vector2.ZERO
		var t_next: Vector2 = (pts[i + 1] - pts[i]).normalized() if i < n_pts - 1 and pts[i + 1].distance_squared_to(pts[i]) > 0.001 else Vector2.ZERO
		var tang: Vector2 = t_prev + t_next
		if tang.length_squared() < 0.001:
			tang = t_next if t_next.length_squared() > 0.001 else t_prev
		tang = tang.normalized()
		var avg_p := Vector2(-tang.y, tang.x)
		# Scale miter slightly at bends (clamped to 1.6x) so corners join cleanly without spikes.
		var ref_p: Vector2 = Vector2(-t_next.y, t_next.x) if t_next.length_squared() > 0.001 else Vector2(-t_prev.y, t_prev.x)
		var dot_val: float = absf(avg_p.dot(ref_p))
		var miter: float = minf(1.6, 1.0 / maxf(0.45, dot_val))
		vertex_perps.append(avg_p * (half_w * miter))
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	for i in range(n_pts - 1):
		var seg_a: Vector2 = pts[i]
		var seg_b: Vector2 = pts[i + 1]
		var length: float = seg_a.distance_to(seg_b)
		if length < 0.05:
			continue
		var perp_a: Vector2 = vertex_perps[i]
		var perp_b: Vector2 = vertex_perps[i + 1]
		var steps: int = maxi(1, int(ceilf(length / 1.5)))
		for s in range(steps):
			var t0: float = float(s) / float(steps)
			var t1: float = float(s + 1) / float(steps)
			var a: Vector2 = seg_a.lerp(seg_b, t0)
			var b: Vector2 = seg_a.lerp(seg_b, t1)
			if is_footpath and _point_in_any_plateau(map_data, a.lerp(b, 0.5)):
				continue
			var pa_off: Vector2 = perp_a.lerp(perp_b, t0)
			var pb_off: Vector2 = perp_a.lerp(perp_b, t1)
			var p0: Vector2 = a - pa_off
			var p1: Vector2 = a + pa_off
			var p2: Vector2 = b + pb_off
			var p3: Vector2 = b - pb_off
			var h0: float = MapData.get_ground_height(map_data, p0)
			var h1: float = MapData.get_ground_height(map_data, p1)
			var h2: float = MapData.get_ground_height(map_data, p2)
			var h3: float = MapData.get_ground_height(map_data, p3)
			var hmin: float = minf(minf(h0, h1), minf(h2, h3))
			var hmax: float = maxf(maxf(h0, h1), maxf(h2, h3))
			if hmax - hmin > 0.55:
				continue
			st.add_vertex(Vector3(p0.x, h0 + y_offset, p0.y))
			st.add_vertex(Vector3(p1.x, h1 + y_offset, p1.y))
			st.add_vertex(Vector3(p2.x, h2 + y_offset, p2.y))
			st.add_vertex(Vector3(p0.x, h0 + y_offset, p0.y))
			st.add_vertex(Vector3(p2.x, h2 + y_offset, p2.y))
			st.add_vertex(Vector3(p3.x, h3 + y_offset, p3.y))


static func _build_terrain_mesh(world_root: Node3D, map_data: Dictionary, hx: float, hz: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 88
	var rows: int = 132
	var x0: float = -hx - 2.0
	var z0: float = -hz - 2.0
	var dx: float = (hx * 2.0 + 4.0) / float(cols)
	var dz: float = (hz * 2.0 + 4.0) / float(rows)
	for ix in range(cols):
		for iz in range(rows):
			var px0: float = x0 + float(ix) * dx
			var pz0: float = z0 + float(iz) * dz
			var px1: float = px0 + dx
			var pz1: float = pz0 + dz
			var pts: Array[Vector2] = [Vector2(px0, pz0), Vector2(px1, pz0), Vector2(px1, pz1), Vector2(px0, pz1)]
			var verts: Array[Vector3] = []
			for pt in pts:
				var y: float = MapData.get_base_terrain_height(map_data, pt) - 0.025
				verts.append(Vector3(pt.x, y, pt.y))
			st.add_vertex(verts[0])
			st.add_vertex(verts[1])
			st.add_vertex(verts[2])
			st.add_vertex(verts[0])
			st.add_vertex(verts[2])
			st.add_vertex(verts[3])
	st.generate_normals()
	_commit_mesh(world_root, st, material(Color("2d4238")), "TerrainGrass")


static func _add_wall_quad(st: SurfaceTool, a: Vector2, b: Vector2, y_bot_a: float, y_top_a: float, y_bot_b: float, y_top_b: float) -> void:
	var v0 := Vector3(a.x, y_bot_a, a.y)
	var v1 := Vector3(b.x, y_bot_b, b.y)
	var v2 := Vector3(b.x, y_top_b, b.y)
	var v3 := Vector3(a.x, y_top_a, a.y)
	st.add_vertex(v0)
	st.add_vertex(v1)
	st.add_vertex(v2)
	st.add_vertex(v0)
	st.add_vertex(v2)
	st.add_vertex(v3)


static func _add_solid_strip(st: SurfaceTool, a0: Vector2, a1: Vector2, b1: Vector2, b0: Vector2, ya_bot: float, ya_top: float, yb_bot: float, yb_top: float) -> void:
	# Top face
	st.add_vertex(Vector3(a0.x, ya_top, a0.y))
	st.add_vertex(Vector3(a1.x, ya_top, a1.y))
	st.add_vertex(Vector3(b1.x, yb_top, b1.y))
	st.add_vertex(Vector3(a0.x, ya_top, a0.y))
	st.add_vertex(Vector3(b1.x, yb_top, b1.y))
	st.add_vertex(Vector3(b0.x, yb_top, b0.y))
	# Side 0 (a0 -> b0)
	_add_wall_quad(st, a0, b0, ya_bot, ya_top, yb_bot, yb_top)
	# Side 1 (a1 -> b1)
	_add_wall_quad(st, a1, b1, ya_bot, ya_top, yb_bot, yb_top)
	# Start cap (a0 -> a1)
	_add_wall_quad(st, a0, a1, ya_bot, ya_top, ya_bot, ya_top)
	# End cap (b0 -> b1)
	_add_wall_quad(st, b0, b1, yb_bot, yb_top, yb_bot, yb_top)


static func _subtract_intervals(cuts: Array) -> Array:
	var intervals: Array = [[0.0, 1.0]]
	for cut in cuts:
		var c0: float = float(cut[0])
		var c1: float = float(cut[1])
		var next_list: Array = []
		for seg in intervals:
			var s0: float = float(seg[0])
			var s1: float = float(seg[1])
			if c1 <= s0 or c0 >= s1:
				next_list.append([s0, s1])
			else:
				if c0 > s0:
					next_list.append([s0, c0])
				if c1 < s1:
					next_list.append([c1, s1])
		intervals = next_list
	return intervals


static func _build_plateaus_and_ramps(world_root: Node3D, map_data: Dictionary) -> void:
	var lower_paver_mat: StandardMaterial3D = material(Color("8f948e"))
	var upper_paver_mat: StandardMaterial3D = material(Color("a3a8a1"))
	var wall_mat: StandardMaterial3D = material(Color("586066"))
	var cap_mat: StandardMaterial3D = material(Color("7d8480"))
	var ramp_mat: StandardMaterial3D = material(Color("9ea6a0"))
	var curb_mat: StandardMaterial3D = material(Color("525a60"))

	var lower_st := SurfaceTool.new()
	lower_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var upper_st := SurfaceTool.new()
	upper_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_st := SurfaceTool.new()
	wall_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap_st := SurfaceTool.new()
	cap_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_lower: bool = false
	var has_upper: bool = false
	var has_walls: bool = false
	var has_caps: bool = false
	var ramps: Array = map_data.get("ramps", [])

	for pl in map_data.get("plateaus", []):
		var poly: PackedVector2Array = _ensure_ccw_xz(pl["poly"])
		var kind: String = str(pl.get("kind", "lower"))
		var elev: float = float(pl.get("elevation", 0.0))
		if kind == "lower":
			has_lower = true
			_add_flat_polygon(lower_st, poly, elev + 0.015)
		else:
			has_upper = true
			_add_flat_polygon(upper_st, poly, elev + 0.015)
			var n: int = poly.size()
			for i in range(n):
				var a: Vector2 = poly[i]
				var b: Vector2 = poly[(i + 1) % n]
				var d: Vector2 = b - a
				var edge_len: float = d.length()
				if edge_len < 0.2:
					continue
				var edge_dir: Vector2 = d / edge_len
				var out: Vector2 = Vector2(edge_dir.y, -edge_dir.x)
				var edge_mid: Vector2 = a.lerp(b, 0.5)
				if Geometry2D.is_point_in_polygon(edge_mid + out * 0.25, poly):
					out = -out
				var cuts: Array = []
				for rm in ramps:
					var rm_mid: Vector2 = Vector2(rm["start"]).lerp(rm["end"], 0.5)
					var rel: Vector2 = rm_mid - a
					var perp_dist: float = absf(rel.dot(out))
					var proj: float = rel.dot(edge_dir)
					var hw: float = float(rm["width"]) * 0.5
					if perp_dist < 6.0 and proj + hw + 0.1 > 0.0 and proj - hw - 0.1 < edge_len:
						cuts.append([clampf((proj - hw - 0.1) / edge_len, 0.0, 1.0), clampf((proj + hw + 0.1) / edge_len, 0.0, 1.0)])
				var kept: Array = _subtract_intervals(cuts)
				for seg in kept:
					var t0: float = float(seg[0])
					var t1: float = float(seg[1])
					if (t1 - t0) * edge_len < 0.15:
						continue
					var sa: Vector2 = a.lerp(b, t0)
					var sb: Vector2 = a.lerp(b, t1)
					has_walls = true
					_add_wall_quad(wall_st, sa, sb, -2.2, elev + 0.015, -2.2, elev + 0.015)
					var seg_mid: Vector2 = sa.lerp(sb, 0.5)
					if MapData.get_base_terrain_height(map_data, seg_mid + out * 0.6) < elev - 0.35:
						has_caps = true
						_add_solid_strip(cap_st, sa - out * 0.15, sa + out * 0.15, sb + out * 0.15, sb - out * 0.15, elev + 0.015, elev + 0.115, elev + 0.015, elev + 0.115)

	if has_lower:
		lower_st.generate_normals()
		_commit_mesh(world_root, lower_st, lower_paver_mat, "LowerPlateaus")
	if has_upper:
		upper_st.generate_normals()
		_commit_mesh(world_root, upper_st, upper_paver_mat, "UpperPlateaus")
	if has_walls:
		wall_st.generate_normals()
		_commit_mesh(world_root, wall_st, wall_mat, "RetainingWalls")
	if has_caps:
		cap_st.generate_normals()
		_commit_mesh(world_root, cap_st, cap_mat, "RetainingCaps")

	# Solid 3D sloped concrete ramps bridging upper and lower plateaus
	var ramp_st := SurfaceTool.new()
	ramp_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curb_st := SurfaceTool.new()
	curb_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_ramps: bool = false
	for rm in ramps:
		var s: Vector2 = rm["start"]
		var e: Vector2 = rm["end"]
		var d: Vector2 = e - s
		var length: float = d.length()
		if length < 0.2:
			continue
		has_ramps = true
		var fwd: Vector2 = d / length
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var hw: float = float(rm["width"]) * 0.5
		var y0: float = float(rm["y0"]) + 0.025
		var y1: float = float(rm["y1"]) + 0.025
		var a0: Vector2 = s - right * hw
		var a1: Vector2 = s + right * hw
		var b1: Vector2 = e + right * hw
		var b0: Vector2 = e - right * hw
		_add_solid_strip(ramp_st, a0, a1, b1, b0, -2.2, y0, -2.2, y1)
		for side in [-1.0, 1.0]:
			var inner: Vector2 = right * (hw * side)
			var outer: Vector2 = right * ((hw + 0.34) * side)
			_add_solid_strip(curb_st, s + inner, s + outer, e + outer, e + inner, y0 - 0.05, y0 + 0.26, y1 - 0.05, y1 + 0.26)
	if has_ramps:
		ramp_st.generate_normals()
		_commit_mesh(world_root, ramp_st, ramp_mat, "Ramps")
		curb_st.generate_normals()
		_commit_mesh(world_root, curb_st, curb_mat, "RampCurbs")


static func _commit_mesh(parent: Node3D, st: SurfaceTool, mat: StandardMaterial3D, mesh_name: String) -> void:
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)


static func build_world(world_root: Node3D, map_data: Dictionary) -> Camera3D:
	var hx: float = float(map_data.get("half_x", 65.0))
	var hz: float = float(map_data.get("half_z", 102.5))
	var span_x: float = hx * 2.0 + 4.0
	var span_z: float = hz * 2.0 + 4.0
	_build_terrain_mesh(world_root, map_data, hx, hz)
	_build_plateaus_and_ramps(world_root, map_data)

	# Sports pitches from real OSM polygons sitting cleanly on the flat school hill.
	var soccer_st := SurfaceTool.new()
	soccer_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tennis_st := SurfaceTool.new()
	tennis_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_soccer: bool = false
	var has_tennis: bool = false
	for area in map_data.get("areas", []):
		var poly: PackedVector2Array = area["poly"]
		if str(area["kind"]) == "pitch":
			if "tennis" in str(area.get("sport", "")):
				_add_terrain_polygon(tennis_st, poly, map_data, 0.045)
				has_tennis = true
			else:
				_add_terrain_polygon(soccer_st, poly, map_data, 0.045)
				has_soccer = true
	if has_soccer:
		_commit_mesh(world_root, soccer_st, material(Color("3b8252")), "SoccerPitch")
	if has_tennis:
		_commit_mesh(world_root, tennis_st, material(Color("b85e3c")), "TennisCourt")

	# Real OSM streets and footpaths conforming to terrain height.
	var asphalt_st := SurfaceTool.new()
	asphalt_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var path_st := SurfaceTool.new()
	path_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_asphalt: bool = false
	var has_path: bool = false
	for road in map_data.get("roads", []):
		var kind: String = str(road["kind"])
		var pts: PackedVector2Array = road["pts"]
		var w: float = float(road["width"])
		if kind in ["tertiary", "residential", "service"]:
			_add_road_strip(asphalt_st, pts, w, map_data, 0.048, false)
			has_asphalt = true
		else:
			_add_road_strip(path_st, pts, w, map_data, 0.040, true)
			has_path = true
	if has_asphalt:
		_commit_mesh(world_root, asphalt_st, material(Color("343e45")), "Streets")
	if has_path:
		_commit_mesh(world_root, path_st, material(Color("687378")), "Footpaths")

	# Real 34 OSM buildings: individual cutaway-ready meshes sitting on their real plateau height.
	var group_colors: Dictionary = {
		"yellow": Color("d5b962"),
		"blue": Color("7d9eb8"),
		"red": Color("c07b72"),
		"green": Color("7da688"),
		"school": Color("d4d8d2"),
		"other": Color("939994")
	}
	var roof_colors: Dictionary = {
		"yellow": Color("546e55"),
		"blue": Color("476253"),
		"red": Color("526b54"),
		"green": Color("45644e"),
		"school": Color("8d9699"),
		"other": Color("5c635f")
	}
	var building_views: Array[Dictionary] = []
	var bld_root := Node3D.new()
	bld_root.name = "Buildings"
	world_root.add_child(bld_root)
	for b in map_data.get("buildings", []):
		var grp: String = str(b.get("group", "other"))
		var poly: PackedVector2Array = b["poly"]
		var h: float = float(b.get("height", 6.0))
		var base_y: float = MapData.building_base_height(map_data, b)
		var wst := SurfaceTool.new()
		wst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_building_walls(wst, poly, base_y, h)
		var rst := SurfaceTool.new()
		rst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_flat_polygon(rst, poly, base_y + h)
		var mesh := ArrayMesh.new()
		wst.commit(mesh)
		rst.commit(mesh)
		var wmat: StandardMaterial3D = material(group_colors.get(grp, Color("939994")))
		wmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var rmat: StandardMaterial3D = material(roof_colors.get(grp, Color("5c635f")))
		rmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var mi := MeshInstance3D.new()
		mi.name = "B_%s" % str(b.get("id", ""))
		mi.mesh = mesh
		mi.set_surface_override_material(0, wmat)
		if mesh.get_surface_count() > 1:
			mi.set_surface_override_material(1, rmat)
		bld_root.add_child(mi)
		building_views.append({
			"node": mi,
			"wmat": wmat,
			"rmat": rmat,
			"aabb": b["aabb"],
			"top_y": base_y + h,
			"alpha": 1.0
		})
	world_root.set_meta("building_views", building_views)

	# Perimeter walls around the playable sector.
	var wall_base: StandardMaterial3D = material(Color("3b4d5a"))
	var wall_trim: StandardMaterial3D = material(Color("688192"))
	var wx: float = hx + 0.7
	var wz: float = hz + 0.7
	for x in [-wx, wx]:
		make_cube(world_root, Vector3(1.4, 2.7, span_z), Vector3(x, -0.85, 0.0), wall_base)
		make_cube(world_root, Vector3(1.55, 0.28, span_z), Vector3(x, 0.55, 0.0), wall_trim)
	for z in [-wz, wz]:
		make_cube(world_root, Vector3(span_x, 2.7, 1.4), Vector3(0.0, -0.85, z), wall_base)
		make_cube(world_root, Vector3(span_x, 0.28, 1.55), Vector3(0.0, 0.55, z), wall_trim)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56, -32, 0)
	sun.light_color = Color("fff6e5")
	sun.light_energy = 1.24
	world_root.add_child(sun)
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("13222e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a2c0d4")
	env.ambient_light_energy = 0.90
	sky.environment = env
	world_root.add_child(sky)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 32, 22)
	camera.fov = 64.0
	camera.far = 260.0
	world_root.add_child(camera)
	camera.look_at(Vector3.ZERO)
	camera.current = true
	return camera


static func build_tank_view(world_root: Node3D, slot: int, colors: Array) -> Dictionary:
	var root := Node3D.new()
	root.name = "TankSlot_%d" % slot
	var initial := Vector2(-6.0 + float(slot) * 1.7, 0.0)
	root.position = Vector3(initial.x, 0.38, initial.y)
	world_root.add_child(root)
	var c: Color = colors[slot % colors.size()]
	var body_mat: StandardMaterial3D = material(c)
	var trim_mat: StandardMaterial3D = material(c.darkened(0.24))
	var track_mat: StandardMaterial3D = material(Color("1b2831"))
	var metal_mat: StandardMaterial3D = material(Color("63747c"))
	make_cube(root, Vector3(1.65, 0.56, 2.24), Vector3(0, -0.02, 0), body_mat)
	var glacis: MeshInstance3D = make_cube(root, Vector3(1.48, 0.24, 0.62), Vector3(0, 0.22, -0.82), trim_mat)
	glacis.rotation_degrees.x = 18.0
	make_cube(root, Vector3(0.45, 0.54, 2.52), Vector3(-0.96, -0.08, 0.0), track_mat)
	make_cube(root, Vector3(0.45, 0.54, 2.52), Vector3(0.96, -0.08, 0.0), track_mat)
	make_cube(root, Vector3(0.48, 0.10, 2.40), Vector3(-0.96, 0.23, 0.0), trim_mat)
	make_cube(root, Vector3(0.48, 0.10, 2.40), Vector3(0.96, 0.23, 0.0), trim_mat)
	make_cube(root, Vector3(1.10, 0.14, 0.42), Vector3(0, 0.24, 0.80), track_mat)
	make_cube(root, Vector3(0.18, 0.18, 0.26), Vector3(-0.42, 0.08, 1.15), metal_mat)
	make_cube(root, Vector3(0.18, 0.18, 0.26), Vector3(0.42, 0.08, 1.15), metal_mat)
	make_cube(root, Vector3(0.05, 0.85, 0.05), Vector3(0.68, 0.65, 0.92), metal_mat)
	var turret := Node3D.new()
	turret.position.y = 0.50
	root.add_child(turret)
	var turret_mesh := CylinderMesh.new()
	turret_mesh.top_radius = 0.52
	turret_mesh.bottom_radius = 0.74
	turret_mesh.height = 0.42
	var dome := MeshInstance3D.new()
	dome.mesh = turret_mesh
	dome.material_override = body_mat
	turret.add_child(dome)
	make_cube(turret, Vector3(0.44, 0.14, 0.44), Vector3(-0.14, 0.24, 0.14), trim_mat)
	var barrel := Node3D.new()
	barrel.name = "Barrel"
	turret.add_child(barrel)
	make_cube(barrel, Vector3(0.32, 0.30, 0.42), Vector3(0, 0.0, -0.58), trim_mat)
	make_cube(barrel, Vector3(0.22, 0.22, 1.56), Vector3(0, 0.0, -1.04), metal_mat)
	make_cube(barrel, Vector3(0.32, 0.32, 0.36), Vector3(0, 0.0, -1.78), track_mat)
	var aim_guide := Node3D.new()
	aim_guide.name = "AimGuide"
	turret.add_child(aim_guide)
	var aim_mat := StandardMaterial3D.new()
	aim_mat.albedo_color = Color(1.0, 0.94, 0.65, 0.58)
	aim_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	aim_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	for z_offset in [-3.4, -5.6, -7.8]:
		make_cube(aim_guide, Vector3(0.09, 0.03, 0.9), Vector3(0, -0.10, z_offset), aim_mat)
	make_cube(aim_guide, Vector3(0.20, 0.04, 0.20), Vector3(0, -0.10, -9.6), aim_mat)
	var shield_mesh := TorusMesh.new()
	shield_mesh.inner_radius = 1.24
	shield_mesh.outer_radius = 1.44
	shield_mesh.rings = 24
	shield_mesh.ring_segments = 12
	var shield_mat := StandardMaterial3D.new()
	shield_mat.albedo_color = Color(0.42, 0.90, 1.0, 0.56)
	shield_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	shield_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var shield_ring := MeshInstance3D.new()
	shield_ring.name = "ShieldRing"
	shield_ring.mesh = shield_mesh
	shield_ring.material_override = shield_mat
	shield_ring.position = Vector3(0, 0.16, 0)
	root.add_child(shield_ring)
	var nametag := Label3D.new()
	nametag.text = "YOU P1 P2 P3 P4 P5 P6 P7 P8"
	nametag.font_size = 42
	nametag.pixel_size = 0.011
	nametag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nametag.position.y = 1.75
	root.add_child(nametag)
	var health := Label3D.new()
	health.text = "0123456789 HP SHIELD RESPAWNING"
	health.font_size = 32
	health.pixel_size = 0.011
	health.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	health.position.y = 1.29
	root.add_child(health)
	return {"root": root, "turret": turret, "barrel": barrel, "health": health, "tag": nametag, "shield": shield_ring, "aim_guide": aim_guide, "peer": 0}


static func create_shell_view(world_root: Node3D, p: Vector2, powered: bool) -> Node3D:
	var shot := Node3D.new()
	var core_mesh := SphereMesh.new()
	core_mesh.radius = 0.25 if powered else 0.20
	core_mesh.height = 0.50 if powered else 0.40
	var core := MeshInstance3D.new()
	core.mesh = core_mesh
	var core_color: Color = Color("ff8a3d") if powered else Color("fff2ad")
	var m: StandardMaterial3D = material(core_color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = m
	shot.add_child(core)
	var tail_mat: StandardMaterial3D = material(Color(core_color.r, core_color.g, core_color.b, 0.55))
	tail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	make_cube(shot, Vector3(0.14 if powered else 0.10, 0.14 if powered else 0.10, 1.25 if powered else 0.90), Vector3(0, 0, 0.55), tail_mat)
	shot.position = Vector3(p.x, 0.9, p.y)
	world_root.add_child(shot)
	return shot


static func create_bubble_view(world_root: Node3D, id: int, p: Vector2, kind: String, is_mystery: bool, bubble_meta: Dictionary) -> Dictionary:
	var meta_key: String = "mystery" if is_mystery else kind
	var meta: Dictionary = bubble_meta.get(meta_key, bubble_meta["mystery"])
	var col: Color = meta["color"]
	var root := Node3D.new()
	root.position = Vector3(p.x, 1.05, p.y)
	world_root.add_child(root)
	var orb_mesh := SphereMesh.new()
	orb_mesh.radius = 0.62
	orb_mesh.height = 1.24
	var orb := MeshInstance3D.new()
	orb.mesh = orb_mesh
	var orb_mat: StandardMaterial3D = material(Color(col.r, col.g, col.b, 0.72))
	orb_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	orb_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	orb.material_override = orb_mat
	root.add_child(orb)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 0.78
	ring_mesh.outer_radius = 0.92
	ring_mesh.rings = 20
	ring_mesh.ring_segments = 10
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	var ring_mat: StandardMaterial3D = material(Color(col.r, col.g, col.b, 0.85))
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = ring_mat
	root.add_child(ring)
	var lbl := Label3D.new()
	lbl.text = str(meta["label"])
	lbl.font_size = 48 if is_mystery else 34
	lbl.pixel_size = 0.013
	lbl.modulate = col.lightened(0.25)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position.y = 1.15
	root.add_child(lbl)
	return {"root": root, "orb": orb, "ring": ring, "label": lbl, "base_y": 1.05, "phase": float(id) * 1.1}


static func spawn_sparks(host: Node, world_root: Node3D, p: Vector2, color: Color, count: int, height: float = 0.84) -> void:
	for i in range(count):
		var angle: float = TAU * float(i) / float(maxi(1, count)) + float(i) * 0.37
		var spark := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.18, 0.18, 0.18)
		spark.mesh = mesh
		var m: StandardMaterial3D = material(color)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		spark.material_override = m
		spark.position = Vector3(p.x, height, p.y)
		world_root.add_child(spark)
		var dest := Vector3(p.x + cos(angle) * 1.9, height + 0.7, p.y + sin(angle) * 1.9)
		var tween := host.create_tween()
		tween.set_parallel(true)
		tween.tween_property(spark, "position", dest, 0.24)
		tween.tween_property(spark, "scale", Vector3.ONE * 0.1, 0.24)
		var clear_color: Color = color
		clear_color.a = 0.0
		tween.tween_property(m, "albedo_color", clear_color, 0.24)
		tween.finished.connect(spark.queue_free)


static func spawn_flash(host: Node, world_root: Node3D, p: Vector2, color: Color, final_size: float, height: float = 0.84) -> void:
	var mesh := SphereMesh.new()
	mesh.radius = 0.38
	mesh.height = 0.76
	var effect := MeshInstance3D.new()
	effect.mesh = mesh
	var m: StandardMaterial3D = material(color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	effect.material_override = m
	effect.position = Vector3(p.x, height, p.y)
	effect.scale = Vector3.ONE * 0.3
	world_root.add_child(effect)
	var tween := host.create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE * final_size, 0.24)
	var clear_color: Color = color
	clear_color.a = 0.0
	tween.tween_property(m, "albedo_color", clear_color, 0.24)
	tween.finished.connect(effect.queue_free)
