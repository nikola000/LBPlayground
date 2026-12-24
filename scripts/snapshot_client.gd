extends RefCounted
## Client snapshot/lifecycle ingestion, jitter estimation, combat/damage VFX events,
## and per-frame world interpolation (tanks, shells, bubbles, zones, team bases).
## Extracted from main.gd. Sprint 04 P5: remote tanks/shells use interp_buffer.gd.

const InterpBuffer = preload("res://scripts/interp_buffer.gd")


static func receive_snapshot(host: Node, snapshot: Dictionary) -> void:
	if host.is_dedicated:
		return
	if host.sim_lag_ms > 0.0:
		if randf() < host.sim_loss:
			return
		var jit: float = randf_range(-host.sim_jitter_ms, host.sim_jitter_ms)
		host.sim_queue.append({"at": Time.get_ticks_msec() + int(maxf(0.0, host.sim_lag_ms + jit)), "kind": 0, "snap": snapshot})
		return
	_ingest_snapshot(host, snapshot)


## Dev/test-only: release delayed snapshots (simulated 4G latency/jitter/loss).
static func pump_sim_lag(host: Node) -> void:
	var now_ms: int = Time.get_ticks_msec()
	host.sim_queue.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["at"]) < int(b["at"]))
	while not host.sim_queue.is_empty() and int(host.sim_queue[0]["at"]) <= now_ms:
		var e: Dictionary = host.sim_queue.pop_front()
		if int(e["kind"]) == 0:
			_ingest_snapshot(host, e["snap"])
		else:
			_ingest_lifecycle(host, e["snap"])


static func _ingest_snapshot(host: Node, snapshot: Dictionary) -> void:
	var work_started: int = Time.get_ticks_usec()
	var received_ms: int = Time.get_ticks_msec()
	if host.last_snapshot_ms > 0:
		var snap_gap: int = received_ms - host.last_snapshot_ms
		host.peak_snapshot_gap_ms = maxi(host.peak_snapshot_gap_ms, snap_gap)
		if snap_gap > 0 and snap_gap < 600:
			var dev: float = absf(float(snap_gap) - host.net_snap_interval_ms)
			host.net_jitter_ms = lerpf(host.net_jitter_ms, dev, 0.14)
			host.net_snap_interval_ms = lerpf(host.net_snap_interval_ms, clampf(float(snap_gap), 40.0, 140.0), 0.10)
	host.last_snapshot_ms = received_ms
	host.snapshot_count += 1
	apply_state(host, snapshot)
	host.peak_snapshot_work_us = maxi(host.peak_snapshot_work_us, Time.get_ticks_usec() - work_started)


static func receive_lifecycle(host: Node, snapshot: Dictionary) -> void:
	if host.is_dedicated:
		return
	if host.sim_lag_ms > 0.0:
		host.sim_queue.append({"at": Time.get_ticks_msec() + int(host.sim_lag_ms), "kind": 1, "snap": snapshot})
		return
	_ingest_lifecycle(host, snapshot)


static func _ingest_lifecycle(host: Node, snapshot: Dictionary) -> void:
	var serial: int = int(snapshot.get("serial", -1))
	if serial <= host.last_lifecycle_serial:
		return
	host.last_lifecycle_serial = serial
	host.lifecycle_count += 1
	apply_state(host, snapshot)


static func apply_state(host: Node, snapshot: Dictionary) -> void:
	var server_proto: int = int(snapshot.get("proto", 0))
	if server_proto != host.PROTOCOL_VERSION:
		host._reset_connection("Version mismatch (client v%d, server v%d). Update LBTanks." % [host.PROTOCOL_VERSION, server_proto])
		return
	var serial: int = int(snapshot.get("serial", -1))
	if serial <= host.last_state_serial:
		return
	host.last_state_serial = serial
	var snap_tick: int = int(snapshot.get("st", -1))
	if snap_tick >= 0:
		InterpBuffer.update_clock(host.interp_clock, snap_tick, float(Time.get_ticks_usec()) / 1000.0)
	# Carry forward cached static room metadata when receiving slim 15 Hz snapshots.
	if not host.current_result.is_empty():
		for rk in ["mode", "bots", "bdiff", "humans", "room", "priv", "host", "pfreq", "mlen", "wrule", "stgt", "crule", "ff", "sd", "tod", "mmap", "lay", "rpad", "tc", "tcol"]:
			if not snapshot.has(rk) and host.current_result.has(rk):
				snapshot[rk] = host.current_result[rk]
	var prev_mmap: bool = bool(host.current_result.get("mmap", true))
	host.current_result = snapshot
	var my_peer_id: int = host.multiplayer.get_unique_id() if host.multiplayer != null else 0
	var afk_dict: Dictionary = snapshot.get("afk", {}) if snapshot.get("afk", null) is Dictionary else {}
	if my_peer_id > 0 and afk_dict.has(my_peer_id):
		var my_afk: Array = afk_dict[my_peer_id]
		var next_stage: int = int(my_afk[0]) if my_afk.size() > 0 else 0
		var next_rem: int = int(my_afk[1]) if my_afk.size() > 1 else 0
		if next_stage == 1 and (host.local_afk_stage != 1 or (next_rem != host.local_afk_rem and (next_rem == 30 or next_rem == 15 or next_rem <= 10))):
			host._play_sound("ui_click", 0.10 if next_rem <= 5 else 0.04)
		host.local_afk_stage = next_stage
		host.local_afk_rem = next_rem
	else:
		host.local_afk_stage = 0
		host.local_afk_rem = 0
	if str(host.current_result.get("mode", "ffa")) == "forge" and snapshot.has("fg"):
		host.forge_states = snapshot.get("fg", {})
	elif str(host.current_result.get("mode", "ffa")) != "forge":
		host.forge_states.clear()
		host.forge_drawer_open = false
	var next_mmap: bool = bool(host.current_result.get("mmap", true))
	if is_instance_valid(host.minimap) and host.minimap.visible != next_mmap:
		host.minimap.visible = next_mmap
	if not next_mmap and is_instance_valid(host.minimap_overlay) and host.minimap_overlay.visible:
		host._toggle_minimap_expanded(false)
	if prev_mmap != next_mmap:
		host.SettingsStore.apply_hud_layout(host)
	if snapshot.has("tod"):
		var snap_tod: int = clampi(int(snapshot.get("tod", 0)), 0, host.ArenaVisuals.TIME_OF_DAY_NAMES.size() - 1)
		if snap_tod != host.time_of_day_idx:
			host.time_of_day_idx = snap_tod
			var loc_id: int = host.multiplayer.get_unique_id() if host.connected else 0
			host.ArenaVisuals.apply_time_of_day(host.world_root, host.tank_pool, host.time_of_day_idx, loc_id)
			if is_instance_valid(host.time_of_day_btn):
				host.time_of_day_btn.text = "TIME OF DAY: %s" % host.ArenaVisuals.TIME_OF_DAY_NAMES[host.time_of_day_idx]
	if snapshot.has("room"):
		host.current_room_code = str(snapshot.get("room", host.current_room_code))
	if snapshot.has("priv"):
		host.current_room_private = bool(snapshot.get("priv", host.current_room_private))
	if snapshot.has("host"):
		host.current_room_host_id = int(snapshot.get("host", host.current_room_host_id))
	var snap_round: int = int(snapshot.get("round", 0))
	var snap_active: bool = bool(snapshot.get("active", false))
	var snap_done: bool = bool(snapshot.get("finished", false))
	if snap_active and not snap_done and snap_round > 0 and snap_round != host.last_announced_round:
		host.last_announced_round = snap_round
		var smode: String = str(snapshot.get("mode", "ffa"))
		var mode_tag: String = host.ModeSystem.mode_label(smode)
		host._show_center_banner("ROUND %d  •  FIGHT!" % snap_round, Color("6ef0a8"), 1.55)
		host._push_feed("Round %d started (%s)" % [snap_round, mode_tag], Color("6ef0a8"))
		host._play_sound("buff", 0.02)
	var raw_players: Dictionary = snapshot.get("p", {})
	var visible_now: Dictionary = {}
	var my_id: int = host.multiplayer.get_unique_id() if host.connected else 0
	var now_snap_ms: int = Time.get_ticks_msec()
	for key in raw_players.keys():
		var id: int = int(key)
		var data: Array = raw_players[key]
		if data.size() < 9:
			continue
		var had_prev: bool = host.targets.has(id)
		# Merge slim 15-element dynamic snapshot tuple into cached 28-element player record.
		if data.size() == 15 and had_prev and host.targets[id].size() >= 25:
			var merged: Array = host.targets[id].duplicate()
			for mi in range(14):
				merged[mi] = data[mi]
			merged[21] = data[14]
			data = merged
			raw_players[key] = merged
		var prev_hp: int = int(host.targets[id][3]) if had_prev else int(data[3])
		visible_now[id] = true
		var new_p: Vector2 = data[0]
		var new_yaw: float = float(data[1])
		if host.tank_motion.has(id) and had_prev and prev_hp > 0 and int(data[3]) > 0:
			var prev_m: Dictionary = host.tank_motion[id]
			var dt_s: float = float(now_snap_ms - int(prev_m["recv_ms"])) / 1000.0
			var dp: Vector2 = new_p - Vector2(prev_m["pos"])
			if dt_s > 0.015 and dt_s < 0.50 and dp.length_squared() < 36.0:
				# Guard against WAN packet bursts (two 15 Hz snapshots arriving ~16 ms apart).
				var eff_dt: float = maxf(dt_s, 0.055)
				var raw_vel: Vector2 = (dp / eff_dt).limit_length(26.0)
				var raw_yvel: float = clampf(angle_difference(float(prev_m["yaw"]), new_yaw) / eff_dt, -6.0, 6.0)
				var stopped_srv: bool = data.size() > 11 and absf(float(data[10])) < 0.04 and dp.length_squared() < 0.01
				var vel_alpha: float = 0.72 if stopped_srv else 0.45
				var sm_vel: Vector2 = Vector2(prev_m["vel"]).lerp(Vector2.ZERO if stopped_srv else raw_vel, vel_alpha)
				var sm_yvel: float = lerpf(float(prev_m["yaw_vel"]), raw_yvel, 0.45)
				host.tank_motion[id] = {"pos": new_p, "yaw": new_yaw, "vel": sm_vel, "yaw_vel": sm_yvel, "recv_ms": now_snap_ms}
			else:
				host.tank_motion[id] = {"pos": new_p, "yaw": new_yaw, "vel": Vector2.ZERO, "yaw_vel": 0.0, "recv_ms": now_snap_ms}
		else:
			host.tank_motion[id] = {"pos": new_p, "yaw": new_yaw, "vel": Vector2.ZERO, "yaw_vel": 0.0, "recv_ms": now_snap_ms}
		host.targets[id] = data
		if id != my_id and snap_tick >= 0:
			if int(data[3]) > 0:
				if not host.interp_bufs.has(id):
					host.interp_bufs[id] = []
				InterpBuffer.push(host.interp_bufs[id], snap_tick, new_p, new_yaw, float(data[2]))
			else:
				host.interp_bufs.erase(id)
		if id == my_id:
			if int(data[3]) > 0 and not bool(snapshot.get("lobby", false)) and not bool(snapshot.get("finished", false)):
				var ack_seq: int = int(data[9])
				while not host.pending_inputs.is_empty() and int(host.pending_inputs[0]["seq"]) <= ack_seq:
					host.pending_inputs.pop_front()
				var r_pos: Vector2 = new_p
				var r_yaw: float = new_yaw
				var r_cidx: int = int(data[24]) if data.size() > 24 else 0
				var r_fx: String = str(data[12]) if data.size() > 12 else ""
				for inp in host.pending_inputs:
					var stepped: Array = host._step_tank_2d(
						r_pos, r_yaw, float(inp["thr"]), float(inp["str"]),
						r_cidx, r_fx, bool(inp["dash"]), float(inp["dt"])
					)
					r_pos = stepped[0]
					r_yaw = float(stepped[1])
				host.local_auth_pos = r_pos
				host.local_auth_yaw = r_yaw
				host.local_auth_valid = true
			else:
				host.pending_inputs.clear()
				host.local_auth_valid = false
				host.local_pred_dash_t = 0.0
		if not host.visual_tanks.has(id):
			host._create_tank(id, int(data[6]), data[0])
			host.visual_tanks[id]["root"].rotation.y = float(data[1])
			host.turret_world_yaws[id] = float(data[2])
			host.visual_tanks[id]["turret"].rotation.y = wrapf(float(data[2]) - float(data[1]), -PI, PI)
		var disp_tag: String = host._display_name(id, data)
		if host.visual_tanks[id]["tag"].text != disp_tag:
			host.visual_tanks[id]["tag"].text = disp_tag
		host.ArenaVisuals.set_tank_skin(host.visual_tanks[id], int(data[27]) if data.size() > 27 else 0)
		host.ArenaVisuals.set_tank_color(host.visual_tanks[id], host._tank_color_for(data))
		host.ArenaVisuals.set_tank_class(host.visual_tanks[id], int(data[24]) if data.size() > 24 else 0)
		if had_prev and prev_hp > 0:
			var new_hp: int = int(data[3])
			var tpos: Vector2 = data[0]
			var gy: float = host.MapData.get_ground_height(host.map_data, tpos)
			if new_hp < prev_hp:
				var dmg_amt: int = prev_hp - new_hp
				var big_hit: bool = dmg_amt >= host.POWER_SHELL_DAMAGE
				host.ArenaVisuals.spawn_floating_text(host, host.world_root, tpos, gy + 2.15, "-%d%s" % [dmg_amt, "!" if big_hit else ""], Color("ffcf54") if big_hit else Color("ff786b"), big_hit)
				if id == my_id:
					host.damage_flash = maxf(host.damage_flash, 0.45)
			elif new_hp > prev_hp:
				var heal_amt: int = new_hp - prev_hp
				host.ArenaVisuals.spawn_floating_text(host, host.world_root, tpos, gy + 2.15, "+%d HP" % heal_amt, Color("6ef0a8"), false)
	for id in host.visual_tanks.keys():
		if not visible_now.has(id):
			host._release_tank(int(id))
	host._track_local_profile_stats(snapshot, my_id)
	var seen_shells: Dictionary = {}
	var incoming_shells: Array = snapshot.get("s", [])
	for entry in incoming_shells:
		var shell_id: int = int(entry[0])
		var p: Vector2 = entry[1]
		seen_shells[shell_id] = true
		if host.shell_motion.has(shell_id):
			var prev_sm: Dictionary = host.shell_motion[shell_id]
			var s_dt: float = float(now_snap_ms - int(prev_sm["recv_ms"])) / 1000.0
			if s_dt > 0.015 and s_dt < 0.35:
				var eff_s_dt: float = maxf(s_dt, 0.055)
				var s_vel: Vector2 = ((p - Vector2(prev_sm["pos"])) / eff_s_dt).limit_length(44.0)
				var prev_v: Vector2 = Vector2(prev_sm["vel"])
				host.shell_motion[shell_id] = {
					"pos": p,
					"vel": s_vel if prev_v == Vector2.ZERO else prev_v.lerp(s_vel, 0.65),
					"recv_ms": now_snap_ms
				}
			else:
				host.shell_motion[shell_id] = {"pos": p, "vel": Vector2.ZERO, "recv_ms": now_snap_ms}
		else:
			host.shell_motion[shell_id] = {"pos": p, "vel": Vector2.ZERO, "recv_ms": now_snap_ms}
		host.shell_targets[shell_id] = p
		if snap_tick >= 0 and entry.size() > 2 and int(entry[2]) != my_id:
			if not host.shell_interp.has(shell_id):
				host.shell_interp[shell_id] = []
			InterpBuffer.push(host.shell_interp[shell_id], snap_tick, p)
		if not host.visual_shells.has(shell_id):
			host._create_shell(
				shell_id, p,
				int(entry[2]) if entry.size() > 2 else 0,
				float(entry[3]) if entry.size() > 3 else 2.1,
				bool(entry[4]) if entry.size() > 4 else false,
				bool(entry[5]) if entry.size() > 5 else false,
				bool(entry[6]) if entry.size() > 6 else false
			)
	for rp in host.visual_repair_pads.values():
		host.ArenaVisuals.update_repair_pad_view(rp, float(rp.get("cd_ratio", 0.0)), host.bubble_anim_time)
	for shell_id in host.visual_shells.keys():
		if not seen_shells.has(shell_id):
			if host.shell_interp.has(shell_id) and not host.shell_dying.has(shell_id):
				# Remote shell: let it finish its buffered (delayed) path before freeing.
				host.shell_dying[shell_id] = now_snap_ms + int(minf(host.interp_delay_ms + 40.0, 260.0))
				continue
			if host.shell_dying.has(shell_id):
				continue
			free_shell_visual(host, shell_id)
	if snapshot.has("b"):
		var seen_bubbles: Dictionary = {}
		var incoming_bubbles: Array = snapshot.get("b", [])
		for entry in incoming_bubbles:
			var bid: int = int(entry[0])
			var bpos: Vector2 = entry[1]
			var bkind: String = str(entry[2])
			var is_mystery: bool = bool(entry[3]) if entry.size() > 3 else false
			seen_bubbles[bid] = true
			if not host.visual_bubbles.has(bid):
				host._create_bubble(bid, bpos, bkind, is_mystery)
				if is_mystery:
					host._add_minimap_ping(bpos, Color("ffd859"), 2.4)
		for bid in host.visual_bubbles.keys():
			if not seen_bubbles.has(bid):
				if is_instance_valid(host.visual_bubbles[bid]["root"]):
					host.visual_bubbles[bid]["root"].queue_free()
				host.visual_bubbles.erase(bid)
	if snapshot.has("br"):
		var seen_barrels: Dictionary = {}
		var incoming_barrels: Array = snapshot.get("br", [])
		for entry in incoming_barrels:
			var brid: int = int(entry[0])
			var brpos: Vector2 = entry[1]
			seen_barrels[brid] = true
			if not host.visual_barrels.has(brid):
				host.visual_barrels[brid] = host.ArenaVisuals.create_barrel_view(host.world_root, brpos, host.MapData.get_ground_height(host.map_data, brpos))
		for brid in host.visual_barrels.keys():
			if not seen_barrels.has(brid):
				if is_instance_valid(host.visual_barrels[brid]):
					host.visual_barrels[brid].queue_free()
				host.visual_barrels.erase(brid)
		var seen_covers: Dictionary = {}
		var incoming_covers: Array = snapshot.get("cv", [])
		for centry in incoming_covers:
			var cvid: int = int(centry[0])
			var cvpos: Vector2 = centry[1]
			var cvkind: int = int(centry[2])
			var cvhp: int = int(centry[3])
			var cvmax: int = int(centry[4])
			seen_covers[cvid] = true
			if not host.visual_covers.has(cvid):
				host.visual_covers[cvid] = host.ArenaVisuals.create_cover_view(host.world_root, cvpos, host.MapData.get_ground_height(host.map_data, cvpos), cvkind)
			host.ArenaVisuals.update_cover_damage(host.visual_covers[cvid], cvhp, cvmax)
		for cvid in host.visual_covers.keys():
			if not seen_covers.has(cvid):
				var croot: Node3D = host.visual_covers[cvid].get("root") as Node3D
				if is_instance_valid(croot):
					croot.queue_free()
				host.visual_covers.erase(cvid)
	if snapshot.has("rpads"):
		var seen_rpads: Dictionary = {}
		var incoming_rpads: Array = snapshot.get("rpads", [])
		for rentry in incoming_rpads:
			var rpid: int = int(rentry[0])
			var rppos: Vector2 = rentry[1]
			var rpcd: float = float(rentry[2]) if rentry.size() > 2 else 0.0
			seen_rpads[rpid] = true
			if not host.visual_repair_pads.has(rpid):
				host.visual_repair_pads[rpid] = host.ArenaVisuals.create_repair_pad_view(host.world_root, rppos, host.MapData.get_ground_height(host.map_data, rppos))
			host.visual_repair_pads[rpid]["cd_ratio"] = rpcd
		for rpid in host.visual_repair_pads.keys():
			if not seen_rpads.has(rpid):
				var rroot: Node3D = host.visual_repair_pads[rpid].get("root") as Node3D
				if is_instance_valid(rroot):
					rroot.queue_free()
				host.visual_repair_pads.erase(rpid)
	var seen_mines: Dictionary = {}
	var incoming_mines: Array = snapshot.get("mn", [])
	for entry in incoming_mines:
		var mid: int = int(entry[0])
		var mpos: Vector2 = entry[1]
		var armed: bool = bool(entry[3]) if entry.size() > 3 else true
		seen_mines[mid] = true
		if not host.visual_mines.has(mid):
			host.visual_mines[mid] = host._create_mine_visual(mpos, armed)
		else:
			var mnode: Node3D = host.visual_mines[mid]
			var led: MeshInstance3D = mnode.get_node_or_null("MineLed") as MeshInstance3D
			if led != null and led.material_override is StandardMaterial3D:
				(led.material_override as StandardMaterial3D).albedo_color = Color("ff3b30") if armed else Color("ffd166")
				(led.material_override as StandardMaterial3D).emission = Color("ff3b30") if armed else Color("ffd166")
	for mid in host.visual_mines.keys():
		if not seen_mines.has(mid):
			if is_instance_valid(host.visual_mines[mid]):
				host.visual_mines[mid].queue_free()
			host.visual_mines.erase(mid)
	if host.targets.has(my_id) and host.targets[my_id].size() > 21:
		host.local_dash_cd = float(host.targets[my_id][21])
	host._update_hud()


static func free_shell_visual(host: Node, shell_id: int) -> void:
	if host.visual_shells.has(shell_id):
		if is_instance_valid(host.visual_shells[shell_id]):
			host.visual_shells[shell_id].queue_free()
		host.visual_shells.erase(shell_id)
	if host.visual_arty_rings.has(shell_id):
		if is_instance_valid(host.visual_arty_rings[shell_id]):
			host.visual_arty_rings[shell_id].queue_free()
		host.visual_arty_rings.erase(shell_id)
	host.shell_targets.erase(shell_id)
	host.shell_motion.erase(shell_id)
	host.shell_launches.erase(shell_id)
	host.shell_interp.erase(shell_id)
	host.shell_dying.erase(shell_id)


static func combat_event(host: Node, kind: int, pos: Vector2, owner: int = 0) -> void:
	if host.is_dedicated:
		return
	var my_id: int = host.multiplayer.get_unique_id() if host.connected else 0
	var ground_y: float = host.MapData.get_ground_height(host.map_data, pos)
	if kind == 0:
		var muzzle: Vector3 = host._rendered_muzzle(owner, Vector3(pos.x, ground_y + 0.89, pos.y))
		var mp := Vector2(muzzle.x, muzzle.z)
		var powered: bool = host.targets.has(owner) and host.targets[owner].size() > 12 and str(host.targets[owner][12]) == "power"
		if host.visual_tanks.has(owner) and host.visual_tanks[owner].has("barrel"):
			host.visual_tanks[owner]["barrel"].position.z = 0.34 if powered else 0.28
			host.TankVisuals.kick_recoil(host.visual_tanks[owner], powered)
		if owner == my_id:
			var my_fx: String = str(host.targets[my_id][12]) if host.targets.has(my_id) and host.targets[my_id].size() > 12 else ""
			var my_cls: int = int(host.targets[my_id][24]) if host.targets.has(my_id) and host.targets[my_id].size() > 24 else host.preferred_class_idx
			host._add_camera_shake(host.AimAssist.shot_shake(my_cls, powered, host.camera_shake_mode))
			host.reload_duration = host.TankClasses.fire_cooldown(my_cls, my_fx)
			host.reload_timer = host.reload_duration
		elif owner != 0:
			host._add_minimap_ping(pos, Color("ff8c5a"), 1.2)
		var muzzle_yaw: float = float(host.turret_world_yaws.get(owner, float(host.targets[owner][2]) if host.targets.has(owner) else 0.0))
		var muzzle_dir := Vector2(-sin(muzzle_yaw), -cos(muzzle_yaw))
		host.ArenaVisuals.spawn_muzzle_vfx(host, host.world_root, mp, muzzle.y, powered, muzzle_dir)
		var owner_cls: int = int(host.targets[owner][24]) if host.targets.has(owner) and host.targets[owner].size() > 24 else 0
		var shoot_key: String = "power_shoot" if powered else host._class_shoot_sound(owner_cls)
		host._play_sound_at(shoot_key, pos, 0.045, 0.5 if powered else 0.0, owner == my_id and my_id != 0)
		if owner == my_id and my_id != 0:
			host._vibrate(14)
			if bool(host.get("tutorial_active")):
				host.TutorialController.on_real_fire(host)
	elif kind == 1:
		var is_my_hit: bool = owner == my_id and my_id != 0
		host.ArenaVisuals.spawn_impact_vfx(host, host.world_root, pos, ground_y + 0.84, is_my_hit)
		host._place_scorch(pos, 1.55 if is_my_hit else 1.25)
		var imp_key: String = "impact_2" if randf() < 0.5 else "impact"
		host._play_sound_at(imp_key, pos, 0.06, -0.5, false)
		if is_my_hit:
			if host.special_hit_audio_t <= 0.0:
				host._play_sound("hit", 0.03, -5.0)
				host._show_hit_marker("HIT", Color("fff0a6"))
			host._vibrate(22)
			host._record_practice_hit(pos)
		elif owner != 0 and owner != my_id and host.targets.has(my_id) and Vector2(host.targets[my_id][0]).distance_to(pos) < 3.2:
			var src_pos: Vector2 = Vector2(host.targets[owner][0]) if host.targets.has(owner) else pos
			var att_cls: int = int(host.targets[owner][24]) if host.targets.has(owner) and host.targets[owner].size() > 24 else 0
			host._add_camera_shake(host.AimAssist.hit_received_shake(att_cls, host.camera_shake_mode))
			host._add_hit_indicator(src_pos)
			host._vibrate(36)
	elif kind == 2:
		var vpose: Dictionary = host.BattlefieldFx.find_victim_pose(host, pos, owner)
		host.BattlefieldFx.spawn_wreck(host, pos, float(vpose["hull_yaw"]), float(vpose["turret_yaw"]), int(vpose["class_idx"]))
		host.ArenaVisuals.spawn_explosion_vfx(host, host.world_root, pos, ground_y + 0.90)
		host._place_scorch(pos, 3.4)
		var exp_ref: Vector2 = Vector2(host.targets[my_id][0]) if host.targets.has(my_id) else Vector2(host.camera_anchor.x, host.camera_anchor.z)
		var exp_shake: float = host.AimAssist.explosion_shake(exp_ref.distance_to(pos), 28.0, 0.36, host.camera_shake_mode)
		var victim_near_me: bool = owner != 0 and owner != my_id and host.targets.has(my_id) and Vector2(host.targets[my_id][0]).distance_to(pos) < 3.2
		if victim_near_me:
			exp_shake = maxf(exp_shake, host.AimAssist.scale_shake(0.30, host.camera_shake_mode))
		host._add_camera_shake(exp_shake)
		host._play_sound_at("boom", pos, 0.05, 1.0, false)
		if owner == my_id and my_id != 0:
			host._play_sound("kill_confirm", 0.02, -4.0)
			host._show_hit_marker("ELIMINATED!", Color("ff8057"), true)
			host._vibrate(55)
		elif victim_near_me:
			var src_pos2: Vector2 = Vector2(host.targets[owner][0]) if host.targets.has(owner) else pos
			host._add_hit_indicator(src_pos2)
			host._vibrate(65)
	elif kind == 3:
		var b_fx: String = str(host.targets[owner][12]) if host.targets.has(owner) and host.targets[owner].size() > 12 else ""
		var is_nerf: bool = b_fx in ["slow", "overheat"]
		var bcol: Color = Color("ff786b") if is_nerf else Color("74f2ce")
		host.ArenaVisuals.spawn_bubble_vfx(host, host.world_root, pos, bcol, ground_y + 0.95)
		host._play_sound("nerf" if is_nerf else "buff", 0.03)
	elif kind == 4:
		host.ArenaVisuals.spawn_dash_vfx(host, host.world_root, pos, ground_y + 0.65)
		if owner == my_id:
			host._play_sound("dash", 0.04)
			host._add_camera_shake(host.AimAssist.scale_shake(0.10, host.camera_shake_mode))
			var my_cls2: int = int(host.targets[my_id][24]) if host.targets.has(my_id) and host.targets[my_id].size() > 24 else host.preferred_class_idx
			host.local_dash_cd = float(host.TankClasses.get_def(my_cls2)["dash_cd"])
			if bool(host.get("tutorial_active")):
				host.TutorialController.on_real_dash(host)
	elif kind == 5:
		host.ArenaVisuals.spawn_sparks(host, host.world_root, pos, Color("b5ff70"), 9, ground_y + 0.86)
		host.ArenaVisuals.spawn_flash(host, host.world_root, pos, Color("b5ff70"), 1.05, ground_y + 0.86)
		host._play_sound_at("ricochet", pos, 0.08, -2.0, owner == my_id and my_id != 0)
	elif kind == 6:
		host.ArenaVisuals.spawn_bubble_vfx(host, host.world_root, pos, Color("ff5c77"), ground_y + 0.78)
		host.ArenaVisuals.spawn_sparks(host, host.world_root, pos, Color("ff8c5a"), 14, ground_y + 0.75)
		host.ArenaVisuals.spawn_flash(host, host.world_root, pos, Color("ff5c77"), 2.1, ground_y + 0.80)
		host._play_sound_at("boom", pos, 0.14, -2.5, owner == my_id and my_id != 0)
		var mb_ref: Vector2 = Vector2(host.targets[my_id][0]) if host.targets.has(my_id) else Vector2(host.camera_anchor.x, host.camera_anchor.z)
		var mb_shake: float = host.AimAssist.explosion_shake(mb_ref.distance_to(pos), 24.0, 0.24, host.camera_shake_mode)
		if owner == my_id:
			mb_shake = maxf(mb_shake, host.AimAssist.scale_shake(0.18, host.camera_shake_mode))
			host._vibrate(32)
		host._add_camera_shake(mb_shake)
	elif kind == 7:
		host.ArenaVisuals.spawn_fire_zone_vfx(host, host.world_root, pos, ground_y + 0.06, host.BarrelSystem.FIRE_DURATION, host.BarrelSystem.FIRE_RADIUS)
	elif kind == 8:
		# Non-tank explosion (explosive barrel, mine, splash wall impact) — NO tank wreck!
		host.ArenaVisuals.spawn_explosion_vfx(host, host.world_root, pos, ground_y + 0.90)
		host._place_scorch(pos, 3.0)
		var nt_ref: Vector2 = Vector2(host.targets[my_id][0]) if host.targets.has(my_id) else Vector2(host.camera_anchor.x, host.camera_anchor.z)
		var nt_shake: float = host.AimAssist.explosion_shake(nt_ref.distance_to(pos), 26.0, 0.30, host.camera_shake_mode)
		host._add_camera_shake(nt_shake)
		host._play_sound_at("boom", pos, 0.06, 0.5, false)
	elif kind == 9:
		# Destructible cover broken (owner=0 wooden crate, owner=1 concrete barrier) — low-poly rubble chunks, NO tank wreck!
		host.BattlefieldFx.spawn_cover_rubble(host, pos, owner)
		host.ArenaVisuals.spawn_smoke_puffs(host, host.world_root, pos, Color(0.58, 0.54, 0.48, 0.72), 5, ground_y + 0.65, 1.4, 1.8, 0.35, 0.65, 1.35)
		host._place_scorch(pos, 1.6)
		var cv_ref: Vector2 = Vector2(host.targets[my_id][0]) if host.targets.has(my_id) else Vector2(host.camera_anchor.x, host.camera_anchor.z)
		host._add_camera_shake(host.AimAssist.explosion_shake(cv_ref.distance_to(pos), 18.0, 0.14, host.camera_shake_mode))
		host._play_sound_at("impact_2", pos, 0.08, -1.0, false)


static func damage_number_event(host: Node, pos: Vector2, amount: int, kind: int, shooter_id: int) -> void:
	if host.is_dedicated or amount <= 0:
		return
	var my_id: int = host.multiplayer.get_unique_id() if host.connected else 0
	var gy: float = host.MapData.get_ground_height(host.map_data, pos)
	var is_heal: bool = kind == 3
	var is_crit: bool = kind == 1
	var is_aoe: bool = kind == 2
	var is_shield: bool = kind == 4
	var is_low_hp: bool = kind == 5
	var txt: String = ("+%d" % amount) if is_heal else (("-%d!" % amount) if (is_crit or is_low_hp) else ("-%d" % amount))
	var col: Color = Color("6effb0") if is_heal else (Color("59c8ff") if is_shield else (Color("ffd84d") if is_crit else (Color("ff5c42") if is_low_hp else (Color("ff9447") if is_aoe else Color("ffffff")))))
	var big: bool = is_crit or is_low_hp or (shooter_id == my_id and my_id != 0 and amount >= 35)
	if shooter_id == my_id and my_id != 0 and not is_heal:
		if is_shield:
			host._play_sound("hit_shield", 0.03, -4.0)
			host._show_hit_marker("SHIELD", Color("59c8ff"))
			host.special_hit_audio_t = 0.09
		elif is_crit or is_low_hp:
			host._play_sound("hit_crit", 0.03, -3.5)
			host._show_hit_marker("CRIT!" if is_crit else "LOW HP!", Color("ffd84d") if is_crit else Color("ff7852"))
			host.special_hit_audio_t = 0.09
	host.damage_popups.append({
		"world": Vector3(pos.x, gy + 1.65, pos.y),
		"text": txt,
		"color": col,
		"ttl": 0.95 if is_crit else 0.82,
		"max_ttl": 0.95 if is_crit else 0.82,
		"big": big,
		"drift_x": randf_range(-24.0, 24.0)
	})
	while host.damage_popups.size() > 18:
		host.damage_popups.remove_at(0)
	if is_instance_valid(host.combat_overlay):
		host.combat_overlay.queue_redraw()


static func step_world_visuals(host: Node, delta: float, my_id: int) -> void:
	var jitter_norm: float = clampf(host.net_jitter_ms / 60.0, 0.0, 1.0)
	var jitter_s: float = clampf(host.net_jitter_ms / 1000.0, 0.0, 0.08)
	var local_pos_weight: float = 1.0 - exp(-24.0 * delta)
	var remote_pos_weight: float = 1.0 - exp(-lerpf(12.5, 8.5, jitter_norm) * delta)
	var hull_weight: float = 1.0 - exp(-lerpf(15.0, 11.5, jitter_norm) * delta)
	var remote_turret_weight: float = 1.0 - exp(-14.0 * delta)
	var now_frame_ms: int = Time.get_ticks_msec()
	var now_frame_fms: float = float(Time.get_ticks_usec()) / 1000.0
	host.interp_delay_ms = InterpBuffer.step_delay_ms(host.interp_delay_ms, host.net_snap_interval_ms, host.net_jitter_ms, delta)
	InterpBuffer.step_clock(host.interp_clock, delta)
	var rt: float = InterpBuffer.render_tick(host.interp_clock, now_frame_fms, host.interp_delay_ms)
	host.interp_render_tick = rt
	var min_depth: int = -1
	var any_extrap: bool = false
	var any_interp: bool = false
	var interp_turrets: Dictionary = {}
	var can_predict_local: bool = (
		host.connected and host.in_room
		and not bool(host.current_result.get("lobby", false))
		and not bool(host.current_result.get("finished", false))
	)
	for id in host.visual_tanks.keys():
		if not host.targets.has(id):
			continue
		var data: Array = host.targets[id]
		var v: Dictionary = host.visual_tanks[id]
		var root: Node3D = v["root"]
		var turret: Node3D = v["turret"]
		var target_pos: Vector2 = data[0]
		var target_yaw: float = float(data[1])
		var pos_weight: float = remote_pos_weight
		var use_interp: bool = false
		if id == my_id:
			if int(data[3]) > 0 and can_predict_local:
				host.local_pred_dash_t = maxf(0.0, host.local_pred_dash_t - delta)
				if not host.local_pred_init or host.local_pred_pos.distance_squared_to(target_pos) > 36.0:
					host.local_pred_pos = target_pos
					host.local_pred_yaw = target_yaw
					host.local_pred_init = true
				else:
					var cidx: int = int(data[24]) if data.size() > 24 else 0
					var fx_s: String = str(data[12]) if data.size() > 12 else ""
					var thr: float = host.last_input.x if host.input_focused else 0.0
					var str_v: float = host.last_input.y if host.input_focused else 0.0
					var stepped: Array = host._step_tank_2d(
						host.local_pred_pos, host.local_pred_yaw, thr, str_v,
						cidx, fx_s, host.local_pred_dash_t > 0.0, delta
					)
					host.local_pred_pos = stepped[0]
					host.local_pred_yaw = float(stepped[1])
					var auth_pos: Vector2 = host.local_auth_pos if host.local_auth_valid else target_pos
					var auth_yaw: Vector2 = Vector2(host.local_auth_yaw, 0.0) if host.local_auth_valid else Vector2(target_yaw, 0.0)
					var moving_now: bool = absf(thr) > 0.05 or absf(str_v) > 0.05 or host.local_pred_dash_t > 0.0
					var err_sq: float = host.local_pred_pos.distance_squared_to(auth_pos)
					var corr_rate: float = 13.0
					if moving_now:
						if err_sq < 0.0225:
							corr_rate = 4.5
						elif err_sq > 1.8:
							corr_rate = 18.0
						else:
							corr_rate = lerpf(9.5, 6.5, jitter_norm)
					host.local_pred_pos = host.local_pred_pos.lerp(auth_pos, 1.0 - exp(-corr_rate * delta))
					host.local_pred_yaw = lerp_angle(host.local_pred_yaw, auth_yaw.x, 1.0 - exp(-corr_rate * delta))
				target_pos = host.local_pred_pos
				target_yaw = host.local_pred_yaw
				pos_weight = local_pos_weight
			else:
				host.local_pred_init = false
				host.local_pred_dash_t = 0.0
		elif int(data[3]) > 0 and rt >= 0.0 and host.interp_bufs.has(id) and not (host.interp_bufs[id] as Array).is_empty():
			var ibuf: Array = host.interp_bufs[id]
			var smp: Dictionary = InterpBuffer.sample(ibuf, rt)
			target_pos = smp["p"]
			target_yaw = float(smp["y"])
			interp_turrets[id] = float(smp["tu"])
			use_interp = true
			pos_weight = 1.0
			any_interp = true
			if int(smp["mode"]) != InterpBuffer.MODE_INTERP and ibuf.size() > 1:
				any_extrap = true
			var dep: int = InterpBuffer.depth(ibuf, rt)
			min_depth = dep if min_depth < 0 else mini(min_depth, dep)
		elif int(data[3]) > 0 and host.tank_motion.has(id):
			var tm: Dictionary = host.tank_motion[id]
			var raw_age: float = maxf(0.0, float(now_frame_ms - int(tm["recv_ms"])) / 1000.0)
			# Adaptive velocity lead scales gently with measured WAN jitter, with damped tail to prevent freezes.
			var base_lead: float = clampf(0.08 + jitter_s * 0.65, 0.08, 0.13)
			var lead_t: float = raw_age if raw_age <= base_lead else (base_lead + 0.075 * (1.0 - exp(-(raw_age - base_lead) / 0.10)))
			target_pos = Vector2(tm["pos"]) + Vector2(tm["vel"]) * lead_t
			target_yaw = wrapf(float(tm["yaw"]) + float(tm["yaw_vel"]) * lead_t, -PI, PI)
		var ground_y: float = host.MapData.get_ground_height(host.map_data, target_pos)
		var target_height: float = (ground_y - 1.3) if int(data[3]) <= 0 else (ground_y + 0.38)
		var target_3d: Vector3 = Vector3(target_pos.x, target_height, target_pos.y)
		if root.position.distance_squared_to(target_3d) > 36.0:
			root.position = target_3d
		else:
			root.position = root.position.lerp(target_3d, pos_weight)
		var cur_hull_yaw: float = target_yaw if use_interp else lerp_angle(float(v.get("hull_yaw", root.rotation.y)), target_yaw, hull_weight)
		v["hull_yaw"] = cur_hull_yaw
		var target_norm: Vector3 = host.MapData.get_ground_normal(host.map_data, target_pos)
		var smooth_norm: Vector3 = v.get("ground_normal", Vector3.UP)
		smooth_norm = smooth_norm.lerp(target_norm, minf(1.0, delta * 10.0)).normalized()
		v["ground_normal"] = smooth_norm
		var fwd_flat := Vector3(-sin(cur_hull_yaw), 0.0, -cos(cur_hull_yaw))
		var hull_fwd: Vector3 = (fwd_flat - smooth_norm * fwd_flat.dot(smooth_norm)).normalized()
		var hull_right: Vector3 = hull_fwd.cross(smooth_norm).normalized()
		root.basis = Basis(hull_right, smooth_norm, -hull_fwd)
		var cur_world_turret: float = float(host.turret_world_yaws.get(id, float(data[2])))
		if id == my_id and host.local_turret_initialized and host.local_aim_active and int(data[3]) > 0:
			cur_world_turret = host.local_turret_yaw
		elif interp_turrets.has(id):
			cur_world_turret = float(interp_turrets[id])
		else:
			cur_world_turret = lerp_angle(cur_world_turret, float(data[2]), remote_turret_weight)
			if id == my_id and host.local_turret_initialized and not host.local_aim_active:
				host.local_turret_yaw = cur_world_turret
		host.turret_world_yaws[id] = cur_world_turret
		turret.rotation.y = wrapf(cur_world_turret - cur_hull_yaw, -PI, PI)
		var bar: Label3D = v["health"]
		var alive: bool = int(data[3]) > 0
		var fx_now: String = str(data[12]) if data.size() > 12 else ""
		var has_shield: bool = float(data[8]) > 0.0 and alive
		var has_iron_shield: bool = alive and fx_now == "iron_shield"
		var is_cloaked: bool = alive and fx_now == "cloak"
		var cloak_hidden_from_me: bool = false
		if is_cloaked and id != my_id:
			var my_tm_c: int = int(host.targets[my_id][22]) if host.targets.has(my_id) and host.targets[my_id].size() > 22 else 0
			var their_tm_c: int = int(data[22]) if data.size() > 22 else 0
			var same_tm_c: bool = my_tm_c > 0 and their_tm_c == my_tm_c and str(host.current_result.get("mode", "ffa")) != "ffa"
			cloak_hidden_from_me = not same_tm_c
		var fg_es: int = 0
		var fg_aegis: bool = false
		if str(host.current_result.get("mode", "ffa")) == "forge" and host.forge_states.has(id):
			var fg_e: Variant = host.forge_states[id]
			if fg_e is Array and (fg_e as Array).size() >= 4:
				fg_es = int((fg_e as Array)[2])
				var ulv_e: Variant = (fg_e as Array)[1]
				if ulv_e is Array and (ulv_e as Array).size() > host.UpgradeSystem.STAT_SHIELD:
					fg_aegis = int((ulv_e as Array)[host.UpgradeSystem.STAT_SHIELD]) >= host.UpgradeSystem.MAX_LEVEL and fg_es > 0
		var hp_txt: String = ("%d HP SHIELD" % int(data[3])) if (alive and has_shield) else (("%d HP IRON" % int(data[3])) if has_iron_shield else (("%d HP [CLOAK]" % int(data[3])) if is_cloaked else (("%d HP +%d SHD" % [int(data[3]), fg_es]) if (alive and fg_es > 0) else (("%d HP" % int(data[3])) if alive else "RESPAWNING"))))
		if bar.text != hp_txt:
			bar.text = hp_txt
		var hp_col: Color = Color("a78bfa") if is_cloaked else (Color("60a5fa") if has_iron_shield else (Color("59c8ff") if (alive and fg_es > 0) else (Color("a2f3bd") if int(data[3]) > 35 else Color("ff8b79"))))
		if bar.modulate != hp_col:
			bar.modulate = hp_col
		root.visible = alive and not cloak_hidden_from_me
		host.TankVisuals.set_cloak(v, is_cloaked and not cloak_hidden_from_me)
		host.TankVisuals.animate(v, delta, cur_hull_yaw, alive and not cloak_hidden_from_me, int(data[3]))
		var shield_ring: MeshInstance3D = v["shield"]
		var show_ring: bool = (has_shield or has_iron_shield or (alive and fg_aegis)) and not cloak_hidden_from_me
		shield_ring.visible = show_ring
		if show_ring:
			shield_ring.rotation.y = wrapf(shield_ring.rotation.y + delta * (2.2 if has_shield else 1.2), -PI, PI)
		var aim_guide: Node3D = v["aim_guide"]
		aim_guide.visible = host.aim_guide_enabled and alive and id == my_id
		if v.has("barrel"):
			var barrel: Node3D = v["barrel"]
			barrel.position.z = lerpf(barrel.position.z, 0.0, minf(1.0, delta * 14.0))
		if v.has("chat"):
			var clbl: Label3D = v["chat"]
			var cttl: float = float(host.chat_bubble_timers.get(id, 0.0))
			if cttl > 0.0 and alive:
				cttl = maxf(0.0, cttl - delta)
				if cttl <= 0.0:
					host.chat_bubble_timers.erase(id)
					clbl.visible = false
				else:
					host.chat_bubble_timers[id] = cttl
					clbl.visible = true
					clbl.modulate.a = clampf(cttl / 0.45, 0.0, 1.0)
			else:
				if host.chat_bubble_timers.has(id):
					host.chat_bubble_timers.erase(id)
				clbl.visible = false
		if alive:
			host._maybe_place_tread(id, target_pos, ground_y, cur_hull_yaw)
	host._update_damage_smoke(delta)
	host.interp_depth = maxi(0, min_depth)
	if any_interp:
		host.interp_frames += 1
		if any_extrap:
			host.interp_extrap_frames += 1
	host._update_engine_audio(delta, my_id)
	host.bubble_anim_time += delta
	var vmode: String = str(host.current_result.get("mode", "ffa"))
	var show_zone: bool = host.connected and (vmode == "capture" or vmode == "koth" or vmode == "lts")
	if show_zone and host.capture_zone_view.has("root") and is_instance_valid(host.capture_zone_view["root"]):
		var zpos: Vector2 = Vector2(host.current_result.get("cz_pos", host.capture_zone_pos))
		var zroot: Node3D = host.capture_zone_view["root"]
		var zgy: float = host.MapData.get_ground_height(host.map_data, zpos)
		zroot.position = Vector3(zpos.x, zgy + 0.08, zpos.y)
		if vmode == "lts":
			var zscale: float = maxf(0.5, float(host.current_result.get("lts_r", 95.0)) / host.ModeSystem.CAPTURE_RADIUS)
			zroot.scale = Vector3(zscale, 1.0, zscale)
		else:
			zroot.scale = Vector3.ONE
	var zone_own_v: int = -1 if vmode == "lts" else int(host.current_result.get("cz_own", 0))
	host.ArenaVisuals.update_capture_zone_view(host.capture_zone_view, show_zone, zone_own_v, host.bubble_anim_time)
	# Team plateau base rings (TDM, Capture Zone, CTF, VIP, Forge Teams)
	var tbases_snap: Array = host.current_result.get("tbases", []) if (host.connected and host.current_result.has("tbases")) else []
	var seen_bases: Dictionary = {}
	for binfo in tbases_snap:
		if not (binfo is Array) or binfo.size() < 3:
			continue
		var btm: int = int(binfo[0])
		var bsec: int = clampi(int(binfo[1]), 0, host.ModeSystem.TEAM_SECTOR_COLORS.size() - 1)
		var bpos: Vector2 = Vector2(binfo[2])
		var bcol: Color = host.ModeSystem.TEAM_SECTOR_COLORS[bsec]
		var bname: String = "%s BASE" % host.ModeSystem.TEAM_SECTOR_NAMES[bsec]
		seen_bases[btm] = true
		var bgy: float = host.MapData.get_ground_height(host.map_data, bpos)
		if not host.visual_team_bases.has(btm) or not is_instance_valid(host.visual_team_bases[btm].get("root")):
			host.visual_team_bases[btm] = host.ArenaVisuals.create_team_base_view(host.world_root, bpos, bgy, bcol, bname)
		var bv: Dictionary = host.visual_team_bases[btm]
		var broot_b: Node3D = bv["root"]
		broot_b.visible = true
		broot_b.position = Vector3(bpos.x, bgy + 0.12, bpos.y)
		var rmat_b: StandardMaterial3D = bv["ring_mat"]
		rmat_b.albedo_color = Color(bcol.r, bcol.g, bcol.b, 0.42 + 0.12 * sin(host.bubble_anim_time * 2.5))
		var blbl: Label3D = bv["label"]
		blbl.text = bname
		blbl.modulate = Color(bcol.r, bcol.g, bcol.b, 0.90)
	for btm_old in host.visual_team_bases.keys():
		if not seen_bases.has(btm_old) and is_instance_valid(host.visual_team_bases[btm_old].get("root")):
			(host.visual_team_bases[btm_old]["root"] as Node3D).visible = false
	for b in host.visual_bubbles.values():
		var broot: Node3D = b["root"]
		broot.position.y = float(b["base_y"]) + sin(host.bubble_anim_time * 3.0 + float(b["phase"])) * 0.16
		b["ring"].rotation.y = wrapf(b["ring"].rotation.y + delta * 1.9, -PI, PI)
		b["orb"].rotation.y = wrapf(b["orb"].rotation.y - delta * 1.2, -PI, PI)
	var shell_lerp_w: float = 1.0 - exp(-26.0 * delta)
	for rp in host.visual_repair_pads.values():
		host.ArenaVisuals.update_repair_pad_view(rp, float(rp.get("cd_ratio", 0.0)), host.bubble_anim_time)
	for shell_id in host.visual_shells.keys():
		if not host.shell_targets.has(shell_id):
			continue
		var shot: Node3D = host.visual_shells[shell_id]
		var p: Vector2 = host.shell_targets[shell_id]
		if rt >= 0.0 and host.shell_interp.has(shell_id) and not (host.shell_interp[shell_id] as Array).is_empty():
			var sbuf: Array = host.shell_interp[shell_id]
			if host.shell_dying.has(shell_id):
				if rt >= float(InterpBuffer.last_tick(sbuf)) or now_frame_ms >= int(host.shell_dying[shell_id]):
					free_shell_visual(host, shell_id)
					continue
			p = InterpBuffer.sample(sbuf, rt)["p"]
		elif host.shell_dying.has(shell_id):
			free_shell_visual(host, shell_id)
			continue
		elif host.shell_motion.has(shell_id):
			var sm: Dictionary = host.shell_motion[shell_id]
			var max_shell_lead: float = clampf(0.095 + jitter_s * 0.70, 0.095, 0.15)
			var s_lead: float = clampf(float(now_frame_ms - int(sm["recv_ms"])) / 1000.0, 0.0, max_shell_lead)
			p = Vector2(sm["pos"]) + Vector2(sm["vel"]) * s_lead
		var shell_y: float = host.MapData.get_ground_height(host.map_data, p) + 0.85
		var s_cls: int = int(shot.get_meta("owner_cls", 0))
		if s_cls == 5:
			var s_age: float = float(shot.get_meta("shell_age", 0.0)) + delta
			shot.set_meta("shell_age", s_age)
			var arc_u: float = clampf(s_age / 1.45, 0.0, 1.0)
			shell_y += sin(arc_u * PI) * 2.1
			if host.visual_arty_rings.has(shell_id) and is_instance_valid(host.visual_arty_rings[shell_id]):
				var ring_n: Node3D = host.visual_arty_rings[shell_id]
				var lead_p: Vector2 = p
				if host.shell_motion.has(shell_id):
					var sv: Vector2 = Vector2(host.shell_motion[shell_id]["vel"])
					if sv.length_squared() > 1.0:
						var probe: Vector2 = p
						var step_v: Vector2 = sv * 0.08
						for _k in range(5):
							var nxt: Vector2 = probe + step_v
							if host.MapData.circle_hits_map(host.map_data, nxt, host.SHELL_RADIUS):
								break
							probe = nxt
						lead_p = probe
				var rgy: float = host.MapData.get_ground_height(host.map_data, lead_p)
				ring_n.position = Vector3(lead_p.x, rgy + 0.09, lead_p.y)
				var pulse: float = 0.94 + 0.08 * sin(host.bubble_anim_time * 12.0)
				ring_n.scale = Vector3(pulse, 1.0, pulse)
		var destination := Vector3(p.x, shell_y, p.y)
		var prev_pos: Vector3 = shot.position
		if host.shell_launches.has(shell_id):
			var launch: Dictionary = host.shell_launches[shell_id]
			launch["elapsed"] = float(launch["elapsed"]) + delta
			var weight: float = smoothstep(0.0, 0.10, float(launch["elapsed"]))
			shot.position = Vector3(launch["start"]).lerp(destination, weight)
			if float(launch["elapsed"]) >= 0.10:
				host.shell_launches.erase(shell_id)
		else:
			shot.position = shot.position.lerp(destination, shell_lerp_w)
		var step_dir: Vector3 = shot.position - prev_pos
		if Vector2(step_dir.x, step_dir.z).length_squared() > 0.0001:
			shot.rotation.y = atan2(-step_dir.x, -step_dir.z)
