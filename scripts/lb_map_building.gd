@tool
extends Node3D
## Editable Labudovo Brdo building node for scenes/labudovo_brdo_editor.tscn.

const ArenaVisuals = preload("res://scripts/arena_visuals.gd")
const StylizedMaterials = preload("res://scripts/stylized_materials.gd")

const GROUP_COLORS: Dictionary = {
	"yellow": Color("d6b763"),
	"blue": Color("82a6c6"),
	"red": Color("c67d73"),
	"green": Color("7ca986"),
	"school": Color("dadfd9"),
	"other": Color("a2a8a2")
}
const ROOF_COLORS: Dictionary = {
	"yellow": Color("3f6848"),
	"blue": Color("3f6848"),
	"red": Color("3f6848"),
	"green": Color("3f6848"),
	"school": Color("839099"),
	"other": Color("5c6560")
}

@export_enum("yellow", "blue", "red", "green", "school", "other") var group_name: String = "yellow":
	set(value):
		group_name = value
		if is_inside_tree():
			rebuild_mesh()

@export_range(1.5, 25.0, 0.2) var building_height: float = 6.4:
	set(value):
		building_height = value
		if is_inside_tree():
			rebuild_mesh()

@export var address_label: String = ""
@export var building_id: String = ""
@export var local_poly: PackedVector2Array = PackedVector2Array()


func _ready() -> void:
	if local_poly.size() >= 3 and get_node_or_null("Walls") == null:
		rebuild_mesh()


func rebuild_mesh() -> void:
	if local_poly.size() < 3:
		return
	for child_name in ["Walls", "Roof", "Label"]:
		var old: Node = get_node_or_null(child_name)
		if old != null:
			old.free()

	var ccw: PackedVector2Array = _ensure_ccw_xz(local_poly)
	var is_school: bool = group_name == "school"
	var wall_st := SurfaceTool.new()
	wall_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ArenaVisuals._add_building_walls(wall_st, ccw, 0.0, building_height)

	var wall_mat: StandardMaterial3D = StylizedMaterials.building_wall_material(GROUP_COLORS.get(group_name, Color("b8bdb7")), is_school)
	var walls := MeshInstance3D.new()
	walls.name = "Walls"
	walls.mesh = wall_st.commit()
	walls.material_override = wall_mat
	add_child(walls)

	var roof_st := SurfaceTool.new()
	roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	ArenaVisuals._add_building_roof(roof_st, ccw, building_height, is_school)
	roof_st.generate_normals()

	var roof_mat: StandardMaterial3D = StylizedMaterials.building_roof_material(ROOF_COLORS.get(group_name, Color("6c7570")))
	var roof := MeshInstance3D.new()
	roof.name = "Roof"
	roof.mesh = roof_st.commit()
	roof.material_override = roof_mat
	add_child(roof)

	if not address_label.is_empty():
		var lbl := Label3D.new()
		lbl.name = "Label"
		lbl.text = address_label
		lbl.font_size = 44
		lbl.pixel_size = 0.02
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		lbl.position = Vector3(0.0, building_height + 1.4, 0.0)
		add_child(lbl)


func to_map_dict() -> Dictionary:
	var world_poly: Array = []
	var min_x: float = INF
	var max_x: float = -INF
	var min_z: float = INF
	var max_z: float = -INF
	for pt in local_poly:
		var wp: Vector3 = global_transform * Vector3(pt.x, 0.0, pt.y)
		var x: float = snappedf(wp.x, 0.01)
		var z: float = snappedf(wp.z, 0.01)
		world_poly.append([x, z])
		min_x = minf(min_x, x)
		max_x = maxf(max_x, x)
		min_z = minf(min_z, z)
		max_z = maxf(max_z, z)
	return {
		"id": building_id,
		"group": group_name,
		"label": address_label,
		"height": snappedf(building_height, 0.01),
		"poly": world_poly,
		"aabb": [snappedf(min_x, 0.01), snappedf(min_z, 0.01), snappedf(max_x, 0.01), snappedf(max_z, 0.01)]
	}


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
