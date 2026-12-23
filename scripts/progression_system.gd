extends RefCounted
## Client/server cosmetic progression helpers: 10 Ranks from XP and 6 achievement-unlocked Skins.
## Purely cosmetic — never affects movement, armor, damage, reload, or hitboxes.

const StylizedMaterials = preload("res://scripts/stylized_materials.gd")

const SKIN_MATTE: int = 0
const SKIN_URBAN_CAMO: int = 1
const SKIN_HAZARD_STRIPES: int = 2
const SKIN_CARBON: int = 3
const SKIN_GOLD_TRIM: int = 4
const SKIN_LB_YELLOW: int = 5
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
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"req_key": "", "req_val": 0
	},
	{
		"name": "Urban Camo", "short": "CAMO", "hint": "25 KILLS",
		"roughness": 0.62, "metallic": 0.06, "specular": 0.36,
		"trim_tint": Color("6b7680"), "trim_blend": 0.12,
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"req_key": "total_kills", "req_val": 25
	},
	{
		"name": "Hazard Stripes", "short": "HAZARD", "hint": "5 STREAK",
		"roughness": 0.48, "metallic": 0.14, "specular": 0.48,
		"trim_tint": Color("f5c542"), "trim_blend": 0.24,
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"req_key": "best_streak", "req_val": 5
	},
	{
		"name": "Carbon", "short": "CARBON", "hint": "10 WINS",
		"roughness": 0.34, "metallic": 0.32, "specular": 0.62,
		"trim_tint": Color("1f262e"), "trim_blend": 0.22,
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"req_key": "matches_won", "req_val": 10
	},
	{
		"name": "Gold Trim", "short": "GOLD", "hint": "50 MATCHES",
		"roughness": 0.38, "metallic": 0.24, "specular": 0.58,
		"trim_tint": Color("d4a843"), "trim_blend": 0.42,
		"body_tint": Color(0, 0, 0, 0), "body_blend": 0.0,
		"req_key": "matches_played", "req_val": 50
	},
	{
		"name": "LB Yellow", "short": "LB YLW", "hint": "100 MATCHES",
		"roughness": 0.40, "metallic": 0.18, "specular": 0.54,
		"trim_tint": Color("ffd166"), "trim_blend": 0.46,
		"body_tint": Color("ffd166"), "body_blend": 0.14,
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


static func apply_skin_to_materials(body_mat: StandardMaterial3D, trim_mat: StandardMaterial3D, base_color: Color, skin_idx: int) -> void:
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
		trim_mat.roughness = clampf(float(cfg["roughness"]) - 0.04, 0.22, 0.85)
		trim_mat.metallic = clampf(float(cfg["metallic"]) + 0.06, 0.05, 0.65)
		trim_mat.metallic_specular = float(cfg["specular"])
