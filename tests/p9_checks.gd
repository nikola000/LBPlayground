extends SceneTree
## Headless verification for Sprint 04 P9:
## Ranks (10 tiers from XP), Skins (6 achievement-unlocked finishes preserving team color),
## invalid value clamping, and protocol v10 snapshot indices 26 (rank) and 27 (skin).

const ProgressionSystem = preload("res://scripts/progression_system.gd")
const StylizedMaterials = preload("res://scripts/stylized_materials.gd")
const TankVisuals = preload("res://scripts/tank_visuals.gd")
const ArenaVisuals = preload("res://scripts/arena_visuals.gd")

var _checks: int = 0
var _failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)
		push_error("P9_CHECK FAIL: " + msg)


func _rgb_dist(a: Color, b: Color) -> float:
	var dr: float = a.r - b.r
	var dg: float = a.g - b.g
	var db: float = a.b - b.b
	return sqrt(dr * dr + dg * dg + db * db)


func _init() -> void:
	# 1. XP formula & 10-rank progression
	_check(ProgressionSystem.RANKS.size() == 10, "expected 10 ranks")
	_check(ProgressionSystem.xp_for_stats({"total_kills": 3, "matches_won": 1, "total_dmg": 250}) == 82, "xp formula kills*10 + wins*50 + dmg/100")
	_check(ProgressionSystem.xp_for_stats({"total_kills": -5, "matches_won": -2, "total_dmg": -999}) == 0, "negative stats clamp XP to 0")
	_check(ProgressionSystem.rank_for_xp(0) == 0, "0 XP -> Recruit")
	_check(ProgressionSystem.rank_for_xp(99) == 0, "99 XP -> Recruit")
	_check(ProgressionSystem.rank_for_xp(100) == 1, "100 XP -> Private")
	_check(ProgressionSystem.rank_for_xp(300) == 2, "300 XP -> Corporal")
	_check(ProgressionSystem.rank_for_xp(600) == 3, "600 XP -> Sergeant")
	_check(ProgressionSystem.rank_for_xp(1100) == 4, "1100 XP -> Lieutenant")
	_check(ProgressionSystem.rank_for_xp(1800) == 5, "1800 XP -> Captain")
	_check(ProgressionSystem.rank_for_xp(2800) == 6, "2800 XP -> Major")
	_check(ProgressionSystem.rank_for_xp(4200) == 7, "4200 XP -> Colonel")
	_check(ProgressionSystem.rank_for_xp(6000) == 8, "6000 XP -> Brigadier")
	_check(ProgressionSystem.rank_for_xp(8500) == 9, "8500 XP -> LB General")
	_check(ProgressionSystem.rank_for_xp(999999) == 9, "huge XP stays at LB General")
	_check(ProgressionSystem.rank_name(0) == "Recruit" and ProgressionSystem.rank_name(9) == "LB General", "rank endpoint names match plan")

	# 2. Clamping invalid values
	_check(ProgressionSystem.clamp_rank(-42) == 0, "negative rank clamps to 0")
	_check(ProgressionSystem.clamp_rank(99) == 9, "overflow rank clamps to 9")
	_check(ProgressionSystem.clamp_skin(-5) == 0, "negative skin clamps to 0")
	_check(ProgressionSystem.clamp_skin(77) == ProgressionSystem.SKIN_COUNT - 1, "overflow skin clamps to max")

	# 3. Skin achievement unlocks
	_check(ProgressionSystem.SKIN_COUNT == 6, "expected 6 skins")
	var empty_stats: Dictionary = {}
	_check(ProgressionSystem.is_skin_unlocked(0, empty_stats), "Matte unlocked by default")
	for si in range(1, ProgressionSystem.SKIN_COUNT):
		_check(not ProgressionSystem.is_skin_unlocked(si, empty_stats), "skin %d locked with empty stats" % si)
		_check(ProgressionSystem.effective_skin(si, empty_stats) == 0, "locked skin %d falls back to Matte" % si)
		_check(ProgressionSystem.is_skin_unlocked(si, empty_stats, true), "dev override unlocks skin %d" % si)
	_check(ProgressionSystem.is_skin_unlocked(1, {"total_kills": 25}), "Urban Camo unlocks at 25 kills")
	_check(ProgressionSystem.is_skin_unlocked(2, {"best_streak": 5}), "Hazard Stripes unlocks at 5 streak")
	_check(ProgressionSystem.is_skin_unlocked(3, {"matches_won": 10}), "Carbon unlocks at 10 wins")
	_check(ProgressionSystem.is_skin_unlocked(4, {"matches_played": 50}), "Gold Trim unlocks at 50 matches")
	_check(ProgressionSystem.is_skin_unlocked(5, {"matches_played": 100}), "LB Chrome unlocks at 100 matches")
	_check(ProgressionSystem.SKIN_LB_CHROME == 5, "SKIN_LB_CHROME constant is index 5")
	_check(ProgressionSystem.skin_name(ProgressionSystem.SKIN_LB_CHROME) == "LB Chrome", "skin 5 name is LB Chrome")
	_check(ProgressionSystem.skin_short(ProgressionSystem.SKIN_LB_CHROME) == "CHROME", "skin 5 short is CHROME")

	# 4. Material override preserves dominant team colors, produces valid textures & upgrades Gold Trim / LB Chrome
	var team_blue := Color("3b82f6")
	var team_red := Color("ef4444")
	var body_mat := StylizedMaterials.tank_armor_material(team_blue)
	var trim_mat := StylizedMaterials.tank_armor_material(team_blue.darkened(0.32))
	var gun_mat := StylizedMaterials.tank_gunmetal_slot_material()
	for si in range(ProgressionSystem.SKIN_COUNT):
		ProgressionSystem.apply_skin_to_materials(body_mat, trim_mat, team_blue, si, gun_mat)
		_check(body_mat.albedo_texture != null, "skin %d assigns armor texture" % si)
		_check(_rgb_dist(body_mat.albedo_color, team_blue) < 0.25, "skin %d keeps blue team color dominant (dist=%.3f)" % [si, _rgb_dist(body_mat.albedo_color, team_blue)])
		ProgressionSystem.apply_skin_to_materials(body_mat, trim_mat, team_red, si, gun_mat)
		_check(_rgb_dist(body_mat.albedo_color, team_red) < 0.25, "skin %d keeps red team color dominant (dist=%.3f)" % [si, _rgb_dist(body_mat.albedo_color, team_red)])
		_check(body_mat.albedo_color.r > body_mat.albedo_color.b, "skin %d keeps red > blue on red team" % si)
	# Verify Gold Trim metallic + emissive on trim & barrel/ring gun_mat
	ProgressionSystem.apply_skin_to_materials(body_mat, trim_mat, team_blue, ProgressionSystem.SKIN_GOLD_TRIM, gun_mat)
	_check(trim_mat.metallic >= 0.80 and trim_mat.roughness <= 0.25, "Gold Trim trim_mat is strong metallic gold")
	_check(trim_mat.emission.r >= 0.14, "Gold Trim trim_mat has subtle gold emissive glow")
	_check(gun_mat.metallic >= 0.80 and gun_mat.roughness <= 0.25, "Gold Trim gun_mat (barrel + turret ring) is metallic gold")
	_check(gun_mat.emission.r >= 0.12, "Gold Trim gun_mat has gold emissive glow")
	# Verify LB Chrome neutral titanium/chrome finish + dedicated procedural texture
	ProgressionSystem.apply_skin_to_materials(body_mat, trim_mat, team_blue, ProgressionSystem.SKIN_LB_CHROME, gun_mat)
	_check(body_mat.metallic >= 0.65 and body_mat.roughness <= 0.25, "LB Chrome body_mat is brushed metallic chrome")
	_check(trim_mat.metallic >= 0.80 and trim_mat.roughness <= 0.22, "LB Chrome trim_mat is silver/chrome trim")
	_check(body_mat.albedo_texture != StylizedMaterials.tank_skin_tex(ProgressionSystem.SKIN_MATTE), "LB Chrome uses dedicated brushed chrome + asphalt texture")

	# 4b. Sniper CLOAK semi-transparent ghost visual (self & teammates) + clean opaque restore
	var ghost_root := Node3D.new()
	root.add_child(ghost_root)
	var tv: Dictionary = TankVisuals.build_model(ghost_root, team_blue)
	ArenaVisuals.set_tank_color(tv, team_blue)
	ArenaVisuals.set_tank_skin(tv, ProgressionSystem.SKIN_GOLD_TRIM)
	var entries: Array = tv.get("cloak_entries", [])
	_check(entries.size() >= 15, "tank visual tracks cloakable mesh entries (got %d)" % entries.size())
	var ghost_mat: StandardMaterial3D = StylizedMaterials.tank_cloak_ghost_material()
	_check(ghost_mat.transparency == BaseMaterial3D.TRANSPARENCY_ALPHA, "cloak ghost material uses TRANSPARENCY_ALPHA")
	_check(ghost_mat.albedo_color.a >= 0.28 and ghost_mat.albedo_color.a <= 0.42, "cloak ghost alpha near 0.35 (got %.2f)" % ghost_mat.albedo_color.a)
	_check(ghost_mat.emission_enabled and ghost_mat.emission_energy_multiplier > 0.3, "cloak ghost has subtle emissive glow")
	var sample_mi: MeshInstance3D = entries[0][0]
	var orig_mat: Material = entries[0][1]
	var orig_shadow: int = int(entries[0][2])
	TankVisuals.set_cloak(tv, true)
	_check(bool(tv.get("is_cloaked", false)), "set_cloak(true) marks visual cloaked")
	_check(sample_mi.material_override == ghost_mat, "cloaked mesh switches to ghost material")
	_check(sample_mi.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF, "cloaked mesh disables opaque shadow")
	TankVisuals.set_cloak(tv, false)
	_check(not bool(tv.get("is_cloaked", true)), "set_cloak(false) clears cloaked flag")
	_check(sample_mi.material_override == orig_mat, "uncloaked mesh restores original opaque material")
	_check(sample_mi.cast_shadow == orig_shadow, "uncloaked mesh restores original shadow casting")
	# Resetting animation while cloaked also cleanly restores opaque materials & Gold Trim base emission
	TankVisuals.set_cloak(tv, true)
	TankVisuals.reset_anim(tv)
	_check(not bool(tv.get("is_cloaked", true)) and sample_mi.material_override == orig_mat, "reset_anim cleanly uncloaks tank")
	_check((tv["trim_mat"] as StandardMaterial3D).emission.r >= 0.14, "reset_anim preserves Gold Trim base emission")
	ghost_root.queue_free()

	# 5. Protocol v10 snapshot tuple structure & clamping
	var game_scene: PackedScene = preload("res://scenes/main.tscn")
	var game: Node = game_scene.instantiate()
	game.is_dedicated = true
	root.add_child(game)
	_check(game.PROTOCOL_VERSION == 10, "PROTOCOL_VERSION bumped to 10")
	var room = game._create_room_internal(101, true, "ffa", 0, "normal", true)
	game._bind_room(room)
	var p: Dictionary = game._initial_player(0, 0)
	p["rank"] = 999
	p["skin"] = -12
	game.players[101] = p
	var full_snap: Dictionary = game._make_snapshot(true, true)
	var f_entry: Array = full_snap["p"][101]
	_check(f_entry.size() == 28, "full snapshot player tuple has 28 fields (got %d)" % f_entry.size())
	_check(int(f_entry[26]) == 9, "snapshot clamps rank 999 -> 9 (got %s)" % str(f_entry[26]))
	_check(int(f_entry[27]) == 0, "snapshot clamps skin -12 -> 0 (got %s)" % str(f_entry[27]))
	var slim_snap: Dictionary = game._make_snapshot(false, false)
	var s_entry: Array = slim_snap["p"][101]
	_check(s_entry.size() == 15, "slim 15 Hz snapshot tuple stays 15 fields (got %d)" % s_entry.size())
	game._unbind_room(room)
	game.queue_free()

	print("P9_CHECKS checks=%d failures=%s" % [_checks, str(_failures)])
	quit(0 if _failures.is_empty() else 1)
