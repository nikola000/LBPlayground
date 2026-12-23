extends RefCounted
## Client-only touch aim assist (±8° cone, LOS & team-filtered, disabled above 50% scope)
## and per-class / proximity camera shake scaling (Sprint 04 P7).
## Pure client polish: never alters server authority or network protocol.

const MapData = preload("res://scripts/map_data.gd")
const BotAI = preload("res://scripts/bot_ai.gd")
const ModeSystem = preload("res://scripts/mode_system.gd")
const TankClasses = preload("res://scripts/tank_classes.gd")

const MODE_OFF: int = 0
const MODE_LOW: int = 1
const MODE_MEDIUM: int = 2
const MODE_NAMES: Array[String] = ["OFF", "LOW", "MEDIUM"]

const CONE_DEG: float = 8.0
const CONE_RAD: float = deg_to_rad(CONE_DEG)
const MAX_SCOPE_BLEND: float = 0.50
const MIN_TARGET_DIST: float = 0.8

const PULL_RATES: Array[float] = [0.0, 3.2, 6.0]
const FRICTION_MULTS: Array[float] = [1.0, 0.72, 0.55]

const SHAKE_OFF: int = 0
const SHAKE_LOW: int = 1
const SHAKE_FULL: int = 2
const SHAKE_NAMES: Array[String] = ["OFF", "LOW", "FULL"]
const SHAKE_MODE_SCALES: Array[float] = [0.0, 0.45, 1.0]

# Per-class recoil / camera shake multipliers (indexed by TankClasses.CLASS_*).
const CLASS_SHAKE_MULT: Array[float] = [
	1.00,  # 0 MEDIUM
	0.62,  # 1 SCOUT
	1.45,  # 2 HEAVY
	1.22,  # 3 SNIPER
	1.30,  # 4 BRAWLER
	0.88,  # 5 RICOCHET
	1.65,  # 6 ARTILLERY
	0.90,  # 7 SAPPER
	0.82,  # 8 ENGINEER
]

const MAX_SHAKE_CLAMP: float = 0.55


static func clamp_mode(m: int) -> int:
	return clampi(m, MODE_OFF, MODE_MEDIUM)


static func mode_label(m: int) -> String:
	return MODE_NAMES[clamp_mode(m)]


static func default_mode() -> int:
	return MODE_LOW if OS.has_feature("mobile") else MODE_OFF


static func clamp_shake_mode(m: int) -> int:
	return clampi(m, SHAKE_OFF, SHAKE_FULL)


static func shake_label(m: int) -> String:
	return SHAKE_NAMES[clamp_shake_mode(m)]


static func class_shake_mult(class_idx: int) -> float:
	var idx: int = TankClasses.clamp_class(class_idx)
	if idx >= 0 and idx < CLASS_SHAKE_MULT.size():
		return CLASS_SHAKE_MULT[idx]
	return 1.0


static func scale_shake(base_amount: float, shake_mode: int) -> float:
	var sm: int = clamp_shake_mode(shake_mode)
	return maxf(0.0, base_amount) * SHAKE_MODE_SCALES[sm]


static func shot_shake(class_idx: int, powered: bool, shake_mode: int) -> float:
	var base: float = 0.16 if powered else 0.11
	return scale_shake(base * class_shake_mult(class_idx), shake_mode)


static func hit_received_shake(attacker_class_idx: int, shake_mode: int) -> float:
	var att_mult: float = lerpf(0.85, 1.35, clampf((class_shake_mult(attacker_class_idx) - 0.6) / 1.05, 0.0, 1.0))
	return scale_shake(0.11 * att_mult, shake_mode)


static func explosion_shake(dist: float, max_dist: float, base_amount: float, shake_mode: int) -> float:
	if max_dist <= 0.001 or dist >= max_dist:
		return 0.0
	var t: float = clampf(1.0 - maxf(0.0, dist) / max_dist, 0.0, 1.0)
	return scale_shake(base_amount * pow(t, 1.3), shake_mode)


static func is_enemy(my_id: int, other_id: int, mode: String, my_team: int, other_team: int, teams_active: bool = false) -> bool:
	if other_id == my_id:
		return false
	var team_play: bool = teams_active or ModeSystem.is_team_mode(mode)
	if team_play and my_team > 0 and other_team == my_team:
		return false
	return true


static func has_los(map_data: Dictionary, from_p: Vector2, to_p: Vector2) -> bool:
	return BotAI._has_los(map_data, from_p, to_p)


## Pure target selector.
## `candidates`: Array of {id: int, pos: Vector2, alive: bool, team: int, cloaked: bool}
static func find_target(
	my_pos: Vector2,
	aim_yaw: float,
	max_range: float,
	my_id: int,
	mode: String,
	my_team: int,
	candidates: Array,
	map_data: Dictionary,
	teams_active: bool = false,
	cone_rad: float = CONE_RAD
) -> Dictionary:
	var best: Dictionary = {}
	var best_score: float = INF
	var eff_range: float = maxf(MIN_TARGET_DIST + 0.1, max_range)
	for entry in candidates:
		if not (entry is Dictionary):
			continue
		var c: Dictionary = entry
		if not bool(c.get("alive", false)) or bool(c.get("cloaked", false)):
			continue
		var cid: int = int(c.get("id", 0))
		var cteam: int = int(c.get("team", 0))
		if not is_enemy(my_id, cid, mode, my_team, cteam, teams_active):
			continue
		var cpos: Vector2 = Vector2(c.get("pos", Vector2.ZERO))
		var dist: float = my_pos.distance_to(cpos)
		if dist < MIN_TARGET_DIST or dist > eff_range:
			continue
		var delta_p: Vector2 = cpos - my_pos
		var target_yaw: float = atan2(-delta_p.x, -delta_p.y)
		var err: float = angle_difference(aim_yaw, target_yaw)
		var abs_err: float = absf(err)
		if abs_err > cone_rad:
			continue
		if not map_data.is_empty() and not has_los(map_data, my_pos, cpos):
			continue
		var score: float = abs_err + dist * 0.0005
		if score < best_score:
			best_score = score
			best = {
				"id": cid,
				"yaw": target_yaw,
				"err": err,
				"dist": dist,
			}
	return best


## Applies aim friction + gentle magnetic pull when mode > OFF, scope <= 50%, and a valid target exists.
static func apply_assist(
	cur_yaw: float,
	raw_next_yaw: float,
	delta: float,
	assist_mode: int,
	scope_blend: float,
	target: Dictionary
) -> float:
	var m: int = clamp_mode(assist_mode)
	if m <= MODE_OFF or scope_blend > MAX_SCOPE_BLEND or target.is_empty():
		return raw_next_yaw
	var dt: float = maxf(0.0, delta)
	var friction: float = FRICTION_MULTS[m]
	var pull_rate: float = PULL_RATES[m]
	var raw_d: float = angle_difference(cur_yaw, raw_next_yaw)
	var yaw_after_friction: float = wrapf(cur_yaw + raw_d * friction, -PI, PI)
	var target_yaw: float = float(target["yaw"])
	var err_after: float = angle_difference(yaw_after_friction, target_yaw)
	var pull_step: float = err_after * (1.0 - exp(-pull_rate * dt))
	if absf(pull_step) > absf(err_after):
		pull_step = err_after
	return wrapf(yaw_after_friction + pull_step, -PI, PI)


## Client glue: builds candidate list from `host.targets` and returns best aim-assist target.
static func pick_host_target(host: Node, my_id: int, my_data: Array, aim_yaw: float, my_cls: int) -> Dictionary:
	if clamp_mode(int(host.aim_assist_mode)) <= MODE_OFF:
		return {}
	if float(host.scope_blend) > MAX_SCOPE_BLEND:
		return {}
	if host.map_data.is_empty():
		return {}
	var my_pos: Vector2 = Vector2(my_data[0])
	if host.visual_tanks.has(my_id) and is_instance_valid(host.visual_tanks[my_id].get("root")):
		var rp: Vector3 = host.visual_tanks[my_id]["root"].position
		my_pos = Vector2(rp.x, rp.z)
	var mode: String = str(host.current_result.get("mode", "ffa"))
	var my_team: int = int(my_data[22]) if my_data.size() > 22 else 0
	var tc: int = int(host.current_result.get("tc", 0 if mode == "forge" else 2))
	var teams_active: bool = ModeSystem.is_team_active(mode, tc)
	var max_range: float = TankClasses.shell_range(my_cls)
	var cands: Array = []
	for tid in host.targets.keys():
		var id_i: int = int(tid)
		if id_i == my_id:
			continue
		var td: Array = host.targets[tid]
		if td.size() < 4:
			continue
		var pos2: Vector2 = Vector2(td[0])
		if host.visual_tanks.has(id_i) and is_instance_valid(host.visual_tanks[id_i].get("root")):
			var vp: Vector3 = host.visual_tanks[id_i]["root"].position
			pos2 = Vector2(vp.x, vp.z)
		var fx_s: String = str(td[12]) if td.size() > 12 else ""
		cands.append({
			"id": id_i,
			"pos": pos2,
			"alive": int(td[3]) > 0,
			"team": int(td[22]) if td.size() > 22 else 0,
			"cloaked": fx_s == "cloak",
		})
	return find_target(my_pos, aim_yaw, max_range, my_id, mode, my_team, cands, host.map_data, teams_active, CONE_RAD)
