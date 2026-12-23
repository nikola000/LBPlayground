extends Control
## Interactive 360-degree 3D hangar turntable displaying the real in-game TankVisuals model.

const TankVisuals = preload("res://scripts/tank_visuals.gd")
const ArenaVisuals = preload("res://scripts/arena_visuals.gd")
const FONT_BODY: FontFile = preload("res://assets/fonts/Barlow-SemiBold.ttf")

var viewport_container: SubViewportContainer
var sub_viewport: SubViewport
var cam_pivot: Node3D
var camera: Camera3D
var tank_root: Node3D
var tank_visual: Dictionary = {}
var glow_ring_mat: StandardMaterial3D
var side_glow_mat: StandardMaterial3D
var drag_hint_lbl: Label
var has_user_dragged: bool = false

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

	# Studio hangar environment (cooler deep-slate ambient for strong 3D form contrast)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.03, 0.06, 0.10, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("6694ba")
	env.ambient_light_energy = 0.50
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.96
	var world_env := WorldEnvironment.new()
	world_env.environment = env
	stage.add_child(world_env)

	# 3-point arcade studio lighting (warm overhead key + crisp cyan rim + gentle pedestal bounce)
	var key_light := DirectionalLight3D.new()
	key_light.light_color = Color("fff2db")
	key_light.light_energy = 1.48
	key_light.shadow_enabled = not is_headless
	key_light.rotation_degrees = Vector3(-44.0, 34.0, 0.0)
	stage.add_child(key_light)

	var rim_light := DirectionalLight3D.new()
	rim_light.light_color = Color("4cd4ff")
	rim_light.light_energy = 1.15
	rim_light.shadow_enabled = false
	rim_light.rotation_degrees = Vector3(-18.0, -148.0, 0.0)
	stage.add_child(rim_light)

	var pad_glow := OmniLight3D.new()
	pad_glow.position = Vector3(0.0, 0.34, 0.0)
	pad_glow.light_color = Color("ff9e22")
	pad_glow.light_energy = 0.22
	pad_glow.omni_range = 3.6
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

	# Subtle interactive discoverability hint (fades out once the player drags)
	drag_hint_lbl = Label.new()
	drag_hint_lbl.text = "◀  DRAG TO ROTATE 360°  ▶"
	drag_hint_lbl.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	drag_hint_lbl.offset_top = 8.0
	drag_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	drag_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	drag_hint_lbl.add_theme_font_override("font", FONT_BODY)
	drag_hint_lbl.add_theme_font_size_override("font_size", 11)
	drag_hint_lbl.add_theme_color_override("font_color", Color(0.68, 0.82, 0.94, 0.56))
	drag_hint_lbl.add_theme_constant_override("outline_size", 2)
	drag_hint_lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.72))
	add_child(drag_hint_lbl)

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
	outer_mat.albedo_color = Color("1e2a38")
	outer_mat.metallic = 0.65
	outer_mat.roughness = 0.36
	var outer := MeshInstance3D.new()
	outer.mesh = outer_mesh
	outer.material_override = outer_mat
	outer.position = Vector3(0.0, -0.11, 0.0)
	outer.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(outer)

	# Refined brushed amber-bronze octagonal rim trim (crisp metallic edge, zero neon blowout)
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 2.38
	ring_mesh.bottom_radius = 2.41
	ring_mesh.height = 0.032
	ring_mesh.radial_segments = 8
	glow_ring_mat = StandardMaterial3D.new()
	glow_ring_mat.albedo_color = Color("8e5a16")
	glow_ring_mat.metallic = 0.55
	glow_ring_mat.emission_enabled = true
	glow_ring_mat.emission = Color("d87d14")
	glow_ring_mat.emission_energy_multiplier = 0.24
	glow_ring_mat.roughness = 0.28
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = glow_ring_mat
	ring.position = Vector3(0.0, -0.008, 0.0)
	ring.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(ring)

	# Inner dark steel turntable deck
	var deck_mesh := CylinderMesh.new()
	deck_mesh.top_radius = 2.28
	deck_mesh.bottom_radius = 2.31
	deck_mesh.height = 0.060
	deck_mesh.radial_segments = 8
	var deck_mat := StandardMaterial3D.new()
	deck_mat.albedo_color = Color("151f2b")
	deck_mat.metallic = 0.50
	deck_mat.roughness = 0.44
	var deck := MeshInstance3D.new()
	deck.mesh = deck_mesh
	deck.material_override = deck_mat
	deck.position = Vector3(0.0, 0.002, 0.0)
	deck.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(deck)

	# Subtle machined steel inner inlay ring on the deck
	var inlay_mesh := CylinderMesh.new()
	inlay_mesh.top_radius = 1.66
	inlay_mesh.bottom_radius = 1.68
	inlay_mesh.height = 0.064
	inlay_mesh.radial_segments = 8
	var inlay_mat := StandardMaterial3D.new()
	inlay_mat.albedo_color = Color("243446")
	inlay_mat.metallic = 0.68
	inlay_mat.roughness = 0.30
	var inlay := MeshInstance3D.new()
	inlay.mesh = inlay_mesh
	inlay.material_override = inlay_mat
	inlay.position = Vector3(0.0, 0.004, 0.0)
	inlay.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(inlay)

	var center_mesh := CylinderMesh.new()
	center_mesh.top_radius = 1.56
	center_mesh.bottom_radius = 1.58
	center_mesh.height = 0.066
	center_mesh.radial_segments = 8
	var center_disc := MeshInstance3D.new()
	center_disc.mesh = center_mesh
	center_disc.material_override = deck_mat
	center_disc.position = Vector3(0.0, 0.005, 0.0)
	center_disc.rotation_degrees = Vector3(0.0, 22.5, 0.0)
	ped.add_child(center_disc)

	# Side LED accent bars around the pedestal bevel
	side_glow_mat = StandardMaterial3D.new()
	side_glow_mat.albedo_color = Color("b5731a")
	side_glow_mat.emission_enabled = true
	side_glow_mat.emission = Color("d87d14")
	side_glow_mat.emission_energy_multiplier = 0.34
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

func set_tank_class(class_idx: int) -> void:
	if tank_visual.is_empty():
		return
	ArenaVisuals.set_tank_class(tank_visual, class_idx)
	_trigger_pop(1.35)

func set_tank_color(color: Color) -> void:
	if tank_visual.is_empty():
		return
	ArenaVisuals.set_tank_color(tank_visual, color)
	if glow_ring_mat != null:
		glow_ring_mat.emission = Color("d87d14").lerp(color, 0.22)
	_trigger_pop(0.55)

func set_tank_skin(skin_idx: int) -> void:
	if tank_visual.is_empty():
		return
	ArenaVisuals.set_tank_skin(tank_visual, skin_idx)
	_trigger_pop(0.75)

func _trigger_pop(spin_impulse: float) -> void:
	if is_headless or anim_time < 0.25 or not is_instance_valid(tank_root):
		return
	orbit_vel_x = clampf(orbit_vel_x + spin_impulse, -2.5, 2.5)
	tank_root.scale = Vector3(0.92, 0.92, 0.92)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(tank_root, "scale", Vector3.ONE, 0.20)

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
		_mark_user_dragged()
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
		_mark_user_dragged()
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

func _mark_user_dragged() -> void:
	if has_user_dragged:
		return
	has_user_dragged = true
	if is_instance_valid(drag_hint_lbl):
		var tw := create_tween()
		tw.tween_property(drag_hint_lbl, "modulate:a", 0.0, 0.35)

func _apply_orbit() -> void:
	if not is_instance_valid(cam_pivot) or not is_instance_valid(camera):
		return
	cam_pivot.rotation = Vector3(orbit_pitch, orbit_yaw, 0.0)
	camera.position = Vector3(0.0, 0.0, orbit_dist)
	camera.look_at(cam_pivot.global_position, Vector3.UP)
