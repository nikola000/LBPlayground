extends Control
## Interactive 360-degree 3D hangar turntable displaying the real in-game TankVisuals model.

const TankVisuals = preload("res://scripts/tank_visuals.gd")
const ArenaVisuals = preload("res://scripts/arena_visuals.gd")

var viewport_container: SubViewportContainer
var sub_viewport: SubViewport
var cam_pivot: Node3D
var camera: Camera3D
var tank_root: Node3D
var tank_visual: Dictionary = {}
var glow_ring_mat: StandardMaterial3D
var side_glow_mat: StandardMaterial3D

var orbit_yaw: float = 0.62
var orbit_pitch: float = -0.36
var orbit_vel_x: float = 0.0
var orbit_dist: float = 8.45
var dragging: bool = false
var drag_touch_id: int = -1
var idle_pause: float = 0.0
var anim_time: float = 0.0
var preview_active: bool = true
var is_headless: bool = false

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	is_headless = DisplayServer.get_name() == "headless"

	viewport_container = SubViewportContainer.new()
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_container.stretch = true
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport_container)

	sub_viewport = SubViewport.new()
	sub_viewport.own_world_3d = true
	sub_viewport.transparent_bg = true
	sub_viewport.msaa_3d = Viewport.MSAA_2X
	sub_viewport.size = Vector2i(640, 480)
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if is_headless else SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(sub_viewport)

	var stage := Node3D.new()
	stage.name = "HangarStage"
	sub_viewport.add_child(stage)

	# Studio hangar environment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.06, 0.10, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7aa8cc")
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)

	# 3-point arcade hangar lighting (warm overhead key + cool cyan rim + warm pedestal underglow)
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("fff0d4")
	key_light.light_energy = 1.55
	key_light.shadow_enabled = not is_headless
	key_light.rotation_degrees = Vector3(-46.0, 28.0, 0.0)
	stage.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = Color("4fd2ff")
	rim_light.light_energy = 0.95
	rim_light.shadow_enabled = false
	rim_light.rotation_degrees = Vector3(-22.0, -142.0, 0.0)
	stage.add_child(rim_light)

	var pad_glow := OmniLight3D.new()
	pad_glow.position = Vector3(0.0, 0.55, 0.0)
	pad_glow.light_color = Color("ffaa2b")
	pad_glow.light_energy = 1.1
	pad_glow.omni_range = 6.0
	stage.add_child(pad_glow)

	_build_pedestal(stage)

	# Real in-game tank model centered on the octagonal deck
	tank_root = Node3D.new()
	tank_root.name = "PreviewTank"
	tank_root.position = Vector3(0.0, 0.40, 0.0)
	stage.add_child(tank_root)
	tank_visual = TankVisuals.build_model(tank_root, Color("ffae00"))
	ArenaVisuals.set_tank_class(tank_visual, 0)

	# Orbit camera rig framed so full tank + barrel + wide pedestal fit with breathing room
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0.0, 0.44, 0.0)
	stage.add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 33.0
	camera.near = 0.1
	camera.far = 50.0
	cam_pivot.add_child(camera)
	_apply_orbit()

func _build_pedestal(parent: Node3D) -> void:
	var ped := Node3D.new()
	ped.name = "Pedestal"
	parent.add_child(ped)

	# Heavy dark-slate sleek octagonal base
	var outer_mesh := CylinderMesh.new()
	outer_mesh.top_radius = 2.62
	outer_mesh.bottom_radius = 2.96
	outer_mesh.height = 0.19
	outer_mesh.radial_segments = 8
	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = Color("24313f")
	outer_mat.metallic = 0.58
	outer_mat.roughness = 0.40
	var outer := MeshInstance3D.new()
	outer.mesh = outer_mesh
	outer.material_override = outer_mat
	outer.position = Vector3(0.0, -0.11, 0.0)
	outer.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(outer)

	# Warm amber-gold glowing octagonal trim strip (rich amber, no white blowout)
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 2.40
	ring_mesh.bottom_radius = 2.43
	ring_mesh.height = 0.045
	ring_mesh.radial_segments = 8
	glow_ring_mat = StandardMaterial3D.new()
	glow_ring_mat.albedo_color = Color("ffa626")
	glow_ring_mat.emission_enabled = true
	glow_ring_mat.emission = Color("ff8e12")
	glow_ring_mat.emission_energy_multiplier = 1.05
	glow_ring_mat.roughness = 0.28
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = glow_ring_mat
	ring.position = Vector3(0.0, -0.008, 0.0)
	ring.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(ring)

	# Inner dark steel turntable deck
	var deck_mesh := CylinderMesh.new()
	deck_mesh.top_radius = 2.26
	deck_mesh.bottom_radius = 2.29
	deck_mesh.height = 0.065
	deck_mesh.radial_segments = 8
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color("19232f")
	deck_mat.metallic = 0.42
	deck_mat.roughness = 0.50
	var deck := MeshInstance3D.new()
	deck.mesh = deck_mesh
	deck.material_override = deck_mat
	deck.position = Vector3(0.0, 0.002, 0.0)
	deck.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(deck)

	# Side LED accent bars around the pedestal bevel
	side_glow_mat = StandardMaterial3D.new()
	side_glow_mat.albedo_color = Color("ff9e1c")
	side_glow_mat.emission_enabled = true
	side_glow_mat.emission = Color("ff8008")
	side_glow_mat.emission_energy_multiplier = 1.05
	var bar_mesh := BoxMesh.new()
	bar_mesh.size = Vector3(0.86, 0.04, 0.08)
	for i in range(4):
		var ang: float = float(i) * PI * 0.5
		var bar := MeshInstance3D.new()
		bar.mesh = bar_mesh
		bar.material_override = side_glow_mat
		bar.position = Vector3(sin(ang) * 2.62, -0.12, cos(ang) * 2.62)
		bar.rotation.y = ang
		ped.add_child(bar)

func _draw() -> void:
	# Subtle hangar HUD callout lines framing the 3D turntable
	var w: float = size.x
	var h: float = size.y
	if w < 120.0 or h < 120.0:
		return
	var amber := Color(1.0, 0.76, 0.30, 0.48)
	var cyan := Color(0.45, 0.86, 1.0, 0.42)
	# Upper-left amber diagnostic callout
	var lx: float = w * 0.14
	var ly: float = h * 0.22
	draw_line(Vector2(lx, ly), Vector2(lx + 42.0, ly), amber, 1.5, true)
	draw_line(Vector2(lx + 42.0, ly), Vector2(lx + 62.0, ly + 22.0), amber, 1.5, true)
	draw_circle(Vector2(lx + 62.0, ly + 22.0), 2.5, amber)
	for i in range(4):
		draw_line(Vector2(lx + float(i) * 7.0, ly - 5.0), Vector2(lx + float(i) * 7.0 + 3.0, ly - 9.0), amber, 1.4, true)
	# Upper-right cyan diagnostic callout
	var rx: float = w * 0.86
	var ry: float = h * 0.19
	draw_line(Vector2(rx, ry), Vector2(rx - 44.0, ry), cyan, 1.5, true)
	draw_line(Vector2(rx - 44.0, ry), Vector2(rx - 66.0, ry + 24.0), cyan, 1.5, true)
	draw_circle(Vector2(rx - 66.0, ry + 24.0), 2.5, cyan)
	draw_line(Vector2(rx - 32.0, ry - 6.0), Vector2(rx - 4.0, ry - 6.0), Color(0.45, 0.86, 1.0, 0.28), 1.2, true)

func set_tank_class(class_idx: int) -> void:
	if tank_visual.is_empty():
		return
	ArenaVisuals.set_tank_class(tank_visual, class_idx)

func set_tank_color(color: Color) -> void:
	if tank_visual.is_empty():
		return
	ArenaVisuals.set_tank_color(tank_visual, color)
	if glow_ring_mat != null:
		glow_ring_mat.emission = Color("ff9e1b").lerp(color, 0.18)

func set_active(enabled: bool) -> void:
	preview_active = enabled
	if is_instance_valid(sub_viewport):
		sub_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if (enabled and not is_headless) else SubViewport.UPDATE_DISABLED
	if not enabled:
		dragging = false
		drag_touch_id = -1

func _gui_input(event: InputEvent) -> void:
	if not preview_active:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		dragging = event.pressed
		if dragging:
			orbit_vel_x = 0.0
			idle_pause = 2.0
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		orbit_yaw = wrapf(orbit_yaw - event.relative.x * 0.011, -PI, PI)
		orbit_pitch = clampf(orbit_pitch - event.relative.y * 0.006, -0.72, -0.14)
		orbit_vel_x = -event.relative.x * 0.14
		idle_pause = 2.0
		_apply_orbit()
		accept_event()
	elif event is InputEventScreenTouch:
		if event.pressed and drag_touch_id == -1:
			drag_touch_id = event.index
			dragging = true
			orbit_vel_x = 0.0
			idle_pause = 2.0
			accept_event()
		elif not event.pressed and event.index == drag_touch_id:
			drag_touch_id = -1
			dragging = false
			accept_event()
	elif event is InputEventScreenDrag and event.index == drag_touch_id:
		orbit_yaw = wrapf(orbit_yaw - event.relative.x * 0.012, -PI, PI)
		orbit_pitch = clampf(orbit_pitch - event.relative.y * 0.006, -0.72, -0.14)
		orbit_vel_x = -event.relative.x * 0.14
		idle_pause = 2.0
		_apply_orbit()
		accept_event()

func _process(delta: float) -> void:
	if not preview_active or is_headless:
		return
	anim_time += delta
	if not dragging:
		if absf(orbit_vel_x) > 0.02:
			orbit_yaw = wrapf(orbit_yaw + orbit_vel_x * delta, -PI, PI)
			orbit_vel_x = lerpf(orbit_vel_x, 0.0, minf(1.0, delta * 5.0))
		elif idle_pause > 0.0:
			idle_pause = maxf(0.0, idle_pause - delta)
		else:
			orbit_yaw = wrapf(orbit_yaw + 0.30 * delta, -PI, PI)
		_apply_orbit()
	if tank_visual.has("turret") and is_instance_valid(tank_visual["turret"]):
		tank_visual["turret"].rotation.y = sin(anim_time * 0.65) * 0.14

func _apply_orbit() -> void:
	if not is_instance_valid(cam_pivot) or not is_instance_valid(camera):
		return
	cam_pivot.rotation = Vector3(orbit_pitch, orbit_yaw, 0.0)
	camera.position = Vector3(0.0, 0.0, orbit_dist)
	camera.look_at(cam_pivot.global_position, Vector3.UP)
