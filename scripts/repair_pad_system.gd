extends RefCounted
## Server-authoritative tactical Repair Pads (optional Lobby toggle).
## Standing on an active pad heals a damaged tank in pulses up to a burst cap,
## then the pad enters a brief recharge cooldown.

const MapData = preload("res://scripts/map_data.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")

const PAD_COUNT: int = 2
const PAD_RADIUS: float = 2.65
const HEAL_TICK_INTERVAL: float = 0.60
const HEAL_PER_TICK: int = 12
const MAX_BURST_HEAL: int = 36
const PAD_COOLDOWN: float = 10.0


static func reset_pads(host: Node) -> void:
	host.repair_pads.clear()
	if not host.repair_pads_enabled:
		return
	var pool: Array = host.map_data.get("candidate_spots", [])
	var chosen: Array[Vector2] = []
	var anchors: Array[Vector2] = [Vector2(-18.0, -14.0), Vector2(18.0, 14.0)]
	if not pool.is_empty():
		var spawns: Array = host._map_spawns()
		for anchor in anchors:
			if chosen.size() >= PAD_COUNT:
				break
			var best_p := Vector2.ZERO
			var best_d: float = 1e9
			var found: bool = false
			for raw_p in pool:
				var p := Vector2(raw_p)
				if MapData.circle_hits_map(host.map_data, p, 3.0):
					continue
				var too_close: bool = false
				for sp in spawns:
					if Vector2(sp).distance_to(p) < 8.0:
						too_close = true
						break
				if too_close:
					continue
				for br in host.barrels:
					if Vector2(br["pos"]).distance_to(p) < 5.0:
						too_close = true
						break
				if too_close:
					continue
				for cp in chosen:
					if cp.distance_to(p) < 18.0:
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
		chosen = [Vector2(-10.0, -8.0), Vector2(10.0, 8.0)]
	for i in range(chosen.size()):
		host.repair_pads.append({
			"id": i + 1,
			"pos": chosen[i],
			"cd": 0.0,
			"tick": 0.0,
			"burst_left": MAX_BURST_HEAL
		})


static func update_pads(host: Node, delta: float) -> void:
	if not host.repair_pads_enabled or host.repair_pads.is_empty() or host.finished_match or host.in_lobby:
		return
	var changed_life: bool = false
	for pad in host.repair_pads:
		var cd: float = float(pad["cd"])
		if cd > 0.0:
			pad["cd"] = maxf(0.0, cd - delta)
			if float(pad["cd"]) <= 0.0:
				pad["burst_left"] = MAX_BURST_HEAL
				pad["tick"] = 0.0
				changed_life = true
			continue
		var ppos: Vector2 = pad["pos"]
		var target_id: int = 0
		var best_dist: float = PAD_RADIUS
		for raw_id in host.players.keys():
			var pid: int = int(raw_id)
			var st: Dictionary = host.players[pid]
			if int(st["hp"]) <= 0:
				continue
			var max_hp: int = TankClasses.max_hp(int(st.get("class_idx", 0)))
			if int(st["hp"]) >= max_hp:
				continue
			var d: float = Vector2(st["p"]).distance_to(ppos)
			if d <= best_dist:
				best_dist = d
				target_id = pid
		if target_id == 0:
			pad["tick"] = maxf(0.0, float(pad["tick"]) - delta)
			continue
		pad["tick"] = float(pad["tick"]) + delta
		if float(pad["tick"]) >= HEAL_TICK_INTERVAL:
			pad["tick"] = 0.0
			var st: Dictionary = host.players[target_id]
			var max_hp: int = TankClasses.max_hp(int(st.get("class_idx", 0)))
			var burst_rem: int = int(pad["burst_left"])
			var step_heal: int = mini(HEAL_PER_TICK, burst_rem)
			var before_hp: int = int(st["hp"])
			var after_hp: int = mini(max_hp, before_hp + step_heal)
			var delta_hp: int = after_hp - before_hp
			if delta_hp > 0:
				st["hp"] = after_hp
				st["healed"] = int(st.get("healed", 0)) + delta_hp
				pad["burst_left"] = maxi(0, burst_rem - delta_hp)
				host._room_damage_number_event(Vector2(st["p"]), delta_hp, 3, target_id)
				host._room_combat_event(3, ppos, target_id)
				if int(pad["burst_left"]) <= 0:
					pad["cd"] = PAD_COOLDOWN
				changed_life = true
	if changed_life:
		host._send_lifecycle()


static func pack_pads(host: Node) -> Array:
	var out: Array = []
	if not host.repair_pads_enabled:
		return out
	for pad in host.repair_pads:
		out.append([
			int(pad["id"]),
			pad["pos"],
			snappedf(clampf(float(pad["cd"]) / PAD_COOLDOWN, 0.0, 1.0), 0.05)
		])
	return out
