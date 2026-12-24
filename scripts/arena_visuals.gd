extends RefCounted
## Pure 3D arena, tank, shell, bubble geometry and transient VFX builders.

const MapData = preload("res://scripts/map_data.gd")
const StylizedMaterials = preload("res://scripts/stylized_materials.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")
const TankVisuals = preload("res://scripts/tank_visuals.gd")

static var _vfx_box_mesh: BoxMesh = null
static var _vfx_sphere_mesh: SphereMesh = null
static var _vfx_torus_mesh: TorusMesh = null
static var _vfx_cone_mesh: CylinderMesh = null
static var _vfx_scorch_tex: ImageTexture = null
static var _hl_beam_mesh: CylinderMesh = null


static func _get_hl_beam_mesh() -> CylinderMesh:
	if _hl_beam_mesh == null:
		_hl_beam_mesh = CylinderMesh.new()
		_hl_beam_mesh.top_radius = 0.12
		_hl_beam_mesh.bottom_radius = 1.65
		_hl_beam_mesh.height = 9.5
		_hl_beam_mesh.radial_segments = 8
	return _hl_beam_mesh


static func _get_vfx_cone() -> CylinderMesh:
	if _vfx_cone_mesh == null:
		_vfx_cone_mesh = CylinderMesh.new()
		_vfx_cone_mesh.top_radius = 0.03
		_vfx_cone_mesh.bottom_radius = 0.28
		_vfx_cone_mesh.height = 1.15
		_vfx_cone_mesh.radial_segments = 8
	return _vfx_cone_mesh


static func _get_scorch_texture() -> ImageTexture:
	if _vfx_scorch_tex == null:
		var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
		for y in range(32):
			for x in range(32):
				var dx: float = (float(x) + 0.5) / 16.0 - 1.0
				var dy: float = (float(y) + 0.5) / 16.0 - 1.0
				var r: float = sqrt(dx * dx + dy * dy)
				var ang: float = atan2(dy, dx)
				var edge_jitter: float = 0.88 + 0.12 * sin(ang * 5.0 + 0.7) * cos(ang * 3.0)
				var a: float = clampf(1.0 - (r / edge_jitter), 0.0, 1.0)
				a = a * a * 0.78
				var shade: float = lerpf(0.04, 0.14, clampf(r, 0.0, 1.0))
				img.set_pixel(x, y, Color(shade, shade * 0.95, shade * 0.9, a))
		_vfx_scorch_tex = ImageTexture.create_from_image(img)
	return _vfx_scorch_tex


static func _get_vfx_box() -> BoxMesh:
	if _vfx_box_mesh == null:
		_vfx_box_mesh = BoxMesh.new()
		_vfx_box_mesh.size = Vector3(0.18, 0.18, 0.18)
	return _vfx_box_mesh


static func _get_vfx_sphere() -> SphereMesh:
	if _vfx_sphere_mesh == null:
		_vfx_sphere_mesh = SphereMesh.new()
		_vfx_sphere_mesh.radius = 0.38
		_vfx_sphere_mesh.height = 0.76
		_vfx_sphere_mesh.radial_segments = 10
		_vfx_sphere_mesh.rings = 5
	return _vfx_sphere_mesh


static func _get_vfx_torus() -> TorusMesh:
	if _vfx_torus_mesh == null:
		_vfx_torus_mesh = TorusMesh.new()
		_vfx_torus_mesh.inner_radius = 0.65
		_vfx_torus_mesh.outer_radius = 0.85
		_vfx_torus_mesh.rings = 16
		_vfx_torus_mesh.ring_segments = 6
	return _vfx_torus_mesh


static func prewarm_vfx(world_root: Node3D) -> Node3D:
	# Render tiny 1-frame samples of every alpha/VFX shader variant during startup so GL Compatibility compiles them before gameplay.
	var holder := Node3D.new()
	holder.name = "VfxPrewarm"
	holder.position = Vector3(0.0, 1.5, 0.0)
	world_root.add_child(holder)

	var unshaded_alpha: StandardMaterial3D = material(Color(1.0, 0.9, 0.6, 0.02))
	unshaded_alpha.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	unshaded_alpha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var shaded_alpha := StandardMaterial3D.new()
	shaded_alpha.albedo_color = Color(0.5, 0.5, 0.5, 0.02)
	shaded_alpha.roughness = 0.95
	shaded_alpha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var bld_alpha: StandardMaterial3D = StylizedMaterials.building_wall_material(Color(0.8, 0.8, 0.8, 0.5), false)
	bld_alpha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var roof_alpha: StandardMaterial3D = StylizedMaterials.building_roof_material(Color(0.4, 0.6, 0.4, 0.5))
	roof_alpha.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA

	var samples: Array = [
		[_get_vfx_sphere(), unshaded_alpha],
		[_get_vfx_box(), unshaded_alpha],
		[_get_vfx_torus(), unshaded_alpha],
		[_get_vfx_cone(), unshaded_alpha],
		[_get_vfx_sphere(), shaded_alpha],
		[_get_vfx_box(), shaded_alpha],
		[_get_vfx_box(), bld_alpha],
		[_get_vfx_box(), roof_alpha]
	]
	for i in range(samples.size()):
		var mi := MeshInstance3D.new()
		mi.mesh = samples[i][0]
		mi.material_override = samples[i][1]
		mi.position = Vector3(float(i) * 0.25, 0.0, 0.0)
		mi.scale = Vector3.ONE * 0.05
		holder.add_child(mi)
	var pre_light := OmniLight3D.new()
	pre_light.light_energy = 0.05
	pre_light.omni_range = 1.0
	pre_light.shadow_enabled = false
	holder.add_child(pre_light)
	return holder


static func material(c: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.roughness = 0.86
	return mat


static func _seg_dist_sq(p: Vector2, a: Vector2, b: Vector2) -> float:
	var closest: Vector2 = Geometry2D.get_closest_point_to_segment(p, a, b)
	return p.distance_squared_to(closest)


static func _poly_dist_sq(p: Vector2, poly: PackedVector2Array) -> float:
	if Geometry2D.is_point_in_polygon(p, poly):
		return 0.0
	var best: float = INF
	var n: int = poly.size()
	for i in range(n):
		best = minf(best, _seg_dist_sq(p, poly[i], poly[(i + 1) % n]))
	return best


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


static func _add_flat_polygon(st: SurfaceTool, poly: PackedVector2Array, y: float, uv_scale: float = 5.5) -> void:
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	if tris.size() < 3:
		return
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	for i in range(0, tris.size(), 3):
		var p0: Vector2 = poly[tris[i]]
		var p1: Vector2 = poly[tris[i + 1]]
		var p2: Vector2 = poly[tris[i + 2]]
		st.set_uv(Vector2(p0.x / uv_scale, p0.y / uv_scale))
		st.add_vertex(Vector3(p0.x, y, p0.y))
		st.set_uv(Vector2(p1.x / uv_scale, p1.y / uv_scale))
		st.add_vertex(Vector3(p1.x, y, p1.y))
		st.set_uv(Vector2(p2.x / uv_scale, p2.y / uv_scale))
		st.add_vertex(Vector3(p2.x, y, p2.y))


static func _subdivide_terrain_tri(st: SurfaceTool, p0: Vector2, p1: Vector2, p2: Vector2, map_data: Dictionary, y_offset: float, depth: int) -> void:
	var max_e2: float = maxf(p0.distance_squared_to(p1), maxf(p1.distance_squared_to(p2), p2.distance_squared_to(p0)))
	if depth < 4 and max_e2 > 6.25:
		var m01: Vector2 = p0.lerp(p1, 0.5)
		var m12: Vector2 = p1.lerp(p2, 0.5)
		var m20: Vector2 = p2.lerp(p0, 0.5)
		_subdivide_terrain_tri(st, p0, m01, m20, map_data, y_offset, depth + 1)
		_subdivide_terrain_tri(st, m01, p1, m12, map_data, y_offset, depth + 1)
		_subdivide_terrain_tri(st, m20, m12, p2, map_data, y_offset, depth + 1)
		_subdivide_terrain_tri(st, m01, m12, m20, map_data, y_offset, depth + 1)
		return
	st.set_uv(Vector2(p0.x / 8.0, p0.y / 8.0))
	st.add_vertex(Vector3(p0.x, MapData.get_ground_height(map_data, p0) + y_offset, p0.y))
	st.set_uv(Vector2(p1.x / 8.0, p1.y / 8.0))
	st.add_vertex(Vector3(p1.x, MapData.get_ground_height(map_data, p1) + y_offset, p1.y))
	st.set_uv(Vector2(p2.x / 8.0, p2.y / 8.0))
	st.add_vertex(Vector3(p2.x, MapData.get_ground_height(map_data, p2) + y_offset, p2.y))


static func _add_terrain_polygon(st: SurfaceTool, poly: PackedVector2Array, map_data: Dictionary, y_offset: float) -> void:
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	if tris.size() < 3:
		return
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	for i in range(0, tris.size(), 3):
		_subdivide_terrain_tri(st, poly[tris[i]], poly[tris[i + 1]], poly[tris[i + 2]], map_data, y_offset, 0)


static func _add_building_walls(st: SurfaceTool, poly_in: PackedVector2Array, base_y: float, h: float) -> void:
	var poly: PackedVector2Array = _ensure_ccw_xz(poly_in)
	var n: int = poly.size()
	var bottom_y: float = base_y - 3.6
	var top_y: float = base_y + h
	var v_bot: float = (top_y - bottom_y) / 5.8
	var cum_u: float = 0.0
	for i in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var edge: Vector2 = b - a
		var elen: float = edge.length()
		if elen < 0.01:
			continue
		var outward := Vector3(edge.y, 0.0, -edge.x).normalized()
		st.set_normal(outward)
		var u0: float = cum_u / 5.5
		cum_u += elen
		var u1: float = cum_u / 5.5
		var v0 := Vector3(a.x, bottom_y, a.y)
		var v1 := Vector3(b.x, bottom_y, b.y)
		var v2 := Vector3(b.x, top_y, b.y)
		var v3 := Vector3(a.x, top_y, a.y)
		st.set_uv(Vector2(u0, v_bot))
		st.add_vertex(v0)
		st.set_uv(Vector2(u1, v_bot))
		st.add_vertex(v1)
		st.set_uv(Vector2(u1, 0.0))
		st.add_vertex(v2)
		st.set_uv(Vector2(u0, v_bot))
		st.add_vertex(v0)
		st.set_uv(Vector2(u1, 0.0))
		st.add_vertex(v2)
		st.set_uv(Vector2(u0, 0.0))
		st.add_vertex(v3)


static func _add_building_roof(st: SurfaceTool, poly_in: PackedVector2Array, top_y: float, is_school: bool) -> void:
	var poly: PackedVector2Array = _ensure_ccw_xz(poly_in)
	_add_flat_polygon(st, poly, top_y, 5.5)
	var n: int = poly.size()
	# Crisp parapet rim around outer roof edges
	var rim_h: float = 0.28 if is_school else 0.34
	var rim_w: float = 0.34
	for i in range(n):
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % n]
		var d: Vector2 = b - a
		var elen: float = d.length()
		if elen < 0.25:
			continue
		var dir: Vector2 = d / elen
		var inward := Vector2(-dir.y, dir.x)
		if not Geometry2D.is_point_in_polygon(a.lerp(b, 0.5) + inward * 0.2, poly):
			inward = -inward
		_add_solid_strip(st, a, a + inward * rim_w, b + inward * rim_w, b, top_y, top_y + rim_h, top_y, top_y + rim_h, false)
	# Subtle rooftop penthouse / skylight volume inside the largest guaranteed interior triangle
	var tris: PackedInt32Array = Geometry2D.triangulate_polygon(poly)
	var best_area: float = 0.0
	var best_c := Vector2.ZERO
	for i in range(0, tris.size(), 3):
		var t0: Vector2 = poly[tris[i]]
		var t1: Vector2 = poly[tris[i + 1]]
		var t2: Vector2 = poly[tris[i + 2]]
		var area: float = absf((t1.x - t0.x) * (t2.y - t0.y) - (t2.x - t0.x) * (t1.y - t0.y)) * 0.5
		if area > best_area:
			best_area = area
			best_c = (t0 + t1 + t2) / 3.0
	if best_area > 9.0:
		var ph_x: float = 1.6 if is_school else 1.25
		var ph_z: float = 1.2 if is_school else 1.0
		var corners: Array[Vector2] = [
			best_c + Vector2(-ph_x, -ph_z), best_c + Vector2(ph_x, -ph_z),
			best_c + Vector2(ph_x, ph_z), best_c + Vector2(-ph_x, ph_z)
		]
		var inside_ok: bool = true
		for c in corners:
			if not Geometry2D.is_point_in_polygon(c, poly):
				inside_ok = false
				break
		if inside_ok:
			var ph_h: float = 0.55 if is_school else 0.72
			_add_solid_strip(st, corners[0], corners[1], corners[2], corners[3], top_y, top_y + ph_h, top_y, top_y + ph_h, false)


static func _point_in_any_plateau(map_data: Dictionary, p: Vector2) -> bool:
	for pl in map_data.get("plateaus", []):
		var ab: Rect2 = pl["aabb"]
		if ab.has_point(p) and Geometry2D.is_point_in_polygon(p, pl["poly"]):
			return true
	return false


static func _add_road_strip(st: SurfaceTool, pts: PackedVector2Array, width: float, map_data: Dictionary, y_offset: float, is_footpath: bool = false) -> void:
	var n_pts: int = pts.size()
	if n_pts < 2:
		return
	var half_w: float = width * 0.5
	var vertex_perps: Array[Vector2] = []
	for i in range(n_pts):
		var t_prev: Vector2 = (pts[i] - pts[i - 1]).normalized() if i > 0 and pts[i].distance_squared_to(pts[i - 1]) > 0.001 else Vector2.ZERO
		var t_next: Vector2 = (pts[i + 1] - pts[i]).normalized() if i < n_pts - 1 and pts[i + 1].distance_squared_to(pts[i]) > 0.001 else Vector2.ZERO
		var tang: Vector2 = t_prev + t_next
		if tang.length_squared() < 0.001:
			tang = t_next if t_next.length_squared() > 0.001 else t_prev
		tang = tang.normalized()
		var avg_p := Vector2(-tang.y, tang.x)
		# Scale miter slightly at bends (clamped to 1.6x) so corners join cleanly without spikes.
		var ref_p: Vector2 = Vector2(-t_next.y, t_next.x) if t_next.length_squared() > 0.001 else Vector2(-t_prev.y, t_prev.x)
		var dot_val: float = absf(avg_p.dot(ref_p))
		var miter: float = minf(1.6, 1.0 / maxf(0.45, dot_val))
		vertex_perps.append(avg_p * (half_w * miter))
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	var v_scale: float = 3.0 if is_footpath else 7.5
	var cum_v: float = 0.0
	for i in range(n_pts - 1):
		var seg_a: Vector2 = pts[i]
		var seg_b: Vector2 = pts[i + 1]
		var length: float = seg_a.distance_to(seg_b)
		if length < 0.05:
			continue
		var perp_a: Vector2 = vertex_perps[i]
		var perp_b: Vector2 = vertex_perps[i + 1]
		var steps: int = maxi(1, int(ceilf(length / 1.5)))
		for s in range(steps):
			var t0: float = float(s) / float(steps)
			var t1: float = float(s + 1) / float(steps)
			var a: Vector2 = seg_a.lerp(seg_b, t0)
			var b: Vector2 = seg_a.lerp(seg_b, t1)
			var step_v0: float = (cum_v + length * t0) / v_scale
			var step_v1: float = (cum_v + length * t1) / v_scale
			if is_footpath and _point_in_any_plateau(map_data, a.lerp(b, 0.5)):
				continue
			var pa_off: Vector2 = perp_a.lerp(perp_b, t0)
			var pb_off: Vector2 = perp_a.lerp(perp_b, t1)
			var p0: Vector2 = a - pa_off
			var pm_a: Vector2 = a
			var p1: Vector2 = a + pa_off
			var p2: Vector2 = b + pb_off
			var pm_b: Vector2 = b
			var p3: Vector2 = b - pb_off
			var h0: float = MapData.get_ground_height(map_data, p0)
			var hma: float = MapData.get_ground_height(map_data, pm_a)
			var h1: float = MapData.get_ground_height(map_data, p1)
			var h2: float = MapData.get_ground_height(map_data, p2)
			var hmb: float = MapData.get_ground_height(map_data, pm_b)
			var h3: float = MapData.get_ground_height(map_data, p3)
			var hmin: float = minf(minf(minf(h0, h1), minf(h2, h3)), minf(hma, hmb))
			var hmax: float = maxf(maxf(maxf(h0, h1), maxf(h2, h3)), maxf(hma, hmb))
			if hmax - hmin > 1.45:
				continue
			# Left half (0.0 -> 0.5)
			st.set_uv(Vector2(0.0, step_v0)); st.add_vertex(Vector3(p0.x, h0 + y_offset, p0.y))
			st.set_uv(Vector2(0.5, step_v0)); st.add_vertex(Vector3(pm_a.x, hma + y_offset, pm_a.y))
			st.set_uv(Vector2(0.5, step_v1)); st.add_vertex(Vector3(pm_b.x, hmb + y_offset, pm_b.y))
			st.set_uv(Vector2(0.0, step_v0)); st.add_vertex(Vector3(p0.x, h0 + y_offset, p0.y))
			st.set_uv(Vector2(0.5, step_v1)); st.add_vertex(Vector3(pm_b.x, hmb + y_offset, pm_b.y))
			st.set_uv(Vector2(0.0, step_v1)); st.add_vertex(Vector3(p3.x, h3 + y_offset, p3.y))
			# Right half (0.5 -> 1.0)
			st.set_uv(Vector2(0.5, step_v0)); st.add_vertex(Vector3(pm_a.x, hma + y_offset, pm_a.y))
			st.set_uv(Vector2(1.0, step_v0)); st.add_vertex(Vector3(p1.x, h1 + y_offset, p1.y))
			st.set_uv(Vector2(1.0, step_v1)); st.add_vertex(Vector3(p2.x, h2 + y_offset, p2.y))
			st.set_uv(Vector2(0.5, step_v0)); st.add_vertex(Vector3(pm_a.x, hma + y_offset, pm_a.y))
			st.set_uv(Vector2(1.0, step_v1)); st.add_vertex(Vector3(p2.x, h2 + y_offset, p2.y))
			st.set_uv(Vector2(0.5, step_v1)); st.add_vertex(Vector3(pm_b.x, hmb + y_offset, pm_b.y))
		cum_v += length


static func _build_terrain_mesh(world_root: Node3D, map_data: Dictionary, hx: float, hz: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cols: int = 112
	var rows: int = 168
	var x0: float = -hx - 2.0
	var z0: float = -hz - 2.0
	var dx: float = (hx * 2.0 + 4.0) / float(cols)
	var dz: float = (hz * 2.0 + 4.0) / float(rows)
	var stride: int = cols + 1
	var vcount: int = (cols + 1) * (rows + 1)
	var verts := PackedVector3Array()
	verts.resize(vcount)
	var uvs := PackedVector2Array()
	uvs.resize(vcount)
	var colors := PackedColorArray()
	colors.resize(vcount)
	var low_tint := Color(0.84, 0.92, 0.84, 1.0)
	var high_tint := Color(1.08, 1.06, 0.94, 1.0)
	var slope_earth := Color(0.84, 0.75, 0.60, 1.0)
	for iz in range(rows + 1):
		var pz: float = z0 + float(iz) * dz
		var row_off: int = iz * stride
		for ix in range(cols + 1):
			var px: float = x0 + float(ix) * dx
			var pt := Vector2(px, pz)
			var y: float = MapData.get_base_terrain_height(map_data, pt) - 0.025
			var ao: float = MapData.get_terrain_ao(map_data, pt)
			var idx: int = row_off + ix
			verts[idx] = Vector3(px, y, pz)
			uvs[idx] = Vector2(px / 18.0, pz / 18.0)
			# Elevation + baked AO tint (slope earth tint applied in second pass from neighbors)
			var t_elev: float = clampf((y + 3.4) / 4.2, 0.0, 1.0)
			var col: Color = low_tint.lerp(high_tint, t_elev)
			colors[idx] = Color(col.r * ao, col.g * ao, col.b * ao, 1.0)
	# Blend slope-based earth/stone tone on steeper embankments so relief reads crisply
	for iz in range(rows + 1):
		var iz0: int = maxi(0, iz - 1)
		var iz1: int = mini(rows, iz + 1)
		var row_off: int = iz * stride
		for ix in range(cols + 1):
			var ix0: int = maxi(0, ix - 1)
			var ix1: int = mini(cols, ix + 1)
			var gx: float = (verts[row_off + ix1].y - verts[row_off + ix0].y) / (maxf(1.0, float(ix1 - ix0)) * dx)
			var gz: float = (verts[iz1 * stride + ix].y - verts[iz0 * stride + ix].y) / (maxf(1.0, float(iz1 - iz0)) * dz)
			var slope_mag: float = sqrt(gx * gx + gz * gz)
			var earth_w: float = clampf((slope_mag - 0.14) / 0.32, 0.0, 0.65)
			if earth_w > 0.01:
				var idx: int = row_off + ix
				var c: Color = colors[idx]
				colors[idx] = c.lerp(Color(slope_earth.r * c.r / maxf(0.2, high_tint.r), slope_earth.g * c.g / maxf(0.2, high_tint.g), slope_earth.b * c.b / maxf(0.2, high_tint.b), 1.0), earth_w)
	for iz in range(rows):
		var r0: int = iz * stride
		var r1: int = (iz + 1) * stride
		for ix in range(cols):
			var i0: int = r0 + ix
			var i1: int = r0 + ix + 1
			var i2: int = r1 + ix + 1
			var i3: int = r1 + ix
			st.set_color(colors[i0]); st.set_uv(uvs[i0]); st.add_vertex(verts[i0])
			st.set_color(colors[i1]); st.set_uv(uvs[i1]); st.add_vertex(verts[i1])
			st.set_color(colors[i2]); st.set_uv(uvs[i2]); st.add_vertex(verts[i2])
			st.set_color(colors[i0]); st.set_uv(uvs[i0]); st.add_vertex(verts[i0])
			st.set_color(colors[i2]); st.set_uv(uvs[i2]); st.add_vertex(verts[i2])
			st.set_color(colors[i3]); st.set_uv(uvs[i3]); st.add_vertex(verts[i3])
	st.generate_normals()
	var grass_mat: StandardMaterial3D = StylizedMaterials.grass_material()
	grass_mat.vertex_color_use_as_albedo = true
	_commit_mesh(world_root, st, grass_mat, "TerrainGrass")


static func _add_wall_quad(st: SurfaceTool, a: Vector2, b: Vector2, y_bot_a: float, y_top_a: float, y_bot_b: float, y_top_b: float, u0: float = 0.0, u1: float = 1.0, v_top: float = 0.0, v_bot: float = 1.0) -> void:
	var v0 := Vector3(a.x, y_bot_a, a.y)
	var v1 := Vector3(b.x, y_bot_b, b.y)
	var v2 := Vector3(b.x, y_top_b, b.y)
	var v3 := Vector3(a.x, y_top_a, a.y)
	st.set_uv(Vector2(u0, v_bot)); st.add_vertex(v0)
	st.set_uv(Vector2(u1, v_bot)); st.add_vertex(v1)
	st.set_uv(Vector2(u1, v_top)); st.add_vertex(v2)
	st.set_uv(Vector2(u0, v_bot)); st.add_vertex(v0)
	st.set_uv(Vector2(u1, v_top)); st.add_vertex(v2)
	st.set_uv(Vector2(u0, v_top)); st.add_vertex(v3)


static func _add_solid_strip(st: SurfaceTool, a0: Vector2, a1: Vector2, b1: Vector2, b0: Vector2, ya_bot: float, ya_top: float, yb_bot: float, yb_top: float, ramp_uv: bool = false) -> void:
	# Top face
	var tv0 := Vector2(0.0, 0.0) if ramp_uv else Vector2(a0.x / 5.5, a0.y / 5.5)
	var tv1 := Vector2(1.0, 0.0) if ramp_uv else Vector2(a1.x / 5.5, a1.y / 5.5)
	var tv2 := Vector2(1.0, 2.0) if ramp_uv else Vector2(b1.x / 5.5, b1.y / 5.5)
	var tv3 := Vector2(0.0, 2.0) if ramp_uv else Vector2(b0.x / 5.5, b0.y / 5.5)
	st.set_uv(tv0); st.add_vertex(Vector3(a0.x, ya_top, a0.y))
	st.set_uv(tv1); st.add_vertex(Vector3(a1.x, ya_top, a1.y))
	st.set_uv(tv2); st.add_vertex(Vector3(b1.x, yb_top, b1.y))
	st.set_uv(tv0); st.add_vertex(Vector3(a0.x, ya_top, a0.y))
	st.set_uv(tv2); st.add_vertex(Vector3(b1.x, yb_top, b1.y))
	st.set_uv(tv3); st.add_vertex(Vector3(b0.x, yb_top, b0.y))
	# Side faces (use border UV u=0..0.04 on ramp skirts so chevrons stay cleanly on top deck)
	var su1: float = 0.04 if ramp_uv else 1.0
	_add_wall_quad(st, a0, b0, ya_bot, ya_top, yb_bot, yb_top, 0.0, su1, 0.0, 1.0)
	_add_wall_quad(st, a1, b1, ya_bot, ya_top, yb_bot, yb_top, 0.0, su1, 0.0, 1.0)
	_add_wall_quad(st, a0, a1, ya_bot, ya_top, ya_bot, ya_top, 0.0, su1, 0.0, 1.0)
	_add_wall_quad(st, b0, b1, yb_bot, yb_top, yb_bot, yb_top, 0.0, su1, 0.0, 1.0)


static func _subtract_intervals(cuts: Array) -> Array:
	var intervals: Array = [[0.0, 1.0]]
	for cut in cuts:
		var c0: float = float(cut[0])
		var c1: float = float(cut[1])
		var next_list: Array = []
		for seg in intervals:
			var s0: float = float(seg[0])
			var s1: float = float(seg[1])
			if c1 <= s0 or c0 >= s1:
				next_list.append([s0, s1])
			else:
				if c0 > s0:
					next_list.append([s0, c0])
				if c1 < s1:
					next_list.append([c1, s1])
		intervals = next_list
	return intervals


static func _build_plateaus_and_ramps(world_root: Node3D, map_data: Dictionary) -> void:
	var lower_paver_mat: StandardMaterial3D = StylizedMaterials.paver_material(false)
	var upper_paver_mat: StandardMaterial3D = StylizedMaterials.paver_material(true)
	var wall_mat: StandardMaterial3D = StylizedMaterials.retaining_wall_material()
	var cap_mat: StandardMaterial3D = material(Color("b9beb8"))
	var ramp_mat: StandardMaterial3D = StylizedMaterials.ramp_material()
	var curb_mat: StandardMaterial3D = material(Color("687178"))

	var lower_st := SurfaceTool.new()
	lower_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var upper_st := SurfaceTool.new()
	upper_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wall_st := SurfaceTool.new()
	wall_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap_st := SurfaceTool.new()
	cap_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_lower: bool = false
	var has_upper: bool = false
	var has_walls: bool = false
	var has_caps: bool = false
	var ramps: Array = map_data.get("ramps", [])

	for pl in map_data.get("plateaus", []):
		var poly: PackedVector2Array = _ensure_ccw_xz(pl["poly"])
		var kind: String = str(pl.get("kind", "lower"))
		var elev: float = float(pl.get("elevation", 0.0))
		if kind == "lower":
			has_lower = true
			_add_flat_polygon(lower_st, poly, elev + 0.015, 6.0)
		else:
			has_upper = true
			_add_flat_polygon(upper_st, poly, elev + 0.015, 6.0)
		# Retaining walls + coping caps along every drop-off edge (both upper and lower plateaus),
		# automatically cut out where central or outer entrance ramps bridge the edge.
		var n: int = poly.size()
		for i in range(n):
			var a: Vector2 = poly[i]
			var b: Vector2 = poly[(i + 1) % n]
			var d: Vector2 = b - a
			var edge_len: float = d.length()
			if edge_len < 0.2:
				continue
			var edge_dir: Vector2 = d / edge_len
			var out: Vector2 = Vector2(edge_dir.y, -edge_dir.x)
			var edge_mid: Vector2 = a.lerp(b, 0.5)
			if Geometry2D.is_point_in_polygon(edge_mid + out * 0.25, poly):
				out = -out
			var cuts: Array = []
			for rm in ramps:
				var rm_mid: Vector2 = Vector2(rm["start"]).lerp(rm["end"], 0.5)
				var rel: Vector2 = rm_mid - a
				var perp_dist: float = absf(rel.dot(out))
				var proj: float = rel.dot(edge_dir)
				var hw: float = float(rm["width"]) * 0.5
				if perp_dist < 6.5 and proj + hw + 0.15 > 0.0 and proj - hw - 0.15 < edge_len:
					cuts.append([clampf((proj - hw - 0.15) / edge_len, 0.0, 1.0), clampf((proj + hw + 0.15) / edge_len, 0.0, 1.0)])
			var kept: Array = _subtract_intervals(cuts)
			for seg in kept:
				var t0: float = float(seg[0])
				var t1: float = float(seg[1])
				var seg_len: float = (t1 - t0) * edge_len
				if seg_len < 0.15:
					continue
				var sa: Vector2 = a.lerp(b, t0)
				var sb: Vector2 = a.lerp(b, t1)
				var seg_mid: Vector2 = sa.lerp(sb, 0.5)
				var outside_h: float = MapData.get_ground_height(map_data, seg_mid + out * 1.1)
				if kind == "upper" or outside_h < elev - 0.35:
					has_walls = true
					_add_wall_quad(wall_st, sa, sb, -4.2, elev + 0.015, -4.2, elev + 0.015, 0.0, seg_len / 4.0, 0.0, 1.0)
				if outside_h < elev - 0.35:
					has_caps = true
					_add_solid_strip(cap_st, sa - out * 0.15, sa + out * 0.15, sb + out * 0.15, sb - out * 0.15, elev + 0.015, elev + 0.115, elev + 0.015, elev + 0.115, false)

	if has_lower:
		lower_st.generate_normals()
		_commit_mesh(world_root, lower_st, lower_paver_mat, "LowerPlateaus")
	if has_upper:
		upper_st.generate_normals()
		_commit_mesh(world_root, upper_st, upper_paver_mat, "UpperPlateaus")
	if has_walls:
		wall_st.generate_normals()
		_commit_mesh(world_root, wall_st, wall_mat, "RetainingWalls")
	if has_caps:
		cap_st.generate_normals()
		_commit_mesh(world_root, cap_st, cap_mat, "RetainingCaps")

	# Solid 3D sloped concrete ramps bridging upper and lower plateaus
	var ramp_st := SurfaceTool.new()
	ramp_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var curb_st := SurfaceTool.new()
	curb_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_ramps: bool = false
	for rm in ramps:
		var s: Vector2 = rm["start"]
		var e: Vector2 = rm["end"]
		var d: Vector2 = e - s
		var length: float = d.length()
		if length < 0.2:
			continue
		has_ramps = true
		var fwd: Vector2 = d / length
		var right: Vector2 = Vector2(-fwd.y, fwd.x)
		var hw: float = float(rm["width"]) * 0.5
		var y0: float = float(rm["y0"]) + 0.025
		var y1: float = float(rm["y1"]) + 0.025
		var a0: Vector2 = s - right * hw
		var a1: Vector2 = s + right * hw
		var b1: Vector2 = e + right * hw
		var b0: Vector2 = e - right * hw
		_add_solid_strip(ramp_st, a0, a1, b1, b0, -4.2, y0, -4.2, y1, true)
		for side in [-1.0, 1.0]:
			var inner: Vector2 = right * (hw * side)
			var outer: Vector2 = right * ((hw + 0.34) * side)
			_add_solid_strip(curb_st, s + inner, s + outer, e + outer, e + inner, y0 - 0.05, y0 + 0.26, y1 - 0.05, y1 + 0.26, false)
	if has_ramps:
		ramp_st.generate_normals()
		_commit_mesh(world_root, ramp_st, ramp_mat, "Ramps")
		curb_st.generate_normals()
		_commit_mesh(world_root, curb_st, curb_mat, "RampCurbs")


static func _commit_mesh(parent: Node3D, st: SurfaceTool, mat: StandardMaterial3D, mesh_name: String) -> void:
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	var mi := MeshInstance3D.new()
	mi.name = mesh_name
	mi.mesh = st.commit()
	mi.material_override = mat
	parent.add_child(mi)


static func _add_draped_line(st: SurfaceTool, a_in: Vector2, b_in: Vector2, width: float, map_data: Dictionary, y_off: float) -> void:
	var d: Vector2 = b_in - a_in
	var length: float = d.length()
	if length < 0.05:
		return
	var perp: Vector2 = Vector2(-d.y, d.x) / length * (width * 0.5)
	var steps: int = maxi(1, int(ceilf(length / 2.0)))
	st.set_normal(Vector3(0.0, 1.0, 0.0))
	for s in range(steps):
		var a: Vector2 = a_in.lerp(b_in, float(s) / float(steps))
		var b: Vector2 = a_in.lerp(b_in, float(s + 1) / float(steps))
		var p0: Vector2 = a - perp
		var p1: Vector2 = a + perp
		var p2: Vector2 = b + perp
		var p3: Vector2 = b - perp
		st.add_vertex(Vector3(p0.x, MapData.get_ground_height(map_data, p0) + y_off, p0.y))
		st.add_vertex(Vector3(p1.x, MapData.get_ground_height(map_data, p1) + y_off, p1.y))
		st.add_vertex(Vector3(p2.x, MapData.get_ground_height(map_data, p2) + y_off, p2.y))
		st.add_vertex(Vector3(p0.x, MapData.get_ground_height(map_data, p0) + y_off, p0.y))
		st.add_vertex(Vector3(p2.x, MapData.get_ground_height(map_data, p2) + y_off, p2.y))
		st.add_vertex(Vector3(p3.x, MapData.get_ground_height(map_data, p3) + y_off, p3.y))


static func _add_soccer_goal(parent: Node3D, at: Vector2, facing_z: float, map_data: Dictionary, goal_mat: Material) -> void:
	var gy: float = MapData.get_ground_height(map_data, at)
	var root := Node3D.new()
	root.position = Vector3(at.x, gy, at.y)
	root.rotation.y = 0.0 if facing_z > 0.0 else PI
	parent.add_child(root)
	make_cube(root, Vector3(0.14, 1.25, 0.14), Vector3(-1.8, 0.625, 0.0), goal_mat)
	make_cube(root, Vector3(0.14, 1.25, 0.14), Vector3(1.8, 0.625, 0.0), goal_mat)
	make_cube(root, Vector3(3.74, 0.14, 0.14), Vector3(0.0, 1.25, 0.0), goal_mat)
	make_cube(root, Vector3(0.10, 1.20, 0.90), Vector3(-1.8, 0.60, -0.45), goal_mat)
	make_cube(root, Vector3(0.10, 1.20, 0.90), Vector3(1.8, 0.60, -0.45), goal_mat)
	make_cube(root, Vector3(3.70, 0.10, 0.90), Vector3(0.0, 1.20, -0.45), goal_mat)


static func _build_court_details(world_root: Node3D, map_data: Dictionary) -> void:
	var line_st := SurfaceTool.new()
	line_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_lines: bool = false
	var goal_mat: StandardMaterial3D = material(Color("f4f6f2"))
	for area in map_data.get("areas", []):
		if str(area.get("kind", "")) != "pitch":
			continue
		var poly: PackedVector2Array = area["poly"]
		if poly.size() < 3:
			continue
		has_lines = true
		for i in range(poly.size()):
			_add_draped_line(line_st, poly[i], poly[(i + 1) % poly.size()], 0.24, map_data, 0.068)
		var sport: String = str(area.get("sport", ""))
		if "tennis" in sport:
			var min_p := Vector2(INF, INF)
			var max_p := Vector2(-INF, -INF)
			for pt in poly:
				min_p.x = minf(min_p.x, pt.x); min_p.y = minf(min_p.y, pt.y)
				max_p.x = maxf(max_p.x, pt.x); max_p.y = maxf(max_p.y, pt.y)
			var cx: float = (min_p.x + max_p.x) * 0.5
			_add_draped_line(line_st, Vector2(cx, min_p.y + 0.3), Vector2(cx, max_p.y - 0.3), 0.18, map_data, 0.068)
			_add_draped_line(line_st, Vector2(min_p.x + 1.8, min_p.y + 0.9), Vector2(max_p.x - 1.8, min_p.y + 0.9), 0.14, map_data, 0.068)
			_add_draped_line(line_st, Vector2(min_p.x + 1.8, max_p.y - 0.9), Vector2(max_p.x - 1.8, max_p.y - 0.9), 0.14, map_data, 0.068)
			var net_center := Vector2(cx, (min_p.y + max_p.y) * 0.5)
			var gy: float = MapData.get_ground_height(map_data, net_center)
			var net_len: float = maxf(2.0, (max_p.y - min_p.y) - 0.8)
			make_cube(world_root, Vector3(0.08, 0.68, net_len), Vector3(net_center.x, gy + 0.36, net_center.y), material(Color("263038")))
			make_cube(world_root, Vector3(0.11, 0.10, net_len + 0.1), Vector3(net_center.x, gy + 0.72, net_center.y), goal_mat)
		else:
			# Main soccer pitch north/south court lines + center circle + goals
			_add_draped_line(line_st, Vector2(-10.1, -8.7), Vector2(4.9, -8.7), 0.22, map_data, 0.068)
			for seg_i in range(16):
				var a0: float = TAU * float(seg_i) / 16.0
				var a1: float = TAU * float(seg_i + 1) / 16.0
				var cc := Vector2(-2.6, -8.7)
				_add_draped_line(line_st, cc + Vector2(cos(a0), sin(a0)) * 3.1, cc + Vector2(cos(a1), sin(a1)) * 3.1, 0.18, map_data, 0.068)
			_add_soccer_goal(world_root, Vector2(-2.7, -22.2), 1.0, map_data, goal_mat)
			_add_soccer_goal(world_root, Vector2(-2.6, 5.1), -1.0, map_data, goal_mat)
	if has_lines:
		var lmat := material(Color("f4f6f2"))
		lmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_commit_mesh(world_root, line_st, lmat, "CourtLines")


static func _build_obstacles(world_root: Node3D, map_data: Dictionary) -> void:
	var obs_list: Array = map_data.get("obstacles", [])
	var obs_root := Node3D.new()
	obs_root.name = "Obstacles"
	world_root.add_child(obs_root)
	if obs_list.is_empty():
		return
	var concrete_mat: StandardMaterial3D = material(Color("a4aba5"))
	var concrete_dark: StandardMaterial3D = material(Color("737c82"))
	var cap_mat: StandardMaterial3D = material(Color("c2c7c0"))
	var brick_mat: StandardMaterial3D = material(Color("9d6b56"))
	var hedge_mat: StandardMaterial3D = material(Color("3c7d42"))
	var plaster_mat: StandardMaterial3D = material(Color("dfd9cc"))
	var glass_mat: StandardMaterial3D = material(Color("2b3f4f"))
	var roof_mat: StandardMaterial3D = material(Color("456e50"))
	var steel_mat: StandardMaterial3D = material(Color("35434d"))
	var tire_mat: StandardMaterial3D = material(Color("1e2328"))
	var headlight_mat: StandardMaterial3D = material(Color("fff4c8"))
	headlight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var taillight_mat: StandardMaterial3D = material(Color("d94545"))
	taillight_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var car_palette: Array[Color] = [
		Color("d8dce0"), Color("4a6580"), Color("8f3f42"),
		Color("526e5c"), Color("c4b79e"), Color("4f5861")
	]
	var car_idx: int = 0

	for ob in obs_list:
		var ab: Rect2 = ob["aabb"]
		var c: Vector2 = ab.get_center()
		var sx: float = maxf(0.8, ab.size.x)
		var sz: float = maxf(0.8, ab.size.y)
		var yaw: float = 0.0
		var poly: PackedVector2Array = ob.get("poly", PackedVector2Array())
		if poly.size() == 4:
			c = (poly[0] + poly[1] + poly[2] + poly[3]) * 0.25
			var e0: Vector2 = poly[1] - poly[0]
			var e1: Vector2 = poly[2] - poly[1]
			sx = maxf(0.8, e0.length())
			sz = maxf(0.8, e1.length())
			yaw = -atan2(e0.y, e0.x)
		var h: float = float(ob.get("height", 1.6))
		var gy: float = MapData.get_ground_height(map_data, c)
		var kind: String = str(ob.get("kind", "barrier"))
		var node := Node3D.new()
		node.name = str(ob.get("id", "Obstacle"))
		node.position = Vector3(c.x, gy, c.y)
		node.rotation.y = yaw
		obs_root.add_child(node)
		match kind:
			"bleachers":
				# 3-stepped concrete schoolyard bleachers facing east (+X) toward the soccer pitch
				var tiers: int = 3
				var step_w: float = sx / float(tiers)
				for ti in range(tiers):
					var th: float = h * float(tiers - ti) / float(tiers) + 0.25
					var tx: float = -sx * 0.5 + step_w * (float(ti) + 0.5)
					make_cube(node, Vector3(step_w - 0.04, th, sz - 0.2), Vector3(tx, th * 0.5 - 0.25, 0.0), concrete_mat)
				make_cube(node, Vector3(sx, h + 0.25, 0.22), Vector3(0.0, (h + 0.25) * 0.5 - 0.25, -sz * 0.5 + 0.11), concrete_dark)
				make_cube(node, Vector3(sx, h + 0.25, 0.22), Vector3(0.0, (h + 0.25) * 0.5 - 0.25, sz * 0.5 - 0.11), concrete_dark)
			"kiosk":
				# Small neighborhood pavilion/kiosk with dark window band and overhanging green roof
				var wall_h: float = h - 0.35
				make_cube(node, Vector3(sx - 0.3, wall_h + 0.3, sz - 0.3), Vector3(0.0, (wall_h + 0.3) * 0.5 - 0.3, 0.0), plaster_mat)
				make_cube(node, Vector3(sx - 0.22, wall_h * 0.38, sz - 0.22), Vector3(0.0, wall_h * 0.62, 0.0), glass_mat)
				make_cube(node, Vector3(sx + 0.45, 0.32, sz + 0.45), Vector3(0.0, wall_h + 0.16, 0.0), roof_mat)
			"planter":
				# Warm brick planter box topped with lush clipped green hedge
				var base_h: float = h * 0.52 + 0.25
				var hedge_h: float = h * 0.48
				make_cube(node, Vector3(sx, base_h, sz), Vector3(0.0, base_h * 0.5 - 0.25, 0.0), brick_mat)
				make_cube(node, Vector3(sx + 0.12, 0.12, sz + 0.12), Vector3(0.0, base_h - 0.25, 0.0), cap_mat)
				make_cube(node, Vector3(sx - 0.35, hedge_h, sz - 0.35), Vector3(0.0, base_h - 0.20 + hedge_h * 0.5, 0.0), hedge_mat)
			"car":
				# Stylized low-poly parked neighborhood car (cover along ring street)
				var body_mat: StandardMaterial3D = material(car_palette[car_idx % car_palette.size()])
				body_mat.roughness = 0.55
				car_idx += 1
				var body_h: float = h * 0.46
				var cab_h: float = h * 0.42
				make_cube(node, Vector3(sx, body_h, sz - 0.06), Vector3(0.0, 0.26 + body_h * 0.5, 0.0), body_mat)
				make_cube(node, Vector3(sx * 0.56, cab_h, sz - 0.22), Vector3(-sx * 0.04, 0.26 + body_h + cab_h * 0.46, 0.0), body_mat)
				make_cube(node, Vector3(sx * 0.50, cab_h * 0.68, sz - 0.14), Vector3(-sx * 0.04, 0.26 + body_h + cab_h * 0.48, 0.0), glass_mat)
				make_cube(node, Vector3(sx * 0.58, cab_h * 0.64, sz - 0.30), Vector3(-sx * 0.04, 0.26 + body_h + cab_h * 0.48, 0.0), glass_mat)
				for wx in [-sx * 0.32, sx * 0.32]:
					for wz in [-sz * 0.46, sz * 0.46]:
						make_cube(node, Vector3(0.56, 0.44, 0.22), Vector3(wx, 0.22, wz), tire_mat)
				for lz in [-sz * 0.32, sz * 0.32]:
					make_cube(node, Vector3(0.08, 0.16, 0.26), Vector3(sx * 0.5, 0.26 + body_h * 0.52, lz), headlight_mat)
					make_cube(node, Vector3(0.08, 0.16, 0.26), Vector3(-sx * 0.5, 0.26 + body_h * 0.52, lz), taillight_mat)
			_:
				# Architectural concrete park barrier wall with coping cap and steel accent posts
				make_cube(node, Vector3(sx, h + 0.25, sz), Vector3(0.0, (h + 0.25) * 0.5 - 0.25, 0.0), concrete_mat)
				make_cube(node, Vector3(sx + 0.14, 0.14, sz + 0.14), Vector3(0.0, h, 0.0), cap_mat)
				make_cube(node, Vector3(0.24, h + 0.28, sz + 0.18), Vector3(-sx * 0.45, h * 0.5, 0.0), steel_mat)
				make_cube(node, Vector3(0.24, h + 0.28, sz + 0.18), Vector3(sx * 0.45, h * 0.5, 0.0), steel_mat)


static func _build_neighborhood_props(world_root: Node3D, map_data: Dictionary, hx: float, hz: float) -> void:
	var span_x: float = hx * 2.0 + 4.0
	var span_z: float = hz * 2.0 + 4.0
	var base_elev: float = float(map_data.get("base_elevation", 0.0))

	# Architectural perimeter park curb + dark steel top rail + fence posts conforming to terrain elevation
	var curb_mat: StandardMaterial3D = material(Color("8b9296"))
	var rail_mat: StandardMaterial3D = material(Color("34434e"))
	var wx: float = hx + 0.7
	var wz: float = hz + 0.7
	var perim_curb_st := SurfaceTool.new()
	perim_curb_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perim_rail_st := SurfaceTool.new()
	perim_rail_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var perim_edges: Array = [
		[Vector2(-wx, -wz), Vector2(wx, -wz), Vector2(0.0, 1.0)],
		[Vector2(wx, -wz), Vector2(wx, wz), Vector2(-1.0, 0.0)],
		[Vector2(wx, wz), Vector2(-wx, wz), Vector2(0.0, -1.0)],
		[Vector2(-wx, wz), Vector2(-wx, -wz), Vector2(1.0, 0.0)]
	]
	for edge in perim_edges:
		var ea: Vector2 = edge[0]
		var eb: Vector2 = edge[1]
		var perp: Vector2 = edge[2]
		var elen: float = ea.distance_to(eb)
		var segs_e: int = maxi(1, int(ceilf(elen / 6.5)))
		for si in range(segs_e):
			var p0: Vector2 = ea.lerp(eb, float(si) / float(segs_e))
			var p1: Vector2 = ea.lerp(eb, float(si + 1) / float(segs_e))
			var y0: float = MapData.get_base_terrain_height(map_data, p0)
			var y1: float = MapData.get_base_terrain_height(map_data, p1)
			_add_solid_strip(perim_curb_st, p0 - perp * 0.58, p0 + perp * 0.58, p1 + perp * 0.58, p1 - perp * 0.58, y0 - 1.2, y0 + 1.55, y1 - 1.2, y1 + 1.55, false)
			_add_solid_strip(perim_rail_st, p0 - perp * 0.14, p0 + perp * 0.14, p1 + perp * 0.14, p1 - perp * 0.14, y0 + 2.02, y0 + 2.20, y1 + 2.02, y1 + 2.20, false)
	perim_curb_st.generate_normals()
	_commit_mesh(world_root, perim_curb_st, curb_mat, "PerimeterCurbs")
	perim_rail_st.generate_normals()
	_commit_mesh(world_root, perim_rail_st, rail_mat, "PerimeterRails")

	var post_pts: Array[Vector2] = []
	var z_pos: float = -wz
	while z_pos <= wz + 0.1:
		post_pts.append(Vector2(-wx, z_pos))
		post_pts.append(Vector2(wx, z_pos))
		z_pos += 6.5
	var x_pos: float = -wx + 6.5
	while x_pos <= wx - 6.4:
		post_pts.append(Vector2(x_pos, -wz))
		post_pts.append(Vector2(x_pos, wz))
		x_pos += 6.5
	if not post_pts.is_empty():
		var post_mm := MultiMesh.new()
		post_mm.transform_format = MultiMesh.TRANSFORM_3D
		var pmesh := BoxMesh.new()
		pmesh.size = Vector3(0.32, 0.65, 0.32)
		post_mm.mesh = pmesh
		post_mm.instance_count = post_pts.size()
		for i in range(post_pts.size()):
			var pp: Vector2 = post_pts[i]
			var py: float = MapData.get_base_terrain_height(map_data, pp)
			post_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(pp.x, py + 1.85, pp.y)))
		var post_inst := MultiMeshInstance3D.new()
		post_inst.name = "PerimeterPosts"
		post_inst.multimesh = post_mm
		post_inst.material_override = rail_mat
		world_root.add_child(post_inst)

	# Deterministic stylized park trees placed safely off roads, plateaus, ramps, courts, and tank lanes
	var roads: Array = map_data.get("roads", [])
	var plateaus: Array = map_data.get("plateaus", [])
	var buildings: Array = map_data.get("buildings", [])
	var obstacles: Array = map_data.get("obstacles", [])
	var areas: Array = map_data.get("areas", [])
	var cspots: Array = map_data.get("candidate_spots", [])
	var road_boxes: Array[Dictionary] = []
	for rd in roads:
		var pts: PackedVector2Array = rd["pts"]
		if pts.size() < 2:
			continue
		var min_p: Vector2 = pts[0]
		var max_p: Vector2 = pts[0]
		for pt in pts:
			min_p.x = minf(min_p.x, pt.x); min_p.y = minf(min_p.y, pt.y)
			max_p.x = maxf(max_p.x, pt.x); max_p.y = maxf(max_p.y, pt.y)
		var min_w: float = float(rd["width"]) * 0.5 + 2.6
		road_boxes.append({"pts": pts, "min_w2": min_w * min_w, "aabb": Rect2(min_p, max_p - min_p).grow(min_w)})
	var rng := RandomNumberGenerator.new()
	rng.seed = 421337
	var tree_list: Array[Dictionary] = []
	var gx: float = -hx + 5.5
	while gx <= hx - 5.5:
		var gz: float = -hz + 5.5
		while gz <= hz - 5.5:
			var cand := Vector2(gx + rng.randf_range(-1.8, 1.8), gz + rng.randf_range(-1.8, 1.8))
			gz += 7.0
			if absf(cand.x) > hx - 3.8 or absf(cand.y) > hz - 3.8:
				continue
			if MapData.circle_hits_map(map_data, cand, 3.4) or MapData.is_on_ramp(map_data, cand, 4.0):
				continue
			var ok: bool = true
			for pl in plateaus:
				if Rect2(pl["aabb"]).grow(2.3).has_point(cand) and _poly_dist_sq(cand, pl["poly"]) < 4.84:
					ok = false; break
			if not ok: continue
			for b in buildings:
				var is_school: bool = str(b.get("group", "")) == "school"
				var pad_m: float = 4.5 if is_school else 2.2
				if Rect2(b["aabb"]).grow(pad_m).has_point(cand):
					if is_school or _poly_dist_sq(cand, b["poly"]) < 11.56:
						ok = false; break
			if not ok: continue
			for ob in obstacles:
				if Rect2(ob["aabb"]).grow(3.1).has_point(cand) and _poly_dist_sq(cand, ob["poly"]) < 9.0:
					ok = false; break
			if not ok: continue
			for rb in road_boxes:
				if not Rect2(rb["aabb"]).has_point(cand):
					continue
				var pts: PackedVector2Array = rb["pts"]
				var min_w2: float = float(rb["min_w2"])
				for i in range(pts.size() - 1):
					if _seg_dist_sq(cand, pts[i], pts[i + 1]) < min_w2:
						ok = false; break
				if not ok: break
			if not ok: continue
			for ar in areas:
				var akind: String = str(ar.get("kind", ""))
				if (akind == "pitch" or akind == "schoolyard") and _poly_dist_sq(cand, ar["poly"]) < 6.25:
					ok = false; break
			if not ok: continue
			for cs in cspots:
				if cand.distance_squared_to(Vector2(cs)) < 5.76:
					ok = false; break
			if not ok: continue
			tree_list.append({
				"pos": cand,
				"gy": MapData.get_ground_height(map_data, cand),
				"scale": rng.randf_range(0.88, 1.24),
				"hue": rng.randf_range(-0.06, 0.08),
				"pine": rng.randf() < 0.36
			})
		gx += 7.0

	if not tree_list.is_empty():
		var dec_list: Array[Dictionary] = []
		var pine_list: Array[Dictionary] = []
		for tr in tree_list:
			if bool(tr["pine"]):
				pine_list.append(tr)
			else:
				dec_list.append(tr)

		var trunk_mm := MultiMesh.new()
		trunk_mm.transform_format = MultiMesh.TRANSFORM_3D
		var tmesh := CylinderMesh.new()
		tmesh.top_radius = 0.22
		tmesh.bottom_radius = 0.34
		tmesh.height = 1.9
		tmesh.radial_segments = 8
		trunk_mm.mesh = tmesh
		trunk_mm.instance_count = tree_list.size()
		for i in range(tree_list.size()):
			var tr: Dictionary = tree_list[i]
			var p: Vector2 = tr["pos"]
			var gy: float = float(tr["gy"])
			var sc: float = float(tr["scale"])
			trunk_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), Vector3(p.x, gy + 0.85 * sc, p.y)))
		var trunk_inst := MultiMeshInstance3D.new()
		trunk_inst.name = "TreesTrunks"
		trunk_inst.multimesh = trunk_mm
		trunk_inst.material_override = material(Color("5c4230"))
		world_root.add_child(trunk_inst)

		var crown_mat := material(Color.WHITE)
		crown_mat.vertex_color_use_as_albedo = true
		crown_mat.roughness = 0.90

		if not dec_list.is_empty():
			var crown_mm := MultiMesh.new()
			crown_mm.transform_format = MultiMesh.TRANSFORM_3D
			crown_mm.use_colors = true
			var cmesh := SphereMesh.new()
			cmesh.radius = 1.65
			cmesh.height = 2.5
			cmesh.radial_segments = 10
			cmesh.rings = 6
			crown_mm.mesh = cmesh
			crown_mm.instance_count = dec_list.size()

			var top_mm := MultiMesh.new()
			top_mm.transform_format = MultiMesh.TRANSFORM_3D
			top_mm.use_colors = true
			var tcmesh := SphereMesh.new()
			tcmesh.radius = 1.28
			tcmesh.height = 2.1
			tcmesh.radial_segments = 10
			tcmesh.rings = 6
			top_mm.mesh = tcmesh
			top_mm.instance_count = dec_list.size()

			var side_mm := MultiMesh.new()
			side_mm.transform_format = MultiMesh.TRANSFORM_3D
			side_mm.use_colors = true
			side_mm.mesh = tcmesh
			side_mm.instance_count = dec_list.size()

			var base_leaf := Color("3b7c42")
			for i in range(dec_list.size()):
				var tr: Dictionary = dec_list[i]
				var p: Vector2 = tr["pos"]
				var gy: float = float(tr["gy"])
				var sc: float = float(tr["scale"])
				var hshift: float = float(tr["hue"])
				var col1 := Color(clampf(base_leaf.r + hshift, 0.0, 1.0), clampf(base_leaf.g + hshift * 1.15, 0.0, 1.0), clampf(base_leaf.b, 0.0, 1.0), 1.0)
				var col2 := col1.lightened(0.15)
				var col3 := col1.darkened(0.12)
				crown_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), Vector3(p.x, gy + 2.45 * sc, p.y)))
				crown_mm.set_instance_color(i, col1)
				top_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc, sc, sc)), Vector3(p.x + 0.35 * sc, gy + 3.45 * sc, p.y - 0.25 * sc)))
				top_mm.set_instance_color(i, col2)
				side_mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3(sc * 0.92, sc * 0.88, sc * 0.92)), Vector3(p.x - 0.55 * sc, gy + 2.85 * sc, p.y + 0.45 * sc)))
				side_mm.set_instance_color(i, col3)

			var crown_inst := MultiMeshInstance3D.new()
			crown_inst.name = "TreesCrowns"
			crown_inst.multimesh = crown_mm
			crown_inst.material_override = crown_mat
			world_root.add_child(crown_inst)

			var top_inst := MultiMeshInstance3D.new()
			top_inst.name = "TreesUpperCrowns"
			top_inst.multimesh = top_mm
			top_inst.material_override = crown_mat
			world_root.add_child(top_inst)

			var side_inst := MultiMeshInstance3D.new()
			side_inst.name = "TreesSideCrowns"
			side_inst.multimesh = side_mm
			side_inst.material_override = crown_mat
			world_root.add_child(side_inst)

		if not pine_list.is_empty():
			var cone_mesh := CylinderMesh.new()
			cone_mesh.top_radius = 0.06
			cone_mesh.bottom_radius = 1.55
			cone_mesh.height = 2.4
			cone_mesh.radial_segments = 8
			var pine_mm := MultiMesh.new()
			pine_mm.transform_format = MultiMesh.TRANSFORM_3D
			pine_mm.use_colors = true
			pine_mm.mesh = cone_mesh
			pine_mm.instance_count = pine_list.size() * 3
			var pine_base := Color("285938")
			for i in range(pine_list.size()):
				var tr: Dictionary = pine_list[i]
				var p: Vector2 = tr["pos"]
				var gy: float = float(tr["gy"])
				var sc: float = float(tr["scale"])
				var hshift: float = float(tr["hue"]) * 0.6
				var pcol := Color(clampf(pine_base.r + hshift, 0.0, 1.0), clampf(pine_base.g + hshift, 0.0, 1.0), clampf(pine_base.b + hshift * 0.5, 0.0, 1.0), 1.0)
				pine_mm.set_instance_transform(i * 3, Transform3D(Basis.from_scale(Vector3(sc * 1.05, sc * 0.95, sc * 1.05)), Vector3(p.x, gy + 2.10 * sc, p.y)))
				pine_mm.set_instance_color(i * 3, pcol.darkened(0.08))
				pine_mm.set_instance_transform(i * 3 + 1, Transform3D(Basis.from_scale(Vector3(sc * 0.82, sc * 0.88, sc * 0.82)), Vector3(p.x, gy + 3.25 * sc, p.y)))
				pine_mm.set_instance_color(i * 3 + 1, pcol)
				pine_mm.set_instance_transform(i * 3 + 2, Transform3D(Basis.from_scale(Vector3(sc * 0.56, sc * 0.78, sc * 0.56)), Vector3(p.x, gy + 4.30 * sc, p.y)))
				pine_mm.set_instance_color(i * 3 + 2, pcol.lightened(0.12))
			var pine_inst := MultiMeshInstance3D.new()
			pine_inst.name = "TreesPines"
			pine_inst.multimesh = pine_mm
			pine_inst.material_override = crown_mat
			world_root.add_child(pine_inst)

	# Stylized streetlamps along the school ring street (287702449)
	var lamp_pts: Array[Vector2] = []
	for rd in roads:
		if str(rd.get("id", "")) != "287702449":
			continue
		var pts: PackedVector2Array = rd["pts"]
		var acc: float = 0.0
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var d: Vector2 = b - a
			var elen: float = d.length()
			if elen < 0.2:
				continue
			acc += elen
			if acc < 14.0:
				continue
			acc = 0.0
			var mid: Vector2 = a.lerp(b, 0.5)
			var perp := Vector2(-d.y, d.x) / elen
			var sc_dir: Vector2 = (mid - Vector2(-15.5, -2.7)).normalized()
			if perp.dot(sc_dir) < 0.0:
				perp = -perp
			var lp: Vector2 = mid + perp * 2.5
			if MapData.circle_hits_map(map_data, lp, 1.5):
				continue
			var ok_lp: bool = true
			for pl in plateaus:
				if _poly_dist_sq(lp, pl["poly"]) < 1.2:
					ok_lp = false; break
			if ok_lp:
				lamp_pts.append(lp)
	if not lamp_pts.is_empty():
		var pole_mm := MultiMesh.new()
		pole_mm.transform_format = MultiMesh.TRANSFORM_3D
		var pmesh2 := CylinderMesh.new()
		pmesh2.top_radius = 0.08
		pmesh2.bottom_radius = 0.13
		pmesh2.height = 4.2
		pmesh2.radial_segments = 6
		pole_mm.mesh = pmesh2
		pole_mm.instance_count = lamp_pts.size()

		var head_mm := MultiMesh.new()
		head_mm.transform_format = MultiMesh.TRANSFORM_3D
		var hmesh := SphereMesh.new()
		hmesh.radius = 0.28
		hmesh.height = 0.42
		hmesh.radial_segments = 8
		hmesh.rings = 4
		head_mm.mesh = hmesh
		head_mm.instance_count = lamp_pts.size()

		for i in range(lamp_pts.size()):
			var lp: Vector2 = lamp_pts[i]
			var gy: float = MapData.get_ground_height(map_data, lp)
			pole_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(lp.x, gy + 2.0, lp.y)))
			head_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(lp.x, gy + 4.15, lp.y)))

		var pole_inst := MultiMeshInstance3D.new()
		pole_inst.name = "StreetLampPoles"
		pole_inst.multimesh = pole_mm
		pole_inst.material_override = rail_mat
		world_root.add_child(pole_inst)

		var head_mat := material(Color("fff3cc"))
		head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		var head_inst := MultiMeshInstance3D.new()
		head_inst.name = "StreetLampHeads"
		head_inst.multimesh = head_mm
		head_inst.material_override = head_mat
		world_root.add_child(head_inst)

		# Soft warm light-cone halos under each streetlamp (visible at Sunset & Night, 1 draw call)
		var halo_mm := MultiMesh.new()
		halo_mm.transform_format = MultiMesh.TRANSFORM_3D
		var halo_mesh := CylinderMesh.new()
		halo_mesh.top_radius = 0.32
		halo_mesh.bottom_radius = 2.65
		halo_mesh.height = 4.1
		halo_mesh.radial_segments = 10
		halo_mm.mesh = halo_mesh
		halo_mm.instance_count = lamp_pts.size()
		for i in range(lamp_pts.size()):
			var lp2: Vector2 = lamp_pts[i]
			var gy2: float = MapData.get_ground_height(map_data, lp2)
			halo_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(lp2.x, gy2 + 2.05, lp2.y)))
		var halo_mat := StandardMaterial3D.new()
		halo_mat.albedo_color = Color(1.0, 0.84, 0.48, 0.14)
		halo_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		halo_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		halo_mat.no_depth_test = false
		halo_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var halo_inst := MultiMeshInstance3D.new()
		halo_inst.name = "StreetLampHalos"
		halo_inst.multimesh = halo_mm
		halo_inst.material_override = halo_mat
		halo_inst.visible = false
		world_root.add_child(halo_inst)
		world_root.set_meta("lamp_halos", halo_inst)
		world_root.set_meta("lamp_halo_mat", halo_mat)
		world_root.set_meta("lamp_head_mat", head_mat)

	# Stylized wooden park benches along footpaths (pure visual neighborhood detail, 1 draw call)
	var bench_pts: Array[Dictionary] = []
	for rd in roads:
		var rkind: String = str(rd.get("kind", ""))
		if rkind in ["tertiary", "residential", "service"]:
			continue
		var pts: PackedVector2Array = rd["pts"]
		var acc_b: float = 4.0
		for i in range(pts.size() - 1):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[i + 1]
			var d: Vector2 = b - a
			var elen: float = d.length()
			if elen < 0.5:
				continue
			acc_b += elen
			if acc_b < 22.0:
				continue
			acc_b = 0.0
			var mid: Vector2 = a.lerp(b, 0.5)
			var perp := Vector2(-d.y, d.x) / elen
			var bp: Vector2 = mid + perp * 2.1
			if absf(bp.x) > hx - 3.0 or absf(bp.y) > hz - 3.0:
				continue
			if MapData.circle_hits_map(map_data, bp, 1.4):
				continue
			var too_close: bool = false
			for ob in bench_pts:
				if bp.distance_squared_to(ob["pos"]) < 64.0:
					too_close = true
					break
			if too_close:
				continue
			bench_pts.append({"pos": bp, "yaw": -atan2(d.y, d.x)})
			if bench_pts.size() >= 18:
				break
		if bench_pts.size() >= 18:
			break
	if not bench_pts.is_empty():
		var bench_mm := MultiMesh.new()
		bench_mm.transform_format = MultiMesh.TRANSFORM_3D
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(1.8, 0.42, 0.58)
		bench_mm.mesh = bmesh
		bench_mm.instance_count = bench_pts.size()
		for i in range(bench_pts.size()):
			var bp2: Vector2 = bench_pts[i]["pos"]
			var gy3: float = MapData.get_ground_height(map_data, bp2)
			var byaw: float = float(bench_pts[i]["yaw"])
			bench_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, byaw), Vector3(bp2.x, gy3 + 0.24, bp2.y)))
		var bench_inst := MultiMeshInstance3D.new()
		bench_inst.name = "ParkBenches"
		bench_inst.multimesh = bench_mm
		bench_inst.material_override = material(Color("8a5a3c"))
		world_root.add_child(bench_inst)


static func _build_horizon_backdrop(world_root: Node3D, map_data: Dictionary, hx: float, hz: float) -> void:
	# Purely visual rolling hills skirt outside the arena fence so the map never floats in empty sky.
	var base_elev: float = float(map_data.get("base_elevation", -1.8))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array[Dictionary] = [
		{"pad": 0.0, "h": 0.0, "amp": 0.0, "ridge": 0.0},
		{"pad": 26.0, "h": -1.2, "amp": 1.6, "ridge": 0.35},
		{"pad": 78.0, "h": 3.5, "amp": 5.5, "ridge": 0.85},
		{"pad": 160.0, "h": 13.0, "amp": 9.0, "ridge": 1.0},
		{"pad": 235.0, "h": 3.5, "amp": 3.0, "ridge": 0.6}
	]
	var raw_angles: Array[float] = []
	var segs: int = 48
	for si in range(segs):
		raw_angles.append(float(si) / float(segs) * TAU)
	# Include the 4 exact rectangular perimeter corner angles so the inner ring never cuts across corners.
	var rx0: float = hx + 1.4
	var rz0: float = hz + 1.4
	for c_ang in [
		fposmod(atan2(rz0, rx0), TAU),
		fposmod(atan2(rz0, -rx0), TAU),
		fposmod(atan2(-rz0, -rx0), TAU),
		fposmod(atan2(-rz0, rx0), TAU)
	]:
		raw_angles.append(c_ang)
	raw_angles.sort()
	var angles: Array[float] = []
	for a in raw_angles:
		if angles.is_empty() or absf(a - angles[angles.size() - 1]) > 0.004:
			angles.append(a)
	var n_ang: int = angles.size()
	for ri in range(rings.size() - 1):
		var r0: Dictionary = rings[ri]
		var r1: Dictionary = rings[ri + 1]
		for si in range(n_ang):
			var a0: float = angles[si]
			var a1: float = angles[(si + 1) % n_ang]
			var p00: Vector3 = _horizon_pt(a0, r0, base_elev, hx, hz, map_data)
			var p01: Vector3 = _horizon_pt(a1, r0, base_elev, hx, hz, map_data)
			var p10: Vector3 = _horizon_pt(a0, r1, base_elev, hx, hz, map_data)
			var p11: Vector3 = _horizon_pt(a1, r1, base_elev, hx, hz, map_data)
			st.set_uv(Vector2(p00.x / 24.0, p00.z / 24.0))
			st.add_vertex(p00)
			st.set_uv(Vector2(p10.x / 24.0, p10.z / 24.0))
			st.add_vertex(p10)
			st.set_uv(Vector2(p11.x / 24.0, p11.z / 24.0))
			st.add_vertex(p11)
			st.set_uv(Vector2(p00.x / 24.0, p00.z / 24.0))
			st.add_vertex(p00)
			st.set_uv(Vector2(p11.x / 24.0, p11.z / 24.0))
			st.add_vertex(p11)
			st.set_uv(Vector2(p01.x / 24.0, p01.z / 24.0))
			st.add_vertex(p01)
	st.generate_normals()
	var hmat := StandardMaterial3D.new()
	hmat.albedo_color = Color("315236")
	hmat.roughness = 0.98
	hmat.cull_mode = BaseMaterial3D.CULL_DISABLED
	_commit_mesh(world_root, st, hmat, "HorizonHills")


static func _horizon_pt(ang: float, ring: Dictionary, base_elev: float, hx: float, hz: float, map_data: Dictionary) -> Vector3:
	var ca: float = cos(ang)
	var sa: float = sin(ang)
	# Always anchor on the exact rectangular perimeter, then expand strictly outward by `pad`
	# so outer rings can NEVER fold back inside the 4 map corners.
	var sx: float = (hx + 1.4) / maxf(0.001, absf(ca))
	var sz: float = (hz + 1.4) / maxf(0.001, absf(sa))
	var sc: float = minf(sx, sz)
	var bx: float = ca * sc
	var bz: float = sa * sc
	var edge_y: float = MapData.get_base_terrain_height(map_data, Vector2(bx, bz))
	var pad: float = float(ring["pad"])
	if pad <= 0.01:
		return Vector3(bx, edge_y - 0.12, bz)
	var x: float = bx + ca * pad
	var z: float = bz + sa * pad
	# Real Labudovo Brdo surroundings: high ridge continues gently west (-X), Topciderska reka valley opens east (+X)
	var r_scale: float = float(ring["ridge"])
	var east_valley: float = -clampf(ca, 0.0, 1.0) * 6.0 * (1.0 - maxf(0.0, (pad - 90.0) / 145.0))
	var west_ridge: float = clampf(-ca, 0.0, 1.0) * 2.4 * r_scale
	var wave: float = sin(ang * 3.0 + 0.4) * 0.55 + cos(ang * 5.0 - 0.8) * 0.30 + sin(ang * 7.0 + 1.3) * 0.15
	var anchor_y: float = lerpf(edge_y, base_elev, minf(1.0, pad / 100.0))
	var y: float = anchor_y + float(ring["h"]) + east_valley + west_ridge + wave * float(ring["amp"])
	return Vector3(x, y, z)


static func build_world(world_root: Node3D, map_data: Dictionary) -> Camera3D:
	var hx: float = float(map_data.get("half_x", 65.0))
	var hz: float = float(map_data.get("half_z", 102.5))
	_build_terrain_mesh(world_root, map_data, hx, hz)
	_build_plateaus_and_ramps(world_root, map_data)

	# Sports pitches from real OSM polygons sitting cleanly on the flat school hill.
	var soccer_st := SurfaceTool.new()
	soccer_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tennis_st := SurfaceTool.new()
	tennis_st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var has_soccer: bool = false
	var has_tennis: bool = false
	for area in map_data.get("areas", []):
		var poly: PackedVector2Array = area["poly"]
		if str(area["kind"]) == "pitch":
			if "tennis" in str(area.get("sport", "")):
				_add_terrain_polygon(tennis_st, poly, map_data, 0.045)
				has_tennis = true
			else:
				_add_terrain_polygon(soccer_st, poly, map_data, 0.045)
				has_soccer = true
	if has_soccer:
		_commit_mesh(world_root, soccer_st, StylizedMaterials.soccer_material(), "SoccerPitch")
	if has_tennis:
		_commit_mesh(world_root, tennis_st, StylizedMaterials.tennis_material(), "TennisCourt")
	_build_court_details(world_root, map_data)

	# Real OSM streets and footpaths conforming to terrain height.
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
			_add_road_strip(asphalt_st, pts, w, map_data, 0.068, false)
			has_asphalt = true
		else:
			_add_road_strip(path_st, pts, w, map_data, 0.055, true)
			has_path = true
	if has_asphalt:
		_commit_mesh(world_root, asphalt_st, StylizedMaterials.asphalt_material(), "Streets")
	if has_path:
		_commit_mesh(world_root, path_st, StylizedMaterials.footpath_material(), "Footpaths")

	# Real 34 OSM buildings: individual cutaway-ready meshes sitting on their real plateau height.
	var group_colors: Dictionary = {
		"yellow": Color("d6b763"),
		"blue": Color("82a6c6"),
		"red": Color("c67d73"),
		"green": Color("7ca986"),
		"school": Color("dadfd9"),
		"other": Color("a2a8a2")
	}
	var roof_colors: Dictionary = {
		"yellow": Color("3f6848"),
		"blue": Color("3f6848"),
		"red": Color("3f6848"),
		"green": Color("3f6848"),
		"school": Color("839099"),
		"other": Color("5c6560")
	}
	var building_views: Array[Dictionary] = []
	var bld_root := Node3D.new()
	bld_root.name = "Buildings"
	world_root.add_child(bld_root)
	for b in map_data.get("buildings", []):
		var grp: String = str(b.get("group", "other"))
		var is_school: bool = grp == "school"
		var poly: PackedVector2Array = b["poly"]
		var h: float = float(b.get("height", 6.0))
		var base_y: float = MapData.building_base_height(map_data, b)
		var wst := SurfaceTool.new()
		wst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_building_walls(wst, poly, base_y, h)
		var rst := SurfaceTool.new()
		rst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_add_building_roof(rst, poly, base_y + h, is_school)
		rst.generate_normals()
		var mesh := ArrayMesh.new()
		wst.commit(mesh)
		rst.commit(mesh)
		var wmat: StandardMaterial3D = StylizedMaterials.building_wall_material(group_colors.get(grp, Color("b8bdb7")), is_school)
		var rmat: StandardMaterial3D = StylizedMaterials.building_roof_material(roof_colors.get(grp, Color("6c7570")))
		var mi := MeshInstance3D.new()
		mi.name = "B_%s" % str(b.get("id", ""))
		mi.mesh = mesh
		mi.set_surface_override_material(0, wmat)
		if mesh.get_surface_count() > 1:
			mi.set_surface_override_material(1, rmat)
		bld_root.add_child(mi)
		building_views.append({
			"node": mi,
			"wmat": wmat,
			"rmat": rmat,
			"aabb": b["aabb"],
			"top_y": base_y + h,
			"alpha": 1.0
		})
	world_root.set_meta("building_views", building_views)

	_build_obstacles(world_root, map_data)
	_build_neighborhood_props(world_root, map_data, hx, hz)
	_build_horizon_backdrop(world_root, map_data, hx, hz)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, -35, 0)
	sun.light_color = Color("fff3dc")
	sun.light_energy = 0.94
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 135.0
	sun.directional_shadow_fade_start = 0.85
	sun.directional_shadow_pancake_size = 48.0
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.6
	sun.shadow_blur = 1.2
	world_root.add_child(sun)
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color("3a7bd5")
	sky_mat.sky_horizon_color = Color("b8d8f0")
	sky_mat.sky_energy_multiplier = 0.78
	sky_mat.ground_bottom_color = Color("465a4b")
	sky_mat.ground_horizon_color = Color("8aa490")
	sky_mat.ground_energy_multiplier = 0.55
	var sky_res := Sky.new()
	sky_res.sky_material = sky_mat
	var sky := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky_res
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a6c2d8")
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.92
	env.fog_enabled = true
	env.fog_density = 0.0010
	env.fog_light_color = Color("b6d4ec")
	sky.environment = env
	world_root.add_child(sky)
	world_root.set_meta("lighting_rig", {
		"sun": sun,
		"sky_mat": sky_mat,
		"env": env
	})
	var camera := Camera3D.new()
	camera.position = Vector3(0, 32, 22)
	camera.fov = 64.0
	camera.far = 420.0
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
	# Stylized arcade model (hull, tracks, wheels, turret mount, turret, barrel, headlights) lives in tank_visuals.gd.
	var model: Dictionary = TankVisuals.build_model(root, c)
	var turret: Node3D = model["turret"]
	var hull: Node3D = model["hull"]
	var barrel: Node3D = model["barrel"]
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
	var chat_lbl := Label3D.new()
	chat_lbl.text = ""
	chat_lbl.font_size = 44
	chat_lbl.pixel_size = 0.012
	chat_lbl.outline_size = 10
	chat_lbl.outline_modulate = Color(0.03, 0.06, 0.10, 0.95)
	chat_lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	chat_lbl.no_depth_test = true
	chat_lbl.position.y = 2.38
	chat_lbl.visible = false
	root.add_child(chat_lbl)
	var view: Dictionary = {
		"root": root, "hull": hull, "turret": turret, "barrel": barrel, "health": health,
		"tag": nametag, "chat": chat_lbl, "shield": shield_ring, "aim_guide": aim_guide,
		"color": c, "class_idx": 0, "peer": 0
	}
	view.merge(model, false)
	return view


const TIME_OF_DAY_NAMES: Array[String] = ["DAY", "SUNSET", "NIGHT"]


static func apply_time_of_day(world_root: Node3D, tank_pool: Array, preset_idx: int, local_peer_id: int = 0) -> void:
	var idx: int = clampi(preset_idx, 0, TIME_OF_DAY_NAMES.size() - 1)
	if is_instance_valid(world_root) and world_root.has_meta("lighting_rig"):
		var rig: Dictionary = world_root.get_meta("lighting_rig")
		var sun: DirectionalLight3D = rig.get("sun")
		var sky_mat: ProceduralSkyMaterial = rig.get("sky_mat")
		var env: Environment = rig.get("env")
		if idx == 0:
			# DAY
			if sun != null:
				sun.rotation_degrees = Vector3(-50, -35, 0)
				sun.light_color = Color("fff3dc")
				sun.light_energy = 0.94
			if sky_mat != null:
				sky_mat.sky_top_color = Color("3a7bd5")
				sky_mat.sky_horizon_color = Color("b8d8f0")
				sky_mat.sky_energy_multiplier = 0.78
				sky_mat.ground_bottom_color = Color("465a4b")
				sky_mat.ground_horizon_color = Color("8aa490")
			if env != null:
				env.ambient_light_color = Color("a6c2d8")
				env.ambient_light_energy = 0.44
				env.tonemap_exposure = 0.92
				env.fog_density = 0.0010
				env.fog_light_color = Color("b6d4ec")
		elif idx == 1:
			# SUNSET (Golden Hour)
			if sun != null:
				sun.rotation_degrees = Vector3(-18, -68, 0)
				sun.light_color = Color("ff9e5e")
				sun.light_energy = 0.96
			if sky_mat != null:
				sky_mat.sky_top_color = Color("2d2b5e")
				sky_mat.sky_horizon_color = Color("ff8c52")
				sky_mat.sky_energy_multiplier = 0.85
				sky_mat.ground_bottom_color = Color("2c2530")
				sky_mat.ground_horizon_color = Color("8c5442")
			if env != null:
				env.ambient_light_color = Color("d88c72")
				env.ambient_light_energy = 0.42
				env.tonemap_exposure = 0.94
				env.fog_density = 0.0014
				env.fog_light_color = Color("e89266")
		else:
			# NIGHT (Moonlit Labudovo Brdo)
			if sun != null:
				sun.rotation_degrees = Vector3(-42, 48, 0)
				sun.light_color = Color("7fa6e8")
				sun.light_energy = 0.34
			if sky_mat != null:
				sky_mat.sky_top_color = Color("081022")
				sky_mat.sky_horizon_color = Color("182946")
				sky_mat.sky_energy_multiplier = 0.55
				sky_mat.ground_bottom_color = Color("0c121a")
				sky_mat.ground_horizon_color = Color("182436")
			if env != null:
				env.ambient_light_color = Color("44608c")
				env.ambient_light_energy = 0.34
				env.tonemap_exposure = 0.90
				env.fog_density = 0.0022
				env.fog_light_color = Color("142238")
		var low_gfx: bool = bool(world_root.get_meta("graphics_low", false))
		if sun != null:
			sun.shadow_enabled = not low_gfx
		if env != null:
			env.fog_enabled = not low_gfx
		if world_root.has_meta("lamp_halos"):
			var halos: Node3D = world_root.get_meta("lamp_halos")
			if is_instance_valid(halos):
				halos.visible = (idx >= 1)
		if world_root.has_meta("lamp_halo_mat"):
			var hmat: StandardMaterial3D = world_root.get_meta("lamp_halo_mat")
			if hmat != null:
				hmat.albedo_color = Color(1.0, 0.82, 0.45, 0.11 if idx == 1 else 0.22)
		if world_root.has_meta("lamp_head_mat"):
			var hdmat: StandardMaterial3D = world_root.get_meta("lamp_head_mat")
			if hdmat != null:
				hdmat.albedo_color = Color("ffe6a3") if idx == 0 else Color("ffdf7a")
	for view in tank_pool:
		var beams: Node3D = view.get("hl_beams")
		if beams != null:
			beams.visible = (idx >= 1)
		var bmat: StandardMaterial3D = view.get("hl_beam_mat")
		if bmat != null:
			bmat.albedo_color = Color(1.0, 0.94, 0.70, 0.08 if idx == 1 else 0.16)
		var spot: SpotLight3D = view.get("hl_spot")
		if spot != null:
			var is_local: bool = (local_peer_id != 0 and int(view.get("peer", 0)) == local_peer_id)
			spot.visible = (idx == 2 and is_local)


static func apply_graphics_quality(world_root: Node3D, low: bool) -> void:
	if not is_instance_valid(world_root):
		return
	world_root.set_meta("graphics_low", low)
	if world_root.has_meta("lighting_rig"):
		var rig: Dictionary = world_root.get_meta("lighting_rig")
		var sun: DirectionalLight3D = rig.get("sun")
		var env: Environment = rig.get("env")
		if sun != null:
			sun.shadow_enabled = not low
		if env != null:
			env.fog_enabled = not low
			env.glow_enabled = false
			env.ssao_enabled = false
			env.ssr_enabled = false
			env.volumetric_fog_enabled = false


static func set_tank_class(visual: Dictionary, class_idx: int) -> void:
	var c: int = TankClasses.clamp_class(class_idx)
	if int(visual.get("class_idx", -1)) == c:
		return
	visual["class_idx"] = c
	var d: Dictionary = TankClasses.get_def(c)
	var hull: Node3D = visual.get("hull")
	if hull != null:
		hull.scale = d["hull_scale"]
	var turret: Node3D = visual.get("turret")
	if turret != null:
		turret.scale = d["turret_scale"]
		turret.position.y = float(d["turret_y"])
	var barrel: Node3D = visual.get("barrel")
	if barrel != null:
		barrel.scale = d["barrel_scale"]
	TankVisuals.apply_class(visual, c)
	var shield: Node3D = visual.get("shield")
	if shield != null:
		var sc: float = float(d["shield_scale"])
		shield.scale = Vector3(sc, sc, sc)
	var tag: Node3D = visual.get("tag")
	if tag != null:
		tag.position.y = 1.75 + (float(d["turret_y"]) - 0.50) * 1.4
	var health: Node3D = visual.get("health")
	if health != null:
		health.position.y = 1.29 + (float(d["turret_y"]) - 0.50) * 1.4
	var chat_lbl: Node3D = visual.get("chat")
	if chat_lbl != null:
		chat_lbl.position.y = 2.38 + (float(d["turret_y"]) - 0.50) * 1.4


static func set_tank_color(visual: Dictionary, color: Color) -> void:
	var skin_idx: int = int(visual.get("skin_idx", 0))
	if visual.get("color") == color and visual.get("skin_applied", -1) == skin_idx:
		return
	visual["color"] = color
	visual["skin_applied"] = skin_idx
	var body_mat: StandardMaterial3D = visual.get("body_mat")
	var trim_mat: StandardMaterial3D = visual.get("trim_mat")
	var gun_mat: StandardMaterial3D = visual.get("gun_mat")
	var ps := preload("res://scripts/progression_system.gd")
	ps.apply_skin_to_materials(body_mat, trim_mat, color, skin_idx, gun_mat)
	visual["trim_base_emission"] = trim_mat.emission if trim_mat != null else Color(0.0, 0.0, 0.0)


static func set_tank_skin(visual: Dictionary, skin_idx: int) -> void:
	var ps := preload("res://scripts/progression_system.gd")
	var c_skin: int = ps.clamp_skin(skin_idx)
	if int(visual.get("skin_idx", 0)) == c_skin and int(visual.get("skin_applied", -1)) == c_skin:
		return
	visual["skin_idx"] = c_skin
	visual["skin_applied"] = c_skin
	var col: Color = visual.get("color", Color.WHITE)
	var body_mat: StandardMaterial3D = visual.get("body_mat")
	var trim_mat: StandardMaterial3D = visual.get("trim_mat")
	var gun_mat: StandardMaterial3D = visual.get("gun_mat")
	ps.apply_skin_to_materials(body_mat, trim_mat, col, c_skin, gun_mat)
	visual["trim_base_emission"] = trim_mat.emission if trim_mat != null else Color(0.0, 0.0, 0.0)


static func create_tread_pool(world_root: Node3D, count: int = 480) -> Array[MeshInstance3D]:
	var pool: Array[MeshInstance3D] = []
	var qmesh := QuadMesh.new()
	qmesh.size = Vector2(0.34, 0.68)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.07, 0.08, 0.10, 0.48)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for _i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = qmesh
		mi.material_override = mat
		mi.rotation_degrees.x = -90.0
		mi.visible = false
		world_root.add_child(mi)
		pool.append(mi)
	return pool


static func create_scorch_pool(world_root: Node3D, count: int = 64) -> Array[MeshInstance3D]:
	var pool: Array[MeshInstance3D] = []
	var qmesh := QuadMesh.new()
	qmesh.size = Vector2(1.0, 1.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _get_scorch_texture()
	mat.albedo_color = Color(1.0, 1.0, 1.0, 0.85)
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	for _i in range(count):
		var mi := MeshInstance3D.new()
		mi.mesh = qmesh
		mi.material_override = mat
		mi.rotation_degrees.x = -90.0
		mi.visible = false
		world_root.add_child(mi)
		pool.append(mi)
	return pool


static func create_shell_view(world_root: Node3D, p: Vector2, powered: bool, owner_cls: int = 0) -> Node3D:
	var shot := Node3D.new()
	var core_color: Color = Color("ff7a29") if powered else Color("fff4c2")
	var glow_color: Color = Color(1.0, 0.45, 0.14, 0.58) if powered else Color(1.0, 0.78, 0.32, 0.52)
	var tail_color: Color = Color(1.0, 0.55, 0.20, 0.34) if powered else Color(1.0, 0.86, 0.52, 0.28)
	var core_scale := Vector3(0.42, 0.42, 1.15) if powered else Vector3(0.32, 0.32, 0.92)
	var aura_scale := Vector3(0.75, 0.75, 1.65) if powered else Vector3(0.56, 0.56, 1.35)
	var inner_w: float = 0.11 if powered else 0.08
	var inner_len: float = 1.55 if powered else 1.15
	var outer_w: float = 0.22 if powered else 0.16
	var outer_len: float = 2.35 if powered else 1.75
	if not powered:
		if owner_cls == 3:  # Sniper: bright electric-cyan rail tracer
			core_color = Color("b8f4ff")
			glow_color = Color(0.28, 0.86, 1.0, 0.62)
			tail_color = Color(0.24, 0.78, 1.0, 0.36)
			core_scale = Vector3(0.24, 0.24, 1.45)
			aura_scale = Vector3(0.44, 0.44, 2.10)
			inner_w = 0.07
			inner_len = 2.65
			outer_w = 0.14
			outer_len = 3.80
		elif owner_cls == 5:  # Artillery: heavy glowing mortar shell
			core_color = Color("ff9a3c")
			glow_color = Color(1.0, 0.34, 0.12, 0.68)
			tail_color = Color(0.95, 0.44, 0.18, 0.38)
			core_scale = Vector3(0.48, 0.48, 0.95)
			aura_scale = Vector3(0.84, 0.84, 1.35)
			inner_w = 0.14
			inner_len = 1.45
			outer_w = 0.28
			outer_len = 2.40
		elif owner_cls == 6:  # Ricochet: neon-lime plasma bolt
			core_color = Color("b5ff70")
			glow_color = Color(0.38, 0.98, 0.48, 0.62)
			tail_color = Color(0.30, 0.92, 0.56, 0.34)
			core_scale = Vector3(0.30, 0.30, 1.08)
			aura_scale = Vector3(0.56, 0.56, 1.50)
			inner_len = 1.50
			outer_len = 2.20
	# White-hot elongated projectile tip
	var core := MeshInstance3D.new()
	core.mesh = _get_vfx_sphere()
	var m_core: StandardMaterial3D = material(Color("fffdf2"))
	m_core.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core.material_override = m_core
	core.scale = core_scale
	shot.add_child(core)
	# Outer glowing plasma/tracer jacket
	var aura := MeshInstance3D.new()
	aura.mesh = _get_vfx_sphere()
	var m_aura: StandardMaterial3D = material(glow_color)
	m_aura.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_aura.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	aura.material_override = m_aura
	aura.scale = aura_scale
	shot.add_child(aura)
	# Inner hot tracer streak
	var inner_tail_mat: StandardMaterial3D = material(Color(core_color.r, core_color.g, core_color.b, 0.78))
	inner_tail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	inner_tail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	make_cube(shot, Vector3(inner_w, inner_w, inner_len), Vector3(0.0, 0.0, inner_len * 0.50), inner_tail_mat)
	# Outer smoky heat trail
	var outer_tail_mat: StandardMaterial3D = material(tail_color)
	outer_tail_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	outer_tail_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	make_cube(shot, Vector3(outer_w, outer_w, outer_len), Vector3(0.0, 0.0, outer_len * 0.50), outer_tail_mat)
	shot.position = Vector3(p.x, 0.9, p.y)
	world_root.add_child(shot)
	return shot


static func create_artillery_ring(world_root: Node3D, p: Vector2, ground_y: float, radius: float) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(p.x, ground_y + 0.09, p.y)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = maxf(0.4, radius - 0.16)
	torus.outer_radius = radius
	torus.rings = 28
	torus.ring_segments = 8
	ring.mesh = torus
	var rmat: StandardMaterial3D = material(Color(1.0, 0.24, 0.16, 0.72))
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	root.add_child(ring)
	var fill := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = maxf(0.3, radius - 0.12)
	disc.bottom_radius = maxf(0.3, radius - 0.12)
	disc.height = 0.02
	disc.radial_segments = 24
	fill.mesh = disc
	var fmat: StandardMaterial3D = material(Color(1.0, 0.22, 0.14, 0.16))
	fmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	fill.material_override = fmat
	root.add_child(fill)
	world_root.add_child(root)
	return root


static func create_repair_pad_view(world_root: Node3D, p: Vector2, ground_y: float) -> Dictionary:
	var root := Node3D.new()
	root.position = Vector3(p.x, ground_y + 0.06, p.y)
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 2.55
	disc.bottom_radius = 2.68
	disc.height = 0.06
	disc.radial_segments = 24
	base.mesh = disc
	var bmat: StandardMaterial3D = material(Color(0.14, 0.78, 0.48, 0.24))
	bmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	base.material_override = bmat
	root.add_child(base)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 2.40
	torus.outer_radius = 2.62
	torus.rings = 24
	torus.ring_segments = 8
	ring.mesh = torus
	var rmat: StandardMaterial3D = material(Color(0.32, 1.0, 0.62, 0.85))
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = rmat
	root.add_child(ring)
	var cross_mat: StandardMaterial3D = material(Color(0.86, 1.0, 0.92, 0.90))
	cross_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	cross_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	make_cube(root, Vector3(1.55, 0.04, 0.42), Vector3(0.0, 0.04, 0.0), cross_mat)
	make_cube(root, Vector3(0.42, 0.04, 1.55), Vector3(0.0, 0.04, 0.0), cross_mat)
	world_root.add_child(root)
	return {"root": root, "ring": ring, "bmat": bmat, "rmat": rmat, "cmat": cross_mat}


static func update_repair_pad_view(view: Dictionary, cd_ratio: float, anim_t: float) -> void:
	var active: bool = cd_ratio <= 0.01
	var bmat: StandardMaterial3D = view.get("bmat") as StandardMaterial3D
	var rmat: StandardMaterial3D = view.get("rmat") as StandardMaterial3D
	var cmat: StandardMaterial3D = view.get("cmat") as StandardMaterial3D
	var ring: Node3D = view.get("ring") as Node3D
	if active:
		var pulse: float = 0.5 + 0.5 * sin(anim_t * 4.5)
		if bmat != null:
			bmat.albedo_color = Color(0.14, 0.82, 0.50, 0.20 + pulse * 0.12)
		if rmat != null:
			rmat.albedo_color = Color(0.36, 1.0, 0.64, 0.72 + pulse * 0.22)
		if cmat != null:
			cmat.albedo_color = Color(0.88, 1.0, 0.92, 0.92)
		if is_instance_valid(ring):
			ring.rotation.y = anim_t * 0.8
	else:
		if bmat != null:
			bmat.albedo_color = Color(0.32, 0.44, 0.42, 0.12)
		if rmat != null:
			rmat.albedo_color = Color(0.45, 0.58, 0.56, 0.35)
		if cmat != null:
			cmat.albedo_color = Color(0.60, 0.70, 0.68, 0.35)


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


static func spawn_vfx_light(host: Node, world_root: Node3D, at: Vector3, color: Color, energy: float, light_range: float, dur: float) -> void:
	var l := OmniLight3D.new()
	l.position = at
	l.light_color = color
	l.light_energy = energy
	l.omni_range = light_range
	l.omni_attenuation = 1.6
	l.shadow_enabled = false
	world_root.add_child(l)
	var tween := host.create_tween()
	tween.tween_property(l, "light_energy", 0.0, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.finished.connect(l.queue_free)


static func spawn_sparks(host: Node, world_root: Node3D, p: Vector2, color: Color, count: int, height: float = 0.84, spread: float = 2.6, dir_bias: Vector2 = Vector2.ZERO) -> void:
	var mesh: BoxMesh = _get_vfx_box()
	var origin := Vector3(p.x, height, p.y)
	for i in range(count):
		var angle: float = TAU * float(i) / float(maxi(1, count)) + randf_range(-0.35, 0.35)
		var spd: float = spread * randf_range(0.65, 1.35)
		var vx: float = cos(angle) * spd + dir_bias.x * randf_range(1.4, 2.8)
		var vz: float = sin(angle) * spd + dir_bias.y * randf_range(1.4, 2.8)
		var vy: float = randf_range(1.3, 3.2)
		var spark := MeshInstance3D.new()
		spark.mesh = mesh
		var start_col: Color = color.lightened(0.35)
		var m: StandardMaterial3D = material(start_col)
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		spark.material_override = m
		spark.position = origin
		spark.scale = Vector3(0.22, 0.22, randf_range(1.35, 2.15))
		spark.rotation.y = atan2(-vx, -vz)
		spark.rotation.x = randf_range(-0.35, 0.35)
		world_root.add_child(spark)
		var dur: float = randf_range(0.22, 0.36)
		var apex := origin + Vector3(vx * 0.45, vy * 0.48, vz * 0.45)
		var dest := origin + Vector3(vx, maxf(-0.45, vy * 0.12 - 0.85), vz)
		var tween := host.create_tween()
		tween.tween_property(spark, "position", apex, dur * 0.42).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "position", dest, dur * 0.58).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var fade_tw := host.create_tween()
		fade_tw.set_parallel(true)
		fade_tw.tween_property(spark, "scale", Vector3(0.06, 0.06, 0.35), dur)
		var clear_color: Color = color.darkened(0.25)
		clear_color.a = 0.0
		fade_tw.tween_property(m, "albedo_color", clear_color, dur)
		tween.finished.connect(spark.queue_free)


static func spawn_debris(host: Node, world_root: Node3D, p: Vector2, color: Color, count: int, height: float, spread: float = 3.0) -> void:
	var mesh: BoxMesh = _get_vfx_box()
	var origin := Vector3(p.x, height, p.y)
	for i in range(count):
		var ang: float = TAU * float(i) / float(maxi(1, count)) + randf_range(-0.4, 0.4)
		var dist: float = spread * randf_range(0.55, 1.35)
		var chunk := MeshInstance3D.new()
		chunk.mesh = mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = color.darkened(randf_range(0.0, 0.25))
		m.roughness = 0.92
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		chunk.material_override = m
		chunk.position = origin
		chunk.scale = Vector3(randf_range(0.55, 1.25), randf_range(0.32, 0.75), randf_range(0.55, 1.35))
		chunk.rotation = Vector3(randf_range(0.0, TAU), randf_range(0.0, TAU), randf_range(0.0, TAU))
		world_root.add_child(chunk)
		var dur: float = randf_range(0.42, 0.68)
		var peak_y: float = height + randf_range(1.2, 2.8)
		var apex := Vector3(p.x + cos(ang) * dist * 0.5, peak_y, p.y + sin(ang) * dist * 0.5)
		var land := Vector3(p.x + cos(ang) * dist, maxf(height - 0.65, 0.12), p.y + sin(ang) * dist)
		var spin_end := chunk.rotation + Vector3(randf_range(-7.0, 7.0), randf_range(-7.0, 7.0), randf_range(-7.0, 7.0))
		var tw := host.create_tween()
		tw.tween_property(chunk, "position", apex, dur * 0.45).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(chunk, "position", land, dur * 0.55).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		var spin_tw := host.create_tween()
		spin_tw.set_parallel(true)
		spin_tw.tween_property(chunk, "rotation", spin_end, dur)
		var clear_c: Color = m.albedo_color
		clear_c.a = 0.0
		spin_tw.tween_property(m, "albedo_color", clear_c, dur * 0.35).set_delay(dur * 0.65)
		tw.finished.connect(chunk.queue_free)


static func spawn_flash(host: Node, world_root: Node3D, p: Vector2, color: Color, final_size: float, height: float = 0.84, dur: float = 0.20) -> void:
	var effect := MeshInstance3D.new()
	effect.mesh = _get_vfx_sphere()
	var m: StandardMaterial3D = material(color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	effect.material_override = m
	effect.position = Vector3(p.x, height, p.y)
	effect.scale = Vector3.ONE * 0.32
	world_root.add_child(effect)
	var tween := host.create_tween()
	tween.set_parallel(true)
	tween.tween_property(effect, "scale", Vector3.ONE * final_size, dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var clear_color: Color = color
	clear_color.a = 0.0
	tween.tween_property(m, "albedo_color", clear_color, dur)
	tween.finished.connect(effect.queue_free)


static func spawn_smoke_puffs(host: Node, world_root: Node3D, p: Vector2, color: Color, count: int, height: float, spread: float, rise: float, dur: float, start_scale: float = 0.35, end_scale: float = 1.45, dir_bias: Vector2 = Vector2.ZERO) -> void:
	var eff_count: int = maxi(1, int(ceil(float(count) * 0.5))) if (host != null and bool(host.get("graphics_low"))) else count
	var mesh: SphereMesh = _get_vfx_sphere()
	for i in range(eff_count):
		var ang: float = TAU * float(i) / float(maxi(1, eff_count)) + randf_range(-0.35, 0.35)
		var puff := MeshInstance3D.new()
		puff.mesh = mesh
		var m := StandardMaterial3D.new()
		m.albedo_color = color
		m.roughness = 0.96
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		puff.material_override = m
		var s_off: float = spread * randf_range(0.18, 0.36)
		puff.position = Vector3(p.x + cos(ang) * s_off + dir_bias.x * 0.25, height + randf_range(-0.08, 0.14), p.y + sin(ang) * s_off + dir_bias.y * 0.25)
		puff.scale = Vector3.ONE * (start_scale * randf_range(0.85, 1.15))
		world_root.add_child(puff)
		var p_dur: float = dur * randf_range(0.85, 1.2)
		var dest := Vector3(
			p.x + cos(ang) * spread * randf_range(0.75, 1.25) + dir_bias.x * randf_range(1.1, 2.2),
			height + rise * randf_range(0.75, 1.25),
			p.y + sin(ang) * spread * randf_range(0.75, 1.25) + dir_bias.y * randf_range(1.1, 2.2)
		)
		var tween := host.create_tween()
		tween.set_parallel(true)
		tween.tween_property(puff, "position", dest, p_dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(puff, "scale", Vector3.ONE * (end_scale * randf_range(0.85, 1.25)), p_dur)
		var clear_c: Color = color.darkened(0.22)
		clear_c.a = 0.0
		tween.tween_property(m, "albedo_color", clear_c, p_dur)
		tween.finished.connect(puff.queue_free)


static func spawn_shockwave_ring(host: Node, world_root: Node3D, p: Vector2, color: Color, height: float, end_scale: float, dur: float = 0.34) -> void:
	var ring := MeshInstance3D.new()
	ring.mesh = _get_vfx_torus()
	var m: StandardMaterial3D = material(color)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring.material_override = m
	ring.position = Vector3(p.x, height, p.y)
	ring.scale = Vector3(0.4, 0.25, 0.4)
	world_root.add_child(ring)
	var tween := host.create_tween()
	tween.set_parallel(true)
	tween.tween_property(ring, "scale", Vector3(end_scale, 0.12, end_scale), dur).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var clear_c: Color = color
	clear_c.a = 0.0
	tween.tween_property(m, "albedo_color", clear_c, dur)
	tween.finished.connect(ring.queue_free)


static func spawn_muzzle_vfx(host: Node, world_root: Node3D, p: Vector2, height: float, powered: bool = false, dir_xz: Vector2 = Vector2.ZERO) -> void:
	var flash_col: Color = Color("ff9e3d") if powered else Color("ffe38a")
	var fwd: Vector2 = dir_xz.normalized() if dir_xz.length_squared() > 0.001 else Vector2(0.0, -1.0)
	var yaw: float = atan2(-fwd.x, -fwd.y)
	# Core white-hot flash + brief OmniLight3D illuminating hull & surroundings
	spawn_flash(host, world_root, p, Color("fffbe0"), 0.85 if powered else 0.58, height, 0.09)
	spawn_vfx_light(host, world_root, Vector3(p.x, height + 0.15, p.y), flash_col, 3.8 if powered else 2.6, 8.5 if powered else 6.2, 0.095)
	# Directional forward flame cone + dual muzzle-brake side vents
	var cone_root := Node3D.new()
	cone_root.position = Vector3(p.x, height, p.y)
	cone_root.rotation.y = yaw
	world_root.add_child(cone_root)
	var m_flame: StandardMaterial3D = material(flash_col)
	m_flame.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m_flame.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var fwd_cone := MeshInstance3D.new()
	fwd_cone.mesh = _get_vfx_cone()
	fwd_cone.material_override = m_flame
	fwd_cone.rotation_degrees.x = -90.0
	fwd_cone.position = Vector3(0.0, 0.0, -0.55 if not powered else -0.72)
	fwd_cone.scale = Vector3(1.15, 1.35, 1.15) if powered else Vector3(0.85, 1.0, 0.85)
	cone_root.add_child(fwd_cone)
	for side in [-1.0, 1.0]:
		var vent := MeshInstance3D.new()
		vent.mesh = _get_vfx_cone()
		vent.material_override = m_flame
		vent.rotation_degrees.z = -90.0 * side
		vent.position = Vector3(side * 0.34, 0.0, -0.05)
		vent.scale = Vector3(0.52, 0.62, 0.52) if powered else Vector3(0.40, 0.48, 0.40)
		cone_root.add_child(vent)
	var tw := host.create_tween()
	tw.set_parallel(true)
	tw.tween_property(cone_root, "scale", Vector3(1.35, 1.35, 1.55), 0.10).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	var clear_f: Color = flash_col
	clear_f.a = 0.0
	tw.tween_property(m_flame, "albedo_color", clear_f, 0.10)
	tw.finished.connect(cone_root.queue_free)
	# Directional gunsmoke plume + hot forward muzzle sparks
	spawn_smoke_puffs(host, world_root, p, Color(0.76, 0.78, 0.80, 0.62), 4 if powered else 3, height + 0.04, 0.65, 0.85, 0.48, 0.28, 1.25, fwd * 0.9)
	spawn_sparks(host, world_root, p, flash_col, 6 if powered else 4, height, 1.4, fwd * 1.1)


static func spawn_impact_vfx(host: Node, world_root: Node3D, p: Vector2, height: float, is_hit: bool = false) -> void:
	var core_col: Color = Color("fff6c7") if is_hit else Color("ffdf9e")
	var spark_col: Color = Color("ff9f2e") if is_hit else Color("ffc86b")
	spawn_flash(host, world_root, p, core_col, 1.35 if is_hit else 0.98, height, 0.14)
	spawn_vfx_light(host, world_root, Vector3(p.x, height + 0.2, p.y), spark_col, 3.2 if is_hit else 2.0, 7.5 if is_hit else 5.5, 0.12)
	if is_hit:
		spawn_shockwave_ring(host, world_root, p, Color(1.0, 0.82, 0.36, 0.85), height - 0.1, 2.2, 0.22)
	spawn_sparks(host, world_root, p, spark_col, 10 if is_hit else 6, height, 3.1 if is_hit else 2.2)
	spawn_debris(host, world_root, p, Color(0.28, 0.27, 0.25) if not is_hit else Color(0.22, 0.24, 0.26), 4 if is_hit else 3, height, 2.6)
	spawn_smoke_puffs(host, world_root, p, Color(0.48, 0.47, 0.45, 0.62), 4, height, 1.15, 1.25, 0.52, 0.34, 1.35)


static func spawn_explosion_vfx(host: Node, world_root: Node3D, p: Vector2, height: float) -> void:
	# Multi-stage fireball + intense dynamic OmniLight3D
	spawn_flash(host, world_root, p, Color("fffbe0"), 2.4, height + 0.20, 0.16)
	spawn_flash(host, world_root, p, Color("ff6e24"), 3.8, height + 0.10, 0.32)
	for off in [Vector2(0.65, 0.45), Vector2(-0.6, 0.5), Vector2(0.1, -0.7)]:
		spawn_flash(host, world_root, p + off, Color("e8481c"), 2.4, height + randf_range(0.25, 0.75), 0.36)
	spawn_vfx_light(host, world_root, Vector3(p.x, height + 0.65, p.y), Color("ff8c38"), 6.5, 15.0, 0.38)
	# Dual ground shockwave (bright blast ring + dusty outer wave)
	spawn_shockwave_ring(host, world_root, p, Color(1.0, 0.74, 0.30, 0.90), maxf(0.15, height - 0.55), 4.6, 0.36)
	spawn_shockwave_ring(host, world_root, p, Color(0.72, 0.68, 0.62, 0.55), maxf(0.12, height - 0.62), 6.2, 0.52)
	# Heavy ballistic spark shower + tumbling tank armor debris + tall black smoke plume
	spawn_sparks(host, world_root, p, Color("ff9d3b"), 14, height + 0.15, 4.4)
	spawn_debris(host, world_root, p, Color(0.16, 0.18, 0.20), 6, height + 0.15, 4.2)
	spawn_smoke_puffs(host, world_root, p, Color(0.16, 0.17, 0.19, 0.78), 7, height + 0.25, 2.5, 3.6, 1.05, 0.62, 2.65)


static func spawn_bubble_vfx(host: Node, world_root: Node3D, p: Vector2, color: Color, height: float) -> void:
	spawn_flash(host, world_root, p, color, 1.5, height)
	spawn_shockwave_ring(host, world_root, p, Color(color.r, color.g, color.b, 0.85), height - 0.2, 2.6, 0.30)
	spawn_sparks(host, world_root, p, color.lightened(0.25), 7, height + 0.15)


static func spawn_dash_vfx(host: Node, world_root: Node3D, p: Vector2, height: float) -> void:
	spawn_shockwave_ring(host, world_root, p, Color(0.32, 0.90, 1.0, 0.85), maxf(0.15, height - 0.35), 2.5, 0.26)
	spawn_smoke_puffs(host, world_root, p, Color(0.55, 0.92, 1.0, 0.55), 3, height - 0.1, 0.95, 0.65, 0.30, 0.28, 1.05)


static func spawn_fire_zone_vfx(host: Node, world_root: Node3D, p: Vector2, height: float, dur: float = 3.0, radius: float = 2.8) -> void:
	if not is_instance_valid(world_root):
		return
	var is_low: bool = bool(host.get("graphics_low"))
	var root := Node3D.new()
	root.position = Vector3(p.x, height, p.y)
	world_root.add_child(root)

	# Glowing hazard perimeter ring on the ground
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = maxf(0.4, radius - 0.26)
	ring_mesh.outer_radius = radius
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 6
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(1.0, 0.42, 0.10, 0.68)
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = ring_mat
	ring.scale = Vector3(1.0, 0.20, 1.0)
	root.add_child(ring)

	# Warm inner scorched ember disc
	var disc_mesh := CylinderMesh.new()
	disc_mesh.top_radius = radius * 0.88
	disc_mesh.bottom_radius = radius * 0.92
	disc_mesh.height = 0.05
	disc_mesh.radial_segments = 16
	var disc_mat := StandardMaterial3D.new()
	disc_mat.albedo_color = Color(0.88, 0.22, 0.05, 0.36)
	disc_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	disc_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var disc := MeshInstance3D.new()
	disc.mesh = disc_mesh
	disc.material_override = disc_mat
	root.add_child(disc)

	# Stylized faceted low-poly fire clusters (layered red-orange base -> bright orange mid -> golden yellow core)
	# Uses diamond-rotated low-poly BoxMesh/SphereMesh(4x2) instead of sharp cones/spikes!
	var poly_mesh := SphereMesh.new()
	poly_mesh.radius = 0.42
	poly_mesh.height = 0.92
	poly_mesh.radial_segments = 5
	poly_mesh.rings = 2
	var ember_mesh := BoxMesh.new()
	ember_mesh.size = Vector3(0.14, 0.14, 0.14)

	var offsets: Array[Vector2] = [
		Vector2(0.0, 0.0), Vector2(1.05, 0.55), Vector2(-1.0, 0.65),
		Vector2(0.80, -0.95), Vector2(-0.88, -0.78), Vector2(0.12, 1.32),
		Vector2(-0.22, -1.25)
	]
	if is_low:
		offsets = offsets.slice(0, 4)

	var layer_colors: Array[Color] = [
		Color(0.95, 0.24, 0.05, 0.86),  # Outer red-orange flame
		Color(1.00, 0.52, 0.08, 0.90),  # Mid vibrant orange flame
		Color(1.00, 0.86, 0.24, 0.92)   # Inner golden-yellow core
	]
	var layer_mats: Array[StandardMaterial3D] = []
	for col in layer_colors:
		var lm := StandardMaterial3D.new()
		lm.albedo_color = col
		lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		layer_mats.append(lm)

	var tw := host.create_tween()
	tw.set_parallel(true)

	for fi in range(offsets.size()):
		var off: Vector2 = offsets[fi]
		var sc: float = 1.25 if fi == 0 else randf_range(0.75, 1.08)
		var cluster := Node3D.new()
		cluster.position = Vector3(off.x, 0.08, off.y)
		cluster.rotation.y = randf_range(0.0, TAU)
		root.add_child(cluster)

		# 3 layered low-poly flame blobs per cluster (2 on GRAPHICS: LOW)
		var layers: int = 2 if is_low else 3
		for li in range(layers):
			var f_mi := MeshInstance3D.new()
			f_mi.mesh = poly_mesh
			f_mi.material_override = layer_mats[li]
			var w_sc: float = sc * (1.28 - float(li) * 0.28)
			var h_sc: float = sc * (0.92 + float(li) * 0.26)
			f_mi.position = Vector3(randf_range(-0.10, 0.10), 0.28 * sc + float(li) * 0.20 * sc, randf_range(-0.10, 0.10))
			f_mi.rotation = Vector3(randf_range(-0.22, 0.22), randf_range(0.0, TAU), randf_range(-0.22, 0.22))
			f_mi.scale = Vector3(w_sc, h_sc, w_sc)
			cluster.add_child(f_mi)

		# Organic multi-beat flicker + gentle swirl + smooth die-down
		var phase_d: float = float(fi % 3) * 0.08
		var beat: float = maxf(0.28, (dur - 0.65) / 4.0)
		var c_tw := host.create_tween()
		c_tw.tween_property(cluster, "scale", Vector3(0.92, 1.24, 0.92), beat).set_delay(phase_d).set_trans(Tween.TRANS_SINE)
		c_tw.tween_property(cluster, "scale", Vector3(1.12, 0.86, 1.12), beat).set_trans(Tween.TRANS_SINE)
		c_tw.tween_property(cluster, "scale", Vector3(0.95, 1.18, 0.95), beat).set_trans(Tween.TRANS_SINE)
		c_tw.tween_property(cluster, "scale", Vector3(0.25, 0.05, 0.25), maxf(0.4, dur - beat * 3.0 - phase_d)).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tw.tween_property(cluster, "rotation:y", cluster.rotation.y + (1.4 if fi % 2 == 0 else -1.4), dur)

	# Rising low-poly ember cubes
	var ember_count: int = 3 if is_low else 6
	for ei in range(ember_count):
		var em := MeshInstance3D.new()
		em.mesh = ember_mesh
		em.material_override = layer_mats[2]
		var ang: float = randf_range(0.0, TAU)
		var r_em: float = randf_range(0.2, radius * 0.65)
		em.position = Vector3(cos(ang) * r_em, 0.35, sin(ang) * r_em)
		em.rotation = Vector3(randf_range(0.0, PI), randf_range(0.0, PI), randf_range(0.0, PI))
		root.add_child(em)
		var e_delay: float = randf_range(0.0, dur * 0.45)
		var e_dur: float = clampf(dur - e_delay - 0.15, 0.6, 1.6)
		tw.tween_property(em, "position", Vector3(em.position.x + randf_range(-0.5, 0.5), randf_range(2.1, 3.4), em.position.z + randf_range(-0.5, 0.5)), e_dur).set_delay(e_delay).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(em, "scale", Vector3.ONE * 0.05, e_dur).set_delay(e_delay)

	# Soft rising dark smoke puffs above the fire patch
	spawn_smoke_puffs(host, world_root, p, Color(0.16, 0.15, 0.15, 0.46), 3 if is_low else 5, height + 0.85, 1.2, 2.2, 0.45, minf(1.6, dur * 0.7), 1.45)

	for lm in layer_mats:
		tw.tween_property(lm, "albedo_color", Color(1.0, 0.32, 0.05, 0.0), 0.70).set_delay(maxf(0.1, dur - 0.70))
	tw.tween_property(ring_mat, "albedo_color", Color(1.0, 0.35, 0.08, 0.0), 0.70).set_delay(maxf(0.1, dur - 0.70))
	tw.tween_property(disc_mat, "albedo_color", Color(0.88, 0.22, 0.05, 0.0), 0.70).set_delay(maxf(0.1, dur - 0.70))
	tw.finished.connect(root.queue_free)


static func create_barrel_view(world_root: Node3D, p: Vector2, ground_y: float) -> Node3D:
	var root := Node3D.new()
	root.position = Vector3(p.x, ground_y, p.y)
	world_root.add_child(root)
	var body_mesh := CylinderMesh.new()
	body_mesh.top_radius = 0.46
	body_mesh.bottom_radius = 0.48
	body_mesh.height = 1.24
	body_mesh.radial_segments = 14
	var body := MeshInstance3D.new()
	body.mesh = body_mesh
	body.material_override = material(Color("d63b32"))
	body.position.y = 0.62
	root.add_child(body)
	var band_mesh := CylinderMesh.new()
	band_mesh.top_radius = 0.49
	band_mesh.bottom_radius = 0.49
	band_mesh.height = 0.20
	band_mesh.radial_segments = 14
	var band_mat: StandardMaterial3D = material(Color("ffd147"))
	band_mat.emission_enabled = true
	band_mat.emission = Color("ff9e2c")
	band_mat.emission_energy_multiplier = 0.35
	var band := MeshInstance3D.new()
	band.mesh = band_mesh
	band.material_override = band_mat
	band.position.y = 0.64
	root.add_child(band)
	var cap_mesh := CylinderMesh.new()
	cap_mesh.top_radius = 0.42
	cap_mesh.bottom_radius = 0.42
	cap_mesh.height = 0.08
	cap_mesh.radial_segments = 14
	var cap := MeshInstance3D.new()
	cap.mesh = cap_mesh
	cap.material_override = material(Color("262d33"))
	cap.position.y = 1.26
	root.add_child(cap)
	return root


static func create_cover_view(world_root: Node3D, p: Vector2, ground_y: float, kind: int) -> Dictionary:
	var root := Node3D.new()
	root.position = Vector3(p.x, ground_y, p.y)
	world_root.add_child(root)
	var body := MeshInstance3D.new()
	var top := MeshInstance3D.new()
	var stripe := MeshInstance3D.new()
	if kind == 0:
		# Wooden crate stack
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(1.85, 0.96, 1.85)
		body.mesh = bmesh
		body.material_override = material(Color("a87442"))
		body.position = Vector3(0.0, 0.48, 0.0)
		root.add_child(body)
		var tmesh := BoxMesh.new()
		tmesh.size = Vector3(1.12, 0.62, 1.12)
		top.mesh = tmesh
		top.material_override = material(Color("c48d55"))
		top.position = Vector3(0.14, 1.24, -0.10)
		top.rotation.y = 0.28
		root.add_child(top)
		var smesh := BoxMesh.new()
		smesh.size = Vector3(1.90, 0.14, 1.90)
		stripe.mesh = smesh
		stripe.material_override = material(Color("5d3c20"))
		stripe.position = Vector3(0.0, 0.50, 0.0)
		root.add_child(stripe)
	else:
		# Reinforced concrete / sandbag barrier
		var bmesh := BoxMesh.new()
		bmesh.size = Vector3(2.35, 1.08, 1.42)
		body.mesh = bmesh
		body.material_override = material(Color("7b858d"))
		body.position = Vector3(0.0, 0.54, 0.0)
		root.add_child(body)
		var tmesh := BoxMesh.new()
		tmesh.size = Vector3(2.05, 0.34, 1.02)
		top.mesh = tmesh
		top.material_override = material(Color("9aa5ad"))
		top.position = Vector3(0.0, 1.18, 0.0)
		root.add_child(top)
		var smesh := BoxMesh.new()
		smesh.size = Vector3(2.38, 0.18, 1.46)
		stripe.mesh = smesh
		stripe.material_override = material(Color("e0a938"))
		stripe.position = Vector3(0.0, 0.78, 0.0)
		root.add_child(stripe)
	return {"root": root, "body": body, "top": top, "stripe": stripe, "kind": kind, "stage": 2}


static func update_cover_damage(view: Dictionary, hp: int, max_hp: int) -> void:
	var ratio: float = clampf(float(hp) / maxf(1.0, float(max_hp)), 0.0, 1.0)
	var stage: int = 2 if ratio > 0.66 else (1 if ratio > 0.33 else 0)
	if int(view.get("stage", 2)) == stage:
		return
	view["stage"] = stage
	var root: Node3D = view["root"]
	var body: MeshInstance3D = view["body"]
	var top: MeshInstance3D = view["top"]
	var kind: int = int(view.get("kind", 0))
	if not is_instance_valid(root):
		return
	if stage == 2:
		root.scale = Vector3.ONE
		if is_instance_valid(top):
			top.visible = true
	elif stage == 1:
		root.scale = Vector3(1.0, 0.88, 1.0)
		root.rotation.z = 0.04 if kind == 0 else -0.03
		if is_instance_valid(top):
			top.visible = true
			top.rotation.z = 0.14
		if is_instance_valid(body):
			body.material_override = material(Color("7d532d") if kind == 0 else Color("5c656c"))
	else:
		root.scale = Vector3(1.04, 0.64, 1.04)
		root.rotation.z = -0.07 if kind == 0 else 0.06
		if is_instance_valid(top):
			top.visible = false
		if is_instance_valid(body):
			body.material_override = material(Color("52341c") if kind == 0 else Color("41484d"))


static func create_team_base_view(world_root: Node3D, p: Vector2, ground_y: float, col: Color, label_txt: String) -> Dictionary:
	var root := Node3D.new()
	root.position = Vector3(p.x, ground_y + 0.12, p.y)
	world_root.add_child(root)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 6.6
	ring_mesh.outer_radius = 7.0
	ring_mesh.rings = 32
	ring_mesh.ring_segments = 8
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(col.r, col.g, col.b, 0.52)
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = ring_mat
	ring.scale = Vector3(1.0, 0.22, 1.0)
	root.add_child(ring)
	var lbl := Label3D.new()
	lbl.text = label_txt
	lbl.font_size = 44
	lbl.pixel_size = 0.016
	lbl.modulate = Color(col.r, col.g, col.b, 0.92)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position.y = 3.2
	root.add_child(lbl)
	return {"root": root, "ring_mat": ring_mat, "label": lbl}


static func create_capture_zone_view(world_root: Node3D, p: Vector2, ground_y: float, radius: float) -> Dictionary:
	var root := Node3D.new()
	root.position = Vector3(p.x, ground_y + 0.14, p.y)
	root.visible = false
	world_root.add_child(root)
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = maxf(0.5, radius - 0.35)
	ring_mesh.outer_radius = radius
	ring_mesh.rings = 36
	ring_mesh.ring_segments = 10
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.62)
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = ring_mat
	ring.scale = Vector3(1.0, 0.28, 1.0)
	root.add_child(ring)
	var beacon_mesh := CylinderMesh.new()
	beacon_mesh.top_radius = 0.25
	beacon_mesh.bottom_radius = 0.38
	beacon_mesh.height = 6.0
	beacon_mesh.radial_segments = 12
	var beacon_mat := StandardMaterial3D.new()
	beacon_mat.albedo_color = Color(0.92, 0.96, 1.0, 0.22)
	beacon_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beacon_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var beacon := MeshInstance3D.new()
	beacon.mesh = beacon_mesh
	beacon.material_override = beacon_mat
	beacon.position.y = 3.0
	root.add_child(beacon)
	var lbl := Label3D.new()
	lbl.text = "CAPTURE ZONE"
	lbl.font_size = 54
	lbl.pixel_size = 0.018
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position.y = 5.4
	root.add_child(lbl)
	return {"root": root, "ring_mat": ring_mat, "beacon_mat": beacon_mat, "label": lbl}


static func update_capture_zone_view(view: Dictionary, show: bool, owner: int, anim_t: float) -> void:
	if view.is_empty():
		return
	var root: Node3D = view["root"]
	root.visible = show
	if not show:
		return
	var col: Color = Color("e8f2fa")
	var txt: String = "CAPTURE ZONE"
	if owner == 1:
		col = Color("4da6ff")
		txt = "BLUE ZONE"
	elif owner == 2:
		col = Color("ff6b6b")
		txt = "RED ZONE"
	elif owner == -1:
		col = Color("ffb84d")
		txt = "CONTESTED!"
	var pulse: float = 0.55 + 0.20 * sin(anim_t * 3.8)
	(view["ring_mat"] as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, pulse)
	(view["beacon_mat"] as StandardMaterial3D).albedo_color = Color(col.r, col.g, col.b, 0.18 + 0.08 * sin(anim_t * 3.8))
	var lbl: Label3D = view["label"]
	lbl.text = txt
	lbl.modulate = col.lightened(0.15)


static func spawn_floating_text(host: Node, world_root: Node3D, p: Vector2, height: float, text_val: String, color: Color, emphasize: bool = false) -> void:
	if not is_instance_valid(world_root):
		return
	var lbl := Label3D.new()
	lbl.text = text_val
	lbl.font_size = 56 if emphasize else 44
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.04, 0.06, 0.09, 0.92)
	lbl.pixel_size = 0.0135 if emphasize else 0.012
	lbl.modulate = color
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	var jitter_x: float = randf_range(-0.35, 0.35)
	lbl.position = Vector3(p.x + jitter_x, height, p.y)
	world_root.add_child(lbl)
	var dest := Vector3(p.x + jitter_x, height + (1.75 if emphasize else 1.35), p.y)
	var clear_c := Color(color.r, color.g, color.b, 0.0)
	var clear_o := Color(0.04, 0.06, 0.09, 0.0)
	var dur: float = 0.85 if emphasize else 0.72
	var tween := host.create_tween()
	tween.set_parallel(true)
	tween.tween_property(lbl, "position", dest, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_property(lbl, "modulate", clear_c, dur).set_delay(dur * 0.32)
	tween.tween_property(lbl, "outline_modulate", clear_o, dur).set_delay(dur * 0.32)
	tween.finished.connect(lbl.queue_free)


static func spawn_team_ping_vfx(host: Node, world_root: Node3D, map_data: Dictionary, world_pos: Vector2, sender_name: String, color: Color, dur: float = 5.0) -> void:
	if not is_instance_valid(world_root):
		return
	var gy: float = MapData.get_ground_height(map_data, world_pos)
	var root := Node3D.new()
	root.position = Vector3(world_pos.x, gy + 0.08, world_pos.y)
	world_root.add_child(root)

	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.65
	ring_mesh.outer_radius = 2.15
	ring_mesh.rings = 24
	ring_mesh.ring_segments = 8
	var ring_mat := StandardMaterial3D.new()
	ring_mat.albedo_color = Color(color.r, color.g, color.b, 0.88)
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var ring := MeshInstance3D.new()
	ring.mesh = ring_mesh
	ring.material_override = ring_mat
	ring.scale = Vector3(1.0, 0.25, 1.0)
	root.add_child(ring)

	var pillar_mesh := CylinderMesh.new()
	pillar_mesh.top_radius = 0.22
	pillar_mesh.bottom_radius = 0.42
	pillar_mesh.height = 14.0
	pillar_mesh.radial_segments = 12
	var pillar_mat := StandardMaterial3D.new()
	pillar_mat.albedo_color = Color(color.r, color.g, color.b, 0.38)
	pillar_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pillar_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var pillar := MeshInstance3D.new()
	pillar.mesh = pillar_mesh
	pillar.material_override = pillar_mat
	pillar.position.y = 7.0
	root.add_child(pillar)

	var lbl := Label3D.new()
	lbl.text = "PING  •  %s" % sender_name.to_upper()
	lbl.font_size = 56
	lbl.outline_size = 10
	lbl.outline_modulate = Color(0.03, 0.05, 0.08, 0.94)
	lbl.pixel_size = 0.016
	lbl.modulate = color.lightened(0.22)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.no_depth_test = true
	lbl.position.y = 6.2
	root.add_child(lbl)

	var tw := host.create_tween()
	tw.set_parallel(true)
	tw.tween_property(ring, "scale", Vector3(1.45, 0.25, 1.45), 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(ring_mat, "albedo_color", Color(color.r, color.g, color.b, 0.0), 0.9).set_delay(maxf(0.1, dur - 0.9))
	tw.tween_property(pillar_mat, "albedo_color", Color(color.r, color.g, color.b, 0.0), 0.9).set_delay(maxf(0.1, dur - 0.9))
	tw.tween_property(lbl, "modulate", Color(color.r, color.g, color.b, 0.0), 0.8).set_delay(maxf(0.1, dur - 0.8))
	tw.tween_property(lbl, "outline_modulate", Color(0.03, 0.05, 0.08, 0.0), 0.8).set_delay(maxf(0.1, dur - 0.8))
	tw.finished.connect(root.queue_free)
