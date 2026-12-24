extends RefCounted
## Server-authoritative game modes (10 modes), player-count gating, room mutators,
## Supply Drop events, and Post-Match MVP awards.

const TankClasses = preload("res://scripts/tank_classes.gd")
const UpgradeSystem = preload("res://scripts/upgrade_system.gd")

const MODES: Array[String] = [
	"ffa", "forge", "evolution", "lts", "koth", "juggernaut", "instagib",
	"tdm", "capture", "ctf", "vip"
]
const CORE_MODES: Array[String] = [
	"ffa", "tdm", "forge", "ctf", "lts", "evolution"
]

const MODE_META: Dictionary = {
	"ffa": {
		"label": "FREE FOR ALL", "short": "FFA", "min": 2, "team": false,
		"desc": "Every tank for themselves. First to 5 kills wins."
	},
	"forge": {
		"label": "TANK FORGE", "short": "FORGE", "min": 2, "team": false,
		"desc": "Basic tank + Upgrade Points! Build Power, Fire Rate, HP, Shield, Range & Mobility + Lv5 Capstones."
	},
	"evolution": {
		"label": "TANK EVOLUTION", "short": "EVO", "min": 2, "team": false,
		"desc": "Gun Game: every kill upgrades you through all 9 tank classes!"
	},
	"lts": {
		"label": "LAST TANK STANDING", "short": "LTS", "min": 2, "team": false,
		"desc": "1 life per round + shrinking zone. First to 3 round wins."
	},
	"koth": {
		"label": "KING OF THE HILL", "short": "KOTH", "min": 2, "team": false,
		"desc": "Solo moving zone rotates every 35s. Hold for 45s to win."
	},
	"juggernaut": {
		"label": "BOSS HUNT", "short": "BOSS", "min": 3, "team": false,
		"desc": "1 vs All! Kill the golden Boss (3x HP) to become Boss. First to 50 pts."
	},
	"instagib": {
		"label": "ONE-SHOT", "short": "1-HIT", "min": 2, "team": false,
		"desc": "1 HP, fast reload, instant kills. First to 7 kills wins."
	},
	"tdm": {
		"label": "TEAM DEATHMATCH", "short": "TDM", "min": 4, "team": true,
		"desc": "2-4 teams fight from their sector plateaus. Highest team kills wins."
	},
	"capture": {
		"label": "CAPTURE ZONE", "short": "ZONE", "min": 4, "team": true,
		"desc": "2-4 teams battle for the center pitch. Hold the zone to score."
	},
	"ctf": {
		"label": "CAPTURE THE FLAG", "short": "CTF", "min": 4, "team": true,
		"desc": "Steal the enemy Flag from their sector plateau and return it to your base."
	},
	"vip": {
		"label": "VIP ESCORT", "short": "VIP", "min": 4, "team": true,
		"desc": "Escort your crowned VIP (2.2x HP) from base and eliminate the enemy VIP!"
	}
}

const MATCH_LENGTHS: Array[String] = ["off", "short", "normal", "long", "extended"]
const MATCH_LENGTH_SECONDS: Dictionary = {"off": 0.0, "short": 120.0, "normal": 300.0, "long": 480.0, "extended": 720.0}
const MATCH_LENGTH_LABELS: Dictionary = {"off": "OFF", "short": "2m", "normal": "5m", "long": "8m", "extended": "12m"}

const LOBBY_PRESET_ORDER: Array[String] = ["classic", "turbo", "hardcore"]
const LOBBY_PRESETS: Dictionary = {
	"classic": {
		"label": "CLASSIC",
		"color": "6ef0a8",
		"match_length": "normal",
		"win_rule": "both",
		"score_target": -1,
		"powerup_freq": "normal",
		"minimap_enabled": true,
		"friendly_fire": false,
		"repair_pads_enabled": false,
		"arena_layout": 0,
		"sudden_death_enabled": true
	},
	"turbo": {
		"label": "TURBO CHAOS",
		"color": "ffd859",
		"match_length": "3m",
		"win_rule": "both",
		"score_target": -1,
		"powerup_freq": "high",
		"minimap_enabled": true,
		"friendly_fire": false,
		"repair_pads_enabled": true,
		"arena_layout": 2,
		"sudden_death_enabled": true
	},
	"hardcore": {
		"label": "HARDCORE",
		"color": "ff8a8a",
		"match_length": "normal",
		"win_rule": "both",
		"score_target": -1,
		"powerup_freq": "off",
		"minimap_enabled": false,
		"friendly_fire": true,
		"repair_pads_enabled": false,
		"arena_layout": 0,
		"sudden_death_enabled": true
	}
}

const WIN_RULES: Array[String] = ["both", "score", "time"]
const WIN_RULE_LABELS: Dictionary = {
	"both": "TIME+SCORE", "score": "SCORE ONLY", "time": "TIME ONLY"
}

const PREP_FORGE_SECONDS: float = 12.0
const PREP_STANDARD_SECONDS: float = 3.0

const RESPAWN_SECONDS_BY_MODE: Dictionary = {
	"instagib": 3.0,
	"ffa": 4.0,
	"evolution": 4.0,
	"tdm": 5.0,
	"forge": 5.0,
	"koth": 5.0,
	"juggernaut": 5.0,
	"capture": 6.0,
	"ctf": 6.0,
	"vip": 6.0,
	"lts": 999.0
}

const CLASS_RULES: Array[String] = ["all", "random", "sniper", "heavy"]
const CLASS_RULE_LABELS: Dictionary = {
	"all": "ALL CLASSES", "random": "RANDOM", "sniper": "SNIPERS ONLY", "heavy": "HEAVIES ONLY"
}

const TDM_SCORE_TO_WIN: int = 10
const FORGE_FFA_SCORE_TO_WIN: int = 8
const FORGE_TEAM_SCORE_TO_WIN: int = 12
const CAPTURE_SCORE_TO_WIN: float = 60.0
const KOTH_SCORE_TO_WIN: float = 45.0
const BOSS_SCORE_TO_WIN: float = 50.0
const INSTAGIB_SCORE_TO_WIN: int = 7
const LTS_ROUNDS_TO_WIN: int = 3
const CTF_SCORE_TO_WIN: int = 3
const VIP_ROUNDS_TO_WIN: int = 3

const CAPTURE_RADIUS: float = 9.5
const KOTH_ROTATE_SECONDS: float = 35.0
const LTS_SHRINK_DELAY: float = 20.0
const LTS_START_RADIUS: float = 95.0
const LTS_MIN_RADIUS: float = 9.0
const LTS_SHRINK_SPEED: float = 1.65
const CTF_PICKUP_RADIUS: float = 2.6
const CTF_SCORE_RADIUS: float = 4.5
const CTF_DROP_RETURN_SECONDS: float = 15.0

const TEAM_BLUE_WIN_ID: int = -101
const TEAM_RED_WIN_ID: int = -102
const MAX_TEAMS: int = 4

# Labudovo Brdo building-sector team colors: 0=ZUTE, 1=PLAVE, 2=CRVENE, 3=ZELENE
const TEAM_SECTOR_NAMES: Array[String] = ["ZUTE", "PLAVE", "CRVENE", "ZELENE"]
const TEAM_COLOR_LABELS: Array[String] = ["ZUTI", "PLAVI", "CRVENI", "ZELENI"]
const TEAM_SECTOR_GROUPS: Array[String] = ["yellow", "blue", "red", "green"]
const TEAM_SECTOR_COLORS: Array[Color] = [
	Color("f2c94c"),  # 0: ZUTE (Žute zgrade)
	Color("1e90ff"),  # 1: PLAVE (Plave zgrade)
	Color("ff3b30"),  # 2: CRVENE (Crvene zgrade)
	Color("2ecc71"),  # 3: ZELENE (Zelene zgrade)
]
const DEFAULT_TEAM_COLORS: Array[int] = [1, 2, 0, 3]


static func is_core_mode(mode_id: String) -> bool:
	return mode_id in CORE_MODES


static func available_modes(dev_mode: bool) -> Array[String]:
	return MODES.duplicate() if dev_mode else CORE_MODES.duplicate()


static func is_team_active(mode: String, requested_teams: int = 2) -> bool:
	if is_team_mode(mode):
		return true
	return mode == "forge" and requested_teams >= 2


static func effective_team_count(mode: String, requested: int) -> int:
	if mode == "forge":
		return clampi(requested, 2, MAX_TEAMS) if requested >= 2 else 0
	if not is_team_mode(mode):
		return 0
	if mode == "ctf" or mode == "vip":
		return 2
	return clampi(requested, 2, MAX_TEAMS)


static func team_win_id(tm: int) -> int:
	return -100 - clampi(tm, 1, MAX_TEAMS)


static func win_id_to_team(win_id: int) -> int:
	if win_id <= -101 and win_id >= -100 - MAX_TEAMS:
		return -100 - win_id
	return 0


static func team_sector_idx(team_id: int, team_colors: Array) -> int:
	var idx: int = clampi(team_id - 1, 0, MAX_TEAMS - 1)
	if idx < team_colors.size():
		return clampi(int(team_colors[idx]), 0, TEAM_SECTOR_NAMES.size() - 1)
	return DEFAULT_TEAM_COLORS[idx]


static func team_sector_name(team_id: int, team_colors: Array) -> String:
	return TEAM_SECTOR_NAMES[team_sector_idx(team_id, team_colors)]


static func team_color_label(team_id: int, team_colors: Array) -> String:
	return TEAM_COLOR_LABELS[team_sector_idx(team_id, team_colors)]


static func team_color(team_id: int, team_colors: Array) -> Color:
	return TEAM_SECTOR_COLORS[team_sector_idx(team_id, team_colors)]

const KOTH_FALLBACK_SPOTS: Array[Vector2] = [
	Vector2(-2.3, 4.5),
	Vector2(28.0, -24.0),
	Vector2(-32.0, -20.0),
	Vector2(26.0, 32.0)
]


static func sanitize_mode(mode: String) -> String:
	var m: String = mode.strip_edges().to_lower()
	return m if MODES.has(m) else "ffa"


static func sanitize_match_length(ml: String) -> String:
	var v: String = ml.strip_edges().to_lower()
	if MATCH_LENGTHS.has(v):
		return v
	if v.ends_with("m"):
		var num_s: String = v.left(v.length() - 1)
		if num_s.is_valid_int():
			var mins: int = clampi(int(num_s), 0, 30)
			if mins == 0:
				return "off"
			return "%dm" % mins
	return "normal"


static func match_length_minutes(ml: String) -> int:
	return int(round(match_length_seconds(ml) / 60.0))


static func match_length_from_minutes(mins: int) -> String:
	var m: int = clampi(mins, 0, 30)
	if m == 0:
		return "off"
	if m == 2:
		return "short"
	if m == 5:
		return "normal"
	if m == 8:
		return "long"
	if m == 12:
		return "extended"
	return "%dm" % m


static func lobby_preset_config(preset_id: String) -> Dictionary:
	var key: String = preset_id.strip_edges().to_lower()
	if LOBBY_PRESETS.has(key):
		return LOBBY_PRESETS[key]
	return {}


static func detect_lobby_preset(state: Dictionary) -> String:
	var raw_ml: String = str(state.get("mlen", state.get("ml", "normal")))
	var ml_norm: String = match_length_from_minutes(match_length_minutes(raw_ml))
	var pfreq: String = str(state.get("pfreq", "normal")).strip_edges().to_lower()
	var mmap: bool = bool(state.get("mmap", true))
	var ff: bool = bool(state.get("ff", false))
	var rpad: bool = bool(state.get("rpad", false))
	var lay: int = int(state.get("lay", 0))
	var sd: bool = bool(state.get("sd", true))
	var check_ff: bool = true
	if state.has("mode"):
		var raw_mode: String = sanitize_mode(str(state.get("mode", "ffa")))
		var raw_tc: int = int(state.get("tc", 0 if raw_mode == "forge" else 2))
		check_ff = is_team_active(raw_mode, raw_tc)
	for pid in LOBBY_PRESET_ORDER:
		var cfg: Dictionary = LOBBY_PRESETS[pid]
		var cfg_ml_norm: String = match_length_from_minutes(match_length_minutes(str(cfg["match_length"])))
		if ml_norm == cfg_ml_norm \
			and pfreq == str(cfg["powerup_freq"]) \
			and mmap == bool(cfg["minimap_enabled"]) \
			and (not check_ff or ff == bool(cfg["friendly_fire"])) \
			and rpad == bool(cfg["repair_pads_enabled"]) \
			and lay == int(cfg["arena_layout"]) \
			and sd == bool(cfg["sudden_death_enabled"]):
			return pid
	return ""


static func score_target_slider_spec(mode: String, requested_teams: int = 2) -> Dictionary:
	match sanitize_mode(mode):
		"ffa":
			return {"min": 1, "max": 50, "step": 1, "default": 8}
		"forge":
			return {"min": 1, "max": 50, "step": 1, "default": 12 if requested_teams >= 2 else 8}
		"tdm":
			return {"min": 1, "max": 60, "step": 1, "default": 12}
		"instagib":
			return {"min": 1, "max": 40, "step": 1, "default": 7}
		"capture":
			return {"min": 15, "max": 180, "step": 5, "default": 60}
		"koth":
			return {"min": 15, "max": 180, "step": 5, "default": 45}
		"juggernaut":
			return {"min": 15, "max": 150, "step": 5, "default": 50}
		"ctf":
			return {"min": 1, "max": 10, "step": 1, "default": 3}
		"vip":
			return {"min": 1, "max": 10, "step": 1, "default": 3}
		"lts":
			return {"min": 1, "max": 10, "step": 1, "default": 3}
		"evolution":
			return {"min": 3, "max": TankClasses.CLASS_COUNT, "step": 1, "default": TankClasses.CLASS_COUNT}
	return {"min": 1, "max": 50, "step": 1, "default": 8}


static func sanitize_win_rule(wr: String) -> String:
	var v: String = wr.strip_edges().to_lower()
	return v if WIN_RULES.has(v) else "both"


static func win_rule_label(wr: String) -> String:
	return str(WIN_RULE_LABELS.get(sanitize_win_rule(wr), "TIME+SCORE"))


static func score_win_enabled(wr: String) -> bool:
	return sanitize_win_rule(wr) != "time"


static func time_limit_enabled(wr: String) -> bool:
	return sanitize_win_rule(wr) != "score"


static func is_time_limit_active(ml: String, wr: String = "both") -> bool:
	return sanitize_match_length(ml) != "off" and time_limit_enabled(wr)


static func is_score_target_active(custom_target: int = -1, wr: String = "both") -> bool:
	return custom_target != 0 and score_win_enabled(wr)


static func score_target_options(mode: String, requested_teams: int = 2) -> Array[int]:
	match sanitize_mode(mode):
		"ffa":
			return [0, 5, 10, 15, 25, 40]
		"forge":
			return [0, 8, 12, 18, 25, 40] if requested_teams >= 2 else [0, 6, 10, 15, 25, 40]
		"tdm":
			return [0, 8, 12, 20, 30, 50]
		"instagib":
			return [0, 5, 7, 12, 20, 30]
		"capture":
			return [0, 45, 60, 90, 120]
		"koth":
			return [0, 30, 45, 65, 90]
		"juggernaut":
			return [0, 35, 50, 75, 100]
		"ctf":
			return [0, 2, 3, 5, 7]
		"vip":
			return [0, 2, 3, 5]
		"lts":
			return [0, 2, 3, 5]
		"evolution":
			return [0, TankClasses.CLASS_COUNT]
	return [0, 5, 10, 15, 25]


static func score_target_unit(mode: String) -> String:
	match sanitize_mode(mode):
		"capture", "koth":
			return "s"
		"juggernaut":
			return "pts"
		"lts", "vip":
			return "R"
		"ctf":
			return "F"
		"evolution":
			return "CLS"
	return "K"


static func score_target_unit_long(mode: String) -> String:
	match sanitize_mode(mode):
		"capture", "koth":
			return "SEC HOLD"
		"juggernaut":
			return "POINTS"
		"lts", "vip":
			return "ROUNDS"
		"ctf":
			return "FLAGS"
		"evolution":
			return "CLASSES"
	return "KILLS"


static func effective_score_target(mode: String, ml: String = "normal", requested_teams: int = 2, custom_target: int = -1) -> float:
	if custom_target == 0:
		return 0.0
	if custom_target > 0:
		return float(custom_target)
	return score_target_for(mode, "normal" if sanitize_match_length(ml) == "off" else ml, requested_teams)


static func mode_preview_facts(mode: String) -> Dictionary:
	var m: String = sanitize_mode(mode)
	var min_p: int = min_players(m)
	var resp_s: float = respawn_seconds_for(m)
	var resp_txt: String = "1 life / round" if resp_s >= 900.0 else ("%ds cooldown" % int(round(resp_s)))
	var prep_s: int = int(round(prep_duration_for(m)))
	var prep_txt: String = ("%ds build phase" % prep_s) if m == "forge" else ("%ds countdown" % prep_s)
	var cls_txt: String = "Custom Upgrades" if m == "forge" else ("Auto-upgrade on kill" if m == "evolution" else "All 9 classes")
	var win_txt: String = "Time or Kill Target"
	match m:
		"evolution":
			win_txt = "Reach & kill with all 9 classes"
		"lts":
			win_txt = "Last survivor wins round"
		"koth":
			win_txt = "Hold moving hill for target sec"
		"juggernaut":
			win_txt = "Score points as or vs Boss"
		"capture":
			win_txt = "Hold center zone as a team"
		"ctf":
			win_txt = "Capture & return enemy Flag"
		"vip":
			win_txt = "Eliminate enemy crowned VIP"
		"tdm":
			win_txt = "Highest team kills wins"
	return {
		"title": mode_label(m),
		"short": mode_short(m),
		"desc": mode_desc(m),
		"min_players": "%d+ PLAYERS" % min_p,
		"win": win_txt,
		"respawn": resp_txt,
		"prep": prep_txt,
		"classes": cls_txt,
		"team_tag": "TEAM MODE" if is_team_mode(m) else "SOLO / FFA"
	}


static func prep_duration_for(mode: String) -> float:
	return PREP_FORGE_SECONDS if sanitize_mode(mode) == "forge" else PREP_STANDARD_SECONDS


static func respawn_seconds_for(mode: String) -> float:
	return float(RESPAWN_SECONDS_BY_MODE.get(sanitize_mode(mode), 4.0))


static func can_choose_class(mode: String, class_rule: String = "all") -> bool:
	var m: String = sanitize_mode(mode)
	if m == "forge" or m == "evolution":
		return false
	return sanitize_class_rule(class_rule) == "all"


static func score_target_for(mode: String, ml: String = "normal", requested_teams: int = 2) -> float:
	var m: String = sanitize_mode(mode)
	var l: String = sanitize_match_length(ml)
	var tier: int = 0 if l == "short" else (2 if l == "long" else 1)
	match m:
		"ffa":
			return float([5, 8, 12][tier])
		"forge":
			if requested_teams >= 2:
				return float([8, 12, 18][tier])
			return float([6, 8, 12][tier])
		"tdm":
			return float([8, 12, 18][tier])
		"instagib":
			return float([5, 7, 12][tier])
		"capture":
			return float([45.0, 60.0, 90.0][tier])
		"koth":
			return float([30.0, 45.0, 65.0][tier])
		"juggernaut":
			return float([35.0, 50.0, 75.0][tier])
		"ctf":
			return float([2, 3, 5][tier])
		"vip":
			return float([2, 3, 5][tier])
		"lts":
			return float([2, 3, 5][tier])
		"evolution":
			return float(TankClasses.CLASS_COUNT)
	return float([5, 8, 12][tier])


static func sanitize_class_rule(cr: String) -> String:
	var v: String = cr.strip_edges().to_lower()
	return v if CLASS_RULES.has(v) else "all"


static func match_length_seconds(ml: String) -> float:
	var s: String = sanitize_match_length(ml)
	if MATCH_LENGTH_SECONDS.has(s):
		return float(MATCH_LENGTH_SECONDS[s])
	if s.ends_with("m"):
		return float(int(s.left(s.length() - 1))) * 60.0
	return 300.0


static func match_length_label(ml: String) -> String:
	var s: String = sanitize_match_length(ml)
	if MATCH_LENGTH_LABELS.has(s):
		return str(MATCH_LENGTH_LABELS[s])
	if s.ends_with("m"):
		return s
	return "5m"


static func class_rule_label(cr: String) -> String:
	return str(CLASS_RULE_LABELS.get(sanitize_class_rule(cr), "ALL CLASSES"))


static func is_team_mode(mode: String) -> bool:
	return bool(MODE_META.get(mode, {}).get("team", false))


static func min_players(mode: String) -> int:
	return int(MODE_META.get(mode, {}).get("min", 2))


static func mode_label(mode: String) -> String:
	return str(MODE_META.get(mode, {}).get("label", "FREE FOR ALL"))


static func mode_short(mode: String) -> String:
	return str(MODE_META.get(mode, {}).get("short", "FFA"))


static func mode_desc(mode: String) -> String:
	return str(MODE_META.get(mode, {}).get("desc", ""))


static func forced_class_for_rule(class_rule: String, rng: RandomNumberGenerator, current_class: int) -> int:
	var cr: String = sanitize_class_rule(class_rule)
	if cr == "sniper":
		return TankClasses.CLASS_SNIPER
	if cr == "heavy":
		return TankClasses.CLASS_HEAVY
	if cr == "random":
		return rng.randi_range(0, TankClasses.CLASS_COUNT - 1) if rng != null else 0
	return TankClasses.clamp_class(current_class)


static func get_capture_zone_center(map_data: Dictionary) -> Vector2:
	for a in map_data.get("areas", []):
		if "soccer" in str(a.get("sport", "")).to_lower():
			var poly: PackedVector2Array = a.get("poly", PackedVector2Array())
			if poly.size() >= 3:
				var sum := Vector2.ZERO
				for pt in poly:
					sum += pt
				return sum / float(poly.size())
	return Vector2(-2.3, 4.5)


static func get_koth_spots(map_data: Dictionary) -> Array[Vector2]:
	var spots: Array[Vector2] = [get_capture_zone_center(map_data)]
	for a in map_data.get("areas", []):
		var sport: String = str(a.get("sport", "")).to_lower()
		if "soccer" in sport:
			continue
		var poly: PackedVector2Array = a.get("poly", PackedVector2Array())
		if poly.size() >= 3:
			var sum := Vector2.ZERO
			for pt in poly:
				sum += pt
			var c: Vector2 = sum / float(poly.size())
			var far_enough: bool = true
			for ex in spots:
				if ex.distance_to(c) < 18.0:
					far_enough = false
					break
			if far_enough:
				spots.append(c)
				if spots.size() >= 4:
					break
	var spawns: Array = map_data.get("spawns", [])
	for sp in spawns:
		if spots.size() >= 4:
			break
		var v := Vector2(sp)
		var ok: bool = true
		for ex in spots:
			if ex.distance_to(v) < 22.0:
				ok = false
				break
		if ok:
			spots.append(v)
	while spots.size() < 4:
		spots.append(KOTH_FALLBACK_SPOTS[spots.size() % KOTH_FALLBACK_SPOTS.size()])
	return spots


static func get_sector_plateau(map_data: Dictionary, sector_idx: int, kind: String = "upper") -> Dictionary:
	var gname: String = TEAM_SECTOR_GROUPS[clampi(sector_idx, 0, TEAM_SECTOR_GROUPS.size() - 1)]
	for pl in map_data.get("plateaus", []):
		if str(pl.get("group", "")).to_lower() == gname and str(pl.get("kind", "")).to_lower() == kind:
			return pl
	for pl in map_data.get("plateaus", []):
		if str(pl.get("group", "")).to_lower() == gname:
			return pl
	return {}


static func plateau_center(pl: Dictionary) -> Vector2:
	var poly: PackedVector2Array = pl.get("poly", PackedVector2Array())
	if poly.size() >= 3:
		var sum := Vector2.ZERO
		for pt in poly:
			sum += pt
		return sum / float(poly.size())
	var ab: Rect2 = pl.get("aabb", Rect2())
	return ab.get_center()


static func get_team_base_pos(map_data: Dictionary, team_id: int, team_colors: Array, kind: String = "upper") -> Vector2:
	var sec: int = team_sector_idx(team_id, team_colors)
	var pl: Dictionary = get_sector_plateau(map_data, sec, kind)
	if not pl.is_empty():
		return plateau_center(pl)
	var fallback_bases: Array[Vector2] = [
		Vector2(-25.1, -65.1),
		Vector2(20.3, -28.8),
		Vector2(19.9, 33.1),
		Vector2(-27.5, 67.2)
	]
	return fallback_bases[sec % fallback_bases.size()]


static func get_ctf_bases(map_data: Dictionary, team_colors: Array = DEFAULT_TEAM_COLORS) -> Dictionary:
	var has_plateaus: bool = not map_data.get("plateaus", []).is_empty()
	if has_plateaus:
		return {
			1: get_team_base_pos(map_data, 1, team_colors, "upper"),
			2: get_team_base_pos(map_data, 2, team_colors, "upper")
		}
	var spawns: Array = map_data.get("spawns", [])
	if spawns.size() >= 2:
		var best_a: Vector2 = Vector2(spawns[0])
		var best_b: Vector2 = Vector2(spawns[1])
		var best_d: float = -1.0
		for i in range(spawns.size()):
			for j in range(i + 1, spawns.size()):
				var d: float = Vector2(spawns[i]).distance_to(Vector2(spawns[j]))
				if d > best_d:
					best_d = d
					best_a = Vector2(spawns[i])
					best_b = Vector2(spawns[j])
		if best_a.x > best_b.x:
			var tmp: Vector2 = best_a
			best_a = best_b
			best_b = tmp
		return {1: best_a, 2: best_b}
	return {1: Vector2(-38.0, -18.0), 2: Vector2(38.0, 18.0)}


static func assign_team(host: Node, exclude_id: int = 0) -> int:
	var tc: int = effective_team_count(str(host.game_mode), int(host.team_count))
	if tc < 2:
		tc = 2
	var counts: Array[int] = []
	for _i in range(tc):
		counts.append(0)
	for id in host.players.keys():
		if int(id) == exclude_id:
			continue
		var tm: int = int(host.players[id].get("team", 0))
		if tm >= 1 and tm <= tc:
			counts[tm - 1] += 1
	var best_tm: int = 1
	var best_cnt: int = counts[0]
	for i in range(1, tc):
		if counts[i] < best_cnt:
			best_cnt = counts[i]
			best_tm = i + 1
	return best_tm


static func rebalance_teams(host: Node) -> void:
	if not is_team_active(str(host.game_mode), int(host.team_count)):
		for id in host.players.keys():
			host.players[id]["team"] = 0
		return
	var tc: int = effective_team_count(str(host.game_mode), int(host.team_count))
	var ids: Array = host.players.keys()
	ids.sort()
	var counts: Array[int] = []
	for _i in range(tc):
		counts.append(0)
	for id in ids:
		var tm: int = int(host.players[id].get("team", 0))
		if tm >= 1 and tm <= tc:
			counts[tm - 1] += 1
	for id in ids:
		var tm: int = int(host.players[id].get("team", 0))
		if tm < 1 or tm > tc:
			var best_i: int = 0
			for i in range(1, tc):
				if counts[i] < counts[best_i]:
					best_i = i
			host.players[id]["team"] = best_i + 1
			counts[best_i] += 1
	var non_empty: int = 0
	for c in counts:
		if c > 0:
			non_empty += 1
	if ids.size() >= 2 and non_empty < 2:
		var cur_tm: int = int(host.players[ids[ids.size() - 1]].get("team", 1))
		host.players[ids[ids.size() - 1]]["team"] = 2 if cur_tm == 1 else 1


static func are_hostile(host: Node, id_a: int, id_b: int, allow_ff: bool = false) -> bool:
	if id_a == id_b:
		return false
	var mode: String = str(host.game_mode)
	if mode == "juggernaut":
		var bid: int = int(host.boss_id)
		if bid != 0 and host.players.has(bid):
			return id_a == bid or id_b == bid
		return true
	if not is_team_active(mode, int(host.team_count)):
		return true
	if allow_ff and bool(host.friendly_fire):
		return true
	if not host.players.has(id_a) or not host.players.has(id_b):
		return true
	var ta: int = int(host.players[id_a].get("team", 0))
	var tb: int = int(host.players[id_b].get("team", 0))
	if ta <= 0 or tb <= 0:
		return true
	return ta != tb


static func is_same_team(host: Node, id_a: int, id_b: int) -> bool:
	if id_a == id_b:
		return true
	var mode: String = str(host.game_mode)
	if mode == "juggernaut":
		var bid: int = int(host.boss_id)
		return bid != 0 and id_a != bid and id_b != bid
	if not is_team_active(mode, int(host.team_count)):
		return false
	if not host.players.has(id_a) or not host.players.has(id_b):
		return false
	var ta: int = int(host.players[id_a].get("team", 0))
	var tb: int = int(host.players[id_b].get("team", 0))
	return ta > 0 and ta == tb


static func init_round_mode_state(host: Node) -> void:
	var mode: String = str(host.game_mode)
	host.sudden_death_active = false
	host.sd_contenders.clear()
	host.lts_round_timer = 0.0
	host.lts_ring_radius = LTS_START_RADIUS
	host.lts_round_pause = 0.0
	host.vip_round_pause = 0.0
	host.koth_timer = KOTH_ROTATE_SECONDS
	host.koth_spot_idx = 0
	host.koth_warned = false
	var kspots: Array[Vector2] = get_koth_spots(host.map_data)
	host.koth_next_spot = kspots[1 % kspots.size()] if not kspots.is_empty() else get_capture_zone_center(host.map_data)
	host.boss_id = 0
	host.vip_ids = {1: 0, 2: 0}
	host.ctf_cores = {}
	host.mvp_awards.clear()
	host.supply_drop = {}
	host.supply_drop_next_t = maxf(35.0, match_length_seconds(str(host.match_length)) * 0.5)

	if mode == "capture" or mode == "koth":
		host.capture_zone_pos = get_capture_zone_center(host.map_data)
		host.capture_owner = 0
	elif mode == "lts":
		host.capture_zone_pos = kspots[host.bubble_rng.randi_range(0, kspots.size() - 1)] if not kspots.is_empty() else get_capture_zone_center(host.map_data)
		host.capture_owner = 0

	if mode == "juggernaut" and not host.players.is_empty():
		var ids: Array = host.players.keys()
		var pick: int = int(ids[host.bubble_rng.randi_range(0, ids.size() - 1)])
		_promote_boss(host, pick, true)

	if mode == "ctf":
		var bases: Dictionary = get_ctf_bases(host.map_data, host.team_colors)
		for tm in [1, 2]:
			var bp: Vector2 = Vector2(bases[tm])
			host.ctf_cores[tm] = {"home": bp, "pos": bp, "carrier": 0, "drop_t": 0.0}

	if mode == "vip":
		_pick_vips(host, true)


static func _promote_boss(host: Node, new_boss_id: int, announce: bool = true) -> void:
	var old_boss: int = int(host.boss_id)
	if old_boss != 0 and old_boss != new_boss_id and host.players.has(old_boss):
		var os: Dictionary = host.players[old_boss]
		var omax: int = TankClasses.max_hp(int(os.get("class_idx", 0)))
		os["max_hp"] = omax
		os["hp"] = mini(int(os["hp"]), omax)
	host.boss_id = new_boss_id
	if host.players.has(new_boss_id):
		var bs: Dictionary = host.players[new_boss_id]
		var bmax: int = int(round(float(TankClasses.max_hp(int(bs.get("class_idx", 0)))) * 3.0))
		bs["max_hp"] = bmax
		bs["hp"] = bmax
		bs["shield"] = maxf(float(bs.get("shield", 0.0)), 2.5)
		if announce:
			host._room_feed_event("BOSS: %s is the new Juggernaut!" % str(bs.get("name", "Player")), "ffd859")


static func _pick_vips(host: Node, announce: bool = true) -> void:
	for tm in [1, 2]:
		var prev_vip: int = int(host.vip_ids.get(tm, 0))
		var members: Array[int] = []
		for id in host.players.keys():
			if int(host.players[id].get("team", 0)) == tm:
				members.append(int(id))
		members.sort()
		if members.is_empty():
			host.vip_ids[tm] = 0
			continue
		var next_vip: int = members[0]
		if prev_vip != 0 and members.size() > 1:
			var idx: int = members.find(prev_vip)
			if idx != -1:
				next_vip = members[(idx + 1) % members.size()]
		host.vip_ids[tm] = next_vip
		for mid in members:
			var ms: Dictionary = host.players[mid]
			var base_hp: int = TankClasses.max_hp(int(ms.get("class_idx", 0)))
			if mid == next_vip:
				var vhp: int = int(round(float(base_hp) * 2.2))
				ms["max_hp"] = vhp
				ms["hp"] = vhp
			else:
				ms["max_hp"] = base_hp
				ms["hp"] = base_hp
	if announce:
		var bn: String = str(host.players.get(int(host.vip_ids.get(1, 0)), {}).get("name", "?"))
		var rn: String = str(host.players.get(int(host.vip_ids.get(2, 0)), {}).get("name", "?"))
		var t1n: String = team_sector_name(1, host.team_colors)
		var t2n: String = team_sector_name(2, host.team_colors)
		host._room_feed_event("VIPs: %s %s vs %s %s" % [t1n, bn, t2n, rn], "ffd859")


static func on_kill(host: Node, killer_id: int, victim_id: int = 0) -> bool:
	if not host.players.has(killer_id):
		return false
	var mode: String = str(host.game_mode)
	var killer: Dictionary = host.players[killer_id]

	# Sudden Death: any hostile kill among tied contenders wins immediately!
	if bool(host.sudden_death_active):
		if is_team_active(mode, int(host.team_count)):
			var tm_sd: int = int(killer.get("team", 0))
			if tm_sd >= 1 and tm_sd <= MAX_TEAMS and (host.sd_contenders.is_empty() or host.sd_contenders.has(tm_sd)):
				host._finish_match(team_win_id(tm_sd))
				return true
		elif host.sd_contenders.is_empty() or host.sd_contenders.has(killer_id):
			host._finish_match(killer_id)
			return true

	# Friendly fire kill does not award points
	if victim_id != 0 and is_same_team(host, killer_id, victim_id):
		return false

	var stgt_val: int = int(host.score_target) if host.get("score_target") != null else -1
	var allow_score_win: bool = is_score_target_active(stgt_val, str(host.win_rule))
	var target_score: int = int(round(effective_score_target(mode, str(host.match_length), int(host.team_count), stgt_val)))

	if mode == "forge":
		if is_team_active(mode, int(host.team_count)):
			var ftm: int = int(killer.get("team", 0))
			if ftm >= 1 and ftm <= MAX_TEAMS:
				host.team_scores[ftm] = float(host.team_scores.get(ftm, 0.0)) + 1.0
				if allow_score_win and int(host.team_scores[ftm]) >= target_score:
					host._finish_match(team_win_id(ftm))
					return true
			return false
		if allow_score_win and int(killer["kills"]) >= target_score:
			host._finish_match(killer_id)
			return true
		return false

	if mode == "tdm":
		var tm: int = int(killer.get("team", 0))
		if tm >= 1 and tm <= MAX_TEAMS:
			host.team_scores[tm] = float(host.team_scores.get(tm, 0.0)) + 1.0
			if allow_score_win and int(host.team_scores[tm]) >= target_score:
				host._finish_match(team_win_id(tm))
				return true
		return false

	if mode == "capture" or mode == "koth" or mode == "ctf":
		# Drop CTF flag if victim was carrying one
		if mode == "ctf" and victim_id != 0:
			drop_ctf_core_for(host, victim_id)
		return false

	if mode == "evolution":
		var cur_cls: int = int(killer.get("class_idx", 0))
		var next_cls: int = cur_cls + 1
		if next_cls >= TankClasses.CLASS_COUNT:
			host._finish_match(killer_id)
			return true
		killer["class_idx"] = next_cls
		killer["pending_class_idx"] = next_cls
		var old_max: int = maxi(1, int(killer.get("max_hp", TankClasses.max_hp(cur_cls))))
		var hp_ratio: float = clampf(float(killer["hp"]) / float(old_max), 0.0, 1.0)
		var new_max: int = TankClasses.max_hp(next_cls)
		killer["max_hp"] = new_max
		killer["hp"] = clampi(int(round(float(new_max) * hp_ratio)), 1, new_max)
		host._room_feed_event("%s evolved to %s (%d/%d)!" % [
			str(killer.get("name", "Player")), TankClasses.class_name_str(next_cls),
			next_cls + 1, TankClasses.CLASS_COUNT
		], "74f2ce")
		return false

	if mode == "instagib":
		if allow_score_win and int(killer["kills"]) >= target_score:
			host._finish_match(killer_id)
			return true
		return false

	if mode == "juggernaut":
		if killer_id == int(host.boss_id):
			killer["mode_pts"] = float(killer.get("mode_pts", 0.0)) + 4.0
			if allow_score_win and float(killer["mode_pts"]) >= float(target_score):
				host._finish_match(killer_id)
				return true
		elif victim_id == int(host.boss_id):
			killer["mode_pts"] = float(killer.get("mode_pts", 0.0)) + 5.0
			_promote_boss(host, killer_id, true)
			if allow_score_win and float(killer["mode_pts"]) >= float(target_score):
				host._finish_match(killer_id)
				return true
		return false

	if mode == "vip":
		if victim_id != 0 and float(host.vip_round_pause) <= 0.0:
			var vtm: int = int(host.players.get(victim_id, {}).get("team", 0))
			if (vtm == 1 or vtm == 2) and int(host.vip_ids.get(vtm, 0)) == victim_id:
				var win_tm: int = 2 if vtm == 1 else 1
				host.team_scores[win_tm] = float(host.team_scores.get(win_tm, 0.0)) + 1.0
				host._room_feed_event("%s eliminated the VIP! (%d - %d)" % [
					team_sector_name(win_tm, host.team_colors),
					int(host.team_scores[1]), int(host.team_scores[2])
				], "ffd859")
				if allow_score_win and int(host.team_scores[win_tm]) >= target_score:
					host._finish_match(team_win_id(win_tm))
					return true
				host.vip_round_pause = 2.4
		return false

	if mode == "lts":
		# Handled in update_mode_tick when <= 1 tank remains alive.
		return false

	if allow_score_win and int(killer["kills"]) >= target_score:
		host._finish_match(killer_id)
		return true
	return false


static func drop_ctf_core_for(host: Node, carrier_id: int) -> void:
	for tm in host.ctf_cores.keys():
		var c: Dictionary = host.ctf_cores[tm]
		if int(c.get("carrier", 0)) == carrier_id:
			c["carrier"] = 0
			c["drop_t"] = CTF_DROP_RETURN_SECONDS
			if host.players.has(carrier_id):
				c["pos"] = Vector2(host.players[carrier_id]["p"])
			host._room_feed_event("%s Flag dropped!" % team_sector_name(int(tm), host.team_colors), "ffcf70")


static func _reset_sub_round(host: Node) -> void:
	host.shells.clear()
	host.mines.clear()
	host.lts_round_timer = 0.0
	host.lts_ring_radius = LTS_START_RADIUS
	host.lts_round_pause = 0.0
	host.vip_round_pause = 0.0
	if str(host.game_mode) == "lts":
		var kspots: Array[Vector2] = get_koth_spots(host.map_data)
		if not kspots.is_empty():
			host.capture_zone_pos = kspots[host.bubble_rng.randi_range(0, kspots.size() - 1)]
	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		var mhp: int = int(s.get("max_hp", TankClasses.max_hp(int(s.get("class_idx", 0)))))
		s["hp"] = mhp
		s["respawn"] = 0.0
		s["shield"] = host.SPAWN_PROTECTION
		s["cd"] = 0.0
		s["dash_t"] = 0.0
		s["dash_cd"] = 0.0
	host._place_all_players_for_round_start()
	host.prep_timer = PREP_STANDARD_SECONDS
	host.prep_ready.clear()


static func update_mode_tick(host: Node, delta: float) -> void:
	if not host.active_match or host.finished_match:
		host.capture_owner = 0
		return
	var mode: String = str(host.game_mode)

	if mode == "capture":
		update_capture_zone(host, delta)
	elif mode == "koth":
		_update_koth(host, delta)
	elif mode == "lts":
		_update_lts(host, delta)
	elif mode == "juggernaut":
		_update_juggernaut(host, delta)
	elif mode == "ctf":
		_update_ctf(host, delta)
	elif mode == "vip":
		_update_vip(host, delta)

	# Mid-match Supply Drop event (all modes)
	_update_supply_drop(host, delta)


static func update_capture_zone(host: Node, delta: float) -> void:
	var center: Vector2 = host.capture_zone_pos
	var r_sq: float = CAPTURE_RADIUS * CAPTURE_RADIUS
	var team_counts: Dictionary = {}
	var in_ids: Array[int] = []
	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		if int(s["hp"]) <= 0:
			continue
		if Vector2(s["p"]).distance_squared_to(center) <= r_sq:
			in_ids.append(int(id))
			var tm: int = int(s.get("team", 0))
			if tm >= 1 and tm <= MAX_TEAMS:
				team_counts[tm] = int(team_counts.get(tm, 0)) + 1
	if team_counts.size() > 1:
		host.capture_owner = -1
	elif team_counts.size() == 1:
		var cap_tm: int = int(team_counts.keys()[0])
		var cap_n: int = int(team_counts[cap_tm])
		host.capture_owner = cap_tm
		for pid in in_ids:
			host.players[pid]["zone_t"] = float(host.players[pid].get("zone_t", 0.0)) + delta
		var stgt_c: int = int(host.score_target) if host.get("score_target") != null else -1
		var cap_goal: float = effective_score_target("capture", str(host.match_length), int(host.team_count), stgt_c)
		var allow_win: bool = is_score_target_active(stgt_c, str(host.win_rule))
		var next_sc: float = float(host.team_scores.get(cap_tm, 0.0)) + delta * (1.0 + 0.25 * float(cap_n - 1))
		host.team_scores[cap_tm] = minf(cap_goal, next_sc) if allow_win else next_sc
		if allow_win and float(host.team_scores[cap_tm]) >= cap_goal:
			host._finish_match(team_win_id(cap_tm))
	else:
		host.capture_owner = 0


static func _update_koth(host: Node, delta: float) -> void:
	var spots: Array[Vector2] = get_koth_spots(host.map_data)
	var next_idx: int = (int(host.koth_spot_idx) + 1) % spots.size()
	host.koth_next_spot = spots[next_idx]
	host.koth_timer = float(host.koth_timer) - delta
	if host.koth_timer <= 5.0 and host.koth_timer > 0.0 and not bool(host.koth_warned):
		host.koth_warned = true
		host._room_feed_event("NEXT HILL IN 5s! Check minimap!", "ffd859")
	if host.koth_timer <= 0.0:
		host.koth_spot_idx = next_idx
		host.capture_zone_pos = spots[host.koth_spot_idx]
		host.koth_next_spot = spots[(host.koth_spot_idx + 1) % spots.size()]
		host.koth_timer = KOTH_ROTATE_SECONDS
		host.koth_warned = false
		host._room_feed_event("HILL MOVED! Push the new zone!", "ffd859")

	var center: Vector2 = host.capture_zone_pos
	var r_sq: float = CAPTURE_RADIUS * CAPTURE_RADIUS
	var inside: Array[int] = []
	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		if int(s["hp"]) <= 0:
			continue
		if Vector2(s["p"]).distance_squared_to(center) <= r_sq:
			inside.append(int(id))
	if inside.size() == 1:
		var holder: int = inside[0]
		host.capture_owner = holder
		var hs: Dictionary = host.players[holder]
		var stgt_k: int = int(host.score_target) if host.get("score_target") != null else -1
		var koth_goal: float = effective_score_target("koth", str(host.match_length), int(host.team_count), stgt_k)
		var allow_win: bool = is_score_target_active(stgt_k, str(host.win_rule))
		var next_pts: float = float(hs.get("mode_pts", 0.0)) + delta
		hs["mode_pts"] = minf(koth_goal, next_pts) if allow_win else next_pts
		hs["zone_t"] = float(hs.get("zone_t", 0.0)) + delta
		if allow_win and float(hs["mode_pts"]) >= koth_goal:
			host._finish_match(holder)
	elif inside.size() > 1:
		host.capture_owner = -1
	else:
		host.capture_owner = 0


static func _update_lts(host: Node, delta: float) -> void:
	if float(host.lts_round_pause) > 0.0:
		host.lts_round_pause = maxf(0.0, float(host.lts_round_pause) - delta)
		if host.lts_round_pause <= 0.0:
			_reset_sub_round(host)
		return

	host.lts_round_timer = float(host.lts_round_timer) + delta
	if host.lts_round_timer > LTS_SHRINK_DELAY:
		host.lts_ring_radius = maxf(LTS_MIN_RADIUS, float(host.lts_ring_radius) - LTS_SHRINK_SPEED * delta)
		# Apply zone damage to tanks outside the safe circle
		var center: Vector2 = host.capture_zone_pos
		var r_sq: float = float(host.lts_ring_radius) * float(host.lts_ring_radius)
		for id in host.players.keys():
			var s: Dictionary = host.players[id]
			if int(s["hp"]) <= 0:
				continue
			if Vector2(s["p"]).distance_squared_to(center) > r_sq:
				var acc: float = float(s.get("storm_acc", 0.0)) + delta * 10.0
				var dmg: int = int(floor(acc))
				s["storm_acc"] = acc - float(dmg)
				if dmg > 0:
					s["hp"] = maxi(0, int(s["hp"]) - dmg)
					if int(s["hp"]) <= 0:
						s["deaths"] = int(s["deaths"]) + 1
						s["respawn"] = 999.0
						host._room_feed_event("%s eliminated by the Storm!" % str(s.get("name", "Player")), "ff7563")

	var alive: Array[int] = []
	for id in host.players.keys():
		if int(host.players[id]["hp"]) > 0:
			alive.append(int(id))
	if host.players.size() >= 2 and alive.size() <= 1:
		var stgt_l: int = int(host.score_target) if host.get("score_target") != null else -1
		var lts_goal: int = int(round(effective_score_target("lts", str(host.match_length), int(host.team_count), stgt_l)))
		var allow_win: bool = is_score_target_active(stgt_l, str(host.win_rule))
		if alive.size() == 1:
			var wid: int = alive[0]
			var ws: Dictionary = host.players[wid]
			ws["mode_pts"] = float(ws.get("mode_pts", 0.0)) + 1.0
			var rw: int = int(ws["mode_pts"])
			host._room_feed_event("%s wins the round! (%d/%d)" % [str(ws.get("name", "Player")), rw, lts_goal], "ffd859")
			if allow_win and rw >= lts_goal:
				host._finish_match(wid)
				return
		else:
			host._room_feed_event("Round draw! Next round starting...", "ffcf70")
		host.lts_round_pause = 2.4


static func _update_juggernaut(host: Node, delta: float) -> void:
	if int(host.boss_id) == 0 or not host.players.has(int(host.boss_id)):
		if not host.players.is_empty():
			var ids: Array = host.players.keys()
			_promote_boss(host, int(ids[0]), true)
		return
	var bs: Dictionary = host.players[int(host.boss_id)]
	if int(bs["hp"]) > 0:
		var stgt_b: int = int(host.score_target) if host.get("score_target") != null else -1
		var boss_goal: float = effective_score_target("juggernaut", str(host.match_length), int(host.team_count), stgt_b)
		var allow_win: bool = is_score_target_active(stgt_b, str(host.win_rule))
		var next_pts: float = float(bs.get("mode_pts", 0.0)) + delta * 1.2
		bs["mode_pts"] = minf(boss_goal, next_pts) if allow_win else next_pts
		if allow_win and float(bs["mode_pts"]) >= boss_goal:
			host._finish_match(int(host.boss_id))


static func _update_ctf(host: Node, delta: float) -> void:
	if host.ctf_cores.is_empty():
		var bases: Dictionary = get_ctf_bases(host.map_data, host.team_colors)
		for tm in [1, 2]:
			var bp: Vector2 = Vector2(bases[tm])
			host.ctf_cores[tm] = {"home": bp, "pos": bp, "carrier": 0, "drop_t": 0.0}

	var stgt_f: int = int(host.score_target) if host.get("score_target") != null else -1
	var ctf_goal: int = int(round(effective_score_target("ctf", str(host.match_length), int(host.team_count), stgt_f)))
	var allow_win: bool = is_score_target_active(stgt_f, str(host.win_rule))

	for tm in [1, 2]:
		var core: Dictionary = host.ctf_cores[tm]
		var carrier: int = int(core.get("carrier", 0))
		if carrier != 0:
			if not host.players.has(carrier) or int(host.players[carrier]["hp"]) <= 0:
				drop_ctf_core_for(host, carrier)
				continue
			var cs: Dictionary = host.players[carrier]
			var cp: Vector2 = Vector2(cs["p"])
			core["pos"] = cp
			var carrier_tm: int = int(cs.get("team", 0))
			if carrier_tm == 1 or carrier_tm == 2:
				var own_home: Vector2 = Vector2(host.ctf_cores[carrier_tm]["home"])
				if cp.distance_to(own_home) <= CTF_SCORE_RADIUS:
					core["carrier"] = 0
					core["pos"] = Vector2(core["home"])
					core["drop_t"] = 0.0
					host.team_scores[carrier_tm] = float(host.team_scores.get(carrier_tm, 0.0)) + 1.0
					cs["captures"] = int(cs.get("captures", 0)) + 1
					host._room_feed_event("%s captured the Flag! (%d - %d)" % [
						str(cs.get("name", "Player")), int(host.team_scores[1]), int(host.team_scores[2])
					], "74f2ce")
					if allow_win and int(host.team_scores[carrier_tm]) >= ctf_goal:
						host._finish_match(team_win_id(carrier_tm))
						return
		else:
			# Dropped flag auto-return timer
			var cp2: Vector2 = Vector2(core["pos"])
			var home: Vector2 = Vector2(core["home"])
			if cp2.distance_to(home) > 0.5:
				core["drop_t"] = maxf(0.0, float(core.get("drop_t", 0.0)) - delta)
				if float(core["drop_t"]) <= 0.0:
					core["pos"] = home
					host._room_feed_event("%s Flag returned to base." % team_sector_name(tm, host.team_colors), "7fd9ff")
					cp2 = home
			# Check player touch: enemy steals, ally returns dropped flag
			for id in host.players.keys():
				var ps: Dictionary = host.players[id]
				if int(ps["hp"]) <= 0:
					continue
				if Vector2(ps["p"]).distance_to(cp2) > CTF_PICKUP_RADIUS:
					continue
				var ptm: int = int(ps.get("team", 0))
				if ptm == tm and cp2.distance_to(home) > 0.5:
					core["pos"] = home
					core["drop_t"] = 0.0
					host._room_feed_event("%s returned the %s Flag!" % [str(ps.get("name", "Player")), team_sector_name(tm, host.team_colors)], "7fd9ff")
					break
				elif ptm != tm and (ptm == 1 or ptm == 2):
					core["carrier"] = int(id)
					core["drop_t"] = 0.0
					host._room_feed_event("%s stole the %s Flag!" % [str(ps.get("name", "Player")), team_sector_name(tm, host.team_colors)], "ffd859")
					break


static func _update_vip(host: Node, delta: float) -> void:
	if float(host.vip_round_pause) > 0.0:
		host.vip_round_pause = maxf(0.0, float(host.vip_round_pause) - delta)
		if host.vip_round_pause <= 0.0:
			_pick_vips(host, true)
			_reset_sub_round(host)
		return
	for tm in [1, 2]:
		var vid: int = int(host.vip_ids.get(tm, 0))
		if vid == 0 or not host.players.has(vid):
			_pick_vips(host, false)
			return


static func _update_supply_drop(host: Node, delta: float) -> void:
	if str(host.powerup_freq) == "off":
		host.supply_drop = {}
		return
	var sd: Dictionary = host.supply_drop
	if sd.is_empty():
		host.supply_drop_next_t = float(host.supply_drop_next_t) - delta
		if host.supply_drop_next_t <= 0.0:
			var spots: Array[Vector2] = get_koth_spots(host.map_data)
			var pick: Vector2 = spots[host.bubble_rng.randi_range(0, spots.size() - 1)]
			host.supply_drop = {"pos": pick, "state": "incoming", "timer": 5.0}
			host.supply_drop_next_t = 95.0
			host._room_feed_event("SUPPLY DROP INCOMING! Check minimap!", "ffd859")
		return
	var state: String = str(sd.get("state", ""))
	if state == "incoming":
		sd["timer"] = float(sd.get("timer", 0.0)) - delta
		if float(sd["timer"]) <= 0.0:
			sd["state"] = "active"
			sd["timer"] = 30.0
			host._room_feed_event("GOLDEN SUPPLY CRATE LANDED!", "ffd859")
	elif state == "active":
		sd["timer"] = float(sd.get("timer", 0.0)) - delta
		var pos: Vector2 = Vector2(sd["pos"])
		for id in host.players.keys():
			var s: Dictionary = host.players[id]
			if int(s["hp"]) <= 0:
				continue
			if Vector2(s["p"]).distance_to(pos) <= 2.4:
				var mhp: int = int(s.get("max_hp", TankClasses.max_hp(int(s.get("class_idx", 0)))))
				s["hp"] = mhp
				s["shield"] = maxf(float(s.get("shield", 0.0)), 6.0)
				s["fx"] = "overdrive"
				s["fx_t"] = maxf(float(s.get("fx_t", 0.0)), 9.0)
				var up_bonus: int = UpgradeSystem.on_supply_drop(host, int(id))
				var bonus_txt: String = " (+%d UP!)" % up_bonus if up_bonus > 0 else ""
				host._room_feed_event("%s claimed the SUPPLY DROP! (Full HP + Shield + Overdrive%s)" % [str(s.get("name", "Player")), bonus_txt], "ffd859")
				host.supply_drop = {}
				return
		if float(sd["timer"]) <= 0.0:
			host.supply_drop = {}


static func compute_mvp_awards(host: Node) -> Array[Dictionary]:
	var awards: Array[Dictionary] = []
	if host.players.is_empty():
		return awards
	var best_streak_id: int = 0
	var best_streak: int = 1
	var best_dist_id: int = 0
	var best_dist: float = 12.0
	var best_zone_id: int = 0
	var best_zone: float = 5.0
	var best_cap_id: int = 0
	var best_cap: int = 0
	var survivor_id: int = 0
	var survivor_deaths: int = 999

	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		var st: int = int(s.get("best_streak", 0))
		if st > best_streak:
			best_streak = st
			best_streak_id = int(id)
		var ld: float = float(s.get("longest_kill_m", 0.0))
		if ld > best_dist:
			best_dist = ld
			best_dist_id = int(id)
		var zt: float = float(s.get("zone_t", 0.0))
		if zt > best_zone:
			best_zone = zt
			best_zone_id = int(id)
		var cp: int = int(s.get("captures", 0))
		if cp > best_cap:
			best_cap = cp
			best_cap_id = int(id)
		var dths: int = int(s.get("deaths", 0))
		if dths < survivor_deaths and (int(s.get("kills", 0)) > 0 or float(s.get("mode_pts", 0.0)) > 0.0):
			survivor_deaths = dths
			survivor_id = int(id)

	if best_streak_id != 0:
		awards.append({"title": "UNSTOPPABLE", "name": str(host.players[best_streak_id].get("name", "?")), "val": "%d streak" % best_streak})
	if best_dist_id != 0:
		awards.append({"title": "SHARPSHOOTER", "name": str(host.players[best_dist_id].get("name", "?")), "val": "%.0fm shot" % best_dist})
	if best_cap_id != 0:
		awards.append({"title": "FLAG RUNNER", "name": str(host.players[best_cap_id].get("name", "?")), "val": "%d caps" % best_cap})
	elif best_zone_id != 0:
		awards.append({"title": "ZONE HERO", "name": str(host.players[best_zone_id].get("name", "?")), "val": "%.0fs held" % best_zone})
	elif survivor_id != 0 and awards.size() < 3:
		awards.append({"title": "SURVIVOR", "name": str(host.players[survivor_id].get("name", "?")), "val": "%d deaths" % survivor_deaths})
	return awards.slice(0, 3)


static func get_tied_leaders(host: Node) -> Array[int]:
	var mode: String = str(host.game_mode)
	var leaders: Array[int] = []
	if is_team_active(mode, int(host.team_count)):
		var tc: int = effective_team_count(mode, int(host.team_count))
		var best_sc: float = -1.0
		for tm in range(1, tc + 1):
			var sc: float = float(host.team_scores.get(tm, 0.0))
			if sc > best_sc + 0.05:
				best_sc = sc
				leaders = [tm]
			elif absf(sc - best_sc) <= 0.05:
				leaders.append(tm)
		return leaders
	var best: float = -1.0
	var use_pts: bool = mode in ["koth", "lts", "juggernaut"]
	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		var score: float = float(s.get("mode_pts", 0.0)) if use_pts else (float(s.get("class_idx", 0)) if mode == "evolution" else float(s.get("kills", 0)))
		if score > best + 0.01:
			best = score
			leaders = [int(id)]
		elif absf(score - best) <= 0.01:
			leaders.append(int(id))
	return leaders


static func finish_time_limit(host: Node) -> int:
	var leaders: Array[int] = get_tied_leaders(host)
	if leaders.size() != 1:
		return 0
	if is_team_active(str(host.game_mode), int(host.team_count)):
		return team_win_id(leaders[0])
	return leaders[0]


static func try_trigger_sudden_death(host: Node) -> bool:
	if not bool(host.sudden_death_enabled) or bool(host.sudden_death_active):
		return false
	var leaders: Array[int] = get_tied_leaders(host)
	if leaders.size() < 2:
		return false
	host.sudden_death_active = true
	host.sd_contenders = leaders
	host.shells.clear()
	host.mines.clear()
	var is_tm: bool = is_team_active(str(host.game_mode), int(host.team_count))
	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		var in_sd: bool = leaders.has(int(s.get("team", 0))) if is_tm else leaders.has(int(id))
		if in_sd:
			s["hp"] = 1
			s["es"] = 0.0
			s["respawn"] = 0.0
			s["shield"] = 1.2
			s["cd"] = 0.0
		else:
			s["hp"] = 0
			s["es"] = 0.0
			s["respawn"] = 999.0
	host._room_feed_event("SUDDEN DEATH! Tied leaders at 1 HP — next kill wins!", "ff5c5c")
	return true
