extends "res://tests/stage_layout_validation.gd"
## Unchanged Stage 1/9/13 physical routes supplement recent-stage regressions.


func _stage_one() -> void:
	await _open(1, ["0"])
	await _move_to(1160)
	await _finish("Stage 1 existing horizontal route", 4)


func _stage_nine() -> void:
	await _open(9, ["3.8*exp(-((x-10)^2)/12)"])
	await _move_to(1160)
	await _finish("Stage 9 existing Gaussian route", 5)


func _wait_hazard(name: String, axis: String, threshold: float, rising: bool) -> void:
	var hazard: Node2D = (editor.get("current_stage") as EscapeStage).get_node(name) as Node2D
	var previous: float = hazard.position.x if axis == "x" else hazard.position.y
	var reached: bool = false
	for tick: int in range(800):
		await physics_frame
		var coordinate: float = hazard.position.x if axis == "x" else hazard.position.y
		if (coordinate >= threshold and coordinate > previous) if rising else (coordinate <= threshold and coordinate < previous):
			reached = true
			break
		previous = coordinate
		if int(editor.get("attempt_serial")) != start_serial:
			break
	_check(reached and int(editor.get("attempt_serial")) == start_serial, "Safe timing at " + name)


func _stage_thirteen() -> void:
	await _open(13, ["0.7-2*exp(-((x+2)^2)/4)"])
	# Keep the lower route out of StartGround; configure through EDIT before
	# attempting the route, rather than changing collision while PLAY is active.
	editor.call("return_to_edit_mode")
	await process_frame
	await process_frame
	var lower: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
	_check(lower.set_domain(true, -3.2, 10.5), "Stage 13 lower Domain valid in EDIT")
	editor.call("_on_start_pressed")
	start_serial = int(editor.get("attempt_serial"))
	await _ticks(12)
	await _move_to(260)
	await _move_to(285)
	await _jump()
	await _move_to(825)
	_check(int(player.get("coin_count")) == 4, "Four lower Coins collected physically")
	var inventory: Dictionary = editor.get("inventory") as Dictionary
	for item: StringName in [&"differentiate", &"integrate", &"gravity"]:
		_check(int(inventory.get(item, 0)) == 1, "Stage 13 contact pickup: " + String(item))
	await _wait_hazard("MovingHazardVertical", "y", 300, false)
	editor.call("_open_gravity_selector")
	_check(paused and (editor.get("gravity_panel") as Control).visible, "Gravity selector pauses")
	editor.call("_apply_gravity_selection", Vector2.UP)
	_check(not paused and (player.call("get_gravity_direction") as Vector2) == Vector2.UP, "Gravity selection resumes with UP")
	_check(int((editor.get("inventory") as Dictionary).get(&"gravity", 0)) == 0, "Gravity Item consumed")
	await _move_to(940)
	await _ticks(80)
	_check(player.is_on_floor(), "Actual inverted ceiling landing")
	await _wait_hazard("MovingHazardCeiling", "x", 1140, true)
	await _jump(1.0, 34)
	await _jump(1.0, 26)
	await _move_to(1415)
	_check((editor.get("next_button") as Button).visible and not (editor.get("next_button") as Button).disabled, "Stage 13 Clear now offers Stage 14 NEXT")
	await _finish("Stage 13 physical gravity/ceiling route", 7)


func _scores() -> void:
	var expected_recommendations: PackedInt32Array = PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	var expected_maximums: PackedInt32Array = PackedInt32Array([1, 2, 3, 1, 1, 2, 2, 3, 2, 1, 1, 3, 3])
	for number: int in range(1, 14):
		var data: StageData = load("res://stages/stage_%d.tres" % number) as StageData
		_check(data.recommended_graph_count == expected_recommendations[number - 1], "Stage %d recommendation matches playtest adjustment" % number)
		_check(data.max_graph_count == expected_maximums[number - 1], "Stage %d maximum Graph count is unchanged" % number)
		_check(data.recommended_graph_count >= 1 and data.recommended_graph_count <= data.max_graph_count, "Valid recommendation Stage %d" % number)
		for count: int in range(1, data.max_graph_count + 1):
			var expected: int = 70 + roundi(30.0 * minf(1.0, float(data.recommended_graph_count) / float(count)))
			_check(int(data.calculate_score(1, 1, count)["total"]) == expected, "Stage %d Graph count %d score" % [number, count])
		_check(int(data.calculate_score(0, 1, data.recommended_graph_count)["total"]) == 30, "Coins still required for full score Stage %d" % number)
		print("SCORE Stage ", number, " recommended=", data.recommended_graph_count, " maximum=", data.max_graph_count)


func _run() -> void:
	await _stage_one()
	await _stage_nine()
	await _stage_thirteen()
	_scores()
	if failures.is_empty():
		print("FINAL STAGE REACHABILITY PASSED: 1/9/13 physical full-Coin clears; gravity; all Stage scores")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
