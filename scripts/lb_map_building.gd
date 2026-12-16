@tool
extends Node3D
## Editable Labudovo Brdo building node for scenes/labudovo_brdo_editor.tscn.

const GROUP_COLORS: Dictionary = {
	"yellow": Color("d9b44a"),
	"blue": Color("5a8db8"),
	"red": Color("c46458"),
	"green": Color("63a375"),
	"school": Color("cfd4cc"),
	"other": Color("8d938e")
}
const ROOF_COLORS: Dictionary = {
	"yellow": Color("7d6e4c"),
	"blue": Color("4a5e70"),
	"red": Color("6e4a47"),
	"green": Color("486352"),
	"school": Color("6c7570"),
	"other": Color("5c615d")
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
	var wall_st := SurfaceTool.new()
	wall_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n: int = ccw.size()
	for i in range(n):
		var a: Vector2 = ccw[i]
		var b: Vector2 = ccw[(i + 1) % n]
		var edge: Vector2 = b - a
		if edge.length_squared() < 0.0001:
			continue
		wall_st.set_normal(Vector3(edge.y, 0.0, -edge.x).normalized())
		var v0 := Vector3(a.x, 0.0, a.y)
		var v1 := Vector3(b.x, 0.0, b.y)
		var v2 := Vector3(b.x, building_height, b.y)
		var v3 := Vector3(a.x, building_height, a.y)
		wall_st.add_vertex(v0)
		wall_st.add_vertex(v1)
		wall_st.add_vertex(v2)
		wall_st.add_vertex(v0)
		wall_st.add_vertex(v2)
		wall_st.add_vertex(v3)

	var wall_mat := StandardMaterial3D.new()
	wall_mat.albedo_color = GROUP_COLORS.get(group_name, Color("8d938e"))
	wall_mat.roughness = 0.86
	wall_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var walls := MeshInstance3D.new()
	walls.name = "Walls"
	walls.mesh = wall_st.commit()
	walls.material_override = wall_mat
	add_child(walls)

	var roof_st := SurfaceTool.new()
	roof_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(ccw)
	roof_st.set_normal(Vector3(0.0, 1.0, 0.0))
	for i in range(0, tris.size(), 3):
		var p0: Vector2 = ccw[tris[i]]
		var p1: Vector2 = ccw[tris[i + 1]]
		var p2: Vector2 = ccw[tris[i + 2]]
		roof_st.add_vertex(Vector3(p0.x, building_height, p0.y))
		roof_st.add_vertex(Vector3(p1.x, building_height, p1.y))
		roof_st.add_vertex(Vector3(p2.x, building_height, p2.y))

	var roof_mat := StandardMaterial3D.new()
	roof_mat.albedo_color = ROOF_COLORS.get(group_name, Color("5c615d"))
	roof_mat.roughness = 0.88
	roof_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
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
