extends SceneTree
## Headless unit tests for Sprint 04 P8:
## - Burnt tank wrecks (cap = 6, LOW lifetime 2s & no smoke, HIGH lifetime 5s & smoke + sink)
## - MultiMesh track marks (256 ring buffer, 6s alpha fade, LOW disables & clears)
## - Procedural music (3 seamless looping WAV tracks, dedicated Music bus, volume slider & track picker)

const BattlefieldFx = preload("res://scripts/battlefield_fx.gd")
const MusicManager = preload("res://scripts/music_manager.gd")
const MapData = preload("res://scripts/map_data.gd")

var _checks: int = 0
var _failures: Array[String] = []


class MockArenaVisuals:
	var smoke_calls: int = 0

	func spawn_smoke_puffs(_host: Node, _parent: Node3D, _pos: Vector2, _col: Color, _cnt: int, _y: float, _s0: float, _s1: float, _vy: float, _spread: float, _life: float, _drift: Vector2 = Vector2.ZERO) -> void:
		smoke_calls += 1


class MockHost extends Node3D:
	var world_root: Node3D = null
	var map_data: Dictionary = {}
	var graphics_low: bool = false
	var camera: Camera3D = null
	var wreck_list: Array[Dictionary] = []
	var track_sys: Dictionary = {}
	var last_tread_pos: Dictionary = {}
	var targets: Dictionary = {}
	var turret_world_yaws: Dictionary = {}
	var ArenaVisuals: Variant = null


func _check(cond: bool, msg: String) -> void:
	_checks += 1
	if not cond:
		_failures.append(msg)


func _init() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := MockHost.new()
	var world := Node3D.new()
	root.add_child(host)
	host.add_child(world)
	host.world_root = world
	host.map_data = MapData.load_map()
	var av := MockArenaVisuals.new()
	host.ArenaVisuals = av

	# 1. Wreck cap enforcement (MAX_WRECKS = 6)
	host.graphics_low = false
	for i in range(9):
		BattlefieldFx.spawn_wreck(host, Vector2(float(i) * 4.0, 0.0), 0.3, 0.8, i % 6)
	_check(host.wreck_list.size() == BattlefieldFx.MAX_WRECKS, "wreck cap holds at %d (got %d)" % [BattlefieldFx.MAX_WRECKS, host.wreck_list.size()])
	_check(is_equal_approx((host.wreck_list[0]["pos"] as Vector2).x, 12.0), "oldest 3 wrecks evicted in FIFO order")
	# Ensure zero collision bodies inside wreck hierarchy
	var has_col: bool = false
	for entry in host.wreck_list:
		var wr: Node3D = entry["root"] as Node3D
		if wr.find_children("*", "CollisionObject3D", true, false).size() > 0:
			has_col = true
	_check(not has_col, "wrecks are visual-only with zero CollisionObject3D nodes")

	# 2. Wreck HIGH lifetime (5s), smoke emitted, and sink near end
	var av_before: int = av.smoke_calls
	BattlefieldFx.step_wrecks(host, 0.5)
	_check(av.smoke_calls > av_before, "HIGH graphics wrecks emit smoke")
	BattlefieldFx.step_wrecks(host, 4.0)
	_check(host.wreck_list.size() == BattlefieldFx.MAX_WRECKS, "HIGH graphics wrecks still alive at 4.5s")
	var sample_y: float = (host.wreck_list[0]["root"] as Node3D).position.y
	_check(sample_y < float(host.wreck_list[0]["base_y"]), "HIGH graphics wrecks sink into ground during final second")
	BattlefieldFx.step_wrecks(host, 0.6)
	_check(host.wreck_list.is_empty(), "HIGH graphics wrecks expire and clean up after 5.0s")

	# 3. Wreck LOW lifetime (2s) and zero smoke
	host.graphics_low = true
	av.smoke_calls = 0
	BattlefieldFx.spawn_wreck(host, Vector2(0.0, 0.0), 0.0, 0.5, 0)
	BattlefieldFx.step_wrecks(host, 1.0)
	_check(av.smoke_calls == 0, "LOW graphics wrecks emit no smoke")
	_check(host.wreck_list.size() == 1, "LOW graphics wreck still alive at 1.0s")
	BattlefieldFx.step_wrecks(host, 1.1)
	_check(host.wreck_list.is_empty(), "LOW graphics wreck expires after 2.0s")

	# 4. Victim pose lookup prefers non-killer tank
	host.targets = {
		1: [Vector2(0.2, 0.0), 0.5, 0.6, 100, 0, 0, 0, 0, 0.0, 0, 0.0, 0.0, "", 0, "A", 0, 0, 0, 0, 0, 0, 0.0, 0, 0, 0],
		2: [Vector2(0.5, 0.0), 1.4, -0.7, 0, 0, 0, 1, 0, 0.0, 0, 0.0, 0.0, "", 0, "B", 0, 0, 0, 0, 0, 0, 0.0, 0, 0, 2],
	}
	var vpose: Dictionary = BattlefieldFx.find_victim_pose(host, Vector2(0.4, 0.0), 1)
	_check(int(vpose["class_idx"]) == 2 and is_equal_approx(float(vpose["hull_yaw"]), 1.4), "find_victim_pose prefers victim over killer")

	# 5. MultiMesh track ring buffer, fade-out & LOW disable
	host.graphics_low = false
	host.track_sys = BattlefieldFx.create_track_system(world)
	var mm: MultiMesh = host.track_sys["mm"] as MultiMesh
	var mmi: MultiMeshInstance3D = host.track_sys["node"] as MultiMeshInstance3D
	_check(mm != null and mm.instance_count == BattlefieldFx.TRACK_MAX_INSTANCES, "track MultiMesh has 256 instances")
	_check(mmi.visible, "track MultiMesh visible on HIGH graphics")
	var placed: bool = BattlefieldFx.place_tracks(host, 1, Vector2(0.0, 0.0), 0.0, 0.0)
	_check(placed and int(host.track_sys["active"]) == 2, "placing tracks creates left/right pair")
	var a_init: float = float((host.track_sys["alphas"] as PackedFloat32Array)[0])
	_check(a_init > 0.45, "fresh track decal starts visible (alpha=%.2f)" % a_init)
	BattlefieldFx.step_tracks(host.track_sys, 3.0)
	var a_mid: float = float((host.track_sys["alphas"] as PackedFloat32Array)[0])
	_check(a_mid > 0.10 and a_mid < a_init, "track decal fades over time (%.2f -> %.2f)" % [a_init, a_mid])
	BattlefieldFx.step_tracks(host.track_sys, 3.2)
	_check(int(host.track_sys["active"]) == 0, "track decals expire completely after 6s")
	BattlefieldFx.place_tracks(host, 1, Vector2(5.0, 0.0), 0.0, 0.0)
	_check(int(host.track_sys["active"]) == 2, "new tracks placed after moving >= step distance")
	host.graphics_low = true
	BattlefieldFx.set_tracks_enabled(host.track_sys, false)
	_check(not mmi.visible and int(host.track_sys["active"]) == 0, "LOW graphics hides & clears track MultiMesh")
	_check(not BattlefieldFx.place_tracks(host, 1, Vector2(10.0, 0.0), 0.0, 0.0), "LOW graphics skips placing new tracks")

	# 6. Music bus, volume slider & seamless procedural tracks
	var bus_idx: int = MusicManager.ensure_bus()
	_check(bus_idx >= 0 and AudioServer.get_bus_name(bus_idx) == "Music", "Music audio bus exists")
	_check(AudioServer.get_bus_send(bus_idx) == "Master", "Music bus routes to Master")
	MusicManager.apply_volume(0.0, true)
	_check(AudioServer.is_bus_mute(bus_idx), "Music bus mutes at 0%")
	MusicManager.apply_volume(0.40, true)
	_check(not AudioServer.is_bus_mute(bus_idx), "Music bus unmutes at 40%")
	_check(absf(AudioServer.get_bus_volume_db(bus_idx) - linear_to_db(0.40)) < 0.05, "Music bus dB matches 40% slider")
	MusicManager.apply_volume(0.80, false)
	_check(AudioServer.is_bus_mute(bus_idx), "Music bus mutes when global sound OFF")

	var tracks: Dictionary = MusicManager.build_tracks()
	for tname in ["menu", "match", "intense"]:
		_check(tracks.has(tname) and tracks[tname] is AudioStreamWAV, "procedural track '%s' built" % tname)
		var wav: AudioStreamWAV = tracks[tname] as AudioStreamWAV
		_check(wav.loop_mode == AudioStreamWAV.LOOP_FORWARD and wav.data.size() > 10000, "track '%s' loops seamlessly (%d bytes)" % [tname, wav.data.size()])

	_check(MusicManager.pick_track(false, true, false, false, 300.0, false) == "menu", "disconnected plays menu music")
	_check(MusicManager.pick_track(true, true, false, false, 300.0, false) == "menu", "lobby plays menu music")
	_check(MusicManager.pick_track(true, false, true, true, 0.0, false) == "menu", "finished match plays menu music")
	_check(MusicManager.pick_track(true, false, true, false, 180.0, false) == "match", "active match plays match music")
	_check(MusicManager.pick_track(true, false, true, false, 29.0, false) == "intense", "final 30s plays intense music")
	_check(MusicManager.pick_track(true, false, true, false, 10.0, false, false) == "match", "unlimited-time mode ignores 30s intense switch")
	_check(MusicManager.pick_track(true, false, true, false, 0.0, true) == "intense", "sudden death plays intense music")

	host.free()
	print("P8_CHECKS checks=%d failures=%s" % [_checks, str(_failures)])
	quit(0 if _failures.is_empty() else 1)
