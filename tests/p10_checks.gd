extends SceneTree
## Headless checks for Sprint 04 P10 (first-launch onboarding & offline interactive tutorial).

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
	_check(not bool(st["bot_moving"]), "bot starts static")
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
	_check(not bool(st["bot_moving"]), "bot remains static during AIM")

	# Non-aim actions cannot skip AIM
	_check(not TutorialController.advance_state(st, 2.0, 0.0, true, true), "non-aim actions cannot skip AIM")
	_check(int(st["step"]) == TutorialController.STEP_AIM, "still on STEP_AIM after move/fire/ability")

	# Aim advances AIM -> FIRE
	_check(TutorialController.advance_state(st, 0.0, 0.4, false, false), "aim advances AIM -> FIRE")
	_check(int(st["step"]) == TutorialController.STEP_FIRE, "now on STEP_FIRE")
	_check(not bool(st["bot_moving"]), "bot remains static during FIRE")

	# Non-fire actions cannot skip FIRE
	_check(not TutorialController.advance_state(st, 2.0, 0.5, false, true), "non-fire actions cannot skip FIRE")
	_check(int(st["step"]) == TutorialController.STEP_FIRE, "still on STEP_FIRE without firing")

	# Firing advances FIRE -> ABILITY and starts bot movement
	_check(TutorialController.advance_state(st, 0.0, 0.0, true, false), "fire advances FIRE -> ABILITY")
	_check(int(st["step"]) == TutorialController.STEP_ABILITY, "now on STEP_ABILITY")
	_check(bool(st["bot_moving"]), "bot starts moving on STEP_ABILITY")

	# Non-ability actions cannot skip ABILITY
	_check(not TutorialController.advance_state(st, 2.0, 0.5, true, false), "non-ability actions cannot skip ABILITY")
	_check(int(st["step"]) == TutorialController.STEP_ABILITY, "still on STEP_ABILITY without ability")

	# Ability advances ABILITY -> DONE
	_check(TutorialController.advance_state(st, 0.0, 0.0, false, true), "ability advances ABILITY -> DONE")
	_check(int(st["step"]) == TutorialController.STEP_DONE, "now on STEP_DONE")
	_check(not TutorialController.advance_state(st, 1.0, 1.0, true, true), "DONE does not advance further")

	# 2. Scene integration checks (offer, skip, start, highlight non-blocking, stop cleanup)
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
		_check(is_instance_valid(host.tutorial_banner), "tutorial_banner exists")
		_check(is_instance_valid(host.tutorial_complete_panel), "tutorial_complete_panel exists")
		_check(is_instance_valid(host.tutorial_highlight), "tutorial_highlight exists")
		if is_instance_valid(host.tutorial_highlight):
			_check(host.tutorial_highlight.mouse_filter == Control.MOUSE_FILTER_IGNORE, "highlight ignores touch")

		# Offer + Skip marks onboarding_seen
		host.onboarding_seen = false
		TutorialController.open_offer(host)
		_check(host.tutorial_offer_panel.visible, "open_offer shows offer panel")
		TutorialController.skip_tutorial(host)
		_check(not host.tutorial_offer_panel.visible, "skip hides offer panel")
		_check(host.onboarding_seen, "skip marks onboarding_seen = true")

		# Start + Stop tutorial lifecycle
		host.onboarding_seen = false
		TutorialController.start_tutorial(host)
		_check(host.tutorial_active, "start_tutorial activates tutorial")
		_check(host.hud.visible, "tutorial shows real HUD")
		_check(not host.menu_panel.visible, "tutorial hides main menu")
		_check(host.tutorial_banner.visible, "tutorial shows step banner")
		_check(is_instance_valid(host.tutorial_player_view.get("root")), "tutorial spawns player tank")
		_check(is_instance_valid(host.tutorial_bot_view.get("root")), "tutorial spawns bot tank")
		_check(host.tutorial_skip_btn.custom_minimum_size.y >= 44.0, "SKIP button >= 44px")
		_check(host.tutorial_start_btn.custom_minimum_size.y >= 44.0, "TUTORIAL button >= 44px")

		# Regression: offline firing works when right aim stick is held even with host.connected == false
		_check(not host.connected, "tutorial runs offline")
		host.local_aim.visible = true
		_check(not TutorialController.wants_tutorial_fire(host), "idle aim stick does not fire")
		host.local_aim.set("touch_index", 2)
		_check(TutorialController.wants_tutorial_fire(host), "held right aim stick fires offline in tutorial")
		host.local_aim.set("touch_index", -1)

		# Regression: tutorial camera matches active CAMERA_PRESETS FOV & over-turret height
		var preset: Dictionary = host.CAMERA_PRESETS[host.camera_preset_index]
		_check(is_equal_approx(host.camera.fov, float(preset["fov"])), "tutorial camera matches active preset FOV")
		_check(host.tutorial_banner.custom_minimum_size.x <= 420.0, "tutorial banner is compact")

		# Regression: tutorial uses real ScopeController tank physics, turret yaw rotation, bot damage & Scout DASH
		var start_p: Vector2 = host.tutorial_state["player_pos"]
		host.local_drive.set("value", Vector2(0.0, -1.0))
		for _f in range(10):
			TutorialController.tick(host, 1.0 / 30.0)
		host.local_drive.set("value", Vector2.ZERO)
		var moved_p: Vector2 = host.tutorial_state["player_pos"]
		_check(moved_p.y < start_p.y - 1.0, "left stick forward drives tank forward via ScopeController.step_tank_2d")
		var yaw0: float = float(host.tutorial_state["turret_yaw"])
		host.local_aim.set("value", Vector2(1.0, 0.0))
		TutorialController.tick(host, 0.1)
		host.local_aim.set("value", Vector2.ZERO)
		var yaw1: float = float(host.tutorial_state["turret_yaw"])
		_check(absf(angle_difference(yaw0, yaw1)) > 0.05 and absf(angle_difference(yaw0, yaw1)) < 0.8, "right stick smoothly rotates world turret yaw in OVER-TURRET mode")
		host.tutorial_state["turret_yaw"] = 0.0
		host.local_turret_yaw = 0.0
		host.tutorial_state["player_pos"] = Vector2(0.0, 2.0)
		host.tutorial_state["bot_pos"] = Vector2(0.0, -3.5)
		host.tutorial_state["bot_hp"] = 100
		host.tutorial_state["fire_cd"] = 0.0
		host.local_aim.set("touch_index", 2)
		TutorialController.tick(host, 1.0 / 30.0)
		host.local_aim.set("touch_index", -1)
		for _s in range(12):
			TutorialController.tick(host, 1.0 / 30.0)
		_check(int(host.tutorial_state["bot_hp"]) < 100, "tutorial shell deals real Scout damage to target bot")
		host.tutorial_state["step"] = TutorialController.STEP_ABILITY
		host.tutorial_state["dash_cd"] = 0.0
		TutorialController.trigger_ability(host)
		_check(float(host.tutorial_state["dash_cd"]) > 0.0, "tutorial DASH applies real Scout dash cooldown")
		_check(int(host.tutorial_state["step"]) == TutorialController.STEP_DONE, "tutorial DASH completes STEP_ABILITY")

		TutorialController.stop_tutorial(host, true)
		_check(not host.tutorial_active, "stop_tutorial deactivates tutorial")
		_check(not host.tutorial_banner.visible, "stop_tutorial hides banner")
		_check(host.menu_panel.visible, "stop_tutorial restores main menu")
		_check(host.onboarding_seen, "stop_tutorial(mark_seen=true) marks onboarding_seen")

		host.queue_free()
		await process_frame

	print("P10_CHECKS=%d failures=%s" % [checks, str(failures)])
	quit(0 if failures.is_empty() else 1)
