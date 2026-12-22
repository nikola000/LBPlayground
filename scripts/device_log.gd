extends Node
## Persistent device diagnostics logger (ring buffer + rotating log file + ENet report helpers).
## Registered as autoload `DeviceLog` so boot, crashes, warnings, and network events are captured.

const LOG_DIR: String = "user://logs"
const LOG_PATH: String = "user://logs/lbtanks.log"
const LOG_PREV_PATH: String = "user://logs/lbtanks.1.log"
const MAX_FILE_BYTES: int = 262144  # 256 KB x 2 files = 512 KB max
const MAX_RING_LINES: int = 500
const MAX_REPORT_BYTES: int = 65536  # 64 KB cap per ENet client report
const REPORT_DIR: String = "user://reports"
const MAX_REPORTS: int = 200
const REPORT_COOLDOWN_MS: int = 60000  # 1 report per 60s per peer

var _mutex: Mutex = Mutex.new()
var _ring: Array[String] = []
var _logger: _EngineLogger = null
var _meta_header: String = ""
var _log_dir: String = LOG_DIR
var _log_path: String = LOG_PATH
var _log_prev_path: String = LOG_PREV_PATH
var _max_file_bytes: int = MAX_FILE_BYTES
var _file_enabled: bool = true
var _last_report_code: String = ""


class _EngineLogger extends Logger:
	var owner_ref: WeakRef

	func _init(owner_node: Node) -> void:
		owner_ref = weakref(owner_node)

	func _log_message(message: String, error: bool) -> void:
		var owner: Node = owner_ref.get_ref() as Node
		if owner == null:
			return
		var trimmed: String = message.strip_edges()
		if trimmed.is_empty():
			return
		owner.call("_append_raw", "ERR" if error else "OUT", trimmed)

	func _log_error(
		function: String,
		file: String,
		line: int,
		code: String,
		rationale: String,
		_editor_notify: bool,
		error_type: int,
		script_backtraces: Array[ScriptBacktrace]
	) -> void:
		var owner: Node = owner_ref.get_ref() as Node
		if owner == null:
			return
		var level: String = "WARN" if error_type == ERROR_TYPE_WARNING else "ERROR"
		var detail: String = rationale if not rationale.is_empty() else code
		var msg: String = "%s (%s:%d %s)" % [detail, file.get_file(), line, function]
		if not script_backtraces.is_empty():
			var bt_txt: String = str(script_backtraces[0]).strip_edges()
			if not bt_txt.is_empty():
				msg += " | " + bt_txt.replace("\n", " -> ")
		owner.call("_append_raw", level, msg)


func _ready() -> void:
	_ensure_dir(_log_dir)
	var is_headless: bool = DisplayServer.get_name() == "headless"
	var vp_size := Vector2i.ZERO
	if not is_headless and get_viewport() != null:
		vp_size = Vector2i(get_viewport().get_visible_rect().size)
	_meta_header = "os=%s model=%s ver=%s screen=%dx%d" % [
		OS.get_name(),
		OS.get_model_name(),
		OS.get_version(),
		vp_size.x,
		vp_size.y,
	]
	if not is_headless and OS.has_method("add_logger"):
		_logger = _EngineLogger.new(self)
		OS.add_logger(_logger)
	log_event("BOOT", _meta_header)


func _exit_tree() -> void:
	if _logger != null and OS.has_method("remove_logger"):
		OS.remove_logger(_logger)
		_logger = null


func _notification(what: int) -> void:
	if what == NOTIFICATION_CRASH:
		log_event("CRASH", "Uncaught crash notification received")
	elif what == NOTIFICATION_WM_CLOSE_REQUEST:
		log_event("EXIT", "Window close requested")


func set_meta_header(app_version: String, fps_limit: int, graphics_low: bool, extra: String = "") -> void:
	var vp_size := Vector2i.ZERO
	if DisplayServer.get_name() != "headless" and get_viewport() != null:
		vp_size = Vector2i(get_viewport().get_visible_rect().size)
	var base := "app=%s os=%s model=%s osver=%s screen=%dx%d fps_lim=%d gfx=%s" % [
		app_version,
		OS.get_name(),
		OS.get_model_name(),
		OS.get_version(),
		vp_size.x,
		vp_size.y,
		fps_limit,
		"LOW" if graphics_low else "HIGH",
	]
	if not extra.is_empty():
		base += " " + extra
	_mutex.lock()
	_meta_header = base
	_mutex.unlock()


func configure_paths(dir_path: String, max_file_bytes: int = MAX_FILE_BYTES) -> void:
	_mutex.lock()
	_log_dir = dir_path
	_log_path = dir_path.path_join("lbtanks.log")
	_log_prev_path = dir_path.path_join("lbtanks.1.log")
	_max_file_bytes = maxi(256, max_file_bytes)
	_ensure_dir(_log_dir)
	_mutex.unlock()


func log_event(tag: String, message: String) -> void:
	_append_raw(tag, message)


func _append_raw(level: String, message: String) -> void:
	var ts: String = Time.get_datetime_string_from_system(true)
	var clean_msg: String = message.replace("\r", " ").strip_edges()
	if clean_msg.length() > 1024:
		clean_msg = clean_msg.substr(0, 1024) + "..."
	var line: String = "[%s] [%s] %s" % [ts, level, clean_msg]
	_mutex.lock()
	_ring.append(line)
	if _ring.size() > MAX_RING_LINES:
		_ring.remove_at(0)
	if _file_enabled:
		_write_line_unlocked(line + "\n")
	_mutex.unlock()


func _write_line_unlocked(line_nl: String) -> void:
	var line_bytes: int = line_nl.to_utf8_buffer().size()
	var current_size: int = 0
	if FileAccess.file_exists(_log_path):
		var rf := FileAccess.open(_log_path, FileAccess.READ)
		if rf != null:
			current_size = rf.get_length()
			rf.close()
	if current_size > 0 and current_size + line_bytes > _max_file_bytes:
		_rotate_unlocked()
	var mode := FileAccess.READ_WRITE if FileAccess.file_exists(_log_path) else FileAccess.WRITE
	var wf := FileAccess.open(_log_path, mode)
	if wf == null:
		return
	wf.seek_end()
	wf.store_string(line_nl)
	wf.close()


func _rotate_unlocked() -> void:
	if FileAccess.file_exists(_log_prev_path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(_log_prev_path))
	if FileAccess.file_exists(_log_path):
		DirAccess.rename_absolute(
			ProjectSettings.globalize_path(_log_path),
			ProjectSettings.globalize_path(_log_prev_path)
		)


func get_ring_lines() -> Array[String]:
	_mutex.lock()
	var copy: Array[String] = _ring.duplicate()
	_mutex.unlock()
	return copy


func clear_ring() -> void:
	_mutex.lock()
	_ring.clear()
	_mutex.unlock()


func build_report_payload(max_bytes: int = MAX_REPORT_BYTES) -> String:
	var cap: int = maxi(256, max_bytes)
	_mutex.lock()
	var header: String = "=== LBTANKS DEVICE REPORT ===\n%s\nts_utc=%s\n---\n" % [
		_meta_header,
		Time.get_datetime_string_from_system(true),
	]
	var lines: Array[String] = _ring.duplicate()
	_mutex.unlock()
	var header_bytes: int = header.to_utf8_buffer().size()
	if header_bytes >= cap:
		return trim_utf8_tail(header, cap)
	var remaining: int = cap - header_bytes
	var kept: Array[String] = []
	var used: int = 0
	for i in range(lines.size() - 1, -1, -1):
		var seg: String = lines[i] + "\n"
		var seg_bytes: int = seg.to_utf8_buffer().size()
		if used + seg_bytes > remaining:
			if kept.is_empty():
				kept.push_front(trim_utf8_tail(seg, remaining))
			break
		kept.push_front(seg)
		used += seg_bytes
	return header + "".join(kept)


static func trim_utf8_tail(text: String, max_bytes: int) -> String:
	var buf: PackedByteArray = text.to_utf8_buffer()
	if buf.size() <= max_bytes:
		return text
	var start: int = buf.size() - max_bytes
	while start < buf.size() and (buf[start] & 0xC0) == 0x80:
		start += 1
	return buf.slice(start).get_string_from_utf8()


static func trim_utf8_head(text: String, max_bytes: int) -> String:
	var buf: PackedByteArray = text.to_utf8_buffer()
	if buf.size() <= max_bytes:
		return text
	var end_idx: int = max_bytes
	while end_idx > 0 and (buf[end_idx] & 0xC0) == 0x80:
		end_idx -= 1
	return buf.slice(0, end_idx).get_string_from_utf8()


static func _ensure_dir(dir_path: String) -> void:
	var abs_path: String = ProjectSettings.globalize_path(dir_path)
	if not DirAccess.dir_exists_absolute(abs_path):
		DirAccess.make_dir_recursive_absolute(abs_path)


static func generate_report_code() -> String:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	var val: int = rng.randi() & 0xFFFF
	return "R-%04X" % val


static func save_server_report(
	peer_id: int,
	peer_name: String,
	room_code: String,
	payload: String,
	dir_path: String = REPORT_DIR,
	max_files: int = MAX_REPORTS,
	max_bytes: int = MAX_REPORT_BYTES
) -> String:
	_ensure_dir(dir_path)
	var code: String = generate_report_code()
	var code_hex: String = code.substr(2)
	var unix_s: int = int(Time.get_unix_time_from_system())
	var clean_name: String = peer_name.replace("\n", " ").replace("\r", " ").strip_edges()
	var clean_room: String = room_code.replace("\n", " ").replace("\r", " ").strip_edges()
	var safe_payload: String = trim_utf8_head(payload, max_bytes)
	var meta: String = "code=%s peer=%d name=%s room=%s utc=%s bytes=%d\n" % [
		code,
		peer_id,
		clean_name,
		clean_room,
		Time.get_datetime_string_from_system(true),
		safe_payload.to_utf8_buffer().size(),
	]
	var filename: String = "%d_%s.log" % [unix_s, code_hex]
	var full_path: String = dir_path.path_join(filename)
	var suffix_i: int = 1
	while FileAccess.file_exists(full_path) and suffix_i < 20:
		full_path = dir_path.path_join("%d_%s_%d.log" % [unix_s, code_hex, suffix_i])
		suffix_i += 1
	var wf := FileAccess.open(full_path, FileAccess.WRITE)
	if wf == null:
		return ""
	wf.store_string(meta + safe_payload)
	wf.close()
	prune_reports(dir_path, max_files)
	return code


static func prune_reports(dir_path: String = REPORT_DIR, max_files: int = MAX_REPORTS) -> int:
	var abs_dir: String = ProjectSettings.globalize_path(dir_path)
	var da := DirAccess.open(abs_dir)
	if da == null:
		return 0
	var files: Array[String] = []
	da.list_dir_begin()
	var fname: String = da.get_next()
	while not fname.is_empty():
		if not da.current_is_dir() and fname.ends_with(".log"):
			files.append(fname)
		fname = da.get_next()
	da.list_dir_end()
	files.sort()
	var removed: int = 0
	while files.size() > max_files:
		var oldest: String = files.pop_front()
		if DirAccess.remove_absolute(abs_dir.path_join(oldest)) == OK:
			removed += 1
	return removed


static func can_accept_report(last_ms_map: Dictionary, peer_id: int, now_ms: int, cooldown_ms: int = REPORT_COOLDOWN_MS) -> bool:
	if not last_ms_map.has(peer_id):
		return true
	var prev: int = int(last_ms_map[peer_id])
	return (now_ms - prev) >= cooldown_ms
