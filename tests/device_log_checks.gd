extends SceneTree

const DeviceLogScript = preload("res://scripts/device_log.gd")
const MAIN_SCENE = preload("res://scenes/main.tscn")

var checks: int = 0
var failures: Array[String] = []


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _clear_dir(dir_path: String) -> void:
	var abs_dir: String = ProjectSettings.globalize_path(dir_path)
	if not DirAccess.dir_exists_absolute(abs_dir):
		return
	var da := DirAccess.open(abs_dir)
	if da == null:
		return
	da.list_dir_begin()
	var name: String = da.get_next()
	while not name.is_empty():
		if not da.current_is_dir():
			DirAccess.remove_absolute(abs_dir.path_join(name))
		name = da.get_next()
	da.list_dir_end()
	DirAccess.remove_absolute(abs_dir)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var tmp_log_dir: String = "user://test_device_log_%d" % Time.get_ticks_msec()
	var tmp_rep_dir: String = "user://test_reports_%d" % Time.get_ticks_msec()
	var dl := DeviceLogScript.new()
	dl.configure_paths(tmp_log_dir, 1024)
	dl.set_meta_header("1.0.29", 60, false, "unit=1")

	# 1. Ring buffer cap (MAX_RING_LINES)
	for i in range(DeviceLogScript.MAX_RING_LINES + 40):
		dl.log_event("TEST", "line_%04d payload_0123456789" % i)
	var lines: Array[String] = dl.get_ring_lines()
	_check(lines.size() == DeviceLogScript.MAX_RING_LINES, "ring buffer capped at MAX_RING_LINES (%d)" % lines.size())
	_check(lines[0].find("line_0040") != -1, "oldest lines evicted from ring buffer")

	# 2. Log file rotation
	var cur_path: String = tmp_log_dir.path_join("lbtanks.log")
	var prev_path: String = tmp_log_dir.path_join("lbtanks.1.log")
	_check(FileAccess.file_exists(cur_path), "current log file created")
	_check(FileAccess.file_exists(prev_path), "rotated log file lbtanks.1.log created")
	var cur_f := FileAccess.open(cur_path, FileAccess.READ)
	var prev_f := FileAccess.open(prev_path, FileAccess.READ)
	_check(cur_f != null and cur_f.get_length() <= 1024, "current log file bounded by max_file_bytes")
	_check(prev_f != null and prev_f.get_length() <= 1024, "rotated log file bounded by max_file_bytes")
	if cur_f != null:
		cur_f.close()
	if prev_f != null:
		prev_f.close()

	# 3. Report payload 64 KB cap (including multi-byte UTF-8 chars)
	dl.clear_ring()
	var big_utf8: String = "ČĆŽŠĐ_".repeat(120)
	for _j in range(160):
		dl.log_event("BIG", big_utf8)
	var payload: String = dl.build_report_payload()
	var p_bytes: int = payload.to_utf8_buffer().size()
	_check(p_bytes > 0 and p_bytes <= DeviceLogScript.MAX_REPORT_BYTES, "report payload capped <= 64KB (%d)" % p_bytes)
	_check(payload.begins_with("=== LBTANKS DEVICE REPORT ==="), "report payload contains metadata header")
	_check(payload.find("app=1.0.29") != -1, "report payload includes app version")

	# 4. Server report saving & 64 KB cap & pruning oldest files
	var oversized: String = "X".repeat(DeviceLogScript.MAX_REPORT_BYTES + 12000)
	var last_code: String = ""
	for k in range(8):
		last_code = DeviceLogScript.save_server_report(10 + k, "Tester%d" % k, "AB12", oversized if k == 0 else ("msg_%d" % k), tmp_rep_dir, 5)
		_check(last_code.begins_with("R-") and last_code.length() == 6, "report code format R-XXXX (%s)" % last_code)
	var abs_rep: String = ProjectSettings.globalize_path(tmp_rep_dir)
	var da := DirAccess.open(abs_rep)
	var rep_files: Array[String] = []
	if da != null:
		da.list_dir_begin()
		var fn: String = da.get_next()
		while not fn.is_empty():
			if not da.current_is_dir() and fn.ends_with(".log"):
				rep_files.append(fn)
			fn = da.get_next()
		da.list_dir_end()
	_check(rep_files.size() == 5, "prune_reports keeps max_files=5 (%d)" % rep_files.size())
	var oversized_cap_code: String = DeviceLogScript.save_server_report(99, "CapTest", "CD34", oversized, tmp_rep_dir, 6)
	_check(oversized_cap_code.begins_with("R-"), "oversized report accepted with truncation")
	var newest_path: String = ""
	da = DirAccess.open(abs_rep)
	if da != null:
		da.list_dir_begin()
		var fn2: String = da.get_next()
		while not fn2.is_empty():
			if not da.current_is_dir() and fn2.ends_with("_" + oversized_cap_code.substr(2) + ".log"):
				newest_path = tmp_rep_dir.path_join(fn2)
			fn2 = da.get_next()
		da.list_dir_end()
	_check(not newest_path.is_empty(), "saved oversized report file located")
	if not newest_path.is_empty():
		var nf := FileAccess.open(newest_path, FileAccess.READ)
		_check(nf != null and nf.get_length() <= DeviceLogScript.MAX_REPORT_BYTES + 256, "server report file capped to 64KB + header")
		if nf != null:
			nf.close()

	# 5. Per-peer 60s rate limiting
	var last_map: Dictionary = {}
	_check(DeviceLogScript.can_accept_report(last_map, 2, 10000), "first report allowed")
	last_map[2] = 10000
	_check(not DeviceLogScript.can_accept_report(last_map, 2, 10000 + 59999), "second report blocked inside 60s")
	_check(DeviceLogScript.can_accept_report(last_map, 3, 10000 + 1000), "different peer allowed immediately")
	_check(DeviceLogScript.can_accept_report(last_map, 2, 10000 + 60000), "same peer allowed after 60s")

	# 6. UI buttons & main.gd wiring
	var host := MAIN_SCENE.instantiate()
	host.is_dedicated = false
	root.add_child(host)
	await process_frame
	_check(is_instance_valid(host.send_report_btn), "Settings SEND REPORT button built")
	_check(is_instance_valid(host.hud_menu_report_btn), "Hamburger SEND REPORT button built")
	_check(host.has_method("submit_client_report"), "main has submit_client_report RPC")
	_check(host.has_method("report_result"), "main has report_result RPC")
	host.queue_free()
	await process_frame

	dl.free()
	_clear_dir(tmp_log_dir)
	_clear_dir(tmp_rep_dir)

	print("DEVICE_LOG_CHECKS=%d failures=%s" % [checks, failures])
	quit(0 if failures.is_empty() else 1)
