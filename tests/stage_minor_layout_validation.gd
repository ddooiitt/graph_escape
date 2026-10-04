extends "res://tests/stage_layout_validation.gd"
## Inputs, collision and contacts prove routes; no teleports or forced pickups.


func _wait_outgoing(hazard_name: String, axis: String, threshold: float) -> void:
	var hazard: Node2D = (editor.get("current_stage") as EscapeStage).get_node(hazard_name) as Node2D
	var previous: float = hazard.position.x if axis == "x" else hazard.position.y
	var safe: bool = false
	for tick: int in range(700):
		await physics_frame
		var current: float = hazard.position.x if axis == "x" else hazard.position.y
		if current >= threshold and current > previous:
			safe = true
			break
		previous = current
	_check(safe and int(editor.get("attempt_serial")) == start_serial, "Safe stationary wait: " + hazard_name)


func _stage_two() -> void:
	await _open(2, ["0.25x"])
	await _move_to(520)
	await _jump()
	await _move_to(920)
	await _jump()
	await _move_to(1080)
	await _jump(1.0, 25)
	await _move_to(1160)
	await _finish("Stage 2 slope and offset Coins", 4)


func _stage_five(use_item: bool) -> void:
	await _open(5, ["0.05x^2" if use_item else "0.1x"])
	await _move_to(240)
	_check(int((editor.get("inventory") as Dictionary).get(&"differentiate", 0)) == 1, "Derivative collected by contact")
	if use_item:
		editor.call("_use_inventory_slot", 0)
		await process_frame
		await process_frame
		(editor.get("calculus_apply_button") as Button).pressed.emit()
		await process_frame
		await process_frame
		_check(not paused and int((editor.get("inventory") as Dictionary).get(&"differentiate", 0)) == 0, "Derivative consumes and resumes")
	await _move_to(490)
	await _jump(1.0, 43)
	await _move_to(690)
	await _wait_outgoing("MovingHazardH", "x", 890)
	await _move_to(770)
	await _jump(1.0, 43)
	await _move_to(955)
	_check(player.is_on_floor(), "Raised waiting platform has floor support")
	await _wait_outgoing("MovingHazardV", "y", 485)
	await _jump(1.0, 25)
	await _move_to(1060)
	await _move_to(1080)
	await _jump(1.0, 22)
	await _move_to(1160)
	await _finish("Stage 5 " + ("with derivative" if use_item else "without Item use"), 5)


func _stage_eleven(use_item: bool) -> void:
	await _open(11, ["0.04x" if use_item else "0.02x^2"])
	await _move_to(220)
	_check(int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 1, "Integral collected by contact")
	if use_item:
		editor.call("use_math_item", &"integrate", 0)
		(editor.get("integration_constant_input") as LineEdit).text = "0"
		editor.call("_update_integration_preview", "0")
		editor.call("_apply_integration_preview")
		await process_frame
		await _ticks(20)
		_check(not paused and int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 0, "Integral consumes and resumes")
	await _move_to(300)
	await _jump(1.0, 22)
	await _move_to(390)
	await _wait_outgoing("MovingHazardH", "x", 650)
	await _move_to(550)
	await _jump(1.0, 31)
	await _move_to(680)
	_check(player.is_on_floor(), "Late waiting platform supports Player")
	await _wait_outgoing("MovingHazardV", "y", 440)
	await _jump(1.0, 34)
	await _move_to(820)
	await _move_to(960)
	await _finish("Stage 11 " + ("with integral" if use_item else "without Item use"), 3)


func _edit_count_ui() -> void:
	await _open(8, ["0"])
	editor.call("return_to_edit_mode")
	await process_frame
	await process_frame
	var label: Label = editor.get("context_status_label") as Label
	_check(label.text == "Graphs 1 / 1" and label.is_visible_in_tree(), "Stage recommendation shown in EDIT")
	for count: int in [2, 3]:
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = str(count)
		editor.call("_on_save_pressed")
		_check(label.text == "Graphs %d / 1" % count, "Add updates count immediately")
		_check(label.get_theme_color("font_color").is_equal_approx(Color("#73e0cc") if count <= 1 else Color("#edc76b")), "Threshold color transition")
	editor.call("_on_delete_pressed", 2)
	_check(label.text == "Graphs 2 / 1" and label.get_theme_color("font_color").is_equal_approx(Color("#edc76b")), "Delete preserves exceeded warning color")
	editor.call("_on_delete_pressed", 1)
	editor.call("_on_delete_pressed", 0)
	_check(label.text == "Graphs 0 / 1", "Empty count updates immediately")
	var focus: Control = root.gui_get_focus_owner()
	if focus != null:
		focus.release_focus()
	for expected: bool in [true, false]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = KEY_H
		key.pressed = true
		Input.parse_input_event(key)
		await process_frame
		key = InputEventKey.new()
		key.keycode = KEY_H
		Input.parse_input_event(key)
		await process_frame
		_check((editor.get("help_panel") as Control).visible == expected, "H toggles help")
		_check(label.is_visible_in_tree() == not expected, "Count hides/restores with H overlay")
	editor.call("load_stage", 4)
	await process_frame
	_check(label.text == "Graphs 0 / 1" and label.get_theme_color("font_color").is_equal_approx(Color("#73e0cc")), "Stage change resets recommendation and color")
	for viewport_size: Vector2i in [Vector2i(1280, 720), Vector2i(1900, 960)]:
		root.size = viewport_size
		await process_frame
		await process_frame
		_check(label.get_global_rect().size.x >= label.get_minimum_size().x, "Count text fits at " + str(viewport_size))
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


func _run() -> void:
	await _stage_two()
	await _stage_five(true)
	await _stage_five(false)
	await _stage_eleven(true)
	await _stage_eleven(false)
	await _edit_count_ui()
	if failures.is_empty():
		print("STAGE MINOR VALIDATION PASSED: 2/5/11 full-Coin clears; optional Items; EDIT count/color/H")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
