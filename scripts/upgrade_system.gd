extends RefCounted
## Server-authoritative Tank Forge upgrade system:
## 6 upgradeable attributes (Lv 0..5), Lv 5 Capstone perks, regenerating Energy Shield,
## hybrid UP economy (start + kill + damage + supply drop + catch-up), and Bot build archetypes.

const STAT_POWER: int = 0
const STAT_FIRE_RATE: int = 1
const STAT_HEALTH: int = 2
const STAT_SHIELD: int = 3
const STAT_RANGE: int = 4
const STAT_MOBILITY: int = 5
const STAT_COUNT: int = 6

const MAX_LEVEL: int = 5
const START_POINTS: int = 5
const MAX_TOTAL_POINTS: int = 20
const PRACTICE_MAX_POINTS: int = 30

const KILL_POINTS: int = 2
const DMG_PER_POINT: int = 140
const SUPPLY_DROP_POINTS: int = 3
const CATCHUP_DEATHS: int = 2

const BASE_HP: int = 100
const HP_PER_LEVEL: int = 22
const BASE_DMG: int = 28
const BASE_POWER_DMG: int = 40
const BASE_RELOAD: float = 0.75
const BASE_SPEED: float = 7.5
const BASE_DASH_CD: float = 4.5
const BASE_DASH_MULT: float = 2.05
const BASE_SHELL_SPEED: float = 23.0
const BASE_SHELL_LIFE: float = 1.13  # ~26.0m base range

const SHIELD_PER_LEVEL: int = 16
const SHIELD_REGEN_DELAY: float = 4.0
const SHIELD_REGEN_RATE: float = 12.0
const HEALTH_CAPSTONE_REGEN_DELAY: float = 5.0
const HEALTH_CAPSTONE_REGEN_RATE: float = 4.0
const POWER_CAPSTONE_SPLASH: float = 2.0
const SHIELD_CAPSTONE_REDUCE: float = 0.85  # -15% incoming damage while shield > 0
const RANGE_CAPSTONE_CRIT_DIST: float = 28.0
const RANGE_CAPSTONE_CRIT_MULT: float = 1.10
const MOBILITY_CAPSTONE_DASH_BONUS: float = 1.35
const MOBILITY_CAPSTONE_TURBO_SEC: float = 1.15
const MOBILITY_CAPSTONE_TURBO_MULT: float = 1.20

const STAT_META: Array[Dictionary] = [
	{
		"id": "power", "label": "POWER", "short": "PWR", "key": "1",
		"color": "ff8a4c", "desc": "+18% DMG",
		"capstone": "HE SPLASH", "cap_desc": "2.0m AoE explosion"
	},
	{
		"id": "fire_rate", "label": "FIRE RATE", "short": "ROF", "key": "2",
		"color": "ffd859", "desc": "-12% Reload",
		"capstone": "TWIN VOLLEY", "cap_desc": "2 parallel shells (+20% DPS)"
	},
	{
		"id": "health", "label": "HEALTH", "short": "HP", "key": "3",
		"color": "5ce07a", "desc": "+22 Max HP",
		"capstone": "FIELD REGEN", "cap_desc": "+4 HP/s out of combat"
	},
	{
		"id": "shield", "label": "SHIELD", "short": "SHD", "key": "4",
		"color": "59c8ff", "desc": "+16 Energy Shield",
		"capstone": "AEGIS AURA", "cap_desc": "-15% DMG while shielded"
	},
	{
		"id": "range", "label": "RANGE", "short": "RNG", "key": "5",
		"color": "b58cff", "desc": "+18% Range & Spd",
		"capstone": "RAIL SHOT", "cap_desc": "+10% long-range crit"
	},
	{
		"id": "mobility", "label": "MOBILITY", "short": "MOB", "key": "6",
		"color": "74f2ce", "desc": "+8% Spd / -10% Dash",
		"capstone": "TURBO DASH", "cap_desc": "+35% dash + speed burst"
	}
]

# Bot upgrade priority archetypes (ordered list of stat indices to invest in).
const BOT_ARCHETYPES: Array[Array] = [
	[STAT_RANGE, STAT_POWER, STAT_FIRE_RATE, STAT_SHIELD, STAT_MOBILITY, STAT_HEALTH],     # Sniper
	[STAT_HEALTH, STAT_SHIELD, STAT_POWER, STAT_FIRE_RATE, STAT_MOBILITY, STAT_RANGE],     # Juggernaut
	[STAT_FIRE_RATE, STAT_MOBILITY, STAT_POWER, STAT_SHIELD, STAT_RANGE, STAT_HEALTH],     # Rapid Flanker
	[STAT_MOBILITY, STAT_SHIELD, STAT_POWER, STAT_FIRE_RATE, STAT_HEALTH, STAT_RANGE],     # Skirmisher
	[STAT_POWER, STAT_HEALTH, STAT_FIRE_RATE, STAT_SHIELD, STAT_RANGE, STAT_MOBILITY],     # Balanced
]


static func is_forge(host: Node) -> bool:
	return host != null and str(host.game_mode) == "forge"


static func default_levels() -> Array[int]:
	return [0, 0, 0, 0, 0, 0]


static func get_levels(state: Dictionary) -> Array[int]:
	var raw: Variant = state.get("ulv", null)
	var out: Array[int] = [0, 0, 0, 0, 0, 0]
	if raw is Array:
		var arr: Array = raw
		for i in range(mini(STAT_COUNT, arr.size())):
			out[i] = clampi(int(arr[i]), 0, MAX_LEVEL)
	return out


static func stat_level(state: Dictionary, stat_idx: int) -> int:
	if stat_idx < 0 or stat_idx >= STAT_COUNT:
		return 0
	var raw: Variant = state.get("ulv", null)
	if raw is Array and stat_idx < (raw as Array).size():
		return clampi(int((raw as Array)[stat_idx]), 0, MAX_LEVEL)
	return 0


static func has_capstone(state: Dictionary, stat_idx: int) -> bool:
	return stat_level(state, stat_idx) >= MAX_LEVEL


static func init_player(state: Dictionary, reset_points: bool = true) -> void:
	state["class_idx"] = 0
	state["pending_class_idx"] = 0
	if reset_points or not state.has("ulv"):
		state["ulv"] = default_levels()
		state["up"] = START_POINTS
		state["up_total"] = START_POINTS
		state["up_dmg_acc"] = 0
		state["up_death_streak"] = 0
	var mhp: int = max_hp_for(state)
	var msh: int = max_shield_for(state)
	state["max_hp"] = mhp
	state["hp"] = mhp
	state["esm"] = msh
	state["es"] = float(msh)
	state["es_cd"] = 0.0
	state["hp_cd"] = 0.0
	state["hp_regen_acc"] = 0.0
	state["turbo_t"] = 0.0


static func preserve_on_respawn(old_state: Dictionary, fresh_state: Dictionary) -> void:
	fresh_state["class_idx"] = 0
	fresh_state["pending_class_idx"] = 0
	fresh_state["ulv"] = get_levels(old_state)
	fresh_state["up"] = int(old_state.get("up", 0))
	fresh_state["up_total"] = int(old_state.get("up_total", START_POINTS))
	fresh_state["up_dmg_acc"] = int(old_state.get("up_dmg_acc", 0))
	fresh_state["up_death_streak"] = int(old_state.get("up_death_streak", 0))
	var mhp: int = max_hp_for(fresh_state)
	var msh: int = max_shield_for(fresh_state)
	fresh_state["max_hp"] = mhp
	fresh_state["hp"] = mhp
	fresh_state["esm"] = msh
	fresh_state["es"] = float(msh)
	fresh_state["es_cd"] = 0.0
	fresh_state["hp_cd"] = 0.0
	fresh_state["hp_regen_acc"] = 0.0
	fresh_state["turbo_t"] = 0.0


static func max_hp_for(state: Dictionary) -> int:
	return BASE_HP + stat_level(state, STAT_HEALTH) * HP_PER_LEVEL


static func max_shield_for(state: Dictionary) -> int:
	return stat_level(state, STAT_SHIELD) * SHIELD_PER_LEVEL


static func shell_damage(state: Dictionary, fx: String) -> int:
	var base: float = float(BASE_POWER_DMG if fx == "power" else BASE_DMG)
	var lv: int = stat_level(state, STAT_POWER)
	var dmg: float = base * (1.0 + 0.18 * float(lv))
	if has_capstone(state, STAT_FIRE_RATE):
		# Twin Volley: 2 shells at 60% damage each = 120% total volley DPS
		dmg *= 0.60
	return maxi(1, int(round(dmg)))


static func fire_cooldown(state: Dictionary, fx: String) -> float:
	var lv: int = stat_level(state, STAT_FIRE_RATE)
	var cd: float = BASE_RELOAD * pow(0.88, float(lv))
	if fx == "overdrive":
		cd *= 0.64
	elif fx == "overheat":
		cd *= 1.50
	return maxf(0.18, cd)


static func shell_speed(state: Dictionary) -> float:
	var lv: int = stat_level(state, STAT_RANGE)
	var sp: float = BASE_SHELL_SPEED * (1.0 + 0.15 * float(lv))
	if has_capstone(state, STAT_RANGE):
		sp *= 1.15
	return sp


static func shell_life(state: Dictionary) -> float:
	var lv: int = stat_level(state, STAT_RANGE)
	var target_range: float = (BASE_SHELL_SPEED * BASE_SHELL_LIFE) * (1.0 + 0.18 * float(lv))
	return target_range / maxf(1.0, shell_speed(state))


static func splash_radius(state: Dictionary) -> float:
	return POWER_CAPSTONE_SPLASH if has_capstone(state, STAT_POWER) else 0.0


static func pellets(state: Dictionary) -> int:
	return 2 if has_capstone(state, STAT_FIRE_RATE) else 1


static func barrel_offset(state: Dictionary) -> float:
	return 0.24 if has_capstone(state, STAT_FIRE_RATE) else 0.0


static func move_speed(state: Dictionary) -> float:
	var lv: int = stat_level(state, STAT_MOBILITY)
	var sp: float = BASE_SPEED * (1.0 + 0.08 * float(lv))
	if float(state.get("turbo_t", 0.0)) > 0.0:
		sp *= MOBILITY_CAPSTONE_TURBO_MULT
	return sp


static func dash_cooldown(state: Dictionary) -> float:
	var lv: int = stat_level(state, STAT_MOBILITY)
	return maxf(1.6, BASE_DASH_CD * (1.0 - 0.10 * float(lv)))


static func dash_mult(state: Dictionary) -> float:
	return BASE_DASH_MULT * (MOBILITY_CAPSTONE_DASH_BONUS if has_capstone(state, STAT_MOBILITY) else 1.0)


static func on_dash_triggered(state: Dictionary) -> void:
	if has_capstone(state, STAT_MOBILITY):
		state["turbo_t"] = MOBILITY_CAPSTONE_TURBO_SEC


static func award_points(host: Node, id: int, amount: int, cap: int = MAX_TOTAL_POINTS) -> int:
	if not is_forge(host) or not host.players.has(id) or amount <= 0:
		return 0
	var s: Dictionary = host.players[id]
	var total: int = int(s.get("up_total", START_POINTS))
	var room: int = maxi(0, cap - total)
	var grant: int = mini(amount, room)
	if grant <= 0:
		return 0
	s["up"] = int(s.get("up", 0)) + grant
	s["up_total"] = total + grant
	return grant


static func on_damage_dealt(host: Node, shooter_id: int, dmg: int) -> void:
	if not is_forge(host) or not host.players.has(shooter_id) or dmg <= 0:
		return
	var s: Dictionary = host.players[shooter_id]
	var acc: int = int(s.get("up_dmg_acc", 0)) + dmg
	var earned: int = acc / DMG_PER_POINT
	s["up_dmg_acc"] = acc % DMG_PER_POINT
	if earned > 0:
		award_points(host, shooter_id, earned)


static func on_kill(host: Node, killer_id: int, victim_id: int) -> void:
	if not is_forge(host):
		return
	if host.players.has(killer_id) and killer_id != victim_id:
		var ks: Dictionary = host.players[killer_id]
		ks["up_death_streak"] = 0
		award_points(host, killer_id, KILL_POINTS)
	if host.players.has(victim_id):
		var vs: Dictionary = host.players[victim_id]
		var ds: int = int(vs.get("up_death_streak", 0)) + 1
		vs["up_death_streak"] = ds
		if ds >= CATCHUP_DEATHS:
			vs["up_death_streak"] = 0
			award_points(host, victim_id, 1)


static func on_supply_drop(host: Node, id: int) -> int:
	if not is_forge(host):
		return 0
	return award_points(host, id, SUPPLY_DROP_POINTS)


static func spend_point(host: Node, id: int, stat_idx: int) -> bool:
	if not is_forge(host) or not host.players.has(id):
		return false
	if stat_idx < 0 or stat_idx >= STAT_COUNT:
		return false
	var s: Dictionary = host.players[id]
	var pts: int = int(s.get("up", 0))
	if pts <= 0:
		return false
	var lvls: Array[int] = get_levels(s)
	if lvls[stat_idx] >= MAX_LEVEL:
		return false
	lvls[stat_idx] += 1
	s["ulv"] = lvls
	s["up"] = pts - 1
	if stat_idx == STAT_HEALTH:
		var new_mhp: int = max_hp_for(s)
		s["max_hp"] = new_mhp
		if int(s.get("hp", 0)) > 0 and not bool(host.sudden_death_active):
			s["hp"] = mini(new_mhp, int(s["hp"]) + HP_PER_LEVEL)
	elif stat_idx == STAT_SHIELD:
		var new_esm: int = max_shield_for(s)
		s["esm"] = new_esm
		if int(s.get("hp", 0)) > 0:
			s["es"] = minf(float(new_esm), float(s.get("es", 0.0)) + float(SHIELD_PER_LEVEL))
	if lvls[stat_idx] == MAX_LEVEL:
		var meta: Dictionary = STAT_META[stat_idx]
		host._room_feed_event("%s unlocked %s (%s MAX)!" % [
			str(s.get("name", "Player")), str(meta["capstone"]), str(meta["label"])
		], str(meta["color"]))
	return true


static func reset_build(host: Node, id: int) -> bool:
	if not is_forge(host) or not host.players.has(id):
		return false
	# Only allowed in Solo Practice (single human)
	if host._room_human_peers().size() > 1:
		return false
	var s: Dictionary = host.players[id]
	var total: int = maxi(START_POINTS, int(s.get("up_total", START_POINTS)))
	s["ulv"] = default_levels()
	s["up"] = total
	s["up_total"] = total
	s["max_hp"] = BASE_HP
	if int(s.get("hp", 0)) > 0:
		s["hp"] = BASE_HP
	s["esm"] = 0
	s["es"] = 0.0
	s["es_cd"] = 0.0
	s["hp_cd"] = 0.0
	s["turbo_t"] = 0.0
	return true


static func grant_practice_points(host: Node, id: int, amount: int = 5) -> bool:
	if not is_forge(host) or not host.players.has(id):
		return false
	if host._room_human_peers().size() > 1:
		return false
	return award_points(host, id, amount, PRACTICE_MAX_POINTS) > 0


static func absorb_shield_damage(state: Dictionary, raw_dmg: int) -> Dictionary:
	state["es_cd"] = SHIELD_REGEN_DELAY
	state["hp_cd"] = HEALTH_CAPSTONE_REGEN_DELAY
	var cur_es: float = float(state.get("es", 0.0))
	if cur_es <= 0.0 or raw_dmg <= 0:
		return {"shield_dmg": 0, "hp_dmg": raw_dmg}
	var eff_dmg: int = raw_dmg
	if has_capstone(state, STAT_SHIELD):
		eff_dmg = maxi(1, int(round(float(raw_dmg) * SHIELD_CAPSTONE_REDUCE)))
	var absorbed: int = mini(eff_dmg, int(ceilf(cur_es)))
	var new_es: float = maxf(0.0, cur_es - float(eff_dmg))
	var leftover: int = maxi(0, eff_dmg - absorbed)
	state["es"] = new_es
	return {"shield_dmg": absorbed, "hp_dmg": leftover}


static func tick_player(host: Node, id: int, delta: float) -> void:
	if not is_forge(host) or not host.players.has(id):
		return
	var s: Dictionary = host.players[id]
	if float(s.get("turbo_t", 0.0)) > 0.0:
		s["turbo_t"] = maxf(0.0, float(s["turbo_t"]) - delta)
	if int(s.get("hp", 0)) <= 0:
		return
	# Energy Shield regen
	var esm: int = int(s.get("esm", max_shield_for(s)))
	if esm > 0:
		var es_cd: float = maxf(0.0, float(s.get("es_cd", 0.0)) - delta)
		s["es_cd"] = es_cd
		if es_cd <= 0.0 and float(s.get("es", 0.0)) < float(esm):
			s["es"] = minf(float(esm), float(s.get("es", 0.0)) + SHIELD_REGEN_RATE * delta)
	# Health Lv 5 Capstone: Field Regen
	if has_capstone(s, STAT_HEALTH) and not bool(host.sudden_death_active):
		var hp_cd: float = maxf(0.0, float(s.get("hp_cd", 0.0)) - delta)
		s["hp_cd"] = hp_cd
		var mhp: int = int(s.get("max_hp", max_hp_for(s)))
		if hp_cd <= 0.0 and int(s["hp"]) < mhp:
			var acc: float = float(s.get("hp_regen_acc", 0.0)) + HEALTH_CAPSTONE_REGEN_RATE * delta
			var whole: int = int(floor(acc))
			s["hp_regen_acc"] = acc - float(whole)
			if whole > 0:
				var before: int = int(s["hp"])
				s["hp"] = mini(mhp, before + whole)
				var healed: int = int(s["hp"]) - before
				if healed > 0:
					s["healed"] = int(s.get("healed", 0)) + healed


static func bot_spend_points(host: Node, bot_id: int) -> void:
	if not is_forge(host) or not host.players.has(bot_id):
		return
	var s: Dictionary = host.players[bot_id]
	var pts: int = int(s.get("up", 0))
	if pts <= 0:
		return
	var arch_idx: int = absi(bot_id) % BOT_ARCHETYPES.size()
	var prio: Array = BOT_ARCHETYPES[arch_idx]
	# Spend points greedily along archetype priority (push top stats toward Capstone)
	var guard: int = 0
	while int(s.get("up", 0)) > 0 and guard < 32:
		guard += 1
		var spent: bool = false
		var lvls: Array[int] = get_levels(s)
		# First get primary stat to 3, secondary to 2, then push primary to 5, etc.
		for st_idx in prio:
			var idx: int = int(st_idx)
			if lvls[idx] < MAX_LEVEL:
				if spend_point(host, bot_id, idx):
					spent = true
					break
		if not spent:
			break
