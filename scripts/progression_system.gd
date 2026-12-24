extends RefCounted
## Client/server cosmetic progression helpers: 10 Ranks from XP and 6 achievement-unlocked Skins.
## Purely cosmetic — never affects movement, armor, damage, reload, or hitboxes.

const StylizedMaterials = preload("res://scripts/stylized_materials.gd")

const SKIN_MATTE: int = 0
const SKIN_URBAN_CAMO: int = 1
const SKIN_HAZARD_STRIPES: int = 2
const SKIN_CARBON: int = 3
const SKIN_GOLD_TRIM: int = 4
const SKIN_LB_CHROME: int = 5
const SKIN_COUNT: int = 6

const RANKS: Array[Dictionary] = [
	{"name": "Recruit",    "short": "RCT", "xp": 0,    "color": Color("94a3b8")},
	{"name": "Private",    "short": "PVT", "xp": 100,  "color": Color("cbd5e1")},
	{"name": "Corporal",   "short": "CPL", "xp": 300,  "color": Color("86efac")},
	{"name": "Sergeant",   "short": "SGT", "xp": 600,  "color": Color("4ade80")},
	{"name": "Lieutenant", "short": "LT",  "xp": 1100, "color": Color("38bdf8")},
	{"name": "Captain",    "short": "CPT", "xp": 1800, "color": Color("60a5fa")},
	{"name": "Major",      "short": "MAJ", "xp": 2800, "color": Color("c084fc")},
	{"name": "Colonel",    "short": "COL", "xp": 4200, "color": Color("fbbf24")},
	{"name": "Brigadier",  "short": "BRG", "xp": 6000, "color": Color("fb923c")},
	{"name": "LB General", "short": "GEN", "xp": 8500, "color": Color("ffd166")},
]

const SKINS: Array[Dictionary] = [
	{
		"name": "Matte", "short": "MATTE", "hint": "DEFAULT",
		"roughness": 0.56, "metallic": 0.08, "specular": 0.42,
		"trim_tint": Color(0, 0, 0, 0), "trim_blend": 0.0,
		"trim_roughness": 0.52, "trim_metallic": 0.14, "trim_emission": Color(0, 0, 0),
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"gun_color": Color("3a4148"), "gun_metallic": 0.62, "gun_roughness": 0.40, "gun_emission": Color(0, 0, 0),
		"req_key": "", "req_val": 0
	},
	{
		"name": "Urban Camo", "short": "CAMO", "hint": "25 KILLS",
		"roughness": 0.66, "metallic": 0.06, "specular": 0.34,
		"trim_tint": Color("4a5562"), "trim_blend": 0.30,
		"trim_roughness": 0.62, "trim_metallic": 0.10, "trim_emission": Color(0, 0, 0),
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"gun_color": Color("343c44"), "gun_metallic": 0.54, "gun_roughness": 0.48, "gun_emission": Color(0, 0, 0),
		"req_key": "total_kills", "req_val": 25
	},
	{
		"name": "Hazard Stripes", "short": "HAZARD", "hint": "5 STREAK",
		"roughness": 0.44, "metallic": 0.18, "specular": 0.52,
		"trim_tint": Color("f5b82e"), "trim_blend": 0.50,
		"trim_roughness": 0.38, "trim_metallic": 0.26, "trim_emission": Color(0, 0, 0),
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"gun_color": Color("353b42"), "gun_metallic": 0.66, "gun_roughness": 0.36, "gun_emission": Color(0, 0, 0),
		"req_key": "best_streak", "req_val": 5
	},
	{
		"name": "Carbon", "short": "CARBON", "hint": "10 WINS",
		"roughness": 0.26, "metallic": 0.44, "specular": 0.72,
		"trim_tint": Color("181e26"), "trim_blend": 0.46,
		"trim_roughness": 0.24, "trim_metallic": 0.52, "trim_emission": Color(0, 0, 0),
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"gun_color": Color("242b33"), "gun_metallic": 0.72, "gun_roughness": 0.28, "gun_emission": Color(0, 0, 0),
		"req_key": "matches_won", "req_val": 10
	},
	{
		"name": "Gold Trim", "short": "GOLD", "hint": "50 MATCHES",
		"roughness": 0.36, "metallic": 0.24, "specular": 0.62,
		"trim_tint": Color("f5c542"), "trim_blend": 0.85,
		"trim_roughness": 0.22, "trim_metallic": 0.86, "trim_emission": Color(0.18, 0.13, 0.03),
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"gun_color": Color("d9a638"), "gun_metallic": 0.85, "gun_roughness": 0.22, "gun_emission": Color(0.16, 0.11, 0.02),
		"req_key": "matches_played", "req_val": 50
	},
	{
		"name": "LB Chrome", "short": "CHROME", "hint": "100 MATCHES",
		"roughness": 0.22, "metallic": 0.72, "specular": 0.80,
		"trim_tint": Color("eef4fa"), "trim_blend": 0.65,
		"trim_roughness": 0.18, "trim_metallic": 0.84, "trim_emission": Color(0.06, 0.07, 0.09),
		"body_tint": Color("dce4ee"), "body_blend": 0.16,
		"gun_color": Color("525e6c"), "gun_metallic": 0.80, "gun_roughness": 0.24, "gun_emission": Color(0.05, 0.06, 0.08),
		"req_key": "matches_played", "req_val": 100
	},
]


static func clamp_rank(raw: int) -> int:
	return clampi(raw, 0, RANKS.size() - 1)


static func clamp_skin(raw: int) -> int:
	return clampi(raw, 0, SKINS.size() - 1)


static func xp_for_stats(stats: Dictionary) -> int:
	var k: int = maxi(0, int(stats.get("total_kills", 0)))
	var w: int = maxi(0, int(stats.get("matches_won", 0)))
	var dmg: int = maxi(0, int(stats.get("total_dmg", 0)))
	return k * 10 + w * 50 + int(dmg / 100)


static func rank_for_xp(xp: int) -> int:
	var safe_xp: int = maxi(0, xp)
	var out: int = 0
	for i in range(RANKS.size()):
		if safe_xp >= int(RANKS[i]["xp"]):
			out = i
	return out


static func rank_for_stats(stats: Dictionary) -> int:
	return rank_for_xp(xp_for_stats(stats))


static func rank_name(idx: int) -> String:
	return str(RANKS[clamp_rank(idx)]["name"])


static func rank_short(idx: int) -> String:
	return str(RANKS[clamp_rank(idx)]["short"])


static func rank_color(idx: int) -> Color:
	return RANKS[clamp_rank(idx)]["color"]


static func rank_tag(idx: int) -> String:
	return "[%s]" % rank_short(idx)


static func next_rank_xp(idx: int) -> int:
	var c: int = clamp_rank(idx)
	if c >= RANKS.size() - 1:
		return int(RANKS[c]["xp"])
	return int(RANKS[c + 1]["xp"])


static func skin_name(idx: int) -> String:
	return str(SKINS[clamp_skin(idx)]["name"])


static func skin_short(idx: int) -> String:
	return str(SKINS[clamp_skin(idx)]["short"])


static func skin_unlock_hint(idx: int) -> String:
	return str(SKINS[clamp_skin(idx)]["hint"])


static func is_skin_unlocked(skin_idx: int, stats: Dictionary, dev_override: bool = false) -> bool:
	var c: int = clamp_skin(skin_idx)
	if c == SKIN_MATTE or dev_override:
		return true
	var req_key: String = str(SKINS[c]["req_key"])
	var req_val: int = int(SKINS[c]["req_val"])
	if req_key.is_empty() or req_val <= 0:
		return true
	return int(stats.get(req_key, 0)) >= req_val


static func effective_skin(requested: int, stats: Dictionary, dev_override: bool = false) -> int:
	var c: int = clamp_skin(requested)
	return c if is_skin_unlocked(c, stats, dev_override) else SKIN_MATTE


static func skin_body_color(base_color: Color, skin_idx: int) -> Color:
	var cfg: Dictionary = SKINS[clamp_skin(skin_idx)]
	var blend: float = float(cfg["body_blend"])
	if blend <= 0.0:
		return base_color
	return base_color.lerp(cfg["body_tint"] as Color, blend)


static func skin_trim_color(base_color: Color, skin_idx: int) -> Color:
	var cfg: Dictionary = SKINS[clamp_skin(skin_idx)]
	var base_trim: Color = base_color.darkened(0.32)
	var blend: float = float(cfg["trim_blend"])
	if blend <= 0.0:
		return base_trim
	return base_trim.lerp(cfg["trim_tint"] as Color, blend)


static func apply_skin_to_materials(body_mat: StandardMaterial3D, trim_mat: StandardMaterial3D, base_color: Color, skin_idx: int, gun_mat: StandardMaterial3D = null) -> void:
	var c: int = clamp_skin(skin_idx)
	var cfg: Dictionary = SKINS[c]
	var tex: Texture2D = StylizedMaterials.tank_skin_tex(c)
	var body_col: Color = skin_body_color(base_color, c)
	var trim_col: Color = skin_trim_color(base_color, c)
	if body_mat != null:
		body_mat.albedo_texture = tex
		body_mat.albedo_color = body_col
		body_mat.roughness = float(cfg["roughness"])
		body_mat.metallic = float(cfg["metallic"])
		body_mat.metallic_specular = float(cfg["specular"])
	if trim_mat != null:
		trim_mat.albedo_texture = tex
		trim_mat.albedo_color = trim_col
		trim_mat.roughness = float(cfg["trim_roughness"])
		trim_mat.metallic = float(cfg["trim_metallic"])
		trim_mat.metallic_specular = float(cfg["specular"])
		trim_mat.emission_enabled = true
		trim_mat.emission = cfg["trim_emission"] as Color
	if gun_mat != null:
		gun_mat.albedo_color = cfg["gun_color"] as Color
		gun_mat.metallic = float(cfg["gun_metallic"])
		gun_mat.roughness = float(cfg["gun_roughness"])
		gun_mat.emission_enabled = true
		gun_mat.emission = cfg["gun_emission"] as Color
