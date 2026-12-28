extends RefCounted
## Server-authoritative persistent leaderboard & player career profile store.
## Saves lightweight JSON on match finish (zero disk I/O during gameplay).

const ModeSystem = preload("res://scripts/mode_system.gd")
const DEFAULT_PATH: String = "user://leaderboard.json"
const MAX_STORED_PLAYERS: int = 200
const TOP_LIMIT: int = 10

const RANKS: Array[Dictionary] = [
	{"xp": 0, "title": "RECRUIT", "color": "9eb4c4"},
	{"xp": 150, "title": "CORPORAL", "color": "88e0a8"},
	{"xp": 450, "title": "SERGEANT", "color": "67d9ff"},
	{"xp": 1000, "title": "CAPTAIN", "color": "ffd166"},
	{"xp": 2000, "title": "MAJOR", "color": "ffaa5c"},
	{"xp": 3800, "title": "COLONEL", "color": "ff7888"},
	{"xp": 6500, "title": "LB LEGEND", "color": "e6a8ff"}
]


static func is_rankable_name(raw_name: String) -> bool:
	var n: String = raw_name.strip_edges()
	if n.length() < 2:
		return false
	if n.begins_with("BOT "):
		return false
	# Skip anonymous default slot names P1..P8
	if n.length() == 2 and n.begins_with("P"):
		var code: int = n.unicode_at(1)
		if code >= 49 and code <= 56:
			return false
	return true


static func normalize_key(raw_name: String) -> String:
	return raw_name.strip_edges().to_lower()


static func compute_xp(rec: Dictionary) -> int:
	return int(rec.get("kills", 0)) * 25 + int(rec.get("wins", 0)) * 100 + int(floor(float(rec.get("dmg_dealt", 0)) / 10.0))


static func rank_for_xp(xp: int) -> Dictionary:
	var chosen: Dictionary = RANKS[0]
	for r in RANKS:
		if xp >= int(r["xp"]):
			chosen = r
	return chosen


static func load_store(path: String = DEFAULT_PATH) -> Dictionary:
	if path.is_empty() or not FileAccess.file_exists(path):
		return {}
	var f: FileAccess = FileAccess.open(path, FileAccess.READ)
	if f == null:
		return {}
	var txt: String = f.get_as_text()
	f.close()
	var parsed: Variant = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return {}
	var out: Dictionary = {}
	for k in parsed.keys():
		var v: Variant = parsed[k]
		if typeof(v) == TYPE_DICTIONARY:
			out[str(k)] = v
	return out


static func save_store(store: Dictionary, path: String = DEFAULT_PATH) -> bool:
	if path.is_empty():
		return false
	# Trim to MAX_STORED_PLAYERS by XP if needed
	if store.size() > MAX_STORED_PLAYERS:
		var keys: Array = store.keys()
		keys.sort_custom(func(a, b) -> bool:
			return compute_xp(store[a]) > compute_xp(store[b])
		)
		var trimmed: Dictionary = {}
		for i in range(mini(MAX_STORED_PLAYERS, keys.size())):
			trimmed[keys[i]] = store[keys[i]]
		store = trimmed
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(store))
	f.close()
	return true


static func record_match(host: Node) -> bool:
	if not host.is_dedicated:
		return false
	var changed: bool = false
	var win_id: int = int(host.winner_id)
	for id in host.players.keys():
		if int(id) <= 0:
			continue
		var s: Dictionary = host.players[id]
		var pname: String = str(s.get("name", ""))
		if not is_rankable_name(pname):
			continue
		var key: String = normalize_key(pname)
		var rec: Dictionary = host.leaderboard.get(key, {
			"name": pname, "wins": 0, "matches": 0, "kills": 0,
			"deaths": 0, "dmg_dealt": 0, "best_streak": 0
		})
		rec["name"] = pname
		rec["matches"] = int(rec.get("matches", 0)) + 1
		rec["kills"] = int(rec.get("kills", 0)) + int(s.get("kills", 0))
		rec["deaths"] = int(rec.get("deaths", 0)) + int(s.get("deaths", 0))
		rec["dmg_dealt"] = int(rec.get("dmg_dealt", 0)) + int(s.get("dmg_dealt", 0))
		rec["best_streak"] = maxi(int(rec.get("best_streak", 0)), int(s.get("best_streak", 0)))
		var tm: int = int(s.get("team", 0))
		var win_tm: int = ModeSystem.win_id_to_team(win_id)
		var won: bool = false
		if win_tm > 0 and tm == win_tm:
			won = true
		elif win_id == int(id) and win_id > 0:
			won = true
		if won:
			rec["wins"] = int(rec.get("wins", 0)) + 1
		host.leaderboard[key] = rec
		changed = true
	if changed:
		save_store(host.leaderboard, host.leaderboard_path)
	return changed


static func _sorted_keys(store: Dictionary) -> Array:
	var keys: Array = store.keys()
	keys.sort_custom(func(a, b) -> bool:
		var ra: Dictionary = store[a]
		var rb: Dictionary = store[b]
		if int(ra.get("wins", 0)) != int(rb.get("wins", 0)):
			return int(ra.get("wins", 0)) > int(rb.get("wins", 0))
		if int(ra.get("kills", 0)) != int(rb.get("kills", 0)):
			return int(ra.get("kills", 0)) > int(rb.get("kills", 0))
		return int(ra.get("dmg_dealt", 0)) > int(rb.get("dmg_dealt", 0))
	)
	return keys


static func build_top_rows(store: Dictionary, limit: int = TOP_LIMIT) -> Array:
	var keys: Array = _sorted_keys(store)
	var rows: Array = []
	for i in range(mini(limit, keys.size())):
		var rec: Dictionary = store[keys[i]]
		var xp: int = compute_xp(rec)
		var rinfo: Dictionary = rank_for_xp(xp)
		rows.append([
			str(rec.get("name", "?")),
			str(rinfo["title"]),
			str(rinfo["color"]),
			int(rec.get("wins", 0)),
			int(rec.get("kills", 0)),
			int(rec.get("deaths", 0)),
			int(rec.get("best_streak", 0)),
			int(rec.get("dmg_dealt", 0))
		])
	return rows


static func build_profile(store: Dictionary, raw_name: String) -> Dictionary:
	if not is_rankable_name(raw_name):
		return {"ranked": false}
	var key: String = normalize_key(raw_name)
	if not store.has(key):
		return {"ranked": false, "name": raw_name}
	var keys: Array = _sorted_keys(store)
	var pos: int = keys.find(key) + 1
	var rec: Dictionary = store[key]
	var xp: int = compute_xp(rec)
	var rinfo: Dictionary = rank_for_xp(xp)
	return {
		"ranked": true,
		"pos": pos,
		"name": str(rec.get("name", raw_name)),
		"title": str(rinfo["title"]),
		"color": str(rinfo["color"]),
		"xp": xp,
		"wins": int(rec.get("wins", 0)),
		"matches": int(rec.get("matches", 0)),
		"kills": int(rec.get("kills", 0)),
		"deaths": int(rec.get("deaths", 0)),
		"best_streak": int(rec.get("best_streak", 0)),
		"dmg_dealt": int(rec.get("dmg_dealt", 0))
	}
