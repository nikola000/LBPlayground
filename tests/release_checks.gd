extends SceneTree

const MAIN_SCENE = preload("res://scenes/main.tscn")

var failures: Array[String] = []
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := MAIN_SCENE.instantiate()
	host.is_dedicated = false
	root.add_child(host)
	await process_frame

	# 1. Version metadata & updater helpers
	_check(host.APP_VERSION.split(".").size() == 3, "APP_VERSION should be semver X.Y.Z")
	_check(host.PROTOCOL_VERSION == 10, "PROTOCOL_VERSION should be 10")
	_check(host._is_newer_version("1.0.16", "1.0.15"), "_is_newer_version detects newer patch")
	_check(not host._is_newer_version("1.0.15", "1.0.15"), "_is_newer_version rejects equal version")
	_check(not host._is_newer_version("1.0.14", "1.0.15"), "_is_newer_version rejects older version")
	_check(is_instance_valid(host.how_to_play_panel), "how_to_play_panel should be built")
	_check(is_instance_valid(host.update_modal), "update_modal should be built")
	_check(is_instance_valid(host.update_download_btn), "update_download_btn should be built")
	_check(not host.update_modal.visible, "update_modal starts hidden")

	# 2. How-to-Play open & close marks onboarding_seen
	host.onboarding_seen = false
	host._open_how_to_play()
	_check(host.how_to_play_panel.visible, "how_to_play_panel opens")
	host._close_how_to_play()
	_check(not host.how_to_play_panel.visible, "how_to_play_panel closes")
	_check(host.onboarding_seen, "closing how_to_play marks onboarding_seen")

	# 3. Protocol mismatch triggers Update Required modal
	host.protocol_mismatch(99)
	_check(host.update_modal.visible, "protocol_mismatch shows update_modal")
	_check(host.update_modal_body.text.find("v" + host.APP_VERSION) != -1 and host.update_modal_body.text.find("v99") != -1, "update_modal displays client and server versions")
	host._close_update_modal()
	_check(not host.update_modal.visible, "update_modal closes cleanly")

	# 4. Lobby No-Minimap rule & HUD custom offsets
	host.connected = true
	host.current_result = {"mmap": false}
	_check(not host._is_minimap_allowed(), "_is_minimap_allowed returns false when mmap=false")
	host.current_result = {"mmap": true}
	_check(host._is_minimap_allowed(), "_is_minimap_allowed returns true when mmap=true")
	host.connected = false
	host.hud_custom_offsets["dash"] = Vector2(42.0, -18.0)
	host.SettingsStore.apply_hud_layout(host)
	_check(host.hud_custom_offsets.has("dash"), "hud_custom_offsets retains custom offset")
	host._reset_hud_layout()
	_check(host.hud_custom_offsets.is_empty(), "_reset_hud_layout clears hud_custom_offsets")

	# 5. Arena Layout presets (STD / OPEN / CQB) & Repair Pads toggle
	host.arena_layout = 0
	host.CoverSystem.reset_covers(host)
	var std_cov: int = host.covers.size()
	host.arena_layout = 1
	host.CoverSystem.reset_covers(host)
	var open_cov: int = host.covers.size()
	host.arena_layout = 2
	host.CoverSystem.reset_covers(host)
	var cqb_cov: int = host.covers.size()
	_check(open_cov < std_cov and std_cov < cqb_cov, "Arena layouts scale covers OPEN < STD < CQB")
	host.repair_pads_enabled = false
	host.RepairPadSystem.reset_pads(host)
	_check(host.repair_pads.is_empty(), "Repair pads disabled spawns 0 pads")
	host.repair_pads_enabled = true
	host.RepairPadSystem.reset_pads(host)
	_check(host.repair_pads.size() == 2, "Repair pads enabled spawns 2 pads")

	# 6. 2-4 Teams & Labudovo Brdo building sector colors (ZUTE/PLAVE/CRVENE/ZELENE)
	host.game_mode = "tdm"
	host.team_count = 4
	var tcols: Array[int] = [0, 1, 2, 3]
	host.team_colors = tcols
	_check(host.ModeSystem.team_sector_name(1, host.team_colors) == "ZUTE", "Team 1 sector ZUTE")
	_check(host.ModeSystem.team_sector_name(2, host.team_colors) == "PLAVE", "Team 2 sector PLAVE")
	_check(host.ModeSystem.team_sector_name(3, host.team_colors) == "CRVENE", "Team 3 sector CRVENE")
	_check(host.ModeSystem.team_sector_name(4, host.team_colors) == "ZELENE", "Team 4 sector ZELENE")
	host.players = {
		1: {"hp": 100, "team": 0},
		2: {"hp": 100, "team": 0},
		3: {"hp": 100, "team": 0},
		4: {"hp": 100, "team": 0},
	}
	host.ModeSystem.rebalance_teams(host)
	var seen_teams: Dictionary = {}
	for pid in host.players.keys():
		seen_teams[int(host.players[pid]["team"])] = true
	_check(seen_teams.size() == 4, "4-team rebalance spreads 4 players across all 4 teams")
	host.team_scores = {1: 2.0, 2: 3.0, 3: 7.0, 4: 4.0}
	_check(host.ModeSystem.win_id_to_team(host.ModeSystem.finish_time_limit(host)) == 3, "4-team time limit selects Team 3 as winner")

	# 7. Combat Juice damage popup event
	host.damage_number_event(Vector2(2.0, 2.0), 32, 1, 0)
	_check(host.damage_popups.size() == 1 and str(host.damage_popups[0]["text"]) == "-32!", "damage_number_event queues crit popup")

	# 8. Scope compact floating stick area & fire-only right stick mode
	var joystick_script: Script = load("res://scripts/virtual_stick.gd")
	host.local_drive = Control.new()
	host.local_drive.set_script(joystick_script)
	host.local_aim = Control.new()
	host.local_aim.set_script(joystick_script)
	_check(host.scope_stick_fire_only == true, "scope_stick_fire_only defaults to true")
	host._set_scope(false)
	var un_w: float = host.local_drive.anchor_right - host.local_drive.anchor_left
	var un_h: float = host.local_drive.anchor_bottom - host.local_drive.anchor_top
	var un_r: float = float(host.local_drive.get("stick_radius"))
	_check(not bool(host.local_aim.get("fire_only_mode")), "Unscoped aim stick is not fire-only")
	host._set_scope(true)
	var sc_w: float = host.local_drive.anchor_right - host.local_drive.anchor_left
	var sc_h: float = host.local_drive.anchor_bottom - host.local_drive.anchor_top
	var sc_r: float = float(host.local_drive.get("stick_radius"))
	_check(sc_w < un_w and sc_h < un_h, "Opening scope shrinks floating stick trigger zone")
	_check(is_equal_approx(sc_r, un_r), "Opening scope preserves full stick visual radius")
	_check(host.local_drive.offset_left > 16.0 and host.local_aim.offset_right < -16.0, "Scoped stick zones inset from screen corners")
	_check(bool(host.local_aim.get("fire_only_mode")), "Scoped aim stick switches to fire-only by default")
	var fire_box_w: float = host.local_aim.offset_right - host.local_aim.offset_left
	_check(is_equal_approx(host.local_aim.anchor_left, 1.0) and fire_box_w >= 156.0, "Scoped FIRE ONLY uses compact fixed FIRE button at natural thumb spot")
	host.scope_stick_fire_only = false
	host.SettingsStore.apply_hud_layout(host)
	_check(not bool(host.local_aim.get("fire_only_mode")), "Toggling scope_stick_fire_only restores aim+fire in scope")
	host._set_scope(false)
	_check(is_equal_approx(host.local_drive.anchor_right - host.local_drive.anchor_left, un_w), "Closing scope restores normal stick width")
	# Per-element HUD custom scale check (buttons + sticks + resizable floating trigger zones)
	host.dash_button = Button.new()
	host.chat_button = Button.new()
	var aim_w_default: float = host.local_aim.anchor_right - host.local_aim.anchor_left
	var aim_h_default: float = host.local_aim.anchor_bottom - host.local_aim.anchor_top
	_check(aim_w_default <= 0.24 and aim_h_default <= 0.38, "Default normal aim floating trigger zone is tightened (<=24% x 38%)")
	host.hud_custom_scales = {"dash": 1.4, "chat": 1.3, "drive": 1.25, "aim": 0.65}
	host.SettingsStore.apply_hud_layout(host)
	var dash_w_scaled: float = host.dash_button.offset_right - host.dash_button.offset_left
	var dash_h_scaled: float = host.dash_button.offset_bottom - host.dash_button.offset_top
	var chat_w_scaled: float = host.chat_button.offset_right - host.chat_button.offset_left
	var chat_h_scaled: float = host.chat_button.offset_bottom - host.chat_button.offset_top
	var aim_w_shrunk: float = host.local_aim.anchor_right - host.local_aim.anchor_left
	var aim_h_shrunk: float = host.local_aim.anchor_bottom - host.local_aim.anchor_top
	_check(dash_w_scaled > 115.0 and is_equal_approx(dash_w_scaled, dash_h_scaled) and chat_w_scaled > 68.0 and is_equal_approx(chat_w_scaled, chat_h_scaled), "Per-element hud_custom_scales resizes circular dash and square chat buttons")
	_check(float(host.local_drive.get("stick_radius")) > un_r + 10.0, "Per-element hud_custom_scales resizes drive stick radius")
	_check(aim_w_shrunk < aim_w_default - 0.03 and aim_h_shrunk < aim_h_default - 0.05, "Per-element hud_custom_scales['aim'] resizes aim floating trigger zone")
	host.hud_custom_scales["aim"] = 1.45
	host.SettingsStore.apply_hud_layout(host)
	var aim_w_grown: float = host.local_aim.anchor_right - host.local_aim.anchor_left
	var aim_h_grown: float = host.local_aim.anchor_bottom - host.local_aim.anchor_top
	_check(aim_w_grown > aim_w_default + 0.04 and aim_h_grown > aim_h_default + 0.06, "Per-element hud_custom_scales['aim'] expands aim floating trigger zone when scaled up")
	host.dash_button.free()
	host.chat_button.free()
	host.hud_custom_scales.clear()
	host.local_drive.free()
	host.local_aim.free()

	# 8b. Grouped Main Menu modes & unique SVG icons for all 11 modes
	var grouped_modes: Dictionary = {}
	for grp in host.MenuController.MODE_GROUPS:
		for gm_id in grp["modes"]:
			grouped_modes[str(gm_id)] = true
	_check(grouped_modes.size() == host.ModeSystem.MODES.size(), "MenuController.MODE_GROUPS covers all 11 game modes")
	var unique_icons: Dictionary = {}
	for mid in host.ModeSystem.MODES:
		var ip: String = host.MenuController.mode_icon_path(mid)
		unique_icons[ip] = true
	_check(unique_icons.size() == host.ModeSystem.MODES.size(), "All 11 game modes map to distinct SVG icons")

	# 9. Tank Forge upgrade system, Energy Shield, Capstones & economy
	var US = host.UpgradeSystem
	host.game_mode = "forge"
	host.team_count = 0
	host.sudden_death_active = false
	host.finished_match = false
	host.players = {
		1: host._initial_player(0, 0),
		2: host._initial_player(1, 0),
		-1: host._initial_player(2, 0)
	}
	US.init_player(host.players[1], true)
	US.init_player(host.players[2], true)
	US.init_player(host.players[-1], true)
	_check(int(host.players[1]["up"]) == 5 and int(host.players[1]["max_hp"]) == 100, "Forge starts with 5 UP and 100 HP")
	# Spend all 5 UP into Shield -> Lv 5 Aegis Aura Capstone (80 max shield)
	for _i in range(5):
		_check(US.spend_point(host, 1, US.STAT_SHIELD), "Spending UP on Shield succeeds")
	_check(int(host.players[1]["up"]) == 0 and US.has_capstone(host.players[1], US.STAT_SHIELD), "Shield Lv 5 unlocks Aegis Aura Capstone")
	_check(int(host.players[1]["esm"]) == 80 and is_equal_approx(float(host.players[1]["es"]), 80.0), "Shield Lv 5 grants 80 Energy Shield")
	# Aegis Aura reduces incoming damage by 12% while shield > 0 (40 -> 35)
	var sh_abs: Dictionary = US.absorb_shield_damage(host.players[1], 40)
	_check(int(sh_abs["shield_dmg"]) == 35 and int(sh_abs["hp_dmg"]) == 0, "Aegis Aura absorbs -12% reduced damage into shield")
	# Shield regens after 4s delay
	US.tick_player(host, 1, 3.0)
	var es_before_regen: float = float(host.players[1]["es"])
	US.tick_player(host, 1, 2.0)
	_check(float(host.players[1]["es"]) > es_before_regen, "Energy Shield regenerates after 4s out of combat")
	# Hybrid economy: Kill (+2 UP), Damage (+1 UP per 140), Supply Drop (+3 UP), Catch-up (+1 UP / 2 deaths)
	US.on_kill(host, 1, 2)
	_check(int(host.players[1]["up"]) == 2, "Kill grants +2 UP")
	US.on_kill(host, 1, 2)
	_check(int(host.players[2]["up"]) == 6, "Victim catch-up grants +1 UP after 2 deaths without kill")
	US.on_damage_dealt(host, 1, 140)
	_check(int(host.players[1]["up"]) == 5, "140 damage grants +1 UP")
	US.on_supply_drop(host, 1)
	_check(int(host.players[1]["up"]) == 8, "Supply drop grants +3 UP")
	# Bot auto-spends points
	US.bot_spend_points(host, -1)
	_check(int(host.players[-1]["up"]) == 0, "Bot auto-spends all available Forge UP")
	# Optional team mode for Forge
	_check(not host.ModeSystem.is_team_active("forge", 0), "Forge with tc=0 runs as FFA")
	_check(host.ModeSystem.is_team_active("forge", 3) and host.ModeSystem.effective_team_count("forge", 3) == 3, "Forge with tc=3 runs with 3 teams")

	host.queue_free()
	await process_frame

	# 10. Mobile UI verification (LBTANKS_MOBILE_UI=1) — shared 11-mode picker works in BOTH Main Menu & Lobby
	OS.set_environment("LBTANKS_MOBILE_UI", "1")
	var mob_host := MAIN_SCENE.instantiate()
	mob_host.is_dedicated = false
	root.add_child(mob_host)
	await process_frame
	_check(mob_host._is_touch_ui(), "Mobile test harness activates touch UI path")
	_check(is_instance_valid(mob_host.mode_picker_modal), "Mobile UI builds shared mode_picker_modal")
	_check(mob_host.mode_picker_btns.size() == mob_host.ModeSystem.MODES.size(), "Mobile mode_picker_modal contains all 11 mode cards")
	_check(is_instance_valid(mob_host.menu_active_mode_btn), "Mobile match drawer has active mode card button")
	mob_host.menu_active_mode_btn.pressed.emit()
	_check(mob_host.mode_picker_modal.visible, "Tapping Mobile Main Menu active mode card opens mode_picker_modal")
	mob_host._preview_mode_picker("forge")
	_check(mob_host.mode_picker_modal.visible and mob_host.mode_picker_preview_id == "forge" and mob_host.preferred_mode != "forge" and mob_host.mode_picker_preview_title.text == "TANK FORGE", "Tapping mode card previews rules without closing modal or committing yet")
	mob_host.mode_picker_confirm_btn.pressed.emit()
	_check(mob_host.preferred_mode == "forge" and not mob_host.mode_picker_modal.visible, "Confirming mode in Mode Picker commits mode and closes modal")
	mob_host.lobby_mode_btn.pressed.emit()
	_check(mob_host.mode_picker_modal.visible, "Tapping Lobby mode button on Mobile opens shared mode_picker_modal")
	mob_host._close_mode_picker()
	_check(not mob_host.mode_picker_modal.visible, "Closing Mobile mode_picker_modal hides it")
	# Unified Tabbed Lobby checks (fixed bounds = zero flicker, 3 tabs, independent Time & Target pills)
	_check(mob_host.lobby_panel.grow_horizontal == Control.GROW_DIRECTION_END and mob_host.lobby_panel.clip_contents, "Unified Tabbed Lobby uses fixed bounds with clip_contents to prevent flicker")
	_check(mob_host.lobby_tab_btns.size() == 3 and mob_host.lobby_tab_pages.size() == 3, "Unified Tabbed Lobby has 3 tabs (PLAYERS, MATCH RULES, ARENA & EXTRAS)")
	mob_host._set_lobby_tab(1)
	_check(mob_host.lobby_tab_pages[1].visible and not mob_host.lobby_tab_pages[0].visible, "Switching to MATCH RULES tab shows rules page")
	_check(is_instance_valid(mob_host.lobby_time_slider) and is_instance_valid(mob_host.lobby_target_slider) and is_instance_valid(mob_host.lobby_time_minus_btn) and is_instance_valid(mob_host.lobby_time_plus_btn) and is_instance_valid(mob_host.lobby_target_minus_btn) and is_instance_valid(mob_host.lobby_target_plus_btn), "MATCH RULES tab exposes independent Time Limit and Target sliders with -/+ steppers")
	_check(mob_host.ModeSystem.sanitize_match_length("7m") == "7m" and mob_host.ModeSystem.match_length_seconds("7m") == 420.0 and mob_host.ModeSystem.match_length_from_minutes(7) == "7m", "Arbitrary minute match lengths (e.g. 7m = 420s) sanitize and convert cleanly")
	# Lobby Tank Class Picker modal (1-tap selection instead of 8-click cycling)
	_check(is_instance_valid(mob_host.class_picker_modal) and mob_host.class_picker_modal_btns.size() == mob_host.TankClasses.CLASS_COUNT, "Unified Lobby Tank Class Picker modal builds all 9 tank cards")
	# Curated roster by default (6 core modes, 6 core tank classes); DEV MODE unlocks all 11 modes & 9 tanks
	mob_host.dev_mode_enabled = false
	mob_host._apply_settings()
	var vis_modes_norm: int = 0
	for mb in mob_host.mode_picker_btns:
		if mb.visible:
			vis_modes_norm += 1
	var vis_cls_norm: int = 0
	for cb in mob_host.class_picker_modal_btns:
		if cb.visible:
			vis_cls_norm += 1
	_check(vis_modes_norm == 6 and vis_cls_norm == 6, "Non-DEV mode shows curated 6 core modes & 6 core tank classes (got modes=%d, cls=%d)" % [vis_modes_norm, vis_cls_norm])
	# Top-right hamburger menu & circular ability action button
	_check(is_instance_valid(mob_host.hud_menu_btn) and is_instance_valid(mob_host.hud_menu_panel) and is_instance_valid(mob_host.hud_menu_lobby_btn), "Top-right HUD uses unified hamburger menu with lobby/settings/debug/leave drawer")
	var menu_btn_idx: int = mob_host.hud_menu_btn.get_index()
	var menu_panel_idx: int = mob_host.hud_menu_panel.get_index()
	var hud_scrim: Node = mob_host.hud_safe.get_node_or_null("HudModalBackdropScrim")
	_check(
		menu_panel_idx > mob_host.scope_button.get_index()
		and menu_panel_idx > mob_host.dash_button.get_index()
		and menu_panel_idx > mob_host.chat_button.get_index()
		and menu_panel_idx > mob_host.local_drive.get_index()
		and menu_panel_idx > mob_host.local_aim.get_index()
		and menu_btn_idx > mob_host.scope_button.get_index()
		and hud_scrim != null
		and menu_panel_idx < hud_scrim.get_index(),
		"Hamburger menu button/drawer sit above scope/dash/chat/sticks in scene tree hit-test order and below modal scrim"
	)
	mob_host.hud_menu_btn.button_pressed = true
	_check(mob_host.hud_menu_panel.visible and mob_host._is_blocking_ui_open(), "Opening hamburger menu shows drawer and blocks touch sticks")
	mob_host._close_hud_menu()
	var dash_st: StyleBoxFlat = mob_host.dash_button.get_theme_stylebox("normal") as StyleBoxFlat
	_check(dash_st != null and dash_st.corner_radius_top_left >= 900 and is_instance_valid(mob_host.dash_button.get_meta("ring_overlay", null) as Control), "Ability/Dash action button is styled as a circle with cooldown ring overlay")
	# DEV mode requires secret unlock code (LB2026)
	mob_host._toggle_dev_mode()
	_check(not mob_host.dev_mode_enabled and mob_host.dev_unlock_modal.visible, "Tapping locked DEV MODE opens code unlock modal instead of unlocking immediately")
	var bad_ok: bool = mob_host._submit_dev_code("WRONG")
	_check(not bad_ok and not mob_host.dev_mode_enabled, "Invalid developer code is rejected")
	var good_ok: bool = mob_host._submit_dev_code("LB2026")
	var vis_modes_dev: int = 0
	for mb in mob_host.mode_picker_btns:
		if mb.visible:
			vis_modes_dev += 1
	var vis_cls_dev: int = 0
	for cb in mob_host.class_picker_modal_btns:
		if cb.visible:
			vis_cls_dev += 1
	_check(good_ok and mob_host.dev_mode_enabled and not mob_host.dev_unlock_modal.visible and vis_modes_dev == mob_host.ModeSystem.MODES.size() and vis_cls_dev == mob_host.TankClasses.CLASS_COUNT, "Valid DEV code unlocks all 11 modes & 9 tank classes (got modes=%d, cls=%d)" % [vis_modes_dev, vis_cls_dev])
	mob_host._open_class_picker()
	_check(mob_host.class_picker_modal.visible and mob_host._is_blocking_ui_open(), "Opening class_picker_modal shows modal and blocks touch sticks")
	mob_host._select_class_from_modal(mob_host.TankClasses.CLASS_RICOCHET)
	_check(mob_host.class_picker_pending_idx == mob_host.TankClasses.CLASS_RICOCHET and mob_host.class_picker_modal.visible, "Selecting tank from class_picker_modal previews class and waits for CONFIRM")
	mob_host._confirm_class_from_modal()
	_check(mob_host.preferred_class_idx == mob_host.TankClasses.CLASS_RICOCHET and not mob_host.class_picker_modal.visible, "Confirming tank in class_picker_modal updates class and closes modal")
	mob_host._toggle_dev_mode()
	_check((not mob_host.dev_mode_enabled) and mob_host.preferred_class_idx == mob_host.TankClasses.CLASS_MEDIUM, "Turning DEV MODE off resets DEV-only tank selection back to core Medium")
	# Legacy respawn_class_bar removed (replaced by GARAGE class_picker_modal)
	_check(not is_instance_valid(mob_host.respawn_class_bar), "Legacy respawn_class_bar is removed in favor of GARAGE class_picker_modal")
	mob_host._set_lobby_tab(0)
	_check(mob_host.lobby_tab_pages[0].visible and not mob_host.lobby_tab_pages[1].visible, "Switching back to PLAYERS tab shows roster page")
	# Lobby blocks sticks and minimap expansion
	mob_host.lobby_panel.visible = true
	mob_host._sync_stick_input_lock()
	_check(mob_host._is_blocking_ui_open(), "Visible lobby_panel counts as blocking UI")
	_check(bool(mob_host.local_drive.get("input_locked")) and bool(mob_host.local_aim.get("input_locked")), "Visible lobby_panel locks both touch sticks")
	mob_host._toggle_minimap_expanded(true)
	_check(not mob_host.minimap_overlay.visible, "Visible lobby_panel prevents minimap overlay from opening")
	mob_host._toggle_scoreboard_overlay(true)
	_check(not mob_host.scoreboard_overlay.visible, "Visible lobby_panel prevents scoreboard overlay from opening")
	mob_host.lobby_panel.visible = false
	mob_host._sync_stick_input_lock()
	_check(not bool(mob_host.local_drive.get("input_locked")) and not bool(mob_host.local_aim.get("input_locked")), "Closing lobby_panel unlocks touch sticks")
	# End panel / leave confirm / leaderboard also lock sticks
	mob_host.end_panel.visible = true
	mob_host._sync_stick_input_lock()
	_check(bool(mob_host.local_drive.get("input_locked")) and bool(mob_host.local_aim.get("input_locked")), "Visible end_panel locks both touch sticks")
	mob_host.end_panel.visible = false
	mob_host.leave_confirm_panel.visible = true
	mob_host._sync_stick_input_lock()
	_check(bool(mob_host.local_drive.get("input_locked")), "Visible leave_confirm_panel locks touch sticks")
	mob_host.leave_confirm_panel.visible = false
	mob_host._sync_stick_input_lock()
	# Enlarged Mobile Forge Drawer, Prep Banner & Spectator Bar checks
	_check(is_instance_valid(mob_host.prep_banner) and is_instance_valid(mob_host.forge_prep_ready_btn), "Mobile UI builds prep_banner and forge_prep_ready_btn")
	_check((mob_host.forge_drawer.offset_right - mob_host.forge_drawer.offset_left) >= 520.0, "Mobile Forge drawer is enlarged for touch ergonomics")
	_check(mob_host.respawn_class_btns.is_empty(), "Legacy respawn_class_btns array is empty after respawn_class_bar removal")
	_check(mob_host.spectate_bar.offset_bottom <= mob_host.minimap.offset_top, "Spectator bar sits cleanly above minimap with zero overlap")
	# Cold-start Reconnect Prompt (asks RECONNECT / NO instead of hijacking Main Menu)
	_check(is_instance_valid(mob_host.reconnect_prompt_overlay) and is_instance_valid(mob_host.reconnect_prompt_label), "Cold-start Reconnect Prompt overlay is built")
	mob_host.reconnect_prompt_room_code = "4829"
	mob_host.reconnect_prompt_overlay.visible = true
	_check(mob_host._is_blocking_ui_open(), "Visible reconnect_prompt_overlay blocks touch sticks")
	mob_host._dismiss_reconnect_prompt()
	_check(not mob_host.reconnect_prompt_overlay.visible and mob_host.reconnect_prompt_room_code.is_empty() and not mob_host.reconnecting, "Dismissing reconnect prompt hides modal and does not reconnect")
	mob_host.reconnect_prompt_room_code = "4829"
	mob_host.reconnect_prompt_overlay.visible = true
	mob_host._accept_reconnect_prompt()
	_check(not mob_host.reconnect_prompt_overlay.visible and mob_host.reconnecting and mob_host.reconnect_room_code == "4829", "Accepting reconnect prompt starts reconnect to saved room")
	mob_host._cancel_auto_reconnect()
	# Clean sticks (no MOVE / AIM + FIRE labels), circular icon-only Scope button, and Separate Fire Button option
	var has_stick_hint_lbl: bool = false
	for hc in mob_host.hud_safe.get_children():
		if hc is Label and ((hc as Label).text == "MOVE" or (hc as Label).text == "AIM + FIRE"):
			has_stick_hint_lbl = true
	_check(not has_stick_hint_lbl, "Stick hint labels (MOVE / AIM + FIRE) are removed from hud_safe")
	var scope_btn_w: float = mob_host.scope_button.offset_right - mob_host.scope_button.offset_left
	var scope_btn_h: float = mob_host.scope_button.offset_bottom - mob_host.scope_button.offset_top
	_check(mob_host.scope_button.text == "" and absf(scope_btn_w - scope_btn_h) <= 1.0 and is_instance_valid(mob_host.scope_button.get_meta("icon_overlay", null)), "Scope button is circular (w==h) and uses procedural icon without text")
	_check(not mob_host.separate_fire_button and is_instance_valid(mob_host.fire_button) and not mob_host.fire_button.visible, "separate_fire_button defaults to false and hides fire_button")
	mob_host._toggle_fire_control_mode()
	_check(mob_host.separate_fire_button and mob_host.fire_button.visible and mob_host.fire_control_mode_btn.text == "FIRE: SEPARATE BUTTON", "Enabling separate_fire_button shows circular bullet fire_button on touch UI")
	mob_host.connected = true
	mob_host.input_focused = true
	mob_host.hud.visible = true
	mob_host.local_aim.set("touch_index", 2)
	_check(not mob_host._wants_fire(), "When separate_fire_button is ON, touching right aim stick alone does NOT fire")
	mob_host.fire_button.set("touch_index", 3)
	_check(mob_host._wants_fire(), "When separate_fire_button is ON, holding fire_button fires")
	mob_host.fire_button.call("reset")
	mob_host._set_scope(true)
	_check(not mob_host.fire_button.visible, "In Scope FIRE ONLY mode, duplicate fire_button is hidden")
	mob_host._set_scope(false)
	mob_host._toggle_fire_control_mode()
	_check(not mob_host.separate_fire_button and not mob_host.fire_button.visible and mob_host._wants_fire(), "Disabling separate_fire_button hides fire_button and restores Aim+Fire on right stick")
	mob_host.local_aim.call("reset")
	mob_host.connected = false
	mob_host.queue_free()
	await process_frame
	OS.set_environment("LBTANKS_MOBILE_UI", "")

	# 11. Gameflow overhaul: Prep Phase, Win Rules, Target Scaling, Tied-Leader Sudden Death, Team Plato Bases, CTF rename
	var gf_host := MAIN_SCENE.instantiate()
	gf_host.is_dedicated = true
	root.add_child(gf_host)
	await process_frame
	_check(gf_host.ModeSystem.mode_label("ctf") == "CAPTURE THE FLAG", "CTF mode renamed to CAPTURE THE FLAG")
	_check(gf_host.ModeSystem.prep_duration_for("forge") == 12.0 and gf_host.ModeSystem.prep_duration_for("tdm") == 3.0, "Prep durations: 12s for Forge, 3s for standard modes")
	_check(gf_host.ModeSystem.score_target_for("ffa", "short", 0) == 5.0 and gf_host.ModeSystem.score_target_for("ffa", "normal", 0) == 8.0 and gf_host.ModeSystem.score_target_for("ffa", "long", 0) == 12.0, "FFA target scales with match_length (5/8/12)")
	_check(gf_host.ModeSystem.score_target_for("tdm", "short", 2) == 8.0 and gf_host.ModeSystem.score_target_for("tdm", "normal", 2) == 12.0 and gf_host.ModeSystem.score_target_for("tdm", "long", 2) == 18.0, "TDM target scales with match_length (8/12/18)")
	_check(gf_host.ModeSystem.score_win_enabled("both") and gf_host.ModeSystem.time_limit_enabled("both"), "Win rule 'both' enables both time and score")
	_check(gf_host.ModeSystem.score_win_enabled("score") and not gf_host.ModeSystem.time_limit_enabled("score"), "Win rule 'score' disables time limit")
	_check(not gf_host.ModeSystem.score_win_enabled("time") and gf_host.ModeSystem.time_limit_enabled("time"), "Win rule 'time' disables score cap")
	# Tied-leader Sudden Death: only tied leaders stay alive at 1 HP; trailing players are eliminated
	gf_host.game_mode = "ffa"
	gf_host.sudden_death_enabled = true
	gf_host.sudden_death_active = false
	gf_host.players = {
		1: {"hp": 100, "kills": 4, "deaths": 1, "es": 20.0, "respawn": 0.0, "team": 0, "class_idx": 0, "p": Vector2.ZERO, "name": "LeaderA"},
		2: {"hp": 100, "kills": 4, "deaths": 1, "es": 20.0, "respawn": 0.0, "team": 0, "class_idx": 0, "p": Vector2(10, 0), "name": "LeaderB"},
		3: {"hp": 100, "kills": 1, "deaths": 3, "es": 20.0, "respawn": 0.0, "team": 0, "class_idx": 0, "p": Vector2(-10, 0), "name": "TrailingC"},
	}
	var sd_ok: bool = gf_host.ModeSystem.try_trigger_sudden_death(gf_host)
	_check(sd_ok and gf_host.sudden_death_active, "Tied top scorers trigger Sudden Death")
	_check(int(gf_host.players[1]["hp"]) == 1 and int(gf_host.players[2]["hp"]) == 1 and int(gf_host.players[3]["hp"]) == 0, "Sudden Death keeps only tied leaders at 1 HP and eliminates trailing players")
	_check(gf_host.sd_contenders.size() == 2 and gf_host.sd_contenders.has(1) and gf_host.sd_contenders.has(2), "sd_contenders tracks exact tied leaders")
	# Team sector plateau base spawning (TDM / CTF)
	gf_host.game_mode = "ctf"
	gf_host.team_count = 2
	var tcol_arr: Array[int] = [1, 2, 0, 3]
	gf_host.team_colors = tcol_arr
	var bases_map: Dictionary = gf_host.ModeSystem.get_ctf_bases(gf_host.map_data, gf_host.team_colors)
	var blue_base: Vector2 = gf_host.ModeSystem.get_team_base_pos(gf_host.map_data, 1, gf_host.team_colors, "upper")
	var red_base: Vector2 = gf_host.ModeSystem.get_team_base_pos(gf_host.map_data, 2, gf_host.team_colors, "upper")
	_check(Vector2(bases_map[1]).distance_to(blue_base) < 0.5 and Vector2(bases_map[2]).distance_to(red_base) < 0.5, "CTF Flag bases align with selected team sector plateaus")

	# 12. Evolution lock + HP% preservation, per-mode death cooldowns, and spawn-swap lock
	_check(not gf_host.ModeSystem.can_choose_class("evolution", "all"), "Evolution mode disallows manual tank class selection")
	_check(not gf_host.ModeSystem.can_choose_class("forge", "all"), "Tank Forge mode disallows manual tank class selection")
	_check(not gf_host.ModeSystem.can_choose_class("ffa", "sniper"), "Non-all class_rule disallows manual tank class selection")
	_check(gf_host.ModeSystem.can_choose_class("ffa", "all") and gf_host.ModeSystem.can_choose_class("tdm", "all"), "Standard modes with class_rule=all allow tank class selection")
	_check(gf_host.ModeSystem.respawn_seconds_for("instagib") == 3.0 and gf_host.ModeSystem.respawn_seconds_for("ffa") == 4.0 and gf_host.ModeSystem.respawn_seconds_for("tdm") == 5.0 and gf_host.ModeSystem.respawn_seconds_for("capture") == 6.0 and gf_host.ModeSystem.respawn_seconds_for("ctf") == 6.0 and gf_host.ModeSystem.respawn_seconds_for("lts") >= 900.0, "Per-mode death cooldowns match expected balance (3s/4s/5s/6s/round)")
	# Evolution server RPC rejection + HP ratio preservation on kill promotion
	gf_host.game_mode = "evolution"
	gf_host.class_rule = "all"
	gf_host.active_match = true
	gf_host.in_lobby = false
	gf_host.sudden_death_active = false
	var evo_p1: Dictionary = gf_host._initial_player(0, 1)  # Scout (75 max HP)
	evo_p1["hp"] = 60  # 80% HP
	evo_p1["max_hp"] = gf_host.TankClasses.max_hp(1)
	var evo_p2: Dictionary = gf_host._initial_player(1, 0)
	gf_host.players = {1: evo_p1, 2: evo_p2}
	var evo_swap_res: bool = gf_host._apply_player_class_request(1, 4)
	_check(not evo_swap_res and int(gf_host.players[1]["class_idx"]) == 1, "Evolution server rejects manual set_player_class request")
	gf_host.ModeSystem.on_kill(gf_host, 1, 2)
	var heavy_max: int = gf_host.TankClasses.max_hp(2)  # Heavy (165)
	var expected_hp: int = clampi(int(round(float(heavy_max) * (60.0 / float(gf_host.TankClasses.max_hp(1))))), 1, heavy_max)
	_check(int(gf_host.players[1]["class_idx"]) == 2 and int(gf_host.players[1]["max_hp"]) == heavy_max and int(gf_host.players[1]["hp"]) == expected_hp, "Evolution kill promotion preserves HP percentage accurately across classes")
	# Spawn-swap: allowed while dead & at spawn, locked after moving away
	gf_host.game_mode = "tdm"
	var sp_p1: Dictionary = gf_host._initial_player(0, 0)
	sp_p1["p"] = Vector2(0.0, 0.0)
	sp_p1["spawn_p"] = Vector2(0.0, 0.0)
	sp_p1["spawn_swap_ok"] = true
	var sp_p2: Dictionary = gf_host._initial_player(1, 0)
	gf_host.players = {1: sp_p1, 2: sp_p2}
	var swap_at_spawn: bool = gf_host._apply_player_class_request(1, 2)
	_check(not swap_at_spawn and int(gf_host.players[1]["class_idx"]) == 0 and int(gf_host.players[1]["pending_class_idx"]) == 2, "Alive player in active multi-player match queues class swap for next respawn even at spawn")
	gf_host.players[1]["spawn_swap_ok"] = false
	var swap_after_move: bool = gf_host._apply_player_class_request(1, 3)
	_check(not swap_after_move and int(gf_host.players[1]["class_idx"]) == 0 and int(gf_host.players[1]["pending_class_idx"]) == 3, "Moving away from spawn keeps class swap queued for next respawn")
	var av_room_a = gf_host.RoomState.new("1111", false, 1, "ffa", 0, 300.0, "normal")
	av_room_a.players = {1: {}}
	var av_room_b = gf_host.RoomState.new("2222", false, 2, "ffa", 0, 300.0, "normal")
	gf_host.rooms = {"1111": av_room_a, "2222": av_room_b}
	var picked_avoid = gf_host.RoomManager.find_quick_play_room(gf_host, "ffa", "1111")
	_check(picked_avoid != null and picked_avoid.code == "2222", "Quick Play skips explicitly left avoid_code room")
	gf_host.rooms.clear()
	gf_host.players[1]["hp"] = 0
	var swap_while_dead: bool = gf_host._apply_player_class_request(1, 4)
	_check(swap_while_dead and int(gf_host.players[1]["class_idx"]) == 4 and int(gf_host.players[1]["pending_class_idx"]) == 4, "Dead player during death cooldown can immediately choose next tank class")
	# 13. Independent Time Limit & Score Target + delta carry-over checks
	_check(not gf_host.ModeSystem.is_time_limit_active("off", "both") and gf_host.ModeSystem.is_time_limit_active("extended", "both"), "Time Limit supports independent OFF and 12m (extended)")
	_check(not gf_host.ModeSystem.is_score_target_active(0, "both") and gf_host.ModeSystem.is_score_target_active(15, "both"), "Score Target supports independent OFF (0) and custom value (15)")
	_check(gf_host.ModeSystem.effective_score_target("ffa", "off", 0, 25) == 25.0 and gf_host.ModeSystem.effective_score_target("ffa", "normal", 0, 0) == 0.0, "effective_score_target honors custom target independently of time limit")
	var pv_facts: Dictionary = gf_host.ModeSystem.mode_preview_facts("forge")
	_check(str(pv_facts.get("title", "")) == "TANK FORGE" and not str(pv_facts.get("desc", "")).is_empty() and not str(pv_facts.get("win", "")).is_empty(), "mode_preview_facts returns structured preview metadata for Mode Picker")
	# 14. Per-class active abilities (only Scout has dash impulse; special tanks do not dash)
	_check(gf_host.TankClasses.has_dash_impulse(gf_host.TankClasses.CLASS_SCOUT) and not gf_host.TankClasses.has_dash_impulse(gf_host.TankClasses.CLASS_HEAVY) and not gf_host.TankClasses.has_dash_impulse(gf_host.TankClasses.CLASS_ENGINEER) and not gf_host.TankClasses.has_dash_impulse(gf_host.TankClasses.CLASS_BRAWLER) and not gf_host.TankClasses.has_dash_impulse(gf_host.TankClasses.CLASS_SNIPER), "Only Scout has dash impulse; special ability tanks do not dash")
	# Heavy Iron Shield absorbs up to 45 damage before HP drops
	gf_host.game_mode = "ffa"
	var hvy_p: Dictionary = gf_host._initial_player(0, gf_host.TankClasses.CLASS_HEAVY)
	hvy_p["shield"] = 0.0
	hvy_p["fx"] = "iron_shield"
	hvy_p["fx_t"] = 3.5
	hvy_p["iron_shield_hp"] = 45
	var atk_p: Dictionary = gf_host._initial_player(1, gf_host.TankClasses.CLASS_MEDIUM)
	atk_p["shield"] = 0.0
	gf_host.players = {1: hvy_p, 2: atk_p}
	gf_host.CombatSim.damage_tank(gf_host, 1, 2, Vector2.ZERO, 30, 0)
	_check(int(gf_host.players[1]["hp"]) == gf_host.TankClasses.max_hp(gf_host.TankClasses.CLASS_HEAVY) and int(gf_host.players[1]["iron_shield_hp"]) == 15, "Heavy Iron Shield absorbs incoming damage before HP drops")
	# Sniper Cloak breaks immediately on firing
	var snp_p: Dictionary = gf_host._initial_player(0, gf_host.TankClasses.CLASS_SNIPER)
	snp_p["fx"] = "cloak"
	snp_p["fx_t"] = 3.5
	gf_host.players[1] = snp_p
	gf_host.shells.clear()
	gf_host.CombatSim.fire_shell(gf_host, 1)
	_check(str(gf_host.players[1]["fx"]) == "" and float(gf_host.players[1]["fx_t"]) == 0.0, "Sniper Cloak breaks immediately when firing")
	# Brawler Shockwave damages nearby enemy and clears incoming enemy shells
	var brw_p: Dictionary = gf_host._initial_player(0, gf_host.TankClasses.CLASS_BRAWLER)
	brw_p["p"] = Vector2(0.0, 0.0)
	atk_p["p"] = Vector2(3.0, 0.0)
	atk_p["hp"] = 100
	atk_p["shield"] = 0.0
	gf_host.players = {1: brw_p, 2: atk_p}
	gf_host.shells.clear()
	gf_host.shells.append({"id": 999, "p": Vector2(2.0, 0.0), "owner": 2, "life": 1.0})
	gf_host._trigger_brawler_shockwave(1, Vector2(0.0, 0.0))
	_check(int(gf_host.players[2]["hp"]) == 74 and gf_host.shells.is_empty(), "Brawler Shockwave deals 26 AoE DMG and clears nearby hostile shells")

	# 17) Sprint 02 Package 3: Pro Combat Audio, Rear-Hit Warning, Staggered Barrel Chain & 3s Fire Zones
	var sfx_bank: Dictionary = gf_host.SoundSynth.build_all()
	_check(sfx_bank.has("hit_shield") and sfx_bank.has("hit_crit") and sfx_bank.has("rear_warn") and sfx_bank.has("kill_confirm"), "SoundSynth exposes hit_shield, hit_crit, rear_warn, and kill_confirm")
	# Staggered chain-reaction barrels + 3s fire zone DoT
	gf_host.finished_match = false
	gf_host.players.clear()
	gf_host.fire_zones.clear()
	gf_host.barrels.clear()
	gf_host.barrels.append({"id": 1, "pos": Vector2(0.0, 0.0), "active": true, "respawn": 0.0, "fuse": 0.0, "fuse_owner": 0, "fuse_depth": 0})
	gf_host.barrels.append({"id": 2, "pos": Vector2(3.5, 0.0), "active": true, "respawn": 0.0, "fuse": 0.0, "fuse_owner": 0, "fuse_depth": 0})
	gf_host.BarrelSystem.detonate(gf_host, gf_host.barrels[0], 1, 0)
	_check(not bool(gf_host.barrels[0]["active"]) and bool(gf_host.barrels[1]["active"]) and float(gf_host.barrels[1]["fuse"]) > 0.0, "Detonating a barrel queues nearby barrel with staggered fuse")
	_check(gf_host.fire_zones.size() == 1 and is_equal_approx(float(gf_host.fire_zones[0]["ttl"]), gf_host.BarrelSystem.FIRE_DURATION), "Detonating a barrel spawns a 3s fire zone")
	gf_host.BarrelSystem.update_barrels(gf_host, 0.20)
	_check(not bool(gf_host.barrels[1]["active"]) and gf_host.fire_zones.size() == 2, "Queued barrel chain-detonates after 0.18s fuse and spawns second fire zone")
	var burn_p: Dictionary = gf_host._initial_player(0, gf_host.TankClasses.CLASS_MEDIUM)
	burn_p["p"] = Vector2(0.4, 0.0)
	burn_p["hp"] = 100
	burn_p["shield"] = 0.0
	gf_host.players[3] = burn_p
	gf_host.BarrelSystem.update_barrels(gf_host, 0.55)
	_check(int(gf_host.players[3]["hp"]) == 100 - gf_host.BarrelSystem.FIRE_TICK_DAMAGE, "Fire zone ticks DoT damage on tanks standing inside")
	gf_host.BarrelSystem.update_barrels(gf_host, 3.2)
	_check(gf_host.fire_zones.is_empty(), "Fire zones expire after 3 seconds")
	# Rear-hit detection relative to turret facing (yaw=0 faces -Y in 2D)
	gf_host.connected = false
	gf_host.hit_indicators.clear()
	gf_host.rear_hit_pulse = 0.0
	gf_host.targets[0] = [Vector2(0.0, 0.0), 0.0, 0.0, 100]
	gf_host._add_hit_indicator(Vector2(0.0, 12.0))
	_check(gf_host.rear_hit_pulse > 0.5 and bool(gf_host.hit_indicators[0].get("rear", false)), "Hit from behind turret triggers rear-hit warning pulse")
	gf_host.hit_indicators.clear()
	gf_host.rear_hit_pulse = 0.0
	gf_host._add_hit_indicator(Vector2(0.0, -12.0))
	_check(gf_host.rear_hit_pulse == 0.0 and not bool(gf_host.hit_indicators[0].get("rear", false)), "Frontal hit does not trigger rear-hit warning pulse")

	# 18) Sprint 02 Package 4: Death Recap, Local Player Profile/Stats & Team Tactical Ping
	gf_host.is_dedicated = false
	gf_host.killed_by_event(2, "Marko", gf_host.TankClasses.CLASS_SNIPER, 48, 22)
	_check(gf_host.killer_cam_name == "Marko" and gf_host.killer_cam_class == gf_host.TankClasses.CLASS_SNIPER and gf_host.killer_cam_dmg == 48 and gf_host.killer_cam_hp == 22, "Death Recap stores killer name, class, killing damage, and killer remaining HP")
	# Local Profile persistence (isolated test file)
	var tmp_prof_path: String = "user://test_profile_stats_p4.cfg"
	gf_host.ProfileStore.reset_profile(gf_host, tmp_prof_path)
	gf_host.ProfileStore.record_combat_deltas(gf_host, 3, 1, 140, gf_host.TankClasses.CLASS_SNIPER, 3, tmp_prof_path)
	gf_host.ProfileStore.record_combat_deltas(gf_host, 1, 1, 60, gf_host.TankClasses.CLASS_HEAVY, 1, tmp_prof_path)
	gf_host.ProfileStore.record_match_result(gf_host, true, tmp_prof_path)
	gf_host.profile_stats = {}
	var loaded_prof: Dictionary = gf_host.ProfileStore.load_profile(gf_host, tmp_prof_path)
	_check(int(loaded_prof.get("total_kills", 0)) == 4 and int(loaded_prof.get("total_deaths", 0)) == 2 and int(loaded_prof.get("matches_won", 0)) == 1 and int(loaded_prof.get("best_streak", 0)) == 3, "ProfileStore persists kills, deaths, wins, and best streak")
	_check(is_equal_approx(gf_host.ProfileStore.kd_ratio(loaded_prof), 2.0) and gf_host.ProfileStore.win_rate_pct(loaded_prof) == 100 and gf_host.ProfileStore.favorite_class_name(loaded_prof) == "SNIPER", "ProfileStore computes K/D ratio, win rate, and favorite tank class")
	_check("K/D 2.0" in gf_host.ProfileStore.badge_text(loaded_prof) and "SNIPER" in gf_host.ProfileStore.badge_text(loaded_prof), "ProfileStore formats compact Main Menu badge summary")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(tmp_prof_path))
	# Team Tactical Ping
	_check(sfx_bank.has("team_ping"), "SoundSynth exposes team_ping radio SFX")
	gf_host.connected = true
	gf_host.current_result = {"mode": "tdm", "tc": 2, "lobby": false, "finished": false, "tcol": [1, 2, 0, 3]}
	_check(gf_host._is_team_ping_available(), "Team tactical ping is available in active TDM match")
	gf_host.current_result["mode"] = "ffa"
	gf_host.current_result["tc"] = 0
	_check(not gf_host._is_team_ping_available(), "Team tactical ping is disabled in solo FFA match")
	gf_host.minimap_pings.clear()
	gf_host.team_ping_event(2, "Marko", Vector2(12.0, -8.0))
	_check(gf_host.minimap_pings.size() == 1 and bool(gf_host.minimap_pings[0].get("team_ping", false)) and is_equal_approx(float(gf_host.minimap_pings[0].get("ttl", 0.0)), gf_host.TEAM_PING_DURATION), "team_ping_event adds a 5s tactical ping to minimap_pings")

	# 19) Sprint 02 Package 5: 1-Tap Lobby Presets & Mobile Performance Settings (FPS / Graphics)
	_check(gf_host.ModeSystem.LOBBY_PRESET_ORDER.size() == 3 and gf_host.ModeSystem.LOBBY_PRESETS.has("classic") and gf_host.ModeSystem.LOBBY_PRESETS.has("turbo") and gf_host.ModeSystem.LOBBY_PRESETS.has("hardcore"), "ModeSystem defines CLASSIC, TURBO CHAOS, and HARDCORE lobby presets")
	var turbo_cfg: Dictionary = gf_host._apply_lobby_preset_to_bound_room("turbo")
	_check(not turbo_cfg.is_empty() and gf_host.match_length == "3m" and gf_host.powerup_freq == "high" and gf_host.repair_pads_enabled and gf_host.arena_layout == 2 and gf_host.minimap_enabled and not gf_host.friendly_fire, "TURBO CHAOS preset applies 3m, high powerups, repair pads ON, CQB layout")
	_check(gf_host.ModeSystem.detect_lobby_preset({"ml": gf_host.match_length, "pfreq": gf_host.powerup_freq, "mmap": gf_host.minimap_enabled, "ff": gf_host.friendly_fire, "rpad": gf_host.repair_pads_enabled, "lay": gf_host.arena_layout, "sd": gf_host.sudden_death_enabled}) == "turbo", "detect_lobby_preset recognizes TURBO CHAOS state")
	var hc_cfg: Dictionary = gf_host._apply_lobby_preset_to_bound_room("hardcore")
	_check(not hc_cfg.is_empty() and gf_host.powerup_freq == "off" and not gf_host.minimap_enabled and gf_host.friendly_fire and not gf_host.repair_pads_enabled and gf_host.arena_layout == 0, "HARDCORE preset applies no minimap, friendly fire ON, powerups OFF")
	_check(gf_host.ModeSystem.detect_lobby_preset({"ml": gf_host.match_length, "pfreq": gf_host.powerup_freq, "mmap": gf_host.minimap_enabled, "ff": gf_host.friendly_fire, "rpad": gf_host.repair_pads_enabled, "lay": gf_host.arena_layout, "sd": gf_host.sudden_death_enabled}) == "hardcore", "detect_lobby_preset recognizes HARDCORE state")
	var cl_cfg: Dictionary = gf_host._apply_lobby_preset_to_bound_room("classic")
	_check(not cl_cfg.is_empty() and gf_host.match_length == "normal" and gf_host.powerup_freq == "normal" and gf_host.minimap_enabled and not gf_host.friendly_fire and not gf_host.repair_pads_enabled and gf_host.arena_layout == 0, "CLASSIC preset restores 5m standard rules")
	_check(gf_host.ModeSystem.detect_lobby_preset({"ml": "long", "pfreq": "normal", "mmap": true, "ff": false, "rpad": false, "lay": 0, "sd": true}) == "", "detect_lobby_preset returns empty string for custom rule combinations")
	# Graphics quality & FPS limit
	var gfx_root := Node3D.new()
	var gfx_sun := DirectionalLight3D.new()
	gfx_sun.shadow_enabled = true
	var gfx_env := Environment.new()
	gfx_env.fog_enabled = true
	gfx_root.set_meta("lighting_rig", {"sun": gfx_sun, "sky_mat": ProceduralSkyMaterial.new(), "env": gfx_env})
	gf_host.ArenaVisuals.apply_graphics_quality(gfx_root, true)
	_check(not gfx_sun.shadow_enabled and not gfx_env.fog_enabled and bool(gfx_root.get_meta("graphics_low", false)), "Graphics LOW disables directional shadows and world fog")
	gf_host.ArenaVisuals.apply_time_of_day(gfx_root, [], 2, 0)
	_check(not gfx_sun.shadow_enabled and not gfx_env.fog_enabled, "apply_time_of_day preserves Graphics LOW shadow/fog state")
	gf_host.ArenaVisuals.apply_graphics_quality(gfx_root, false)
	_check(gfx_sun.shadow_enabled and gfx_env.fog_enabled and not bool(gfx_root.get_meta("graphics_low", true)), "Graphics HIGH restores directional shadows and world fog")
	gfx_sun.free()
	gfx_root.free()
	gf_host.fps_limit = 60
	gf_host._toggle_fps_limit()
	var fps_toggled_30: bool = (gf_host.fps_limit == 30)
	gf_host._toggle_fps_limit()
	_check(fps_toggled_30 and gf_host.fps_limit == 60, "_toggle_fps_limit alternates cleanly between 60 and 30 FPS")
	gf_host.graphics_low = false
	gf_host._toggle_graphics_quality()
	var gfx_toggled_low: bool = gf_host.graphics_low
	gf_host._toggle_graphics_quality()
	_check(gfx_toggled_low and not gf_host.graphics_low, "_toggle_graphics_quality alternates cleanly between HIGH and LOW")

	# 20) 90s Session Reconnect & Grace Seat Persistence
	_check(is_equal_approx(gf_host.RECONNECT_GRACE_SECONDS, 90.0), "Reconnect grace window is 90 seconds")
	gf_host.is_dedicated = true
	gf_host.rooms.clear()
	gf_host.peer_room.clear()
	gf_host.peer_session_tokens.clear()
	var rc_room = gf_host._create_room_internal(101, true, "forge", 0, "normal", false)
	var rc_tok: String = "tok_mobile_90s_test"
	gf_host.peer_session_tokens[101] = rc_tok
	_check(gf_host._admit_peer_to_room(101, rc_room, "Marko", 2, gf_host.TankClasses.CLASS_MEDIUM), "Admit player with session token into Forge room")
	gf_host._bind_room(rc_room)
	gf_host.players[101]["kills"] = 7
	gf_host.players[101]["deaths"] = 2
	gf_host.players[101]["dmg_dealt"] = 420
	gf_host.players[101]["team"] = 2
	gf_host.players[101]["up"] = 3
	gf_host.players[101]["ulv"] = [2, 1, 0, 1, 0, 0]
	gf_host._unbind_room(rc_room)
	# Unintentional disconnect -> seat held for 90s, room stays open
	gf_host._remove_peer_from_room(101, true)
	_check(gf_host.rooms.has(rc_room.code) and rc_room.disconnected_seats.has(rc_tok) and is_equal_approx(float(rc_room.disconnected_seats[rc_tok]["ttl"]), 90.0), "Unintentional disconnect reserves 90s grace seat and keeps room alive")
	# Reconnect under new peer ID -> restores kills, deaths, damage, team, Forge upgrades, and host
	_check(gf_host._restore_disconnected_seat(205, rc_room, rc_tok), "Player reconnects under new peer ID using session token")
	gf_host._bind_room(rc_room)
	var restored_p: Dictionary = gf_host.players.get(205, {})
	_check(int(restored_p.get("kills", 0)) == 7 and int(restored_p.get("deaths", 0)) == 2 and int(restored_p.get("dmg_dealt", 0)) == 420 and int(restored_p.get("team", 0)) == 2 and gf_host.active_room_host_id == 205, "Reconnect restores kills, deaths, damage, team, and host status")
	_check(int(restored_p.get("up", 0)) == 3 and Array(restored_p.get("ulv", [])) == [2, 1, 0, 1, 0, 0] and float(restored_p.get("shield", 0.0)) > 0.0, "Reconnect restores Tank Forge upgrades/points and grants spawn protection")
	gf_host._unbind_room(rc_room)
	# Disconnect again and let 90s grace expire -> closes empty room
	gf_host._remove_peer_from_room(205, true)
	gf_host._bind_room(rc_room)
	var expired_closed: bool = gf_host._expire_disconnected_seats(rc_room, 91.0)
	_check(expired_closed and not gf_host.rooms.has(rc_room.code), "Expiring 90s grace seat closes empty room cleanly")
	# Intentional leave -> immediate close with no grace seat
	var rc_room2 = gf_host._create_room_internal(301, true, "ffa", 0, "normal", false)
	gf_host.peer_session_tokens[301] = "tok_leave_now"
	gf_host._admit_peer_to_room(301, rc_room2, "Nikola", 1, gf_host.TankClasses.CLASS_SCOUT)
	gf_host._remove_peer_from_room(301, false)
	_check(not gf_host.rooms.has(rc_room2.code), "Intentional leave closes room immediately without grace window")
	# Client session file save / load / clear
	gf_host.is_dedicated = false
	var tmp_sess_path: String = "user://test_last_session.cfg"
	gf_host.session_token = "abcd1234ef567890"
	gf_host._save_active_session("4821", tmp_sess_path)
	var loaded_sess: Dictionary = gf_host._load_recent_session(tmp_sess_path)
	_check(str(loaded_sess.get("room_code", "")) == "4821" and str(loaded_sess.get("token", "")) == "abcd1234ef567890", "Client persists and loads active room session for cold-start reconnect")
	gf_host._clear_active_session(tmp_sess_path)
	_check(gf_host._load_recent_session(tmp_sess_path).is_empty(), "Clearing active session removes saved reconnect file")

	# 21) Sprint 05 P3: Match Lobby Presets (mlen + green highlight), Bot Kick, Color Team Selection & Active-Match Close
	_check(gf_host.ModeSystem.detect_lobby_preset({"mode": "ffa", "mlen": "3m", "pfreq": "high", "mmap": true, "ff": false, "rpad": true, "lay": 2, "sd": true}) == "turbo", "detect_lobby_preset reads snapshot 'mlen' key and detects TURBO CHAOS")
	_check(gf_host.ModeSystem.detect_lobby_preset({"mode": "ffa", "mlen": "5m", "pfreq": "normal", "mmap": true, "ff": false, "rpad": false, "lay": 0, "sd": true}) == "classic", "detect_lobby_preset normalizes '5m' to 'normal' for CLASSIC")
	_check(gf_host.ModeSystem.detect_lobby_preset({"mode": "ffa", "mlen": "normal", "pfreq": "off", "mmap": false, "ff": false, "rpad": false, "lay": 0, "sd": true}) == "hardcore", "detect_lobby_preset ignores FF in solo FFA mode for HARDCORE")
	_check(gf_host.ModeSystem.detect_lobby_preset({"mode": "tdm", "tc": 2, "mlen": "normal", "pfreq": "off", "mmap": false, "ff": false, "rpad": false, "lay": 0, "sd": true}) == "", "detect_lobby_preset enforces FF=true for HARDCORE in team modes")
	# Server-side Bot Kick & Direct Team Assignment in bound room
	gf_host.is_dedicated = true
	gf_host.rooms.clear()
	gf_host.peer_room.clear()
	var p3_room = gf_host._create_room_internal(501, true, "tdm", 2, "normal", true)
	gf_host._admit_peer_to_room(501, p3_room, "HostA", 0, 0)
	gf_host._admit_peer_to_room(502, p3_room, "GuestB", 1, 1)
	gf_host._bind_room(p3_room)
	gf_host.team_count = 4
	gf_host.ModeSystem.rebalance_teams(gf_host)
	var bot_ids_before: Array[int] = []
	for pid_k in gf_host.players.keys():
		if int(pid_k) < 0:
			bot_ids_before.append(int(pid_k))
	bot_ids_before.sort()
	_check(bot_ids_before.size() == 2, "P3 room starts with 2 bots for kick & team checks")
	var first_bot: int = bot_ids_before[0]
	var second_bot: int = bot_ids_before[1]
	# Non-host cannot kick a bot; Host can kick a bot and bot_target_count decrements
	var non_host_kick: Dictionary = gf_host.RoomLobbyController.kick_bot_in_bound_room(gf_host, 502, first_bot)
	_check(not bool(non_host_kick.get("ok", false)) and gf_host.players.has(first_bot), "Non-host cannot kick a bot")
	var host_kick: Dictionary = gf_host.RoomLobbyController.kick_bot_in_bound_room(gf_host, 501, first_bot)
	_check(bool(host_kick.get("ok", false)) and not gf_host.players.has(first_bot) and not gf_host.bot_brains.has(first_bot) and gf_host.bot_target_count == 1 and gf_host.players.has(second_bot), "Host can kick a specific bot and decrements bot_target_count")
	# Direct team selection by color/team_id (guest for self, host for anyone including bots, clamped to mode team count)
	_check(gf_host.RoomLobbyController.set_player_team_in_bound_room(gf_host, 502, 502, 3) and int(gf_host.players[502]["team"]) == 3, "Non-host player can directly pick their own team (T3)")
	_check(not gf_host.RoomLobbyController.set_player_team_in_bound_room(gf_host, 502, 501, 4), "Non-host player cannot reassign another player's team")
	_check(gf_host.RoomLobbyController.set_player_team_in_bound_room(gf_host, 501, second_bot, 4) and int(gf_host.players[second_bot]["team"]) == 4, "Host can directly assign a bot to Team 4")
	gf_host.game_mode = "ctf"
	gf_host.RoomLobbyController.set_player_team_in_bound_room(gf_host, 501, 502, 4)
	_check(int(gf_host.players[502]["team"]) == 2, "CTF clamps direct team selection to 2 teams")
	gf_host._unbind_room(p3_room)
	# Client-side active-match Lobby overlay & CLOSE (✕) button visibility + green preset highlight
	gf_host.is_dedicated = false
	gf_host.connected = true
	var my_uid_p3: int = gf_host.multiplayer.get_unique_id()
	gf_host.current_room_host_id = my_uid_p3
	gf_host.current_result = {
		"p": {
			my_uid_p3: [Vector2.ZERO, 0.0, 0.0, 100, 0, 0, 0, 0.0, 0.0, 1, 0.0, 0.0, "", 0.0, "HostA", false, 0, 0, 0, 12, 0, 0.0, 1, false, 0, -1, 0, 0],
			-1: [Vector2(5, 0), 0.0, 0.0, 100, 0, 0, 1, 0.0, 0.0, 1, 0.0, 0.0, "", 0.0, "BOT Alpha", false, 0, 0, 0, 0, 1, 0.0, 2, true, 1, -1, 0, 0]
		},
		"lobby": true, "active": false, "finished": false, "mode": "tdm", "tc": 4, "tcol": [1, 2, 0, 3],
		"mlen": "3m", "pfreq": "high", "mmap": true, "ff": false, "rpad": true, "lay": 2, "sd": true,
		"bots": 1, "bdiff": 2, "humans": 1, "lvotes": 0, "wrule": "both", "stgt": -1, "crule": "all", "tod": 0
	}
	gf_host._update_hud()
	_check(gf_host.lobby_panel.visible and not gf_host.lobby_close_btn.visible, "Pre-match lobby shows lobby_panel and keeps CLOSE (✕) hidden")
	var turbo_btn_green: bool = false
	for pb in gf_host.lobby_preset_btns:
		if str(pb.get_meta("preset_id", "")) == "turbo":
			turbo_btn_green = (str(pb.get_meta("active_style", "")) == "btn_green") and ("✓" in pb.text)
	_check(turbo_btn_green, "TURBO CHAOS preset highlights with green active style and checkmark")
	var bot_kick_vis: bool = false
	var team_btns_vis_cnt: int = 0
	for rd in gf_host.lobby_roster_rows:
		if int(rd.get("pid", 0)) == -1:
			bot_kick_vis = (rd["kick_btn"] as Button).visible
			for tb_chk in rd["team_btns"]:
				if (tb_chk as Button).visible:
					team_btns_vis_cnt += 1
	_check(bot_kick_vis, "Host sees KICK button on bot rows in Lobby roster")
	_check(team_btns_vis_cnt == 4, "4-team TDM shows all 4 color team buttons for Host (got %d)" % team_btns_vis_cnt)
	# Switch to active match -> Lobby hides until opened as overlay with visible CLOSE (✕) button
	gf_host.current_result["lobby"] = false
	gf_host.current_result["active"] = true
	gf_host._update_hud()
	_check(not gf_host.lobby_panel.visible, "Lobby hides when match becomes active")
	gf_host._request_open_lobby()
	_check(gf_host.lobby_panel.visible and gf_host.lobby_close_btn.visible and gf_host.lobby_ready_btn.text == "RESUME MATCH", "Opening Lobby mid-match shows CLOSE (✕) button and RESUME MATCH action")
	gf_host._close_lobby_overlay()
	_check(not gf_host.lobby_panel.visible and gf_host.connected, "Closing active-match Lobby overlay hides panel without leaving room")

	# Sprint 06: Profile XP bar, 2-tab modal, Last-5 match history, Skin milestones, Post-match progression, 4-team Leaderboard & Off-screen edge projection
	var s6_prof_path: String = "user://test_s6_profile.cfg"
	gf_host.ProfileStore.reset_profile(gf_host, s6_prof_path)
	for mi in range(7):
		gf_host.ProfileStore.record_match_result(gf_host, mi % 2 == 0, s6_prof_path, {
			"mode": "tdm" if mi % 2 == 0 else "ffa",
			"class_idx": mi % 4,
			"kills": mi + 1,
			"deaths": 2,
			"dmg": (mi + 1) * 120,
			"xp": 50 + mi * 10
		})
	var s6_loaded: Dictionary = gf_host.ProfileStore.load_profile(gf_host, s6_prof_path)
	var s6_hist: Array = s6_loaded.get("recent_matches", [])
	_check(s6_hist.size() == 5, "ProfileStore caps recent_matches at 5 (got %d)" % s6_hist.size())
	_check(s6_hist.size() > 0 and int(s6_hist[0]["kills"]) == 7, "ProfileStore recent_matches stores newest match first")
	gf_host.profile_stats["total_kills"] = 12
	gf_host.profile_stats["matches_won"] = 10
	var s6_ms: Array[Dictionary] = gf_host.ProfileStore.skin_milestone_rows(gf_host.profile_stats, false)
	_check(s6_ms.size() == 5, "ProfileStore skin_milestone_rows returns 5 unlockable skins")
	_check(int(s6_ms[0]["current"]) == 12 and int(s6_ms[0]["target"]) == 25 and not bool(s6_ms[0]["unlocked"]), "Urban Camo milestone tracks 12/25 kills")
	_check(bool(s6_ms[2]["unlocked"]), "Carbon milestone marks unlocked at 10 wins")
	if FileAccess.file_exists(s6_prof_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(s6_prof_path))
	OS.set_environment("LBTANKS_MOBILE_UI", "1")
	var s6_ui_host := MAIN_SCENE.instantiate()
	s6_ui_host.is_dedicated = false
	root.add_child(s6_ui_host)
	await process_frame
	_check(s6_ui_host.profile_tab_btns.size() == 2 and s6_ui_host.profile_tab_pages.size() == 2, "Profile modal has 2 tabs (OVERVIEW and HISTORY & GOALS)")
	_check(is_instance_valid(s6_ui_host.profile_rank_label) and is_instance_valid(s6_ui_host.profile_xp_bar), "Profile modal includes Rank label and XP progress bar")
	_check(is_instance_valid(s6_ui_host.end_prog_panel) and is_instance_valid(s6_ui_host.end_leaderboard_btn) and is_instance_valid(s6_ui_host.hud_menu_leaderboard_btn), "Post-match progression strip and Leaderboard buttons exist")
	s6_ui_host.queue_free()
	await process_frame
	OS.set_environment("LBTANKS_MOBILE_UI", "")
	# Leaderboard 4-team win attribution (-103 -> team 3 wins)
	var lb_host := Node3D.new()
	lb_host.set_script(preload("res://scripts/main.gd"))
	lb_host.is_dedicated = true
	lb_host.leaderboard = {}
	lb_host.leaderboard_path = "user://test_s6_lb.json"
	lb_host.winner_id = -103
	lb_host.players = {
		10: {"name": "Alpha", "kills": 3, "deaths": 1, "dmg_dealt": 250, "best_streak": 2, "team": 3},
		11: {"name": "Bravo", "kills": 1, "deaths": 3, "dmg_dealt": 90, "best_streak": 1, "team": 1}
	}
	gf_host.LeaderboardStore.record_match(lb_host)
	_check(int(lb_host.leaderboard.get("alpha", {}).get("wins", 0)) == 1 and int(lb_host.leaderboard.get("bravo", {}).get("wins", 0)) == 0, "LeaderboardStore credits Team 3 winner (-103)")
	if FileAccess.file_exists("user://test_s6_lb.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("user://test_s6_lb.json"))
	lb_host.free()
	# Off-screen tactical edge projection helper
	var CombatOverlay = preload("res://scripts/combat_hud_overlay.gd")
	var test_cam := Camera3D.new()
	root.add_child(test_cam)
	test_cam.current = true
	test_cam.global_position = Vector3(0.0, 10.0, 0.0)
	test_cam.look_at(Vector3(0.0, 0.0, -10.0), Vector3.UP)
	await process_frame
	var test_vp: Vector2 = root.get_visible_rect().size
	if test_vp.x < 200.0 or test_vp.y < 200.0:
		test_vp = Vector2(1280.0, 720.0)
	var proj_front: Dictionary = CombatOverlay.project_edge_indicator(test_cam, test_vp, Vector3(0.0, 0.0, -10.0))
	var proj_behind: Dictionary = CombatOverlay.project_edge_indicator(test_cam, test_vp, Vector3(0.0, 0.0, 20.0))
	var proj_side: Dictionary = CombatOverlay.project_edge_indicator(test_cam, test_vp, Vector3(60.0, 0.0, -5.0))
	_check(not bool(proj_front.get("offscreen", true)), "On-screen target does not show off-screen edge indicator")
	_check(bool(proj_behind.get("offscreen", false)), "Target behind camera produces off-screen edge indicator")
	_check(bool(proj_side.get("offscreen", false)) and Vector2(proj_side["pos"]).x >= test_vp.x - 90.0, "Off-screen right target clamps to right screen edge")
	test_cam.queue_free()

	gf_host.queue_free()
	await process_frame

	print("RELEASE_CHECKS checks=%d failures=%s" % [checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
