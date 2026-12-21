extends RefCounted
## Server-authoritative explosive barrels for LBTanks.
## Barrels spawn at well-spaced tactical map spots, detonate with AoE damage
## (and chain reactions) when hit by a shell, and respawn after a timer.

const MapData = preload("res://scripts/map_data.gd")

const BARREL_COUNT: int = 6
const BARREL_RADIUS: float = 0.72
const BARREL_BLAST_RADIUS: float = 6.8
const BARREL_MAX_DAMAGE: int = 55
const BARREL_MIN_DAMAGE: int = 24
const BARREL_RESPAWN: float = 18.0


static func reset_barrels(host: Node) -> void:
	host.barrels.clear()
	var layout_idx: int = clampi(int(host.arena_layout), 0, 2)
	var target_count: int = 4 if layout_idx == 1 else (8 if layout_idx == 2 else BARREL_COUNT)
	var min_spacing: float = 14.0 if layout_idx == 2 else 18.0
	var pool: Array = host.map_data.get("candidate_spots", [])
	var chosen: Array[Vector2] = []
	if not pool.is_empty():
		# Deterministic well-spaced selection across the map so barrels stay fair and reproducible.
		var anchors: Array[Vector2] = [
			Vector2(0.0, 0.0), Vector2(-28.0, -24.0), Vector2(28.0, -24.0),
			Vector2(-26.0, 28.0), Vector2(26.0, 28.0), Vector2(0.0, -52.0),
			Vector2(0.0, 52.0), Vector2(-42.0, 0.0)
		]
		for anchor in anchors:
			if chosen.size() >= target_count:
				break
			var best_p := Vector2.ZERO
			var best_d: float = 1e9
			var found: bool = false
			for raw_p in pool:
				var p := Vector2(raw_p)
				if MapData.circle_hits_map(host.map_data, p, 2.2):
					continue
				var too_close: bool = false
				for cp in chosen:
					if cp.distance_to(p) < min_spacing:
						too_close = true
						break
				if too_close:
					continue
				var d: float = p.distance_to(anchor)
				if d < best_d:
					best_d = d
					best_p = p
					found = true
			if found:
				chosen.append(best_p)
	else:
		chosen = [Vector2(-8, 0), Vector2(8, 0), Vector2(0, -10), Vector2(0, 10)]
	for i in range(chosen.size()):
		host.barrels.append({
			"id": i + 1,
			"pos": chosen[i],
			"active": true,
			"respawn": 0.0
		})


static func update_barrels(host: Node, delta: float) -> void:
	var changed: bool = false
	for b in host.barrels:
		if bool(b["active"]):
			continue
		b["respawn"] = maxf(0.0, float(b["respawn"]) - delta)
		if float(b["respawn"]) <= 0.0:
			# Do not respawn directly on top of a tank.
			var bpos: Vector2 = b["pos"]
			var blocked: bool = false
			for state in host.players.values():
				if int(state["hp"]) > 0 and bpos.distance_to(Vector2(state["p"])) < host.TANK_RADIUS + BARREL_RADIUS + 0.8:
					blocked = true
					break
			if not blocked:
				b["active"] = true
				changed = true
	if changed:
		host._send_lifecycle()


static func check_shell_hit(host: Node, point: Vector2, shell_y: float, shooter_id: int) -> bool:
	var hit_r_sq: float = pow(BARREL_RADIUS + host.SHELL_RADIUS, 2.0)
	for b in host.barrels:
		if not bool(b["active"]):
			continue
		var bpos: Vector2 = b["pos"]
		if point.distance_squared_to(bpos) <= hit_r_sq:
			var bgy: float = MapData.get_ground_height(host.map_data, bpos)
			if absf(shell_y - (bgy + 0.65)) > 1.25:
				continue
			detonate(host, b, shooter_id, 0)
			return true
	return false


static func detonate(host: Node, barrel: Dictionary, shooter_id: int, depth: int = 0) -> void:
	if not bool(barrel["active"]):
		return
	barrel["active"] = false
	barrel["respawn"] = BARREL_RESPAWN
	var bpos: Vector2 = barrel["pos"]
	host._room_combat_event(2, bpos, shooter_id)
	# AoE damage to all living unshielded tanks in blast radius.
	for tid in host.players.keys():
		if host.finished_match:
			break
		var target: Dictionary = host.players[tid]
		if int(target["hp"]) <= 0 or float(target["shield"]) > 0.0:
			continue
		var dist: float = bpos.distance_to(Vector2(target["p"]))
		if dist <= BARREL_BLAST_RADIUS:
			var falloff: float = clampf(1.0 - dist / BARREL_BLAST_RADIUS, 0.0, 1.0)
			var dmg: int = int(round(lerpf(float(BARREL_MIN_DAMAGE), float(BARREL_MAX_DAMAGE), falloff)))
			host._damage_tank(int(tid), shooter_id, Vector2(target["p"]), dmg)
	# Chain-react nearby barrels (capped depth for safety).
	if depth < 3 and not host.finished_match:
		for other in host.barrels:
			if bool(other["active"]) and bpos.distance_to(Vector2(other["pos"])) <= BARREL_BLAST_RADIUS:
				detonate(host, other, shooter_id, depth + 1)
	if depth == 0 and not host.finished_match:
		host._send_lifecycle()
