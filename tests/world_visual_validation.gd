extends SceneTree

const SNAPSHOT: String = "res://.godot/world-physics-before.json"
var failures: Array[String] = []
var phase: int = 8


func _init() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--phase="):
			phase = argument.trim_prefix("--phase=").to_int()
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	current_scene = main
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	player.set_physics_process(false)
	await process_frame
	await process_frame
	var signature: Dictionary = _signature(main)
	if "--baseline" in OS.get_cmdline_user_args():
		var file: FileAccess = FileAccess.open(SNAPSHOT, FileAccess.WRITE)
		file.store_string(JSON.stringify(signature))
		file.close()
		print("WORLD BASELINE SAVED")
	else:
		_check(signature == JSON.parse_string(FileAccess.get_file_as_string(SNAPSHOT)), "Physics/coordinates/scripts match pre-visual baseline")
		var visual: Node = player.get_node_or_null("Polygon2D/WorldVisual")
		_check(visual != null, "Player visual attached to original slope rotation node")
		var shape: CollisionShape2D = player.get_node("CollisionShape2D") as CollisionShape2D
		player.call("set_gravity_direction", Vector2.UP)
		_check(is_equal_approx(absf((player.get("visual") as Node2D).rotation), PI), "Visual keeps gravity rotation")
		_check(is_zero_approx(shape.rotation), "Player collision does not rotate")
		player.call("set_gravity_direction", Vector2.DOWN)
		if phase >= 3:
			var stage: Node = editor.get("current_stage")
			_check(stage.get_node("Coins/CoinNegativeXY/WorldVisual") != null, "Coin visual")
			_check(stage.get_node("Exit/WorldVisual") != null, "Exit visual")
		if phase >= 4:
			for path: String in ["RouteHazard", "MovingHazardVertical", "MovingHazardCeiling"]:
				_check((editor.get("current_stage") as Node).get_node_or_null(path + "/WorldVisual") != null, path + " visual")
			for path: String in ["MovingHazardVertical", "MovingHazardCeiling"]:
				var hazard: Node2D = (editor.get("current_stage") as Node).get_node(path) as Node2D
				var start: Vector2 = hazard.position
				hazard.call("set_gameplay_enabled", true)
				hazard.call("_physics_process", 0.5)
				var direction: Vector2 = Vector2.DOWN if int(hazard.get("movement_axis")) == 1 else Vector2.RIGHT
				var distance: float = 0.5 * float(hazard.get("move_speed")) * signf(float(hazard.get("travel_distance")))
				_check(hazard.position.is_equal_approx(start + direction * distance), path + " movement unchanged")
				hazard.call("reset_for_attempt")
				hazard.call("set_gameplay_enabled", false)
				_check(hazard.position == start and float(hazard.get("elapsed")) == 0.0, path + " reset unchanged")
		if phase >= 5:
			for path: String in ["DifferentiateItem", "IntegrationItem", "GravityItem"]:
				_check((editor.get("current_stage") as Node).get_node_or_null(path + "/WorldVisual") != null, path + " badge")
		if phase >= 6:
			for path: String in ["StartGround", "GravityCeiling"]:
				_check((editor.get("current_stage") as Node).get_node_or_null(path + "/WorldVisual") != null, path + " tile visual")
		if "--render-world" in OS.get_cmdline_user_args():
			await _capture("world-13-edit")
			editor.call("_on_add_pressed")
			(editor.get("formula_input") as LineEdit).text = "0.3x"
			editor.call("_on_formula_text_changed", "0.3x")
			await _capture("world-13-preview")
			editor.call("_on_save_pressed")
			editor.call("_on_start_pressed")
			await _capture("world-13-play")
			root.size = Vector2i(1280, 720)
			await _capture("world-13-play-1280")
			root.size = Vector2i(1900, 960)
			editor.call("_finish_return_to_edit")
		if phase >= 8:
			await _validate_player_physics(editor, player)
		# Shared visuals must follow each loaded stage without changing physics.
		editor.call("load_stage", 0)
		_check(player.get_node_or_null("Polygon2D/WorldVisual") != null, "Stage 1 Player visual attached")
		_check((player.get("visual") as CanvasItem).self_modulate.a == 0.0, "Stage 1 placeholder polygon hidden")
		for index: int in range(1, 12):
			editor.call("load_stage", index)
			_check(not (editor.get("current_stage") as Node).find_children("WorldVisual", "", true, false).is_empty(), "World visual in Stage %d" % (index + 1))
	root.remove_child(main)
	main.free()
	if failures.is_empty():
		print("WORLD VISUAL VALIDATION PASSED: phase %d" % phase)
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _signature(main: Node) -> Dictionary:
	var output: Dictionary = {}
	_capture_physics(main.get_node("Player"), "Player", output)
	_capture_physics(main.get_node("GraphEditor").get("current_stage"), "Stage", output)
	return output


func _validate_player_physics(editor: Node, player: CharacterBody2D) -> void:
	if (editor.get("graphs") as Array).is_empty():
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = "0.3x"
		editor.call("_on_formula_text_changed", "0.3x")
		editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	player.set_physics_process(true)
	for frame: int in range(12):
		await physics_frame
	_check(player.is_on_floor(), "Player stands on original Ground collision")
	var start_x: float = player.global_position.x
	Input.action_press("move_right")
	for frame: int in range(6):
		await physics_frame
	Input.action_release("move_right")
	_check(player.global_position.x > start_x + 15.0, "Player moves with visual attached")
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	_check(player.velocity.y < -350.0, "Player jumps from original Ground")
	player.set_physics_process(false)
	editor.call("_finish_return_to_edit")
	editor.call("_on_start_pressed")
	# x=0 corresponds to (360,570); place above a real generated graph segment.
	player.global_position = Vector2(360, 530)
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)
	for frame: int in range(40):
		await physics_frame
	_check(player.is_on_floor(), "Player lands on actual Graph collision")
	_check(absf((player.get("visual") as Node2D).rotation) > 0.15, "Visual follows Graph slope")
	_check(is_zero_approx((player.get_node("CollisionShape2D") as Node2D).rotation), "Slope does not rotate Player collision")
	player.set_physics_process(false)
	editor.call("_finish_return_to_edit")


func _capture_physics(node: Node, path: String, output: Dictionary) -> void:
	if node is CollisionObject2D or node is CollisionShape2D:
		var values: Dictionary = {}
		for key: String in ["position", "rotation", "scale", "collision_layer", "collision_mask", "monitoring", "monitorable", "disabled"]:
			if key in node:
				values[key] = str(node.get(key))
		if node.get_script() != null:
			values["script"] = node.get_script().resource_path
		if node is CollisionShape2D:
			var shape: Shape2D = (node as CollisionShape2D).shape
			values["shape"] = shape.get_class()
			if shape is RectangleShape2D: values["size"] = str(shape.size)
			if shape is CircleShape2D: values["radius"] = str(shape.radius)
		output[path] = values
	for child: Node in node.get_children():
		if child.name != "WorldVisual":
			_capture_physics(child, path + "/" + String(child.name), output)


func _capture(filename: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png("res://.godot/" + filename + ".png") == OK, filename)


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
