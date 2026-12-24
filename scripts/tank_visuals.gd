extends RefCounted
## Stylized arcade tank model for LBTanks.
## Builds shared procedural meshes once (cached for all pool slots), per-slot materials,
## class-specific parts, and client-only animation (tracks, wheels, recoil, suspension, hit flash).
## Purely visual: never touches server physics, collision or protocol.

const StylizedMaterials = preload("res://scripts/stylized_materials.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")

const TRACK_X: float = 0.95
const WHEEL_X: float = 1.24
const WHEEL_R: float = 0.15
const SMALL_WHEEL_R: float = 0.12
const ROAD_WHEEL_Z: Array[float] = [-0.80, -0.40, 0.0, 0.40, 0.80]
const TRACK_UV_DENSITY: float = 1.6
const ARMOR_UV: float = 0.6
const SPRING_K: float = 230.0
const SPRING_C: float = 17.0
const FLASH_TIME: float = 0.12

# Side profiles are (z, y) with forward = -Z; tracks rest exactly on y = -0.37 (root sits at ground + 0.38).
const HULL_PROFILE: Array[Vector2] = [
	Vector2(-1.05, -0.24), Vector2(-1.28, 0.02), Vector2(-0.70, 0.30),
	Vector2(0.95, 0.30), Vector2(1.15, 0.12), Vector2(1.08, -0.24)
]
const TRACK_PROFILE: Array[Vector2] = [
	Vector2(-1.18, -0.37), Vector2(1.18, -0.37), Vector2(1.32, -0.22), Vector2(1.30, 0.06),
	Vector2(1.16, 0.20), Vector2(-1.16, 0.20), Vector2(-1.34, 0.04), Vector2(-1.34, -0.20)
]
const FENDER_PROFILE: Array[Vector2] = [
	Vector2(-1.36, 0.19), Vector2(1.24, 0.19), Vector2(1.24, 0.25), Vector2(-1.30, 0.25)
]
const SKIRT_PROFILE: Array[Vector2] = [
	Vector2(-1.20, 0.22), Vector2(1.16, 0.22), Vector2(1.12, -0.03), Vector2(-1.06, -0.03)
]
const HEAVY_PLATE_PROFILE: Array[Vector2] = [
	Vector2(-1.22, 0.05), Vector2(-0.76, 0.27), Vector2(-0.79, 0.333), Vector2(-1.25, 0.113)
]
# Plan rings are (x, z).
const TURRET_BOTTOM: Array[Vector2] = [
	Vector2(-0.30, -0.78), Vector2(0.30, -0.78), Vector2(0.68, -0.40), Vector2(0.70, 0.42),
	Vector2(0.50, 0.62), Vector2(-0.50, 0.62), Vector2(-0.70, 0.42), Vector2(-0.68, -0.40)
]
const TURRET_TOP: Array[Vector2] = [
	Vector2(-0.22, -0.58), Vector2(0.22, -0.58), Vector2(0.52, -0.30), Vector2(0.56, 0.38),
	Vector2(0.40, 0.52), Vector2(-0.40, 0.52), Vector2(-0.56, 0.38), Vector2(-0.52, -0.30)
]
const BUSTLE_BOTTOM: Array[Vector2] = [
	Vector2(-0.46, 0.50), Vector2(0.46, 0.50), Vector2(0.46, 0.86),
	Vector2(0.36, 0.98), Vector2(-0.36, 0.98), Vector2(-0.46, 0.86)
]
const BUSTLE_TOP: Array[Vector2] = [
	Vector2(-0.42, 0.54), Vector2(0.42, 0.54), Vector2(0.42, 0.84),
	Vector2(0.33, 0.94), Vector2(-0.33, 0.94), Vector2(-0.42, 0.84)
]
const MANTLET_BOTTOM: Array[Vector2] = [
	Vector2(-0.24, -0.60), Vector2(0.24, -0.60), Vector2(0.20, -0.90), Vector2(-0.20, -0.90)
]
const MANTLET_TOP: Array[Vector2] = [
	Vector2(-0.20, -0.60), Vector2(0.20, -0.60), Vector2(0.16, -0.84), Vector2(-0.16, -0.84)
]

static var _mesh_cache: Dictionary = {}
static var _beam_mesh: CylinderMesh = null


# ----------------------------- GEOMETRY PRIMITIVES ------------------------------

static func _new_st() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st


static func _xf(pos: Vector3, rot_deg: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(Basis.from_euler(rot_deg * (PI / 180.0)), pos)


static func _basis_y_to(dir: Vector3) -> Basis:
	var y: Vector3 = dir.normalized()
	var ref: Vector3 = Vector3.BACK if absf(y.z) < 0.95 else Vector3.RIGHT
	var x: Vector3 = y.cross(ref).normalized()
	var z: Vector3 = x.cross(y).normalized()
	return Basis(x, y, z)


static func _emit_tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, ua: Vector2, ub: Vector2, uc: Vector2, center: Vector3, na: Vector3 = Vector3.ZERO, nb: Vector3 = Vector3.ZERO, nc: Vector3 = Vector3.ZERO) -> void:
	var n: Vector3 = (b - a).cross(c - a)
	if n.length_squared() < 1e-12:
		return
	n = n.normalized()
	# All parts are convex: orient every face away from the part center.
	if n.dot((a + b + c) / 3.0 - center) < 0.0:
		var tp: Vector3 = b
		b = c
		c = tp
		var tu: Vector2 = ub
		ub = uc
		uc = tu
		var tn: Vector3 = nb
		nb = nc
		nc = tn
		n = -n
	var smooth: bool = na != Vector3.ZERO
	# Godot treats clockwise triangles as front faces, so emit a, c, b for an outward CCW normal.
	st.set_normal(na if smooth else n)
	st.set_uv(ua)
	st.add_vertex(a)
	st.set_normal(nc if smooth else n)
	st.set_uv(uc)
	st.add_vertex(c)
	st.set_normal(nb if smooth else n)
	st.set_uv(ub)
	st.add_vertex(b)


static func _loft(st: SurfaceTool, ring_a: PackedVector3Array, ring_b: PackedVector3Array, xf: Transform3D, caps: bool = true, smooth: bool = false, uv_s: float = ARMOR_UV, cap_st: SurfaceTool = null) -> void:
	var n: int = ring_a.size()
	var wa := PackedVector3Array()
	var wb := PackedVector3Array()
	var ca := Vector3.ZERO
	var cb := Vector3.ZERO
	for i in range(n):
		wa.append(xf * ring_a[i])
		wb.append(xf * ring_b[i])
		ca += wa[i]
		cb += wb[i]
	ca /= float(n)
	cb /= float(n)
	var center: Vector3 = (ca + cb) * 0.5
	var across: float = ca.distance_to(cb) * uv_s
	var cum: float = 0.0
	for i in range(n):
		var j: int = (i + 1) % n
		var seg: float = wa[i].distance_to(wa[j])
		var v0: float = cum * uv_s
		var v1: float = (cum + seg) * uv_s
		cum += seg
		var nai := Vector3.ZERO
		var naj := Vector3.ZERO
		var nbi := Vector3.ZERO
		var nbj := Vector3.ZERO
		if smooth:
			nai = (wa[i] - ca).normalized()
			naj = (wa[j] - ca).normalized()
			nbi = (wb[i] - cb).normalized()
			nbj = (wb[j] - cb).normalized()
		_emit_tri(st, wa[i], wa[j], wb[j], Vector2(0.0, v0), Vector2(0.0, v1), Vector2(across, v1), center, nai, naj, nbj)
		_emit_tri(st, wa[i], wb[j], wb[i], Vector2(0.0, v0), Vector2(across, v1), Vector2(across, v0), center, nai, nbj, nbi)
	if not caps:
		return
	var cs: SurfaceTool = cap_st if cap_st != null else st
	for i in range(n):
		var j: int = (i + 1) % n
		_emit_tri(cs, ca, wa[i], wa[j], _cap_uv(ca, uv_s), _cap_uv(wa[i], uv_s), _cap_uv(wa[j], uv_s), center)
		_emit_tri(cs, cb, wb[j], wb[i], _cap_uv(cb, uv_s), _cap_uv(wb[j], uv_s), _cap_uv(wb[i], uv_s), center)


static func _cap_uv(p: Vector3, uv_s: float) -> Vector2:
	return Vector2(p.x + p.y * 0.5, p.z + p.y * 0.5) * uv_s


static func _prism(st: SurfaceTool, bottom: Array[Vector2], y0: float, top: Array[Vector2], y1: float, xf: Transform3D = Transform3D.IDENTITY) -> void:
	var ra := PackedVector3Array()
	var rb := PackedVector3Array()
	for p in bottom:
		ra.append(Vector3(p.x, y0, p.y))
	for p in top:
		rb.append(Vector3(p.x, y1, p.y))
	_loft(st, ra, rb, xf)


static func _extrude_x(st: SurfaceTool, profile: Array[Vector2], x0: float, x1: float, xf: Transform3D = Transform3D.IDENTITY, cap_st: SurfaceTool = null, uv_s: float = ARMOR_UV) -> void:
	var ra := PackedVector3Array()
	var rb := PackedVector3Array()
	for p in profile:
		ra.append(Vector3(x0, p.y, p.x))
		rb.append(Vector3(x1, p.y, p.x))
	_loft(st, ra, rb, xf, true, false, uv_s, cap_st)


static func _rect_ring(w: float, d: float, chamfer: float) -> Array[Vector2]:
	var hw: float = w * 0.5
	var hd: float = d * 0.5
	if chamfer <= 0.0:
		return [Vector2(-hw, -hd), Vector2(hw, -hd), Vector2(hw, hd), Vector2(-hw, hd)]
	var c: float = minf(chamfer, minf(hw, hd) * 0.9)
	return [
		Vector2(-hw + c, -hd), Vector2(hw - c, -hd), Vector2(hw, -hd + c), Vector2(hw, hd - c),
		Vector2(hw - c, hd), Vector2(-hw + c, hd), Vector2(-hw, hd - c), Vector2(-hw, -hd + c)
	]


## Box with optional chamfered vertical edges and a beveled (inset) top: the core arcade "chunky" shape.
static func _box(st: SurfaceTool, size: Vector3, xf: Transform3D, top_inset: float = 0.0, chamfer: float = 0.0) -> void:
	var bottom: Array[Vector2] = _rect_ring(size.x, size.z, chamfer)
	var top: Array[Vector2] = _rect_ring(maxf(0.01, size.x - top_inset * 2.0), maxf(0.01, size.z - top_inset * 2.0), chamfer)
	_prism(st, bottom, -size.y * 0.5, top, size.y * 0.5, xf)


## Cylinder along local Y (centered), r0 at -Y and r1 at +Y.
static func _cyl(st: SurfaceTool, r0: float, r1: float, h: float, segs: int, xf: Transform3D, smooth: bool = true, caps: bool = true) -> void:
	var ra := PackedVector3Array()
	var rb := PackedVector3Array()
	for i in range(segs):
		var ang: float = TAU * float(i) / float(segs)
		ra.append(Vector3(cos(ang) * r0, -h * 0.5, sin(ang) * r0))
		rb.append(Vector3(cos(ang) * r1, h * 0.5, sin(ang) * r1))
	_loft(st, ra, rb, xf, caps, smooth)


# ----------------------------- SHARED MESHES ------------------------------

static func get_mesh(key: String) -> ArrayMesh:
	if not _mesh_cache.has(key):
		_mesh_cache[key] = _build_mesh(key)
	return _mesh_cache[key]


static func _build_mesh(key: String) -> ArrayMesh:
	var st: SurfaceTool = _new_st()
	var st2: SurfaceTool = null
	match key:
		"hull_body":
			_extrude_x(st, HULL_PROFILE, -0.70, 0.70)
			# Raised rear engine deck
			_box(st, Vector3(1.16, 0.06, 0.40), _xf(Vector3(0.0, 0.33, 0.75)), 0.03, 0.05)
		"hull_trim":
			for sx in [-1.0, 1.0]:
				_extrude_x(st, FENDER_PROFILE, minf(sx * 0.66, sx * 1.27), maxf(sx * 0.66, sx * 1.27))
				_box(st, Vector3(0.10, 0.08, 0.10), _xf(Vector3(sx * 0.40, -0.12, -1.17)))
				_box(st, Vector3(0.10, 0.08, 0.10), _xf(Vector3(sx * 0.40, -0.14, 1.14)))
				_box(st, Vector3(0.34, 0.14, 0.48), _xf(Vector3(sx * 0.95, 0.32, 0.66)), 0.025, 0.04)
			for i in range(3):
				_box(st, Vector3(0.86, 0.03, 0.04), _xf(Vector3(0.0, 0.395, 0.66 + 0.10 * float(i))))
			_cyl(st, 0.13, 0.12, 0.05, 10, _xf(Vector3(-0.30, 0.32, -0.55)))
		"hull_dark":
			_box(st, Vector3(0.86, 0.025, 0.32), _xf(Vector3(0.0, 0.37, 0.76)))
			for sx in [-1.0, 1.0]:
				_cyl(st, 0.055, 0.062, 0.16, 10, _xf(Vector3(sx * 0.42, 0.16, 1.17), Vector3(90.0, 0.0, 0.0)))
				_box(st, Vector3(0.20, 0.13, 0.14), _xf(Vector3(sx * 0.95, 0.32, -1.20)), 0.0, 0.03)
				_box(st, Vector3(0.30, 0.035, 0.17), _xf(Vector3(sx * 0.30, 0.178, -1.0), Vector3(-25.8, 0.0, 0.0)))
		"hull_lens":
			for sx in [-1.0, 1.0]:
				_box(st, Vector3(0.15, 0.085, 0.02), _xf(Vector3(sx * 0.95, 0.32, -1.275)))
		"hull_tail":
			for sx in [-1.0, 1.0]:
				_box(st, Vector3(0.14, 0.06, 0.03), _xf(Vector3(sx * 0.56, 0.225, 1.055), Vector3(-48.0, 0.0, 0.0)))
		"track":
			# Surface 0 = scrolling tread band, surface 1 = side faces.
			st2 = _new_st()
			_extrude_x(st, TRACK_PROFILE, -0.26, 0.26, Transform3D.IDENTITY, st2, TRACK_UV_DENSITY)
		"wheel":
			st2 = _new_st()
			_cyl(st, WHEEL_R, WHEEL_R, 0.10, 14, _xf(Vector3.ZERO, Vector3(0.0, 0.0, 90.0)))
			_cyl(st2, 0.095, 0.095, 0.12, 10, _xf(Vector3.ZERO, Vector3(0.0, 0.0, 90.0)))
			_box(st2, Vector3(0.13, 0.03, 0.17), Transform3D.IDENTITY)
			_box(st2, Vector3(0.13, 0.17, 0.03), Transform3D.IDENTITY)
			_cyl(st2, 0.03, 0.03, 0.15, 8, _xf(Vector3.ZERO, Vector3(0.0, 0.0, 90.0)))
		"wheel_small":
			st2 = _new_st()
			_cyl(st, SMALL_WHEEL_R, SMALL_WHEEL_R, 0.10, 12, _xf(Vector3.ZERO, Vector3(0.0, 0.0, 90.0)))
			for k in range(8):
				var ang: float = TAU * float(k) / 8.0
				_box(st, Vector3(0.09, 0.045, 0.045), _xf(Vector3(0.0, cos(ang) * 0.125, sin(ang) * 0.125), Vector3(rad_to_deg(ang), 0.0, 0.0)))
			_cyl(st2, 0.07, 0.07, 0.12, 8, _xf(Vector3.ZERO, Vector3(0.0, 0.0, 90.0)))
			_box(st2, Vector3(0.13, 0.025, 0.12), Transform3D.IDENTITY)
		"skirts":
			for sx in [-1.0, 1.0]:
				_extrude_x(st, SKIRT_PROFILE, minf(sx * 1.26, sx * 1.32), maxf(sx * 1.26, sx * 1.32))
		"era":
			for sx in [-1.0, 1.0]:
				for wz in ROAD_WHEEL_Z:
					_box(st, Vector3(0.09, 0.20, 0.38), _xf(Vector3(sx * 1.365, 0.10, wz * 1.08)), 0.02, 0.03)
		"heavy_plate":
			_extrude_x(st, HEAVY_PLATE_PROFILE, -0.62, 0.62)
			for sx in [-1.0, 1.0]:
				_box(st, Vector3(0.07, 0.03, 0.07), _xf(Vector3(sx * 0.48, 0.24, -0.86), Vector3(-25.8, 0.0, 0.0)))
		"turret_body":
			_prism(st, TURRET_BOTTOM, -0.20, TURRET_TOP, 0.22)
			_cyl(st, 0.15, 0.14, 0.04, 12, _xf(Vector3(0.24, 0.34, 0.16)))
		"turret_trim":
			_prism(st, BUSTLE_BOTTOM, -0.10, BUSTLE_TOP, 0.15)
			_prism(st, MANTLET_BOTTOM, -0.13, MANTLET_TOP, 0.17)
			_cyl(st, 0.18, 0.17, 0.10, 12, _xf(Vector3(0.24, 0.27, 0.16)))
			_box(st, Vector3(0.18, 0.15, 0.20), _xf(Vector3(-0.28, 0.285, -0.26)), 0.02, 0.02)
			for sx in [-1.0, 1.0]:
				_box(st, Vector3(0.08, 0.12, 0.30), _xf(Vector3(sx * 0.63, 0.04, -0.18), Vector3(0.0, 0.0, sx * 20.0)))
		"turret_ring":
			_cyl(st, 0.64, 0.64, 0.06, 16, _xf(Vector3(0.0, -0.21, 0.0)))
		"turret_dark":
			# Roof machine gun on the commander cupola
			_box(st, Vector3(0.07, 0.07, 0.08), _xf(Vector3(0.24, 0.39, 0.02)))
			_box(st, Vector3(0.09, 0.08, 0.22), _xf(Vector3(0.24, 0.45, -0.02)), 0.01, 0.015)
			_cyl(st, 0.022, 0.018, 0.42, 8, _xf(Vector3(0.24, 0.46, -0.34), Vector3(-90.0, 0.0, 0.0)))
			for sx in [-1.0, 1.0]:
				for k in range(3):
					var tube_dir := Vector3(sx * 0.40, 0.55, -0.73)
					_cyl(st, 0.045, 0.045, 0.16, 8, Transform3D(_basis_y_to(tube_dir), Vector3(sx * 0.69, 0.11, -0.30 + 0.11 * float(k))))
				# Bustle stowage rack rails
				_box(st, Vector3(0.03, 0.08, 0.42), _xf(Vector3(sx * 0.49, 0.10, 0.74)))
			_box(st, Vector3(0.80, 0.08, 0.03), _xf(Vector3(0.0, 0.10, 1.00)))
			_cyl(st, 0.045, 0.04, 0.06, 8, _xf(Vector3(-0.38, 0.18, 0.84)))
		"turret_glass":
			_box(st, Vector3(0.13, 0.08, 0.02), _xf(Vector3(-0.28, 0.295, -0.365)))
		"heavy_cheeks":
			for sx in [-1.0, 1.0]:
				var b := Basis(Vector3.UP, deg_to_rad(-45.0 * sx)) * Basis(Vector3.RIGHT, deg_to_rad(20.0))
				_box(st, Vector3(0.48, 0.30, 0.09), Transform3D(b, Vector3(sx * 0.49, -0.02, -0.58)), 0.02, 0.02)
		"antenna":
			_cyl(st, 0.011, 0.006, 1.15, 6, _xf(Vector3(0.0, 0.575, 0.0)))
			_cyl(st, 0.026, 0.026, 0.05, 6, _xf(Vector3(0.0, 1.17, 0.0)))
		"mast":
			st2 = _new_st()
			_cyl(st, 0.03, 0.025, 0.50, 8, _xf(Vector3(0.0, 0.25, 0.0)))
			_box(st, Vector3(0.24, 0.12, 0.12), _xf(Vector3(0.0, 0.54, 0.0)), 0.015, 0.02)
			_box(st2, Vector3(0.16, 0.07, 0.02), _xf(Vector3(0.0, 0.54, -0.065)))
		"barrel_metal":
			# Gun axis y = 0.02; muzzle tip stays exactly at z = -1.90 (matches _rendered_muzzle).
			_cyl(st, 0.085, 0.068, 0.84, 12, _xf(Vector3(0.0, 0.02, -1.22), Vector3(-90.0, 0.0, 0.0)))
			_cyl(st, 0.10, 0.10, 0.08, 12, _xf(Vector3(0.0, 0.02, -0.92), Vector3(-90.0, 0.0, 0.0)))
			_cyl(st, 0.112, 0.104, 0.24, 12, _xf(Vector3(0.0, 0.02, -1.15), Vector3(-90.0, 0.0, 0.0)))
		"barrel_accent":
			for z in [-1.40, -1.47]:
				_cyl(st, 0.088, 0.088, 0.03, 12, _xf(Vector3(0.0, 0.02, z), Vector3(-90.0, 0.0, 0.0)))
		"brake_std":
			st2 = _new_st()
			_cyl(st, 0.125, 0.125, 0.26, 8, _xf(Vector3(0.0, 0.02, -1.77), Vector3(-90.0, 0.0, 0.0)), false)
			for sx in [-1.0, 1.0]:
				for z in [-1.72, -1.82]:
					_box(st2, Vector3(0.02, 0.085, 0.055), _xf(Vector3(sx * 0.118, 0.02, z)))
			_cyl(st2, 0.048, 0.048, 0.012, 10, _xf(Vector3(0.0, 0.02, -1.902), Vector3(-90.0, 0.0, 0.0)), false)
		"brake_heavy":
			st2 = _new_st()
			_cyl(st, 0.142, 0.135, 0.32, 8, _xf(Vector3(0.0, 0.02, -1.74), Vector3(-90.0, 0.0, 0.0)), false)
			_cyl(st, 0.122, 0.122, 0.05, 8, _xf(Vector3(0.0, 0.02, -1.555), Vector3(-90.0, 0.0, 0.0)), false)
			for sx in [-1.0, 1.0]:
				for z in [-1.66, -1.75, -1.84]:
					_box(st2, Vector3(0.02, 0.11, 0.05), _xf(Vector3(sx * 0.134, 0.02, z)))
			_cyl(st2, 0.06, 0.06, 0.012, 10, _xf(Vector3(0.0, 0.02, -1.902), Vector3(-90.0, 0.0, 0.0)), false)
		"barrel_sniper":
			st2 = _new_st()
			# Long sleek railgun barrel + twin stabilizer rails
			_cyl(st, 0.062, 0.052, 1.56, 10, _xf(Vector3(0.0, 0.02, -1.56), Vector3(-90.0, 0.0, 0.0)))
			_box(st, Vector3(0.16, 0.04, 0.92), _xf(Vector3(0.0, 0.09, -1.32)))
			_box(st, Vector3(0.16, 0.04, 0.92), _xf(Vector3(0.0, -0.05, -1.32)))
			_box(st2, Vector3(0.09, 0.12, 0.24), _xf(Vector3(0.0, 0.02, -2.30)), 0.01, 0.015)
		"barrel_brawler":
			st2 = _new_st()
			# Short wide tri-bore flak shotgun shroud
			_box(st, Vector3(0.42, 0.22, 0.72), _xf(Vector3(0.0, 0.02, -1.12)), 0.02, 0.03)
			for sx in [-0.12, 0.0, 0.12]:
				_cyl(st2, 0.055, 0.055, 0.22, 8, _xf(Vector3(sx, 0.02, -1.54), Vector3(-90.0, 0.0, 0.0)))
		"barrel_artillery":
			st2 = _new_st()
			# Heavy siege howitzer mortar tube with recoil collar & wide muzzle flange
			_box(st, Vector3(0.46, 0.28, 0.42), _xf(Vector3(0.0, 0.06, -0.78)), 0.02, 0.03)
			_cyl(st, 0.14, 0.125, 1.28, 12, _xf(Vector3(0.0, 0.14, -1.42), Vector3(-80.0, 0.0, 0.0)))
			_cyl(st2, 0.185, 0.165, 0.26, 12, _xf(Vector3(0.0, 0.25, -2.06), Vector3(-80.0, 0.0, 0.0)), false)
			_box(st2, Vector3(0.74, 0.24, 0.30), _xf(Vector3(0.0, 0.08, 0.62)), 0.02, 0.025)
		"brake_ricochet":
			st2 = _new_st()
			# Prism accelerator rings around muzzle
			_cyl(st, 0.13, 0.13, 0.10, 6, _xf(Vector3(0.0, 0.02, -1.62), Vector3(-90.0, 0.0, 0.0)), false)
			_cyl(st2, 0.15, 0.15, 0.12, 6, _xf(Vector3(0.0, 0.02, -1.80), Vector3(-90.0, 0.0, 0.0)), false)
		"mine_rack":
			st2 = _new_st()
			# Rear hull mine rack + 2 warning mine discs
			_box(st, Vector3(0.92, 0.08, 0.34), _xf(Vector3(0.0, 0.42, 0.86)), 0.015, 0.02)
			for sx in [-0.26, 0.26]:
				_cyl(st2, 0.16, 0.15, 0.08, 8, _xf(Vector3(sx, 0.50, 0.86)))
		"med_beacon":
			st2 = _new_st()
			# Turret-mounted repair beacon dish + glowing green cross core
			_cyl(st, 0.04, 0.035, 0.32, 8, _xf(Vector3(0.0, 0.16, 0.0)))
			_cyl(st, 0.22, 0.14, 0.10, 10, _xf(Vector3(0.0, 0.34, 0.0)))
			_box(st2, Vector3(0.24, 0.08, 0.08), _xf(Vector3(0.0, 0.42, 0.0)))
			_box(st2, Vector3(0.08, 0.08, 0.24), _xf(Vector3(0.0, 0.42, 0.0)))
		_:
			push_error("TankVisuals: unknown mesh key %s" % key)
			_box(st, Vector3(0.1, 0.1, 0.1), Transform3D.IDENTITY)
	var mesh: ArrayMesh = st.commit()
	if st2 != null:
		st2.commit(mesh)
	return mesh


static func _get_beam_mesh() -> CylinderMesh:
	if _beam_mesh == null:
		_beam_mesh = CylinderMesh.new()
		_beam_mesh.top_radius = 0.12
		_beam_mesh.bottom_radius = 1.65
		_beam_mesh.height = 9.5
		_beam_mesh.radial_segments = 8
	return _beam_mesh


static func _inst(parent: Node3D, key: String, mats: Array, shadow: bool = true, pos: Vector3 = Vector3.ZERO, cloak_entries: Array = []) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = get_mesh(key)
	if mats.size() == 1:
		mi.material_override = mats[0]
	else:
		for i in range(mats.size()):
			mi.set_surface_override_material(i, mats[i])
	if not shadow:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.position = pos
	parent.add_child(mi)
	cloak_entries.append([mi, mi.material_override, mi.cast_shadow])
	return mi


# ----------------------------- MODEL ASSEMBLY ------------------------------

## Builds the tank under `root` in the default MEDIUM configuration.
## Node contract: root -> Hull (rocks, class-scaled), root -> TurretMount (rocks) -> Turret (yaw, class-scaled) -> Barrel (recoil z).
static func build_model(root: Node3D, c: Color) -> Dictionary:
	var body_mat: StandardMaterial3D = StylizedMaterials.tank_armor_material(c)
	var trim_mat: StandardMaterial3D = StylizedMaterials.tank_armor_material(c.darkened(0.32))
	var gun_mat: StandardMaterial3D = StylizedMaterials.tank_gunmetal_slot_material()
	var track_l: StandardMaterial3D = StylizedMaterials.tank_track_material()
	var track_r: StandardMaterial3D = StylizedMaterials.tank_track_material()
	var gun: StandardMaterial3D = StylizedMaterials.tank_gunmetal_material()
	var rubber: StandardMaterial3D = StylizedMaterials.tank_rubber_material()
	var glass: StandardMaterial3D = StylizedMaterials.tank_glass_material()
	var lens: StandardMaterial3D = StylizedMaterials.tank_light_material(Color("fff3c4"), "mat_tank_lens")
	var tail: StandardMaterial3D = StylizedMaterials.tank_light_material(Color("ff3b30"), "mat_tank_tail")
	var cloak_entries: Array = []

	var hull := Node3D.new()
	hull.name = "Hull"
	root.add_child(hull)
	_inst(hull, "hull_body", [body_mat], true, Vector3.ZERO, cloak_entries)
	_inst(hull, "hull_trim", [trim_mat], true, Vector3.ZERO, cloak_entries)
	_inst(hull, "hull_dark", [gun], true, Vector3.ZERO, cloak_entries)
	_inst(hull, "hull_lens", [lens], false, Vector3.ZERO, cloak_entries)
	_inst(hull, "hull_tail", [tail], false, Vector3.ZERO, cloak_entries)
	_inst(hull, "track", [track_l, rubber], true, Vector3(-TRACK_X, 0.0, 0.0), cloak_entries)
	_inst(hull, "track", [track_r, rubber], true, Vector3(TRACK_X, 0.0, 0.0), cloak_entries)
	var wheels_l: Array = []
	var wheels_r: Array = []
	for sx in [-1.0, 1.0]:
		var list: Array = wheels_l if sx < 0.0 else wheels_r
		for wz in ROAD_WHEEL_Z:
			list.append([_inst(hull, "wheel", [rubber, gun], false, Vector3(sx * WHEEL_X, -0.20, wz), cloak_entries), 1.0])
		list.append([_inst(hull, "wheel_small", [rubber, gun], false, Vector3(sx * WHEEL_X, -0.10, -1.16), cloak_entries), WHEEL_R / SMALL_WHEEL_R])
		list.append([_inst(hull, "wheel_small", [rubber, gun], false, Vector3(sx * WHEEL_X, -0.10, 1.14), cloak_entries), WHEEL_R / SMALL_WHEEL_R])
	var skirts: MeshInstance3D = _inst(hull, "skirts", [trim_mat], true, Vector3.ZERO, cloak_entries)
	var era: MeshInstance3D = _inst(hull, "era", [body_mat], true, Vector3.ZERO, cloak_entries)
	era.visible = false
	var heavy_plate: MeshInstance3D = _inst(hull, "heavy_plate", [trim_mat], true, Vector3.ZERO, cloak_entries)
	heavy_plate.visible = false
	var mine_mat: StandardMaterial3D = StylizedMaterials.tank_light_material(Color("ff6b35"), "mat_mine_accent")
	var mine_rack: MeshInstance3D = _inst(hull, "mine_rack", [gun, mine_mat], true, Vector3.ZERO, cloak_entries)
	mine_rack.visible = false

	# Headlight beams + spot (visible at Sunset/Night via apply_time_of_day)
	var hl_beams := Node3D.new()
	hl_beams.name = "HeadlightBeams"
	hl_beams.visible = false
	hull.add_child(hl_beams)
	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(1.0, 0.95, 0.72, 0.14)
	beam_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	beam_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	beam_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	beam_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	for bx in [-0.95, 0.95]:
		var bm := MeshInstance3D.new()
		bm.mesh = _get_beam_mesh()
		bm.material_override = beam_mat
		bm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		bm.position = Vector3(bx, 0.26, -6.0)
		bm.rotation_degrees = Vector3(88.0, 0.0, 0.0)
		hl_beams.add_child(bm)
	var hl_spot := SpotLight3D.new()
	hl_spot.name = "HeadlightSpot"
	hl_spot.position = Vector3(0.0, 0.55, -1.30)
	hl_spot.light_color = Color("fff0c4")
	hl_spot.light_energy = 3.2
	hl_spot.spot_range = 28.0
	hl_spot.spot_angle = 38.0
	hl_spot.shadow_enabled = false
	hl_spot.visible = false
	hull.add_child(hl_spot)

	var mount := Node3D.new()
	mount.name = "TurretMount"
	root.add_child(mount)
	var turret := Node3D.new()
	turret.name = "Turret"
	turret.position.y = 0.50
	mount.add_child(turret)
	_inst(turret, "turret_body", [body_mat], true, Vector3.ZERO, cloak_entries)
	_inst(turret, "turret_trim", [trim_mat], true, Vector3.ZERO, cloak_entries)
	_inst(turret, "turret_ring", [gun_mat], true, Vector3.ZERO, cloak_entries)
	_inst(turret, "turret_dark", [gun], true, Vector3.ZERO, cloak_entries)
	_inst(turret, "turret_glass", [glass], false, Vector3.ZERO, cloak_entries)
	var cheeks: MeshInstance3D = _inst(turret, "heavy_cheeks", [trim_mat], true, Vector3.ZERO, cloak_entries)
	cheeks.visible = false
	var antenna := Node3D.new()
	antenna.name = "Antenna"
	antenna.position = Vector3(-0.38, 0.21, 0.84)
	turret.add_child(antenna)
	_inst(antenna, "antenna", [gun], false, Vector3.ZERO, cloak_entries)
	var mast: MeshInstance3D = _inst(turret, "mast", [gun, glass], false, Vector3(0.40, 0.15, 0.80), cloak_entries)
	mast.visible = false
	var med_mat: StandardMaterial3D = StylizedMaterials.tank_light_material(Color("4ade80"), "mat_med_beacon")
	var med_beacon: MeshInstance3D = _inst(turret, "med_beacon", [gun, med_mat], false, Vector3(-0.28, 0.24, 0.54), cloak_entries)
	med_beacon.visible = false

	var barrel := Node3D.new()
	barrel.name = "Barrel"
	turret.add_child(barrel)
	var barrel_std: MeshInstance3D = _inst(barrel, "barrel_metal", [gun_mat], true, Vector3.ZERO, cloak_entries)
	var barrel_acc: MeshInstance3D = _inst(barrel, "barrel_accent", [body_mat], false, Vector3.ZERO, cloak_entries)
	var brake_std: MeshInstance3D = _inst(barrel, "brake_std", [gun_mat, rubber], true, Vector3.ZERO, cloak_entries)
	var brake_heavy: MeshInstance3D = _inst(barrel, "brake_heavy", [gun_mat, rubber], true, Vector3.ZERO, cloak_entries)
	brake_heavy.visible = false
	var ric_mat: StandardMaterial3D = StylizedMaterials.tank_light_material(Color("38f2b6"), "mat_ricochet_ring")
	var brake_ricochet: MeshInstance3D = _inst(barrel, "brake_ricochet", [gun_mat, ric_mat], true, Vector3.ZERO, cloak_entries)
	brake_ricochet.visible = false
	var barrel_sniper: MeshInstance3D = _inst(barrel, "barrel_sniper", [gun_mat, body_mat], true, Vector3.ZERO, cloak_entries)
	barrel_sniper.visible = false
	var barrel_brawler: MeshInstance3D = _inst(barrel, "barrel_brawler", [gun_mat, rubber], true, Vector3.ZERO, cloak_entries)
	barrel_brawler.visible = false
	var barrel_artillery: MeshInstance3D = _inst(barrel, "barrel_artillery", [gun_mat, rubber], true, Vector3.ZERO, cloak_entries)
	barrel_artillery.visible = false

	return {
		"hull": hull, "mount": mount, "turret": turret, "barrel": barrel,
		"body_mat": body_mat, "trim_mat": trim_mat, "gun_mat": gun_mat,
		"trim_base_emission": Color(0.0, 0.0, 0.0),
		"cloak_entries": cloak_entries, "is_cloaked": false,
		"track_mat_l": track_l, "track_mat_r": track_r,
		"wheels_l": wheels_l, "wheels_r": wheels_r, "antenna": antenna,
		"class_parts": {
			"skirts": skirts, "era": era, "heavy_plate": heavy_plate, "cheeks": cheeks,
			"mast": mast, "brake_std": brake_std, "brake_heavy": brake_heavy,
			"barrel_std": barrel_std, "barrel_acc": barrel_acc,
			"barrel_sniper": barrel_sniper, "barrel_brawler": barrel_brawler,
			"barrel_artillery": barrel_artillery, "brake_ricochet": brake_ricochet,
			"mine_rack": mine_rack, "med_beacon": med_beacon
		},
		"hl_beams": hl_beams, "hl_beam_mat": beam_mat, "hl_spot": hl_spot
	}


static func apply_class(visual: Dictionary, class_idx: int) -> void:
	var parts: Dictionary = visual.get("class_parts", {})
	if parts.is_empty():
		return
	var c: int = TankClasses.clamp_class(class_idx)
	var is_scout: bool = c == TankClasses.CLASS_SCOUT
	var is_heavy: bool = c == TankClasses.CLASS_HEAVY
	var is_sniper: bool = c == TankClasses.CLASS_SNIPER
	var is_brawler: bool = c == TankClasses.CLASS_BRAWLER
	var is_ricochet: bool = c == TankClasses.CLASS_RICOCHET
	var is_artillery: bool = c == TankClasses.CLASS_ARTILLERY
	var is_sapper: bool = c == TankClasses.CLASS_SAPPER
	var is_engineer: bool = c == TankClasses.CLASS_ENGINEER
	var custom_barrel: bool = is_sniper or is_brawler or is_artillery
	parts["skirts"].visible = not (is_scout or is_sniper or is_ricochet)
	parts["era"].visible = is_heavy
	parts["heavy_plate"].visible = is_heavy or is_brawler
	parts["cheeks"].visible = is_heavy or is_artillery
	parts["mast"].visible = is_scout or is_sniper
	parts["mine_rack"].visible = is_sapper
	parts["med_beacon"].visible = is_engineer
	parts["barrel_std"].visible = not custom_barrel
	parts["barrel_acc"].visible = not custom_barrel
	parts["brake_std"].visible = (not custom_barrel) and (not is_heavy) and (not is_ricochet)
	parts["brake_heavy"].visible = is_heavy
	parts["brake_ricochet"].visible = is_ricochet
	parts["barrel_sniper"].visible = is_sniper
	parts["barrel_brawler"].visible = is_brawler
	parts["barrel_artillery"].visible = is_artillery
	var ant: Node3D = visual.get("antenna")
	if ant != null:
		var ay: float = 1.3 if (is_scout or is_ricochet) else (0.85 if is_heavy else 1.0)
		ant.scale = Vector3(1.0, ay, 1.0)


## Toggles Sniper CLOAK semi-transparent ghost visual (self & teammates only; enemies hide root).
## Dirty-checked and uses a single cached ghost material so GRAPHICS: LOW stays allocation-free.
static func set_cloak(visual: Dictionary, cloaked: bool) -> void:
	if bool(visual.get("is_cloaked", false)) == cloaked:
		return
	visual["is_cloaked"] = cloaked
	var entries: Array = visual.get("cloak_entries", [])
	var ghost_mat: StandardMaterial3D = StylizedMaterials.tank_cloak_ghost_material() if cloaked else null
	for entry in entries:
		if not (entry is Array) or entry.size() < 3:
			continue
		var mi: MeshInstance3D = entry[0]
		if not is_instance_valid(mi):
			continue
		if cloaked:
			mi.material_override = ghost_mat
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			mi.material_override = entry[1]
			mi.cast_shadow = int(entry[2])


# ----------------------------- ANIMATION ------------------------------

static func reset_anim(visual: Dictionary) -> void:
	set_cloak(visual, false)
	for k in ["anim_prev_pos", "anim_prev_yaw", "anim_speed", "anim_yaw_rate", "anim_accel", "rk_pitch", "rk_pitch_v", "rk_roll", "rk_roll_v", "ant_x", "ant_v", "flash_t", "last_hp"]:
		visual.erase(k)
	var body_mat: StandardMaterial3D = visual.get("body_mat")
	var trim_mat: StandardMaterial3D = visual.get("trim_mat")
	if body_mat != null:
		body_mat.emission = Color(0.0, 0.0, 0.0)
	if trim_mat != null:
		trim_mat.emission = visual.get("trim_base_emission", Color(0.0, 0.0, 0.0)) as Color
	var hull: Node3D = visual.get("hull")
	if hull != null:
		hull.rotation = Vector3.ZERO
	var mount: Node3D = visual.get("mount")
	if mount != null:
		mount.rotation = Vector3.ZERO


## Fire recoil: rock hull + turret mount away from the barrel direction and whip the antenna.
static func kick_recoil(visual: Dictionary, powered: bool) -> void:
	var turret: Node3D = visual.get("turret")
	if turret == null:
		return
	var a: float = turret.rotation.y
	var amp: float = 1.15 if powered else 0.9
	visual["rk_pitch_v"] = float(visual.get("rk_pitch_v", 0.0)) + cos(a) * amp
	visual["rk_roll_v"] = float(visual.get("rk_roll_v", 0.0)) - sin(a) * amp * 0.7
	visual["ant_v"] = float(visual.get("ant_v", 0.0)) + cos(a) * 3.0


static func animate(visual: Dictionary, delta: float, hull_yaw: float, alive: bool, hp: int) -> void:
	if delta <= 0.0:
		return
	var root: Node3D = visual.get("root")
	if root == null:
		return
	var pos: Vector3 = root.position
	var prev: Vector3 = visual.get("anim_prev_pos", pos)
	var prev_yaw: float = float(visual.get("anim_prev_yaw", hull_yaw))
	visual["anim_prev_pos"] = pos
	visual["anim_prev_yaw"] = hull_yaw
	var moved: Vector3 = pos - prev
	if moved.length_squared() > 4.0:
		moved = Vector3.ZERO  # teleport / respawn
	var fwd := Vector3(-sin(hull_yaw), 0.0, -cos(hull_yaw))
	var raw_speed: float = Vector3(moved.x, 0.0, moved.z).dot(fwd) / delta
	var raw_yaw_rate: float = angle_difference(prev_yaw, hull_yaw) / delta
	if not alive:
		raw_speed = 0.0
		raw_yaw_rate = 0.0
	var old_speed: float = float(visual.get("anim_speed", 0.0))
	var speed: float = lerpf(old_speed, clampf(raw_speed, -20.0, 20.0), 1.0 - exp(-12.0 * delta))
	var yaw_rate: float = lerpf(float(visual.get("anim_yaw_rate", 0.0)), clampf(raw_yaw_rate, -8.0, 8.0), 1.0 - exp(-12.0 * delta))
	var accel: float = lerpf(float(visual.get("anim_accel", 0.0)), (speed - old_speed) / delta, 1.0 - exp(-6.0 * delta))
	visual["anim_speed"] = speed
	visual["anim_yaw_rate"] = yaw_rate
	visual["anim_accel"] = accel

	# Tracks + wheels: left/right speeds differ while turning (counter-rotate on pivot turns).
	var spd_l: float = speed - yaw_rate * TRACK_X
	var spd_r: float = speed + yaw_rate * TRACK_X
	var tl: StandardMaterial3D = visual.get("track_mat_l")
	var tr: StandardMaterial3D = visual.get("track_mat_r")
	if tl != null:
		tl.uv1_offset.y = fposmod(tl.uv1_offset.y - spd_l * delta * TRACK_UV_DENSITY, 1.0)
	if tr != null:
		tr.uv1_offset.y = fposmod(tr.uv1_offset.y - spd_r * delta * TRACK_UV_DENSITY, 1.0)
	var rot_l: float = wrapf(float(visual.get("wheel_rot_l", 0.0)) - spd_l * delta / WHEEL_R, -PI, PI)
	var rot_r: float = wrapf(float(visual.get("wheel_rot_r", 0.0)) - spd_r * delta / WHEEL_R, -PI, PI)
	visual["wheel_rot_l"] = rot_l
	visual["wheel_rot_r"] = rot_r
	for w in visual.get("wheels_l", []):
		w[0].rotation.x = rot_l * float(w[1])
	for w in visual.get("wheels_r", []):
		w[0].rotation.x = rot_r * float(w[1])

	# Spring suspension: squat on acceleration, dive on braking, lean out of turns, plus fire recoil impulses.
	var dt: float = minf(delta, 1.0 / 30.0)
	var target_pitch: float = clampf(accel * 0.0045, -0.035, 0.035) if alive else 0.0
	var target_roll: float = clampf(-speed * yaw_rate * 0.0035, -0.03, 0.03) if alive else 0.0
	var pitch: float = float(visual.get("rk_pitch", 0.0))
	var pitch_v: float = float(visual.get("rk_pitch_v", 0.0))
	var roll: float = float(visual.get("rk_roll", 0.0))
	var roll_v: float = float(visual.get("rk_roll_v", 0.0))
	pitch_v += (-SPRING_K * (pitch - target_pitch) - SPRING_C * pitch_v) * dt
	pitch = clampf(pitch + pitch_v * dt, -0.12, 0.12)
	roll_v += (-SPRING_K * (roll - target_roll) - SPRING_C * roll_v) * dt
	roll = clampf(roll + roll_v * dt, -0.12, 0.12)
	visual["rk_pitch"] = pitch
	visual["rk_pitch_v"] = pitch_v
	visual["rk_roll"] = roll
	visual["rk_roll_v"] = roll_v
	var rock := Vector3(pitch, 0.0, roll)
	var hull: Node3D = visual.get("hull")
	if hull != null:
		hull.rotation = rock
	var mount: Node3D = visual.get("mount")
	if mount != null:
		mount.rotation = rock

	# Whip antenna: lags behind acceleration and recoil.
	var ant: Node3D = visual.get("antenna")
	if ant != null:
		var ax: float = float(visual.get("ant_x", 0.0))
		var av: float = float(visual.get("ant_v", 0.0))
		av += (-90.0 * ax - 4.5 * av + accel * 0.06) * dt
		ax = clampf(ax + av * dt, -0.45, 0.45)
		visual["ant_x"] = ax
		visual["ant_v"] = av
		ant.rotation.x = ax

	# Hit flash: brief warm emission on armor when HP drops (visibility is never toggled).
	var last_hp: int = int(visual.get("last_hp", hp))
	visual["last_hp"] = hp
	var flash_t: float = float(visual.get("flash_t", 0.0))
	if alive and last_hp > 0 and hp < last_hp:
		flash_t = FLASH_TIME
	if flash_t > 0.0 or visual.has("flash_t"):
		flash_t = maxf(0.0, flash_t - delta)
		var k: float = flash_t / FLASH_TIME
		var em := Color(1.0, 0.55, 0.25) * (k * k * 1.6)
		var body_mat: StandardMaterial3D = visual.get("body_mat")
		var trim_mat: StandardMaterial3D = visual.get("trim_mat")
		if body_mat != null:
			body_mat.emission = em
		if trim_mat != null:
			var base_trim_em: Color = visual.get("trim_base_emission", Color(0.0, 0.0, 0.0)) as Color
			trim_mat.emission = base_trim_em + em * 0.7
		if flash_t <= 0.0:
			visual.erase("flash_t")
		else:
			visual["flash_t"] = flash_t
