extends RefCounted
## Sprint 04 P5: snapshot interpolation buffer for remote tanks and shells.
## Pure static helpers (no host access) so they are unit-testable headless.
## Remote entities are rendered at `render_tick = estimated_server_tick - delay`,
## interpolating between the two buffered snapshots that bracket it.
## The local player's tank never uses this (local prediction + reconciliation).

const TICK_HZ: float = 30.0          # server physics ticks per second
const BUFFER_TICKS: int = 30         # keep ~1 s of history per entity
const MIN_DELAY_MS: float = 80.0
const MAX_DELAY_MS: float = 200.0
const MAX_EXTRAP_MS: float = 150.0   # brief prediction when the buffer runs dry, then freeze
const TELEPORT_DIST_SQ: float = 36.0 # >6 units between snapshots = respawn/teleport, restart buffer
const OFFSET_SNAP_TICKS: float = 15.0
const OFFSET_SMOOTH: float = 0.04
const DELAY_SLEW_MS_PER_S: float = 25.0
const CLOCK_WARP: float = 0.03       # render clock may run at most 3% fast/slow while correcting

const MODE_INTERP: int = 0
const MODE_EXTRAP: int = 1
const MODE_HOLD: int = 2


## Append a snapshot sample. Out-of-order / duplicate ticks are ignored; a large
## jump restarts the buffer so a respawn never slides across the map.
static func push(buf: Array, tick: int, pos: Vector2, yaw: float = 0.0, turret: float = 0.0) -> void:
	if not buf.is_empty():
		var last: Dictionary = buf[buf.size() - 1]
		if tick <= int(last["t"]):
			return
		if pos.distance_squared_to(Vector2(last["p"])) > TELEPORT_DIST_SQ:
			buf.clear()
	buf.append({"t": tick, "p": pos, "y": yaw, "tu": turret})
	while buf.size() > 2 and int(buf[buf.size() - 1]["t"]) - int(buf[0]["t"]) > BUFFER_TICKS:
		buf.pop_front()


static func last_tick(buf: Array) -> int:
	return -1 if buf.is_empty() else int(buf[buf.size() - 1]["t"])


## Sample position / hull yaw / turret yaw at a fractional server tick.
static func sample(buf: Array, render_tick: float) -> Dictionary:
	var n: int = buf.size()
	if n == 0:
		return {}
	var first: Dictionary = buf[0]
	if n == 1 or render_tick <= float(first["t"]):
		return {"p": Vector2(first["p"]), "y": float(first["y"]), "tu": float(first["tu"]), "mode": MODE_HOLD}
	var last: Dictionary = buf[n - 1]
	if render_tick >= float(last["t"]):
		var prev: Dictionary = buf[n - 2]
		var span: float = maxf(1.0, float(int(last["t"]) - int(prev["t"])))
		var max_ahead: float = MAX_EXTRAP_MS * TICK_HZ / 1000.0
		var ahead: float = minf(render_tick - float(last["t"]), max_ahead)
		var k: float = ahead / span
		var lp: Vector2 = last["p"]
		return {
			"p": lp + (lp - Vector2(prev["p"])) * k,
			"y": wrapf(float(last["y"]) + angle_difference(float(prev["y"]), float(last["y"])) * k, -PI, PI),
			"tu": wrapf(float(last["tu"]) + angle_difference(float(prev["tu"]), float(last["tu"])) * k, -PI, PI),
			"mode": MODE_EXTRAP if render_tick - float(last["t"]) < max_ahead else MODE_HOLD
		}
	for i in range(n - 1, 0, -1):
		var a: Dictionary = buf[i - 1]
		if render_tick >= float(a["t"]):
			var b: Dictionary = buf[i]
			var u: float = (render_tick - float(a["t"])) / maxf(1.0, float(int(b["t"]) - int(a["t"])))
			return {
				"p": Vector2(a["p"]).lerp(Vector2(b["p"]), u),
				"y": lerp_angle(float(a["y"]), float(b["y"]), u),
				"tu": lerp_angle(float(a["tu"]), float(b["tu"]), u),
				"mode": MODE_INTERP
			}
	return {"p": Vector2(first["p"]), "y": float(first["y"]), "tu": float(first["tu"]), "mode": MODE_HOLD}


## Number of buffered snapshots still ahead of the render point (telemetry: BUF).
static func depth(buf: Array, render_tick: float) -> int:
	var c: int = 0
	for i in range(buf.size() - 1, -1, -1):
		if float(buf[i]["t"]) > render_tick:
			c += 1
		else:
			break
	return c


## Adaptive delay: 1.5 x snapshot interval + jitter, clamped to 80-200 ms.
static func target_delay_ms(snap_interval_ms: float, jitter_ms: float) -> float:
	return clampf(1.5 * snap_interval_ms + jitter_ms, MIN_DELAY_MS, MAX_DELAY_MS)


## Slew the active delay slowly so render time never visibly jumps.
static func step_delay_ms(current_ms: float, snap_interval_ms: float, jitter_ms: float, delta: float) -> float:
	var target: float = target_delay_ms(snap_interval_ms, jitter_ms)
	if current_ms <= 0.0:
		return target
	return move_toward(current_ms, target, DELAY_SLEW_MS_PER_S * delta)


## Track server-tick vs local-clock offset from snapshot arrivals. Arrival samples only
## move a filtered target; the offset actually used for rendering slews toward it at a
## capped rate (step_clock) so network jitter never warps render time visibly.
static func update_clock(clock: Dictionary, server_tick: int, local_ms: float) -> void:
	var sample_off: float = float(server_tick) - local_ms * TICK_HZ / 1000.0
	if not bool(clock.get("init", false)) or absf(sample_off - float(clock.get("target", 0.0))) > OFFSET_SNAP_TICKS:
		clock["off"] = sample_off
		clock["target"] = sample_off
		clock["init"] = true
	else:
		clock["target"] = lerpf(float(clock["target"]), sample_off, OFFSET_SMOOTH)


static func step_clock(clock: Dictionary, delta: float) -> void:
	if not bool(clock.get("init", false)):
		return
	var off: float = float(clock["off"])
	var target: float = float(clock["target"])
	if absf(target - off) > OFFSET_SNAP_TICKS:
		clock["off"] = target
	else:
		clock["off"] = move_toward(off, target, CLOCK_WARP * TICK_HZ * delta)


static func render_tick(clock: Dictionary, local_ms: float, delay_ms: float) -> float:
	if not bool(clock.get("init", false)):
		return -1.0
	return local_ms * TICK_HZ / 1000.0 + float(clock["off"]) - delay_ms * TICK_HZ / 1000.0
