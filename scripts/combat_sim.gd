extends RefCounted
## Server-authoritative combat simulation: shell firing, projectile stepping/bouncing,
## AoE splash damage, tank damage/kills, and respawning.

const MapData = preload("res://scripts/map_data.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")
const ModeSystem = preload("res://scripts/mode_system.gd")
const BarrelSystem = preload("res://scripts/barrel_system.gd")
const CoverSystem = preload("res://scripts/cover_system.gd")
const BotAI = preload("res://scripts/bot_ai.gd")
const UpgradeSystem = preload("res://scripts/upgrade_system.gd")
const LagComp = preload("res://scripts/lag_comp.gd")


static func fire_shell(host: Node, id: int) -> void:
	var s: Dictionary = host.players[id]
	s["spawn_swap_ok"] = false
	var fx: String = str(s["fx"])
	var is_fg: bool = UpgradeSystem.is_forge(host)
	var cidx: int = 0 if is_fg else int(s.get("class_idx", 0))
	var cdef: Dictionary = TankClasses.get_def(cidx)
	if host.game_mode == "instagib":
		s["cd"] = 0.42
		s["shield"] = 0.0
	elif is_fg:
		s["cd"] = UpgradeSystem.fire_cooldown(s, fx)
	else:
		s["cd"] = TankClasses.fire_cooldown(cidx, fx)
	var dmg: int = 999 if host.game_mode == "instagib" else (UpgradeSystem.shell_damage(s, fx) if is_fg else TankClasses.shell_damage(cidx, fx))
	if host.game_mode == "juggernaut" and id == host.boss_id:
		dmg = int(round(float(dmg) * 1.30))
	var angle: float = float(s["turret"])
	var base_dir: Vector2 = Vector2(-sin(angle), -cos(angle))
	var perp: Vector2 = Vector2(-base_dir.y, base_dir.x)
	var base_p: Vector2 = s["p"] + base_dir * 1.34
	var shell_y: float = MapData.get_ground_height(host.map_data, s["p"]) + 0.72
	var pellets: int = UpgradeSystem.pellets(s) if is_fg else maxi(1, int(cdef.get("pellets", 1)))
	s["shots_fired"] = int(s.get("shots_fired", 0)) + 1
	var spread_deg: float = 0.0 if is_fg else float(cdef.get("spread_deg", 0.0))
	var barrel_off: float = UpgradeSystem.barrel_offset(s) if is_fg else float(cdef.get("barrel_offset", 0.0))
	var shell_life: float = UpgradeSystem.shell_life(s) if is_fg else float(cdef.get("shell_life", 2.1))
	var sh_speed: float = UpgradeSystem.shell_speed(s) if is_fg else float(cdef["shell_speed"])
	var sh_splash: float = UpgradeSystem.splash_radius(s) if is_fg else float(cdef["splash_radius"])
	var max_bounces: int = 0 if is_fg else int(cdef.get("max_bounces", 0))
	var bounce_bonus: int = 0 if is_fg else int(cdef.get("bounce_bonus_dmg", 0))
	if not is_fg:
		if fx == "cloak":
			s["fx"] = ""
			s["fx_t"] = 0.0
		elif fx == "bank_shot":
			max_bounces = 3
			bounce_bonus = 16
			s["fx"] = ""
			s["fx_t"] = 0.0
		elif fx == "salvo":
			sh_splash = maxf(2.6, sh_splash) * 1.35
			dmg += 12
			s["fx"] = ""
			s["fx_t"] = 0.0
	var is_rail: bool = is_fg and UpgradeSystem.has_capstone(s, UpgradeSystem.STAT_RANGE)
	var is_he: bool = is_fg and UpgradeSystem.has_capstone(s, UpgradeSystem.STAT_POWER)
	# Sprint 04 P6 lag compensation (humans only; bots fire in server time).
	var lag_rw: float = float(s.get("lag_rw", 0.0)) if int(id) > 0 else 0.0
	var lag_ff: float = LagComp.forward_seconds(int(s.get("ping_ms", -1))) if int(id) > 0 else 0.0
	var first_new: int = host.shells.size()
	for pi in range(pellets):
		var d: Vector2 = base_dir
		var p: Vector2 = base_p
		if pellets > 1 and spread_deg > 0.0:
			var frac: float = (float(pi) / float(pellets - 1)) * 2.0 - 1.0
			d = base_dir.rotated(deg_to_rad(spread_deg * frac))
			p = s["p"] + d * 1.34
		elif pellets == 2 and barrel_off > 0.0:
			var side: float = -1.0 if pi == 0 else 1.0
			p = base_p + perp * (barrel_off * side)
		var shell: Dictionary = {
			"id": host.next_shell_id, "p": p, "y": shell_y, "dir": d, "owner": id, "life": shell_life,
			"max_life": shell_life, "dmg": dmg, "speed": sh_speed,
			"splash": sh_splash, "bounces": max_bounces, "bounce_bonus": bounce_bonus,
			"origin": p, "rail": is_rail, "he": is_he, "rw": lag_rw
		}
		host.next_shell_id += 1
		host.shells.append(shell)
	host._room_combat_event(0, base_p, id)
	if lag_ff > 0.0:
		# Fast-forward the new shells by the shooter's one-way latency against current
		# walls/cover (no tunnelling) and rewound targets.
		for si in range(host.shells.size() - 1, first_new - 1, -1):
			if step_shell(host, si, lag_ff):
				return


static func apply_shell_splash(host: Node, center: Vector2, shell_y: float, shooter_id: int, base_dmg: int, radius: float, exclude_id: int) -> void:
	if radius <= 0.0 or host.finished_match:
		return
	for target_id in host.players.keys():
		if int(target_id) == shooter_id or int(target_id) == exclude_id:
			continue
		if not ModeSystem.are_hostile(host, shooter_id, int(target_id), true):
			continue
		var target: Dictionary = host.players[target_id]
		if int(target["hp"]) <= 0 or float(target["shield"]) > 0.0:
			continue
		var dist: float = center.distance_to(Vector2(target["p"]))
		if dist > radius:
			continue
		var tgy: float = MapData.get_ground_height(host.map_data, target["p"])
		if absf(shell_y - (tgy + 0.65)) > 1.8:
			continue
		var splash_dmg: int = maxi(8, int(round(float(base_dmg) * lerpf(0.55, 0.22, clampf(dist / radius, 0.0, 1.0)))))
		damage_tank(host, int(target_id), shooter_id, Vector2(target["p"]), splash_dmg, 2)
		if host.finished_match:
			return


static func update_shells(host: Node, delta: float) -> void:
	if host.finished_match:
		return
	for i in range(host.shells.size() - 1, -1, -1):
		if step_shell(host, i, delta):
			return


## Advance shell `i` by `delta`. Returns true when the match finished (caller must stop).
static func step_shell(host: Node, i: int, delta: float) -> bool:
	var shell: Dictionary = host.shells[i]
	shell["life"] = float(shell["life"]) - delta
	if float(shell["life"]) <= 0.0:
		host.shells.remove_at(i)
		return false
	var old: Vector2 = shell["p"]
	var d: Vector2 = shell["dir"]
	var sp: float = float(shell.get("speed", host.SHELL_SPEED))
	var splash: float = float(shell.get("splash", 0.0))
	var step_count: int = maxi(1, int(ceilf(sp * delta / 0.16)))
	var hit: bool = false
	var bounced: bool = false
	var hit_point: Vector2 = old
	var direct_target_id: int = 0
	var shell_y: float = float(shell.get("y", 0.72))
	var prev_pt: Vector2 = old
	for j in range(step_count):
		var point: Vector2 = old + d * sp * delta * float(j + 1) / float(step_count)
		shell_y = MapData.get_ground_height(host.map_data, point) + 0.72
		if MapData.circle_hits_map(host.map_data, point, host.SHELL_RADIUS):
			var rem_bounces: int = int(shell.get("bounces", 0))
			if rem_bounces > 0:
				var hit_x: bool = MapData.circle_hits_map(host.map_data, Vector2(point.x, prev_pt.y), host.SHELL_RADIUS)
				var hit_y: bool = MapData.circle_hits_map(host.map_data, Vector2(prev_pt.x, point.y), host.SHELL_RADIUS)
				var new_d: Vector2 = d
				if hit_x and not hit_y:
					new_d.x = -new_d.x
				elif hit_y and not hit_x:
					new_d.y = -new_d.y
				else:
					new_d = -new_d
				shell["dir"] = new_d.normalized()
				shell["bounces"] = rem_bounces - 1
				shell["bounced_count"] = int(shell.get("bounced_count", 0)) + 1
				shell["dmg"] = int(shell.get("dmg", host.SHELL_DAMAGE)) + int(shell.get("bounce_bonus", 0))
				shell["p"] = prev_pt + shell["dir"] * 0.14
				shell["y"] = shell_y
				host._room_combat_event(5, point, int(shell["owner"]))
				bounced = true
				break
			host._room_combat_event(2 if splash > 0.0 else 1, point, 0)
			hit = true
			hit_point = point
			break
		prev_pt = point
		if BarrelSystem.check_shell_hit(host, point, shell_y, int(shell["owner"])):
			hit = true
			hit_point = point
			break
		if CoverSystem.check_shell_hit(host, point, shell_y, int(shell.get("dmg", host.SHELL_DAMAGE)), int(shell["owner"])):
			hit = true
			hit_point = point
			break
		for target_id in host.players.keys():
			if target_id == int(shell["owner"]):
				continue
			if not ModeSystem.are_hostile(host, int(shell["owner"]), int(target_id), true):
				continue
			var target: Dictionary = host.players[target_id]
			if int(target["hp"]) <= 0 or float(target["shield"]) > 0.0:
				continue
			var target_r: float = TankClasses.hitbox_radius(int(target.get("class_idx", 0)))
			var tp_v: Variant = LagComp.target_pos(host, shell, int(target_id), Vector2(target["p"]))
			if tp_v == null:
				continue
			var tp: Vector2 = tp_v
			if point.distance_squared_to(tp) <= pow(target_r + host.SHELL_RADIUS, 2.0):
				var target_gy: float = MapData.get_ground_height(host.map_data, tp)
				if absf(shell_y - (target_gy + 0.65)) > 1.05:
					continue
				direct_target_id = int(target_id)
				hit_point = point
				var shooter_id_h: int = int(shell["owner"])
				var hit_dmg: int = int(shell.get("dmg", host.SHELL_DAMAGE))
				var is_rail_crit: bool = bool(shell.get("rail", false)) and point.distance_to(Vector2(shell.get("origin", point))) >= UpgradeSystem.RANGE_CAPSTONE_CRIT_DIST
				if is_rail_crit:
					hit_dmg = int(round(float(hit_dmg) * UpgradeSystem.RANGE_CAPSTONE_CRIT_MULT))
				var is_crit_hit: bool = is_rail_crit or int(shell.get("bounced_count", 0)) > 0 or (host.players.has(shooter_id_h) and str(host.players[shooter_id_h].get("fx", "")) == "power")
				damage_tank(host, target_id, shooter_id_h, point, hit_dmg, 1 if is_crit_hit else 0)
				hit = true
				break
		if hit:
			break
	if host.finished_match:
		return true
	if hit:
		if splash > 0.0:
			apply_shell_splash(host, hit_point, shell_y, int(shell["owner"]), int(shell.get("dmg", host.SHELL_DAMAGE)), splash, direct_target_id)
			if host.finished_match:
				return true
		host.shells.remove_at(i)
	elif not bounced:
		shell["p"] = old + d * sp * delta
		shell["y"] = shell_y
	return false


static func damage_tank(host: Node, target_id: int, shooter_id: int, point: Vector2, damage: int, dmg_kind: int = 0) -> void:
	var t: Dictionary = host.players[target_id]
	t["spawn_swap_ok"] = false
	var shield_dmg: int = 0
	var rem_dmg: int = damage
	if UpgradeSystem.is_forge(host):
		var sh_res: Dictionary = UpgradeSystem.absorb_shield_damage(t, damage)
		shield_dmg = int(sh_res["shield_dmg"])
		rem_dmg = int(sh_res["hp_dmg"])
		if shield_dmg > 0:
			host._room_damage_number_event(Vector2(t["p"]), shield_dmg, 4, shooter_id)
	elif str(t.get("fx", "")) == "iron_shield" and int(t.get("iron_shield_hp", 0)) > 0:
		var ishd: int = int(t.get("iron_shield_hp", 0))
		shield_dmg = mini(ishd, rem_dmg)
		rem_dmg -= shield_dmg
		t["iron_shield_hp"] = ishd - shield_dmg
		if shield_dmg > 0:
			host._room_damage_number_event(Vector2(t["p"]), shield_dmg, 4, shooter_id)
		if int(t["iron_shield_hp"]) <= 0:
			t["fx"] = ""
			t["fx_t"] = 0.0
	if str(t.get("fx", "")) == "cloak" and (shield_dmg > 0 or rem_dmg > 0):
		t["fx"] = ""
		t["fx_t"] = 0.0
	var old_hp: int = int(t["hp"])
	var new_hp: int = maxi(0, old_hp - rem_dmg)
	var hp_actual: int = maxi(0, old_hp - new_hp)
	var actual_dmg: int = shield_dmg + hp_actual
	t["hp"] = new_hp
	t["dmg_taken"] = int(t.get("dmg_taken", 0)) + actual_dmg
	if hp_actual > 0:
		var pop_kind: int = 2 if shooter_id == 0 else dmg_kind
		if pop_kind == 0 and new_hp > 0:
			var max_hp_t: int = maxi(1, int(t.get("max_hp", TankClasses.max_hp(int(t.get("class_idx", 0))))))
			if float(new_hp) / float(max_hp_t) <= 0.30:
				pop_kind = 5
		host._room_damage_number_event(Vector2(t["p"]), hp_actual, pop_kind, shooter_id)
	if host.players.has(shooter_id) and shooter_id != target_id:
		host.players[shooter_id]["dmg_dealt"] = int(host.players[shooter_id].get("dmg_dealt", 0)) + actual_dmg
		host.players[shooter_id]["shots_hit"] = int(host.players[shooter_id].get("shots_hit", 0)) + 1
		if UpgradeSystem.is_forge(host) and not ModeSystem.is_same_team(host, shooter_id, target_id):
			UpgradeSystem.on_damage_dealt(host, shooter_id, actual_dmg)
	if int(t["hp"]) > 0:
		host._room_combat_event(1, point, shooter_id)
		host._send_lifecycle()
		return
	t["deaths"] = int(t["deaths"]) + 1
	t["streak"] = 0
	t["respawn"] = ModeSystem.respawn_seconds_for(host.game_mode)
	t["fx"] = ""
	t["fx_t"] = 0.0
	host._room_combat_event(2, t["p"], shooter_id)
	var victim_name: String = str(t.get("name", "P%d" % (int(t["slot"]) + 1)))
	var cam_killer_name: String = "EXPLOSIVE BARREL" if shooter_id == 0 else ("SELF" if shooter_id == target_id else "")
	var cam_killer_class: int = -1
	if host.players.has(shooter_id):
		var killer: Dictionary = host.players[shooter_id]
		var killer_name: String = str(killer.get("name", "P%d" % (int(killer["slot"]) + 1)))
		if shooter_id != target_id:
			cam_killer_name = killer_name
			cam_killer_class = int(killer.get("class_idx", 0))
		var is_ff_kill: bool = shooter_id != target_id and ModeSystem.is_same_team(host, shooter_id, target_id)
		if not is_ff_kill:
			killer["kills"] = int(killer["kills"]) + 1
			var new_streak: int = int(killer.get("streak", 0)) + 1
			killer["streak"] = new_streak
			killer["best_streak"] = maxi(int(killer.get("best_streak", 0)), new_streak)
			var kill_dist: float = Vector2(killer["p"]).distance_to(Vector2(t["p"]))
			killer["longest_kill_m"] = maxf(float(killer.get("longest_kill_m", 0.0)), kill_dist)
			print("KILL shooter=%d target=%d score=%d" % [shooter_id, target_id, int(killer["kills"])])
			var k_tag: String = TankClasses.class_short(int(killer.get("class_idx", 0)))
			var v_tag: String = TankClasses.class_short(int(t.get("class_idx", 0)))
			var k_rk: String = host.ProgressionSystem.rank_tag(int(killer.get("rank", 0)))
			var v_rk: String = host.ProgressionSystem.rank_tag(int(t.get("rank", 0)))
			host._room_feed_event("%s [%s] %s destroyed %s [%s] %s" % [k_rk, k_tag, killer_name, v_rk, v_tag, victim_name], "ff9a62")
			if new_streak >= 2:
				var streak_txt: String = "DOUBLE KILL!" if new_streak == 2 else ("TRIPLE KILL!" if new_streak == 3 else ("RAMPAGE!" if new_streak == 4 else "UNSTOPPABLE!"))
				host._room_streak_event(shooter_id, killer_name, streak_txt, new_streak)
			if UpgradeSystem.is_forge(host):
				UpgradeSystem.on_kill(host, shooter_id, target_id)
		else:
			host._room_feed_event("TEAMKILL! %s destroyed teammate %s" % [killer_name, victim_name], "ff6557")
		var killer_hp_left: int = int(killer["hp"]) if shooter_id != target_id else -1
		if host._is_connected_enet_peer(target_id):
			host.killed_by_event.rpc_id(target_id, shooter_id, cam_killer_name, cam_killer_class, actual_dmg, killer_hp_left)
		if ModeSystem.on_kill(host, shooter_id, target_id):
			return
	elif host._is_connected_enet_peer(target_id):
		host.killed_by_event.rpc_id(target_id, shooter_id, cam_killer_name, cam_killer_class, actual_dmg, -1)
	host._send_lifecycle()


static func respawn(host: Node, id: int) -> void:
	var state: Dictionary = host.players[id]
	var slot: int = int(state["slot"])
	var cidx: int = TankClasses.clamp_class(int(state.get("pending_class_idx", state.get("class_idx", 0))))
	if host.game_mode == "evolution":
		cidx = TankClasses.clamp_class(int(state.get("class_idx", 0)))
	elif host.class_rule != "all":
		cidx = ModeSystem.forced_class_for_rule(host.class_rule, host.bubble_rng, cidx)
	var fresh: Dictionary = host._initial_player(slot, cidx)
	fresh["team"] = int(state.get("team", 0))
	if not host._place_player_at_free_spawn(fresh, id):
		return
	fresh["spawn_p"] = Vector2(fresh["p"])
	fresh["spawn_swap_ok"] = true
	if host.game_mode == "instagib":
		fresh["shield"] = 0.7
	if UpgradeSystem.is_forge(host):
		UpgradeSystem.preserve_on_respawn(state, fresh)
		if host.sudden_death_active:
			fresh["hp"] = 1
			fresh["max_hp"] = 1
			fresh["es"] = 0.0
	elif host.game_mode == "instagib" or host.sudden_death_active:
		fresh["hp"] = 1
		fresh["max_hp"] = 1
	elif host.game_mode == "juggernaut" and id == host.boss_id:
		var bmax: int = int(round(float(TankClasses.max_hp(cidx)) * 3.0))
		fresh["hp"] = bmax
		fresh["max_hp"] = bmax
	else:
		fresh["max_hp"] = TankClasses.max_hp(cidx)
	fresh["seq"] = state["seq"]
	fresh["kills"] = state["kills"]
	fresh["deaths"] = state["deaths"]
	fresh["dmg_dealt"] = int(state.get("dmg_dealt", 0))
	fresh["shots_fired"] = int(state.get("shots_fired", 0))
	fresh["shots_hit"] = int(state.get("shots_hit", 0))
	fresh["dmg_taken"] = int(state.get("dmg_taken", 0))
	fresh["healed"] = int(state.get("healed", 0))
	fresh["best_streak"] = int(state.get("best_streak", 0))
	fresh["mode_pts"] = float(state.get("mode_pts", 0.0))
	fresh["zone_t"] = float(state.get("zone_t", 0.0))
	fresh["captures"] = int(state.get("captures", 0))
	fresh["longest_kill_m"] = float(state.get("longest_kill_m", 0.0))
	fresh["ping_ms"] = int(state.get("ping_ms", -1))
	fresh["color_idx"] = int(state.get("color_idx", -1))
	fresh["team"] = int(state.get("team", 0))
	fresh["name"] = state.get("name", "P%d" % (slot + 1))
	fresh["rate_drops"] = state.get("rate_drops", 0)
	fresh["is_bot"] = bool(state.get("is_bot", int(id) < 0))
	host.players[id] = fresh
	if int(id) < 0:
		host.bot_brains[id] = BotAI._new_brain(Vector2(fresh["p"]), float(fresh["turret"]), int(id))
	host._send_lifecycle()
