extends SceneTree

var failures: Array[String] = []
var render_home: bool = false


func _init() -> void:
	render_home = "--render-home" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _run() -> void:
	var home_scene: PackedScene = load("res://scenes/home.tscn") as PackedScene
	for button_name: String in ["StartButton"]:
		var home: Control = home_scene.instantiate() as Control
		root.add_child(home)
		current_scene = home
		await process_frame
		await process_frame
		var button: Button = home.get_node("CenterContainer/Menu/" + button_name) as Button
		_check(button.pressed.is_connected(Callable(home, "_on_start_button_pressed")), button_name + " signal connection")
		_check(home.is_connected("start_requested", Callable(home, "_on_start_requested")), "start_requested connection")
		_check(home.get_node("CenterContainer/Menu/StartButton").has_focus(), "Initial keyboard focus")
		_check(home.theme == preload("res://scripts/ui_style.gd").theme(), "Home uses the shared UI theme (UI redesign 2026-10-17)")
		_check(button.get_theme_stylebox("normal") != null, button_name + " normal style")
		if render_home and button_name == "StartButton":
			await _capture_states(home, button)
		button.pressed.emit()
		await process_frame
		# B1: 싱글플레이 opens the mode window; 퍼즐 모드 enters the SP Stage Select.
		var puzzle: Button = home.get("puzzle_button") as Button
		_check((home.get("mode_overlay") as Control).visible and puzzle.has_focus(), "Single mode window with 퍼즐 모드 focus")
		puzzle.pressed.emit()
		await process_frame
		await process_frame
		_check(current_scene != null and current_scene.scene_file_path == "res://scenes/stage_select.tscn", button_name + " navigation")
		var destination: Node = current_scene
		current_scene = null
		if is_instance_valid(destination):
			root.remove_child(destination)
			destination.free()
	if failures.is_empty():
		print("HOME VALIDATION PASSED: StartButton NodePath, signal, focus, isolated theme, Stage Select transition.")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _capture_states(home: Control, button: Button) -> void:
	button.release_focus()
	await _capture("home-normal")
	# Render actual hover / pressed button drawing without invoking navigation.
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = button.get_global_rect().get_center()
	Input.parse_input_event(motion)
	await process_frame
	await _capture("home-hover")
	button.keep_pressed_outside = true
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.position = motion.position
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	Input.parse_input_event(press)
	await process_frame
	await _capture("home-pressed")
	# Remove the held mouse gesture without activating the button.
	button.keep_pressed_outside = false
	motion.position = Vector2(10, 10)
	Input.parse_input_event(motion)
	press.position = motion.position
	press.pressed = false
	Input.parse_input_event(press)
	await process_frame
	button.grab_focus()
	await _capture("home-focus")
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame
	await _capture("home-1280")
	var menu: Control = home.get_node("CenterContainer/Menu") as Control
	var panel: Control = home.get_node("GraphPanel") as Control
	_check(not menu.get_global_rect().intersects(panel.get_global_rect()), "Menu and diagram do not overlap")
	_check(home.get_global_rect().encloses(menu.get_global_rect()), "Menu fits viewport")
	_check(home.get_global_rect().encloses(panel.get_global_rect()), "Diagram fits viewport")


func _capture(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var image: Image = root.get_texture().get_image()
	var result: Error = image.save_png("res://.godot/" + filename + ".png")
	_check(result == OK, "Screenshot " + filename)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)
