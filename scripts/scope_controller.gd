extends RefCounted
## Client aiming, scope zoom/panning, camera follow/cutaway, touch/keyboard input,
## and local 2D tank step prediction. Extracted from main.gd.


static func step_tank_2d(host: Node, pos: Vector2, yaw: float, throttle: float, steer: float, cidx: int, fx_s: String, dashing: bool, dt: float) -> Array:
	var cdef: Dictionary = host.TankClasses.get_def(cidx)
	var spd_m: float = 1.35 if fx_s == "overdrive" else (0.60 if fx_s == "slow" else 1.0)
	var base_spd: float = float(cdef["move_speed"])
	var d_mult: float = float(cdef["dash_mult"])
	if str(host.current_result.get("mode", "ffa")) == "forge":
		var my_id_p: int = host.multiplayer.get_unique_id() if host.connected else 0
		var fg_me: Variant = host.forge_states.get(my_id_p, null)
		var mob_lv: int = 0
		if fg_me is Array and (fg_me as Array).size() > 1 and (fg_me as Array)[1] is Array:
			var lv_a: Array = (fg_me as Array)[1]
			if lv_a.size() > host.UpgradeSystem.STAT_MOBILITY:
				mob_lv = clampi(int(lv_a[host.UpgradeSystem.STAT_MOBILITY]), 0, host.UpgradeSystem.MAX_LEVEL)
		base_spd = host.UpgradeSystem.BASE_SPEED * (1.0 + 0.08 * float(mob_lv))
		d_mult = host.UpgradeSystem.BASE_DASH_MULT * (host.UpgradeSystem.MOBILITY_CAPSTONE_DASH_BONUS if mob_lv >= host.UpgradeSystem.MAX_LEVEL else 1.0)
	var thr: float = throttle
	if dashing:
		spd_m *= d_mult
		if absf(thr) < 0.25:
			thr = 1.0
	var next_yaw: float = wrapf(yaw - steer * float(cdef["turn_speed"]) * dt, -PI, PI)
	var hdg := Vector2(-sin(next_yaw), -cos(next_yaw))
	var step: Vector2 = hdg * thr * base_spd * spd_m * dt
	var my_r: float = host.TankClasses.hitbox_radius(cidx)
	var next_pos: Vector2 = pos
	var cand := Vector2(next_pos.x + step.x, next_pos.y)
	if not host.MapData.circle_hits_map(host.map_data, cand, my_r) and not host.MapData.step_blocked(host.map_data, next_pos, cand):
		next_pos = cand
	cand = Vector2(next_pos.x, next_pos.y + step.y)
	if not host.MapData.circle_hits_map(host.map_data, cand, my_r) and not host.MapData.step_blocked(host.map_data, next_pos, cand):
		next_pos = cand
	return [next_pos, next_yaw]


static func send_input(host: Node, step_dt: float = 1.0 / 30.0) -> void:
	var keyboard_steer: float = Input.get_axis("tank_left", "tank_right")
	var keyboard_throttle: float = Input.get_axis("tank_reverse", "tank_forward")
	var drive: Vector2 = host.local_drive.get("value")
	var drive_intent := Vector2.ZERO
	var my_id: int = host.multiplayer.get_unique_id()
	var turret_cam: bool = host._is_turret_camera()
	if host.targets.has(my_id):
		var drive_dir: Vector2 = host._camera_relative_stick(drive, host.camera_yaw) if turret_cam else drive
		var drive_yaw: float = host.local_pred_yaw if host.local_pred_init else float(host.targets[my_id][1])
		drive_intent = directional_drive_intent(host, drive_dir, drive_yaw)
	var throttle: float = clampf(keyboard_throttle + drive_intent.x, -1.0, 1.0)
	var steer: float = clampf(keyboard_steer + drive_intent.y, -1.0, 1.0)
	var analog_aim: Vector2 = Vector2.ZERO if (host.scope_active and host.scope_stick_fire_only) else host.local_aim.get("value")
	var arrows: Vector2 = Vector2(
		float(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT))),
		float(int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	)
	var aim: Vector2 = Vector2.ZERO
	if host.local_turret_initialized and host.local_aim_active:
		aim = Vector2(-sin(host.local_turret_yaw), -cos(host.local_turret_yaw))
	elif not turret_cam:
		if analog_aim.length_squared() > host.stick_deadzone * host.stick_deadzone:
			aim = analog_aim.normalized()
		elif arrows.length_squared() > 0.01:
			aim = arrows.normalized()
		elif not OS.has_feature("mobile") and host.mouse_aim_used:
			aim = mouse_aim(host)
	if aim.length_squared() > 0.01:
		host.last_aim = aim
	# Server keeps the last turret angle if the aim stick returns to center.
	var fire: bool = wants_fire(host)
	if not host.input_focused:
		throttle = 0.0
		steer = 0.0
		aim = Vector2.ZERO
		fire = false
	host.last_input = Vector2(throttle, steer)
	host.input_sequence += 1
	var cl_dt: float = clampf(step_dt, 0.01, 0.12)
	var is_dashing_pred: bool = host.local_pred_dash_t > 0.0
	host.pending_inputs.append({
		"seq": host.input_sequence,
		"dt": cl_dt,
		"thr": throttle,
		"str": steer,
		"dash": is_dashing_pred
	})
	if host.pending_inputs.size() > 24:
		host.pending_inputs.pop_front()
	if host.local_auth_valid and host.targets.has(my_id) and int(host.targets[my_id][3]) > 0:
		var a_cidx: int = int(host.targets[my_id][24]) if host.targets[my_id].size() > 24 else 0
		var a_fx: String = str(host.targets[my_id][12]) if host.targets[my_id].size() > 12 else ""
		var a_step: Array = step_tank_2d(host, host.local_auth_pos, host.local_auth_yaw, throttle, steer, a_cidx, a_fx, is_dashing_pred, cl_dt)
		host.local_auth_pos = a_step[0]
		host.local_auth_yaw = float(a_step[1])
	# Sprint 04 P6: vt = interpolated render tick we are viewing (lag compensation).
	host.submit_input.rpc_id(1, throttle, steer, aim, fire, host.input_sequence, float(host.interp_render_tick))


static func wants_fire(host: Node) -> bool:
	if not host.connected or not host.input_focused:
		return false
	var fire_btn_held: bool = is_instance_valid(host.fire_button) and host.fire_button.is_visible_in_tree() and bool(host.fire_button.call("is_firing"))
	# When separate_fire_button is enabled outside Scope-FIRE-ONLY mode, the aim stick aims only and does not fire.
	var aim_stick_fires: bool = (not bool(host.separate_fire_button)) or (host.scope_active and host.scope_stick_fire_only)
	# Finger ownership keeps firing at the last aim even inside the dead zone.
	var aiming_touch: bool = aim_stick_fires and host.local_aim.is_visible_in_tree() and int(host.local_aim.get("touch_index")) != -1
	var firing: bool = fire_btn_held or aiming_touch or Input.is_action_pressed("tank_fire")
	var fire_btn_mouse: bool = is_instance_valid(host.fire_button) and bool(host.fire_button.get("mouse_active"))
	if not OS.has_feature("mobile") and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and not host.local_drive.get("mouse_active") and not host.local_aim.get("mouse_active") and not fire_btn_mouse and host.get_viewport().gui_get_hovered_control() == null:
		firing = true
	return firing


static func directional_drive_intent(host: Node, stick: Vector2, hull_yaw: float) -> Vector2:
	# Point in map direction; send bounded throttle/steer intent to the server.
	var strength: float = clampf(stick.length(), 0.0, 1.0)
	if strength <= host.stick_deadzone:
		return Vector2.ZERO
	var desired_yaw: float = atan2(-stick.x, -stick.y)
	var error: float = angle_difference(hull_yaw, desired_yaw)
	var drive_sign: float = 1.0
	# Reverse when that reaches the direction with less hull rotation.
	if absf(error) > PI * 0.5:
		drive_sign = -1.0
		desired_yaw = wrapf(desired_yaw + PI, -PI, PI)
		error = angle_difference(hull_yaw, desired_yaw)
	var throttle: float = drive_sign * strength * maxf(0.0, cos(error))
	var steer: float = -clampf(error / (host.TURN_SPEED * 0.30), -1.0, 1.0)
	return Vector2(throttle, steer)


static func mouse_aim(host: Node) -> Vector2:
	var my_id: int = host.multiplayer.get_unique_id()
	if not host.targets.has(my_id):
		return Vector2.ZERO
	var origin: Vector3 = host.camera.project_ray_origin(host.get_viewport().get_mouse_position())
	var direction: Vector3 = host.camera.project_ray_normal(host.get_viewport().get_mouse_position())
	if absf(direction.y) < 0.0001:
		var flat := Vector2(direction.x, direction.z)
		return flat.normalized() if flat.length_squared() > 0.0001 else Vector2.ZERO
	var mine: Vector2 = host.targets[my_id][0]
	var aim_plane_y: float = host.MapData.get_ground_height(host.map_data, mine) + 0.7
	if host.visual_tanks.has(my_id):
		var rpos: Vector3 = host.visual_tanks[my_id]["root"].position
		mine = Vector2(rpos.x, rpos.z)
		aim_plane_y = rpos.y + 0.32
	var t: float = (aim_plane_y - origin.y) / direction.y
	if t <= 0.0:
		var flat := Vector2(direction.x, direction.z)
		return flat.normalized() if flat.length_squared() > 0.0001 else Vector2.ZERO
	var ground_hit: Vector3 = origin + direction * t
	return Vector2(ground_hit.x - mine.x, ground_hit.z - mine.y).normalized()


static func handle_input(host: Node, event: InputEvent) -> void:
	if host.is_dedicated or not host.connected or not host.input_focused:
		return
	if event is InputEventKey and event.physical_keycode == KEY_ESCAPE and event.pressed and not event.echo:
		if is_instance_valid(host.leave_confirm_panel) and host.leave_confirm_panel.visible:
			host._cancel_leave_room()
			return
		if bool(host.get("lobby_overlay_open")) and not bool(host.current_result.get("lobby", false)):
			host._close_lobby_overlay()
			return
	if event is InputEventKey and event.physical_keycode == KEY_TAB and not event.echo:
		host.scoreboard_tab_held = event.pressed
		if is_instance_valid(host.scoreboard_overlay):
			host.scoreboard_overlay.visible = host.scoreboard_tab_held
		return
	if event is InputEventKey and event.physical_keycode == KEY_SHIFT and event.pressed and not event.echo:
		host._trigger_dash()
		return
	if event is InputEventKey and (event.physical_keycode == KEY_Z or event.physical_keycode == KEY_Q) and event.pressed and not event.echo:
		var scope_ui_open: bool = (is_instance_valid(host.settings_panel) and host.settings_panel.visible) or (is_instance_valid(host.end_panel) and host.end_panel.visible) or (is_instance_valid(host.leaderboard_panel) and host.leaderboard_panel.visible) or (is_instance_valid(host.lobby_panel) and host.lobby_panel.visible) or (is_instance_valid(host.how_to_play_panel) and host.how_to_play_panel.visible) or (is_instance_valid(host.update_modal) and host.update_modal.visible) or (is_instance_valid(host.leave_confirm_panel) and host.leave_confirm_panel.visible)
		if not scope_ui_open:
			toggle_scope(host)
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var qc_ui_open: bool = (is_instance_valid(host.settings_panel) and host.settings_panel.visible) or (is_instance_valid(host.end_panel) and host.end_panel.visible) or (is_instance_valid(host.leaderboard_panel) and host.leaderboard_panel.visible) or (is_instance_valid(host.lobby_panel) and host.lobby_panel.visible) or (is_instance_valid(host.how_to_play_panel) and host.how_to_play_panel.visible) or (is_instance_valid(host.update_modal) and host.update_modal.visible) or (is_instance_valid(host.leave_confirm_panel) and host.leave_confirm_panel.visible)
		if not qc_ui_open:
			var kc: int = event.physical_keycode
			var avail_cls: Array[int] = host.TankClasses.available_classes(host.dev_mode_enabled)
			if is_instance_valid(host.respawn_class_bar) and host.respawn_class_bar.visible and kc >= KEY_1 and kc < KEY_1 + avail_cls.size():
				host._select_respawn_class(avail_cls[kc - KEY_1])
				return
			if kc >= KEY_1 and kc < KEY_1 + host.QUICK_CHAT_MESSAGES.size():
				host._send_quick_chat(kc - KEY_1)
				return
	if OS.has_feature("mobile"):
		return
	if event is InputEventMouseMotion and event.device != InputEvent.DEVICE_ID_EMULATION and not host.free_look_rmb:
		host.mouse_aim_used = true


static func is_blocking_ui_open(host: Node) -> bool:
	return (
		(is_instance_valid(host.lobby_panel) and host.lobby_panel.visible)
		or (is_instance_valid(host.mode_picker_modal) and host.mode_picker_modal.visible)
		or (is_instance_valid(host.class_picker_modal) and host.class_picker_modal.visible)
		or (is_instance_valid(host.settings_panel) and host.settings_panel.visible)
		or (is_instance_valid(host.hud_menu_panel) and host.hud_menu_panel.visible)
		or (is_instance_valid(host.dev_unlock_modal) and host.dev_unlock_modal.visible)
		or (is_instance_valid(host.hud_editor_overlay) and host.hud_editor_overlay.visible)
		or (is_instance_valid(host.end_panel) and host.end_panel.visible)
		or (is_instance_valid(host.minimap_overlay) and host.minimap_overlay.visible)
		or (is_instance_valid(host.scoreboard_overlay) and host.scoreboard_overlay.visible)
		or (is_instance_valid(host.how_to_play_panel) and host.how_to_play_panel.visible)
		or (is_instance_valid(host.update_modal) and host.update_modal.visible)
		or (is_instance_valid(host.leave_confirm_panel) and host.leave_confirm_panel.visible)
		or (is_instance_valid(host.leaderboard_panel) and host.leaderboard_panel.visible)
		or (is_instance_valid(host.tank_stats_panel) and host.tank_stats_panel.visible)
		or (is_instance_valid(host.rooms_panel) and host.rooms_panel.visible)
		or (is_instance_valid(host.reconnect_overlay) and host.reconnect_overlay.visible)
		or (is_instance_valid(host.reconnect_prompt_overlay) and host.reconnect_prompt_overlay.visible)
		or (is_instance_valid(host.profile_modal) and host.profile_modal.visible)
	)


static func is_stick_touch_blocked(host: Node, pos: Vector2) -> bool:
	if is_blocking_ui_open(host):
		return true
	var guard_controls: Array[Control] = [
		host.forge_drawer, host.forge_upgrade_btn, host.prep_banner, host.quick_chat_bar, host.respawn_class_bar, host.death_change_tank_btn,
		host.fire_button, host.dash_button, host.scope_button, host.chat_button, host.minimap, host.hud_menu_btn, host.hud_menu_panel,
		host.settings_button, host.disconnect_btn, host.room_badge_btn, host.scores_panel
	]
	for ctrl in guard_controls:
		if is_instance_valid(ctrl) and ctrl.visible and ctrl.get_global_rect().has_point(pos):
			return true
	return false


static func sync_stick_input_lock(host: Node) -> void:
	var lock_sticks: bool = is_blocking_ui_open(host)
	if is_instance_valid(host.local_drive) and host.local_drive.has_method("set_input_locked") and bool(host.local_drive.get("input_locked")) != lock_sticks:
		host.local_drive.call("set_input_locked", lock_sticks)
	if is_instance_valid(host.local_aim) and host.local_aim.has_method("set_input_locked") and bool(host.local_aim.get("input_locked")) != lock_sticks:
		host.local_aim.call("set_input_locked", lock_sticks)
	if is_instance_valid(host.fire_button) and host.fire_button.has_method("set_input_locked") and bool(host.fire_button.get("input_locked")) != lock_sticks:
		host.fire_button.call("set_input_locked", lock_sticks)


static func handle_unhandled_input(host: Node, event: InputEvent) -> void:
	if host.is_dedicated or not host.connected or not host.input_focused:
		return
	if is_blocking_ui_open(host):
		host.free_look_touch_id = -1
		host.free_look_rmb = false
		return
	if event is InputEventScreenTouch:
		var drive_tid: int = int(host.local_drive.get("touch_index")) if is_instance_valid(host.local_drive) else -1
		var aim_tid: int = int(host.local_aim.get("touch_index")) if is_instance_valid(host.local_aim) else -1
		var fire_tid: int = int(host.fire_button.get("touch_index")) if is_instance_valid(host.fire_button) else -1
		if event.pressed and host.free_look_touch_id == -1:
			var on_hud_control: bool = (
				event.index == drive_tid or event.index == aim_tid or event.index == fire_tid
				or (is_instance_valid(host.local_drive) and host.local_drive.visible and host.local_drive.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.local_aim) and host.local_aim.visible and host.local_aim.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.fire_button) and host.fire_button.visible and host.fire_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.minimap) and host.minimap.visible and host.minimap.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.scores_panel) and host.scores_panel.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.chat_button) and host.chat_button.visible and host.chat_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.quick_chat_bar) and host.quick_chat_bar.visible and host.quick_chat_bar.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.dash_button) and host.dash_button.visible and host.dash_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.scope_button) and host.scope_button.visible and host.scope_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.hud_menu_btn) and host.hud_menu_btn.visible and host.hud_menu_btn.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.hud_menu_panel) and host.hud_menu_panel.visible and host.hud_menu_panel.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.settings_button) and host.settings_button.visible and host.settings_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.disconnect_btn) and host.disconnect_btn.visible and host.disconnect_btn.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.room_badge_btn) and host.room_badge_btn.visible and host.room_badge_btn.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.debug_button) and host.debug_button.visible and host.debug_button.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.respawn_class_bar) and host.respawn_class_bar.visible and host.respawn_class_bar.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.death_change_tank_btn) and host.death_change_tank_btn.visible and host.death_change_tank_btn.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.spectate_bar) and host.spectate_bar.visible and host.spectate_bar.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.solo_practice_bar) and host.solo_practice_bar.visible and host.solo_practice_bar.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.solo_bot_btn) and host.solo_bot_btn.visible and host.solo_bot_btn.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.forge_upgrade_btn) and host.forge_upgrade_btn.visible and host.forge_upgrade_btn.get_global_rect().has_point(event.position))
				or (is_instance_valid(host.forge_drawer) and host.forge_drawer.visible and host.forge_drawer.get_global_rect().has_point(event.position))
			)
			if not on_hud_control:
				host.free_look_touch_id = event.index
		elif not event.pressed and event.index == host.free_look_touch_id:
			host.free_look_touch_id = -1
	elif event is InputEventScreenDrag:
		if event.index == host.free_look_touch_id:
			# Touch screen drag outside sticks aims turret + camera directly without firing (like moving PC mouse without LMB).
			var my_id: int = host.multiplayer.get_unique_id() if host.connected else 0
			if not host.local_turret_initialized and host.targets.has(my_id):
				host.local_turret_yaw = float(host.targets[my_id][2])
			host.local_turret_initialized = true
			var drag_sens: float = lerpf(0.0062, 0.0034, host.scope_blend)
			host.local_turret_yaw = wrapf(host.local_turret_yaw - event.relative.x * drag_sens, -PI, PI)
			if host.scope_active:
				host.scope_pitch_offset = clampf(host.scope_pitch_offset - event.relative.y * 0.0045, -1.0, 1.0)
				if is_instance_valid(host.combat_overlay):
					host.combat_overlay.queue_redraw()
			host.local_aim_active = true
			host.last_aim = Vector2(-sin(host.local_turret_yaw), -cos(host.local_turret_yaw))
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed and host.scope_active:
		host.scope_pitch_offset = clampf(host.scope_pitch_offset + 0.16, -1.0, 1.0)
		if is_instance_valid(host.combat_overlay):
			host.combat_overlay.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed and host.scope_active:
		host.scope_pitch_offset = clampf(host.scope_pitch_offset - 0.16, -1.0, 1.0)
		if is_instance_valid(host.combat_overlay):
			host.combat_overlay.queue_redraw()
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_RIGHT:
		host.free_look_rmb = event.pressed
	elif event is InputEventMouseMotion and host.free_look_rmb:
		host.free_look_offset = wrapf(host.free_look_offset - event.relative.x * 0.0058, -PI, PI)
	elif event is InputEventKey and event.pressed and not event.echo and str(host.current_result.get("mode", "ffa")) == "forge" and not bool(host.current_result.get("lobby", false)):
		var k: Key = event.keycode
		if k == KEY_U:
			host._toggle_forge_drawer()
		elif k >= KEY_1 and k <= KEY_6:
			host._request_forge_upgrade(int(k) - int(KEY_1))


static func update_local_aim(host: Node, delta: float, my_id: int) -> void:
	if not host.connected or not host.targets.has(my_id):
		return
	var my_data: Array = host.targets[my_id]
	if int(my_data[3]) <= 0:
		host.local_turret_yaw = float(my_data[2])
		host.local_turret_initialized = true
		host.local_aim_active = false
		return
	if not host.local_turret_initialized:
		host.local_turret_yaw = float(my_data[2])
		host.local_turret_initialized = true
	if not host.input_focused:
		return
	var analog_aim: Vector2 = Vector2.ZERO if (host.scope_active and host.scope_stick_fire_only) else host.local_aim.get("value")
	var arrows: Vector2 = Vector2(
		float(int(Input.is_physical_key_pressed(KEY_RIGHT)) - int(Input.is_physical_key_pressed(KEY_LEFT))),
		float(int(Input.is_physical_key_pressed(KEY_DOWN)) - int(Input.is_physical_key_pressed(KEY_UP)))
	)
	var ui_open: bool = is_blocking_ui_open(host)
	var fire_btn_mouse_aim: bool = is_instance_valid(host.fire_button) and bool(host.fire_button.get("mouse_active"))
	var can_mouse_aim: bool = not OS.has_feature("mobile") and host.mouse_aim_used and not host.free_look_rmb and not ui_open and not host.local_drive.get("mouse_active") and not host.local_aim.get("mouse_active") and not fire_btn_mouse_aim
	var active_aim: bool = false
	var using_touch_aim: bool = false
	var my_cls: int = int(my_data[24]) if my_data.size() > 24 else host.preferred_class_idx
	var slew: float = host.TankClasses.turret_turn_speed(my_cls)
	var prev_yaw: float = host.local_turret_yaw
	var prev_pitch: float = host.scope_pitch_offset
	if host._is_turret_camera():
		var stick_x_active: bool = absf(analog_aim.x) > host.stick_deadzone
		var turn_input: float = analog_aim.x if stick_x_active else arrows.x
		if absf(turn_input) > 0.01:
			var aim_sens: float = lerpf(1.0, 0.52, host.scope_blend)
			host.local_turret_yaw = wrapf(host.local_turret_yaw - turn_input * host.TURRET_CAM_AIM_SPEED * aim_sens * delta, -PI, PI)
			active_aim = true
			using_touch_aim = stick_x_active
		elif is_instance_valid(host.local_aim) and host.local_aim.is_visible_in_tree() and int(host.local_aim.get("touch_index")) != -1 and not (host.scope_active and host.scope_stick_fire_only):
			active_aim = true
			using_touch_aim = true
		elif can_mouse_aim:
			var mouse_dir: Vector2 = mouse_aim(host)
			if mouse_dir.length_squared() > 0.01:
				host.local_turret_yaw = lerp_angle(host.local_turret_yaw, atan2(-mouse_dir.x, -mouse_dir.y), 1.0 - exp(-8.0 * delta))
				active_aim = true
		if host.scope_active:
			var pitch_input: float = analog_aim.y if absf(analog_aim.y) > host.stick_deadzone else arrows.y
			if absf(pitch_input) > 0.01:
				host.scope_pitch_offset = clampf(host.scope_pitch_offset - pitch_input * 1.45 * delta, -1.0, 1.0)
			elif can_mouse_aim:
				var vp_h: float = maxf(1.0, host.get_viewport().get_visible_rect().size.y)
				var norm_y: float = clampf((vp_h * 0.5 - host.get_viewport().get_mouse_position().y) / (vp_h * 0.42), -1.0, 1.0)
				host.scope_pitch_offset = lerpf(host.scope_pitch_offset, norm_y, 1.0 - exp(-10.0 * delta))
	else:
		var desired_aim := Vector2.ZERO
		if analog_aim.length_squared() > host.stick_deadzone * host.stick_deadzone:
			desired_aim = analog_aim.normalized()
			using_touch_aim = true
		elif arrows.length_squared() > 0.01:
			desired_aim = arrows.normalized()
		elif can_mouse_aim:
			desired_aim = mouse_aim(host)
		if desired_aim.length_squared() > 0.01:
			host.local_turret_yaw = lerp_angle(host.local_turret_yaw, atan2(-desired_aim.x, -desired_aim.y), 1.0 - exp(-18.0 * delta))
			active_aim = true
		if host.scope_active and can_mouse_aim:
			var vp_h2: float = maxf(1.0, host.get_viewport().get_visible_rect().size.y)
			var norm_y2: float = clampf((vp_h2 * 0.5 - host.get_viewport().get_mouse_position().y) / (vp_h2 * 0.42), -1.0, 1.0)
			host.scope_pitch_offset = lerpf(host.scope_pitch_offset, norm_y2, 1.0 - exp(-10.0 * delta))
	if not host.scope_active:
		host.scope_pitch_offset = lerpf(host.scope_pitch_offset, 0.0, 1.0 - exp(-10.0 * delta))
		if absf(host.scope_pitch_offset) < 0.002:
			host.scope_pitch_offset = 0.0
	if absf(host.scope_pitch_offset - prev_pitch) > 0.001 and is_instance_valid(host.combat_overlay):
		host.combat_overlay.queue_redraw()
	if active_aim and using_touch_aim and host.AimAssist.clamp_mode(int(host.aim_assist_mode)) > host.AimAssist.MODE_OFF:
		var aa_target: Dictionary = host.AimAssist.pick_host_target(host, my_id, my_data, prev_yaw, my_cls)
		if not aa_target.is_empty():
			host.local_turret_yaw = host.AimAssist.apply_assist(prev_yaw, host.local_turret_yaw, delta, int(host.aim_assist_mode), float(host.scope_blend), aa_target)
	if active_aim and slew > 0.0:
		var d_yaw: float = angle_difference(prev_yaw, host.local_turret_yaw)
		var max_yaw: float = slew * delta
		if absf(d_yaw) > max_yaw:
			host.local_turret_yaw = wrapf(prev_yaw + signf(d_yaw) * max_yaw, -PI, PI)
	if active_aim:
		host.local_aim_active = true
		host.last_aim = Vector2(-sin(host.local_turret_yaw), -cos(host.local_turret_yaw))


static func update_camera(host: Node, delta: float, my_id: int, shake_vec: Vector3) -> void:
	if not (host.connected and host.targets.has(my_id) and host.visual_tanks.has(my_id)):
		return
	var my_alive_cam: bool = int(host.targets[my_id][3]) > 0
	if my_alive_cam and (host.killer_cam_id != 0 or host.spectate_target_id != 0):
		host.killer_cam_id = 0
		host.killer_cam_name = ""
		host.killer_cam_class = -1
		host.killer_cam_dmg = 0
		host.killer_cam_hp = -1
		host.spectate_target_id = 0
	var is_match_done: bool = bool(host.current_result.get("finished", false))
	var in_lobby_cam: bool = bool(host.current_result.get("lobby", false))
	var cam_spec_id: int = 0
	if not my_alive_cam and not is_match_done and not in_lobby_cam:
		cam_spec_id = host._resolve_spectate_target(my_id)
	var use_killer_cam: bool = (
		cam_spec_id != 0 and cam_spec_id != my_id
		and host.visual_tanks.has(cam_spec_id) and host.targets.has(cam_spec_id)
		and int(host.targets[cam_spec_id][3]) > 0
	)
	if use_killer_cam:
		var killer_root: Node3D = host.visual_tanks[cam_spec_id]["root"]
		var desired_focus: Vector3 = killer_root.position + Vector3(0.0, 0.75, 0.0)
		if host.killer_cam_focus == Vector3.ZERO:
			host.killer_cam_focus = host.camera_follow_target
		host.killer_cam_focus = host.killer_cam_focus.lerp(desired_focus, 1.0 - exp(-6.5 * delta))
		var k_offset := Vector3(0.0, 12.0, 11.2)
		host.camera.position = host.camera.position.lerp(host.killer_cam_focus + k_offset, 1.0 - exp(-5.5 * delta)) + shake_vec
		host.camera.look_at(host.killer_cam_focus)
		update_camera_cutaway(host, delta, killer_root.position)
		return
	var rendered_tank: Node3D = host.visual_tanks[my_id]["root"]
	# Use the exact world turret yaw rather than Euler root.rotation.y, which jitters when hull tilts on terrain slopes.
	var turret_world_yaw: float = float(host.turret_world_yaws.get(my_id, host.local_turret_yaw))
	if not host.camera_anchor_init or host.camera_anchor.distance_squared_to(rendered_tank.position) > 36.0:
		host.camera_anchor = rendered_tank.position
		host.camera_anchor_init = true
	else:
		var cam_xz_w: float = 1.0 - exp(-22.0 * delta)
		var cam_y_w: float = 1.0 - exp(-10.0 * delta)
		host.camera_anchor.x = lerpf(host.camera_anchor.x, rendered_tank.position.x, cam_xz_w)
		host.camera_anchor.z = lerpf(host.camera_anchor.z, rendered_tank.position.z, cam_xz_w)
		host.camera_anchor.y = lerpf(host.camera_anchor.y, rendered_tank.position.y, cam_y_w)
	var cam_preset: Dictionary = host.CAMERA_PRESETS[host.camera_preset_index]
	var cam_mode: String = str(cam_preset.get("mode", "fixed"))
	var ui_blocks_scope: bool = (is_instance_valid(host.settings_panel) and host.settings_panel.visible) or (is_instance_valid(host.end_panel) and host.end_panel.visible) or (is_instance_valid(host.lobby_panel) and host.lobby_panel.visible) or (is_instance_valid(host.leave_confirm_panel) and host.leave_confirm_panel.visible)
	var want_scope: bool = host.scope_active and my_alive_cam and not is_match_done and not ui_blocks_scope
	if not my_alive_cam or is_match_done:
		if host.scope_active:
			set_scope(host, false)
	var prev_sb: float = host.scope_blend
	host.scope_blend = lerpf(host.scope_blend, 1.0 if want_scope else 0.0, 1.0 - exp(-10.0 * delta))
	if host.scope_blend < 0.004 and not want_scope:
		host.scope_blend = 0.0
	var base_fov: float = float(cam_preset["fov"])
	var scoped_fov: float = base_fov * (0.53 if cam_mode == "turret" else 0.65)
	host.camera.fov = lerpf(base_fov, scoped_fov, host.scope_blend)
	if absf(host.scope_blend - prev_sb) > 0.001 and is_instance_valid(host.combat_overlay):
		host.combat_overlay.queue_redraw()
	if cam_mode == "turret":
		var is_free_looking: bool = host.free_look_rmb
		if not is_free_looking:
			host.free_look_offset = lerp_angle(host.free_look_offset, 0.0, 1.0 - exp(-7.5 * delta))
		if is_free_looking or absf(host.free_look_offset) > 0.015:
			var look_yaw: float = wrapf(turret_world_yaw + host.free_look_offset, -PI, PI)
			var cam_rate: float = 18.0 if is_free_looking else 8.0
			host.camera_yaw = lerp_angle(host.camera_yaw, look_yaw, 1.0 - exp(-cam_rate * delta))
		else:
			if OS.has_feature("mobile") or host.free_look_touch_id != -1 or host.scope_blend > 0.25:
				host.camera_yaw = lerp_angle(host.camera_yaw, turret_world_yaw, 1.0 - exp(-12.0 * delta))
			else:
				var diff: float = angle_difference(host.camera_yaw, turret_world_yaw)
				if absf(diff) > host.TURRET_CAM_DEADZONE:
					var edge_yaw: float = wrapf(turret_world_yaw - signf(diff) * host.TURRET_CAM_DEADZONE, -PI, PI)
					host.camera_yaw = lerp_angle(host.camera_yaw, edge_yaw, 1.0 - exp(-7.5 * delta))
		var forward := Vector3(-sin(host.camera_yaw), 0.0, -cos(host.camera_yaw))
		var pitch_look_delta: float = (12.0 if host.scope_pitch_offset >= 0.0 else 8.0) * host.scope_pitch_offset * host.scope_blend
		var eff_look: float = lerpf(float(cam_preset["look_ahead"]), 18.5, host.scope_blend) + pitch_look_delta
		var eff_back: float = lerpf(float(cam_preset["back"]), 5.0, host.scope_blend)
		var eff_height: float = lerpf(float(cam_preset["height"]), 5.2, host.scope_blend)
		var pitch_y_delta: float = host.scope_pitch_offset * 1.6 * host.scope_blend
		host.camera_follow_target = host.camera_anchor + forward * eff_look + Vector3(0.0, 0.7 + pitch_y_delta, 0.0)
		var desired_pos: Vector3 = host.camera_anchor - forward * eff_back + Vector3(0.0, eff_height, 0.0)
		host.camera.position = desired_pos + shake_vec
		host.camera.look_at(host.camera_follow_target)
	elif cam_mode == "top_down":
		host.camera_yaw = 0.0
		var aim_forward := Vector3(-sin(turret_world_yaw), 0.0, -cos(turret_world_yaw))
		var td_look: float = float(cam_preset["look_ahead"]) + (11.5 + host.scope_pitch_offset * 9.0) * host.scope_blend
		host.camera_look_offset = host.camera_look_offset.lerp(aim_forward * td_look, minf(1.0, delta * 7.0))
		host.camera_follow_target = host.camera_anchor + host.camera_look_offset
		host.camera.position = host.camera_follow_target + Vector3(cam_preset["offset"]) + shake_vec
		host.camera.look_at(host.camera_follow_target)
	else:
		host.camera_yaw = 0.0
		var aim_fwd_f := Vector3(-sin(turret_world_yaw), 0.0, -cos(turret_world_yaw))
		host.camera_look_offset = host.camera_look_offset.lerp(aim_fwd_f * ((11.5 + host.scope_pitch_offset * 9.0) * host.scope_blend), minf(1.0, delta * 7.0))
		host.camera_follow_target = host.camera_anchor + host.camera_look_offset
		host.camera.position = host.camera_follow_target + Vector3(cam_preset["offset"]) + shake_vec
		host.camera.look_at(host.camera_follow_target)
	update_camera_cutaway(host, delta, host.camera_anchor)


static func seg_hits_rect2(a: Vector2, b: Vector2, rect: Rect2) -> bool:
	var d: Vector2 = b - a
	var tmin: float = 0.0
	var tmax: float = 1.0
	var min_x: float = rect.position.x
	var max_x: float = rect.position.x + rect.size.x
	var min_y: float = rect.position.y
	var max_y: float = rect.position.y + rect.size.y
	if absf(d.x) < 0.0001:
		if a.x < min_x or a.x > max_x:
			return false
	else:
		var t1: float = (min_x - a.x) / d.x
		var t2: float = (max_x - a.x) / d.x
		if t1 > t2:
			var tmp: float = t1
			t1 = t2
			t2 = tmp
		tmin = maxf(tmin, t1)
		tmax = minf(tmax, t2)
		if tmin > tmax:
			return false
	if absf(d.y) < 0.0001:
		if a.y < min_y or a.y > max_y:
			return false
	else:
		var t1y: float = (min_y - a.y) / d.y
		var t2y: float = (max_y - a.y) / d.y
		if t1y > t2y:
			var tmpy: float = t1y
			t1y = t2y
			t2y = tmpy
		tmin = maxf(tmin, t1y)
		tmax = minf(tmax, t2y)
		if tmin > tmax:
			return false
	return true


static func update_camera_cutaway(host: Node, delta: float, tank_pos: Vector3) -> void:
	if not is_instance_valid(host.world_root) or not host.world_root.has_meta("building_views"):
		return
	var views: Array = host.world_root.get_meta("building_views")
	var cam_xz := Vector2(host.camera.position.x, host.camera.position.z)
	var tank_xz := Vector2(tank_pos.x, tank_pos.z)
	var rate: float = minf(1.0, delta * 10.0)
	for bv in views:
		var aabb: Rect2 = bv["aabb"]
		var occludes: bool = float(bv["top_y"]) > tank_pos.y + 1.4 and seg_hits_rect2(cam_xz, tank_xz, aabb.grow(0.9))
		var target_alpha: float = 0.24 if occludes else 1.0
		var cur_alpha: float = lerpf(float(bv["alpha"]), target_alpha, rate)
		if absf(cur_alpha - float(bv["alpha"])) < 0.004 and absf(cur_alpha - target_alpha) < 0.01:
			cur_alpha = target_alpha
		if absf(cur_alpha - float(bv["alpha"])) < 0.001:
			continue
		bv["alpha"] = cur_alpha
		var wmat: StandardMaterial3D = bv["wmat"]
		var rmat: StandardMaterial3D = bv["rmat"]
		var use_alpha: bool = cur_alpha < 0.99
		wmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if use_alpha else BaseMaterial3D.TRANSPARENCY_DISABLED
		rmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA if use_alpha else BaseMaterial3D.TRANSPARENCY_DISABLED
		wmat.albedo_color.a = cur_alpha
		rmat.albedo_color.a = cur_alpha


static func set_scope(host: Node, enabled: bool) -> void:
	host.scope_active = enabled
	if not enabled:
		host.scope_pitch_offset = 0.0
	if is_instance_valid(host.scope_button):
		host.scope_button.set_pressed_no_signal(host.scope_active)
		host.scope_button.text = ""
		host.scope_button.modulate = Color(1.0, 0.96, 0.78, 1.0) if host.scope_active else Color(1.0, 1.0, 1.0, 0.92)
		var scope_ico: Control = host.scope_button.get_meta("icon_overlay", null) as Control
		if is_instance_valid(scope_ico):
			scope_ico.queue_redraw()
	host.SettingsStore.apply_hud_layout(host)
	if is_instance_valid(host.combat_overlay):
		host.combat_overlay.queue_redraw()


static func toggle_scope(host: Node) -> void:
	if not host.connected:
		return
	set_scope(host, not host.scope_active)
	host._play_sound("ui_click", 0.06 if host.scope_active else -0.04)


static func clear_controls(host: Node) -> void:
	if is_instance_valid(host.local_drive):
		host.local_drive.call("reset")
	if is_instance_valid(host.local_aim):
		host.local_aim.call("reset")
	if is_instance_valid(host.fire_button):
		host.fire_button.call("reset")
	host.free_look_touch_id = -1
	host.free_look_rmb = false
	host.free_look_offset = 0.0
	set_scope(host, false)
	host.scope_blend = 0.0
	host.scope_pitch_offset = 0.0
