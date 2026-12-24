extends RefCounted
## Client auto-updater (GitHub Releases check, download, and Windows self-replace).


static func show_update_modal(host: Node, server_proto: int) -> void:
	if is_instance_valid(host.update_modal_title):
		host.update_modal_title.text = "UPDATE REQUIRED"
		host.update_modal_title.add_theme_color_override("font_color", Color("ff8a9b"))
	if is_instance_valid(host.update_modal_body):
		host.update_modal_body.text = "Your LBTanks client (v%s, protocol v%d) does not match the server (protocol v%d).\n\nTap DOWNLOAD & UPDATE to install the latest version." % [host.APP_VERSION, host.PROTOCOL_VERSION, server_proto]
	if is_instance_valid(host.update_download_btn):
		host.update_download_btn.disabled = false
		host.update_download_btn.text = "DOWNLOAD & UPDATE"
	if is_instance_valid(host.update_close_btn):
		host.update_close_btn.text = "OK"
	if is_instance_valid(host.update_progress_bar):
		host.update_progress_bar.visible = false
	if is_instance_valid(host.update_status_label):
		host.update_status_label.visible = false
	if is_instance_valid(host.update_modal):
		host.update_modal.visible = true


static func close_update_modal(host: Node) -> void:
	if host.update_downloading and is_instance_valid(host.update_dl_http):
		host.update_dl_http.cancel_request()
		host.update_downloading = false
	if is_instance_valid(host.update_modal):
		host.update_modal.visible = false
	host._play_sound("ui_click", 0.02)


static func default_update_url(host: Node) -> String:
	var base: String = "https://github.com/%s/releases/latest/download/" % host.GITHUB_REPO
	if OS.get_name() == "Android":
		return base + "LBTanks-latest-Android.apk"
	if OS.get_name() == "Windows":
		return base + "LBTanks-latest-Windows.exe"
	return "https://github.com/%s/releases/latest" % host.GITHUB_REPO


static func parse_semver(ver: String) -> Array[int]:
	var clean: String = ver.strip_edges().trim_prefix("v").trim_prefix("V")
	var parts: PackedStringArray = clean.split(".")
	var out: Array[int] = [0, 0, 0]
	for i in range(mini(3, parts.size())):
		out[i] = int(parts[i])
	return out


static func is_newer_version(remote_ver: String, local_ver: String) -> bool:
	var r: Array[int] = parse_semver(remote_ver)
	var l: Array[int] = parse_semver(local_ver)
	for i in range(3):
		if r[i] != l[i]:
			return r[i] > l[i]
	return false


static func start_update_check(host: Node, manual: bool = false) -> void:
	host.update_check_manual = manual
	if host.is_dedicated or DisplayServer.get_name() == "headless":
		return
	if manual and is_instance_valid(host.menu_status) and not host.connected:
		host.set_menu_status_transient("Checking for updates...", 4.0)
	if is_instance_valid(host.update_check_http):
		host.update_check_http.queue_free()
	host.update_check_http = HTTPRequest.new()
	host.update_check_http.timeout = 8.0
	host.add_child(host.update_check_http)
	host.update_check_http.request_completed.connect(host._on_update_check_completed)
	var url: String = "https://api.github.com/repos/%s/releases/latest" % host.GITHUB_REPO
	var headers: PackedStringArray = ["User-Agent: LBTanks-Updater", "Accept: application/vnd.github+json"]
	host.update_check_http.request(url, headers)


static func on_update_check_completed(host: Node, result: int, response_code: int, _headers: PackedStringArray, body: PackedByteArray) -> void:
	var was_manual: bool = bool(host.update_check_manual)
	host.update_check_manual = false
	if is_instance_valid(host.update_check_http):
		host.update_check_http.queue_free()
		host.update_check_http = null
	if result != HTTPRequest.RESULT_SUCCESS or response_code != 200:
		if was_manual:
			if is_instance_valid(host.update_modal_title):
				host.update_modal_title.text = "UPDATE CHECK FAILED"
				host.update_modal_title.add_theme_color_override("font_color", Color("ff8a9b"))
			if is_instance_valid(host.update_modal_body):
				host.update_modal_body.text = "Could not reach GitHub Releases (HTTP %d).\nPlease try again later." % response_code
			if is_instance_valid(host.update_download_btn):
				host.update_download_btn.disabled = true
				host.update_download_btn.text = "UNAVAILABLE"
			if is_instance_valid(host.update_close_btn):
				host.update_close_btn.text = "OK"
			if is_instance_valid(host.update_progress_bar):
				host.update_progress_bar.visible = false
			if is_instance_valid(host.update_status_label):
				host.update_status_label.visible = false
			if is_instance_valid(host.update_modal):
				host.update_modal.visible = true
		return
	var parsed: Variant = JSON.parse_string(body.get_string_from_utf8())
	if not (parsed is Dictionary):
		return
	var tag: String = str(parsed.get("tag_name", "")).strip_edges()
	var remote_ver: String = tag.trim_prefix("v").trim_prefix("V")
	if remote_ver.is_empty() or not is_newer_version(remote_ver, host.APP_VERSION):
		if was_manual:
			if is_instance_valid(host.update_modal_title):
				host.update_modal_title.text = "UP TO DATE"
				host.update_modal_title.add_theme_color_override("font_color", Color("6ef0a8"))
			if is_instance_valid(host.update_modal_body):
				host.update_modal_body.text = "You are running the latest version of LBTanks (v%s)." % host.APP_VERSION
			if is_instance_valid(host.update_download_btn):
				host.update_download_btn.disabled = true
				host.update_download_btn.text = "LATEST INSTALLED"
			if is_instance_valid(host.update_close_btn):
				host.update_close_btn.text = "OK"
			if is_instance_valid(host.update_progress_bar):
				host.update_progress_bar.visible = false
			if is_instance_valid(host.update_status_label):
				host.update_status_label.visible = false
			if is_instance_valid(host.update_modal):
				host.update_modal.visible = true
		return
	host.update_latest_version = remote_ver
	host.update_download_url = default_update_url(host)
	var want_ext: String = ".apk" if OS.get_name() == "Android" else (".exe" if OS.get_name() == "Windows" else "")
	if not want_ext.is_empty():
		for asset in parsed.get("assets", []):
			if asset is Dictionary:
				var aname: String = str(asset.get("name", ""))
				if aname.to_lower().ends_with(want_ext) and "latest" in aname.to_lower():
					host.update_download_url = str(asset.get("browser_download_url", host.update_download_url))
					break
	if is_instance_valid(host.update_modal_title):
		host.update_modal_title.text = "UPDATE AVAILABLE (v%s)" % remote_ver
		host.update_modal_title.add_theme_color_override("font_color", Color("ffd859"))
	if is_instance_valid(host.update_modal_body):
		host.update_modal_body.text = "A new version of LBTanks is available!\nInstalled: v%s  ->  Latest: v%s\n\nTap DOWNLOAD & UPDATE to get the latest build." % [host.APP_VERSION, remote_ver]
	if is_instance_valid(host.update_download_btn):
		host.update_download_btn.disabled = false
		host.update_download_btn.text = "DOWNLOAD & UPDATE"
	if is_instance_valid(host.update_close_btn):
		host.update_close_btn.text = "LATER"
	if is_instance_valid(host.update_progress_bar):
		host.update_progress_bar.visible = false
		host.update_progress_bar.value = 0.0
	if is_instance_valid(host.update_status_label):
		host.update_status_label.visible = false
	if is_instance_valid(host.update_modal):
		host.update_modal.visible = true


static func start_update_download(host: Node) -> void:
	if host.update_downloading:
		return
	host._play_sound("ui_click", 0.02)
	var url: String = host.update_download_url if not host.update_download_url.is_empty() else default_update_url(host)
	# Android: open direct HTTPS APK link so Android Download Manager + Package Installer handles the upgrade cleanly.
	if OS.get_name() == "Android" or OS.has_feature("editor") or OS.get_name() != "Windows":
		if is_instance_valid(host.update_status_label):
			host.update_status_label.text = "Opening download in browser... Tap the downloaded file to install."
			host.update_status_label.visible = true
		OS.shell_open(url)
		return
	# Standalone Windows EXE: download in-app and self-replace + relaunch!
	var exe_path: String = OS.get_executable_path()
	var exe_dir: String = exe_path.get_base_dir()
	host.update_download_path = exe_dir.path_join("LBTanks-update.exe")
	if is_instance_valid(host.update_dl_http):
		host.update_dl_http.queue_free()
	host.update_dl_http = HTTPRequest.new()
	host.update_dl_http.download_file = host.update_download_path
	host.update_dl_http.use_threads = true
	host.add_child(host.update_dl_http)
	host.update_dl_http.request_completed.connect(host._on_update_download_completed)
	host.update_downloading = true
	if is_instance_valid(host.update_download_btn):
		host.update_download_btn.disabled = true
		host.update_download_btn.text = "DOWNLOADING..."
	if is_instance_valid(host.update_progress_bar):
		host.update_progress_bar.visible = true
		host.update_progress_bar.value = 0.0
	if is_instance_valid(host.update_status_label):
		host.update_status_label.visible = true
		host.update_status_label.text = "Connecting to GitHub Releases..."
	var headers: PackedStringArray = ["User-Agent: LBTanks-Updater"]
	var err: Error = host.update_dl_http.request(url, headers)
	if err != OK:
		host.update_downloading = false
		if is_instance_valid(host.update_status_label):
			host.update_status_label.text = "Download failed (err %d). Opening in browser..." % err
		OS.shell_open(url)


static func on_update_download_completed(host: Node, result: int, response_code: int, _headers: PackedStringArray, _body: PackedByteArray) -> void:
	host.update_downloading = false
	if is_instance_valid(host.update_dl_http):
		host.update_dl_http.queue_free()
		host.update_dl_http = null
	if result != HTTPRequest.RESULT_SUCCESS or response_code < 200 or response_code >= 400 or not FileAccess.file_exists(host.update_download_path):
		if is_instance_valid(host.update_download_btn):
			host.update_download_btn.disabled = false
			host.update_download_btn.text = "RETRY DOWNLOAD"
		if is_instance_valid(host.update_status_label):
			host.update_status_label.text = "Download failed (HTTP %d). Opening in browser..." % response_code
		OS.shell_open(host.update_download_url if not host.update_download_url.is_empty() else default_update_url(host))
		return
	var f: FileAccess = FileAccess.open(host.update_download_path, FileAccess.READ)
	var fsize: int = f.get_length() if f != null else 0
	if f != null:
		f.close()
	if fsize < 5000000:
		if is_instance_valid(host.update_status_label):
			host.update_status_label.text = "Downloaded file too small. Opening GitHub Releases..."
		OS.shell_open("https://github.com/%s/releases/latest" % host.GITHUB_REPO)
		return
	apply_windows_self_update(host)


static func apply_windows_self_update(host: Node) -> void:
	var exe_path: String = OS.get_executable_path().replace("/", "\\")
	var new_path: String = host.update_download_path.replace("/", "\\")
	var bat_path: String = OS.get_executable_path().get_base_dir().path_join("lbtanks_apply_update.bat")
	var bat_win: String = bat_path.replace("/", "\\")
	var bat_body: String = "@echo off\r\n"
	bat_body += "timeout /t 2 /nobreak >nul\r\n"
	bat_body += "move /y \"%s\" \"%s\"\r\n" % [new_path, exe_path]
	bat_body += "start \"\" \"%s\"\r\n" % exe_path
	bat_body += "del \"%~f0\"\r\n"
	var bf: FileAccess = FileAccess.open(bat_path, FileAccess.WRITE)
	if bf == null:
		if is_instance_valid(host.update_status_label):
			host.update_status_label.text = "Update saved to: %s" % new_path
		OS.shell_open(OS.get_executable_path().get_base_dir())
		return
	bf.store_string(bat_body)
	bf.close()
	if is_instance_valid(host.update_progress_bar):
		host.update_progress_bar.value = 100.0
	if is_instance_valid(host.update_status_label):
		host.update_status_label.text = "Installing update and restarting..."
	OS.create_process("cmd.exe", ["/c", bat_win])
	host.get_tree().quit()
