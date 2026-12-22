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
const BARREL_CHAIN_DELAY: float = 0.18
const FIRE_DURATION: float = 3.0
const FIRE_RADIUS: float = 2.8
const FIRE_TICK_INTERVAL: float = 0.5
const FIRE_TICK_DAMAGE: int = 6


static func reset_barrels(host: Node) -> void:
	host.barrels.clear()
	if host.get("fire_zones") != null:
		host.fire_zones.clear()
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
	# Pair up to 2 tactical barrels with a nearby companion (3.8m) so chain reactions occur naturally.
	var base_count: int = chosen.size()
	var pairs_added: int = 0
	if base_count >= 4:
		for pi in range(base_count):
			if pairs_added >= 2:
				break
			var base_p: Vector2 = chosen[pi]
			for step in range(6):
				var ang: float = float(step) * (TAU / 6.0) + 0.35
				var cand: Vector2 = base_p + Vector2(cos(ang), sin(ang)) * 3.8
				if not MapData.circle_hits_map(host.map_data, cand, 1.6):
					chosen.append(cand)
					pairs_added += 1
					break
	for i in range(chosen.size()):
		host.barrels.append({
			"id": i + 1,
			"pos": chosen[i],
			"active": true,
			"respawn": 0.0,
			"fuse": 0.0,
			"fuse_owner": 0,
			"fuse_depth": 0
		})


static func update_barrels(host: Node, delta: float) -> void:
	var changed: bool = false
	for b in host.barrels:
		if bool(b["active"]):
			var fuse: float = float(b.get("fuse", 0.0))
			if fuse > 0.0:
				fuse = maxf(0.0, fuse - delta)
				b["fuse"] = fuse
				if fuse <= 0.0:
					detonate(host, b, int(b.get("fuse_owner", 0)), int(b.get("fuse_depth", 1)))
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
				b["fuse"] = 0.0
				b["fuse_owner"] = 0
				b["fuse_depth"] = 0
				changed = true
	if changed:
		host._send_lifecycle()
	update_fire_zones(host, delta)


static func update_fire_zones(host: Node, delta: float) -> void:
	if host.get("fire_zones") == null or host.fire_zones.is_empty():
		return
	for i in range(host.fire_zones.size() - 1, -1, -1):
		if host.finished_match:
			return
		var fz: Dictionary = host.fire_zones[i]
		fz["ttl"] = float(fz["ttl"]) - delta
		if float(fz["ttl"]) <= 0.0:
			host.fire_zones.remove_at(i)
			continue
		fz["tick_t"] = float(fz["tick_t"]) - delta
		if float(fz["tick_t"]) <= 0.0:
			fz["tick_t"] = float(fz["tick_t"]) + FIRE_TICK_INTERVAL
			var fpos: Vector2 = fz["pos"]
			var owner_id: int = int(fz.get("owner", 0))
			for tid in host.players.keys():
				if host.finished_match:
					return
				var target: Dictionary = host.players[tid]
				if int(target["hp"]) <= 0 or float(target["shield"]) > 0.0:
					continue
				if fpos.distance_to(Vector2(target["p"])) <= FIRE_RADIUS:
					host._damage_tank(int(tid), owner_id, Vector2(target["p"]), FIRE_TICK_DAMAGE, 2)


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
	barrel["fuse"] = 0.0
	var bpos: Vector2 = barrel["pos"]
	host._room_combat_event(2, bpos, shooter_id)
	# Spawn 3-second lingering fire zone at blast site.
	if host.get("fire_zones") != null:
		host.fire_zones.append({
			"pos": bpos,
			"ttl": FIRE_DURATION,
			"tick_t": FIRE_TICK_INTERVAL,
			"owner": shooter_id
		})
	host._room_combat_event(7, bpos, shooter_id)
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
			host._damage_tank(int(tid), shooter_id, Vector2(target["p"]), dmg, 2)
	# Queue staggered chain-reaction for nearby active barrels (0.18s delay, capped depth).
	if depth < 3 and not host.finished_match:
		for other in host.barrels:
			if bool(other["active"]) and bpos.distance_to(Vector2(other["pos"])) <= BARREL_BLAST_RADIUS:
				var cur_fuse: float = float(other.get("fuse", 0.0))
				if cur_fuse <= 0.0 or cur_fuse > BARREL_CHAIN_DELAY:
					other["fuse"] = BARREL_CHAIN_DELAY
					other["fuse_owner"] = shooter_id
					other["fuse_depth"] = depth + 1
	if not host.finished_match:
		host._send_lifecycle()
