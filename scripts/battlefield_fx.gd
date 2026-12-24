extends RefCounted
## Client-only battlefield persistence VFX for Sprint 04 P8:
## - Burnt tank wrecks (visual-only, zero collision, max 6 simultaneous, sinks into ground).
## - MultiMesh track mark ring buffer (~256 decals, 6s alpha fade, disabled on GRAPHICS: LOW).

const TankVisuals = preload("res://scripts/tank_visuals.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")
const MapData = preload("res://scripts/map_data.gd")

const MAX_WRECKS: int = 6
const WRECK_LIFE_HIGH: float = 5.0
const WRECK_SINK_HIGH: float = 1.0
const WRECK_LIFE_LOW: float = 2.0
const WRECK_SINK_LOW: float = 0.7
const WRECK_SMOKE_INTERVAL: float = 0.28

const TRACK_MAX_INSTANCES: int = 256
const TRACK_FADE_SECONDS: float = 6.0
const TRACK_MAX_CAM_DIST: float = 85.0
const TRACK_MIN_STEP_SQ: float = 0.95
const TRACK_BASE_ALPHA: float = 0.52

static var _wreck_hull_mat: StandardMaterial3D = null
static var _wreck_trim_mat: StandardMaterial3D = null
static var _wreck_track_mat: StandardMaterial3D = null
static var _rubble_wood_mat: StandardMaterial3D = null
static var _rubble_concrete_mat: StandardMaterial3D = null
static var _track_mesh: QuadMesh = null
static var _track_mat: StandardMaterial3D = null


static func _ensure_wreck_materials() -> void:
	if _wreck_hull_mat != null:
		return
	_wreck_hull_mat = StandardMaterial3D.new()
	_wreck_hull_mat.albedo_color = Color(0.11, 0.10, 0.10, 1.0)
	_wreck_hull_mat.roughness = 0.96
	_wreck_hull_mat.metallic = 0.15

	_wreck_trim_mat = StandardMaterial3D.new()
	_wreck_trim_mat.albedo_color = Color(0.17, 0.13, 0.11, 1.0)
	_wreck_trim_mat.roughness = 0.92
	_wreck_trim_mat.metallic = 0.22

	_wreck_track_mat = StandardMaterial3D.new()
	_wreck_track_mat.albedo_color = Color(0.06, 0.06, 0.06, 1.0)
	_wreck_track_mat.roughness = 1.0

	_rubble_wood_mat = StandardMaterial3D.new()
	_rubble_wood_mat.albedo_color = Color(0.48, 0.31, 0.16, 1.0)
	_rubble_wood_mat.roughness = 0.94

	_rubble_concrete_mat = StandardMaterial3D.new()
	_rubble_concrete_mat.albedo_color = Color(0.46, 0.48, 0.50, 1.0)
	_rubble_concrete_mat.roughness = 0.96


static func find_victim_pose(host: Node, pos: Vector2, owner_id: int) -> Dictionary:
	var best_id: int = 0
	var best_d2: float = 3.8 * 3.8
	for key in host.targets.keys():
		var tid: int = int(key)
		var data: Array = host.targets[tid]
		if data.size() < 4:
			continue
		var d2: float = Vector2(data[0]).distance_squared_to(pos)
		if tid == owner_id:
			d2 += 2.0 # Prefer non-killer tank if two tanks overlap.
		if d2 < best_d2:
			best_d2 = d2
			best_id = tid
	if best_id != 0 and host.targets.has(best_id):
		var vdata: Array = host.targets[best_id]
		var hy: float = float(vdata[1])
		var ty: float = float(host.turret_world_yaws.get(best_id, float(vdata[2])))
		var cls_i: int = int(vdata[24]) if vdata.size() > 24 else 0
		return {"hull_yaw": hy, "turret_yaw": ty, "class_idx": cls_i}
	return {"hull_yaw": 0.0, "turret_yaw": 0.25, "class_idx": 0}


static func _barrel_mesh_key(class_idx: int) -> String:
	match class_idx:
		TankClasses.CLASS_SNIPER:
			return "barrel_sniper"
		TankClasses.CLASS_BRAWLER:
			return "barrel_brawler"
		TankClasses.CLASS_ARTILLERY:
			return "barrel_artillery"
		_:
			return "barrel_metal"


static func spawn_wreck(host: Node, pos: Vector2, hull_yaw: float, turret_yaw: float, class_idx: int = 0) -> Dictionary:
	if not is_instance_valid(host.world_root):
		return {}
	_ensure_wreck_materials()
	# Enforce simultaneous cap by evicting the oldest wreck first.
	while host.wreck_list.size() >= MAX_WRECKS:
		var oldest: Dictionary = host.wreck_list.pop_front()
		var old_root: Node3D = oldest.get("root") as Node3D
		if is_instance_valid(old_root):
			old_root.queue_free()

	var is_low: bool = bool(host.graphics_low)
	var gy: float = MapData.get_ground_height(host.map_data, pos)
	var root := Node3D.new()
	root.name = "TankWreck"
	root.position = Vector3(pos.x, gy + 0.36, pos.y)
	root.rotation.y = hull_yaw

	var hull_mi := MeshInstance3D.new()
	hull_mi.mesh = TankVisuals.get_mesh("hull_body")
	hull_mi.material_override = _wreck_hull_mat
	hull_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(hull_mi)

	for sx in [-TankVisuals.TRACK_X, TankVisuals.TRACK_X]:
		var tr_mi := MeshInstance3D.new()
		tr_mi.mesh = TankVisuals.get_mesh("track")
		tr_mi.material_override = _wreck_track_mat
		tr_mi.position = Vector3(sx, 0.0, 0.0)
		tr_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(tr_mi)

	var turret := Node3D.new()
	turret.position = Vector3(0.0, 0.44, 0.0)
	var tilt_sign: float = -1.0 if int(round(pos.x + pos.y)) % 2 == 0 else 1.0
	turret.rotation = Vector3(
		0.14 * tilt_sign,
		wrapf(turret_yaw - hull_yaw + 0.32 * tilt_sign, -PI, PI),
		0.26 * tilt_sign
	)
	root.add_child(turret)

	var tur_mi := MeshInstance3D.new()
	tur_mi.mesh = TankVisuals.get_mesh("turret_body")
	tur_mi.material_override = _wreck_trim_mat
	tur_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	turret.add_child(tur_mi)

	var br_mi := MeshInstance3D.new()
	br_mi.mesh = TankVisuals.get_mesh(_barrel_mesh_key(class_idx))
	br_mi.material_override = _wreck_hull_mat
	br_mi.position = Vector3(0.0, 0.02, -0.78)
	br_mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	turret.add_child(br_mi)

	host.world_root.add_child(root)

	var entry: Dictionary = {
		"root": root,
		"pos": pos,
		"base_y": gy + 0.36,
		"age": 0.0,
		"max_life": WRECK_LIFE_LOW if is_low else WRECK_LIFE_HIGH,
		"sink_dur": WRECK_SINK_LOW if is_low else WRECK_SINK_HIGH,
		"smoke_t": 0.05,
		"low": is_low,
		"smoke_count": 0,
	}
	host.wreck_list.append(entry)
	return entry


## Short-lived low-poly rubble chunks for destroyed cover (0=wooden crate planks, 1=concrete barrier slabs).
static func spawn_cover_rubble(host: Node, pos: Vector2, cover_kind: int = 0) -> void:
	if not is_instance_valid(host.world_root):
		return
	_ensure_wreck_materials()
	var is_low: bool = bool(host.graphics_low)
	var gy: float = MapData.get_ground_height(host.map_data, pos)
	var root := Node3D.new()
	root.name = "CoverRubble"
	root.position = Vector3(pos.x, gy, pos.y)
	host.world_root.add_child(root)

	var mat: StandardMaterial3D = _rubble_concrete_mat if cover_kind == 1 else _rubble_wood_mat
	var count: int = 4 if is_low else 6
	var tw := host.create_tween()
	tw.set_parallel(true)
	var stay_sec: float = 1.8 if is_low else 2.8
	var sink_sec: float = 0.65

	for i in range(count):
		var bm := BoxMesh.new()
		if cover_kind == 1:
			# Chunky broken concrete blocks
			bm.size = Vector3(randf_range(0.32, 0.58), randf_range(0.18, 0.36), randf_range(0.28, 0.52))
		else:
			# Splintered wooden crate planks/blocks
			bm.size = Vector3(randf_range(0.50, 0.85), randf_range(0.08, 0.14), randf_range(0.16, 0.28))
		var chunk := MeshInstance3D.new()
		chunk.mesh = bm
		chunk.material_override = mat
		chunk.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var ang: float = (TAU / float(count)) * float(i) + randf_range(-0.32, 0.32)
		var out_dist: float = randf_range(0.65, 1.85)
		var end_x: float = cos(ang) * out_dist
		var end_z: float = sin(ang) * out_dist
		var rest_y: float = bm.size.y * 0.45
		chunk.position = Vector3(cos(ang) * 0.25, 0.45 + randf_range(0.0, 0.35), sin(ang) * 0.25)
		chunk.rotation = Vector3(randf_range(-0.6, 0.6), randf_range(0.0, TAU), randf_range(-0.6, 0.6))
		root.add_child(chunk)
		var end_rot := Vector3(randf_range(-0.22, 0.22), chunk.rotation.y + randf_range(-1.2, 1.2), randf_range(-0.22, 0.22))
		tw.tween_property(chunk, "position", Vector3(end_x, rest_y, end_z), 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(chunk, "rotation", end_rot, 0.36).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(chunk, "position:y", -0.35, sink_sec).set_delay(0.36 + stay_sec).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)

	tw.finished.connect(root.queue_free)


static func step_wrecks(host: Node, delta: float) -> void:
	if host.wreck_list.is_empty():
		return
	var i: int = host.wreck_list.size() - 1
	while i >= 0:
		var entry: Dictionary = host.wreck_list[i]
		var root: Node3D = entry.get("root") as Node3D
		if not is_instance_valid(root):
			host.wreck_list.remove_at(i)
			i -= 1
			continue
		var age: float = float(entry["age"]) + delta
		entry["age"] = age
		var max_life: float = float(entry["max_life"])
		if age >= max_life:
			root.queue_free()
			host.wreck_list.remove_at(i)
			i -= 1
			continue
		var sink_dur: float = float(entry["sink_dur"])
		var sink_start: float = maxf(0.0, max_life - sink_dur)
		if age > sink_start:
			var u: float = clampf((age - sink_start) / maxf(0.01, sink_dur), 0.0, 1.0)
			root.position.y = float(entry["base_y"]) - (u * u * 1.35)
		if not bool(entry["low"]) and not bool(host.graphics_low) and age < sink_start:
			var st: float = float(entry["smoke_t"]) - delta
			if st <= 0.0:
				st = WRECK_SMOKE_INTERVAL
				entry["smoke_count"] = int(entry["smoke_count"]) + 1
				var wpos: Vector2 = entry["pos"]
				var wgy: float = float(entry["base_y"]) - 0.36
				host.ArenaVisuals.spawn_smoke_puffs(
					host, host.world_root, wpos,
					Color(0.09, 0.09, 0.11, 0.68),
					1, wgy + 0.92,
					0.46, 1.65, 0.85, 0.24, 1.05
				)
			entry["smoke_t"] = st
		i -= 1


static func clear_wrecks(host: Node) -> void:
	for entry in host.wreck_list:
		var root: Node3D = entry.get("root") as Node3D
		if is_instance_valid(root):
			root.queue_free()
	host.wreck_list.clear()


# ----------------------------- MULTIMESH TRACK MARKS ------------------------------

static func create_track_system(world_root: Node3D, max_instances: int = TRACK_MAX_INSTANCES) -> Dictionary:
	if _track_mesh == null:
		_track_mesh = QuadMesh.new()
		_track_mesh.size = Vector2(0.36, 0.72)
	if _track_mat == null:
		_track_mat = StandardMaterial3D.new()
		_track_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_track_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_track_mat.vertex_color_use_as_albedo = true
		_track_mat.cull_mode = BaseMaterial3D.CULL_DISABLED

	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.instance_count = max_instances
	mm.mesh = _track_mesh
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	var zero_col := Color(0.06, 0.06, 0.07, 0.0)
	for i in range(max_instances):
		mm.set_instance_transform(i, hidden_xf)
		mm.set_instance_color(i, zero_col)

	var mmi := MultiMeshInstance3D.new()
	mmi.name = "TrackMarks"
	mmi.multimesh = mm
	mmi.material_override = _track_mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_instance_valid(world_root):
		world_root.add_child(mmi)

	var ages := PackedFloat32Array()
	ages.resize(max_instances)
	ages.fill(TRACK_FADE_SECONDS + 1.0)
	var alphas := PackedFloat32Array()
	alphas.resize(max_instances)
	alphas.fill(0.0)
	return {
		"node": mmi,
		"mm": mm,
		"ages": ages,
		"alphas": alphas,
		"max": max_instances,
		"cursor": 0,
		"active": 0,
		"enabled": true,
	}


static func set_tracks_enabled(sys: Dictionary, enabled: bool) -> void:
	if sys.is_empty():
		return
	sys["enabled"] = enabled
	var mmi: MultiMeshInstance3D = sys.get("node") as MultiMeshInstance3D
	if is_instance_valid(mmi):
		mmi.visible = enabled
	if not enabled:
		clear_tracks(sys)


static func clear_tracks(sys: Dictionary) -> void:
	if sys.is_empty():
		return
	var mm: MultiMesh = sys.get("mm") as MultiMesh
	var ages: PackedFloat32Array = sys["ages"]
	var alphas: PackedFloat32Array = sys["alphas"]
	var max_n: int = int(sys["max"])
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	var zero_col := Color(0.06, 0.06, 0.07, 0.0)
	if mm != null:
		for i in range(max_n):
			if ages[i] < TRACK_FADE_SECONDS:
				mm.set_instance_transform(i, hidden_xf)
				mm.set_instance_color(i, zero_col)
			ages[i] = TRACK_FADE_SECONDS + 1.0
			alphas[i] = 0.0
	sys["alphas"] = alphas
	sys["active"] = 0


static func place_tracks(host: Node, id: int, pos: Vector2, ground_y: float, hull_yaw: float) -> bool:
	var sys: Dictionary = host.track_sys
	if sys.is_empty() or not bool(sys.get("enabled", true)) or bool(host.graphics_low):
		return false
	if is_instance_valid(host.camera):
		var cam_p := Vector2(host.camera.global_position.x, host.camera.global_position.z)
		if cam_p.distance_squared_to(pos) > TRACK_MAX_CAM_DIST * TRACK_MAX_CAM_DIST:
			return false
	if host.last_tread_pos.has(id):
		var prev: Vector2 = host.last_tread_pos[id]
		if prev.distance_squared_to(pos) < TRACK_MIN_STEP_SQ:
			return false
	host.last_tread_pos[id] = pos
	var right := Vector2(cos(hull_yaw), -sin(hull_yaw))
	var mm: MultiMesh = sys["mm"] as MultiMesh
	var ages: PackedFloat32Array = sys["ages"]
	var alphas: PackedFloat32Array = sys["alphas"]
	var max_n: int = int(sys["max"])
	var cursor: int = int(sys["cursor"])
	var active: int = int(sys["active"])
	for side in [-0.72, 0.72]:
		var tp: Vector2 = pos + right * side
		var ty: float = MapData.get_ground_height(host.map_data, tp) + 0.045
		var b := Basis(Vector3.UP, hull_yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
		mm.set_instance_transform(cursor, Transform3D(b, Vector3(tp.x, ty, tp.y)))
		mm.set_instance_color(cursor, Color(0.06, 0.06, 0.07, TRACK_BASE_ALPHA))
		if ages[cursor] >= TRACK_FADE_SECONDS:
			active += 1
		ages[cursor] = 0.0
		alphas[cursor] = TRACK_BASE_ALPHA
		cursor = (cursor + 1) % max_n
	sys["ages"] = ages
	sys["alphas"] = alphas
	sys["cursor"] = cursor
	sys["active"] = active
	if randf() < 0.28:
		var back := Vector2(sin(hull_yaw), cos(hull_yaw))
		var dp: Vector2 = pos + back * 1.15
		host.ArenaVisuals.spawn_smoke_puffs(host, host.world_root, dp, Color(0.66, 0.63, 0.56, 0.34), 1, ground_y + 0.20, 0.35, 0.45, 0.38, 0.20, 0.62, back * 0.35)
	return true


static func step_tracks(sys: Dictionary, delta: float) -> void:
	if sys.is_empty() or not bool(sys.get("enabled", true)) or int(sys.get("active", 0)) <= 0:
		return
	var mm: MultiMesh = sys["mm"] as MultiMesh
	var ages: PackedFloat32Array = sys["ages"]
	var alphas: PackedFloat32Array = sys["alphas"]
	var max_n: int = int(sys["max"])
	var active: int = 0
	var hidden_xf := Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO), Vector3(0.0, -50.0, 0.0))
	for i in range(max_n):
		var a: float = ages[i]
		if a >= TRACK_FADE_SECONDS:
			continue
		a += delta
		if a >= TRACK_FADE_SECONDS:
			ages[i] = TRACK_FADE_SECONDS + 1.0
			alphas[i] = 0.0
			mm.set_instance_transform(i, hidden_xf)
			mm.set_instance_color(i, Color(0.06, 0.06, 0.07, 0.0))
		else:
			ages[i] = a
			var alpha: float = TRACK_BASE_ALPHA * (1.0 - (a / TRACK_FADE_SECONDS))
			alphas[i] = alpha
			mm.set_instance_color(i, Color(0.06, 0.06, 0.07, alpha))
			active += 1
	sys["ages"] = ages
	sys["alphas"] = alphas
	sys["active"] = active
