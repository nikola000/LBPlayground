extends RefCounted
## Sprint 04 P6 — server-side lag compensation for shooting.
## Pure static helpers (headless-testable) plus thin host glue.
##
## Model (see docs/ARCHITECTURE.md "Lag compensation"):
##  - Server records every tank position per physics tick (ring buffer, 30 ticks = 1 s).
##  - Client sends `vt` = interp render tick it was viewing when it sent the input.
##  - recv_tick - vt = 2*oneway + interp_delay; the shooter saw targets (oneway + delay)
##    in the past relative to the server time at which its fast-forwarded shell exists,
##    so rewind = (recv_tick - vt) - oneway_ticks, capped at MAX_REWIND_MS.
##  - New shells are fast-forwarded by oneway (half RTT, capped MAX_FORWARD_MS) against
##    CURRENT walls/cover/barrels, so they cannot tunnel through cover.
##  - Tank hit tests use the target position rewound by the shell's fixed `rw` ticks.
##    Walls, cover, barrels and splash always use the current world state.

const TICK_HZ: float = 30.0
const HIST_TICKS: int = 30           # 1 s ring buffer
const MAX_REWIND_MS: float = 200.0
const MAX_FORWARD_MS: float = 150.0
const MAX_REWIND_TICKS: float = MAX_REWIND_MS * TICK_HZ / 1000.0   # 6 ticks
const FUTURE_SLACK_TICKS: float = 1.0


# ---------------------------------------------------------------- pure helpers

## Append [tick, p, alive] to a per-tank history array, keeping HIST_TICKS entries.
static func record(hist: Array, tick: int, p: Vector2, alive: bool) -> void:
	if not hist.is_empty() and int(hist[hist.size() - 1][0]) >= tick:
		hist[hist.size() - 1] = [tick, p, alive]
		return
	hist.append([tick, p, alive])
	while hist.size() > HIST_TICKS:
		hist.pop_front()


## Position of a tank at fractional tick `t`. Returns null when the tank was dead at
## that moment. Falls back to `fallback` when no history covers `t`.
static func sample(hist: Array, t: float, fallback: Variant) -> Variant:
	if hist.is_empty():
		return fallback
	var first: Array = hist[0]
	var last: Array = hist[hist.size() - 1]
	if t >= float(last[0]):
		return last[1] if bool(last[2]) else null
	if t <= float(first[0]):
		return first[1] if bool(first[2]) else null
	for i in range(hist.size() - 1, 0, -1):
		var a: Array = hist[i - 1]
		var b: Array = hist[i]
		if t >= float(a[0]):
			if not bool(a[2]) or not bool(b[2]):
				var near: Array = a if (t - float(a[0])) <= (float(b[0]) - t) else b
				return near[1] if bool(near[2]) else null
			var span: float = maxf(1.0, float(b[0]) - float(a[0]))
			var pa: Vector2 = a[1]
			var pb: Vector2 = b[1]
			# Respawn/teleport inside the window: never interpolate across it.
			if pa.distance_squared_to(pb) > 36.0:
				return pa if (t - float(a[0])) <= (float(b[0]) - t) else pb
			return pa.lerp(pb, clampf((t - float(a[0])) / span, 0.0, 1.0))
	return fallback


## One-way latency in ticks from client-reported RTT (ms), capped by MAX_FORWARD_MS.
static func oneway_ticks(ping_ms: int) -> float:
	if ping_ms <= 0:
		return 0.0
	return minf(float(ping_ms) * 0.5, MAX_FORWARD_MS) * TICK_HZ / 1000.0


## Seconds a fresh shell is fast-forwarded along its path.
static func forward_seconds(ping_ms: int) -> float:
	return oneway_ticks(ping_ms) / TICK_HZ


## Rewind (ticks) applied to tank hit tests for a shell fired from an input that arrived
## at `recv_tick` carrying view tick `vt`. Invalid/future vt -> 0; stale -> capped.
static func rewind_ticks(recv_tick: int, vt: float, ping_ms: int) -> float:
	if vt < 0.0 or not is_finite(vt):
		return 0.0
	if vt > float(recv_tick) + FUTURE_SLACK_TICKS:
		return 0.0
	var rw: float = float(recv_tick) - vt - oneway_ticks(ping_ms)
	return clampf(rw, 0.0, MAX_REWIND_TICKS)


# ---------------------------------------------------------------- host glue

## Record all tanks of the bound room at the current server tick.
static func record_room(host: Node) -> void:
	var tick: int = int(host.server_phys_tick)
	var hist_all: Dictionary = host.lag_hist
	for id in host.players.keys():
		var s: Dictionary = host.players[id]
		if not hist_all.has(id):
			hist_all[id] = []
		record(hist_all[id], tick, Vector2(s["p"]), int(s["hp"]) > 0)
	for id in hist_all.keys():
		if not host.players.has(id):
			hist_all.erase(id)


## Target position for a hit test of `shell` against tank `target_id`. null = not hittable.
static func target_pos(host: Node, shell: Dictionary, target_id: int, current: Vector2) -> Variant:
	var rw: float = float(shell.get("rw", 0.0))
	if rw <= 0.0 or not host.lag_hist.has(target_id):
		return current
	return sample(host.lag_hist[target_id], float(host.server_phys_tick) - rw, current)


## Store rewind for a player's latest input (called from submit_input).
static func on_input(host: Node, state: Dictionary, vt: float) -> void:
	state["lag_rw"] = rewind_ticks(int(host.server_phys_tick), vt, int(state.get("ping_ms", -1)))
