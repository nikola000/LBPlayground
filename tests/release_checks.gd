extends SceneTree

const MAIN_SCENE = preload("res://scenes/main.tscn")

var failures: Array[String] = []
var checks: int = 0


func _check(cond: bool, msg: String) -> void:
	checks += 1
	if not cond:
		failures.append(msg)


func _initialize() -> void:
	call_deferred("_run")


func _run() -> void:
	var host := MAIN_SCENE.instantiate()
	host.is_dedicated = false
	root.add_child(host)
	await process_frame

	# 1. Version metadata & updater helpers
	_check(host.APP_VERSION.split(".").size() == 3, "APP_VERSION should be semver X.Y.Z")
	_check(host.PROTOCOL_VERSION == 8, "PROTOCOL_VERSION should be 8")
	_check(host._is_newer_version("1.0.16", "1.0.15"), "_is_newer_version detects newer patch")
	_check(not host._is_newer_version("1.0.15", "1.0.15"), "_is_newer_version rejects equal version")
	_check(not host._is_newer_version("1.0.14", "1.0.15"), "_is_newer_version rejects older version")
	_check(is_instance_valid(host.how_to_play_panel), "how_to_play_panel should be built")
	_check(is_instance_valid(host.update_modal), "update_modal should be built")
	_check(is_instance_valid(host.update_download_btn), "update_download_btn should be built")
	_check(not host.update_modal.visible, "update_modal starts hidden")

	# 2. How-to-Play open & close marks onboarding_seen
	host.onboarding_seen = false
	host._open_how_to_play()
	_check(host.how_to_play_panel.visible, "how_to_play_panel opens")
	host._close_how_to_play()
	_check(not host.how_to_play_panel.visible, "how_to_play_panel closes")
	_check(host.onboarding_seen, "closing how_to_play marks onboarding_seen")

	# 3. Protocol mismatch triggers Update Required modal
	host.protocol_mismatch(99)
	_check(host.update_modal.visible, "protocol_mismatch shows update_modal")
	_check(host.update_modal_body.text.find("v" + host.APP_VERSION) != -1 and host.update_modal_body.text.find("v99") != -1, "update_modal displays client and server versions")
	host._close_update_modal()
	_check(not host.update_modal.visible, "update_modal closes cleanly")

	host.queue_free()
	await process_frame

	print("RELEASE_CHECKS checks=%d failures=%s" % [checks, JSON.stringify(failures)])
	quit(0 if failures.is_empty() else 1)
