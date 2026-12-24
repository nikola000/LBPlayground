extends SceneTree
## Automated Phone & PC UI geometry, real-touch clickability, scroll, modal-stability,
## and stick/minimap non-bleed-through verification across target resolutions.
##
## Run headless (CI / verify.ps1):
##   godot --headless --path . --script res://tests/ui_phone_checks.gd
##
## Run windowed with screenshot export (tools/ui_screens.ps1):
##   godot --path . --script res://tests/ui_phone_checks.gd -- --shots-dir=build/ui-shots

const BASE_W: float = 1280.0
const BASE_H: float = 720.0
const MIN_TOUCH_PX: float = 44.0
const EDGE_EPS: float = 1.5

const RESOLUTIONS: Array[Dictionary] = [
	{"name": "2400x1080_phone", "phys": Vector2i(2400, 1080), "mobile": true},
	{"name": "2340x1080_phone", "phys": Vector2i(2340, 1080), "mobile": true},
	{"name": "1600x720_phone", "phys": Vector2i(1600, 720), "mobile": true},
	{"name": "1920x1080_pc", "phys": Vector2i(1920, 1080), "mobile": false},
]

var checks_run: int = 0
var failures: Array[String] = []
var shots_dir: String = ""
var current_res_name: String = ""
var verbose: bool = false


static func logical_size_for(phys: Vector2i) -> Vector2i:
	var scale_w: float = float(phys.x) / BASE_W
	var scale_h: float = float(phys.y) / BASE_H
	var s: float = minf(scale_w, scale_h)
	return Vector2i(int(round(float(phys.x) / s)), int(round(float(phys.y) / s)))


func _check(ok: bool, msg: String) -> void:
	checks_run += 1
	if not ok:
		failures.append("[%s] %s" % [current_res_name, msg])


func _initialize() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--shots-dir="):
			shots_dir = arg.substr("--shots-dir=".length())
		elif arg == "--verbose":
			verbose = true
	Input.emulate_mouse_from_touch = true
	call_deferred("_run_all")


func _run_all() -> void:
	var prev_env: String = OS.get_environment("LBTANKS_MOBILE_UI")
	for cfg in RESOLUTIONS:
		current_res_name = str(cfg["name"])
		OS.set_environment("LBTANKS_MOBILE_UI", "1" if bool(cfg["mobile"]) else "0")
		var log_sz: Vector2i = logical_size_for(cfg["phys"])
		await _run_resolution(cfg, log_sz)
	OS.set_environment("LBTANKS_MOBILE_UI", prev_env)
	print("UI_PHONE_CHECKS=%d resolutions=%d failures=%s" % [checks_run, RESOLUTIONS.size(), failures])
	quit(0 if failures.is_empty() else 1)


func _wait_frames(n: int = 2) -> void:
	for _i in range(n):
		await process_frame


func _capture_shot(svp: SubViewport, screen_name: String) -> void:
	if shots_dir.is_empty():
		return
	await _wait_frames(2)
	var dir_path: String = shots_dir.path_join(current_res_name)
	DirAccess.make_dir_recursive_absolute(dir_path)
	var tex: ViewportTexture = svp.get_texture()
	if tex == null:
		return
	var img: Image = tex.get_image()
	if img != null and not img.is_empty():
		img.save_png(dir_path.path_join("%s.png" % screen_name))


func _send_touch_tap(svp: SubViewport, pos: Vector2, touch_id: int = 0) -> void:
	# Mirrors Android with Input.emulate_mouse_from_touch = true: raw ScreenTouch
	# drives VirtualStick & MinimapOverlay, while emulated MouseButton drives native
	# GUI controls (Button, HSlider, LineEdit).
	var p := InputEventScreenTouch.new()
	p.index = touch_id
	p.position = pos
	p.pressed = true
	svp.push_input(p)
	var mp := InputEventMouseButton.new()
	mp.device = InputEvent.DEVICE_ID_EMULATION
	mp.button_index = MOUSE_BUTTON_LEFT
	mp.position = pos
	mp.global_position = pos
	mp.pressed = true
	svp.push_input(mp)
	await process_frame
	var r := InputEventScreenTouch.new()
	r.index = touch_id
	r.position = pos
	r.pressed = false
	svp.push_input(r)
	var mr := InputEventMouseButton.new()
	mr.device = InputEvent.DEVICE_ID_EMULATION
	mr.button_index = MOUSE_BUTTON_LEFT
	mr.position = pos
	mr.global_position = pos
	mr.pressed = false
	svp.push_input(mr)
	await process_frame


func _ctrl_path(ctrl: Control) -> String:
	var lbl: String = ""
	if ctrl is Button:
		var t: String = (ctrl as Button).text.strip_edges().replace("\n", " ")
		if not t.is_empty():
			lbl = "('%s')" % t.left(28)
	return "%s%s" % [ctrl.name, lbl]


func _is_actually_visible(ctrl: Control) -> bool:
	if not is_instance_valid(ctrl) or not ctrl.is_visible_in_tree():
		return false
	var cur: Node = ctrl
	while cur != null:
		if cur is CanvasItem:
			var ci := cur as CanvasItem
			if ci.modulate.a <= 0.01:
				return false
		cur = cur.get_parent()
	return true


func _clipped_visible_rect(ctrl: Control, vp_rect: Rect2) -> Rect2:
	var r: Rect2 = ctrl.get_global_rect()
	var cur: Node = ctrl.get_parent()
	while cur != null:
		if cur is Control:
			var pc := cur as Control
			if pc.clip_contents:
				r = r.intersection(pc.get_global_rect())
		cur = cur.get_parent()
	return r.intersection(vp_rect)


func _collect_interactive(root_ctrl: Control, out: Array[Control]) -> void:
	if not is_instance_valid(root_ctrl) or not _is_actually_visible(root_ctrl):
		return
	if root_ctrl is BaseButton or root_ctrl is Range or root_ctrl is LineEdit:
		if root_ctrl is ProgressBar:
			pass
		else:
			out.append(root_ctrl)
			return
	for ch in root_ctrl.get_children():
		if ch is Control:
			_collect_interactive(ch as Control, out)


func _probe_button_tap(svp: SubViewport, btn: BaseButton, tap_pos: Vector2) -> bool:
	var saved_pressed_conns: Array[Dictionary] = []
	for c in btn.pressed.get_connections():
		saved_pressed_conns.append({"callable": c["callable"], "flags": c["flags"]})
		btn.pressed.disconnect(c["callable"])
	var saved_toggled_conns: Array[Dictionary] = []
	for c in btn.toggled.get_connections():
		saved_toggled_conns.append({"callable": c["callable"], "flags": c["flags"]})
		btn.toggled.disconnect(c["callable"])
	var was_pressed: bool = btn.button_pressed
	var hit := [false]
	var probe := func() -> void: hit[0] = true
	btn.pressed.connect(probe)
	await _send_touch_tap(svp, tap_pos, 0)
	btn.pressed.disconnect(probe)
	btn.button_pressed = was_pressed
	for sc in saved_pressed_conns:
		if sc["callable"].is_valid():
			btn.pressed.connect(sc["callable"], int(sc["flags"]))
	for sc in saved_toggled_conns:
		if sc["callable"].is_valid():
			btn.toggled.connect(sc["callable"], int(sc["flags"]))
	return hit[0]


func _probe_slider_drag(svp: SubViewport, slider: Range, rect: Rect2) -> bool:
	var saved_conns: Array[Dictionary] = []
	for c in slider.value_changed.get_connections():
		saved_conns.append({"callable": c["callable"], "flags": c["flags"]})
		slider.value_changed.disconnect(c["callable"])
	var saved_drag_conns: Array[Dictionary] = []
	if slider is Slider:
		for c in (slider as Slider).drag_ended.get_connections():
			saved_drag_conns.append({"callable": c["callable"], "flags": c["flags"]})
			(slider as Slider).drag_ended.disconnect(c["callable"])
	var orig_val: float = slider.value
	var changed := [false]
	var probe := func(_v: float) -> void: changed[0] = true
	slider.value_changed.connect(probe)
	var mid_y: float = rect.position.y + rect.size.y * 0.5
	var p_left := Vector2(rect.position.x + rect.size.x * 0.25, mid_y)
	var p_right := Vector2(rect.position.x + rect.size.x * 0.78, mid_y)
	var target: Vector2 = p_left if (slider.value > (slider.min_value + slider.max_value) * 0.5) else p_right
	await _send_touch_tap(svp, target, 0)
	if not changed[0]:
		var other: Vector2 = p_right if target == p_left else p_left
		await _send_touch_tap(svp, other, 0)
	slider.value_changed.disconnect(probe)
	slider.value = orig_val
	for sc in saved_conns:
		if sc["callable"].is_valid():
			slider.value_changed.connect(sc["callable"], int(sc["flags"]))
	if slider is Slider:
		for sc in saved_drag_conns:
			if sc["callable"].is_valid():
				(slider as Slider).drag_ended.connect(sc["callable"], int(sc["flags"]))
	return changed[0]


func _is_inside_scroll(ctrl: Control) -> bool:
	var p: Node = ctrl.get_parent()
	while p != null:
		if p is ScrollContainer:
			return true
		p = p.get_parent()
	return false


func _reset_sticks_and_minimap(game: Node) -> void:
	if is_instance_valid(game.local_drive) and game.local_drive.has_method("reset"):
		game.local_drive.call("reset")
	if is_instance_valid(game.local_aim) and game.local_aim.has_method("reset"):
		game.local_aim.call("reset")
	if is_instance_valid(game.minimap_overlay):
		game.minimap_overlay.visible = false


func _assert_no_stick_or_minimap_bleed(game: Node, context: String) -> void:
	var drive_tid: int = int(game.local_drive.get("touch_index")) if is_instance_valid(game.local_drive) else -1
	var aim_tid: int = int(game.local_aim.get("touch_index")) if is_instance_valid(game.local_aim) else -1
	var drive_val: Vector2 = game.local_drive.get("value") if is_instance_valid(game.local_drive) else Vector2.ZERO
	var aim_val: Vector2 = game.local_aim.get("value") if is_instance_valid(game.local_aim) else Vector2.ZERO
	var mini_open: bool = is_instance_valid(game.minimap_overlay) and game.minimap_overlay.visible
	_check(drive_tid == -1 and drive_val == Vector2.ZERO, "%s activated drive stick (tid=%d val=%s)" % [context, drive_tid, drive_val])
	_check(aim_tid == -1 and aim_val == Vector2.ZERO, "%s activated aim stick (tid=%d val=%s)" % [context, aim_tid, aim_val])
	_check(not mini_open, "%s opened expanded minimap unexpectedly" % context)


func _audit_container(svp: SubViewport, game: Node, root_ctrl: Control, screen_tag: String, check_bleed: bool = false, check_min_size: bool = true) -> void:
	await _wait_frames(2)
	var vp_rect := Rect2(Vector2.ZERO, svp.get_visible_rect().size)
	_check(_is_actually_visible(root_ctrl), "%s: root container not visible" % screen_tag)
	var ctrls: Array[Control] = []
	_collect_interactive(root_ctrl, ctrls)
	_check(ctrls.size() > 0, "%s: no visible interactive controls found" % screen_tag)

	for ctrl in ctrls:
		if ctrl is BaseButton and (ctrl as BaseButton).disabled:
			continue
		if ctrl is Range and not (ctrl as Range).editable if ctrl.has_method("is_editable") else false:
			continue
		var r: Rect2 = ctrl.get_global_rect()
		var in_scroll: bool = _is_inside_scroll(ctrl)
		if in_scroll:
			var vis: Rect2 = _clipped_visible_rect(ctrl, vp_rect)
			if vis.size.x < 10.0 or vis.size.y < 10.0:
				continue
		else:
			var in_bounds: bool = (
				r.position.x >= -EDGE_EPS
				and r.position.y >= -EDGE_EPS
				and (r.position.x + r.size.x) <= vp_rect.size.x + EDGE_EPS
				and (r.position.y + r.size.y) <= vp_rect.size.y + EDGE_EPS
			)
			_check(in_bounds, "%s: %s out of screen bounds rect=%s vp=%s" % [screen_tag, _ctrl_path(ctrl), r, vp_rect.size])

		if check_min_size and (ctrl is BaseButton):
			var size_ok: bool = (r.size.x + 0.5 >= MIN_TOUCH_PX and r.size.y + 0.5 >= MIN_TOUCH_PX)
			_check(size_ok, "%s: %s touch target too small (%dx%d < %d)" % [screen_tag, _ctrl_path(ctrl), int(round(r.size.x)), int(round(r.size.y)), int(MIN_TOUCH_PX)])

		var tap_rect: Rect2 = _clipped_visible_rect(ctrl, vp_rect)
		if tap_rect.size.x < 4.0 or tap_rect.size.y < 4.0:
			continue
		var center: Vector2 = tap_rect.get_center()
		if check_bleed:
			_reset_sticks_and_minimap(game)
		if ctrl is BaseButton:
			var hit: bool = await _probe_button_tap(svp, ctrl as BaseButton, center)
			_check(hit, "%s: real touch tap did NOT hit %s at %s (rect=%s)" % [screen_tag, _ctrl_path(ctrl), center, r])
		elif ctrl is Range:
			var moved: bool = await _probe_slider_drag(svp, ctrl as Range, tap_rect)
			_check(moved, "%s: real touch drag did NOT move slider %s at %s" % [screen_tag, _ctrl_path(ctrl), tap_rect])
		elif ctrl is LineEdit:
			var le := ctrl as LineEdit
			le.release_focus()
			await _send_touch_tap(svp, center, 0)
			_check(le.has_focus(), "%s: real touch tap did NOT focus LineEdit %s at %s" % [screen_tag, _ctrl_path(ctrl), center])
			le.release_focus()
		if check_bleed:
			_assert_no_stick_or_minimap_bleed(game, "%s tap on %s" % [screen_tag, _ctrl_path(ctrl)])


func _audit_modal_bleed_over_hud(svp: SubViewport, game: Node, modal_tag: String) -> void:
	# While a blocking modal is open over the live HUD, tapping directly where the sticks
	# and minimap sit underneath must NEVER activate drive stick, aim stick, or minimap.
	var probe_points: Array[Dictionary] = []
	if is_instance_valid(game.local_drive) and game.local_drive.visible:
		probe_points.append({"name": "over_drive_stick", "pos": game.local_drive.get_global_rect().get_center()})
	if is_instance_valid(game.local_aim) and game.local_aim.visible:
		probe_points.append({"name": "over_aim_stick", "pos": game.local_aim.get_global_rect().get_center()})
	if is_instance_valid(game.minimap) and game.minimap.visible:
		probe_points.append({"name": "over_minimap", "pos": game.minimap.get_global_rect().get_center()})
	for pp in probe_points:
		_reset_sticks_and_minimap(game)
		var p := InputEventScreenTouch.new()
		p.index = 2
		p.position = pp["pos"]
		p.pressed = true
		svp.push_input(p)
		await process_frame
		var d := InputEventScreenDrag.new()
		d.index = 2
		d.position = pp["pos"] + Vector2(36.0, -24.0)
		d.relative = Vector2(36.0, -24.0)
		svp.push_input(d)
		await process_frame
		_assert_no_stick_or_minimap_bleed(game, "%s bleed-check %s" % [modal_tag, pp["name"]])
		var r := InputEventScreenTouch.new()
		r.index = 2
		r.position = pp["pos"] + Vector2(36.0, -24.0)
		r.pressed = false
		svp.push_input(r)
		await process_frame


func _audit_scroll_container(svp: SubViewport, sc: ScrollContainer, bottom_btn: BaseButton, tag: String) -> void:
	await _wait_frames(2)
	_check(sc.vertical_scroll_mode != ScrollContainer.SCROLL_MODE_DISABLED, "%s: vertical scroll is disabled" % tag)
	var content: Control = sc.get_child(0) as Control if sc.get_child_count() > 0 else null
	_check(content != null, "%s: ScrollContainer has no child" % tag)
	if content == null:
		return
	_check(content.size.y > sc.size.y + 4.0, "%s: expected overflowing content (%f <= %f)" % [tag, content.size.y, sc.size.y])

	# Verify no child PanelContainer/Button inside ScrollContainer swallows Android touch drag
	# with MOUSE_FILTER_STOP (must be PASS or IGNORE so touch drag bubbles to ScrollContainer).
	var bad_filters: Array[String] = []
	var queue: Array[Node] = [content]
	while not queue.is_empty():
		var cur: Node = queue.pop_front()
		if cur is Control:
			var c := cur as Control
			if c.is_visible_in_tree() and (c is PanelContainer or c is BaseButton):
				if c.mouse_filter == Control.MOUSE_FILTER_STOP:
					bad_filters.append(_ctrl_path(c))
		for ch in cur.get_children():
			queue.append(ch)
	_check(bad_filters.is_empty(), "%s: children inside ScrollContainer have MOUSE_FILTER_STOP (blocks phone drag scroll): %s" % [tag, bad_filters.slice(0, 4)])

	# Send real PanGesture at ScrollContainer center to verify nothing occludes scrolling
	sc.scroll_vertical = 0
	await _wait_frames(1)
	var sc_rect: Rect2 = sc.get_global_rect()
	var sc_center: Vector2 = sc_rect.get_center()
	for _step in range(8):
		var pg := InputEventPanGesture.new()
		pg.position = sc_center
		pg.delta = Vector2(0.0, 4.0)
		svp.push_input(pg)
		await process_frame
	_check(sc.scroll_vertical > 0, "%s: pan scroll did not advance scroll_vertical (still %d)" % [tag, sc.scroll_vertical])

	# Scroll to bottom and verify bottom_btn becomes visible & receives a real touch tap
	var max_scroll: int = maxi(0, int(ceil(content.size.y - sc.size.y)))
	sc.scroll_vertical = max_scroll
	await _wait_frames(2)
	if is_instance_valid(bottom_btn) and bottom_btn.is_visible_in_tree() and not bottom_btn.disabled:
		var vp_rect := Rect2(Vector2.ZERO, svp.get_visible_rect().size)
		var b_rect: Rect2 = _clipped_visible_rect(bottom_btn, vp_rect)
		_check(b_rect.size.x >= 20.0 and b_rect.size.y >= 20.0, "%s: bottom button still clipped after scrolling to bottom (%s)" % [tag, b_rect])
		if b_rect.size.x >= 20.0 and b_rect.size.y >= 20.0:
			var hit: bool = await _probe_button_tap(svp, bottom_btn, b_rect.get_center())
			_check(hit, "%s: real touch tap failed on bottom scrolled button %s" % [tag, _ctrl_path(bottom_btn)])


func _find_scroll_in(node: Node) -> ScrollContainer:
	if node is ScrollContainer:
		return node as ScrollContainer
	for ch in node.get_children():
		var found: ScrollContainer = _find_scroll_in(ch)
		if found != null:
			return found
	return null


func _make_mock_player_entry(pid: int, p_name: String, cls: int, team: int, hp: int, kills: int, deaths: int, dmg: int) -> Array:
	var e: Array = []
	e.resize(26)
	e[0] = Vector2(float((pid % 4) - 2) * 8.0, float((pid / 4) - 1) * 8.0)
	e[1] = 0.0
	e[2] = 0.0
	e[3] = hp
	e[4] = kills
	e[5] = deaths
	e[6] = pid % 10
	e[7] = 0.0
	e[8] = 0.0
	e[9] = 1
	e[10] = 0.0
	e[11] = 0.0
	e[12] = 0.0
	e[13] = 0
	e[14] = 0.0
	e[15] = 0
	e[16] = 0
	e[17] = 0
	e[18] = p_name
	e[19] = team
	e[20] = 1
	e[21] = 0
	e[22] = 0
	e[23] = dmg
	e[24] = cls
	e[25] = 0.0
	return e


func _populate_mock_match_state(game: Node, phase: String, mode: String, player_count: int, local_hp: int = 100) -> void:
	var my_id: int = game.multiplayer.get_unique_id()
	game.connected = true
	game.menu_panel.visible = false
	game.hud.visible = true
	game.targets.clear()
	var ready_list: Array = [my_id]
	for i in range(player_count):
		var pid: int = my_id if i == 0 else (100 + i)
		var hp_val: int = local_hp if i == 0 else 100
		var tm: int = (i % 2) + 1 if game.ModeSystem.is_team_mode(mode) else 0
		game.targets[pid] = _make_mock_player_entry(pid, "Player%d" % (i + 1), i % 5, tm, hp_val, maxi(0, 6 - i), i % 3, (7 - i) * 90)
	var players_snap: Dictionary = game.targets.duplicate(true)
	game.current_result = {
		"p": players_snap,
		"lobby": phase == "lobby",
		"active": phase == "playing",
		"finished": phase == "finished",
		"time": 180.0,
		"mode": mode,
		"host": my_id,
		"code": "TEST",
		"priv": false,
		"humans": player_count,
		"bots": 0,
		"bdiff": 2,
		"fbot": false,
		"pfreq": "normal",
		"mlen": "normal",
		"wrule": "score",
		"crule": "all",
		"ff": false,
		"sd": true,
		"tod": 0,
		"mmap": true,
		"lay": "std",
		"rpad": false,
		"tc": 2 if game.ModeSystem.is_team_mode(mode) else 0,
		"tcol": [0, 1, 2, 3],
		"tlim": 300,
		"tkill": 10,
		"ready": ready_list,
		"round": 1,
		"winner": my_id if phase == "finished" else 0,
		"rematch": [],
		"sswap": [],
		"prep_t": 0.0,
	}
	if mode == "forge":
		game.forge_states[my_id] = [3, [0, 0, 0, 0, 0, 0], 0, 0, 100]
	game.HudBuilder.update_hud(game)
	if game.has_method("_sync_stick_input_lock"):
		game._sync_stick_input_lock()


func _run_resolution(cfg: Dictionary, log_sz: Vector2i) -> void:
	var is_mob: bool = bool(cfg["mobile"])
	var svp := SubViewport.new()
	svp.size = log_sz
	svp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	svp.gui_disable_input = false
	svp.handle_input_locally = true
	root.add_child(svp)

	var game: Node = load("res://scenes/main.tscn").instantiate()
	svp.add_child(game)
	await _wait_frames(3)
	if is_instance_valid(game.loading_overlay):
		game.loading_overlay.visible = false
	game._update_safe_area()
	await _wait_frames(2)

	# 0. Built-in negative canary check: prove an occluding panel causes tap detection to FAIL
	var canary_btn: Button = game.connect_btn
	var blocker := ColorRect.new()
	blocker.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	blocker.mouse_filter = Control.MOUSE_FILTER_STOP
	blocker.z_index = 200
	game.menu_panel.get_parent().add_child(blocker)
	await _wait_frames(2)
	var blocked_hit: bool = await _probe_button_tap(svp, canary_btn, canary_btn.get_global_rect().get_center())
	_check(not blocked_hit, "CANARY: occluded button should NOT have received touch tap")
	blocker.queue_free()
	await _wait_frames(2)
	var clear_hit: bool = await _probe_button_tap(svp, canary_btn, canary_btn.get_global_rect().get_center())
	_check(clear_hit, "CANARY: unoccluded connect_btn should receive touch tap")

	# 1. MAIN MENU (Home)
	await _audit_container(svp, game, game.menu_panel, "main_menu", false, is_mob)
	await _capture_shot(svp, "01_main_menu")

	if is_mob:
		_check(not is_instance_valid(game.mobile_code_sheet), "main_menu: mobile_code_sheet should be removed (unified into rooms_panel)")
		if is_instance_valid(game.browse_rooms_btn) and game.browse_rooms_btn.has_meta("btn_label"):
			var jr_lbl: Label = game.browse_rooms_btn.get_meta("btn_label")
			_check(is_instance_valid(jr_lbl) and jr_lbl.text == "JOIN ROOM", "main_menu: browse_rooms_btn should be labeled JOIN ROOM")
		var hero_stats_pill: Control = game.menu_panel.find_child("HeroStatsPill", true, false) as Control
		_check(hero_stats_pill != null, "main_menu: HeroStatsPill should exist")
		var stats_y_home: float = hero_stats_pill.get_global_rect().position.y if hero_stats_pill != null else -1.0
		# Mobile Loadout Drawer (normal mode)
		game._open_mobile_drawer(game.mobile_loadout_sheet)
		await _audit_container(svp, game, game.mobile_loadout_sheet, "mobile_loadout_drawer", false, is_mob)
		var stats_y_norm: float = hero_stats_pill.get_global_rect().position.y if hero_stats_pill != null else -1.0
		_check(absf(stats_y_norm - stats_y_home) <= 1.5, "mobile_loadout_drawer: HeroStatsPill Y shifted from home (%.1f -> %.1f)" % [stats_y_home, stats_y_norm])
		# Mobile Loadout Drawer (DEV mode = 9 tanks must not shift HeroStatsPill Y)
		game.dev_mode_enabled = true
		game._apply_settings()
		await _wait_frames(2)
		var stats_y_dev: float = hero_stats_pill.get_global_rect().position.y if hero_stats_pill != null else -1.0
		_check(absf(stats_y_dev - stats_y_norm) <= 1.5, "mobile_loadout_drawer: HeroStatsPill Y shifted in DEV mode (%.1f -> %.1f)" % [stats_y_norm, stats_y_dev])
		game.dev_mode_enabled = false
		game._apply_settings()
		await _wait_frames(2)
		await _capture_shot(svp, "02_mobile_loadout")
		# Mobile Match Setup Drawer
		game._open_mobile_drawer(game.mobile_match_sheet)
		await _audit_container(svp, game, game.mobile_match_sheet, "mobile_match_drawer", false, is_mob)
		await _capture_shot(svp, "03_mobile_match")
		game._close_mobile_sheets()
		# Profile Modal (+ Nickname edit)
		if is_instance_valid(game.profile_modal):
			game._open_profile_modal()
			_check(is_instance_valid(game.name_field) and game.profile_modal.is_ancestor_of(game.name_field), "profile_modal: name_field should live inside profile_modal")
			await _audit_container(svp, game, game.profile_modal, "profile_modal", false, is_mob)
			var prev_name: String = game.player_name
			game.name_field.text = "Commander"
			game._save_player_name_from_field(false)
			_check(game.player_name == "Commander", "profile_modal: saving name updates player_name")
			if is_instance_valid(game.profile_badge_btn) and game.profile_badge_btn.has_meta("btn_label"):
				var pbl: Label = game.profile_badge_btn.get_meta("btn_label")
				_check(is_instance_valid(pbl) and "COMMANDER" in pbl.text, "profile_modal: profile_badge_btn reflects updated name")
			game.name_field.text = prev_name
			game._save_player_name_from_field(false)
			await _capture_shot(svp, "05_profile")
			game._close_profile_modal()

	# 1b. FIRST-LAUNCH WELCOME MODAL (Nickname + BASIC/ADVANCED controls + Tutorial)
	if is_instance_valid(game.tutorial_offer_panel):
		var prev_sep_fire: bool = game.separate_fire_button
		var prev_onb: bool = game.onboarding_seen
		var prev_pname: String = game.player_name
		game.TutorialController.open_offer(game)
		await _audit_container(svp, game, game.tutorial_offer_panel, "welcome_modal", false, is_mob)
		game.TutorialController.set_welcome_controls(game, true)
		_check(game.separate_fire_button == true, "welcome_modal: ADVANCED preset sets separate_fire_button=true")
		game.TutorialController.set_welcome_controls(game, false)
		_check(game.separate_fire_button == false, "welcome_modal: BASIC preset sets separate_fire_button=false")
		if is_instance_valid(game.welcome_name_field):
			game.welcome_name_field.text = "Rookie"
		game.TutorialController.skip_tutorial(game)
		_check(not game.tutorial_offer_panel.visible, "welcome_modal: SKIP TO MENU hides modal")
		_check(game.player_name == "Rookie", "welcome_modal: SKIP TO MENU saves entered nickname")
		game.player_name = prev_pname
		if is_instance_valid(game.name_field):
			game.name_field.text = prev_pname
		game.separate_fire_button = prev_sep_fire
		game.onboarding_seen = prev_onb
		game._apply_settings()
		game._refresh_profile_ui()

	# 2. MODE PICKER + PREVIEW (from Main Menu) + size stability check
	game._open_mode_picker()
	await _wait_frames(2)
	await _audit_container(svp, game, game.mode_picker_modal, "mode_picker_menu", false, is_mob)
	await _capture_shot(svp, "06_mode_picker")
	var mp_panel: Control = game.mode_picker_modal.get_child(0) as Control if game.mode_picker_modal.get_child_count() > 0 else game.mode_picker_modal
	var mp_size_0: Vector2 = mp_panel.get_global_rect().size
	for mid in game.ModeSystem.available_modes(game.dev_mode_enabled):
		game._preview_mode_picker(mid)
		await _wait_frames(1)
		var cur_sz: Vector2 = mp_panel.get_global_rect().size
		_check(cur_sz.distance_to(mp_size_0) <= 1.5, "mode_picker_modal size jittered on mode '%s': %s vs %s" % [mid, cur_sz, mp_size_0])
	game._close_mode_picker()

	# 3. CLASS PICKER MODAL
	game._open_class_picker()
	await _audit_container(svp, game, game.class_picker_modal, "class_picker_modal", false, is_mob)
	await _capture_shot(svp, "07_class_picker")
	game._close_class_picker()

	# 4. UNIFIED JOIN ROOM MODAL (4-digit code + 8 public rooms ScrollContainer)
	game.rooms_panel.visible = true
	_check(is_instance_valid(game.room_code_field) and game.rooms_panel.is_ancestor_of(game.room_code_field), "rooms_browser: room_code_field should live inside unified rooms_panel")
	_check(is_instance_valid(game.join_code_btn) and game.rooms_panel.is_ancestor_of(game.join_code_btn), "rooms_browser: join_code_btn should live inside unified rooms_panel")
	var mock_rooms: Array = []
	for ri in range(8):
		mock_rooms.append({
			"code": "RM0%d" % (ri + 1),
			"mode": "ffa" if ri % 2 == 0 else "tdm",
			"humans": 2,
			"bots": 1,
			"max": 8,
			"host": "Tester%d" % (ri + 1),
			"tod": ri % 3,
			"bdiff": 2,
		})
	game.HudBuilder.populate_rooms_list(game, mock_rooms)
	await _wait_frames(2)
	await _audit_container(svp, game, game.rooms_panel, "rooms_browser", false, is_mob)
	var rooms_sc: ScrollContainer = _find_scroll_in(game.rooms_panel)
	if rooms_sc != null and game.rooms_list_box.get_child_count() > 0:
		var last_row: Node = game.rooms_list_box.get_child(game.rooms_list_box.get_child_count() - 1)
		var last_btns: Array[Control] = []
		_collect_interactive(last_row as Control, last_btns)
		var bottom_btn: BaseButton = last_btns[0] as BaseButton if not last_btns.is_empty() and last_btns[0] is BaseButton else null
		await _audit_scroll_container(svp, rooms_sc, bottom_btn, "rooms_browser_scroll")
	await _capture_shot(svp, "08_rooms_browser")
	game.rooms_panel.visible = false

	# 5. TANK STATS & HOW TO PLAY MODALS
	game._open_tank_stats()
	await _audit_container(svp, game, game.tank_stats_panel, "tank_stats_modal", false, is_mob)
	await _capture_shot(svp, "09_tank_stats")
	game._close_tank_stats()

	game._open_how_to_play()
	await _audit_container(svp, game, game.how_to_play_panel, "how_to_play_modal", false, is_mob)
	await _capture_shot(svp, "10_how_to_play")
	game._close_how_to_play()

	# 6. SETTINGS MODAL — all 3 tabs (GUIDE, GAMEPLAY, DISPLAY)
	game._open_menu_settings()
	_check(game.settings_tab_btns.size() >= 3 and game.settings_tab_btns[0].text == "GUIDE", "settings: tab 0 should be named GUIDE")
	_check(not game.dev_mode_enabled, "settings: expected dev_mode_enabled=false for default check")
	if not game.dev_mode_enabled:
		_check(is_instance_valid(game.camera_mode_btn) and not game.camera_mode_btn.visible, "settings: camera_mode_btn should be hidden outside DEV mode")
		_check(is_instance_valid(game.deadzone_btn) and not game.deadzone_btn.visible, "settings: deadzone_btn should be hidden outside DEV mode")
	for ti in range(game.settings_tab_btns.size()):
		game._select_settings_tab(ti)
		await _audit_container(svp, game, game.settings_panel, "settings_tab_%d" % ti, false, is_mob)
		await _capture_shot(svp, "11_settings_tab_%d" % ti)
	game._close_settings_panel()

	# 7. LOBBY — all 3 tabs + 8-player scroll + size stability + no stick/minimap bleed
	_populate_mock_match_state(game, "lobby", "tdm", 7)
	# Include a bot entry (8 total participants) so bot KICK + color team buttons are audited across all resolutions
	var bot_mock: Array = _make_mock_player_entry(-1, "BOT Alpha", 1, 2, 100, 1, 0, 120)
	bot_mock[22] = 2
	game.targets[-1] = bot_mock
	game.current_result["p"] = game.targets.duplicate(true)
	game.current_result["bots"] = 1
	game.current_result["tc"] = 4
	game.current_result["tcol"] = [1, 2, 0, 3]
	game.current_result["mlen"] = "3m"
	game.current_result["pfreq"] = "high"
	game.current_result["rpad"] = true
	game.current_result["lay"] = 2
	game._update_hud()
	if is_mob:
		game.local_drive.visible = true
		game.local_aim.visible = true
	await _wait_frames(2)
	_check(is_instance_valid(game.lobby_close_btn) and not game.lobby_close_btn.visible, "lobby: CLOSE (✕) button must stay hidden during pre-match lobby phase")
	var found_bot_kick: bool = false
	var found_four_team_btns: bool = false
	for rd_p3 in game.lobby_roster_rows:
		if int(rd_p3.get("pid", 0)) == -1:
			found_bot_kick = (rd_p3["kick_btn"] as Button).visible
			var v_tb: int = 0
			for tb_p3 in rd_p3["team_btns"]:
				if (tb_p3 as Button).visible:
					v_tb += 1
			found_four_team_btns = (v_tb == 4)
	_check(found_bot_kick, "lobby: host must see KICK button on bot roster row")
	_check(found_four_team_btns, "lobby: 4-team TDM must show all 4 color team buttons per roster row")
	var lobby_sz_0: Vector2 = game.lobby_panel.get_global_rect().size
	for ti in range(game.lobby_tab_btns.size()):
		game._set_lobby_tab(ti)
		await _wait_frames(2)
		var lsz: Vector2 = game.lobby_panel.get_global_rect().size
		_check(lsz.distance_to(lobby_sz_0) <= 1.5, "lobby_panel size changed on tab %d: %s vs %s" % [ti, lsz, lobby_sz_0])
		if ti == 1:
			var turbo_green: bool = false
			for pb_ui in game.lobby_preset_btns:
				if str(pb_ui.get_meta("preset_id", "")) == "turbo":
					turbo_green = (str(pb_ui.get_meta("active_style", "")) == "btn_green") and ("✓" in pb_ui.text)
			_check(turbo_green, "lobby_tab_1: TURBO CHAOS preset should be highlighted green with checkmark")
		await _audit_container(svp, game, game.lobby_panel, "lobby_tab_%d" % ti, true, is_mob)
		await _capture_shot(svp, "12_lobby_tab_%d" % ti)
	# Lobby 8-player roster ScrollContainer check (Tab 0)
	game._set_lobby_tab(0)
	await _wait_frames(2)
	var roster_sc: ScrollContainer = _find_scroll_in(game.lobby_tab_pages[0])
	if roster_sc != null and game.lobby_roster_rows.size() >= 8:
		var last_rdict: Dictionary = game.lobby_roster_rows[7]
		var last_rbtn: BaseButton = last_rdict.get("team_btn", null) as BaseButton
		if last_rbtn == null or not last_rbtn.visible:
			last_rbtn = last_rdict.get("kick_btn", null) as BaseButton
		await _audit_scroll_container(svp, roster_sc, last_rbtn, "lobby_roster_scroll")
	# Lobby size stability across modes (ffa, tdm, forge, ctf, lts)
	for m_chk in ["ffa", "tdm", "forge", "ctf", "lts"]:
		_populate_mock_match_state(game, "lobby", m_chk, 6)
		await _wait_frames(2)
		var m_sz: Vector2 = game.lobby_panel.get_global_rect().size
		_check(m_sz.distance_to(lobby_sz_0) <= 1.5, "lobby_panel size jittered for mode '%s': %s vs %s" % [m_chk, m_sz, lobby_sz_0])
	# Lobby bleed-through check over underlying sticks & minimap
	await _audit_modal_bleed_over_hud(svp, game, "lobby_panel")
	# Functional tap check: tapping CHANGE MODE button in Lobby really opens mode_picker_modal
	game._set_lobby_tab(0)
	await _wait_frames(1)
	await _send_touch_tap(svp, game.lobby_mode_btn.get_global_rect().get_center(), 0)
	await _wait_frames(2)
	_check(game.mode_picker_modal.visible, "lobby: real touch tap on CHANGE MODE did not open mode_picker_modal")
	await _audit_container(svp, game, game.mode_picker_modal, "lobby_mode_picker", true, is_mob)
	game._close_mode_picker()

	# 8. IN-MATCH HUD (Playing — Forge mode so upgrade button + all HUD controls visible)
	_populate_mock_match_state(game, "playing", "forge", 4, 100)
	if is_mob:
		game.local_drive.visible = true
		game.local_aim.visible = true
	await _wait_frames(2)
	_check(not is_instance_valid(game.solo_practice_bar) or not game.solo_practice_bar.visible, "in_match_hud: solo_practice_bar should be removed/hidden")
	# Verify TOP-LEFT minimap clears TopHudPanel / connection_label
	var prev_mm_pos: int = game.minimap_pos_idx
	game.minimap_pos_idx = 0
	var top_hud: Control = game.hud_safe.get_node_or_null("TopHudPanel") as Control
	var prev_conn_vis: bool = game.connection_label.visible if is_instance_valid(game.connection_label) else false
	if is_instance_valid(game.connection_label):
		game.connection_label.visible = true
	await _wait_frames(1)
	game.SettingsStore.apply_hud_layout(game)
	await _wait_frames(1)
	if top_hud != null and is_instance_valid(game.minimap):
		_check(not top_hud.get_global_rect().intersects(game.minimap.get_global_rect()), "in_match_hud: TOP-LEFT minimap overlaps TopHudPanel/connection_label (%s vs %s)" % [game.minimap.get_global_rect(), top_hud.get_global_rect()])
	if is_instance_valid(game.connection_label):
		game.connection_label.visible = prev_conn_vis
	game.minimap_pos_idx = prev_mm_pos
	game.SettingsStore.apply_hud_layout(game)
	await _wait_frames(1)
	var hud_btns: Array[Control] = [
		game.hud_menu_btn, game.dash_button, game.scope_button, game.chat_button, game.forge_upgrade_btn
	]
	for hb in hud_btns:
		if is_instance_valid(hb) and _is_actually_visible(hb):
			var hr: Rect2 = hb.get_global_rect()
			var vp_rect := Rect2(Vector2.ZERO, svp.get_visible_rect().size)
			_check(hr.position.x >= -EDGE_EPS and hr.position.y >= -EDGE_EPS and hr.end.x <= vp_rect.size.x + EDGE_EPS and hr.end.y <= vp_rect.size.y + EDGE_EPS, "in_match_hud: %s out of bounds %s" % [_ctrl_path(hb), hr])
			if is_mob:
				_check(hr.size.x + 0.5 >= MIN_TOUCH_PX and hr.size.y + 0.5 >= MIN_TOUCH_PX, "in_match_hud: %s touch target too small (%dx%d)" % [_ctrl_path(hb), int(round(hr.size.x)), int(round(hr.size.y))])
			_reset_sticks_and_minimap(game)
			var ok_hb: bool = await _probe_button_tap(svp, hb as BaseButton, hr.get_center())
			_check(ok_hb, "in_match_hud: real touch tap failed on %s" % _ctrl_path(hb))
			_assert_no_stick_or_minimap_bleed(game, "in_match_hud tap on %s" % _ctrl_path(hb))
	# Also verify circular separate Fire button bounds & size when enabled on mobile
	if is_mob and is_instance_valid(game.fire_button):
		game.separate_fire_button = true
		game.SettingsStore.apply_hud_layout(game)
		await _wait_frames(1)
		_check(game.fire_button.visible, "in_match_hud: fire_button visible when separate_fire_button=true")
		var fr: Rect2 = game.fire_button.get_global_rect()
		var vp_rect_f := Rect2(Vector2.ZERO, svp.get_visible_rect().size)
		_check(fr.position.x >= -EDGE_EPS and fr.position.y >= -EDGE_EPS and fr.end.x <= vp_rect_f.size.x + EDGE_EPS and fr.end.y <= vp_rect_f.size.y + EDGE_EPS, "in_match_hud: fire_button out of bounds %s" % fr)
		_check(fr.size.x + 0.5 >= MIN_TOUCH_PX and fr.size.y + 0.5 >= MIN_TOUCH_PX and absf(fr.size.x - fr.size.y) <= 1.0, "in_match_hud: fire_button circular touch target valid (%dx%d)" % [int(round(fr.size.x)), int(round(fr.size.y))])
		game.separate_fire_button = false
		game.SettingsStore.apply_hud_layout(game)
	await _capture_shot(svp, "13_in_match_hud")

	# 9. HAMBURGER MENU (functional tap on hud_menu_btn) + ACTIVE-MATCH LOBBY CLOSE (✕)
	await _send_touch_tap(svp, game.hud_menu_btn.get_global_rect().get_center(), 0)
	await _wait_frames(2)
	_check(game.hud_menu_panel.visible, "real touch tap on hud_menu_btn did not open hud_menu_panel")
	await _audit_container(svp, game, game.hud_menu_panel, "hud_menu_panel", true, is_mob)
	await _audit_modal_bleed_over_hud(svp, game, "hud_menu_panel")
	await _capture_shot(svp, "14_hud_menu")
	game._request_open_lobby()
	await _wait_frames(2)
	_check(game.lobby_panel.visible and game.lobby_close_btn.visible, "active_match_lobby: opening Lobby mid-match must show CLOSE (✕) button")
	await _audit_container(svp, game, game.lobby_panel, "lobby_active_match_overlay", true, is_mob)
	await _send_touch_tap(svp, game.lobby_close_btn.get_global_rect().get_center(), 0)
	await _wait_frames(2)
	_check(not game.lobby_panel.visible and game.connected, "active_match_lobby: real touch tap on CLOSE (✕) must close Lobby without leaving room")
	game._close_hud_menu()

	# 10. TANK FORGE PICKER DRAWER
	game._toggle_forge_drawer()
	await _wait_frames(2)
	_check(game.forge_drawer.visible, "forge_drawer did not open")
	await _audit_container(svp, game, game.forge_drawer, "forge_drawer", true, is_mob)
	await _capture_shot(svp, "15_forge_drawer")
	game._toggle_forge_drawer()

	# 11. DEV UNLOCK MODAL & LEAVE CONFIRM DIALOG
	game._open_dev_unlock_modal()
	await _audit_container(svp, game, game.dev_unlock_modal, "dev_unlock_modal", true, is_mob)
	await _audit_modal_bleed_over_hud(svp, game, "dev_unlock_modal")
	await _capture_shot(svp, "16_dev_unlock")
	game._close_dev_unlock_modal()

	game.leave_confirm_panel.visible = true
	game._sync_stick_input_lock()
	await _audit_container(svp, game, game.leave_confirm_panel, "leave_confirm_dialog", true, is_mob)
	await _audit_modal_bleed_over_hud(svp, game, "leave_confirm_dialog")
	await _capture_shot(svp, "17_leave_confirm")
	game.leave_confirm_panel.visible = false
	game._sync_stick_input_lock()

	# 12. DEATH RECAP + RESPAWN CLASS BAR + SPECTATOR BAR
	game.killed_by_event(101, "Marko", 3, 48, 22)
	_populate_mock_match_state(game, "playing", "ffa", 4, 0)
	if is_mob:
		game.local_drive.visible = true
		game.local_aim.visible = true
	await _wait_frames(2)
	_check(game.killer_banner.visible, "death_state: killer_banner should be visible when dead")
	if game.killer_banner.visible:
		var kbr: Rect2 = game.killer_banner.get_global_rect()
		var vp_rect := Rect2(Vector2.ZERO, svp.get_visible_rect().size)
		_check(kbr.position.x >= -EDGE_EPS and kbr.position.y >= -EDGE_EPS and kbr.end.x <= vp_rect.size.x + EDGE_EPS and kbr.end.y <= vp_rect.size.y + EDGE_EPS, "death_state: killer_banner out of bounds %s" % kbr)
	await _audit_container(svp, game, game.death_change_tank_btn, "death_change_tank_btn", true, is_mob)
	await _audit_container(svp, game, game.spectate_bar, "spectate_bar", true, is_mob)
	if game.killer_banner.visible and game.death_change_tank_btn.visible:
		_check(not game.killer_banner.get_global_rect().intersects(game.death_change_tank_btn.get_global_rect()), "death_state: killer_banner overlaps death_change_tank_btn (%s vs %s)" % [game.killer_banner.get_global_rect(), game.death_change_tank_btn.get_global_rect()])
	if game.death_change_tank_btn.visible and game.spectate_bar.visible:
		_check(not game.death_change_tank_btn.get_global_rect().intersects(game.spectate_bar.get_global_rect()), "death_state: death_change_tank_btn overlaps spectate_bar (%s vs %s)" % [game.death_change_tank_btn.get_global_rect(), game.spectate_bar.get_global_rect()])
	await _capture_shot(svp, "18_death_spectate")

	# 13. RECONNECT OVERLAY
	game.reconnect_overlay.visible = true
	if is_instance_valid(game.reconnect_status_label):
		game.reconnect_status_label.text = "Reconnecting to #TEST... 85s left"
	game._sync_stick_input_lock()
	await _audit_container(svp, game, game.reconnect_overlay, "reconnect_overlay", true, is_mob)
	await _audit_modal_bleed_over_hud(svp, game, "reconnect_overlay")
	await _capture_shot(svp, "19_reconnect_overlay")
	game.reconnect_overlay.visible = false

	# 13b. COLD-START RECONNECT PROMPT
	game.reconnect_prompt_room_code = "4829"
	if is_instance_valid(game.reconnect_prompt_label):
		game.reconnect_prompt_label.text = "You were recently in Room #4829 (85s left).\nDo you want to reconnect?"
	game.reconnect_prompt_overlay.visible = true
	game._sync_stick_input_lock()
	await _audit_container(svp, game, game.reconnect_prompt_overlay, "reconnect_prompt_overlay", true, is_mob)
	await _audit_modal_bleed_over_hud(svp, game, "reconnect_prompt_overlay")
	game.reconnect_prompt_overlay.visible = false
	game.reconnect_prompt_room_code = ""
	game._sync_stick_input_lock()

	# 14. END-OF-MATCH / REMATCH PANEL
	_populate_mock_match_state(game, "finished", "ffa", 4, 100)
	await _audit_container(svp, game, game.end_panel, "end_panel", true, is_mob)
	await _audit_modal_bleed_over_hud(svp, game, "end_panel")
	await _capture_shot(svp, "20_end_panel")

	svp.queue_free()
	await _wait_frames(2)
