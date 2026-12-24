extends SceneTree
## Headless checks for Sprint 04 P10 (first-launch onboarding & live-match tutorial).

const TutorialController = preload("res://scripts/tutorial_controller.gd")

var failures: Array[String] = []
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _init() -> void:
	# 1. Pure state machine checks (action-gated progression)
	var st: Dictionary = TutorialController.new_state()
	_check(int(st["step"]) == TutorialController.STEP_MOVE, "starts at STEP_MOVE")
	_check(TutorialController.step_target_key(TutorialController.STEP_MOVE) == "drive", "step 0 highlights drive")
	_check(TutorialController.step_target_key(TutorialController.STEP_AIM) == "aim", "step 1 highlights aim")
	_check(TutorialController.step_target_key(TutorialController.STEP_FIRE) == "aim", "step 2 highlights aim")
	_check(TutorialController.step_target_key(TutorialController.STEP_ABILITY) == "dash", "step 3 highlights dash")
	_check(TutorialController.step_target_key(TutorialController.STEP_DONE) == "", "done step clears highlight")

	# Non-move actions must NOT skip STEP_MOVE
	_check(not TutorialController.advance_state(st, 0.0, 1.5, true, true), "non-move actions cannot skip MOVE")
	_check(int(st["step"]) == TutorialController.STEP_MOVE, "still on STEP_MOVE after aim/fire/ability")

	# Small move below threshold must NOT advance
	_check(not TutorialController.advance_state(st, 0.5, 0.0, false, false), "partial move does not advance MOVE")
	_check(int(st["step"]) == TutorialController.STEP_MOVE, "still on STEP_MOVE after partial move")

	# Full move advances MOVE -> AIM
	_check(TutorialController.advance_state(st, 1.5, 0.0, false, false), "sufficient move advances MOVE -> AIM")
	_check(int(st["step"]) == TutorialController.STEP_AIM, "now on STEP_AIM")

	# Non-aim actions cannot skip AIM
	_check(not TutorialController.advance_state(st, 2.0, 0.0, true, true), "non-aim actions cannot skip AIM")
	_check(int(st["step"]) == TutorialController.STEP_AIM, "still on STEP_AIM after move/fire/ability")

	# Aim advances AIM -> FIRE
	_check(TutorialController.advance_state(st, 0.0, 0.4, false, false), "aim advances AIM -> FIRE")
	_check(int(st["step"]) == TutorialController.STEP_FIRE, "now on STEP_FIRE")

	# Non-fire actions cannot skip FIRE
	_check(not TutorialController.advance_state(st, 2.0, 0.5, false, true), "non-fire actions cannot skip FIRE")
	_check(int(st["step"]) == TutorialController.STEP_FIRE, "still on STEP_FIRE without firing")

	# Firing advances FIRE -> ABILITY
	_check(TutorialController.advance_state(st, 0.0, 0.0, true, false), "fire advances FIRE -> ABILITY")
	_check(int(st["step"]) == TutorialController.STEP_ABILITY, "now on STEP_ABILITY")

	# Non-ability actions cannot skip ABILITY
	_check(not TutorialController.advance_state(st, 2.0, 0.5, true, false), "non-ability actions cannot skip ABILITY")
	_check(int(st["step"]) == TutorialController.STEP_ABILITY, "still on STEP_ABILITY without ability")

	# Ability advances ABILITY -> DONE
	_check(TutorialController.advance_state(st, 0.0, 0.0, false, true), "ability advances ABILITY -> DONE")
	_check(int(st["step"]) == TutorialController.STEP_DONE, "now on STEP_DONE")
	_check(not TutorialController.advance_state(st, 1.0, 1.0, true, true), "DONE does not advance further")

	# 2. Scene integration checks (offer, skip, real-room observer, profile/lobby guards, cleanup)
	var main_scene: PackedScene = load("res://scenes/main.tscn")
	_check(main_scene != null, "main.tscn loads")
	if main_scene != null:
		var host := main_scene.instantiate()
		root.add_child(host)
		await process_frame
		await process_frame

		_check(is_instance_valid(host.tutorial_offer_panel), "tutorial_offer_panel exists")
		_check(is_instance_valid(host.tutorial_skip_btn), "tutorial_skip_btn exists")
		_check(is_instance_valid(host.tutorial_start_btn), "tutorial_start_btn exists")
		_check(is_instance_valid(host.welcome_name_field), "welcome_name_field exists")
		_check(is_instance_valid(host.welcome_ctrl_basic_btn), "welcome_ctrl_basic_btn exists")
		_check(is_instance_valid(host.welcome_ctrl_adv_btn), "welcome_ctrl_adv_btn exists")
		_check(is_instance_valid(host.tutorial_banner), "tutorial_banner exists")
		_check(is_instance_valid(host.tutorial_complete_panel), "tutorial_complete_panel exists")
		_check(is_instance_valid(host.tutorial_highlight), "tutorial_highlight exists")
		if is_instance_valid(host.tutorial_highlight):
			_check(host.tutorial_highlight.mouse_filter == Control.MOUSE_FILTER_IGNORE, "highlight ignores touch")
		_check(host.tutorial_skip_btn.custom_minimum_size.y >= 44.0, "SKIP button >= 44px")
		_check(host.tutorial_start_btn.custom_minimum_size.y >= 44.0, "TUTORIAL button >= 44px")
		_check(host.tutorial_banner.custom_minimum_size.x <= 420.0, "tutorial banner is compact")

		# Offer + Controls preset + Nickname + Skip marks onboarding_seen
		host.onboarding_seen = false
		TutorialController.open_offer(host)
		_check(host.tutorial_offer_panel.visible, "open_offer shows offer panel")
		TutorialController.set_welcome_controls(host, true)
		_check(host.separate_fire_button == true, "ADVANCED preset enables separate_fire_button")
		TutorialController.set_welcome_controls(host, false)
		_check(host.separate_fire_button == false, "BASIC preset disables separate_fire_button")
		host.welcome_name_field.text = "AceTanker"
		TutorialController.skip_tutorial(host)
		_check(not host.tutorial_offer_panel.visible, "skip hides offer panel")
		_check(host.onboarding_seen, "skip marks onboarding_seen = true")
		_check(host.player_name == "AceTanker", "skip saves welcome nickname")

		# Live-room observer lifecycle (real match HUD + private room)
		_check(host.has_method("set_bot_difficulty"), "host exposes set_bot_difficulty RPC")
		_check(host.has_method("toggle_lobby_ready"), "host exposes toggle_lobby_ready RPC")
		host.onboarding_seen = false
		host.tutorial_active = true
		TutorialController.on_room_joined(host)
		_check(host.tutorial_banner.visible, "on_room_joined shows step banner")
		_check(host.tutorial_highlight.visible and host.tutorial_highlight.active, "on_room_joined activates highlight")
		_check(not host.lobby_panel.visible, "lobby modal stays hidden during tutorial")
		_check(not host.scores_panel.visible, "scores_panel hidden so tutorial_banner is unobstructed")

		# Simulate real live-match snapshots feeding MOVE -> AIM -> FIRE -> DASH
		host.connected = true
		host.in_room = true
		var my_id: int = host.multiplayer.get_unique_id()
		var fake_mine: Array = [Vector2(0.0, 10.0), 0.0, 0.0, 85, 0, 0, 0, 0.0, 0.0, 0, 0.0, 0.0, "", 0.0, "YOU", false, 0, 0, 0, 0, 0, 0.0, 0, false, 1, 0]
		host.targets[my_id] = fake_mine
		host.local_turret_initialized = true
		host.local_turret_yaw = 0.0
		host.current_result = {"lobby": false, "round": 1, "finished": false}

		# Step 1: MOVE via real targets[my_id][0] displacement
		TutorialController.tick(host, 1.0 / 30.0)
		host.targets[my_id][0] = Vector2(0.0, 7.8)
		TutorialController.tick(host, 1.0 / 30.0)
		_check(int(host.tutorial_state["step"]) == TutorialController.STEP_AIM, "real tank movement advances MOVE -> AIM")

		# Step 2: AIM via real local_turret_yaw change
		host.local_turret_yaw = 0.45
		TutorialController.tick(host, 1.0 / 30.0)
		_check(int(host.tutorial_state["step"]) == TutorialController.STEP_FIRE, "real turret rotation advances AIM -> FIRE")

		# Step 3: FIRE via authoritative combat_event callback
		TutorialController.on_real_fire(host)
		_check(int(host.tutorial_state["step"]) == TutorialController.STEP_ABILITY, "real fire event advances FIRE -> DASH")

		# Step 4: DASH via authoritative combat_event callback
		TutorialController.on_real_dash(host)
		_check(int(host.tutorial_state["step"]) == TutorialController.STEP_DONE, "real dash event advances DASH -> DONE")
		_check(host.tutorial_complete_panel.visible, "completing tutorial shows completion panel")
		_check(host.onboarding_seen, "completing tutorial marks onboarding_seen = true")

		# Guard: Career Profile ignores combat stats while tutorial_active is true
		var kills_before: int = int(host.profile_stats.get("total_kills", 0))
		host.targets[my_id][4] = 5
		host.SpectatorController.track_local_profile_stats(host, {"lobby": false, "round": 1, "finished": false}, my_id)
		_check(int(host.profile_stats.get("total_kills", 0)) == kills_before, "tutorial does not pollute Career Profile stats")

		# Retry resets step back to MOVE inside the same room
		TutorialController.retry_tutorial(host)
		_check(int(host.tutorial_state["step"]) == TutorialController.STEP_MOVE, "retry resets tutorial to STEP_MOVE")
		_check(not host.tutorial_complete_panel.visible, "retry hides completion panel")

		# Stop tutorial cleans up cleanly
		host.connected = false
		host.in_room = false
		TutorialController.stop_tutorial(host, true)
		_check(not host.tutorial_active, "stop_tutorial deactivates tutorial")
		_check(not host.tutorial_banner.visible, "stop_tutorial hides banner")
		_check(not host.tutorial_highlight.visible, "stop_tutorial hides highlight")

		host.queue_free()
		await process_frame

	print("P10_CHECKS=%d failures=%s" % [checks, str(failures)])
	quit(0 if failures.is_empty() else 1)
