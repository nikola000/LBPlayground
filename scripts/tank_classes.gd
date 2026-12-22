extends RefCounted
## Tank class definitions (9 classes: Medium, Scout, Heavy, Sniper, Brawler, Ricochet, Artillery, Sapper, Engineer)
## shared by server physics and client visuals/UI.
## Index 0 (MEDIUM) matches legacy default constants 1:1 to preserve baseline balance and tests.

const CLASS_MEDIUM: int = 0
const CLASS_SCOUT: int = 1
const CLASS_HEAVY: int = 2
const CLASS_SNIPER: int = 3
const CLASS_BRAWLER: int = 4
const CLASS_RICOCHET: int = 5
const CLASS_ARTILLERY: int = 6
const CLASS_SAPPER: int = 7
const CLASS_ENGINEER: int = 8
const CLASS_COUNT: int = 9
const CORE_CLASSES: Array[int] = [
	CLASS_MEDIUM, CLASS_SCOUT, CLASS_HEAVY, CLASS_SNIPER, CLASS_BRAWLER, CLASS_ENGINEER
]

const DEFINITIONS: Array[Dictionary] = [
	{
		"id": "medium",
		"name": "MEDIUM",
		"short": "MED",
		"role": "ALL-ROUNDER",
		"desc": "100 HP • Balanced • Ability: TURBO (+speed & reload)",
		"max_hp": 100,
		"move_speed": 7.8,
		"turn_speed": 2.75,
		"fire_cd": 0.65,
		"overdrive_cd": 0.40,
		"overheat_cd": 1.15,
		"shell_dmg": 34,
		"power_dmg": 50,
		"shell_speed": 24.0,
		"shell_life": 1.25,
		"splash_radius": 0.0,
		"pellets": 1,
		"spread_deg": 0.0,
		"barrel_offset": 0.0,
		"max_bounces": 0,
		"bounce_bonus_dmg": 0,
		"dash_cd": 7.5,
		"dash_mult": 1.0,
		"dash_special": "turbo",
		"ability_label": "TURBO",
		"ability_color": Color("ffd166"),
		"hitbox_radius": 1.03,
		"turret_turn_speed": 0.0,
		"hull_scale": Vector3(1.0, 1.0, 1.0),
		"turret_scale": Vector3(1.0, 1.0, 1.0),
		"barrel_scale": Vector3(1.0, 1.0, 1.0),
		"turret_y": 0.50,
		"shield_scale": 1.0,
		"accent": Color("ffd166"),
		"thumb": "res://assets/ui/tank_thumb_medium.png"
	},
	{
		"id": "scout",
		"name": "SCOUT",
		"short": "SCT",
		"role": "FAST FLANKER",
		"desc": "85 HP • Fast flanker • Ability: DASH burst",
		"max_hp": 85,
		"move_speed": 9.8,
		"turn_speed": 3.45,
		"fire_cd": 0.44,
		"overdrive_cd": 0.29,
		"overheat_cd": 0.78,
		"shell_dmg": 26,
		"power_dmg": 38,
		"shell_speed": 27.5,
		"shell_life": 0.80,
		"splash_radius": 0.0,
		"pellets": 1,
		"spread_deg": 0.0,
		"barrel_offset": 0.0,
		"max_bounces": 0,
		"bounce_bonus_dmg": 0,
		"dash_cd": 3.0,
		"dash_mult": 2.75,
		"dash_special": "dash",
		"ability_label": "DASH",
		"ability_color": Color("52e5ff"),
		"hitbox_radius": 0.88,
		"turret_turn_speed": 0.0,
		"hull_scale": Vector3(0.84, 0.88, 0.90),
		"turret_scale": Vector3(0.84, 0.86, 0.84),
		"barrel_scale": Vector3(0.82, 0.82, 1.0),
		"turret_y": 0.44,
		"shield_scale": 0.90,
		"accent": Color("52e5ff"),
		"thumb": "res://assets/ui/tank_thumb_scout.png"
	},
	{
		"id": "heavy",
		"name": "HEAVY",
		"short": "HVY",
		"role": "ARMORED AOE",
		"desc": "135 HP • Armored AoE • Ability: IRON SHIELD (+45)",
		"max_hp": 135,
		"move_speed": 5.6,
		"turn_speed": 2.05,
		"fire_cd": 1.10,
		"overdrive_cd": 0.72,
		"overheat_cd": 1.72,
		"shell_dmg": 45,
		"power_dmg": 62,
		"shell_speed": 18.5,
		"shell_life": 1.57,
		"splash_radius": 2.1,
		"pellets": 1,
		"spread_deg": 0.0,
		"barrel_offset": 0.0,
		"max_bounces": 0,
		"bounce_bonus_dmg": 0,
		"dash_cd": 9.0,
		"dash_mult": 1.0,
		"dash_special": "iron_shield",
		"ability_label": "SHIELD",
		"ability_color": Color("60a5fa"),
		"hitbox_radius": 1.18,
		"turret_turn_speed": 2.8,
		"hull_scale": Vector3(1.16, 1.14, 1.12),
		"turret_scale": Vector3(1.16, 1.14, 1.16),
		"barrel_scale": Vector3(1.18, 1.18, 1.0),
		"turret_y": 0.57,
		"shield_scale": 1.14,
		"accent": Color("ff8c5a"),
		"thumb": "res://assets/ui/tank_thumb_heavy.png"
	},
	{
		"id": "sniper",
		"name": "SNIPER",
		"short": "SNP",
		"role": "RAIL MARKSMAN",
		"desc": "75 HP • 56m rail shell • Ability: CLOAK (3.5s stealth)",
		"max_hp": 75,
		"move_speed": 6.8,
		"turn_speed": 2.45,
		"fire_cd": 1.60,
		"overdrive_cd": 1.05,
		"overheat_cd": 2.35,
		"shell_dmg": 48,
		"power_dmg": 66,
		"shell_speed": 38.0,
		"shell_life": 1.474,
		"splash_radius": 0.0,
		"pellets": 1,
		"spread_deg": 0.0,
		"barrel_offset": 0.0,
		"max_bounces": 0,
		"bounce_bonus_dmg": 0,
		"dash_cd": 9.5,
		"dash_mult": 1.0,
		"dash_special": "cloak",
		"ability_label": "CLOAK",
		"ability_color": Color("a78bfa"),
		"hitbox_radius": 0.94,
		"turret_turn_speed": 3.8,
		"hull_scale": Vector3(0.90, 0.86, 1.06),
		"turret_scale": Vector3(0.86, 0.84, 0.98),
		"barrel_scale": Vector3(0.82, 0.82, 1.0),
		"turret_y": 0.44,
		"shield_scale": 0.96,
		"accent": Color("a78bfa"),
		"thumb": "res://assets/ui/tank_thumb_sniper.png"
	},
	{
		"id": "brawler",
		"name": "BRAWLER",
		"short": "BRW",
		"role": "FLAK SHOTGUN",
		"desc": "115 HP • 3-pellet shotgun • Ability: SHOCKWAVE blast",
		"max_hp": 115,
		"move_speed": 7.2,
		"turn_speed": 2.75,
		"fire_cd": 1.15,
		"overdrive_cd": 0.76,
		"overheat_cd": 1.80,
		"shell_dmg": 18,
		"power_dmg": 24,
		"shell_speed": 20.0,
		"shell_life": 0.80,
		"splash_radius": 0.0,
		"pellets": 3,
		"spread_deg": 8.0,
		"barrel_offset": 0.0,
		"max_bounces": 0,
		"bounce_bonus_dmg": 0,
		"dash_cd": 6.5,
		"dash_mult": 1.0,
		"dash_special": "shockwave",
		"ability_label": "BLAST",
		"ability_color": Color("ff5c77"),
		"hitbox_radius": 1.10,
		"turret_turn_speed": 0.0,
		"hull_scale": Vector3(1.12, 1.02, 0.96),
		"turret_scale": Vector3(1.08, 1.02, 0.96),
		"barrel_scale": Vector3(1.12, 1.12, 1.0),
		"turret_y": 0.51,
		"shield_scale": 1.08,
		"accent": Color("ff5c77"),
		"thumb": "res://assets/ui/tank_thumb_brawler.png"
	},
	{
		"id": "ricochet",
		"name": "RICOCHET",
		"short": "RIC",
		"role": "BANK-SHOT",
		"desc": "95 HP • Bounces 1x (+14) • Ability: BANK SHOT (3x bounce)",
		"max_hp": 95,
		"move_speed": 8.2,
		"turn_speed": 3.05,
		"fire_cd": 0.80,
		"overdrive_cd": 0.52,
		"overheat_cd": 1.32,
		"shell_dmg": 30,
		"power_dmg": 44,
		"shell_speed": 24.5,
		"shell_life": 1.55,
		"splash_radius": 0.0,
		"pellets": 1,
		"spread_deg": 0.0,
		"barrel_offset": 0.0,
		"max_bounces": 1,
		"bounce_bonus_dmg": 14,
		"dash_cd": 6.0,
		"dash_mult": 1.0,
		"dash_special": "bank_shot",
		"ability_label": "BANK",
		"ability_color": Color("38f2b6"),
		"hitbox_radius": 0.98,
		"turret_turn_speed": 0.0,
		"hull_scale": Vector3(0.94, 0.92, 1.02),
		"turret_scale": Vector3(0.92, 0.90, 0.96),
		"barrel_scale": Vector3(0.94, 0.94, 1.0),
		"turret_y": 0.46,
		"shield_scale": 0.98,
		"accent": Color("38f2b6"),
		"thumb": "res://assets/ui/tank_thumb_ricochet.png"
	},
	{
		"id": "artillery",
		"name": "ARTILLERY",
		"short": "ART",
		"role": "SIEGE MORTAR",
		"desc": "90 HP • 50m siege mortar • Ability: SALVO (+35% splash)",
		"max_hp": 90,
		"move_speed": 6.0,
		"turn_speed": 2.15,
		"fire_cd": 1.45,
		"overdrive_cd": 0.96,
		"overheat_cd": 2.15,
		"shell_dmg": 44,
		"power_dmg": 60,
		"shell_speed": 17.0,
		"shell_life": 2.94,
		"splash_radius": 2.6,
		"pellets": 1,
		"spread_deg": 0.0,
		"barrel_offset": 0.0,
		"max_bounces": 0,
		"bounce_bonus_dmg": 0,
		"dash_cd": 7.5,
		"dash_mult": 1.0,
		"dash_special": "salvo",
		"ability_label": "SALVO",
		"ability_color": Color("ff9f43"),
		"hitbox_radius": 1.09,
		"turret_turn_speed": 2.5,
		"hull_scale": Vector3(1.08, 0.98, 1.14),
		"turret_scale": Vector3(1.06, 1.04, 1.10),
		"barrel_scale": Vector3(1.12, 1.12, 1.0),
		"turret_y": 0.51,
		"shield_scale": 1.07,
		"accent": Color("ff9f43"),
		"thumb": "res://assets/ui/tank_thumb_artillery.png"
	},
	{
		"id": "sapper",
		"name": "SAPPER",
		"short": "SAP",
		"role": "MINE-LAYER",
		"desc": "100 HP • Ability: DROP MINE (45 AoE DMG, max 2)",
		"max_hp": 100,
		"move_speed": 7.6,
		"turn_speed": 2.80,
		"fire_cd": 0.78,
		"overdrive_cd": 0.50,
		"overheat_cd": 1.30,
		"shell_dmg": 30,
		"power_dmg": 44,
		"shell_speed": 23.0,
		"shell_life": 1.174,
		"splash_radius": 0.0,
		"pellets": 1,
		"spread_deg": 0.0,
		"barrel_offset": 0.0,
		"max_bounces": 0,
		"bounce_bonus_dmg": 0,
		"dash_cd": 5.5,
		"dash_mult": 1.0,
		"dash_special": "mine",
		"ability_label": "MINE",
		"ability_color": Color("facc15"),
		"hitbox_radius": 1.02,
		"turret_turn_speed": 0.0,
		"hull_scale": Vector3(1.02, 0.96, 1.06),
		"turret_scale": Vector3(0.96, 0.94, 0.98),
		"barrel_scale": Vector3(0.95, 0.95, 1.0),
		"turret_y": 0.48,
		"shield_scale": 1.02,
		"accent": Color("facc15"),
		"thumb": "res://assets/ui/tank_thumb_sapper.png"
	},
	{
		"id": "engineer",
		"name": "ENGINEER",
		"short": "ENG",
		"role": "FIELD MEDIC",
		"desc": "110 HP • Ability: REPAIR PULSE (+24 HP self & allies)",
		"max_hp": 110,
		"move_speed": 7.4,
		"turn_speed": 2.70,
		"fire_cd": 0.68,
		"overdrive_cd": 0.44,
		"overheat_cd": 1.18,
		"shell_dmg": 29,
		"power_dmg": 42,
		"shell_speed": 23.5,
		"shell_life": 1.192,
		"splash_radius": 0.0,
		"pellets": 1,
		"spread_deg": 0.0,
		"barrel_offset": 0.0,
		"max_bounces": 0,
		"bounce_bonus_dmg": 0,
		"dash_cd": 6.5,
		"dash_mult": 1.0,
		"dash_special": "heal",
		"ability_label": "REPAIR",
		"ability_color": Color("4ade80"),
		"hitbox_radius": 1.05,
		"turret_turn_speed": 0.0,
		"hull_scale": Vector3(1.04, 1.04, 1.02),
		"turret_scale": Vector3(1.00, 1.02, 1.00),
		"barrel_scale": Vector3(0.92, 0.92, 1.0),
		"turret_y": 0.52,
		"shield_scale": 1.05,
		"accent": Color("4ade80"),
		"thumb": "res://assets/ui/tank_thumb_engineer.png"
	}
]


static func clamp_class(idx: int) -> int:
	return clampi(idx, 0, CLASS_COUNT - 1)


static func is_core_class(idx: int) -> bool:
	return clamp_class(idx) in CORE_CLASSES


static func available_classes(dev_mode: bool) -> Array[int]:
	if dev_mode:
		var all_c: Array[int] = []
		for i in range(CLASS_COUNT):
			all_c.append(i)
		return all_c
	return CORE_CLASSES.duplicate()


static func get_def(idx: int) -> Dictionary:
	return DEFINITIONS[clamp_class(idx)]


static func max_hp(idx: int) -> int:
	return int(get_def(idx)["max_hp"])


static func fire_cooldown(idx: int, fx: String) -> float:
	var d: Dictionary = get_def(idx)
	if fx == "overdrive":
		return float(d["overdrive_cd"])
	if fx == "overheat":
		return float(d["overheat_cd"])
	return float(d["fire_cd"])


static func shell_damage(idx: int, fx: String) -> int:
	var d: Dictionary = get_def(idx)
	return int(d["power_dmg"]) if fx == "power" else int(d["shell_dmg"])


static func total_volley_damage(idx: int, fx: String = "") -> int:
	var d: Dictionary = get_def(idx)
	return shell_damage(idx, fx) * int(d.get("pellets", 1))


static func class_name_str(idx: int) -> String:
	return str(get_def(idx)["name"])


static func class_short(idx: int) -> String:
	return str(get_def(idx)["short"])


static func class_role(idx: int) -> String:
	return str(get_def(idx).get("role", "TANK"))


static func class_desc(idx: int) -> String:
	return str(get_def(idx)["desc"])


static func class_thumb(idx: int) -> String:
	return str(get_def(idx).get("thumb", "res://assets/ui/tank_thumb_medium.png"))


static func hitbox_radius(idx: int) -> float:
	return float(get_def(idx).get("hitbox_radius", 1.03))


static func turret_turn_speed(idx: int) -> float:
	return float(get_def(idx).get("turret_turn_speed", 0.0))


static func shell_range(idx: int) -> float:
	var d: Dictionary = get_def(idx)
	return float(d["shell_speed"]) * float(d.get("shell_life", 2.1))


static func ability_id(idx: int) -> String:
	return str(get_def(idx).get("dash_special", "dash"))


static func ability_label(idx: int) -> String:
	return str(get_def(idx).get("ability_label", "DASH"))


static func ability_color(idx: int) -> Color:
	return get_def(idx).get("ability_color", Color("52e5ff"))


static func has_dash_impulse(idx: int) -> bool:
	return ability_id(idx) == "dash"
