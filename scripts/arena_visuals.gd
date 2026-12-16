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


static func build_world(world_root: Node3D, arena_half: float, cover_boxes: Array) -> Camera3D:
	var span: float = arena_half * 2.0 + 2.0
	var ground: StandardMaterial3D = material(Color("243638"))
	make_cube(world_root, Vector3(span, 0.35, span), Vector3(0, -0.21, 0), ground)
	var lane_mat: StandardMaterial3D = material(Color("2c4144"))
	make_cube(world_root, Vector3(span - 4.0, 0.015, 7.6), Vector3(0, 0.008, 0), lane_mat)
	make_cube(world_root, Vector3(7.6, 0.015, span - 4.0), Vector3(0, 0.009, 0), lane_mat)
	var plaza_mat: StandardMaterial3D = material(Color("344e4f"))
	make_cube(world_root, Vector3(11.0, 0.02, 11.0), Vector3(0, 0.012, 0), plaza_mat)
	var accent_line: StandardMaterial3D = material(Color("c9a45c"))
	for side in [-5.5, 5.5]:
		make_cube(world_root, Vector3(11.2, 0.03, 0.16), Vector3(0, 0.018, side), accent_line)
		make_cube(world_root, Vector3(0.16, 0.03, 11.2), Vector3(side, 0.018, 0), accent_line)
	var line_mat: StandardMaterial3D = material(Color("385457"))
	for coord in [-21.0, -14.0, -7.0, 7.0, 14.0, 21.0]:
		make_cube(world_root, Vector3(0.06, 0.02, arena_half * 2.0 - 2.0), Vector3(coord, 0.014, 0), line_mat)
		make_cube(world_root, Vector3(arena_half * 2.0 - 2.0, 0.02, 0.06), Vector3(0, 0.014, coord), line_mat)
	var wall_base: StandardMaterial3D = material(Color("3b4d5a"))
	var wall_trim: StandardMaterial3D = material(Color("688192"))
	var wall_offset: float = arena_half + 0.7
	for x in [-wall_offset, wall_offset]:
		make_cube(world_root, Vector3(1.4, 2.2, span), Vector3(x, 0.95, 0), wall_base)
		make_cube(world_root, Vector3(1.55, 0.28, span), Vector3(x, 2.15, 0), wall_trim)
	for z in [-wall_offset, wall_offset]:
		make_cube(world_root, Vector3(span, 2.2, 1.4), Vector3(0, 0.95, z), wall_base)
		make_cube(world_root, Vector3(span, 0.28, 1.55), Vector3(0, 2.15, z), wall_trim)
	var pillar_mat: StandardMaterial3D = material(Color("526877"))
	for cx in [-wall_offset, wall_offset]:
		for cz in [-wall_offset, wall_offset]:
			make_cube(world_root, Vector3(2.2, 2.8, 2.2), Vector3(cx, 1.25, cz), pillar_mat)
	var cover_body: StandardMaterial3D = material(Color("9d9685"))
	var cover_cap: StandardMaterial3D = material(Color("c4bba6"))
	var cover_band: StandardMaterial3D = material(Color("46545d"))
	for box in cover_boxes:
		var cx: float = box.position.x + box.size.x * 0.5
		var cz: float = box.position.y + box.size.y * 0.5
		make_cube(world_root, Vector3(box.size.x, 1.85, box.size.y), Vector3(cx, 0.90, cz), cover_body)
		make_cube(world_root, Vector3(box.size.x + 0.08, 0.24, box.size.y + 0.08), Vector3(cx, 0.95, cz), cover_band)
		make_cube(world_root, Vector3(maxf(0.4, box.size.x - 0.16), 0.22, maxf(0.4, box.size.y - 0.16)), Vector3(cx, 1.92, cz), cover_cap)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-56, -32, 0)
	sun.light_color = Color("fff6e5")
	sun.light_energy = 1.22
	world_root.add_child(sun)
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("13222e")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("9ebcd0")
	env.ambient_light_energy = 0.88
	sky.environment = env
	world_root.add_child(sky)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 25, 17)
	camera.fov = 63.0
	camera.far = 190.0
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
