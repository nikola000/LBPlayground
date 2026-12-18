extends SceneTree
## Visual preview of the stylized tank model (all 3 classes) rendered to PNG.
## Run windowed (NOT headless):
##   Godot --path . --resolution 1280x720 --script res://tools/tank_preview.gd -- <out_dir>

const ArenaVisuals = preload("res://scripts/arena_visuals.gd")
const TankVisuals = preload("res://scripts/tank_visuals.gd")

var frame: int = 0
var out_dir: String = "user://"
var cam: Camera3D
var views: Array = []
var shots: Array = [
	["front", Vector3(5.5, 3.2, -6.5), Vector3(0.0, 0.4, 0.0)],
	["rear", Vector3(-4.0, 4.2, 7.5), Vector3(0.0, 0.5, 0.0)],
	["over_turret", Vector3(0.0, 4.6, 6.2), Vector3(0.0, 0.6, -2.0)],
	["side", Vector3(9.0, 1.4, 0.0), Vector3(0.0, 0.3, 0.0)],
	["close_heavy", Vector3(5.2, 2.0, -2.6), Vector3(3.4, 0.5, 0.0)],
]


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.size() > 0:
		out_dir = args[0]
	var world := Node3D.new()
	root.add_child(world)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("3a7bd5")
	sky_mat.sky_horizon_color = Color("b8d8f0")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6c2d8")
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_color = Color("fff3dc")
	sun.light_energy = 0.94
	sun.shadow_enabled = true
	world.add_child(sun)
	var ground := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(60, 60)
	ground.mesh = pm
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("5d7a55")
	ground.material_override = gm
	world.add_child(ground)
	var colors: Array = [Color("4f8cff"), Color("ff5d5d"), Color("ffd166")]
	for i in range(3):
		var v: Dictionary = ArenaVisuals.build_tank_view(world, i, colors)
		v["root"].position = Vector3(-3.4 + float(i) * 3.4, 0.38, 0.0)
		v["tag"].visible = false
		v["health"].visible = false
		v["shield"].visible = false
		v["aim_guide"].visible = false
		ArenaVisuals.set_tank_class(v, i)
		v["turret"].rotation.y = [0.0, 0.5, -0.35][i]
		views.append(v)
	cam = Camera3D.new()
	cam.fov = 55.0
	world.add_child(cam)
	cam.current = true
	_place_shot(0)


func _place_shot(idx: int) -> void:
	cam.look_at_from_position(shots[idx][1], shots[idx][2])


func _process(_delta: float) -> bool:
	frame += 1
	var shot_idx: int = int(frame / 8)
	if frame % 8 == 7 and shot_idx < shots.size():
		var img: Image = root.get_texture().get_image()
		var path: String = out_dir.path_join("tank_%s.png" % shots[shot_idx][0])
		img.save_png(path)
		print("TANK_PREVIEW saved ", path)
		if shot_idx + 1 < shots.size():
			_place_shot(shot_idx + 1)
		else:
			quit(0)
	return false
