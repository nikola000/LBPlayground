extends SceneTree
## Sprint 04 P5: interpolation buffer unit checks + synthetic 4G jitter comparison
## (old exponential-lead smoothing vs. new tick-based interpolation buffer).

const InterpBuffer = preload("res://scripts/interp_buffer.gd")

var checks: int = 0
var failures: Array[String] = []


func check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _initialize() -> void:
	_test_push()
	_test_sample()
	_test_delay_and_clock()
	_test_jitter_simulation()
	print("INTERP_CHECKS checks=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)


func _test_push() -> void:
	var buf: Array = []
	InterpBuffer.push(buf, 10, Vector2(0, 0))
	InterpBuffer.push(buf, 12, Vector2(1, 0))
	InterpBuffer.push(buf, 11, Vector2(5, 5))  # out of order -> ignored
	InterpBuffer.push(buf, 12, Vector2(9, 9))  # duplicate -> ignored
	check(buf.size() == 2, "push must ignore out-of-order and duplicate ticks")
	InterpBuffer.push(buf, 14, Vector2(20, 0))  # teleport (>6 units) -> restart
	check(buf.size() == 1 and int(buf[0]["t"]) == 14, "teleport must restart buffer")
	buf.clear()
	for i in range(100):
		InterpBuffer.push(buf, i * 2, Vector2(float(i) * 0.1, 0))
	check(InterpBuffer.last_tick(buf) - int(buf[0]["t"]) <= InterpBuffer.BUFFER_TICKS, "buffer must keep ~1 s only")
	check(buf.size() <= 17, "buffer size bounded (got %d)" % buf.size())


func _test_sample() -> void:
	var buf: Array = []
	check(InterpBuffer.sample(buf, 5.0).is_empty(), "empty buffer returns empty sample")
	InterpBuffer.push(buf, 10, Vector2(0, 0), 3.0, 0.0)
	InterpBuffer.push(buf, 12, Vector2(2, 0), -3.0, 1.0)
	var mid: Dictionary = InterpBuffer.sample(buf, 11.0)
	check(int(mid["mode"]) == InterpBuffer.MODE_INTERP, "midpoint must interpolate")
	check(Vector2(mid["p"]).distance_to(Vector2(1, 0)) < 0.001, "midpoint position")
	# 3.0 -> -3.0 rad crosses PI: shortest path midpoint is ~PI, not 0.
	check(absf(angle_difference(float(mid["y"]), PI)) < 0.01, "yaw must wrap across PI")
	check(absf(float(mid["tu"]) - 0.5) < 0.001, "turret interpolation")
	var before: Dictionary = InterpBuffer.sample(buf, 5.0)
	check(int(before["mode"]) == InterpBuffer.MODE_HOLD and Vector2(before["p"]) == Vector2(0, 0), "before buffer holds first")
	var ex: Dictionary = InterpBuffer.sample(buf, 13.0)
	check(int(ex["mode"]) == InterpBuffer.MODE_EXTRAP and Vector2(ex["p"]).distance_to(Vector2(3, 0)) < 0.001, "short extrapolation")
	var far: Dictionary = InterpBuffer.sample(buf, 40.0)
	var cap_ticks: float = InterpBuffer.MAX_EXTRAP_MS * InterpBuffer.TICK_HZ / 1000.0
	check(int(far["mode"]) == InterpBuffer.MODE_HOLD, "long starvation freezes")
	check(absf(Vector2(far["p"]).x - (2.0 + cap_ticks * 1.0)) < 0.001, "extrapolation capped at 150 ms")
	check(InterpBuffer.depth(buf, 11.0) == 1 and InterpBuffer.depth(buf, 9.0) == 2, "depth telemetry")


func _test_delay_and_clock() -> void:
	check(is_equal_approx(InterpBuffer.target_delay_ms(67.0, 0.0), 100.5), "delay 1.5 x interval")
	check(InterpBuffer.target_delay_ms(20.0, 0.0) == 80.0, "delay min clamp")
	check(InterpBuffer.target_delay_ms(140.0, 90.0) == 200.0, "delay max clamp")
	check(InterpBuffer.step_delay_ms(0.0, 67.0, 10.0, 0.016) > 100.0, "first delay jumps to target")
	var d: float = InterpBuffer.step_delay_ms(100.0, 120.0, 30.0, 0.1)
	check(d > 100.0 and d <= 102.6, "delay slews slowly")
	var clock: Dictionary = {}
	check(InterpBuffer.render_tick(clock, 1000, 100.0) < 0.0, "uninitialised clock")
	InterpBuffer.update_clock(clock, 300, 10000)  # 300 - 300 = 0 offset
	check(absf(float(clock["off"])) < 0.001, "clock init")
	InterpBuffer.update_clock(clock, 302, 10000)
	check(float(clock["target"]) > 0.0 and float(clock["target"]) < 0.2, "clock target smooths small error")
	check(absf(float(clock["off"])) < 0.001, "render offset does not jump on arrival")
	InterpBuffer.step_clock(clock, 1.0)
	check(absf(float(clock["off"]) - float(clock["target"])) < 0.001, "render offset slews to target")
	InterpBuffer.update_clock(clock, 900, 10000)
	check(absf(float(clock["off"]) - 600.0) < 0.001, "clock snaps on large jump (room change)")
	var rt: float = InterpBuffer.render_tick(clock, 10000, 100.0)
	check(absf(rt - (900.0 - 3.0)) < 0.001, "render tick = server tick - delay")


## Server tank drives a curving path at 30 Hz; snapshots every 2 ticks reach the client
## with 120 ms +/- 40 ms latency and 3% loss. Client renders at 60 fps.
## Metric "jerk" = sum over frames of |step_i - step_{i-1}| (variation of rendered speed),
## plus count of frames whose step deviates >60% from the true per-frame distance.
func _test_jitter_simulation() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tick_ms: float = 1000.0 / 30.0
	var sim_s: float = 12.0
	var arrivals: Array = []
	var total_ticks: int = int(sim_s * 30.0)
	for tk in range(0, total_ticks, 2):
		if rng.randf() < 0.03:
			continue
		var send_ms: float = float(tk) * tick_ms
		arrivals.append({"at": send_ms + 120.0 + rng.randf_range(-40.0, 40.0), "t": tk, "p": _true_pos(float(tk) / 30.0)})
	arrivals.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a["at"]) < float(b["at"]))
	var frame_ms: float = 1000.0 / 60.0
	var frames: int = int(sim_s * 60.0)
	# Shared receive-side estimators (same formulas as snapshot_client.gd).
	var last_t: int = -1
	var last_recv: float = -1.0
	var snap_int: float = 67.0
	var jitter: float = 0.0
	# Old method state.
	var old_m: Dictionary = {}
	var old_render: Vector2 = Vector2.ZERO
	var old_init: bool = false
	# New method state.
	var buf: Array = []
	var clock: Dictionary = {}
	var delay: float = 0.0
	var ai: int = 0
	var old_steps: Array[float] = []
	var new_steps: Array[float] = []
	var true_steps: Array[float] = []
	var prev_old: Vector2 = Vector2.ZERO
	var prev_new: Vector2 = Vector2.ZERO
	var have_prev: bool = false
	var new_lag_err: float = 0.0
	var new_lag_n: int = 0
	var extrap_frames: int = 0
	for f in range(frames):
		var now: float = float(f) * frame_ms
		var dt: float = frame_ms / 1000.0
		while ai < arrivals.size() and float(arrivals[ai]["at"]) <= now:
			var a: Dictionary = arrivals[ai]
			ai += 1
			if int(a["t"]) <= last_t:
				continue  # serial check drops reordered snapshots
			last_t = int(a["t"])
			if last_recv >= 0.0:
				var gap: float = now - last_recv
				if gap > 0.0 and gap < 600.0:
					jitter = lerpf(jitter, absf(gap - snap_int), 0.14)
					snap_int = lerpf(snap_int, clampf(gap, 40.0, 140.0), 0.10)
			var p: Vector2 = a["p"]
			# old
			if old_m.has("pos"):
				var dts: float = (now - float(old_m["recv"])) / 1000.0
				var dp: Vector2 = p - Vector2(old_m["pos"])
				if dts > 0.015 and dts < 0.5:
					var eff: float = maxf(dts, 0.055)
					var rv: Vector2 = (dp / eff).limit_length(26.0)
					old_m = {"pos": p, "vel": Vector2(old_m["vel"]).lerp(rv, 0.45), "recv": now}
				else:
					old_m = {"pos": p, "vel": Vector2.ZERO, "recv": now}
			else:
				old_m = {"pos": p, "vel": Vector2.ZERO, "recv": now}
			last_recv = now
			# new
			InterpBuffer.update_clock(clock, int(a["t"]), now)
			InterpBuffer.push(buf, int(a["t"]), p)
		if not old_m.has("pos"):
			continue
		# old render
		var jn: float = clampf(jitter / 60.0, 0.0, 1.0)
		var js: float = clampf(jitter / 1000.0, 0.0, 0.08)
		var age: float = maxf(0.0, (now - float(old_m["recv"])) / 1000.0)
		var base_lead: float = clampf(0.08 + js * 0.65, 0.08, 0.13)
		var lead: float = age if age <= base_lead else (base_lead + 0.075 * (1.0 - exp(-(age - base_lead) / 0.10)))
		var old_target: Vector2 = Vector2(old_m["pos"]) + Vector2(old_m["vel"]) * lead
		if not old_init:
			old_render = old_target
			old_init = true
		else:
			old_render = old_render.lerp(old_target, 1.0 - exp(-lerpf(12.5, 8.5, jn) * dt))
		# new render
		delay = InterpBuffer.step_delay_ms(delay, snap_int, jitter, dt)
		InterpBuffer.step_clock(clock, dt)
		var rt: float = InterpBuffer.render_tick(clock, now, delay)
		var smp: Dictionary = InterpBuffer.sample(buf, rt)
		var new_render: Vector2 = smp["p"]
		if int(smp["mode"]) != InterpBuffer.MODE_INTERP:
			extrap_frames += 1
		if f > 120:
			new_lag_err += new_render.distance_to(_true_pos(rt / 30.0))
			new_lag_n += 1
		if have_prev and f > 120:  # skip warm-up
			old_steps.append(old_render.distance_to(prev_old))
			new_steps.append(new_render.distance_to(prev_new))
			true_steps.append(_true_pos(now / 1000.0).distance_to(_true_pos((now - frame_ms) / 1000.0)))
		prev_old = old_render
		prev_new = new_render
		have_prev = true
	var old_jerk: float = 0.0
	var new_jerk: float = 0.0
	var old_spikes: int = 0
	var new_spikes: int = 0
	for i in range(1, old_steps.size()):
		old_jerk += absf(old_steps[i] - old_steps[i - 1])
		new_jerk += absf(new_steps[i] - new_steps[i - 1])
	for i in range(old_steps.size()):
		var ts: float = true_steps[i]
		if absf(old_steps[i] - ts) > ts * 0.6:
			old_spikes += 1
		if absf(new_steps[i] - ts) > ts * 0.6:
			new_spikes += 1
	var avg_err: float = new_lag_err / float(maxi(1, new_lag_n))
	print("INTERP_SIM frames=%d old_jerk=%.3f new_jerk=%.3f old_spikes=%d new_spikes=%d new_path_err=%.3f delay=%.0fms jitter=%.0fms extrap=%d" % [old_steps.size(), old_jerk, new_jerk, old_spikes, new_spikes, avg_err, delay, jitter, extrap_frames])
	check(old_steps.size() > 500, "simulation ran")
	check(new_jerk < old_jerk * 0.5, "interp buffer must cut jerk by >50%% (old %.3f new %.3f)" % [old_jerk, new_jerk])
	check(new_spikes < maxi(1, old_spikes / 2), "interp buffer must halve speed spikes (old %d new %d)" % [old_spikes, new_spikes])
	check(avg_err < 0.15, "interpolated path must stay on the true server path (err %.3f)" % avg_err)
	check(delay >= InterpBuffer.MIN_DELAY_MS and delay <= InterpBuffer.MAX_DELAY_MS, "delay within 80-200 ms")


func _true_pos(t: float) -> Vector2:
	# 6 u/s along a gently curving path with a direction change.
	var ang: float = 0.35 * sin(t * 0.8) + 0.2 * t
	return Vector2(cos(ang), sin(ang)) * 6.0 * t * 0.25 + Vector2(6.0 * t, 0.0) * 0.75
