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
	_check(host.PROTOCOL_VERSION == 8, "PROTOCOL_VERSION should be 8")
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
	# Per-element HUD custom scale check (buttons + sticks)
	host.dash_button = Button.new()
	host.chat_button = Button.new()
	host.hud_custom_scales = {"dash": 1.4, "chat": 1.3, "drive": 1.25}
	host.SettingsStore.apply_hud_layout(host)
	var dash_w_scaled: float = host.dash_button.offset_right - host.dash_button.offset_left
	var chat_w_scaled: float = host.chat_button.offset_right - host.chat_button.offset_left
	_check(dash_w_scaled > 140.0 and chat_w_scaled > 125.0, "Per-element hud_custom_scales resizes dash and chat buttons")
	_check(float(host.local_drive.get("stick_radius")) > un_r + 10.0, "Per-element hud_custom_scales resizes drive stick radius")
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
	# Aegis Aura reduces incoming damage by 15% while shield > 0 (40 -> 34)
	var sh_abs: Dictionary = US.absorb_shield_damage(host.players[1], 40)
	_check(int(sh_abs["shield_dmg"]) == 34 and int(sh_abs["hp_dmg"]) == 0, "Aegis Aura absorbs -15% reduced damage into shield")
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
	mob_host._select_menu_mode("forge")
	_check(mob_host.preferred_mode == "forge" and not mob_host.mode_picker_modal.visible, "Selecting mode in Mobile mode_picker_modal updates mode and closes modal")
	mob_host.lobby_mode_btn.pressed.emit()
	_check(mob_host.mode_picker_modal.visible, "Tapping Lobby mode button on Mobile opens shared mode_picker_modal")
	mob_host._close_mode_picker()
	_check(not mob_host.mode_picker_modal.visible, "Closing Mobile mode_picker_modal hides it")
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
	mob_host.queue_free()
	await process_frame
	OS.set_environment("LBTANKS_MOBILE_UI", "")

	print("RELEASE_CHECKS checks=%d failures=%s" % [checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
