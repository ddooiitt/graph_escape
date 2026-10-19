extends "res://tests/stage_layout_validation.gd"
## Stage 6/12 witnesses. All movement, pickups and clears use real physics/input.


func _stage_six() -> void:
	await _open(6, ["0.35*(x-10.6)+0.35*abs(x-10.6)"]) # R2: one kinked Graph (max 1).
	await _move_to(780)
	await _jump(-1.0, 25)
	await _move_to(570)
	await _move_to(740)
	await _ticks(35)
	await _jump(1.0, 43)
	await _move_to(1160)
	await _finish("Stage 6 low/high/merge", 4)


func _low_route() -> void:
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var hazard: Node2D = stage.get_node("MovingHazardH") as Node2D
	# Collect the low Coin while the patrol is moving away, before jumping past it.
	await _move_to(390)
	var waiting_x: float = hazard.position.x
	var collection_window: bool = false
	for tick: int in range(500):
		await physics_frame
		if hazard.position.x >= 600.0 and hazard.position.x > waiting_x:
			collection_window = true
			break
		waiting_x = hazard.position.x
	_check(collection_window, "Low Coin collection timing window")
	await _move_to(570)
	_check(bool(stage.get_node("Coins/Coin3").get("collected")), "Low Coin collected before Hazard jump")
	var jump_ticks: int = 0
	var previous_x: float = hazard.position.x
	Input.action_press("adv_right")
	var reached: bool = false
	for tick: int in range(420):
		var approach_distance: float = 95.0 if hazard.position.x < previous_x else 70.0
		previous_x = hazard.position.x
		if jump_ticks > 0:
			jump_ticks -= 1
			if jump_ticks == 0:
				Input.action_release("jump")
		elif player.is_on_floor() and absf(hazard.position.x - player.position.x) < approach_distance and absf(hazard.position.y - player.position.y) < 40.0:
			Input.action_press("jump")
			jump_ticks = 2
		await physics_frame
		if player.position.x >= 738.0:
			reached = true
			break
		if int(editor.get("attempt_serial")) != start_serial:
			break
	Input.action_release("jump")
	Input.action_release("adv_right")
	await _ticks(12)
	_check(reached, "Lower route passes horizontal Hazard")


func _stage_twelve(item: StringName = &"") -> void:
	var second: String = "0.8*(x-10)"
	if item == &"differentiate":
		second = "0.4x^2-8x+40"
	elif item == &"integrate":
		second = "0.8"
	await _open(12, ["0", second])
	await _move_to(300)
	var inventory: Dictionary = editor.get("inventory") as Dictionary
	_check(int(inventory.get(&"differentiate", 0)) == 1 and int(inventory.get(&"integrate", 0)) == 1, "Both Items collected by contact")
	if not item.is_empty():
		editor.call("use_math_item", item, 1)
		if item == &"integrate":
			(editor.get("integration_constant_input") as LineEdit).text = "-8"
			editor.call("_update_integration_preview", "-8")
			editor.call("_apply_integration_preview")
		await process_frame
		await process_frame
		_check(not paused and int((editor.get("inventory") as Dictionary).get(item, 0)) == 0, "Selected Item consumed and PLAY resumes")
		var graph: GraphPlatform = (editor.get("graphs") as Array)[1] as GraphPlatform
		_check(is_equal_approx(graph.calculate_y(11.0), 0.8) and graph.collision_active, "Item creates active rising Graph")
	await _low_route()
	await _move_to(740)
	# The last Hazard jump can still be descending when the lower route ends.
	await _ticks(35)
	await _jump(-1.0, 25)
	await _move_to(480)
	await _move_to(700)
	await _ticks(35)
	await _jump(1.0, 43)
	await _move_to(900)
	await _jump()
	var vertical: Node2D = (editor.get("current_stage") as EscapeStage).get_node("MovingHazardV") as Node2D
	var previous_y: float = vertical.position.y
	var safe_window: bool = false
	for tick: int in range(500):
		await physics_frame
		if vertical.position.y >= 400.0 and vertical.position.y > previous_y:
			safe_window = true
			break
		previous_y = vertical.position.y
	_check(safe_window, "Safe timing window at high route")
	await _move_to(1160)
	await _finish("Stage 12 " + (String(item) if not item.is_empty() else "without Item use"), 4)


func _shortcut(stage_number: int, formula: String) -> void:
	await _open(stage_number, [formula])
	var peak_coins: Array[int] = [int(player.get("coin_count"))]
	player.connect("coin_count_changed", func(count: int) -> void: peak_coins[0] = maxi(peak_coins[0], count))
	# Repeated forward jumps are the old easy bypass. Ceiling/Hazard must matter.
	for tick: int in range(360):
		Input.action_press("adv_right")
		if player.is_on_floor() and tick % 24 == 0:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await physics_frame
		if bool(editor.get("stage_cleared")) or int(editor.get("attempt_serial")) != start_serial:
			break
	_check(peak_coins[0] < 4, "Stage %d easy one-Graph bypass reduced: %s" % [stage_number, formula])
	print("SHORTCUT Stage ", stage_number, " formula=", formula, " peak coins=", peak_coins[0], "/4")
	Input.action_release("adv_right")
	Input.action_release("jump")
	await _ticks(12)
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


func _run() -> void:
	await _stage_six()
	await _stage_twelve()
	await _stage_twelve(&"differentiate")
	await _stage_twelve(&"integrate")
	for stage_number: int in [6, 12]:
		var data: StageData = load("res://stages/stage_%d.tres" % stage_number) as StageData
		_check(data.recommended_graph_count == 1, "Playtest recommendation is one Graph")
		_check(int(data.calculate_score(4, 4, 2)["total"]) == 85, "Two-Graph score formula against a one-Graph recommendation (Stage 6 now allows one)")
		_check(int(data.calculate_score(4, 4, 3)["total"]) == 80, "Third Graph penalty")
		await _shortcut(stage_number, "0")
		await _shortcut(stage_number, "0.2x" if stage_number == 6 else "0.3x-2")
	if failures.is_empty():
		print("STAGE PAIR VALIDATION PASSED: 6/12 physical full-Coin clears; Stage 6 one kinked Graph, 12 two Graphs; Items optional; bypass samples")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
