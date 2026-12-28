extends RefCounted
## Client spectator targeting/cycling, kill feed, hit markers/indicators, ability cooldown HUD,
## and local career profile tracking/modal helpers. Extracted from main.gd.


static func resolve_spectate_target(host: Node, my_id: int) -> int:
	if host.spectate_target_id != 0 and host.spectate_target_id != my_id and host.targets.has(host.spectate_target_id) and int(host.targets[host.spectate_target_id][3]) > 0:
		return host.spectate_target_id
	if host.killer_cam_id != 0 and host.killer_cam_id != my_id and host.targets.has(host.killer_cam_id) and int(host.targets[host.killer_cam_id][3]) > 0:
		host.spectate_target_id = host.killer_cam_id
		return host.spectate_target_id
	var alive_ids: Array[int] = alive_spectate_ids(host, my_id)
	if not alive_ids.is_empty():
		host.spectate_target_id = alive_ids[0]
		return host.spectate_target_id
	host.spectate_target_id = 0
	return 0


static func alive_spectate_ids(host: Node, my_id: int) -> Array[int]:
	var out: Array[int] = []
	for pid in host.targets.keys():
		var ipid: int = int(pid)
		if ipid != my_id and int(host.targets[pid][3]) > 0:
			out.append(ipid)
	out.sort()
	return out


static func cycle_spectate(host: Node, step: int) -> void:
	if not host.connected:
		return
	var my_id: int = host.multiplayer.get_unique_id()
	var alive_ids: Array[int] = alive_spectate_ids(host, my_id)
	if alive_ids.is_empty():
		host.spectate_target_id = 0
		return
	var idx: int = alive_ids.find(host.spectate_target_id)
	if idx == -1:
		idx = 0
	else:
		idx = posmod(idx + step, alive_ids.size())
	host.spectate_target_id = alive_ids[idx]
	host._play_sound("ui_click", 0.02)


static func push_feed(host: Node, text: String, color: Color) -> void:
	host.feed_entries.append({"text": text, "color": color, "ttl": 5.0})
	while host.feed_entries.size() > 4:
		host.feed_entries.remove_at(0)
	refresh_feed_label(host)


static func refresh_feed_label(host: Node) -> void:
	if not is_instance_valid(host.feed_label):
		return
	if host.feed_entries.is_empty():
		host.feed_label.text = ""
		host.feed_label.visible = false
		return
	var lines: Array[String] = []
	for item in host.feed_entries:
		lines.append(str(item["text"]))
	host.feed_label.text = "\n".join(lines)
	host.feed_label.add_theme_color_override("font_color", host.feed_entries[host.feed_entries.size() - 1]["color"])
	host.feed_label.visible = true


static func show_center_banner(host: Node, text: String, color: Color, dur: float = 2.0) -> void:
	if not is_instance_valid(host.streak_banner_label):
		return
	host.streak_banner_label.text = text
	host.streak_banner_label.add_theme_color_override("font_color", color)
	host.streak_banner_label.modulate = Color(1.0, 1.0, 1.0, 1.0)
	host.streak_banner_label.pivot_offset = host.streak_banner_label.size * 0.5
	host.streak_banner_label.scale = Vector2(1.32, 1.32)
	host.streak_banner_label.visible = true
	host.streak_banner_timer = dur
	host.streak_banner_age = 0.0


static func show_hit_marker(host: Node, text: String, color: Color, is_kill: bool = false) -> void:
	host.hit_marker_kill = is_kill
	host.hit_marker_timer = 0.36 if is_kill else 0.26
	if is_kill:
		host.kill_flash = 1.0
	if is_instance_valid(host.combat_overlay):
		host.combat_overlay.queue_redraw()
	if not is_instance_valid(host.hit_marker_label):
		return
	host.hit_marker_label.text = text
	host.hit_marker_label.add_theme_color_override("font_color", color)
	host.hit_marker_label.visible = true


static func add_hit_indicator(host: Node, source_world: Vector2) -> void:
	host.damage_flash = maxf(host.damage_flash, 0.55)
	var is_rear: bool = false
	var my_id: int = host.multiplayer.get_unique_id() if host.connected else 0
	if host.targets.has(my_id):
		var my_pos := Vector2(host.targets[my_id][0])
		var d: Vector2 = source_world - my_pos
		if d.length_squared() > 0.04:
			var hit_yaw: float = atan2(-d.x, -d.y)
			var ref_yaw: float = float(host.targets[my_id][2])
			if absf(angle_difference(ref_yaw, hit_yaw)) >= deg_to_rad(115.0):
				is_rear = true
				host.rear_hit_pulse = 0.85
				host._play_sound("rear_warn", 0.03, -4.5)
	var dur: float = 1.15 if is_rear else 0.95
	host.hit_indicators.append({"pos": source_world, "ttl": dur, "max_ttl": dur, "rear": is_rear})
	while host.hit_indicators.size() > 6:
		host.hit_indicators.remove_at(0)
	if is_instance_valid(host.combat_overlay):
		host.combat_overlay.queue_redraw()


static func update_feed_and_markers(host: Node, delta: float) -> void:
	if host.reload_timer > 0.0:
		host.reload_timer = maxf(0.0, host.reload_timer - delta)
	if host.local_dash_cd > 0.0:
		host.local_dash_cd = maxf(0.0, host.local_dash_cd - delta)
	var ready_dash_now: bool = host.local_dash_cd <= 0.05
	if not ready_dash_now:
		host.dash_was_cooling = true
	elif host.dash_was_cooling:
		host.dash_was_cooling = false
		var my_id_r: int = host.multiplayer.get_unique_id() if host.connected else 0
		if host.connected and host.targets.has(my_id_r) and int(host.targets[my_id_r][3]) > 0:
			host.dash_ready_pulse = 0.55
			host._play_sound("ability_ready", 0.02, -6.5)
	if host.dash_ready_pulse > 0.0:
		host.dash_ready_pulse = maxf(0.0, host.dash_ready_pulse - delta)
	var my_id_d: int = host.multiplayer.get_unique_id() if host.connected else 0
	var my_cls_d: int = int(host.targets[my_id_d][24]) if host.targets.has(my_id_d) and host.targets[my_id_d].size() > 24 else host.preferred_class_idx
	var max_dash_cd: float = float(host.TankClasses.get_def(my_cls_d)["dash_cd"])
	if str(host.current_result.get("mode", "ffa")) == "forge" and host.forge_states.has(my_id_d):
		var fg_d: Variant = host.forge_states[my_id_d]
		if fg_d is Array and (fg_d as Array).size() > 1 and (fg_d as Array)[1] is Array:
			var lv_d: Array = (fg_d as Array)[1]
			if lv_d.size() > host.UpgradeSystem.STAT_MOBILITY:
				max_dash_cd = maxf(1.6, host.UpgradeSystem.BASE_DASH_CD * (1.0 - 0.10 * float(clampi(int(lv_d[host.UpgradeSystem.STAT_MOBILITY]), 0, host.UpgradeSystem.MAX_LEVEL))))
	var dratio: float = 1.0 if ready_dash_now else clampf(1.0 - host.local_dash_cd / maxf(0.1, max_dash_cd), 0.0, 1.0)
	if is_instance_valid(host.dash_bar):
		host.dash_bar.value = dratio * 100.0
		var dfill: StyleBoxFlat = host.dash_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if dfill != null:
			dfill.bg_color = Color("52e5ff") if dratio >= 0.999 else Color("3b6a7d")
	if is_instance_valid(host.dash_button):
		var is_forge_hud: bool = str(host.current_result.get("mode", "ffa")) == "forge"
		var ab_lbl: String = "DASH" if is_forge_hud else host.TankClasses.ability_label(my_cls_d)
		var ab_col: Color = Color("52e5ff") if is_forge_hud else host.TankClasses.ability_color(my_cls_d)
		host.dash_button.text = ab_lbl if ready_dash_now else "%.1fs" % host.local_dash_cd
		host.dash_button.set_meta("cd_ratio", dratio)
		host.dash_button.set_meta("cd_ready", ready_dash_now)
		if host.dash_button.get_meta("ability_color", Color.TRANSPARENT) != ab_col:
			host.dash_button.set_meta("ability_color", ab_col)
			var dst_n: StyleBoxFlat = host.dash_button.get_theme_stylebox("normal") as StyleBoxFlat
			if dst_n != null:
				dst_n.border_color = ab_col
			var dst_h: StyleBoxFlat = host.dash_button.get_theme_stylebox("hover") as StyleBoxFlat
			if dst_h != null:
				dst_h.border_color = ab_col.lightened(0.28)
		var ring_ctrl: Control = host.dash_button.get_meta("ring_overlay", null) as Control
		if is_instance_valid(ring_ctrl):
			ring_ctrl.queue_redraw()
		if host.dash_ready_pulse > 0.0 and ready_dash_now:
			var pw: float = sin((host.dash_ready_pulse / 0.55) * PI)
			host.dash_button.pivot_offset = host.dash_button.size * 0.5
			var sc_d: float = 1.0 + pw * 0.14
			host.dash_button.scale = Vector2(sc_d, sc_d)
			host.dash_button.modulate = Color(1.0 + pw * 0.25, 1.0 + pw * 0.35, 1.0 + pw * 0.40, 1.0)
		else:
			host.dash_button.scale = Vector2.ONE
			host.dash_button.modulate = Color(1.0, 1.0, 1.0, 0.96) if ready_dash_now else Color(0.72, 0.78, 0.84, 0.80)
	if is_instance_valid(host.reload_bar):
		var ratio: float = 1.0 if host.reload_timer <= 0.0 or host.reload_duration <= 0.001 else clampf(1.0 - host.reload_timer / host.reload_duration, 0.0, 1.0)
		host.reload_bar.value = ratio * 100.0
		var rfill: StyleBoxFlat = host.reload_bar.get_theme_stylebox("fill") as StyleBoxFlat
		if rfill != null:
			rfill.bg_color = Color("ffd859") if ratio >= 0.999 else Color("63b4d1")
	var redraw_combat: bool = false
	if host.special_hit_audio_t > 0.0:
		host.special_hit_audio_t = maxf(0.0, host.special_hit_audio_t - delta)
	if host.damage_flash > 0.0:
		host.damage_flash = maxf(0.0, host.damage_flash - delta * 1.45)
		redraw_combat = true
	if host.kill_flash > 0.0:
		host.kill_flash = maxf(0.0, host.kill_flash - delta * 2.2)
		redraw_combat = true
	if host.rear_hit_pulse > 0.0:
		host.rear_hit_pulse = maxf(0.0, host.rear_hit_pulse - delta * 1.55)
		redraw_combat = true
	var want_low_hp: float = 0.0
	if host.connected:
		var my_id_hp: int = host.multiplayer.get_unique_id()
		if host.targets.has(my_id_hp) and not bool(host.current_result.get("finished", false)):
			var hp_now: int = int(host.targets[my_id_hp][3])
			var cls_now: int = int(host.targets[my_id_hp][24]) if host.targets[my_id_hp].size() > 24 else host.preferred_class_idx
			var max_hp_now: int = maxi(1, host.TankClasses.max_hp(cls_now))
			if hp_now > 0 and float(hp_now) / float(max_hp_now) <= 0.30:
				host.low_hp_phase += delta
				want_low_hp = 0.45 + 0.55 * (0.5 + 0.5 * sin(host.low_hp_phase * 5.6))
			else:
				host.low_hp_phase = 0.0
	var prev_low_hp: float = host.low_hp_pulse
	host.low_hp_pulse = lerpf(host.low_hp_pulse, want_low_hp, minf(1.0, delta * 8.0))
	if host.low_hp_pulse < 0.004 and want_low_hp == 0.0:
		host.low_hp_pulse = 0.0
	if absf(host.low_hp_pulse - prev_low_hp) > 0.002 or host.low_hp_pulse > 0.005:
		redraw_combat = true
	if not host.hit_indicators.is_empty():
		for i in range(host.hit_indicators.size() - 1, -1, -1):
			host.hit_indicators[i]["ttl"] = float(host.hit_indicators[i]["ttl"]) - delta
			if float(host.hit_indicators[i]["ttl"]) <= 0.0:
				host.hit_indicators.remove_at(i)
		redraw_combat = true
	if not host.damage_popups.is_empty():
		for i in range(host.damage_popups.size() - 1, -1, -1):
			host.damage_popups[i]["ttl"] = float(host.damage_popups[i]["ttl"]) - delta
			if float(host.damage_popups[i]["ttl"]) <= 0.0:
				host.damage_popups.remove_at(i)
		redraw_combat = true
	if not host.minimap_pings.is_empty():
		for i in range(host.minimap_pings.size() - 1, -1, -1):
			host.minimap_pings[i]["ttl"] = float(host.minimap_pings[i]["ttl"]) - delta
			if float(host.minimap_pings[i]["ttl"]) <= 0.0:
				host.minimap_pings.remove_at(i)
		redraw_combat = true
	if not redraw_combat and host.connected and not bool(host.current_result.get("lobby", false)) and not bool(host.current_result.get("finished", false)):
		var cmode: String = str(host.current_result.get("mode", "ffa"))
		if cmode == "ctf" or cmode == "vip" or cmode == "capture" or cmode == "koth" or cmode == "juggernaut":
			redraw_combat = true
		else:
			var my_id_c: int = host.multiplayer.get_unique_id() if host.multiplayer != null else 0
			if host.targets.has(my_id_c) and host.targets[my_id_c].size() > 24 and int(host.targets[my_id_c][24]) == host.TankClasses.CLASS_ENGINEER:
				redraw_combat = true
	if host.hit_marker_timer > 0.0:
		host.hit_marker_timer = maxf(0.0, host.hit_marker_timer - delta)
		redraw_combat = true
		if host.hit_marker_timer <= 0.0:
			host.hit_marker_kill = false
			if is_instance_valid(host.hit_marker_label):
				host.hit_marker_label.visible = false
	if redraw_combat and is_instance_valid(host.combat_overlay):
		host.combat_overlay.queue_redraw()
	if host.streak_banner_timer > 0.0:
		host.streak_banner_timer = maxf(0.0, host.streak_banner_timer - delta)
		host.streak_banner_age += delta
		if is_instance_valid(host.streak_banner_label):
			if host.streak_banner_timer <= 0.0:
				host.streak_banner_label.visible = false
				host.streak_banner_label.scale = Vector2.ONE
			else:
				var pop_w: float = clampf(host.streak_banner_age / 0.18, 0.0, 1.0)
				var sc: float = lerpf(1.32, 1.0, 1.0 - pow(1.0 - pop_w, 3.0))
				host.streak_banner_label.pivot_offset = host.streak_banner_label.size * 0.5
				host.streak_banner_label.scale = Vector2(sc, sc)
				if host.streak_banner_timer < 0.5:
					host.streak_banner_label.modulate = Color(1.0, 1.0, 1.0, host.streak_banner_timer / 0.5)
	if not host.feed_entries.is_empty():
		var changed: bool = false
		for i in range(host.feed_entries.size() - 1, -1, -1):
			host.feed_entries[i]["ttl"] = float(host.feed_entries[i]["ttl"]) - delta
			if float(host.feed_entries[i]["ttl"]) <= 0.0:
				host.feed_entries.remove_at(i)
				changed = true
		if changed:
			refresh_feed_label(host)


static func track_local_profile_stats(host: Node, snapshot: Dictionary, my_id: int) -> void:
	if host.is_dedicated or bool(host.get("tutorial_active")) or my_id == 0 or not host.targets.has(my_id):
		return
	var in_lobby_p: bool = bool(snapshot.get("lobby", false))
	var snap_round: int = int(snapshot.get("round", 0))
	var snap_done: bool = bool(snapshot.get("finished", false))
	var mine: Array = host.targets[my_id]
	if in_lobby_p or snap_round <= 0:
		host.profile_active_round = -1
		host.profile_last_kills = 0
		host.profile_last_deaths = 0
		host.profile_last_dmg = 0
		host.profile_live_streak = 0
		return
	var cur_kills: int = int(mine[4])
	var cur_deaths: int = int(mine[5])
	var cur_dmg: int = int(mine[16]) if mine.size() > 16 else 0
	var cur_cls: int = int(mine[24]) if mine.size() > 24 else 0
	if snap_round != host.profile_active_round:
		host.profile_active_round = snap_round
		host.profile_last_kills = cur_kills
		host.profile_last_deaths = cur_deaths
		host.profile_last_dmg = cur_dmg
		host.profile_live_streak = 0
		var st_snap: Dictionary = host.profile_stats if host.profile_stats is Dictionary else {}
		host.profile_round_start_xp = host.ProgressionSystem.xp_for_stats(st_snap)
		host.profile_round_start_rank = host.ProgressionSystem.rank_for_xp(host.profile_round_start_xp)
		host.profile_round_start_skins.clear()
		for si in range(1, host.ProgressionSystem.SKIN_COUNT):
			if host.ProgressionSystem.is_skin_unlocked(si, st_snap, false):
				host.profile_round_start_skins.append(si)
		host.last_match_prog_summary = {}
	else:
		var dk: int = maxi(0, cur_kills - host.profile_last_kills)
		var dd: int = maxi(0, cur_deaths - host.profile_last_deaths)
		var ddmg: int = maxi(0, cur_dmg - host.profile_last_dmg)
		if dd > 0:
			host.profile_live_streak = 0
		if dk > 0:
			host.profile_live_streak += dk
		host.profile_last_kills = cur_kills
		host.profile_last_deaths = cur_deaths
		host.profile_last_dmg = cur_dmg
		if dk > 0 or dd > 0 or ddmg > 0:
			if host.ProfileStore.record_combat_deltas(host, dk, dd, ddmg, cur_cls, host.profile_live_streak):
				refresh_profile_ui(host)
	if snap_done and snap_round != host.profile_recorded_round:
		host.profile_recorded_round = snap_round
		var win_id: int = int(snapshot.get("winner", 0))
		var win_tm: int = host.ModeSystem.win_id_to_team(win_id)
		var i_won: bool = false
		if win_tm > 0:
			i_won = mine.size() > 22 and int(mine[22]) == win_tm
		elif win_id == my_id:
			i_won = true
		var xp_gain: int = maxi(0, cur_kills * 10 + (50 if i_won else 0) + int(cur_dmg / 100))
		var match_mode: String = str(snapshot.get("mode", "ffa"))
		host.ProfileStore.record_match_result(host, i_won, "", {
			"mode": match_mode,
			"class_idx": cur_cls,
			"kills": cur_kills,
			"deaths": cur_deaths,
			"dmg": cur_dmg,
			"xp": xp_gain
		})
		var end_xp: int = host.ProgressionSystem.xp_for_stats(host.profile_stats)
		var end_rank: int = host.ProgressionSystem.rank_for_xp(end_xp)
		var newly_unlocked: Array[String] = []
		for si in range(1, host.ProgressionSystem.SKIN_COUNT):
			if host.ProgressionSystem.is_skin_unlocked(si, host.profile_stats, false) and not host.profile_round_start_skins.has(si):
				newly_unlocked.append(host.ProgressionSystem.skin_name(si))
		host.last_match_prog_summary = {
			"round": snap_round,
			"xp_gain": maxi(xp_gain, end_xp - host.profile_round_start_xp),
			"total_xp": end_xp,
			"rank_idx": end_rank,
			"rank_up": end_rank > host.profile_round_start_rank,
			"new_skins": newly_unlocked
		}
		refresh_profile_ui(host)


static func refresh_profile_ui(host: Node) -> void:
	if host.profile_stats.is_empty():
		host.profile_stats = host.ProfileStore.default_stats()
	var cname: String = host.name_field.text.strip_edges() if is_instance_valid(host.name_field) else host.player_name.strip_edges()
	if cname.is_empty():
		cname = host.player_name.strip_edges()
	if is_instance_valid(host.profile_badge_btn):
		var k_cnt: int = int(host.profile_stats.get("total_kills", 0))
		var m_cnt: int = int(host.profile_stats.get("matches_played", 0))
		var badge_str: String
		if not cname.is_empty():
			if k_cnt <= 0 and m_cnt <= 0:
				badge_str = "%s  •  %s" % [cname.to_upper(), host.ProgressionSystem.rank_name(host._local_rank_idx()).to_upper()]
			else:
				badge_str = "%s  •  K/D %.1f" % [cname.to_upper(), host.ProfileStore.kd_ratio(host.profile_stats)]
		else:
			badge_str = host.ProfileStore.badge_text(host.profile_stats)
		if host.profile_badge_btn.has_meta("btn_label"):
			var blbl: Label = host.profile_badge_btn.get_meta("btn_label")
			if is_instance_valid(blbl):
				blbl.text = badge_str
		else:
			host.profile_badge_btn.text = badge_str
	if is_instance_valid(host.profile_modal_title):
		host.profile_modal_title.text = "CAREER PROFILE  •  %s" % (cname.to_upper() if not cname.is_empty() else "TANKER")
	# Sync 2-tab visibility & styling
	var tab_i: int = clampi(int(host.profile_tab_idx), 0, maxi(0, host.profile_tab_pages.size() - 1))
	for pi in range(host.profile_tab_pages.size()):
		if is_instance_valid(host.profile_tab_pages[pi]):
			host.profile_tab_pages[pi].visible = (pi == tab_i)
	var bfont_p: Font = host.HudBuilder._make_bold_font()
	for bi in range(host.profile_tab_btns.size()):
		var tb: Button = host.profile_tab_btns[bi]
		if is_instance_valid(tb):
			var act: bool = (bi == tab_i)
			host.HudBuilder._style_ui_btn(tb, "btn_cyan" if act else "btn_steel", "btn_cyan_hover" if act else "btn_steel_hover", bfont_p, 16, Color("f0fcff") if act else Color("b8d0e0"), 10.0, 10.0, 4.0)
	# Rank & XP Progress Bar
	var cur_xp: int = host.ProgressionSystem.xp_for_stats(host.profile_stats)
	var cur_r: int = host.ProgressionSystem.rank_for_xp(cur_xp)
	var cur_floor: int = int(host.ProgressionSystem.RANKS[cur_r]["xp"])
	var next_xp: int = host.ProgressionSystem.next_rank_xp(cur_r)
	var is_max_r: bool = cur_r >= host.ProgressionSystem.RANKS.size() - 1
	if is_instance_valid(host.profile_rank_label):
		var rtag: String = host.ProgressionSystem.rank_tag(cur_r)
		var rname: String = host.ProgressionSystem.rank_name(cur_r).to_upper()
		if is_max_r:
			host.profile_rank_label.text = "%s %s  •  %d XP (MAX RANK)" % [rtag, rname, cur_xp]
		else:
			host.profile_rank_label.text = "%s %s  •  %d / %d XP" % [rtag, rname, cur_xp, next_xp]
		host.profile_rank_label.add_theme_color_override("font_color", host.ProgressionSystem.rank_color(cur_r))
	if is_instance_valid(host.profile_xp_bar):
		if is_max_r:
			host.profile_xp_bar.min_value = 0.0
			host.profile_xp_bar.max_value = 100.0
			host.profile_xp_bar.value = 100.0
		else:
			host.profile_xp_bar.min_value = float(cur_floor)
			host.profile_xp_bar.max_value = float(maxi(cur_floor + 1, next_xp))
			host.profile_xp_bar.value = float(cur_xp)
	if not host.profile_modal_kpi_labels.is_empty():
		var k_val: int = int(host.profile_stats.get("total_kills", 0))
		var d_val: int = int(host.profile_stats.get("total_deaths", 0))
		var m_val: int = int(host.profile_stats.get("matches_played", 0))
		var w_val: int = int(host.profile_stats.get("matches_won", 0))
		var bs_val: int = int(host.profile_stats.get("best_streak", 0))
		var dmg_val: int = int(host.profile_stats.get("total_dmg", 0))
		var kd_val: float = host.ProfileStore.kd_ratio(host.profile_stats)
		var wr_val: int = host.ProfileStore.win_rate_pct(host.profile_stats)
		if host.profile_modal_kpi_labels.has("kills") and is_instance_valid(host.profile_modal_kpi_labels["kills"]):
			host.profile_modal_kpi_labels["kills"].text = str(k_val)
		if host.profile_modal_kpi_labels.has("deaths") and is_instance_valid(host.profile_modal_kpi_labels["deaths"]):
			host.profile_modal_kpi_labels["deaths"].text = str(d_val)
		if host.profile_modal_kpi_labels.has("kd") and is_instance_valid(host.profile_modal_kpi_labels["kd"]):
			host.profile_modal_kpi_labels["kd"].text = "%.2f" % kd_val
		if host.profile_modal_kpi_labels.has("wins") and is_instance_valid(host.profile_modal_kpi_labels["wins"]):
			host.profile_modal_kpi_labels["wins"].text = "%d / %d (%d%%)" % [w_val, m_val, wr_val] if m_val > 0 else "0 / 0"
		if host.profile_modal_kpi_labels.has("streak") and is_instance_valid(host.profile_modal_kpi_labels["streak"]):
			host.profile_modal_kpi_labels["streak"].text = str(bs_val)
		if host.profile_modal_kpi_labels.has("dmg") and is_instance_valid(host.profile_modal_kpi_labels["dmg"]):
			host.profile_modal_kpi_labels["dmg"].text = ("%d.%.1fk" % [int(dmg_val / 1000), int((dmg_val % 1000) / 100)]) if dmg_val >= 10000 else str(dmg_val)
	if is_instance_valid(host.profile_modal_tanks_label):
		var tops: Array[Dictionary] = host.ProfileStore.top_classes(host.profile_stats, 3)
		if tops.is_empty():
			host.profile_modal_tanks_label.text = "FAVORITE TANKS: Play a match to track your top tanks!"
		else:
			var parts: Array[String] = []
			for i in range(tops.size()):
				var entry: Dictionary = tops[i]
				parts.append("#%d %s (%d K)" % [i + 1, host.TankClasses.class_name_str(int(entry["idx"])), int(entry["kills"])])
			host.profile_modal_tanks_label.text = "TOP TANKS:  " + "   •   ".join(parts)
	if is_instance_valid(host.profile_reset_btn) and not host.profile_reset_armed:
		host.profile_reset_btn.text = "RESET STATS"
	# Recent Matches (Last 5)
	var hist_arr: Variant = host.profile_stats.get("recent_matches", [])
	var hist_list: Array = hist_arr if hist_arr is Array else []
	if is_instance_valid(host.profile_history_empty_label):
		host.profile_history_empty_label.visible = hist_list.is_empty()
	for hi in range(host.profile_history_rows.size()):
		var hr: Dictionary = host.profile_history_rows[hi]
		var hp: PanelContainer = hr["panel"]
		if not is_instance_valid(hp):
			continue
		if hi >= hist_list.size() or not (hist_list[hi] is Dictionary):
			hp.visible = false
			continue
		hp.visible = true
		var rec: Dictionary = hist_list[hi]
		var won_m: bool = bool(rec.get("won", false))
		var hst: StyleBoxFlat = hr["style"]
		hst.border_color = Color("6ef0a8") if won_m else Color(0.95, 0.45, 0.45, 0.55)
		var res_l: Label = hr["res"]
		res_l.text = "WIN" if won_m else "LOSS"
		res_l.add_theme_color_override("font_color", Color("6ef0a8") if won_m else Color("ff8c8c"))
		var m_id: String = str(rec.get("mode", "ffa"))
		var m_lbl: String = host.ModeSystem.mode_short_label(m_id) if host.ModeSystem.has_method("mode_short_label") else m_id.to_upper()
		var c_lbl: String = host.TankClasses.class_name_str(int(rec.get("class_idx", 0)))
		(hr["mode"] as Label).text = "%s  •  %s" % [m_lbl, c_lbl]
		(hr["stat"] as Label).text = "%d/%d  •  %d DMG  •  +%d XP" % [int(rec.get("kills", 0)), int(rec.get("deaths", 0)), int(rec.get("dmg", 0)), int(rec.get("xp", 0))]
	# Skin Milestones
	var ms_rows: Array[Dictionary] = host.ProfileStore.skin_milestone_rows(host.profile_stats, bool(host.dev_mode_enabled))
	for mi in range(mini(host.profile_milestone_rows.size(), ms_rows.size())):
		var mr: Dictionary = host.profile_milestone_rows[mi]
		var md: Dictionary = ms_rows[mi]
		var unlocked: bool = bool(md["unlocked"])
		(mr["name"] as Label).text = str(md["name"]).to_upper()
		(mr["req"] as Label).text = str(md["hint"])
		var pl: Label = mr["prog"]
		var mst: StyleBoxFlat = mr["style"]
		if unlocked:
			pl.text = "✓ UNLOCKED"
			pl.add_theme_color_override("font_color", Color("6ef0a8"))
			mst.border_color = Color(0.43, 0.94, 0.66, 0.65)
		else:
			pl.text = "%d / %d" % [int(md["current"]), int(md["target"])]
			pl.add_theme_color_override("font_color", Color("ffd86b"))
			mst.border_color = Color(0.30, 0.50, 0.65, 0.35)
