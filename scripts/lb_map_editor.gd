@tool
extends Node3D
## Interactive Godot 3D editor scene for fine-tuning maps/labudovo_brdo.json.
## Open scenes/labudovo_brdo_editor.tscn in Godot, move buildings/spawns/bubbles
## or edit building group/height in the Inspector, then click "Save To JSON".

const ArenaVisuals = preload("res://scripts/arena_visuals.gd")
const MapData = preload("res://scripts/map_data.gd")
const BuildingScript = preload("res://scripts/lb_map_building.gd")

@export var map_path: String = "res://maps/labudovo_brdo.json"
@export var half_x: float = 65.0
@export var half_z: float = 102.5

@export_tool_button("Reload From JSON") var reload_button: Callable = _reload_from_json
@export_tool_button("Save To JSON") var save_button: Callable = _save_to_json

var _raw_map: Dictionary = {}


func _ready() -> void:
	if get_node_or_null("Buildings") == null:
		_reload_from_json()


func _scene_owner() -> Node:
	if Engine.is_editor_hint() and get_tree() != null and get_tree().edited_scene_root != null:
		return get_tree().edited_scene_root
	return null


func _clear_node(node_name: String) -> void:
	var old: Node = get_node_or_null(node_name)
	if old != null:
		old.free()


func _make_folder(folder_name: String, expose_in_tree: bool) -> Node3D:
	_clear_node(folder_name)
	var folder := Node3D.new()
	folder.name = folder_name
	add_child(folder)
	if expose_in_tree:
		var own: Node = _scene_owner()
		if own != null:
			folder.owner = own
	return folder


func _reload_from_json() -> void:
	if not FileAccess.file_exists(map_path):
		push_error("Map file not found: %s" % map_path)
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(map_path))
	if typeof(parsed) != TYPE_DICTIONARY:
		push_error("Invalid JSON in %s" % map_path)
		return
	_raw_map = parsed
	var md: Dictionary = MapData.load_map(map_path)
	half_x = float(md.get("half_x", 65.0))
	half_z = float(md.get("half_z", 102.5))

	# 1. Non-editable visual backdrop (ground, streets, footpaths, schoolyard, pitches, walls, lighting).
	var env_folder: Node3D = _make_folder("Environment", false)
	var backdrop_data: Dictionary = md.duplicate()
	backdrop_data["buildings"] = []
	var cam: Camera3D = ArenaVisuals.build_world(env_folder, backdrop_data)
	cam.current = false

	# 2. Editable individual buildings.
	var bld_folder: Node3D = _make_folder("Buildings", true)
	var own: Node = _scene_owner()
	var idx: int = 0
	for b in md.get("buildings", []):
		var poly: PackedVector2Array = b["poly"]
		if poly.size() < 3:
			continue
		var center := Vector2.ZERO
		for pt in poly:
			center += pt
		center /= float(poly.size())
		var local_poly := PackedVector2Array()
		for pt in poly:
			local_poly.append(pt - center)
		var bnode := Node3D.new()
		bnode.set_script(BuildingScript)
		var grp: String = str(b.get("group", "other"))
		var lbl: String = str(b.get("label", ""))
		var suffix: String = lbl.get_slice(" ", lbl.get_slice_count(" ") - 1) if not lbl.is_empty() else str(idx)
		bnode.name = "%s_%s" % [grp.capitalize(), suffix.replace("/", "_")]
		var by: float = MapData.get_ground_height(md, center)
		bnode.position = Vector3(center.x, by, center.y)
		bnode.set("group_name", grp)
		bnode.set("building_height", float(b.get("height", 6.4)))
		bnode.set("address_label", lbl)
		bnode.set("building_id", str(b.get("id", str(idx))))
		bnode.set("local_poly", local_poly)
		bld_folder.add_child(bnode)
		if own != null:
			bnode.owner = own
		bnode.call("rebuild_mesh")
		idx += 1

	# 3. Editable Spawn markers.
	var spawn_folder: Node3D = _make_folder("Spawns", true)
	var spawns: Array = md.get("spawns", [])
	for i in range(spawns.size()):
		var sp: Vector2 = spawns[i]
		var marker := _make_marker("Spawn_%d" % i, sp, MapData.get_ground_height(md, sp), Color("4ad7ff"), "SPAWN %d" % i, 1.1)
		spawn_folder.add_child(marker)
		if own != null:
			marker.owner = own

	# 4. Editable Bubble markers.
	var bubble_folder: Node3D = _make_folder("Bubbles", true)
	var bspots: Array = md.get("bubble_spots", [])
	for i in range(bspots.size()):
		var bs: Dictionary = bspots[i]
		var is_m: bool = bool(bs.get("mystery", false))
		var mname: String = "Bubble_%d_Mystery" % i if is_m else "Bubble_%d_Buff" % i
		var col: Color = Color("ffd859") if is_m else Color("4ce38a")
		var marker := _make_marker(mname, bs["pos"], MapData.get_ground_height(md, bs["pos"]), col, "MYSTERY ?" if is_m else "BUFF %d" % i, 1.0)
		marker.set_meta("mystery", is_m)
		marker.set_meta("respawn", float(bs.get("respawn", 14.0 if is_m else 12.0)))
		bubble_folder.add_child(marker)
		if own != null:
			marker.owner = own

	# 5. Editable Plateau zones (move/rotate/scale in 3D, Y controls elevation for lower plateaus).
	var pl_folder: Node3D = _make_folder("Plateaus", true)
	var plateaus: Array = md.get("plateaus", [])
	for pl in plateaus:
		var poly: PackedVector2Array = pl["poly"]
		if poly.size() < 3:
			continue
		var elev: float = float(pl["elevation"])
		var center := Vector2.ZERO
		for pt in poly:
			center += pt
		center /= float(poly.size())
		var local_poly := PackedVector2Array()
		for pt in poly:
			local_poly.append(pt - center)
		var pnode := Node3D.new()
		pnode.name = str(pl["id"])
		pnode.position = Vector3(center.x, elev, center.y)
		pnode.set_meta("id", str(pl["id"]))
		pnode.set_meta("group", str(pl["group"]))
		pnode.set_meta("kind", str(pl["kind"]))
		pnode.set_meta("local_poly", local_poly)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		ArenaVisuals._add_flat_polygon(st, local_poly, 0.08)
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.25, 0.65, 0.95, 0.22) if str(pl["kind"]) == "lower" else Color(0.95, 0.85, 0.35, 0.16)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mat
		pnode.add_child(mi)
		pl_folder.add_child(pnode)
		if own != null:
			pnode.owner = own

	# 6. Editable Ramp handles (move/rotate in 3D, scale X=width, Z=length).
	var rm_folder: Node3D = _make_folder("Ramps", true)
	var ramps: Array = md.get("ramps", [])
	for rm in ramps:
		var s: Vector2 = rm["start"]
		var e: Vector2 = rm["end"]
		var mid: Vector2 = s.lerp(e, 0.5)
		var d: Vector2 = e - s
		var length: float = maxf(1.0, d.length())
		var width: float = float(rm["width"])
		var y0: float = float(rm["y0"])
		var y1: float = float(rm["y1"])
		var rnode := Node3D.new()
		rnode.name = str(rm["id"])
		rnode.position = Vector3(mid.x, (y0 + y1) * 0.5 + 0.15, mid.y)
		rnode.rotation.y = atan2(d.x, d.y)
		rnode.scale = Vector3(width, 1.0, length)
		rnode.set_meta("id", str(rm["id"]))
		rnode.set_meta("y0", y0)
		rnode.set_meta("y1", y1)
		var box := BoxMesh.new()
		box.size = Vector3(1.0, 0.14, 1.0)
		var mi := MeshInstance3D.new()
		mi.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(0.95, 0.55, 0.20, 0.35)
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mi.material_override = mat
		rnode.add_child(mi)
		rm_folder.add_child(rnode)
		if own != null:
			rnode.owner = own

	print("LB_MAP_EDITOR loaded %d buildings, %d plateaus, %d ramps, %d spawns, %d bubbles from %s" % [idx, plateaus.size(), ramps.size(), spawns.size(), bspots.size(), map_path])


func _make_marker(marker_name: String, pos: Vector2, ground_y: float, color: Color, caption: String, radius: float) -> Node3D:
	var root := Node3D.new()
	root.name = marker_name
	root.position = Vector3(pos.x, ground_y, pos.y)
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.6
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position.y = 0.35
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mi.material_override = mat
	root.add_child(mi)
	var lbl := Label3D.new()
	lbl.text = caption
	lbl.font_size = 48
	lbl.pixel_size = 0.025
	lbl.modulate = color.lightened(0.25)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position.y = 1.9
	root.add_child(lbl)
	return root


func _save_to_json() -> void:
	if _raw_map.is_empty() and FileAccess.file_exists(map_path):
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(map_path))
		if typeof(parsed) == TYPE_DICTIONARY:
			_raw_map = parsed

	var out_buildings: Array = []
	var bld_folder: Node = get_node_or_null("Buildings")
	if bld_folder != null:
		for child in bld_folder.get_children():
			if child.has_method("to_map_dict"):
				out_buildings.append(child.call("to_map_dict"))

	var out_spawns: Array = []
	var spawn_folder: Node = get_node_or_null("Spawns")
	if spawn_folder != null:
		for child in spawn_folder.get_children():
			if child is Node3D:
				out_spawns.append([snappedf(child.position.x, 0.01), snappedf(child.position.z, 0.01)])

	var out_bubbles: Array = []
	var bubble_folder: Node = get_node_or_null("Bubbles")
	if bubble_folder != null:
		for child in bubble_folder.get_children():
			if child is Node3D:
				var is_m: bool = bool(child.get_meta("mystery", "Mystery" in child.name))
				var resp: float = float(child.get_meta("respawn", 14.0 if is_m else 12.0))
				out_bubbles.append({
					"pos": [snappedf(child.position.x, 0.01), snappedf(child.position.z, 0.01)],
					"mystery": is_m,
					"respawn": resp
				})

	var out_plateaus: Array = []
	var pl_folder: Node = get_node_or_null("Plateaus")
	if pl_folder != null:
		for child in pl_folder.get_children():
			if child is Node3D and child.has_meta("local_poly"):
				var lpoly: PackedVector2Array = child.get_meta("local_poly")
				var world_poly: Array = []
				for pt in lpoly:
					var w: Vector3 = child.transform * Vector3(pt.x, 0.0, pt.y)
					world_poly.append([snappedf(w.x, 0.01), snappedf(w.z, 0.01)])
				out_plateaus.append({
					"id": str(child.get_meta("id", child.name)),
					"group": str(child.get_meta("group", "")),
					"kind": str(child.get_meta("kind", "lower")),
					"poly": world_poly,
					"elevation": snappedf(child.position.y, 0.01)
				})
	else:
		out_plateaus = _raw_map.get("plateaus", [])

	var out_ramps: Array = []
	var rm_folder: Node = get_node_or_null("Ramps")
	if rm_folder != null:
		for child in rm_folder.get_children():
			if child is Node3D:
				var half_len: float = absf(child.scale.z) * 0.5
				var fwd := Vector2(sin(child.rotation.y), cos(child.rotation.y))
				var mid := Vector2(child.position.x, child.position.z)
				var s: Vector2 = mid - fwd * half_len
				var e: Vector2 = mid + fwd * half_len
				out_ramps.append({
					"id": str(child.get_meta("id", child.name)),
					"start": [snappedf(s.x, 0.01), snappedf(s.y, 0.01)],
					"end": [snappedf(e.x, 0.01), snappedf(e.y, 0.01)],
					"width": snappedf(absf(child.scale.x), 0.01),
					"y0": float(child.get_meta("y0", 0.0)),
					"y1": float(child.get_meta("y1", -1.8))
				})
	else:
		out_ramps = _raw_map.get("ramps", [])

	var payload: Dictionary = {
		"name": str(_raw_map.get("name", "Labudovo Brdo (4 Sectors + School)")),
		"source": str(_raw_map.get("source", "data/raw/map.osm")),
		"scale": float(_raw_map.get("scale", 0.50)),
		"half_x": snappedf(half_x, 0.01),
		"half_z": snappedf(half_z, 0.01),
		"base_elevation": float(_raw_map.get("base_elevation", 0.0)),
		"buildings": out_buildings,
		"obstacles": _raw_map.get("obstacles", []),
		"areas": _raw_map.get("areas", []),
		"roads": _raw_map.get("roads", []),
		"plateaus": out_plateaus,
		"ramps": out_ramps,
		"hills": _raw_map.get("hills", []),
		"spawns": out_spawns,
		"bubble_spots": out_bubbles
	}
	var f: FileAccess = FileAccess.open(map_path, FileAccess.WRITE)
	if f == null:
		push_error("Cannot write map JSON: %s" % map_path)
		return
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	print("LB_MAP_EDITOR saved %d buildings, %d plateaus, %d ramps, %d spawns, %d bubbles -> %s" % [out_buildings.size(), out_plateaus.size(), out_ramps.size(), out_spawns.size(), out_bubbles.size(), map_path])
