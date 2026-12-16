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
