extends SceneTree

var failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var quit_mode: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--quit="):
			quit_mode = arg.trim_prefix("--quit=")
	await _home()
	if not quit_mode.is_empty():
		await _key(KEY_ESCAPE)
		var button: Button = current_scene.get("quit_button") as Button
		_check(button.pressed.is_connected(Callable(current_scene, "_on_quit_pressed")), "Real quit handler connected")
		if not failures.is_empty():
			_finish()
			return
		print("QUIT ACTIVATION: " + quit_mode)
		if quit_mode == "mouse":
			await _click(button.get_global_rect().get_center())
		else:
			await _key(KEY_LEFT)
			_check(button.has_focus(), "Quit focus before activation")
			await _key(KEY_SPACE if quit_mode == "space" else KEY_ENTER)
		await process_frame
		await process_frame
		_check(false, "Quit must terminate the process")
		_finish()
		return

	for viewport_size: Vector2i in [Vector2i(1900, 960), Vector2i(1280, 720)]:
		root.size = viewport_size
		await process_frame
		await process_frame
		var home: Control = current_scene as Control
		var start: Button = home.get("start_button") as Button
		var overlay: Control = home.get("quit_overlay") as Control
		var resume: Button = home.get("continue_button") as Button
		var leave: Button = home.get("quit_button") as Button
		_check(start.has_focus() and not overlay.visible, "Home initial focus")
		await _key(KEY_ESCAPE)
		_check(overlay.visible and resume.has_focus() and start.disabled, "ESC opens modal with Continue focus")
		var panel: Control = home.get_node("QuitOverlay/Center/Panel") as Control
		_check(home.get_global_rect().encloses(panel.get_global_rect()), "Dialog fits viewport")
		_check(not leave.get_global_rect().intersects(resume.get_global_rect()), "Buttons do not overlap")
		for direction: Key in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB]:
			resume.grab_focus()
			await _key(direction)
			_check(leave.has_focus(), "Navigation reaches Quit")
			await _key(direction)
			_check(resume.has_focus(), "Navigation wraps within dialog")
		await _click(start.get_global_rect().get_center())
		_check(current_scene == home and overlay.visible, "Backdrop blocks Home mouse input")
		home.emit_signal("start_requested")
		_check(current_scene == home, "Modal guards Home navigation")
		# Held ESC must not toggle the modal repeatedly.
		var echo: InputEventKey = InputEventKey.new()
		echo.keycode = KEY_ESCAPE
		echo.pressed = true
		echo.echo = true
		root.push_input(echo, true)
		_check(overlay.visible, "ESC echo ignored")
		await _key(KEY_ESCAPE)
		_check(not overlay.visible and start.has_focus() and not start.disabled, "ESC closes and restores Home focus")
		for accept: Key in [KEY_ENTER, KEY_SPACE, KEY_KP_ENTER]:
			await _key(KEY_ESCAPE)
			await _key(accept)
			_check(current_scene == home and not overlay.visible and start.has_focus(), "Continue accepts keyboard without click-through")
		await _key(KEY_ESCAPE)
		await _click(resume.get_global_rect().get_center())
		_check(current_scene == home and not overlay.visible and start.has_focus(), "Continue accepts mouse")

	for accept: Key in [KEY_ENTER, KEY_SPACE]:
		await _key(accept)
		await process_frame
		_check(current_scene.scene_file_path == "res://scenes/home.tscn" and (current_scene.get("mode_overlay") as Control).visible, "Home keyboard opens the single mode window")
		if accept == KEY_ENTER:
			await _key(KEY_ESCAPE)
			await process_frame
			_check(not (current_scene.get("mode_overlay") as Control).visible and not (current_scene.get("quit_overlay") as Control).visible and (current_scene.get("start_button") as Button).has_focus(), "Mode window ESC returns to Home focus")
			await _key(accept)
			await process_frame
		await _key(accept)
		await process_frame
		_check(current_scene != null and current_scene.scene_file_path == "res://scenes/stage_select.tscn", "Home keyboard enters Stage Select")
		await _key(KEY_ESCAPE)
		await process_frame
		_check(current_scene != null and current_scene.scene_file_path == "res://scenes/home.tscn", "Stage Select ESC returns Home")
		_check(not (current_scene.get("quit_overlay") as Control).visible, "Stage Select ESC does not open Home dialog")
		_check((current_scene.get("start_button") as Button).has_focus(), "Returned Home has start focus")
	await _click((current_scene.get("start_button") as Button).get_global_rect().get_center())
	await process_frame
	await _click((current_scene.get("puzzle_button") as Button).get_global_rect().get_center())
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/stage_select.tscn", "Home mouse enters Stage Select")
	await _key(KEY_ESCAPE)
	await process_frame
	_finish()


func _home() -> void:
	var home: Control = (load("res://scenes/home.tscn") as PackedScene).instantiate() as Control
	root.add_child(home)
	current_scene = home
	await process_frame
	await process_frame


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)
	await process_frame


func _click(position: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = position
	root.push_input(motion, true)
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.position = position
	event.button_index = MOUSE_BUTTON_LEFT
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event = event.duplicate() as InputEventMouseButton
	event.pressed = false
	root.push_input(event, true)
	await process_frame


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)


func _finish() -> void:
	for failure: String in failures:
		push_error(failure)
	if failures.is_empty():
		print("ESC NAVIGATION VALIDATION PASSED")
	quit(0 if failures.is_empty() else 1)
