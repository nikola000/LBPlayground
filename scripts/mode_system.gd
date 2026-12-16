extends RefCounted
## Server-authoritative game modes (FFA, Team Deathmatch, Capture Zone) and lobby helpers.

const MODES: Array[String] = ["ffa", "tdm", "capture"]
const MODE_LABELS: Dictionary = {
	"ffa": "FREE FOR ALL",
	"tdm": "TEAM DEATHMATCH",
	"capture": "CAPTURE ZONE"
}
const TDM_SCORE_TO_WIN: int = 10
const CAPTURE_SCORE_TO_WIN: float = 60.0
const CAPTURE_RADIUS: float = 9.5
const TEAM_BLUE_WIN_ID: int = -101
const TEAM_RED_WIN_ID: int = -102


static func is_team_mode(mode: String) -> bool:
	return mode == "tdm" or mode == "capture"


static func mode_label(mode: String) -> String:
	return str(MODE_LABELS.get(mode, "FREE FOR ALL"))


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


static func assign_team(host: Node, exclude_id: int = 0) -> int:
	var c1: int = 0
	var c2: int = 0
	for id in host.players.keys():
		if int(id) == exclude_id:
			continue
		var tm: int = int(host.players[id].get("team", 0))
		if tm == 1:
			c1 += 1
		elif tm == 2:
			c2 += 1
	return 1 if c1 <= c2 else 2


static func rebalance_teams(host: Node) -> void:
	if not is_team_mode(str(host.game_mode)):
		for id in host.players.keys():
			host.players[id]["team"] = 0
		return
	var ids: Array = host.players.keys()
	ids.sort()
	var c1: int = 0
	var c2: int = 0
	for id in ids:
		var tm: int = int(host.players[id].get("team", 0))
		if tm == 1:
			c1 += 1
		elif tm == 2:
			c2 += 1
	for id in ids:
		var tm: int = int(host.players[id].get("team", 0))
		if tm != 1 and tm != 2:
			if c1 <= c2:
				host.players[id]["team"] = 1
				c1 += 1
			else:
				host.players[id]["team"] = 2
				c2 += 1
	# If everyone ended up on the same team with >= 2 players, balance one over.
	if ids.size() >= 2 and (c1 == 0 or c2 == 0):
		var target_team: int = 2 if c1 > c2 else 1
		host.players[ids[ids.size() - 1]]["team"] = target_team


static func are_hostile(host: Node, id_a: int, id_b: int) -> bool:
	if id_a == id_b:
		return false
	if not is_team_mode(str(host.game_mode)):
		return true
	if not host.players.has(id_a) or not host.players.has(id_b):
		return true
	var ta: int = int(host.players[id_a].get("team", 0))
	var tb: int = int(host.players[id_b].get("team", 0))
	if ta <= 0 or tb <= 0:
		return true
	return ta != tb


static func on_kill(host: Node, killer_id: int) -> bool:
	if not host.players.has(killer_id):
		return false
	var mode: String = str(host.game_mode)
	if mode == "tdm":
		var tm: int = int(host.players[killer_id].get("team", 0))
		if tm == 1 or tm == 2:
			host.team_scores[tm] = float(host.team_scores.get(tm, 0.0)) + 1.0
			if int(host.team_scores[tm]) >= TDM_SCORE_TO_WIN:
				host._finish_match(TEAM_BLUE_WIN_ID if tm == 1 else TEAM_RED_WIN_ID)
				return true
		return false
	if mode == "capture":
		return false  # Capture Zone is won by holding the zone (or time limit).
	if int(host.players[killer_id]["kills"]) >= host.SCORE_TO_WIN:
		host._finish_match(killer_id)
		return true
	return false


static func update_capture_zone(host: Node, delta: float) -> void:
	if str(host.game_mode) != "capture" or not host.active_match or host.finished_match:
		host.capture_owner = 0
		return
	var center: Vector2 = host.capture_zone_pos
	var r_sq: float = CAPTURE_RADIUS * CAPTURE_RADIUS
	var t1: int = 0
	var t2: int = 0
	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		if int(s["hp"]) <= 0:
			continue
		if Vector2(s["p"]).distance_squared_to(center) <= r_sq:
			var tm: int = int(s.get("team", 0))
			if tm == 1:
				t1 += 1
			elif tm == 2:
				t2 += 1
	if t1 > 0 and t2 > 0:
		host.capture_owner = -1
	elif t1 > 0:
		host.capture_owner = 1
		host.team_scores[1] = minf(CAPTURE_SCORE_TO_WIN, float(host.team_scores.get(1, 0.0)) + delta * (1.0 + 0.25 * float(t1 - 1)))
		if float(host.team_scores[1]) >= CAPTURE_SCORE_TO_WIN:
			host._finish_match(TEAM_BLUE_WIN_ID)
	elif t2 > 0:
		host.capture_owner = 2
		host.team_scores[2] = minf(CAPTURE_SCORE_TO_WIN, float(host.team_scores.get(2, 0.0)) + delta * (1.0 + 0.25 * float(t2 - 1)))
		if float(host.team_scores[2]) >= CAPTURE_SCORE_TO_WIN:
			host._finish_match(TEAM_RED_WIN_ID)
	else:
		host.capture_owner = 0


static func finish_time_limit(host: Node) -> int:
	if is_team_mode(str(host.game_mode)):
		var s1: float = float(host.team_scores.get(1, 0.0))
		var s2: float = float(host.team_scores.get(2, 0.0))
		if absf(s1 - s2) < 0.05:
			return 0
		return TEAM_BLUE_WIN_ID if s1 > s2 else TEAM_RED_WIN_ID
	var leading: int = -1
	var best: int = -1
	var tie: bool = false
	for id in host.players.keys():
		var score: int = int(host.players[id]["kills"])
		if score > best:
			leading = int(id)
			best = score
			tie = false
		elif score == best:
			tie = true
	return 0 if tie else leading
