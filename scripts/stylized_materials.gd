extends RefCounted
## Cached procedural textures and stylized StandardMaterial3D presets for Labudovo Brdo.

static var _tex_cache: Dictionary = {}


static func _hash2(x: int, y: int, seed_val: int) -> float:
	var n: int = (x * 374761393 + y * 668265263 + seed_val * 1442695041) & 0x7fffffff
	n = (n ^ (n >> 13)) * 1274126177 & 0x7fffffff
	return float(n & 0xffff) / 65535.0


static func _make_tex(key: String, img: Image) -> ImageTexture:
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	_tex_cache[key] = tex
	return tex


static func _std_mat(tex: Texture2D, tint: Color = Color.WHITE, roughness_val: float = 0.86, metallic_val: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.albedo_color = tint
	mat.roughness = roughness_val
	mat.metallic = metallic_val
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	return mat


static func _grass_tex() -> ImageTexture:
	if _tex_cache.has("grass"):
		return _tex_cache["grass"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var base := Color("3f6e3c")
	var light := Color("4d7e46")
	var dark := Color("335e31")
	for y in range(s):
		for x in range(s):
			var u: float = float(x) / float(s) * TAU
			var v: float = float(y) / float(s) * TAU
			var patch: float = 0.5 + 0.25 * sin(u * 2.0 + cos(v * 3.0)) + 0.25 * cos(v * 2.0 - sin(u))
			var grain: float = (_hash2(x, y, 7) - 0.5) * 0.06
			var c: Color = base.lerp(light, clampf((patch - 0.5) * 1.4, 0.0, 1.0)) if patch > 0.5 else base.lerp(dark, clampf((0.5 - patch) * 1.4, 0.0, 1.0))
			c = Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0), 1.0)
			img.set_pixel(x, y, c)
	return _make_tex("grass", img)


static func grass_material() -> StandardMaterial3D:
	return _std_mat(_grass_tex(), Color.WHITE, 0.92)


static func _paver_tex() -> ImageTexture:
	if _tex_cache.has("paver"):
		return _tex_cache["paver"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var tile_px: int = 16  # 8x8 tile grid
	for y in range(s):
		var ty: int = int(y / tile_px)
		var ly: int = y % tile_px
		for x in range(s):
			var tx: int = int(x / tile_px)
			var lx: int = x % tile_px
			var is_mortar: bool = lx == 0 or ly == 0 or lx == tile_px - 1 or ly == tile_px - 1
			var tile_tone: float = 0.78 + _hash2(tx, ty, 19) * 0.16
			var micro: float = (_hash2(x, y, 23) - 0.5) * 0.035
			var val: float = (0.54 if is_mortar else tile_tone) + micro
			val = clampf(val, 0.0, 1.0)
			img.set_pixel(x, y, Color(val, val * 0.99, val * 0.96, 1.0))
	return _make_tex("paver", img)


static func paver_material(is_upper: bool) -> StandardMaterial3D:
	var tint: Color = Color("938b7d") if is_upper else Color("7d8682")
	return _std_mat(_paver_tex(), tint, 0.90)


static func _retaining_wall_tex() -> ImageTexture:
	if _tex_cache.has("retaining"):
		return _tex_cache["retaining"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var top_col := Color("7a8288")
	var bot_col := Color("545c62")
	for y in range(s):
		var v_norm: float = float(y) / float(s)
		var horiz_seam: bool = (y % 32) < 2
		for x in range(s):
			var panel_row: int = int(y / 32)
			var vert_seam: bool = ((x + (panel_row % 2) * 16) % 32) < 1
			var c: Color = top_col.lerp(bot_col, v_norm * 0.95)
			if horiz_seam or vert_seam:
				c = c.darkened(0.24)
			var grain: float = (_hash2(x, y, 41) - 0.5) * 0.04
			img.set_pixel(x, y, Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0), 1.0))
	return _make_tex("retaining", img)


static func retaining_wall_material() -> StandardMaterial3D:
	return _std_mat(_retaining_wall_tex(), Color.WHITE, 0.88)


static func _asphalt_tex() -> ImageTexture:
	if _tex_cache.has("asphalt"):
		return _tex_cache["asphalt"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var road_col := Color("343b42")
	var curb_col := Color("aeb6bc")
	var stripe_col := Color("ebe9df")
	for y in range(s):
		var v: float = float(y) / float(s)
		var dash_on: bool = (int(v * 2.0) % 2 == 0) and fposmod(v * 2.0, 1.0) < 0.55
		for x in range(s):
			var u: float = float(x) / float(s)
			var c: Color = road_col
			if u < 0.08 or u > 0.92:
				c = curb_col
			elif dash_on and u >= 0.475 and u <= 0.525:
				c = stripe_col
			else:
				var grain: float = (_hash2(x, y, 59) - 0.5) * 0.055
				c = Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0), 1.0)
			img.set_pixel(x, y, c)
	return _make_tex("asphalt", img)


static func asphalt_material() -> StandardMaterial3D:
	return _std_mat(_asphalt_tex(), Color.WHITE, 0.88)


static func _footpath_tex() -> ImageTexture:
	if _tex_cache.has("footpath"):
		return _tex_cache["footpath"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var base := Color("9aa3a6")
	for y in range(s):
		var joint: bool = (y % 32) < 2
		for x in range(s):
			var edge_border: bool = x < 4 or x >= s - 4
			var c: Color = base.darkened(0.16) if (joint or edge_border) else base
			var grain: float = (_hash2(x, y, 71) - 0.5) * 0.04
			img.set_pixel(x, y, Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0), 1.0))
	return _make_tex("footpath", img)


static func footpath_material() -> StandardMaterial3D:
	return _std_mat(_footpath_tex(), Color.WHITE, 0.88)


static func _ramp_tex() -> ImageTexture:
	if _tex_cache.has("ramp"):
		return _tex_cache["ramp"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var base := Color("9aa29b")
	var border := Color("717a78")
	var stripe := Color("e5b83b")
	for y in range(s):
		var v: float = float(y) / float(s)
		var rib: float = -0.045 if (y % 8) < 2 else 0.0
		for x in range(s):
			var u: float = float(x) / float(s)
			var dx_mid: float = absf(u - 0.5)
			var chev: float = fposmod(v * 3.0 - dx_mid * 1.8 + 4.0, 1.0)
			var c: Color = base
			if u < 0.08 or u > 0.92:
				c = border
			elif dx_mid < 0.24 and chev < 0.26:
				c = stripe
			c = Color(clampf(c.r + rib, 0.0, 1.0), clampf(c.g + rib, 0.0, 1.0), clampf(c.b + rib, 0.0, 1.0), 1.0)
			img.set_pixel(x, y, c)
	return _make_tex("ramp", img)


static func ramp_material() -> StandardMaterial3D:
	return _std_mat(_ramp_tex(), Color.WHITE, 0.84)


static func _facade_tex(is_school: bool) -> ImageTexture:
	var key: String = "facade_school" if is_school else "facade_res"
	if _tex_cache.has(key):
		return _tex_cache[key]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var plaster := Color(0.92, 0.91, 0.89, 1.0)
	var floor_band := Color(0.78, 0.78, 0.77, 1.0)
	var pilaster := Color(0.84, 0.84, 0.82, 1.0)
	var plinth := Color(0.48, 0.51, 0.54, 1.0)
	var door_dark := Color(0.22, 0.25, 0.28, 1.0)
	var frame := Color(0.28, 0.32, 0.37, 1.0)
	var glass_dark := Color(0.16, 0.25, 0.34, 1.0)
	var glass_sky := Color(0.42, 0.64, 0.78, 1.0)
	var glass_warm := Color(0.68, 0.64, 0.54, 1.0)
	var floors: int = 3 if is_school else 4
	var floor_h: int = int(s / floors)
	var cols: int = 4
	var col_w: int = int(s / cols)
	for y in range(s):
		var is_plinth: bool = y >= s - 16
		var fy: int = y % floor_h
		var floor_idx: int = int(y / floor_h)
		for x in range(s):
			var cx: int = x % col_w
			var col_idx: int = int(x / col_w)
			var c: Color = plaster
			if is_plinth:
				# Ground-floor lobby stone base + recessed entrance doorway in column 1
				if not is_school and col_idx == 1 and cx >= 8 and cx < col_w - 8 and y >= s - 13:
					c = door_dark if (cx >= 10 and cx < col_w - 10) else frame
				elif (y == s - 16 or y == s - 15):
					c = plinth.darkened(0.16)
				else:
					c = plinth
			elif fy < 4:
				c = floor_band
			elif is_school:
				if cx >= 3 and cx < col_w - 3 and fy >= 9 and fy < floor_h - 7:
					if cx < 5 or cx >= col_w - 5 or fy < 11 or fy >= floor_h - 9:
						c = frame
					else:
						var diag: float = float(cx + fy) * 0.06
						c = glass_sky if sin(diag * 3.0) > 0.35 else glass_dark
				elif cx < 2 or cx >= col_w - 2:
					c = floor_band
			else:
				var in_win_x: bool = cx >= 6 and cx < col_w - 6
				var in_win_y: bool = fy >= 7 and fy < floor_h - 7
				var is_balcony_col: bool = ((col_idx + floor_idx) % 2 == 1)
				if cx < 2 or cx >= col_w - 2:
					c = pilaster
				elif in_win_x and in_win_y:
					if cx < 8 or cx >= col_w - 8 or fy < 9 or fy >= floor_h - 9:
						c = frame
					else:
						var win_seed: float = _hash2(col_idx, floor_idx, 17)
						var gl: float = float((cx - 8) - (fy - 9))
						if win_seed > 0.78:
							c = glass_warm if fy > floor_h / 2 else glass_dark
						else:
							c = glass_sky if gl > 2.0 and gl < 7.0 else glass_dark
				elif is_balcony_col and cx >= 4 and cx < col_w - 4 and fy >= floor_h - 7 and fy < floor_h - 2:
					c = floor_band.darkened(0.20 if fy == floor_h - 7 else 0.10)
			var grain: float = (_hash2(x, y, 89) - 0.5) * 0.025
			img.set_pixel(x, y, Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0), 1.0))
	return _make_tex(key, img)


static func building_wall_material(group_color: Color, is_school: bool) -> StandardMaterial3D:
	return _std_mat(_facade_tex(is_school), group_color, 0.82)


static func _roof_tex() -> ImageTexture:
	if _tex_cache.has("roof"):
		return _tex_cache["roof"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	for y in range(s):
		var cross_seam: bool = (y % 32) < 1
		for x in range(s):
			var seam: bool = (x % 8) < 1
			var shade: float = 0.80 if (seam or cross_seam) else (0.97 if (x % 8) < 4 else 0.92)
			var grain: float = (_hash2(x, y, 103) - 0.5) * 0.025
			var v: float = clampf(shade + grain, 0.0, 1.0)
			img.set_pixel(x, y, Color(v, v, v, 1.0))
	return _make_tex("roof", img)


static func building_roof_material(roof_color: Color) -> StandardMaterial3D:
	return _std_mat(_roof_tex(), roof_color, 0.78)


static func _soccer_tex() -> ImageTexture:
	if _tex_cache.has("soccer"):
		return _tex_cache["soccer"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var a := Color("348448")
	var b := Color("3e9353")
	for y in range(s):
		var band: bool = ((y / 16) % 2) == 0
		for x in range(s):
			var c: Color = a if band else b
			var grain: float = (_hash2(x, y, 127) - 0.5) * 0.035
			img.set_pixel(x, y, Color(clampf(c.r + grain, 0.0, 1.0), clampf(c.g + grain, 0.0, 1.0), clampf(c.b + grain, 0.0, 1.0), 1.0))
	return _make_tex("soccer", img)


static func soccer_material() -> StandardMaterial3D:
	return _std_mat(_soccer_tex(), Color.WHITE, 0.88)


static func _tennis_tex() -> ImageTexture:
	if _tex_cache.has("tennis"):
		return _tex_cache["tennis"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	var clay := Color("c9673f")
	for y in range(s):
		for x in range(s):
			var grain: float = (_hash2(x, y, 149) - 0.5) * 0.055
			img.set_pixel(x, y, Color(clampf(clay.r + grain, 0.0, 1.0), clampf(clay.g + grain, 0.0, 1.0), clampf(clay.b + grain, 0.0, 1.0), 1.0))
	return _make_tex("tennis", img)


static func tennis_material() -> StandardMaterial3D:
	return _std_mat(_tennis_tex(), Color.WHITE, 0.90)


# ----------------------------- TANK MATERIALS ------------------------------

static func _tank_armor_tex() -> ImageTexture:
	if _tex_cache.has("tank_armor"):
		return _tex_cache["tank_armor"]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	for y in range(s):
		var row: int = int(y / 32)
		var ly: int = y % 32
		for x in range(s):
			var shift: int = 16 if row % 2 == 1 else 0
			var lx: int = (x + shift) % 64
			var val: float = 0.84 + (_hash2(int((x + shift) / 64), row, 211) - 0.5) * 0.05
			# Panel seams (dark groove + bright bevel on the lower/right side)
			if ly == 0 or lx == 0:
				val = 0.52
			elif ly == 1 or lx == 1:
				val = 0.98
			elif ly == 31 or lx == 63:
				val -= 0.08
			# Rivets along the panel border
			var rx: int = lx % 8
			if (ly == 4 and rx == 4) or (lx == 4 and ly % 8 == 4):
				val = 1.0
			elif (ly == 5 and rx == 4) or (lx == 4 and ly % 8 == 5):
				val = 0.66
			val += (_hash2(x, y, 223) - 0.5) * 0.035
			val = clampf(val, 0.0, 1.0)
			img.set_pixel(x, y, Color(val, val, val, 1.0))
	return _make_tex("tank_armor", img)


static func tank_armor_material(tint: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tank_armor_tex()
	mat.albedo_color = tint
	mat.metallic = 0.10
	mat.metallic_specular = 0.45
	mat.roughness = 0.46
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	# Emission is always enabled (black) so the hit flash never compiles a new shader mid-match.
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.0, 0.0)
	mat.emission_energy_multiplier = 1.0
	return mat


static func tank_skin_tex(skin_idx: int) -> ImageTexture:
	var s_idx: int = clampi(skin_idx, 0, 5)
	if s_idx == 0 or s_idx == 4:
		return _tank_armor_tex()
	var key: String = "tank_skin_%d" % s_idx
	if _tex_cache.has(key):
		return _tex_cache[key]
	var s: int = 128
	var img := Image.create_empty(s, s, false, Image.FORMAT_RGBA8)
	for y in range(s):
		var row: int = int(y / 32)
		var ly: int = y % 32
		for x in range(s):
			var shift: int = 16 if row % 2 == 1 else 0
			var lx: int = (x + shift) % 64
			var val: float = 0.86
			if ly == 0 or lx == 0:
				val = 0.34 if s_idx != 5 else 0.28
			elif ly == 1 or lx == 1:
				val = 1.0
			elif s_idx == 1:
				# Urban Camo: high-contrast angular splinter patches (keeps base hue dominant).
				var sx1: int = int((x + int(y / 3)) / 20)
				var sy1: int = int((y - int(x / 4) + 128) / 18)
				var h1: float = _hash2(sx1, sy1, 311)
				var h2: float = _hash2(int(x / 12), int(y / 12), 317)
				if h1 < 0.32:
					val = 0.38
				elif h1 > 0.68 or h2 > 0.80:
					val = 1.0
				else:
					val = 0.76
			elif s_idx == 2:
				# Hazard Stripes: bold high-contrast diagonal caution bands along panel borders.
				var edge: bool = ly < 10 or ly > 21
				var border_line: bool = ly == 10 or ly == 21
				var diag: int = (x + y) % 20
				if border_line:
					val = 0.24
				elif edge and diag < 10:
					val = 0.20
				elif edge:
					val = 1.0
				else:
					val = 0.84
			elif s_idx == 3:
				# Carbon: crisp high-contrast 2x2 diagonal twill weave.
				var wx: int = x % 8
				var wy: int = y % 8
				var diag_c: int = (wx + wy) % 8
				var weave: bool = diag_c < 4
				var sub_hi: bool = (wx % 4 == 0) or (wy % 4 == 0)
				val = (0.34 if weave else (0.98 if not sub_hi else 0.82)) if (ly > 1 and lx > 1) else val
			elif s_idx == 5:
				# LB Chrome: brushed titanium horizontal grain + dark asphalt inset panels + bright silver bevels.
				var in_asphalt: bool = ly >= 18 and ly <= 28 and lx >= 6 and lx <= 57
				var asphalt_bevel: bool = (ly == 17 or ly == 29) and lx >= 5 and lx <= 58
				var brushed: float = 0.90 + sin(float(y) * 1.35) * 0.05 + (_hash2(int(x / 8), y, 409) - 0.5) * 0.08
				if in_asphalt:
					val = 0.40 + (_hash2(x, y, 419) - 0.5) * 0.06
				elif asphalt_bevel:
					val = 1.0
				else:
					val = brushed
			val += (_hash2(x, y, 223 + s_idx) - 0.5) * 0.025
			val = clampf(val, 0.0, 1.0)
			img.set_pixel(x, y, Color(val, val, val, 1.0))
	return _make_tex(key, img)


static func _tank_track_tex() -> ImageTexture:
	if _tex_cache.has("tank_track"):
		return _tex_cache["tank_track"]
	var w: int = 64
	var h: int = 128
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	for y in range(h):
		var ly: int = y % 16
		for x in range(w):
			var val: float = 0.27
			if ly < 2:
				val = 0.12  # gap between links
			elif ly < 6:
				val = 0.50  # raised grouser bar
			elif ly < 8:
				val = 0.38
			if x < 3 or x > w - 4:
				val *= 0.7  # link ends / pins
			elif x > 28 and x < 36 and ly >= 6 and ly < 13:
				val = 0.56  # center guide horn
			val += (_hash2(x, y, 241) - 0.5) * 0.03
			val = clampf(val, 0.0, 1.0)
			img.set_pixel(x, y, Color(val, val * 0.98, val * 0.95, 1.0))
	return _make_tex("tank_track", img)


static func tank_track_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tank_track_tex()
	mat.albedo_color = Color(1.0, 1.0, 1.0)
	mat.metallic = 0.35
	mat.roughness = 0.78
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return mat


static func tank_gunmetal_material() -> StandardMaterial3D:
	if _tex_cache.has("mat_gunmetal"):
		return _tex_cache["mat_gunmetal"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3a4148")
	mat.metallic = 0.62
	mat.roughness = 0.40
	_tex_cache["mat_gunmetal"] = mat
	return mat


## Per-slot gunmetal/accent material (gun barrel, muzzle brake, turret ring) so skins like
## Gold Trim and LB Chrome can restyle barrel & ring without mutating shared tank materials.
static func tank_gunmetal_slot_material() -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("3a4148")
	mat.metallic = 0.62
	mat.roughness = 0.40
	mat.emission_enabled = true
	mat.emission = Color(0.0, 0.0, 0.0)
	mat.emission_energy_multiplier = 1.0
	return mat


## Shared semi-transparent ghost material for Sniper CLOAK (self & teammates only).
## Single cached StandardMaterial3D avoids shader recompiles and keeps GRAPHICS: LOW fast.
static func tank_cloak_ghost_material() -> StandardMaterial3D:
	if _tex_cache.has("mat_cloak_ghost"):
		return _tex_cache["mat_cloak_ghost"]
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = _tank_armor_tex()
	mat.albedo_color = Color(0.56, 0.72, 1.0, 0.35)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_OPAQUE_ONLY
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	mat.metallic = 0.25
	mat.roughness = 0.28
	mat.emission_enabled = true
	mat.emission = Color("7b6cff")
	mat.emission_energy_multiplier = 0.65
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_tex_cache["mat_cloak_ghost"] = mat
	return mat


static func tank_rubber_material() -> StandardMaterial3D:
	if _tex_cache.has("mat_rubber"):
		return _tex_cache["mat_rubber"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("1c2125")
	mat.metallic = 0.0
	mat.roughness = 0.92
	_tex_cache["mat_rubber"] = mat
	return mat


static func tank_glass_material() -> StandardMaterial3D:
	if _tex_cache.has("mat_glass"):
		return _tex_cache["mat_glass"]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("16324a")
	mat.metallic = 0.85
	mat.roughness = 0.08
	mat.emission_enabled = true
	mat.emission = Color("1d5e86")
	mat.emission_energy_multiplier = 0.35
	_tex_cache["mat_glass"] = mat
	return mat


static func tank_light_material(c: Color, key: String) -> StandardMaterial3D:
	if _tex_cache.has(key):
		return _tex_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = c
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_tex_cache[key] = mat
	return mat
