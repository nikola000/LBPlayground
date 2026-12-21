extends RefCounted
## Server-authoritative Buff & Mystery (?) Nerf bubble spawner, pickup and effect logic.

const TankClasses = preload("res://scripts/tank_classes.gd")
const ACTIVE_BUBBLE_COUNT: int = 8
const MYSTERY_BUBBLE_COUNT: int = 2
const BUFF_RESPAWN_SECONDS: float = 12.0
const MYSTERY_RESPAWN_SECONDS: float = 14.0
const POWERUP_FREQS: Array[String] = ["off", "low", "normal", "high"]
const FREQ_PRESETS: Dictionary = {
	"off": {"count": 0, "mystery": 0, "buff_cd": 99.0, "mystery_cd": 99.0, "label": "OFF"},
	"low": {"count": 4, "mystery": 1, "buff_cd": 20.0, "mystery_cd": 24.0, "label": "LOW"},
	"normal": {"count": 8, "mystery": 2, "buff_cd": 12.0, "mystery_cd": 14.0, "label": "NORMAL"},
	"high": {"count": 12, "mystery": 3, "buff_cd": 7.0, "mystery_cd": 8.0, "label": "HIGH"}
}


static func sanitize_freq(raw: String) -> String:
	var k: String = raw.strip_edges().to_lower()
	return k if FREQ_PRESETS.has(k) else "normal"


static func freq_label(freq: String) -> String:
	var k: String = sanitize_freq(freq)
	return str(FREQ_PRESETS[k]["label"])


static func get_preset(freq: String) -> Dictionary:
	return FREQ_PRESETS[sanitize_freq(freq)]


static func pick_random_bubble_pos(host: Node, exclude_bubble: Dictionary = {}) -> Vector2:
	var pool: Array = host.map_data.get("candidate_spots", [])
	if pool.is_empty():
		var spots: Array = host._map_bubble_spots()
		if not spots.is_empty():
			return Vector2(spots[host.bubble_rng.randi_range(0, spots.size() - 1)]["pos"])
		return Vector2.ZERO
	var other_bubbles: Array[Vector2] = []
	for ob in host.bubbles:
		if not exclude_bubble.is_empty() and int(ob.get("id", -1)) == int(exclude_bubble.get("id", -2)):
			continue
		if bool(ob.get("active", false)):
			other_bubbles.append(Vector2(ob["pos"]))
	var alive_players: Array[Vector2] = []
	for s in host.players.values():
		if int(s.get("hp", 0)) > 0:
			alive_players.append(Vector2(s["p"]))
	var rules: Array = [[22.0, 10.0], [12.0, 4.0], [0.0, 0.0]]
	for rule in rules:
		var min_b2: float = pow(float(rule[0]), 2.0)
		var min_p2: float = pow(float(rule[1]), 2.0)
		for _attempt in range(50):
			var cand: Vector2 = Vector2(pool[host.bubble_rng.randi_range(0, pool.size() - 1)])
			if host._position_blocked(cand, 0):
				continue
			var ok: bool = true
			for obp in other_bubbles:
				if cand.distance_squared_to(obp) < min_b2:
					ok = false
					break
			if not ok:
				continue
			for pp in alive_players:
				if cand.distance_squared_to(pp) < min_p2:
					ok = false
					break
			if ok:
				return cand
	var fallback_spots: Array = host._map_bubble_spots()
	if not fallback_spots.is_empty():
		return Vector2(fallback_spots[host.bubble_rng.randi_range(0, fallback_spots.size() - 1)]["pos"])
	return Vector2(pool[0])


static func reset_bubbles(host: Node) -> void:
	host.bubbles.clear()
	var preset: Dictionary = get_preset(str(host.get("powerup_freq")))
	var active_cnt: int = int(preset["count"])
	var mystery_cnt: int = int(preset["mystery"])
	for idx in range(active_cnt):
		var is_mystery: bool = idx < mystery_cnt
		var kind: String = "mystery" if is_mystery else str(host.SIDE_BUFF_KINDS[host.bubble_rng.randi_range(0, host.SIDE_BUFF_KINDS.size() - 1)])
		var pos: Vector2 = pick_random_bubble_pos(host)
		host.bubbles.append({
			"id": host.next_bubble_id, "spot": idx, "pos": pos,
			"kind": kind, "mystery": is_mystery, "active": true, "respawn": 0.0
		})
		host.next_bubble_id += 1


static func update_bubbles(host: Node, delta: float) -> void:
	var preset: Dictionary = get_preset(str(host.get("powerup_freq")))
	if int(preset["count"]) <= 0:
		if not host.bubbles.is_empty():
			host.bubbles.clear()
		return
	if host.bubbles.is_empty():
		reset_bubbles(host)
	var pickup_dist_sq: float = pow(host.TANK_RADIUS + host.BUBBLE_RADIUS, 2.0)
	var buff_cd: float = float(preset["buff_cd"])
	var mystery_cd: float = float(preset["mystery_cd"])
	for b in host.bubbles:
		if not bool(b["active"]):
			b["respawn"] = maxf(0.0, float(b["respawn"]) - delta)
			if float(b["respawn"]) <= 0.0:
				b["id"] = host.next_bubble_id
				host.next_bubble_id += 1
				b["pos"] = pick_random_bubble_pos(host, b)
				b["active"] = true
				if not bool(b["mystery"]):
					b["kind"] = str(host.SIDE_BUFF_KINDS[host.bubble_rng.randi_range(0, host.SIDE_BUFF_KINDS.size() - 1)])
				host._send_lifecycle()
			continue
		var bpos: Vector2 = b["pos"]
		for id in host.players.keys():
			var s: Dictionary = host.players[id]
			if int(s["hp"]) <= 0:
				continue
			if Vector2(s["p"]).distance_squared_to(bpos) <= pickup_dist_sq:
				var chosen: String = str(b["kind"])
				if bool(b["mystery"]):
					chosen = str(host.MYSTERY_OUTCOMES[host.bubble_rng.randi_range(0, host.MYSTERY_OUTCOMES.size() - 1)])
				apply_bubble_effect(host, id, chosen)
				b["active"] = false
				b["respawn"] = mystery_cd if bool(b["mystery"]) else buff_cd
				host._room_combat_event(3, bpos, id)
				host._announce_bubble(id, chosen)
				host._send_lifecycle()
				break


static func apply_bubble_effect(host: Node, id: int, effect: String) -> void:
	if not host.players.has(id):
		return
	var s: Dictionary = host.players[id]
	match effect:
		"repair":
			var old_hp: int = int(s["hp"])
			var cap_hp: int = TankClasses.max_hp(int(s.get("class_idx", 0)))
			var new_hp: int = mini(cap_hp, old_hp + 35)
			s["hp"] = new_hp
			s["healed"] = int(s.get("healed", 0)) + maxi(0, new_hp - old_hp)
		"overdrive":
			s["fx"] = "overdrive"
			s["fx_t"] = 6.0
		"power":
			s["fx"] = "power"
			s["fx_t"] = 6.0
		"shield":
			s["shield"] = maxf(float(s["shield"]), 4.0)
		"slow":
			s["fx"] = "slow"
			s["fx_t"] = 4.0
		"overheat":
			s["fx"] = "overheat"
			s["fx_t"] = 4.0
