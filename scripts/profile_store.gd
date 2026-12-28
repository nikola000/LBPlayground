extends RefCounted
## Persistent local player career statistics (user://profile_stats.cfg).
## No login/account required — tracks kills, deaths, K/D, wins, best streak, damage, and favorite tank.

const TankClasses = preload("res://scripts/tank_classes.gd")
const ProgressionSystem = preload("res://scripts/progression_system.gd")
const PROFILE_PATH: String = "user://profile_stats.cfg"
const PROFILE_SCHEMA_VERSION: int = 2
const MAX_RECENT_MATCHES: int = 5


static func default_stats() -> Dictionary:
	return {
		"total_kills": 0,
		"total_deaths": 0,
		"matches_played": 0,
		"matches_won": 0,
		"best_streak": 0,
		"total_dmg": 0,
		"class_kills": {},
		"recent_matches": []
	}


static func _sanitize_recent_matches(raw: Variant) -> Array:
	var out: Array = []
	if not (raw is Array):
		return out
	for entry in raw:
		if not (entry is Dictionary):
			continue
		out.append({
			"mode": str(entry.get("mode", "ffa")).left(16),
			"class_idx": TankClasses.clamp_class(int(entry.get("class_idx", 0))),
			"won": bool(entry.get("won", false)),
			"kills": maxi(0, int(entry.get("kills", 0))),
			"deaths": maxi(0, int(entry.get("deaths", 0))),
			"dmg": maxi(0, int(entry.get("dmg", 0))),
			"xp": maxi(0, int(entry.get("xp", 0)))
		})
		if out.size() >= MAX_RECENT_MATCHES:
			break
	return out


static func load_profile(host: Node, path_override: String = "") -> Dictionary:
	var stats: Dictionary = default_stats()
	var use_path: String = path_override if not path_override.is_empty() else PROFILE_PATH
	if path_override.is_empty() and (host.is_dedicated or DisplayServer.get_name() == "headless"):
		host.profile_stats = stats
		return stats
	var cfg := ConfigFile.new()
	if cfg.load(use_path) == OK:
		stats["total_kills"] = maxi(0, int(cfg.get_value("stats", "total_kills", 0)))
		stats["total_deaths"] = maxi(0, int(cfg.get_value("stats", "total_deaths", 0)))
		stats["matches_played"] = maxi(0, int(cfg.get_value("stats", "matches_played", 0)))
		stats["matches_won"] = maxi(0, int(cfg.get_value("stats", "matches_won", 0)))
		stats["best_streak"] = maxi(0, int(cfg.get_value("stats", "best_streak", 0)))
		stats["total_dmg"] = maxi(0, int(cfg.get_value("stats", "total_dmg", 0)))
		var raw_ck: Variant = cfg.get_value("stats", "class_kills", {})
		var clean_ck: Dictionary = {}
		if raw_ck is Dictionary:
			for k in raw_ck.keys():
				var kv: int = maxi(0, int(raw_ck[k]))
				if kv > 0:
					clean_ck[str(k)] = kv
		stats["class_kills"] = clean_ck
		stats["recent_matches"] = _sanitize_recent_matches(cfg.get_value("stats", "recent_matches", []))
	host.profile_stats = stats
	return stats


static func save_profile(host: Node, path_override: String = "") -> void:
	var use_path: String = path_override if not path_override.is_empty() else PROFILE_PATH
	if path_override.is_empty() and (host.is_dedicated or DisplayServer.get_name() == "headless"):
		return
	var stats: Dictionary = host.profile_stats if host.profile_stats is Dictionary else default_stats()
	var cfg := ConfigFile.new()
	cfg.set_value("meta", "version", PROFILE_SCHEMA_VERSION)
	cfg.set_value("stats", "total_kills", int(stats.get("total_kills", 0)))
	cfg.set_value("stats", "total_deaths", int(stats.get("total_deaths", 0)))
	cfg.set_value("stats", "matches_played", int(stats.get("matches_played", 0)))
	cfg.set_value("stats", "matches_won", int(stats.get("matches_won", 0)))
	cfg.set_value("stats", "best_streak", int(stats.get("best_streak", 0)))
	cfg.set_value("stats", "total_dmg", int(stats.get("total_dmg", 0)))
	cfg.set_value("stats", "class_kills", stats.get("class_kills", {}))
	cfg.set_value("stats", "recent_matches", _sanitize_recent_matches(stats.get("recent_matches", [])))
	cfg.save(use_path)


static func reset_profile(host: Node, path_override: String = "") -> void:
	host.profile_stats = default_stats()
	save_profile(host, path_override)


static func record_combat_deltas(host: Node, kills_delta: int, deaths_delta: int, dmg_delta: int, class_idx: int, current_streak: int, path_override: String = "") -> bool:
	var changed: bool = false
	var stats: Dictionary = host.profile_stats
	if stats.is_empty():
		stats = default_stats()
		host.profile_stats = stats
	if kills_delta > 0:
		stats["total_kills"] = int(stats.get("total_kills", 0)) + kills_delta
		var ck: Dictionary = stats.get("class_kills", {})
		var ckey: String = str(TankClasses.clamp_class(class_idx))
		ck[ckey] = int(ck.get(ckey, 0)) + kills_delta
		stats["class_kills"] = ck
		changed = true
	if deaths_delta > 0:
		stats["total_deaths"] = int(stats.get("total_deaths", 0)) + deaths_delta
		changed = true
	if dmg_delta > 0:
		stats["total_dmg"] = int(stats.get("total_dmg", 0)) + dmg_delta
		changed = true
	if current_streak > int(stats.get("best_streak", 0)):
		stats["best_streak"] = current_streak
		changed = true
	if changed:
		save_profile(host, path_override)
	return changed


static func record_match_result(host: Node, won: bool, path_override: String = "", match_summary: Dictionary = {}) -> void:
	var stats: Dictionary = host.profile_stats
	if stats.is_empty():
		stats = default_stats()
		host.profile_stats = stats
	stats["matches_played"] = int(stats.get("matches_played", 0)) + 1
	if won:
		stats["matches_won"] = int(stats.get("matches_won", 0)) + 1
	if not match_summary.is_empty():
		var rec: Dictionary = {
			"mode": str(match_summary.get("mode", "ffa")).left(16),
			"class_idx": TankClasses.clamp_class(int(match_summary.get("class_idx", 0))),
			"won": won,
			"kills": maxi(0, int(match_summary.get("kills", 0))),
			"deaths": maxi(0, int(match_summary.get("deaths", 0))),
			"dmg": maxi(0, int(match_summary.get("dmg", 0))),
			"xp": maxi(0, int(match_summary.get("xp", 0)))
		}
		var hist: Array = _sanitize_recent_matches(stats.get("recent_matches", []))
		hist.push_front(rec)
		if hist.size() > MAX_RECENT_MATCHES:
			hist.resize(MAX_RECENT_MATCHES)
		stats["recent_matches"] = hist
	save_profile(host, path_override)


static func skin_milestone_rows(stats: Dictionary, dev_override: bool = false) -> Array[Dictionary]:
	var rows: Array[Dictionary] = []
	for sidx in range(1, ProgressionSystem.SKIN_COUNT):
		var cfg: Dictionary = ProgressionSystem.SKINS[sidx]
		var req_key: String = str(cfg.get("req_key", ""))
		var req_val: int = maxi(1, int(cfg.get("req_val", 1)))
		var cur_val: int = maxi(0, int(stats.get(req_key, 0)))
		var unlocked: bool = ProgressionSystem.is_skin_unlocked(sidx, stats, dev_override)
		rows.append({
			"skin_idx": sidx,
			"name": str(cfg.get("name", "Skin")),
			"hint": str(cfg.get("hint", "")),
			"current": mini(cur_val, req_val),
			"raw_current": cur_val,
			"target": req_val,
			"unlocked": unlocked
		})
	return rows


static func kd_ratio(stats: Dictionary) -> float:
	var k: int = maxi(0, int(stats.get("total_kills", 0)))
	var d: int = maxi(0, int(stats.get("total_deaths", 0)))
	if d <= 0:
		return float(k)
	return float(k) / float(d)


static func win_rate_pct(stats: Dictionary) -> int:
	var m: int = maxi(0, int(stats.get("matches_played", 0)))
	if m <= 0:
		return 0
	var w: int = clampi(int(stats.get("matches_won", 0)), 0, m)
	return int(round(100.0 * float(w) / float(m)))


static func favorite_class_idx(stats: Dictionary) -> int:
	var ck: Dictionary = stats.get("class_kills", {})
	var best_idx: int = -1
	var best_val: int = 0
	for k in ck.keys():
		var v: int = int(ck[k])
		if v > best_val:
			best_val = v
			best_idx = int(k)
	return best_idx


static func favorite_class_name(stats: Dictionary) -> String:
	var idx: int = favorite_class_idx(stats)
	if idx < 0:
		return "NONE"
	return TankClasses.class_name_str(idx)


static func badge_text(stats: Dictionary) -> String:
	var k: int = int(stats.get("total_kills", 0))
	var m: int = int(stats.get("matches_played", 0))
	var w: int = int(stats.get("matches_won", 0))
	if k <= 0 and m <= 0:
		return "PROFILE  •  NEW"
	return "K/D %.1f  •  %dW  •  %s" % [kd_ratio(stats), w, favorite_class_name(stats)]


static func top_classes(stats: Dictionary, limit: int = 3) -> Array[Dictionary]:
	var ck: Dictionary = stats.get("class_kills", {})
	var rows: Array[Dictionary] = []
	for k in ck.keys():
		var v: int = int(ck[k])
		if v > 0:
			rows.append({"idx": int(k), "kills": v})
	rows.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return int(a["kills"]) > int(b["kills"])
	)
	if rows.size() > limit:
		rows.resize(limit)
	return rows
