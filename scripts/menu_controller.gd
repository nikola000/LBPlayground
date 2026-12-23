extends RefCounted
## Main menu, loadout pickers, settings panel tabs, and mobile sheet controllers.


static func tank_color_for(host: Node, entry: Array) -> Color:
	var tm: int = int(entry[22]) if entry.size() > 22 else 0
	if tm >= 1 and tm <= host.ModeSystem.MAX_TEAMS:
		var tcols: Array = host.current_result.get("tcol", host.ModeSystem.DEFAULT_TEAM_COLORS)
		return host.ModeSystem.team_color(tm, tcols)
	var slot: int = int(entry[6]) if entry.size() > 6 else 0
	var cidx: int = int(entry[20]) if entry.size() > 20 else -1
	if cidx >= 0 and cidx < host.COLORS.size():
		return host.COLORS[cidx]
	return host.COLORS[slot % host.COLORS.size()]


static func select_tank_color(host: Node, idx: int) -> void:
	host.preferred_color_idx = clampi(idx, -1, host.COLORS.size() - 1)
	refresh_color_picker_ui(host)
	host._save_settings()
	if host.connected:
		host.set_player_color.rpc_id(1, host.preferred_color_idx)
	host._play_sound("ui_click", 0.02)


static func refresh_color_picker_ui(host: Node) -> void:
	if host.color_picker_btns.is_empty():
		return
	for i in range(host.color_picker_btns.size()):
		var btn: Button = host.color_picker_btns[i]
		if not is_instance_valid(btn):
			continue
		var idx_val: int = i - 1
		var selected: bool = (host.preferred_color_idx == idx_val)
		if idx_val < 0:
			host.HudBuilder._apply_slice_btn_styles(
				btn,
				"chip_selected" if selected else "chip_default",
				"chip_selected_hover" if selected else "chip_hover",
				10.0, 6.0, 2.0
			)
			btn.add_theme_color_override("font_color", Color("e4fff0") if selected else Color("d4e6f5"))
			continue
		var base_col: Color = host.COLORS[idx_val]
		var st := StyleBoxFlat.new()
		st.bg_color = base_col
		st.corner_radius_top_left = 7
		st.corner_radius_top_right = 7
		st.corner_radius_bottom_left = 7
		st.corner_radius_bottom_right = 7
		st.border_width_left = 3 if selected else 1
		st.border_width_top = 3 if selected else 1
		st.border_width_right = 3 if selected else 1
		st.border_width_bottom = 3 if selected else 2
		st.border_color = Color("ffffff") if selected else base_col.darkened(0.42)
		st.shadow_color = Color(0.0, 0.0, 0.0, 0.45 if selected else 0.25)
		st.shadow_size = 3 if selected else 1
		var st_hover := st.duplicate() as StyleBoxFlat
		st_hover.bg_color = base_col.lightened(0.12)
		st_hover.border_color = Color("ffffff") if selected else Color(0.85, 0.94, 1.0, 0.75)
		var st_press := st.duplicate() as StyleBoxFlat
		st_press.bg_color = base_col.darkened(0.12)
		btn.add_theme_stylebox_override("normal", st)
		btn.add_theme_stylebox_override("hover", st_hover)
		btn.add_theme_stylebox_override("pressed", st_press)
		btn.text = "✓" if selected else ""
		btn.add_theme_color_override("font_color", Color.WHITE)
		btn.add_theme_constant_override("outline_size", 3)
		btn.add_theme_color_override("font_outline_color", Color(0.03, 0.06, 0.10, 0.92))
	if is_instance_valid(host.menu_tank_preview):
		var preview_col: Color = host.COLORS[host.preferred_color_idx] if (host.preferred_color_idx >= 0 and host.preferred_color_idx < host.COLORS.size()) else host.COLORS[0]
		host.menu_tank_preview.call("set_tank_color", preview_col)
		host.menu_tank_preview.call("set_tank_skin", host._local_effective_skin_idx())
	refresh_skin_picker_ui(host)
	refresh_mobile_summaries(host)


static func select_tank_skin(host: Node, idx: int) -> void:
	var c_idx: int = host.ProgressionSystem.clamp_skin(idx)
	if not host.ProgressionSystem.is_skin_unlocked(c_idx, host.profile_stats, host.dev_mode_enabled):
		if is_instance_valid(host.skin_hint_label):
			host.skin_hint_label.text = "LOCKED: %s" % host.ProgressionSystem.skin_unlock_hint(c_idx)
			host.skin_hint_label.add_theme_color_override("font_color", Color("ffcf70"))
		host._play_sound("ui_click", -0.10)
		return
	host.preferred_skin_idx = c_idx
	refresh_skin_picker_ui(host)
	host._save_settings()
	if host.connected:
		host.set_player_skin.rpc_id(1, host.preferred_skin_idx)
	host._play_sound("ui_click", 0.04)


static func refresh_skin_picker_ui(host: Node) -> void:
	var eff: int = host._local_effective_skin_idx()
	for i in range(host.skin_picker_btns.size()):
		var btn: Button = host.skin_picker_btns[i]
		if not is_instance_valid(btn):
			continue
		var unlocked: bool = host.ProgressionSystem.is_skin_unlocked(i, host.profile_stats, host.dev_mode_enabled)
		var selected: bool = (i == eff)
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"chip_selected" if selected else "chip_default",
			"chip_selected_hover" if selected else "chip_hover",
			8.0, 4.0, 2.0
		)
		var s_name: String = host.ProgressionSystem.skin_short(i)
		btn.text = s_name if unlocked else ("🔒 " + s_name)
		btn.add_theme_color_override(
			"font_color",
			Color("e4fff0") if selected else (Color("d4e6f5") if unlocked else Color("8fa3b4"))
		)
	if is_instance_valid(host.skin_hint_label):
		host.skin_hint_label.text = "%s  •  %s" % [host.ProgressionSystem.skin_name(eff).to_upper(), host.ProgressionSystem.rank_name(host._local_rank_idx()).to_upper()]
		host.skin_hint_label.add_theme_color_override("font_color", host.ProgressionSystem.rank_color(host._local_rank_idx()))
	if is_instance_valid(host.menu_tank_preview):
		host.menu_tank_preview.call("set_tank_skin", eff)


static func select_tank_class(host: Node, idx: int) -> void:
	host.preferred_class_idx = host.TankClasses.clamp_class(idx)
	refresh_class_picker_ui(host)
	refresh_respawn_class_ui(host)
	host._save_settings()
	if host.connected:
		host.set_player_class.rpc_id(1, host.preferred_class_idx)
	host._play_sound("ui_click", 0.02)


static func refresh_respawn_class_ui(host: Node) -> void:
	var dev_on: bool = bool(host.dev_mode_enabled)
	if is_instance_valid(host.respawn_class_bar) and host.respawn_class_bar.has_meta("class_grid"):
		var rgrid: GridContainer = host.respawn_class_bar.get_meta("class_grid")
		if is_instance_valid(rgrid):
			rgrid.columns = 5 if dev_on else 3
	for i in range(host.respawn_class_btns.size()):
		var btn: Button = host.respawn_class_btns[i]
		if not is_instance_valid(btn):
			continue
		btn.visible = dev_on or host.TankClasses.is_core_class(i)
		var selected: bool = (i == host.preferred_class_idx)
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"card_selected" if selected else "card_default",
			"card_selected_hover" if selected else "card_hover",
			10.0, 6.0, 4.0
		)
		var clbl: Variant = btn.get_meta("card_label", null)
		if clbl is Label and is_instance_valid(clbl):
			(clbl as Label).add_theme_color_override("font_color", Color("fff0b8") if selected else Color("d6e6f0"))
		else:
			btn.add_theme_color_override("font_color", Color("fff0b8") if selected else Color("d6e6f0"))


const MODE_GROUPS: Array[Dictionary] = [
	{"name": "SOLO", "modes": ["ffa", "forge", "lts", "evolution"]},
	{"name": "TEAMS", "modes": ["tdm", "capture", "ctf", "vip"]},
	{"name": "PARTY", "modes": ["koth", "juggernaut", "instagib"]},
]


static func mode_group_for(mode_id: String) -> int:
	for gi in range(MODE_GROUPS.size()):
		if mode_id in MODE_GROUPS[gi]["modes"]:
			return gi
	return 0


static func mode_icon_path(mode_id: String) -> String:
	var path: String = "res://assets/ui/icon_mode_%s.svg" % mode_id
	if ResourceLoader.exists(path):
		return path
	return "res://assets/ui/icon_mode_ffa.svg"


static func select_menu_mode_group(host: Node, group_idx: int) -> void:
	host.menu_mode_group_idx = clampi(group_idx, 0, MODE_GROUPS.size() - 1)
	refresh_menu_mode_ui(host)
	host._play_sound("ui_click", 0.02)


static func toggle_menu_advanced(host: Node) -> void:
	host.menu_advanced_open = not bool(host.menu_advanced_open)
	refresh_menu_advanced_ui(host)
	host._play_sound("ui_click", 0.02)


static func refresh_menu_advanced_ui(host: Node) -> void:
	var open: bool = bool(host.get("menu_advanced_open"))
	if is_instance_valid(host.menu_advanced_box):
		host.menu_advanced_box.visible = open
	if is_instance_valid(host.menu_advanced_btn):
		var btxt: String = "OFF" if host.preferred_bots == 0 else str(host.preferred_bots)
		var ptxt: String = host.BubbleSystem.freq_label(host.preferred_powerup_freq)
		host.menu_advanced_btn.text = ("▾  ADVANCED" if open else "▸  ADVANCED   (BOTS: %s • PU: %s)" % [btxt, ptxt])


static func open_mode_picker(host: Node) -> void:
	if is_instance_valid(host.mode_picker_modal):
		var cur_m: String = str(host.current_result.get("mode", host.preferred_mode)) if host.connected else host.preferred_mode
		if cur_m in host.ModeSystem.MODES:
			host.preferred_mode = cur_m
		host.mode_picker_preview_id = host.preferred_mode
		refresh_menu_mode_ui(host)
		refresh_mode_picker_preview(host)
		host.mode_picker_modal.visible = true
		var p: Node = host.mode_picker_modal.get_parent()
		if p != null:
			p.move_child(host.mode_picker_modal, p.get_child_count() - 1)
		host._play_sound("ui_click", 0.02)


static func close_mode_picker(host: Node) -> void:
	if is_instance_valid(host.mode_picker_modal) and host.mode_picker_modal.visible:
		host.mode_picker_modal.visible = false
		host._play_sound("ui_click", -0.02)


static func preview_mode_picker(host: Node, mode_id: String) -> void:
	host.mode_picker_preview_id = mode_id if mode_id in host.ModeSystem.MODES else "ffa"
	refresh_mode_picker_preview(host)
	host._play_sound("ui_click", 0.01)


static func confirm_mode_picker(host: Node) -> void:
	var chosen: String = host.mode_picker_preview_id if host.mode_picker_preview_id in host.ModeSystem.MODES else host.preferred_mode
	select_menu_mode(host, chosen)


static func refresh_mode_picker_preview(host: Node) -> void:
	var pv_m: String = host.mode_picker_preview_id if host.mode_picker_preview_id in host.ModeSystem.MODES else host.preferred_mode
	var facts: Dictionary = host.ModeSystem.mode_preview_facts(pv_m)
	var grp_name: String = str(MODE_GROUPS[mode_group_for(pv_m)]["name"])
	if is_instance_valid(host.mode_picker_preview_icon):
		host.mode_picker_preview_icon.texture = load(mode_icon_path(pv_m)) as Texture2D
	if is_instance_valid(host.mode_picker_preview_title):
		host.mode_picker_preview_title.text = str(facts["title"])
	if is_instance_valid(host.mode_picker_preview_badge):
		host.mode_picker_preview_badge.text = "%s  •  %s  •  %s" % [grp_name, str(facts["min_players"]), str(facts["team_tag"])]
	if is_instance_valid(host.mode_picker_preview_desc):
		host.mode_picker_preview_desc.text = str(facts["desc"])
	var chip_texts: Array[String] = [
		"WIN: %s" % str(facts["win"]),
		"RESPAWN: %s" % str(facts["respawn"]),
		"PREP: %s" % str(facts["prep"]),
		"CLASSES: %s" % str(facts["classes"])
	]
	for ci in range(mini(host.mode_picker_preview_chips.size(), chip_texts.size())):
		if is_instance_valid(host.mode_picker_preview_chips[ci]):
			host.mode_picker_preview_chips[ci].text = chip_texts[ci]
	if is_instance_valid(host.mode_picker_confirm_btn):
		host.mode_picker_confirm_btn.text = "✓ CONFIRM %s" % str(facts["short"])
	var dev_on: bool = bool(host.dev_mode_enabled)
	var grp_counts: Array[int] = []
	for _gi in range(MODE_GROUPS.size()):
		grp_counts.append(0)
	for i in range(host.mode_picker_btns.size()):
		var btn: Button = host.mode_picker_btns[i]
		if not is_instance_valid(btn):
			continue
		var mid: String = str(btn.get_meta("mode_id")) if btn.has_meta("mode_id") else (host.ModeSystem.MODES[i] if i < host.ModeSystem.MODES.size() else "")
		var allowed: bool = dev_on or host.ModeSystem.is_core_mode(mid)
		btn.visible = allowed
		if allowed and btn.has_meta("mode_group"):
			var mg: int = int(btn.get_meta("mode_group"))
			if mg >= 0 and mg < grp_counts.size():
				grp_counts[mg] += 1
		var selected: bool = (mid == pv_m)
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"card_selected" if selected else "card_default",
			"card_selected_hover" if selected else "card_hover",
			16.0, 8.0, 6.0
		)
		if btn.has_meta("card_label"):
			var clbl: Label = btn.get_meta("card_label")
			if is_instance_valid(clbl):
				clbl.add_theme_color_override("font_color", Color("ffd86b") if selected else Color("eef6ff"))
		if btn.has_meta("selected_badge"):
			var badge: Control = btn.get_meta("selected_badge")
			if is_instance_valid(badge):
				badge.modulate.a = 1.0 if selected else 0.0
	if is_instance_valid(host.mode_picker_modal) and host.mode_picker_modal.has_meta("mode_group_headers"):
		var hdrs: Array = host.mode_picker_modal.get_meta("mode_group_headers")
		var rows: Array = host.mode_picker_modal.get_meta("mode_group_rows")
		for gi in range(mini(hdrs.size(), grp_counts.size())):
			var cnt: int = grp_counts[gi]
			var show_grp: bool = cnt > 0
			if is_instance_valid(hdrs[gi]):
				hdrs[gi].visible = show_grp
				var gname: String = str(MODE_GROUPS[gi]["name"])
				hdrs[gi].text = "%s (%d)%s" % [gname, cnt, "  •  DEV" if (dev_on and gi == 2) else ""]
			if gi < rows.size() and is_instance_valid(rows[gi]):
				rows[gi].visible = show_grp


static func select_menu_mode(host: Node, mode_id: String) -> void:
	host.preferred_mode = mode_id if mode_id in host.ModeSystem.MODES else "ffa"
	host.mode_picker_preview_id = host.preferred_mode
	host.menu_mode_group_idx = mode_group_for(host.preferred_mode)
	host.menu_mode_touched = true
	refresh_menu_mode_ui(host)
	if host.connected:
		host.set_game_mode.rpc_id(1, host.preferred_mode)
	if is_instance_valid(host.mode_picker_modal):
		host.mode_picker_modal.visible = false
	host._play_sound("ui_click", 0.02)


static func refresh_menu_mode_ui(host: Node) -> void:
	var active_m: String = host.preferred_mode if host.preferred_mode in host.ModeSystem.MODES else "ffa"
	var req_p: int = host.ModeSystem.min_players(active_m)
	if is_instance_valid(host.mode_desc_label):
		host.mode_desc_label.text = host.ModeSystem.mode_desc(active_m)
	if is_instance_valid(host.menu_active_mode_icon):
		host.menu_active_mode_icon.texture = load(mode_icon_path(active_m)) as Texture2D
	if is_instance_valid(host.menu_active_mode_title):
		host.menu_active_mode_title.text = host.ModeSystem.mode_label(active_m)
	if is_instance_valid(host.menu_active_mode_meta):
		var grp_name: String = str(MODE_GROUPS[mode_group_for(active_m)]["name"])
		host.menu_active_mode_meta.text = "%s  •  %d+ PLAYERS" % [grp_name, req_p]
	refresh_mode_picker_preview(host)
	refresh_menu_advanced_ui(host)
	refresh_mobile_summaries(host)


static func select_menu_bots(host: Node, cnt: int) -> void:
	host.preferred_bots = clampi(cnt, 0, host.BotAI.MAX_BOTS)
	host.menu_bots_touched = true
	refresh_menu_bots_ui(host)
	if host.connected:
		host.set_bot_count.rpc_id(1, host.preferred_bots)
	host._play_sound("ui_click", 0.02)


static func refresh_menu_bots_ui(host: Node) -> void:
	for i in range(host.bot_picker_btns.size()):
		var btn: Button = host.bot_picker_btns[i]
		if not is_instance_valid(btn):
			continue
		var selected: bool = (host.preferred_bots == i)
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"chip_selected" if selected else "chip_default",
			"chip_selected_hover" if selected else "chip_hover",
			12.0, 8.0, 4.0
		)
		btn.add_theme_color_override("font_color", Color("e4fff0") if selected else Color("d8eaf7"))
	refresh_menu_advanced_ui(host)
	refresh_mobile_summaries(host)


static func select_menu_powerup_freq(host: Node, freq: String) -> void:
	host.preferred_powerup_freq = host.BubbleSystem.sanitize_freq(freq)
	refresh_menu_powerup_ui(host)
	host._save_settings()
	if host.connected:
		host.set_powerup_freq.rpc_id(1, host.preferred_powerup_freq)
	host._play_sound("ui_click", 0.02)


static func cycle_powerup_freq(host: Node) -> void:
	var cur: String = host.BubbleSystem.sanitize_freq(str(host.current_result.get("pfreq", host.preferred_powerup_freq))) if host.connected else host.preferred_powerup_freq
	var idx: int = host.BubbleSystem.POWERUP_FREQS.find(cur)
	var next_freq: String = host.BubbleSystem.POWERUP_FREQS[(idx + 1) % host.BubbleSystem.POWERUP_FREQS.size()]
	select_menu_powerup_freq(host, next_freq)


static func refresh_menu_powerup_ui(host: Node) -> void:
	for i in range(host.powerup_picker_btns.size()):
		var btn: Button = host.powerup_picker_btns[i]
		if not is_instance_valid(btn) or i >= host.BubbleSystem.POWERUP_FREQS.size():
			continue
		var selected: bool = (host.BubbleSystem.POWERUP_FREQS[i] == host.preferred_powerup_freq)
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"chip_selected" if selected else "chip_default",
			"chip_selected_hover" if selected else "chip_hover",
			12.0, 8.0, 4.0
		)
		btn.add_theme_color_override("font_color", Color("fff2b8") if selected else Color("d8eaf7"))
	refresh_menu_advanced_ui(host)
	refresh_mobile_summaries(host)


static func select_settings_tab(host: Node, tab_idx: int) -> void:
	host.settings_active_tab = clampi(tab_idx, 0, maxi(0, host.settings_tab_panels.size() - 1))
	for i in range(host.settings_tab_panels.size()):
		if is_instance_valid(host.settings_tab_panels[i]):
			host.settings_tab_panels[i].visible = (i == host.settings_active_tab)
	for i in range(host.settings_tab_btns.size()):
		var btn: Button = host.settings_tab_btns[i]
		if not is_instance_valid(btn):
			continue
		var selected: bool = (i == host.settings_active_tab)
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"btn_amber" if selected else "btn_steel",
			"btn_amber_hover" if selected else "btn_steel_hover",
			12.0, 10.0, 4.0
		)
		btn.add_theme_color_override("font_color", Color("fff6dc") if selected else Color("cde2f2"))
	if is_instance_valid(host.lobby_open_btn):
		host.lobby_open_btn.disabled = not host.connected


static func open_menu_settings(host: Node) -> void:
	if is_instance_valid(host.settings_panel):
		select_settings_tab(host, 1)
		host.settings_panel.visible = true
		host._play_sound("ui_click", 0.02)


static func close_settings_panel(host: Node) -> void:
	if is_instance_valid(host.settings_button) and host.settings_button.button_pressed:
		host.settings_button.button_pressed = false
	elif is_instance_valid(host.settings_panel):
		host.settings_panel.visible = false
	host._play_sound("ui_click", 0.02)


static func open_class_picker(host: Node, hold_deploy: bool = false) -> void:
	if is_instance_valid(host.class_picker_modal):
		host.class_picker_pending_idx = host.preferred_class_idx
		host.class_picker_deploy_hold = hold_deploy and host.connected and host.in_room
		if host.class_picker_deploy_hold:
			host.set_deploy_hold.rpc_id(1, true)
		refresh_class_picker_modal(host)
		host.class_picker_modal.visible = true
		var p: Node = host.class_picker_modal.get_parent()
		if p != null:
			p.move_child(host.class_picker_modal, p.get_child_count() - 1)
		host._play_sound("ui_click", 0.02)


static func close_class_picker(host: Node) -> void:
	if host.class_picker_deploy_hold:
		host.class_picker_deploy_hold = false
		if host.connected:
			host.set_deploy_hold.rpc_id(1, false)
	if is_instance_valid(host.class_picker_modal) and host.class_picker_modal.visible:
		host.class_picker_modal.visible = false
		host._play_sound("ui_click", -0.02)


static func preview_class_in_modal(host: Node, idx: int) -> void:
	host.class_picker_pending_idx = host.TankClasses.clamp_class(idx)
	refresh_class_picker_modal(host)
	host._play_sound("ui_click", 0.02)


static func confirm_class_from_modal(host: Node) -> void:
	var chosen: int = host.TankClasses.clamp_class(host.class_picker_pending_idx)
	select_tank_class(host, chosen)
	if host.class_picker_deploy_hold:
		host.class_picker_deploy_hold = false
		if host.connected:
			host.set_deploy_hold.rpc_id(1, false)
	if is_instance_valid(host.class_picker_modal):
		host.class_picker_modal.visible = false
	host._play_sound("ui_click", 0.05)


static func refresh_class_picker_modal(host: Node) -> void:
	var dev_on: bool = bool(host.dev_mode_enabled)
	var pick_idx: int = host.class_picker_pending_idx if is_instance_valid(host.class_picker_modal) and host.class_picker_modal.visible else host.preferred_class_idx
	if is_instance_valid(host.class_picker_modal) and host.class_picker_modal.has_meta("title_label"):
		var tlbl: Label = host.class_picker_modal.get_meta("title_label")
		if is_instance_valid(tlbl):
			var c_cnt: int = host.TankClasses.available_classes(dev_on).size()
			tlbl.text = "GARAGE — SELECT TANK (%d%s)" % [c_cnt, " • DEV" if dev_on else ""]
	if is_instance_valid(host.class_picker_hint_label):
		var pname: String = host.TankClasses.class_name_str(pick_idx)
		if host.class_picker_deploy_hold:
			host.class_picker_hint_label.text = "RESPAWN PAUSED • CONFIRM TO DEPLOY AS %s" % pname
		elif host.in_room and host.current_result.get("active", false) and not host.current_result.get("lobby", false):
			host.class_picker_hint_label.text = "NEXT RESPAWN: %s" % pname
		else:
			host.class_picker_hint_label.text = "SELECTED: %s" % pname
	if is_instance_valid(host.class_picker_confirm_btn):
		host.class_picker_confirm_btn.text = "CONFIRM & DEPLOY" if host.class_picker_deploy_hold else "CONFIRM"
	for i in range(host.class_picker_modal_btns.size()):
		var btn: Button = host.class_picker_modal_btns[i]
		if not is_instance_valid(btn):
			continue
		btn.visible = dev_on or host.TankClasses.is_core_class(i)
		var selected: bool = (pick_idx == i)
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"card_selected" if selected else "card_default",
			"card_selected_hover" if selected else "card_hover",
			16.0, 8.0, 6.0
		)
		if btn.has_meta("card_label"):
			var clbl: Label = btn.get_meta("card_label")
			if is_instance_valid(clbl):
				clbl.add_theme_color_override("font_color", Color("ffd86b") if selected else Color("eef6ff"))
		if btn.has_meta("selected_badge"):
			var badge: Control = btn.get_meta("selected_badge")
			if is_instance_valid(badge):
				badge.modulate.a = 1.0 if selected else 0.0


static func refresh_class_picker_ui(host: Node) -> void:
	var cname: String = host.TankClasses.class_name_str(host.preferred_class_idx)
	if is_instance_valid(host.class_desc_label):
		host.class_desc_label.text = host.TankClasses.class_desc(host.preferred_class_idx)
	if is_instance_valid(host.class_toggle_btn):
		host.class_toggle_btn.text = "TANK CLASS: %s" % cname
	if is_instance_valid(host.lobby_class_btn):
		host.lobby_class_btn.text = "CLASS: %s" % cname
	if is_instance_valid(host.end_class_btn):
		host.end_class_btn.text = "CLASS: %s" % cname
	var dev_on: bool = bool(host.dev_mode_enabled)
	if is_instance_valid(host.mobile_loadout_sheet) and host.mobile_loadout_sheet.has_meta("class_header_label"):
		var chdr: Label = host.mobile_loadout_sheet.get_meta("class_header_label")
		if is_instance_valid(chdr):
			var c_cnt: int = host.TankClasses.available_classes(dev_on).size()
			chdr.text = "TANK CLASS (%d%s)" % [c_cnt, " • DEV" if dev_on else ""]
	for i in range(host.class_picker_btns.size()):
		var btn: Button = host.class_picker_btns[i]
		if not is_instance_valid(btn):
			continue
		btn.visible = dev_on or host.TankClasses.is_core_class(i)
		var selected: bool = (host.preferred_class_idx == i)
		host.HudBuilder._apply_slice_btn_styles(
			btn,
			"card_selected" if selected else "card_default",
			"card_selected_hover" if selected else "card_hover",
			16.0, 8.0, 6.0
		)
		if btn.has_meta("card_label"):
			var clbl: Label = btn.get_meta("card_label")
			if is_instance_valid(clbl):
				clbl.add_theme_color_override("font_color", Color("ffd86b") if selected else Color("eef6ff"))
		if btn.has_meta("selected_badge"):
			var badge: Control = btn.get_meta("selected_badge")
			if is_instance_valid(badge):
				badge.modulate.a = 1.0 if selected else 0.0
	refresh_class_picker_modal(host)
	refresh_mobile_summaries(host)
	host._refresh_tank_stats_ui()
	if is_instance_valid(host.class_stats_row):
		for child in host.class_stats_row.get_children():
			child.queue_free()
		var stat_bold: Font = host.HudBuilder._make_body_font()
		var cdef: Dictionary = host.TankClasses.get_def(host.preferred_class_idx)
		var hp_val: int = int(cdef["max_hp"])
		var dmg_val: int = int(cdef["shell_dmg"])
		var pel_val: int = int(cdef.get("pellets", 1))
		var spd_val: float = float(cdef["move_speed"])
		var rng_m: int = int(round(host.TankClasses.shell_range(host.preferred_class_idx)))
		var splash_val: float = float(cdef.get("splash_radius", 0.0))
		var dmg_txt: String = ("%dx%d DMG" % [pel_val, dmg_val]) if pel_val > 1 else ("%d DMG" % dmg_val)
		var fourth_txt: String = "%dm RNG" % rng_m
		if splash_val > 0.0:
			fourth_txt = "%dm AOE" % rng_m
		elif int(cdef.get("max_bounces", 0)) > 0:
			fourth_txt = "%dm BOUNCE" % rng_m
		elif str(cdef.get("dash_special", "")) == "mine":
			fourth_txt = "%dm MINE" % rng_m
		elif str(cdef.get("dash_special", "")) == "heal":
			fourth_txt = "%dm HEAL" % rng_m
		elif float(cdef["shell_speed"]) >= 34.0:
			fourth_txt = "%dm RAIL" % rng_m
		elif pel_val == 3:
			fourth_txt = "%dm FLAK" % rng_m
		var stat_specs: Array = [
			["res://assets/ui/icon_heart.svg", "%d HP" % hp_val],
			["res://assets/ui/icon_flame.svg", dmg_txt],
			["res://assets/ui/icon_speed.svg", "%.1f SPD" % spd_val],
			["res://assets/ui/icon_turret.svg", fourth_txt],
		]
		var is_mob_stats: bool = host._is_touch_ui()
		var stat_ico_px: int = 18 if is_mob_stats else 14
		var stat_font_px: int = 15 if is_mob_stats else 12
		for si in range(stat_specs.size()):
			if si > 0:
				var dot: Label = host.HudBuilder.make_label("•", stat_font_px, Color(0.65, 0.78, 0.88, 0.65))
				host.class_stats_row.add_child(dot)
			var chip := HBoxContainer.new()
			chip.add_theme_constant_override("separation", 5 if is_mob_stats else 4)
			var ico := TextureRect.new()
			ico.texture = load(str(stat_specs[si][0])) as Texture2D
			ico.custom_minimum_size = Vector2(stat_ico_px, stat_ico_px)
			ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			ico.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_child(ico)
			var slbl: Label = host.HudBuilder.make_label(str(stat_specs[si][1]), stat_font_px, Color("eef6ff"))
			slbl.add_theme_font_override("font", stat_bold)
			slbl.add_theme_constant_override("outline_size", 2)
			slbl.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.09, 0.92))
			chip.add_child(slbl)
			host.class_stats_row.add_child(chip)
	if is_instance_valid(host.menu_tank_preview):
		host.menu_tank_preview.call("set_tank_class", host.preferred_class_idx)


static func refresh_mobile_summaries(host: Node) -> void:
	if is_instance_valid(host.mobile_loadout_summary):
		var cname: String = host.TankClasses.class_name_str(host.preferred_class_idx)
		var nick: String = host.name_field.text.strip_edges() if is_instance_valid(host.name_field) else host.player_name
		if nick.is_empty():
			nick = "AUTO NAME"
		host.mobile_loadout_summary.text = "%s  •  %s" % [cname, nick]
	if is_instance_valid(host.mobile_color_dot):
		var st := host.mobile_color_dot.get_theme_stylebox("panel") as StyleBoxFlat
		if st != null:
			st.bg_color = host.COLORS[host.preferred_color_idx] if (host.preferred_color_idx >= 0 and host.preferred_color_idx < host.COLORS.size()) else Color("5cc8ff")
	if is_instance_valid(host.mobile_match_summary):
		var mshort: String = host.ModeSystem.mode_short(host.preferred_mode)
		var btxt: String = "NO BOTS" if host.preferred_bots == 0 else ("%d BOT%s" % [host.preferred_bots, "" if host.preferred_bots == 1 else "S"])
		var ptxt: String = "PU:%s" % host.BubbleSystem.freq_label(host.preferred_powerup_freq)
		host.mobile_match_summary.text = "%s • %s • %s" % [mshort, btxt, ptxt]


static func open_mobile_drawer(host: Node, target: Control) -> void:
	if is_instance_valid(host.mobile_home_stack):
		host.mobile_home_stack.visible = false
	if is_instance_valid(host.mobile_loadout_sheet):
		host.mobile_loadout_sheet.visible = (target == host.mobile_loadout_sheet)
	if is_instance_valid(host.mobile_match_sheet):
		host.mobile_match_sheet.visible = (target == host.mobile_match_sheet)
	if is_instance_valid(host.mobile_code_sheet):
		host.mobile_code_sheet.visible = false
	if is_instance_valid(target):
		target.modulate.a = 0.0
		var tw := target.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(target, "modulate:a", 1.0, 0.16)
	host._play_sound("ui_click", 0.02)


static func close_mobile_sheets(host: Node) -> void:
	var was_drawer: bool = (
		(is_instance_valid(host.mobile_loadout_sheet) and host.mobile_loadout_sheet.visible)
		or (is_instance_valid(host.mobile_match_sheet) and host.mobile_match_sheet.visible)
	)
	if is_instance_valid(host.mobile_loadout_sheet):
		host.mobile_loadout_sheet.visible = false
	if is_instance_valid(host.mobile_match_sheet):
		host.mobile_match_sheet.visible = false
	if is_instance_valid(host.mobile_code_sheet):
		host.mobile_code_sheet.visible = false
	if is_instance_valid(host.mobile_home_stack):
		host.mobile_home_stack.visible = true
		if was_drawer:
			host.mobile_home_stack.modulate.a = 0.0
			var tw: Tween = host.mobile_home_stack.create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(host.mobile_home_stack, "modulate:a", 1.0, 0.14)
