extends RefCounted
## Server-authoritative Buff & Mystery (?) Nerf bubble spawner, pickup and effect logic.


static func reset_bubbles(host: Node) -> void:
	host.bubbles.clear()
	var spots: Array = host._map_bubble_spots()
	for idx in range(spots.size()):
		var spot: Dictionary = spots[idx]
		var is_mystery: bool = bool(spot["mystery"])
		var kind: String = "mystery" if is_mystery else str(host.SIDE_BUFF_KINDS[(idx - 1) % host.SIDE_BUFF_KINDS.size()])
		host.bubbles.append({
			"id": host.next_bubble_id, "spot": idx, "pos": Vector2(spot["pos"]),
			"kind": kind, "mystery": is_mystery, "active": true, "respawn": 0.0
		})
		host.next_bubble_id += 1


static func update_bubbles(host: Node, delta: float) -> void:
	if host.bubbles.is_empty():
		reset_bubbles(host)
	var pickup_dist_sq: float = pow(host.TANK_RADIUS + host.BUBBLE_RADIUS, 2.0)
	for b in host.bubbles:
		if not bool(b["active"]):
			b["respawn"] = maxf(0.0, float(b["respawn"]) - delta)
			if float(b["respawn"]) <= 0.0:
				b["id"] = host.next_bubble_id
				host.next_bubble_id += 1
				b["active"] = true
				if not bool(b["mystery"]):
					b["kind"] = str(host.SIDE_BUFF_KINDS[host.bubble_rng.randi_range(0, host.SIDE_BUFF_KINDS.size() - 1)])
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
				var spots: Array = host._map_bubble_spots()
				b["respawn"] = float(spots[int(b["spot"])]["respawn"])
				host.combat_event.rpc(3, bpos, id)
				host._announce_bubble(id, chosen)
				host._send_lifecycle()
				break


static func apply_bubble_effect(host: Node, id: int, effect: String) -> void:
	if not host.players.has(id):
		return
	var s: Dictionary = host.players[id]
	match effect:
		"repair":
			s["hp"] = mini(100, int(s["hp"]) + 35)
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
