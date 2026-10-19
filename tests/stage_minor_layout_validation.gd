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


## Waits until every named vertical Hazard is high and still rising (moving away
## from the route below it), then returns; the caller runs past right away.
func _wait_rising(names: Array[String], below: Array[float]) -> void:
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var previous: Array[float] = []
	for name: String in names:
		previous.append((stage.get_node(name) as Node2D).position.y)
	var safe: bool = false
	for tick: int in range(4000):
		await physics_frame
		safe = true
		for index: int in range(names.size()):
			var y: float = (stage.get_node(names[index]) as Node2D).position.y
			safe = safe and y < below[index] and y < previous[index]
			previous[index] = y
		if safe:
			break
	_check(safe and int(editor.get("attempt_serial")) == start_serial, "Safe wait for rising Hazards: %s" % [names])


## Puzzle difficulty pass 2026-10-19: y = 0.05x^2 through the front gates, d/dx on
## the safe ground, then y = 0.1x through the back gates (Codex review update).
func _stage_five() -> void:
	await _open(5, ["0.05x^2"])
	await _move_to(210)
	_check(int((editor.get("inventory") as Dictionary).get(&"differentiate", 0)) == 1, "Derivative collected by contact")
	await _move_to(530)
	editor.call("_use_inventory_slot", 0)
	await process_frame
	await process_frame
	(editor.get("calculus_apply_button") as Button).pressed.emit()
	await process_frame
	await process_frame
	_check(not paused and int((editor.get("inventory") as Dictionary).get(&"differentiate", 0)) == 0, "Derivative consumes and resumes")
	await _ticks(40)
	_check(player.is_on_floor() and int(editor.get("attempt_serial")) == start_serial, "Safe ground catches the Player after d/dx")
	await _move_to(592) # Step off the safe ground (ends x = 8.8) and fall straight down.
	await _ticks(40)
	_check(player.is_on_floor() and int(editor.get("attempt_serial")) == start_serial, "Lands on y = 0.1x after the safe ground")
	await _wait_rising(["MovingHazardV"], [455.0])
	await _move_to(800)
	await _wait_rising(["MovingHazardH"], [420.0])
	await _move_to(1160)
	await _finish("Stage 5 with derivative", 5)


## Without the Item the curve runs into a gate (or stalls on its steep part);
## the old straight answer dies at a gate too. Neither reaches the Exit.
func _stage_five_needs_item(formula: String) -> void:
	await _open(5, [formula])
	Input.action_press(&"adv_right")
	for tick: int in range(600):
		await physics_frame
		if int(editor.get("attempt_serial")) != start_serial or bool(editor.get("stage_cleared")):
			break
	Input.action_release(&"adv_right")
	_check(not bool(editor.get("stage_cleared")), "Stage 5 %s alone cannot reach the Exit" % formula)
	if int(editor.get("attempt_serial")) != start_serial:
		await _ticks(5)
		_check(bool(editor.call("is_play_active")) and int(player.get("coin_count")) == 0 and (editor.get("graphs") as Array)[0].formula == formula, "Death restores PLAY / Coins / formula")
	await _ticks(60) # Let a pending respawn finish before the scene is freed.
	await _close_stage()


## y = 0.5 through the level gates, then integral with C = -3 on the safe ground.
func _stage_eleven() -> void:
	await _open(11, ["0.5"])
	await _move_to(100)
	await _jump(1.0, 18)
	await _move_to(450)
	_check(int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 1, "Integral collected by contact")
	_check(player.is_on_floor(), "Safe ground supports Player before the integral")
	editor.call("use_math_item", &"integrate", 0)
	(editor.get("integration_constant_input") as LineEdit).text = "-3"
	editor.call("_update_integration_preview", "-3")
	editor.call("_apply_integration_preview")
	await process_frame
	await _ticks(20)
	_check(not paused and int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 0, "Integral consumes and resumes")
	await _move_to(520)
	await _wait_rising(["MovingHazardH", "MovingHazardV"], [400.0, 345.0])
	await _move_to(800)
	await _jump()
	await _move_to(960)
	await _finish("Stage 11 with integral", 3)


func _stage_eleven_needs_item() -> void:
	await _open(11, ["0.5"])
	await _move_to(100)
	await _jump(1.0, 18)
	Input.action_press(&"adv_right")
	for tick: int in range(600):
		await physics_frame
		if int(editor.get("attempt_serial")) != start_serial:
			break
	Input.action_release(&"adv_right")
	_check(not bool(editor.get("stage_cleared")), "Stage 11 y = 0.5 alone cannot reach the Exit")
	await _ticks(60) # Let a pending respawn finish before the scene is freed.
	await _close_stage()


func _close_stage() -> void:
	Input.action_release(&"adv_left")
	Input.action_release(&"adv_right")
	Input.action_release(&"jump")
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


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
	await _stage_five()
	await _stage_five_needs_item("0.05x^2")
	await _stage_five_needs_item("0.1x")
	await _stage_eleven()
	await _stage_eleven_needs_item()
	await _edit_count_ui()
	if failures.is_empty():
		print("STAGE MINOR VALIDATION PASSED: 2/5/11 full-Coin clears; 5/11 Items required; EDIT count/color/H")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
