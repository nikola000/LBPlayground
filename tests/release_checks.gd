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
	_check(not bool(host.local_aim.get("fire_only_mode")), "Unscoped aim stick is not fire-only")
	host._set_scope(true)
	var sc_w: float = host.local_drive.anchor_right - host.local_drive.anchor_left
	var sc_h: float = host.local_drive.anchor_bottom - host.local_drive.anchor_top
	_check(sc_w < un_w and sc_h < un_h, "Opening scope shrinks floating stick area")
	_check(bool(host.local_aim.get("fire_only_mode")), "Scoped aim stick switches to fire-only by default")
	host.scope_stick_fire_only = false
	host.SettingsStore.apply_hud_layout(host)
	_check(not bool(host.local_aim.get("fire_only_mode")), "Toggling scope_stick_fire_only restores aim+fire in scope")
	host._set_scope(false)
	_check(is_equal_approx(host.local_drive.anchor_right - host.local_drive.anchor_left, un_w), "Closing scope restores normal stick width")
	host.local_drive.free()
	host.local_aim.free()

	host.queue_free()
	await process_frame

	print("RELEASE_CHECKS checks=%d failures=%s" % [checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
