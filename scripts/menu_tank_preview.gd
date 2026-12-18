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

var orbit_yaw: float = 0.58
var orbit_pitch: float = -0.30
var orbit_vel_x: float = 0.0
var orbit_dist: float = 5.15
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
	sub_viewport.size = Vector2i(512, 384)
	sub_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED if is_headless else SubViewport.UPDATE_ALWAYS
	viewport_container.add_child(sub_viewport)

	var stage := Node3D.new()
	stage.name = "HangarStage"
	sub_viewport.add_child(stage)

	# Studio hangar environment
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.04, 0.08, 0.14, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("7fb4d8")
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)

	# 3-point arcade studio lighting
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("fff3dc")
	key_light.light_energy = 1.65
	key_light.shadow_enabled = not is_headless
	key_light.rotation_degrees = Vector3(-42.0, 32.0, 0.0)
	stage.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = Color("52d6ff")
	rim_light.light_energy = 1.1
	rim_light.shadow_enabled = false
	rim_light.rotation_degrees = Vector3(-24.0, -145.0, 0.0)
	stage.add_child(rim_light)

	var pad_glow := OmniLight3D.new()
	pad_glow.position = Vector3(0.0, 0.45, 0.0)
	pad_glow.light_color = Color("ffbe4a")
	pad_glow.light_energy = 1.25
	pad_glow.omni_range = 4.8
	stage.add_child(pad_glow)

	_build_pedestal(stage)

	# Real in-game tank model
	tank_root = Node3D.new()
	tank_root.name = "PreviewTank"
	tank_root.position = Vector3(0.0, 0.37, 0.0)
	stage.add_child(tank_root)
	tank_visual = TankVisuals.build_model(tank_root, Color("ffae00"))
	ArenaVisuals.set_tank_class(tank_visual, 0)

	# Orbit camera rig
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0.0, 0.48, 0.0)
	stage.add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 38.0
	camera.near = 0.1
	camera.far = 40.0
	cam_pivot.add_child(camera)
	_apply_orbit()

func _build_pedestal(parent: Node3D) -> void:
	var ped := Node3D.new()
	ped.name = "Pedestal"
	parent.add_child(ped)

	var outer_mesh := CylinderMesh.new()
	outer_mesh.top_radius = 2.08
	outer_mesh.bottom_radius = 2.28
	outer_mesh.height = 0.24
	outer_mesh.radial_segments = 8
	var outer_mat := StandardMaterial3D.new()
	outer_mat.albedo_color = Color("1f2d3d")
	outer_mat.metallic = 0.55
	outer_mat.roughness = 0.38
	var outer := MeshInstance3D.new()
	outer.mesh = outer_mesh
	outer.material_override = outer_mat
	outer.position = Vector3(0.0, -0.14, 0.0)
	outer.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(outer)

	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 1.94
	ring_mesh.bottom_radius = 1.96
	ring_mesh.height = 0.045
	ring_mesh.radial_segments = 8
	glow_ring_mat = StandardMaterial3D.new()
	glow_ring_mat.albedo_color = Color("ffcf54")
	glow_ring_mat.emission_enabled = true
	glow_ring_mat.emission = Color("ffae24")
	glow_ring_mat.emission_energy_multiplier = 2.2
	glow_ring_mat.roughness = 0.2
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = glow_ring_mat
	ring.position = Vector3(0.0, -0.012, 0.0)
	ring.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(ring)

	var deck_mesh := CylinderMesh.new()
	deck_mesh.top_radius = 1.80
	deck_mesh.bottom_radius = 1.84
	deck_mesh.height = 0.06
	deck_mesh.radial_segments = 8
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color("162230")
	deck_mat.metallic = 0.35
	deck_mat.roughness = 0.48
	var deck := MeshInstance3D.new()
	deck.mesh = deck_mesh
	deck.material_override = deck_mat
	deck.position = Vector3(0.0, -0.005, 0.0)
	deck.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(deck)

func set_tank_class(class_idx: int) -> void:
	if tank_visual.is_empty():
		return
	ArenaVisuals.set_tank_class(tank_visual, class_idx)

func set_tank_color(color: Color) -> void:
	if tank_visual.is_empty():
		return
	ArenaVisuals.set_tank_color(tank_visual, color)
	if glow_ring_mat != null:
		glow_ring_mat.emission = color.lerp(Color("ffbe3b"), 0.55)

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
		orbit_pitch = clampf(orbit_pitch - event.relative.y * 0.006, -0.72, -0.10)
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
		orbit_pitch = clampf(orbit_pitch - event.relative.y * 0.006, -0.72, -0.10)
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
			orbit_yaw = wrapf(orbit_yaw + 0.34 * delta, -PI, PI)
		_apply_orbit()
	if tank_visual.has("turret") and is_instance_valid(tank_visual["turret"]):
		tank_visual["turret"].rotation.y = sin(anim_time * 0.65) * 0.14

func _apply_orbit() -> void:
	if not is_instance_valid(cam_pivot) or not is_instance_valid(camera):
		return
	cam_pivot.rotation = Vector3(orbit_pitch, orbit_yaw, 0.0)
	camera.position = Vector3(0.0, 0.0, orbit_dist)
	camera.look_at(cam_pivot.global_position, Vector3.UP)
