extends RefCounted
## Tank class definitions (Medium, Scout, Heavy) shared by server physics and client visuals/UI.
## Index 0 (MEDIUM) matches legacy default constants 1:1 to preserve baseline balance and tests.

const CLASS_MEDIUM: int = 0
const CLASS_SCOUT: int = 1
const CLASS_HEAVY: int = 2
const CLASS_COUNT: int = 3

const DEFINITIONS: Array[Dictionary] = [
	{
		"id": "medium",
		"name": "MEDIUM",
		"short": "MED",
		"desc": "100 HP • Balanced speed & cannon",
		"max_hp": 100,
		"move_speed": 7.8,
		"turn_speed": 2.75,
		"fire_cd": 0.65,
		"overdrive_cd": 0.40,
		"overheat_cd": 1.15,
		"shell_dmg": 34,
		"power_dmg": 50,
		"shell_speed": 24.0,
		"splash_radius": 0.0,
		"dash_cd": 4.5,
		"dash_mult": 2.55,
		"hitbox_radius": 1.03,
		"turret_turn_speed": 0.0,
		"hull_scale": Vector3(1.0, 1.0, 1.0),
		"turret_scale": Vector3(1.0, 1.0, 1.0),
		"barrel_scale": Vector3(1.0, 1.0, 1.0),
		"turret_y": 0.50,
		"shield_scale": 1.0,
		"accent": Color("ffd166")
	},
	{
		"id": "scout",
		"name": "SCOUT",
		"short": "SCT",
		"desc": "85 HP • Fast • High DPS • Small hitbox",
		"max_hp": 85,
		"move_speed": 9.8,
		"turn_speed": 3.45,
		"fire_cd": 0.44,
		"overdrive_cd": 0.29,
		"overheat_cd": 0.78,
		"shell_dmg": 26,
		"power_dmg": 38,
		"shell_speed": 28.5,
		"splash_radius": 0.0,
		"dash_cd": 3.0,
		"dash_mult": 2.75,
		"hitbox_radius": 0.88,
		"turret_turn_speed": 0.0,
		"hull_scale": Vector3(0.84, 0.88, 0.90),
		"turret_scale": Vector3(0.84, 0.86, 0.84),
		"barrel_scale": Vector3(0.82, 0.82, 1.0),  # z stays 1.0 so the muzzle tip matches _rendered_muzzle VFX
		"turret_y": 0.44,
		"shield_scale": 0.90,
		"accent": Color("52e5ff")
	},
	{
		"id": "heavy",
		"name": "HEAVY",
		"short": "HVY",
		"desc": "125 HP • Armored • Splash • Slow turret",
		"max_hp": 125,
		"move_speed": 5.6,
		"turn_speed": 2.05,
		"fire_cd": 1.25,
		"overdrive_cd": 0.82,
		"overheat_cd": 1.95,
		"shell_dmg": 42,
		"power_dmg": 58,
		"shell_speed": 18.5,
		"splash_radius": 2.1,
		"dash_cd": 7.0,
		"dash_mult": 1.95,
		"hitbox_radius": 1.18,
		"turret_turn_speed": 2.8,
		"hull_scale": Vector3(1.16, 1.14, 1.12),
		"turret_scale": Vector3(1.16, 1.14, 1.16),
		"barrel_scale": Vector3(1.18, 1.18, 1.0),  # heavy muzzle brake part adds the bulk
		"turret_y": 0.57,
		"shield_scale": 1.14,
		"accent": Color("ff8c5a")
	}
]


static func clamp_class(idx: int) -> int:
	return clampi(idx, 0, CLASS_COUNT - 1)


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


static func class_name_str(idx: int) -> String:
	return str(get_def(idx)["name"])


static func class_short(idx: int) -> String:
	return str(get_def(idx)["short"])


static func class_desc(idx: int) -> String:
	return str(get_def(idx)["desc"])


static func hitbox_radius(idx: int) -> float:
	return float(get_def(idx).get("hitbox_radius", 1.03))


static func turret_turn_speed(idx: int) -> float:
	return float(get_def(idx).get("turret_turn_speed", 0.0))
