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


## The 5px ledge where y = 0.25x meets GoalGround is walked over, no jump
## (puzzle step-up, user request 2026-10-10).
func _stage_two_ledge_walk() -> void:
	await _open(2, ["0.25x"])
	await _move_to(1080, 600)
	await _move_to(1160, 120)
	await _ticks(30)
	_check(int(editor.get("attempt_serial")) == start_serial and bool(editor.get("stage_cleared")), "Stage 2 ledge walked over to the Exit without a jump")
	print("Stage 2 ledge walk clear=", editor.get("stage_cleared"), " x=", player.position.x)
	Input.action_release("adv_right")
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


## Puzzle jump feel (user request 2026-10-10): held jump repeats on landing,
## an early press is buffered, and a late press after the edge still jumps.
func _sp_jump_feel() -> void:
	await _open(2, ["-6"]) # Graph far below: the start ground's edge is a real drop.
	await _ticks(10)
	# Hold: count take-offs while the key stays down.
	var takeoffs: int = 0
	var was_floor: bool = player.is_on_floor()
	Input.action_press("jump")
	for tick: int in range(150):
		await physics_frame
		if was_floor and not player.is_on_floor() and player.velocity.y < 0.0:
			takeoffs += 1
		was_floor = player.is_on_floor()
	Input.action_release("jump")
	await _ticks(70)
	_check(takeoffs >= 2, "Held jump repeats on landing (%d take-offs)" % takeoffs)
	# Buffer: measure one jump's air time, then press 3 ticks before landing.
	var air_ticks: int = 0
	Input.action_press("jump")
	await _ticks(1)
	Input.action_release("jump")
	while air_ticks < 200:
		await physics_frame
		air_ticks += 1
		if air_ticks > 3 and player.is_on_floor():
			break
	await _ticks(20)
	Input.action_press("jump")
	await _ticks(1)
	Input.action_release("jump")
	await _ticks(air_ticks - 4) # About two ticks before this jump lands.
	_check(not player.is_on_floor() and player.velocity.y > 0.0, "Buffer press happens while falling")
	Input.action_press("jump")
	await _ticks(1)
	Input.action_release("jump")
	var rebounded: bool = false
	for tick: int in range(10):
		await physics_frame
		if player.velocity.y < -200.0:
			rebounded = true
			break
	await _ticks(70)
	_check(rebounded, "Jump pressed just before landing is buffered")
	# Coyote: walk off the start ground's right edge, press 3 ticks later.
	Input.action_press("adv_right")
	var left_floor: bool = false
	for tick: int in range(120):
		await physics_frame
		if not player.is_on_floor() and player.velocity.y > 0.0:
			left_floor = true
			break
	await _ticks(3)
	Input.action_press("jump")
	await _ticks(1)
	Input.action_release("jump")
	Input.action_release("adv_right")
	await _ticks(1)
	_check(left_floor and player.velocity.y < -200.0, "Coyote jump just after leaving the edge")
	# A jump buffered in the air must not fire in the next attempt (Codex review B9g).
	Input.action_press("jump")
	await _ticks(1)
	Input.action_release("jump")
	editor.call("return_to_edit_mode")
	await _ticks(5)
	editor.call("_finish_return_to_edit")
	await process_frame
	editor.call("_on_start_pressed")
	start_serial = int(editor.get("attempt_serial"))
	var start_y: float = player.position.y
	var jumped: bool = false
	for tick: int in range(30):
		await physics_frame
		if player.velocity.y < -100.0 or player.position.y < start_y - 4.0:
			jumped = true
	_check(not jumped and is_zero_approx(float(player.get("sp_jump_buffer_left"))), "Buffered jump does not carry into the next attempt")
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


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
	_check(label.text == "그래프 1 / 1" and label.is_visible_in_tree(), "Stage recommendation shown in EDIT")
	for count: int in [2, 3]:
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = str(count)
		editor.call("_on_save_pressed")
		_check(label.text == "그래프 %d / 1" % count, "Add updates count immediately")
		_check(label.get_theme_color("font_color").is_equal_approx(Color("#73e0cc") if count <= 1 else Color("#edc76b")), "Threshold color transition")
	editor.call("_on_delete_pressed", 2)
	_check(label.text == "그래프 2 / 1" and label.get_theme_color("font_color").is_equal_approx(Color("#edc76b")), "Delete preserves exceeded warning color")
	editor.call("_on_delete_pressed", 1)
	editor.call("_on_delete_pressed", 0)
	_check(label.text == "그래프 0 / 1", "Empty count updates immediately")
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
		# B9g: H toggles the key guide; the Graph count stays visible.
		_check(((editor.get("key_guide_label") as Label).text == "H  키 설명") == expected, "H toggles the key guide")
		_check(label.is_visible_in_tree() and not (editor.get("help_panel") as Control).visible, "Count stays visible with H")
	editor.call("load_stage", 4)
	await process_frame
	_check(label.text == "그래프 0 / 1" and label.get_theme_color("font_color").is_equal_approx(Color("#73e0cc")), "Stage change resets recommendation and color")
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
	await _stage_two_ledge_walk()
	await _sp_jump_feel()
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
