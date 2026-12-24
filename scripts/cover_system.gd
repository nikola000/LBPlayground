extends RefCounted
## Server-authoritative destructible cover (wooden crate stacks & concrete barriers).
## Resets at the start of every round so the arena opens up dynamically as cover is destroyed.

const MapData = preload("res://scripts/map_data.gd")

const COVER_COUNT: int = 10
const LAYOUT_NAMES: Array[String] = ["STD", "OPEN", "CQB"]
const KIND_CRATE: int = 0
const KIND_BARRIER: int = 1
const CRATE_HP: int = 60
const BARRIER_HP: int = 120
const CRATE_RADIUS: float = 1.15
const BARRIER_RADIUS: float = 1.32


static func layout_name(idx: int) -> String:
	return LAYOUT_NAMES[clampi(idx, 0, LAYOUT_NAMES.size() - 1)]


static func reset_covers(host: Node) -> void:
	host.covers.clear()
	var layout_idx: int = clampi(int(host.arena_layout), 0, LAYOUT_NAMES.size() - 1)
	var target_count: int = 4 if layout_idx == 1 else (18 if layout_idx == 2 else COVER_COUNT)
	var min_spacing: float = 18.0 if layout_idx == 1 else (8.5 if layout_idx == 2 else 13.0)
	var pool: Array = host.map_data.get("candidate_spots", [])
	var chosen: Array[Vector2] = []
	var anchors: Array[Vector2] = [
		Vector2(-12.0, -10.0), Vector2(12.0, -10.0),
		Vector2(-12.0, 12.0), Vector2(12.0, 12.0),
		Vector2(0.0, -24.0), Vector2(0.0, 24.0),
		Vector2(-26.0, 0.0), Vector2(26.0, 0.0),
		Vector2(-22.0, -34.0), Vector2(22.0, 34.0),
		Vector2(-6.0, 0.0), Vector2(6.0, 0.0),
		Vector2(0.0, -10.0), Vector2(0.0, 10.0),
		Vector2(-20.0, 22.0), Vector2(20.0, -22.0),
		Vector2(-32.0, -16.0), Vector2(32.0, 16.0)
	]
	if not pool.is_empty():
		var spawns: Array = host._map_spawns()
		for anchor in anchors:
			if chosen.size() >= target_count:
				break
			var best_p := Vector2.ZERO
			var best_d: float = 1e9
			var found: bool = false
			for raw_p in pool:
				var p := Vector2(raw_p)
				if MapData.circle_hits_map(host.map_data, p, 2.6):
					continue
				var too_close: bool = false
				for sp in spawns:
					if Vector2(sp).distance_to(p) < 7.0:
						too_close = true
						break
				if too_close:
					continue
				for br in host.barrels:
					if Vector2(br["pos"]).distance_to(p) < 5.5:
						too_close = true
						break
				if too_close:
					continue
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
		chosen = [Vector2(-6, -6), Vector2(6, -6), Vector2(-6, 6), Vector2(6, 6)]

	for i in range(chosen.size()):
		var kind: int = KIND_BARRIER if (i % 2 == 0) else KIND_CRATE
		var max_hp: int = BARRIER_HP if kind == KIND_BARRIER else CRATE_HP
		var rad: float = BARRIER_RADIUS if kind == KIND_BARRIER else CRATE_RADIUS
		host.covers.append({
			"id": i + 1,
			"pos": chosen[i],
			"kind": kind,
			"hp": max_hp,
			"max_hp": max_hp,
			"r": rad
		})


static func circle_hits_cover(host: Node, p: Vector2, radius: float, allow_escape_from: Variant = null) -> bool:
	for cv in host.covers:
		if int(cv["hp"]) <= 0:
			continue
		var cpos: Vector2 = cv["pos"]
		var pair_r: float = radius + float(cv["r"])
		if p.distance_squared_to(cpos) < pair_r * pair_r:
			if allow_escape_from != null:
				var old_d: float = Vector2(allow_escape_from).distance_squared_to(cpos)
				if old_d < pair_r * pair_r and p.distance_squared_to(cpos) > old_d + 0.000001:
					continue
			return true
	return false


static func check_shell_hit(host: Node, point: Vector2, shell_y: float, dmg: int, shooter_id: int) -> bool:
	for cv in host.covers:
		if int(cv["hp"]) <= 0:
			continue
		var cpos: Vector2 = cv["pos"]
		var hit_r: float = float(cv["r"]) + host.SHELL_RADIUS
		if point.distance_squared_to(cpos) <= hit_r * hit_r:
			var cgy: float = MapData.get_ground_height(host.map_data, cpos)
			# Allow high-arcing shells (e.g. Artillery) to lob over low cover.
			if shell_y > cgy + 1.65 or shell_y < cgy - 0.5:
				continue
			cv["hp"] = maxi(0, int(cv["hp"]) - maxi(10, dmg))
			if int(cv["hp"]) <= 0:
				host._room_combat_event(9, cpos, int(cv["kind"]))
			else:
				host._room_combat_event(1, point, 0)
			host._send_lifecycle()
			return true
	return false


static func check_dash_ram(host: Node, pos: Vector2, tank_radius: float) -> void:
	for cv in host.covers:
		if int(cv["hp"]) <= 0 or int(cv["kind"]) != KIND_CRATE:
			continue
		if int(cv["hp"]) > 40:
			continue
		var cpos: Vector2 = cv["pos"]
		var pair_r: float = tank_radius + float(cv["r"]) + 0.35
		if pos.distance_squared_to(cpos) <= pair_r * pair_r:
			cv["hp"] = 0
			host._room_combat_event(9, cpos, int(cv["kind"]))
			host._send_lifecycle()
