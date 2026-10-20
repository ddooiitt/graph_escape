extends "res://tests/stage_layout_validation.gd"
## Physical witnesses for Stage 4/7; formulas are examples, not enforced answers.
## R2 (2026-10-20): Stage 7 is one cosine Graph through gate walls (the two-parabola route is gone).


func _safe_slopes() -> void:
	var maximum: float = 0.0
	for value: Variant in editor.get("graphs") as Array:
		var graph: GraphPlatform = value as GraphPlatform
		_check(graph.collision_active, "Graph has real PLAY collision")
		for child: Node in graph.collision_body.get_children():
			var collision: CollisionShape2D = child as CollisionShape2D
			if collision == null or not collision.shape is SegmentShape2D:
				continue
			var segment: SegmentShape2D = collision.shape as SegmentShape2D
			var delta: Vector2 = segment.b - segment.a
			maximum = maxf(maximum, absf(delta.y / delta.x))
	_check(maximum <= 1.0, "Witness Graph segments stay below 45 degrees")
	print("MAX GRAPH SLOPE: ", maximum)


func _stage_four() -> void:
	await _open(4, ["0.038*(x-10)^2-1.9"])
	_safe_slopes()
	await _move_to(260)
	await _jump()
	await _move_to(520) # Short of the valley laser (T1-H).
	await _wait_laser_off("PeriodicLaser1")
	await _move_to(980)
	await _jump()
	await _move_to(1080)
	await _jump(1.0, 35)
	await _move_to(1160)
	await _finish("Stage 4 single valley Graph", 5)


## R2 (2026-10-20): the gates follow a cosine wave; one Graph walks it end to end.
func _stage_seven() -> void:
	await _open(7, ["0.5-1.5*cos(0.6283*x)"])
	_safe_slopes()
	await _move_to(1240)
	await _finish("Stage 7 one cosine Graph through the gates", 6)


func _shortcut(stage_number: int, formula: String, total: int) -> void:
	await _open(stage_number, [formula])
	var peak: Array[int] = [int(player.get("coin_count"))]
	player.connect("coin_count_changed", func(count: int) -> void: peak[0] = maxi(peak[0], count))
	for tick: int in range(380):
		Input.action_press("adv_right")
		if player.is_on_floor() and tick % 24 == 0:
			Input.action_press("jump")
		else:
			Input.action_release("jump")
		await physics_frame
		if bool(editor.get("stage_cleared")) or int(editor.get("attempt_serial")) != start_serial:
			break
	_check(peak[0] < total, "Sample constant plus jump bypass does not collect all Coins")
	print("SHORTCUT Stage ", stage_number, " formula=", formula, " peak=", peak[0], "/", total)
	Input.action_release("adv_right")
	Input.action_release("jump")
	# Let a pending deferred respawn finish before removing its editor instance.
	await _ticks(20)
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


func _run() -> void:
	await _stage_four()
	await _stage_seven()
	await _shortcut(4, "0.24", 5)
	await _shortcut(4, "-1.8", 5)
	await _shortcut(7, "-0.3", 6)
	await _shortcut(7, "-1", 6)
	var four: StageData = load("res://stages/stage_4.tres") as StageData
	var seven: StageData = load("res://stages/stage_7.tres") as StageData
	_check(four.max_graph_count == 1 and four.recommended_graph_count == 1, "Stage 4 stays single Graph")
	_check(seven.recommended_graph_count == 1, "Stage 7 recommendation reflects playtest")
	_check(int(seven.calculate_score(6, 6, 2)["total"]) == 85, "Two Graphs score against one-Graph recommendation")
	_check(int(seven.calculate_score(6, 6, 3)["total"]) == 80, "Third Graph penalty calculation")
	if failures.is_empty():
		print("STAGE CURVE VALIDATION PASSED: 4/7 physical full-Coin clears; safe slopes; bypass samples")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
