extends RefCounted
## Pure 3D arena, tank, shell, bubble geometry and transient VFX builders.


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


static func _add_building_walls(st: SurfaceTool, poly_in: PackedVector2Array, h: float) -> void:
	var poly: PackedVector2Array = _ensure_ccw_xz(poly_in)
	var n: int = poly.size()
	for i in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var edge: Vector2 = b - a
		if edge.length_squared() < 0.0001:
			continue
		var outward := Vector3(edge.y, 0.0, -edge.x).normalized()
		st.set_normal(outward)
		var v0 := Vector3(a.x, 0.0, a.y)
		var v1 := Vector3(b.x, 0.0, b.y)
		var v2 := Vector3(b.x, h, b.y)
		var v3 := Vector3(a.x, h, a.y)
		st.add_vertex(v0)
		st.add_vertex(v1)
		st.add_vertex(v2)
		st.add_vertex(v0)
		st.add_vertex(v2)
		st.add_vertex(v3)


static func _add_road_strip(st: SurfaceTool, pts: PackedVector2Array, width: float, y: float) -> void:
	var half_w: float = width * 0.5
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	for i in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var d: Vector2 = b - a
		var length: float = d.length()
		if length < 0.05:
			continue
		var perp: Vector2 = Vector2(-d.y, d.x) / length * half_w
		var p0: Vector2 = a - perp
		var p1: Vector2 = a + perp
		var p2: Vector2 = b + perp
		var p3: Vector2 = b - perp
		st.add_vertex(Vector3(p0.x, y, p0.y))
		st.add_vertex(Vector3(p1.x, y, p1.y))
		st.add_vertex(Vector3(p2.x, y, p2.y))
		st.add_vertex(Vector3(p0.x, y, p0.y))
		st.add_vertex(Vector3(p2.x, y, p2.y))
		st.add_vertex(Vector3(p3.x, y, p3.y))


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
	var ground: StandardMaterial3D = material(Color("2d4238"))
	make_cube(world_root, Vector3(span_x, 0.4, span_z), Vector3(0.0, -0.22, 0.0), ground)

	# Schoolyard and sports pitches from real OSM polygons.
	var yard_st := SurfaceTool.new()
	yard_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var soccer_st := SurfaceTool.new()
	soccer_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tennis_st := SurfaceTool.new()
	tennis_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_yard: bool = false
	var has_soccer: bool = false
	var has_tennis: bool = false
	for area in map_data.get("areas", []):
		var poly: PackedVector2Array = area["poly"]
		if str(area["kind"]) == "pitch":
			if "tennis" in str(area.get("sport", "")):
				_add_flat_polygon(tennis_st, poly, 0.045)
				has_tennis = true
			else:
				_add_flat_polygon(soccer_st, poly, 0.045)
				has_soccer = true
		else:
			_add_flat_polygon(yard_st, poly, 0.025)
			has_yard = true
	if has_yard:
		_commit_mesh(world_root, yard_st, material(Color("525d63")), "Schoolyard")
	if has_soccer:
		_commit_mesh(world_root, soccer_st, material(Color("2e7548")), "SoccerPitch")
	if has_tennis:
		_commit_mesh(world_root, tennis_st, material(Color("b85e3c")), "TennisCourt")

	# Real OSM streets and footpaths batched into two meshes.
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
			_add_road_strip(asphalt_st, pts, w, 0.035)
			has_asphalt = true
		else:
			_add_road_strip(path_st, pts, w, 0.030)
			has_path = true
	if has_asphalt:
		_commit_mesh(world_root, asphalt_st, material(Color("343e45")), "Streets")
	if has_path:
		_commit_mesh(world_root, path_st, material(Color("687378")), "Footpaths")

	# Real 34 OSM buildings batched by Labudovo Brdo color group (low draw calls for Android).
	var group_colors: Dictionary = {
		"yellow": Color("d9b44a"),
		"blue": Color("5a8db8"),
		"red": Color("c46458"),
		"green": Color("63a375"),
		"school": Color("cfd4cc"),
		"other": Color("8d938e")
	}
	var roof_colors: Dictionary = {
		"yellow": Color("7d6e4c"),
		"blue": Color("4a5e70"),
		"red": Color("6e4a47"),
		"green": Color("486352"),
		"school": Color("6c7570"),
		"other": Color("5c615d")
	}
	var wall_sts: Dictionary = {}
	var roof_sts: Dictionary = {}
	for b in map_data.get("buildings", []):
		var grp: String = str(b.get("group", "other"))
		if not wall_sts.has(grp):
			var wst := SurfaceTool.new()
			wst.begin(Mesh.PRIMITIVE_TRIANGLES)
			wall_sts[grp] = wst
			var rst := SurfaceTool.new()
			rst.begin(Mesh.PRIMITIVE_TRIANGLES)
			roof_sts[grp] = rst
		var poly: PackedVector2Array = b["poly"]
		var h: float = float(b.get("height", 6.0))
		_add_building_walls(wall_sts[grp], poly, h)
		_add_flat_polygon(roof_sts[grp], poly, h)
	for grp in wall_sts.keys():
		_commit_mesh(world_root, wall_sts[grp], material(group_colors.get(grp, Color("8d938e"))), "Buildings_%s" % grp)
		_commit_mesh(world_root, roof_sts[grp], material(roof_colors.get(grp, Color("5c615d"))), "Roofs_%s" % grp)

	# Perimeter walls around the playable sector.
	var wall_base: StandardMaterial3D = material(Color("3b4d5a"))
	var wall_trim: StandardMaterial3D = material(Color("688192"))
	var wx: float = hx + 0.7
	var wz: float = hz + 0.7
	for x in [-wx, wx]:
		make_cube(world_root, Vector3(1.4, 2.2, span_z), Vector3(x, 0.95, 0.0), wall_base)
		make_cube(world_root, Vector3(1.55, 0.28, span_z), Vector3(x, 2.15, 0.0), wall_trim)
	for z in [-wz, wz]:
		make_cube(world_root, Vector3(span_x, 2.2, 1.4), Vector3(0.0, 0.95, z), wall_base)
		make_cube(world_root, Vector3(span_x, 0.28, 1.55), Vector3(0.0, 2.15, z), wall_trim)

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
