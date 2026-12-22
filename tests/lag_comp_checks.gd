extends SceneTree
## Sprint 04 P6: lag compensation checks.
##  - pure helpers (history ring, sampling, rewind/forward caps, vt validation)
##  - real server combat (main.tscn as dedicated host, real map): a shot that hits a
##    laterally moving target IN THE CLIENT'S VIEW at 120 ms RTT registers on the server;
##    the same shot without lag comp misses; at 400 ms RTT (beyond caps) it misses;
##    walls stop shells even with maximum rewind + fast-forward (no shooting through cover).

const LagComp = preload("res://scripts/lag_comp.gd")
const MAIN_SCENE = preload("res://scenes/main.tscn")

var checks: int = 0
var failures: Array[String] = []


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	_test_helpers()
	var host: Node = MAIN_SCENE.instantiate()
	host.is_dedicated = true
	root.add_child(host)
	await process_frame
	host.set_physics_process(false)
	host.set_process(false)
	_test_server_shots(host)
	print("LAG_COMP_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)


func _test_helpers() -> void:
	var h: Array = []
	for t in range(100, 140):
		LagComp.record(h, t, Vector2(float(t - 100), 0.0), true)
	check(h.size() == LagComp.HIST_TICKS, "history capped at 30 ticks (1 s)")
	check(int(h[0][0]) == 110, "oldest kept tick is 110")
	LagComp.record(h, 139, Vector2(99, 0), true)
	check(h.size() == LagComp.HIST_TICKS and Vector2(h[h.size() - 1][1]).x == 99.0, "same tick overwrites last entry")
	var s: Variant = LagComp.sample(h, 120.5, Vector2.ZERO)
	check(s != null and absf(Vector2(s).x - 20.5) < 0.001, "fractional tick interpolates (20.5)")
	check(Vector2(LagComp.sample(h, 500.0, Vector2.ZERO)).x == 99.0, "future tick clamps to newest")
	check(Vector2(LagComp.sample(h, 1.0, Vector2.ZERO)).x == 10.0, "ancient tick clamps to oldest")
	check(Vector2(LagComp.sample([], 5.0, Vector2(7, 7))) == Vector2(7, 7), "empty history -> fallback")
	var d: Array = []
	LagComp.record(d, 10, Vector2(0, 0), true)
	LagComp.record(d, 11, Vector2(1, 0), false)
	LagComp.record(d, 12, Vector2(2, 0), false)
	check(LagComp.sample(d, 11.8, Vector2.ZERO) == null, "dead at rewound tick -> not hittable")
	var tp: Array = []
	LagComp.record(tp, 10, Vector2(0, 0), true)
	LagComp.record(tp, 11, Vector2(40, 0), true)
	var tps: Vector2 = LagComp.sample(tp, 10.4, Vector2.ZERO)
	check(tps == Vector2(0, 0), "respawn teleport never interpolated across")
	# rewind / forward math (30 Hz): RTT 120 -> oneway 1.8 ticks
	check(absf(LagComp.oneway_ticks(120) - 1.8) < 0.001, "oneway ticks from RTT")
	check(absf(LagComp.forward_seconds(120) - 0.06) < 0.0001, "fast-forward = half RTT")
	check(absf(LagComp.forward_seconds(900) - 0.15) < 0.0001, "fast-forward capped at 150 ms")
	check(LagComp.forward_seconds(-1) == 0.0, "unknown ping -> no fast-forward")
	check(absf(LagComp.rewind_ticks(1000, 994.0, 120) - 4.2) < 0.001, "rewind = recv - vt - oneway")
	check(LagComp.rewind_ticks(1000, 900.0, 120) == LagComp.MAX_REWIND_TICKS, "stale vt capped at 200 ms")
	check(LagComp.rewind_ticks(1000, 1005.0, 120) == 0.0, "future vt ignored")
	check(LagComp.rewind_ticks(1000, -1.0, 120) == 0.0, "no clock vt ignored")
	check(LagComp.rewind_ticks(1000, NAN, 120) == 0.0, "NaN vt ignored")
	check(absf(LagComp.MAX_REWIND_TICKS - 6.0) < 0.001, "max rewind 6 ticks")


# ---------------------------------------------------------------- server scenario

func _lane_open(host: Node, s: Vector2) -> bool:
	var g0: float = host.MapData.get_ground_height(host.map_data, s)
	var x: float = -1.0
	while x <= 16.0:
		var y: float = -7.0
		while y <= 7.0:
			var p: Vector2 = s + Vector2(x, y)
			if host.MapData.circle_hits_map(host.map_data, p, 1.4):
				return false
			if absf(host.MapData.get_ground_height(host.map_data, p) - g0) > 0.35:
				return false
			y += 0.5
		x += 0.5
	return true


func _find_lane(host: Node) -> Variant:
	var x: float = -90.0
	while x <= 90.0:
		var y: float = -90.0
		while y <= 90.0:
			if _lane_open(host, Vector2(x, y)):
				return Vector2(x, y)
			y += 3.0
		x += 3.0
	return null


func _find_wall(host: Node) -> Variant:
	# Shooter spot with open ground for 2.5 u then a wall within 4 u straight ahead (+x).
	var x: float = -90.0
	while x <= 90.0:
		var y: float = -90.0
		while y <= 90.0:
			var s: Vector2 = Vector2(x, y)
			if not host.MapData.circle_hits_map(host.map_data, s, 1.3):
				var clear: bool = true
				var d: float = 0.0
				while d <= 2.5:
					if host.MapData.circle_hits_map(host.map_data, s + Vector2(d, 0), 0.25):
						clear = false
						break
					d += 0.1
				if clear:
					d = 2.5
					while d <= 4.0:
						if host.MapData.circle_hits_map(host.map_data, s + Vector2(d, 0), 0.19):
							return [s, d]
						d += 0.05
			y += 1.0
		x += 1.0
	return null


func _reset_host(host: Node, shooter_cls: int, shooter_p: Vector2, target_p: Vector2) -> void:
	host.game_mode = "ffa"
	host.active_match = true
	host.in_lobby = false
	host.finished_match = false
	host.sudden_death_active = false
	host.prep_timer = 0.0
	host.shells.clear()
	host.covers.clear()
	host.barrels.clear()
	host.lag_hist.clear()
	var a: Dictionary = host._initial_player(0, shooter_cls)
	var b: Dictionary = host._initial_player(1, 0)
	a["p"] = shooter_p
	b["p"] = target_p
	a["shield"] = 0.0
	b["shield"] = 0.0
	a["fx"] = ""
	b["fx"] = ""
	host.players = {1: a, 2: b}


## Simulate one shot. Server time is in ticks. Target strafes along +y at `v` u/s.
## The client (RTT `rtt_ms`, interp delay `delay_ms`) aims with lead so that IN ITS OWN
## VIEW the shell meets the rendered target centre. Returns true if the server registered
## a direct hit on the target.
func _shot(host: Node, cls: int, lane: Vector2, rtt_ms: float, delay_ms: float, comp: bool, v: float = 8.0) -> bool:
	var shooter_p: Vector2 = lane
	var t_start: Vector2 = lane + Vector2(12.0, -5.0)
	var tps: float = 30.0
	var ow: float = rtt_ms * 0.5 * tps / 1000.0
	var dly: float = delay_ms * tps / 1000.0
	var tick0: int = 5000
	var target_at := func(t: float) -> Vector2:
		return t_start + Vector2(0.0, v * (t - float(tick0)) / tps)
	_reset_host(host, cls, shooter_p, target_at.call(float(tick0)))
	var sp: float = float(host.TankClasses.get_def(cls)["shell_speed"])
	var c: float = float(tick0) + 20.0          # client fire moment (server-time ticks)
	var vt: float = c - ow - dly                # tick the client is rendering
	# Client-view lead: find k (ticks of flight) where shell meets rendered target.
	var aim_dir: Vector2 = Vector2.RIGHT
	var k: float = 0.0
	for _i in range(12):
		var seen: Vector2 = target_at.call(vt + k)
		aim_dir = (seen - shooter_p).normalized()
		var muzzle: Vector2 = shooter_p + aim_dir * 1.34
		k = muzzle.distance_to(seen) / sp * tps
	var recv: int = int(ceil(c + ow))
	host.players[1]["turret"] = atan2(-aim_dir.x, -aim_dir.y)
	host.players[1]["ping_ms"] = int(rtt_ms) if comp else -1
	# history up to recv
	for t in range(tick0, recv + 1):
		host.server_phys_tick = t
		host.players[2]["p"] = target_at.call(float(t))
		host.LagComp.record_room(host)
	host.server_phys_tick = recv
	if comp:
		# vt is from the input arriving now; client clock advanced by (recv - (c+ow)).
		host.LagComp.on_input(host, host.players[1], vt + (float(recv) - (c + ow)))
	else:
		host.players[1]["lag_rw"] = 0.0
	var hp0: int = int(host.players[2]["hp"])
	host.CombatSim.fire_shell(host, 1)
	for t in range(recv + 1, recv + 90):
		if int(host.players[2]["hp"]) < hp0 or host.shells.is_empty():
			break
		host.server_phys_tick = t
		host.players[2]["p"] = target_at.call(float(t))
		host.LagComp.record_room(host)
		host.CombatSim.update_shells(host, 1.0 / tps)
	return int(host.players[2]["hp"]) < hp0


func _test_server_shots(host: Node) -> void:
	var lane_v: Variant = _find_lane(host)
	check(lane_v != null, "found an open test lane on the real map")
	if lane_v == null:
		return
	var lane: Vector2 = lane_v
	var MED: int = host.TankClasses.CLASS_MEDIUM
	var SNP: int = host.TankClasses.CLASS_SNIPER
	# sanity: static target, no latency, direct aim hits
	check(_shot(host, MED, lane, 0.0, 0.0, false, 0.0), "baseline static shot hits")
	var med_comp: bool = _shot(host, MED, lane, 120.0, 130.0, true)
	var med_old: bool = _shot(host, MED, lane, 120.0, 130.0, false)
	var snp_comp: bool = _shot(host, SNP, lane, 120.0, 130.0, true)
	var snp_old: bool = _shot(host, SNP, lane, 120.0, 130.0, false)
	var med_far: bool = _shot(host, MED, lane, 400.0, 200.0, true)
	var snp_far: bool = _shot(host, SNP, lane, 400.0, 200.0, true)
	var low_comp: bool = _shot(host, MED, lane, 40.0, 90.0, true)
	print("LAG_COMP_SIM lane=%s med120 comp=%s old=%s | snp120 comp=%s old=%s | 400ms med=%s snp=%s | 40ms=%s" % [lane, med_comp, med_old, snp_comp, snp_old, med_far, snp_far, low_comp])
	check(med_comp, "120 ms: medium shot on strafing target registers as client saw it")
	check(not med_old, "120 ms: same shot without lag comp misses (proves compensation)")
	check(snp_comp, "120 ms: sniper shot on strafing target registers as client saw it")
	check(not snp_old, "120 ms: sniper shot without lag comp misses")
	check(not med_far, "400 ms RTT (> 200 ms cap): medium shot not credited")
	check(not snp_far, "400 ms RTT (> 200 ms cap): sniper shot not credited")
	check(low_comp, "40 ms: compensated shot registers")
	# Rewind is stored per shell and bots never get it
	_reset_host(host, MED, lane, lane + Vector2(12, 0))
	host.players[1]["lag_rw"] = 4.0
	host.players[1]["ping_ms"] = -1
	host.CombatSim.fire_shell(host, 1)
	check(host.shells.size() == 1 and absf(float(host.shells[0].get("rw", 0.0)) - 4.0) < 0.001, "shell carries shooter rewind")
	# Cover / walls: current state only, fast-forward cannot tunnel.
	var wall_v: Variant = _find_wall(host)
	check(wall_v != null, "found a wall for the cover test")
	if wall_v == null:
		return
	var ws: Vector2 = wall_v[0]
	var wd: float = float(wall_v[1])
	_reset_host(host, SNP, ws, ws + Vector2(wd + 2.6, 0.0))
	host.players[1]["turret"] = atan2(-1.0, -0.0)   # aim +x
	host.players[1]["ping_ms"] = 300               # ff capped 150 ms -> 5.7 u for sniper
	for t in range(7000, 7031):
		host.server_phys_tick = t
		host.LagComp.record_room(host)
	host.LagComp.on_input(host, host.players[1], 7030.0 - 40.0)  # stale -> max rewind
	check(absf(float(host.players[1]["lag_rw"]) - LagComp.MAX_REWIND_TICKS) < 0.001, "stale vt clamps to max rewind")
	var hp0: int = int(host.players[2]["hp"])
	host.CombatSim.fire_shell(host, 1)
	for _t in range(30):
		host.CombatSim.update_shells(host, 1.0 / 30.0)
	print("LAG_COMP_COVER shooter=%s wall_dist=%.2f hp=%d->%d shells=%d" % [ws, wd, hp0, int(host.players[2]["hp"]), host.shells.size()])
	check(int(host.players[2]["hp"]) == hp0, "wall blocks shell despite max rewind + 150 ms fast-forward")
	check(host.shells.is_empty(), "blocked shell removed at the wall")
