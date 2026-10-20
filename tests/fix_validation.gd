extends SceneTree

const STAGE_PROGRESS: GDScript = preload("res://scripts/stage_progress.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var failures: Array[String] = []
	_validate_negative_formula_samples(failures)
	_validate_formula_paths(failures)
	_validate_calculus(failures)
	_validate_gravity_model(failures)
	_validate_progress_records(failures)
	await _validate_stage_13(failures)
	_validate_graph_geometry(failures)
	_validate_stage_resources(failures)
	await _validate_all_stage_entry(failures)
	await _validate_edit_play_result_states(failures)
	if failures.is_empty():
		print("FIX validation passed")
		quit(0)
		return
	for failure: String in failures:
		push_error(failure)
	quit(1)


func _validate_negative_formula_samples(failures: Array[String]) -> void:
	var cases: Array[Dictionary] = [
		{"formula": "x", "x": -2.0, "expected": -2.0},
		{"formula": "x^2", "x": -3.0, "expected": 9.0},
		{"formula": "abs(x)", "x": -4.0, "expected": 4.0},
		{"formula": "sin(x)", "x": -PI / 2.0, "expected": -1.0},
	]
	for test_case: Dictionary in cases:
		var parser: MathFormula = MathFormula.new()
		var formula: String = String(test_case["formula"])
		if not parser.compile(formula):
			failures.append("Formula compile failed for %s: %s" % [formula, parser.last_error])
			continue
		var actual: float = parser.evaluate(float(test_case["x"]))
		var expected: float = float(test_case["expected"])
		if not is_equal_approx(actual, expected):
			failures.append("Negative X sample failed for %s: %s != %s" % [formula, actual, expected])


func _validate_formula_paths(failures: Array[String]) -> void:
	var tutorial_data: StageData = StageData.new()
	tutorial_data.allowed_operators = PackedStringArray(["+", "-", "*", "/"])
	if not tutorial_data.validate_formula("x^2").is_empty():
		failures.append("Stage guidance still rejects supported exponentiation")
	if not tutorial_data.validate_formula("sin(x)").is_empty():
		failures.append("Stage guidance still rejects supported functions")
	if not tutorial_data.validate_transformed_formula("x^2").is_empty():
		failures.append("Transformation validation incorrectly applied tutorial restrictions")
	if tutorial_data.validate_transformed_formula("sin(").is_empty():
		failures.append("Transformation validation accepted an invalid parser result")


func _validate_calculus(failures: Array[String]) -> void:
	var derivative_cases: PackedStringArray = PackedStringArray([
		"x", "x^2", "2x+3", "sin(x)", "cos(x)",
	])
	for formula: String in derivative_cases:
		var derivative: MathDerivative = MathDerivative.new()
		var output: String = derivative.differentiate(formula)
		if output.is_empty():
			failures.append("Supported derivative failed for %s: %s" % [formula, derivative.last_error])
			continue
		var parser: MathFormula = MathFormula.new()
		if not parser.compile(output):
			failures.append("Derivative output is invalid for %s: %s" % [formula, parser.last_error])

	var integration_cases: PackedStringArray = PackedStringArray([
		"0.3x", "2x", "2x+3", "x^2", "sin(x)", "cos(x)",
	])
	for formula: String in integration_cases:
		var integration: MathIntegration = MathIntegration.new()
		var output: String = integration.integrate(formula)
		if output.is_empty():
			failures.append("Supported integration failed for %s: %s" % [formula, integration.last_error])
			continue
		var parser: MathFormula = MathFormula.new()
		if not parser.compile(output):
			failures.append("Integration output is invalid for %s: %s" % [formula, parser.last_error])

	var unsupported: MathIntegration = MathIntegration.new()
	if not unsupported.integrate("e^(sin(x))").is_empty():
		failures.append("Unsupported integration was accepted")
	elif not unsupported.last_error.contains("지원하지 않는"):
		failures.append("Unsupported integration did not provide a classified message")


func _validate_gravity_model(failures: Array[String]) -> void:
	var holder: Node2D = Node2D.new()
	var editor_stub: Node = Node.new()
	editor_stub.name = "GraphEditor"
	holder.add_child(editor_stub)
	var player_scene: PackedScene = load("res://scenes/player.tscn") as PackedScene
	var test_player: CharacterBody2D = player_scene.instantiate() as CharacterBody2D
	holder.add_child(test_player)
	root.add_child(holder)
	var cases: Array[Dictionary] = [
		{"gravity": Vector2.DOWN, "movement": Vector2.RIGHT},
		{"gravity": Vector2.UP, "movement": Vector2.RIGHT},
		{"gravity": Vector2.LEFT, "movement": Vector2.DOWN},
		{"gravity": Vector2.RIGHT, "movement": Vector2.DOWN},
	]
	for test_case: Dictionary in cases:
		var gravity: Vector2 = test_case["gravity"] as Vector2
		var expected_movement: Vector2 = test_case["movement"] as Vector2
		test_player.call("set_gravity_direction", gravity)
		if not test_player.up_direction.is_equal_approx(-gravity):
			failures.append("Player up_direction did not oppose gravity %s" % gravity)
		var movement: Vector2 = test_player.call("get_movement_axis") as Vector2
		if not movement.is_equal_approx(expected_movement):
			failures.append("Movement axis mismatch for gravity %s" % gravity)
	var collision_shape: CollisionShape2D = test_player.get_node("CollisionShape2D") as CollisionShape2D
	if not is_zero_approx(collision_shape.rotation):
		failures.append("Player CollisionShape2D rotated with gravity")
	test_player.set("play_bounds", Rect2(0.0, 0.0, 100.0, 100.0))
	var expanded_bounds: Rect2 = test_player.call("_expanded_play_bounds") as Rect2
	if not expanded_bounds.has_point(Vector2(-160.0, 50.0)) or expanded_bounds.has_point(Vector2(-170.0, 50.0)):
		failures.append("World bounds do not wait for the full player shape to exit")
	holder.queue_free()


func _validate_progress_records(failures: Array[String]) -> void:
	var save_path: String = "res://tests/.fix_progress_validation.cfg"
	var absolute_path: String = ProjectSettings.globalize_path(save_path)
	DirAccess.remove_absolute(absolute_path)
	var save_error: Error = STAGE_PROGRESS.mark_stage_cleared(0, 3, 6, 70, save_path)
	if save_error != OK:
		failures.append("Progress save failed: %s" % error_string(save_error))
		return
	STAGE_PROGRESS.mark_stage_cleared(0, 2, 6, 60, save_path)
	var lower_replay: Dictionary = STAGE_PROGRESS.load_progress(save_path)
	var lower_coins: PackedInt32Array = lower_replay["best_coins_by_stage"] as PackedInt32Array
	var lower_scores: PackedInt32Array = lower_replay["best_score_by_stage"] as PackedInt32Array
	if lower_coins[0] != 3 or lower_scores[0] != 70:
		failures.append("Lower replay overwrote best records")
	STAGE_PROGRESS.mark_stage_cleared(0, 4, 6, 91, save_path)
	var higher_replay: Dictionary = STAGE_PROGRESS.load_progress(save_path)
	var higher_coins: PackedInt32Array = higher_replay["best_coins_by_stage"] as PackedInt32Array
	var higher_scores: PackedInt32Array = higher_replay["best_score_by_stage"] as PackedInt32Array
	if higher_coins[0] != 4 or higher_scores[0] != 91:
		failures.append("Higher replay did not update best records")
	DirAccess.remove_absolute(absolute_path)


func _validate_stage_13(failures: Array[String]) -> void:
	var stage_scene: PackedScene = load("res://stages/stage_13.tscn") as PackedScene
	if stage_scene == null:
		failures.append("Stage 13 scene could not be loaded")
		return
	var stage: EscapeStage = stage_scene.instantiate() as EscapeStage
	root.add_child(stage)
	if stage.data.graph_x_min >= 0.0 or stage.data.graph_x_max - stage.data.graph_x_min < 28.0:
		failures.append("Stage 13 does not provide the wider negative-X graph range")
	if stage.data.graph_y_min >= 0.0:
		failures.append("Stage 13 does not provide a negative-Y graph range")
	var expected_spawn: Vector2 = Vector2(105.0, 555.0)
	if not stage.data.get_spawn_position().is_equal_approx(expected_spawn):
		failures.append("Stage 13 free math-coordinate spawn conversion failed")
	var negative_coin: Node2D = stage.get_node("Coins/CoinNegativeXY") as Node2D
	var negative_coin_math: Vector2 = stage.data.stage_to_math_position(negative_coin.position)
	if negative_coin_math.x >= 0.0 or negative_coin_math.y >= 0.0:
		failures.append("Stage 13 does not place an object in negative X / negative Y")
	for item_id: String in ["differentiate", "integrate", "gravity"]:
		if not stage.data.allowed_items.has(item_id):
			failures.append("Stage 13 is missing item support: %s" % item_id)
	if stage.get_node_or_null("GravityItem") == null:
		failures.append("Stage 13 gravity item is missing")
	if stage.get_node_or_null("MovingHazardCeiling") == null:
		failures.append("Stage 13 moving hazard is missing")
	if stage.get_coin_total() != 7:
		failures.append("Stage 13 coin total is not 7")
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = main_scene.instantiate()
	var editor: Node = main.get_node("GraphEditor")
	var registered_stages: Array[PackedScene] = editor.get("stage_scenes") as Array[PackedScene]
	if registered_stages.size() != 16:
		failures.append("Main scene did not register all 16 stages")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	if int(editor.get("current_stage_index")) != 12:
		failures.append("Main scene could not start Stage 13")
	var top_inventory: Control = editor.get("inventory_box") as Control
	if top_inventory == null or top_inventory.get_parent().get_parent().get_parent().name != "TopInventoryBar":
		failures.append("Inventory is not hosted in the independent top bar")
	elif top_inventory.size_flags_horizontal != Control.SIZE_EXPAND_FILL:
		failures.append("Top Inventory does not expand between Stage and Coin HUD")
	var right_context: Control = editor.get("mini_hud") as Control
	if right_context == null or right_context.name != "RightContextPanel":
		failures.append("Right Context Panel is missing")
	var bottom_workspace: Control = editor.get("bottom_panel") as Control
	if bottom_workspace == null or bottom_workspace.name != "GraphEditorBar":
		failures.append("Bottom Edit Workspace is missing")
	var map_host: ColorRect = main.get_node("MapHost") as ColorRect
	if map_host.position != Vector2(0.0, 80.0) or map_host.size != Vector2(1560.0, 740.0):
		failures.append("Stage 13 EDIT map layout does not match the reserved workspace")
	# EDIT now includes the approved Graph Count row in the existing context.
	var count_label: Label = editor.get("context_status_label") as Label
	var count_row_height: float = count_label.get_combined_minimum_size().y + 12.0
	# The count is out of the full-score graph count, which the puzzle
	# difficulty pass raised to 2 for Stage 13 (568b9e8): read it from the data.
	if count_label.text != "그래프 0 / %d" % maxi(1, stage.data.recommended_graph_count) or not count_label.is_visible_in_tree():
		failures.append("Stage 13 EDIT Graph Count is missing")
	# B9d adds the star goals and the hint bulb to the EDIT context.
	var hint_height: float = (editor.get("hint_box") as Control).get_combined_minimum_size().y + 12.0
	if right_context.offset_top != 88.0 or right_context.size.y > 200.0 + count_row_height + hint_height:
		failures.append("Stage 13 empty Right Context is not compact")
	var top_stage_label: Label = editor.get("top_stage_label") as Label
	var coin_summary: Label = editor.get("coin_hud_label") as Label
	if top_stage_label.text != "스테이지 13" or not coin_summary.text.contains("코인"):
		failures.append("Top Bar is missing the Stage 13 or coin summary")
	if top_inventory.get_child_count() != 3:
		failures.append("Empty Top Bar inventory is missing its three visual slots")
	var stage_map_right: float = stage.data.graph_origin.x + stage.data.graph_x_max * stage.data.pixels_per_unit
	var stage_map_bottom: float = stage.data.graph_origin.y - stage.data.graph_y_min * stage.data.pixels_per_unit
	if right_context.position.x <= stage_map_right:
		failures.append("Right Context Panel overlaps the Stage 13 map range")
	if bottom_workspace.position.y < stage_map_bottom:
		failures.append("Bottom Edit Workspace overlaps the Stage 13 map range")
	editor.call("_register_inventory_item", &"differentiate")
	editor.call("_register_inventory_item", &"integrate")
	editor.call("_register_inventory_item", &"gravity")
	editor.call("_refresh_inventory")
	var inventory_order: Array[StringName] = editor.get("inventory_order") as Array[StringName]
	if inventory_order != [&"differentiate", &"integrate", &"gravity"]:
		failures.append("Inventory did not preserve pickup order")
	var number_event: InputEventKey = InputEventKey.new()
	number_event.keycode = KEY_2 # Item keys 1 2 3 4 (2026-10-18).
	if int(editor.call("_inventory_slot_for_key", number_event)) != 1:
		failures.append("Inventory 1 2 3 4 shortcut mapping failed")
	editor.call("_consume_inventory_item", &"integrate")
	inventory_order = editor.get("inventory_order") as Array[StringName]
	if inventory_order != [&"differentiate", &"gravity"]:
		failures.append("Inventory did not reindex after middle-slot consumption")
	editor.set("game_started", true)
	var first_inventory_button: Button = top_inventory.get_child(0) as Button
	first_inventory_button.pressed.emit()
	var item_targets_panel: Control = editor.get("item_panel") as Control
	if not item_targets_panel.visible:
		failures.append("Inventory mouse click did not open item use")
	item_targets_panel.hide()
	editor.call("_use_inventory_slot", 1)
	var gravity_selector: Control = editor.get("gravity_panel") as Control
	if not gravity_selector.visible or not paused:
		failures.append("Inventory shortcut did not open the paused gravity selector")
	var gravity_grids: Array[Node] = gravity_selector.find_children("*", "GridContainer", true, false)
	if gravity_grids.size() != 1 or gravity_grids[0].get_child_count() != 9:
		failures.append("Gravity selector does not use an exact 3x3 cross layout")
	else:
		for child_index: int in [1, 3, 5, 7]:
			var direction_button: Button = gravity_grids[0].get_child(child_index) as Button
			if direction_button == null or direction_button.custom_minimum_size != Vector2(120.0, 58.0):
				failures.append("Gravity direction buttons are not equally sized")
				break
	editor.call("_cancel_gravity_selection")
	editor.set("game_started", false)
	editor.call("toggle_help")
	var help: Control = editor.get("help_panel") as Control
	var context_box: Control = editor.get("context_normal_box") as Control
	if help.visible or not context_box.visible: # B9g: H toggles the key guide only.
		failures.append("H covered the Right Context content")
	editor.call("toggle_help")
	var graph_scene: PackedScene = load("res://scenes/graph_platform.tscn") as PackedScene
	var restore_graph: GraphPlatform = graph_scene.instantiate() as GraphPlatform
	restore_graph.formula = "x^2"
	main.get_node("Graphs").add_child(restore_graph)
	var editor_graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	editor_graphs.append(restore_graph)
	editor.call("_select_graph", 0)
	var edit_context: Label = editor.get("context_graph_label") as Label
	var edit_context_button: Button = editor.get("context_edit_button") as Button
	if not edit_context.text.contains("y = x^2") or not edit_context_button.visible:
		failures.append("EDIT Right Context did not show the selected graph")
	editor.call("toggle_help")
	editor.call("_edit_selected_graph")
	var formula_editor: Control = editor.get("editor_panel") as Control
	if help.visible or not formula_editor.visible:
		failures.append("Graph Edit did not replace Help with the editor")
	editor.call("_on_cancel_pressed")
	editor.call("_save_attempt_start_formulas")
	restore_graph.try_set_formula("2x")
	editor.call("_restore_attempt_start_formulas")
	if restore_graph.formula != "x^2":
		failures.append("Calculus formula restore failed")
	var second_graph: GraphPlatform = graph_scene.instantiate() as GraphPlatform
	second_graph.formula = "-x+3"
	main.get_node("Graphs").add_child(second_graph)
	editor_graphs.append(second_graph)
	editor.call("refresh_graph_metadata")
	var multiple_graphs_text: String = String(editor.call("_get_active_graphs_text"))
	if not multiple_graphs_text.contains("A  y = x^2") or not multiple_graphs_text.contains("B  y = -x+3"):
		failures.append("PLAY Active Graphs did not display multiple graphs")
	editor.set("selected_graph_index", 1)
	editor.call("_move_selected_graph", -1)
	# B9f: the arrows only select; the order (and the A/B list) stays.
	var reordered_graphs_text: String = String(editor.call("_get_active_graphs_text"))
	if int(editor.get("selected_graph_index")) != 0 or not reordered_graphs_text.contains("A  y = x^2") or not reordered_graphs_text.contains("B  y = -x+3"):
		failures.append("EDIT arrows changed the Graph order instead of the selection")
	editor.call("_on_delete_pressed", 1)
	var reindexed_graphs_text: String = String(editor.call("_get_active_graphs_text"))
	if editor_graphs.size() != 1 or restore_graph.graph_name != "그래프 A" or reindexed_graphs_text.contains("그래프 B"):
		failures.append("PLAY Active Graphs did not preserve delete reindexing")
	var stage_13_player: Node2D = main.get_node("Player") as Node2D
	var stage_13_player_position: Vector2 = stage_13_player.position
	var stage_13_positions: Dictionary = _capture_node2d_positions(editor.get("current_stage") as EscapeStage)
	editor.call("_on_start_pressed")
	if not bool(editor.get("game_started")) or bottom_workspace.visible:
		failures.append("Stage 13 did not enter the PLAY layout")
	if map_host.size != Vector2(1560.0, 864.0):
		failures.append("Stage 13 PLAY map did not expand")
	if not stage_13_player.position.is_equal_approx(stage_13_player_position):
		failures.append("Stage 13 PLAY layout moved the Player")
	_validate_node2d_positions(
		editor.get("current_stage") as EscapeStage,
		stage_13_positions,
		failures,
		"Stage 13 PLAY layout"
	)
	var stage_13_map_size: Vector2 = map_host.size
	editor.call("toggle_help")
	if help.visible or map_host.size != stage_13_map_size or bottom_workspace.visible:
		failures.append("Stage 13 H changed the PLAY layout")
	editor.call("toggle_help")
	if help.visible or not context_box.visible:
		failures.append("Stage 13 Help did not return to PLAY Status")
	editor.call("respawn_player")
	for _frame: int in range(4):
		await physics_frame
	if not bool(editor.get("game_started")) or map_host.size != stage_13_map_size or bottom_workspace.visible:
		failures.append("Stage 13 Death did not preserve the PLAY layout")
	editor.call("_finish_return_to_edit")
	if bool(editor.get("game_started")) or not bottom_workspace.visible or map_host.size != Vector2(1560.0, 740.0):
		failures.append("Stage 13 R/Edit did not restore the EDIT layout")
	editor.call("_on_start_pressed")
	editor.set("stage_cleared", true)
	editor.set("last_score", (editor.get("current_stage") as EscapeStage).data.calculate_score(
		0,
		int(editor.get("total_coins")),
		(editor.get("graphs") as Array[GraphPlatform]).size()
	))
	editor.call("_finish_clear")
	var stage_13_result: Control = editor.get("clear_overlay") as Control
	if not stage_13_result.visible or bottom_workspace.visible or map_host.size != stage_13_map_size:
		failures.append("Stage 13 Result did not preserve the PLAY layout")
	main.queue_free()
	stage.queue_free()


func _validate_graph_geometry(failures: Array[String]) -> void:
	var graph_scene: PackedScene = load("res://scenes/graph_platform.tscn") as PackedScene
	for formula: String in ["x", "x^2", "abs(x)", "sin(x)"]:
		var graph: GraphPlatform = graph_scene.instantiate() as GraphPlatform
		graph.x_min = -2.0
		graph.x_max = 2.0
		graph.domain_enabled = false
		root.add_child(graph)
		if not graph.try_set_formula(formula):
			failures.append("Graph formula setup failed for %s" % formula)
			graph.queue_free()
			continue
		var line: Line2D = graph.get_node("Line2D") as Line2D
		var has_negative_x: bool = false
		for point: Vector2 in line.points:
			if point.x < 0.0:
				has_negative_x = true
				break
		if not has_negative_x:
			failures.append("Graph preview omitted negative X for %s" % formula)
		var body: StaticBody2D = graph.get_node("StaticBody2D") as StaticBody2D
		if body.get_child_count() == 0:
			failures.append("Graph collision was not generated for %s" % formula)
		if not graph.set_domain(true, -1.0, 1.0):
			failures.append("Graph domain rejected a valid negative range for %s" % formula)
		graph.queue_free()
	var negative_y_graph: GraphPlatform = graph_scene.instantiate() as GraphPlatform
	negative_y_graph.x_min = -2.0
	negative_y_graph.x_max = 2.0
	root.add_child(negative_y_graph)
	negative_y_graph.try_set_formula("-1")
	var negative_y_line: Line2D = negative_y_graph.get_node("Line2D") as Line2D
	var has_negative_math_y: bool = false
	for point: Vector2 in negative_y_line.points:
		if point.y > 0.0:
			has_negative_math_y = true
			break
	if not has_negative_math_y:
		failures.append("Graph preview omitted negative mathematical Y")
	negative_y_graph.queue_free()


func _validate_stage_resources(failures: Array[String]) -> void:
	for stage_number: int in range(1, 14):
		var scene_path: String = "res://stages/stage_%d.tscn" % stage_number
		var packed: PackedScene = load(scene_path) as PackedScene
		if packed == null:
			failures.append("Stage scene failed to load: %s" % scene_path)
			continue
		var stage: EscapeStage = packed.instantiate() as EscapeStage
		if stage == null or stage.data == null:
			failures.append("Stage data failed to load: %s" % scene_path)
		if stage != null:
			stage.free()
	var score_data: StageData = StageData.new()
	score_data.recommended_graph_count = 2
	var score: Dictionary = score_data.calculate_score(3, 6, 2)
	if int(score.get("total", -1)) != 65:
		failures.append("Existing score formula regression")


func _validate_all_stage_entry(failures: Array[String]) -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	for stage_index: int in range(12):
		var main: Node = main_scene.instantiate()
		var editor: Node = main.get_node("GraphEditor")
		editor.set("initial_stage_index", stage_index)
		root.add_child(main)
		if int(editor.get("current_stage_index")) != stage_index:
			failures.append("Stage %d entry failed" % (stage_index + 1))
		var loaded_stage: EscapeStage = editor.get("current_stage") as EscapeStage
		if loaded_stage == null or loaded_stage.data == null:
			failures.append("Stage %d did not load its data" % (stage_index + 1))
			root.remove_child(main)
			main.free()
			continue
		var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
		var bottom_workspace: Control = editor.get("bottom_panel") as Control
		var map_host: ColorRect = main.get_node("MapHost") as ColorRect
		var right_context: Control = editor.get("mini_hud") as Control
		if bool(player.get("gameplay_enabled")) or not bottom_workspace.visible:
			failures.append("Stage %d did not enter the default EDIT state" % (stage_index + 1))
		editor.call("_on_add_pressed")
		var formula_input: LineEdit = editor.get("formula_input") as LineEdit
		formula_input.text = "0"
		editor.call("_on_save_pressed")
		var stage_graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
		if stage_graphs.is_empty():
			failures.append("Stage %d could not create a regression graph" % (stage_index + 1))
		else:
			editor.call("_on_start_pressed")
			if not bool(editor.get("game_started")) or not bool(player.get("gameplay_enabled")):
				failures.append("Stage %d EDIT to PLAY regression" % (stage_index + 1))
			if bottom_workspace.visible or not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 864.0):
				failures.append("Stage %d PLAY layout regression" % (stage_index + 1))
			if not stage_graphs[0].collision_active:
				failures.append("Stage %d graph collision regression" % (stage_index + 1))
			if not loaded_stage.data.allowed_items.is_empty():
				var item_id: StringName = StringName(loaded_stage.data.allowed_items[0])
				if not bool(editor.call("collect_math_item", item_id)):
					failures.append("Stage %d item inventory regression" % (stage_index + 1))
			editor.call("toggle_help")
			var help: Control = editor.get("help_panel") as Control
			if help.visible or not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 864.0):
				failures.append("Stage %d PLAY H regression" % (stage_index + 1))
			editor.call("toggle_help")
			editor.call("return_to_edit_mode")
			await process_frame
			if bool(editor.get("game_started")) or bool(player.get("gameplay_enabled")):
				failures.append("Stage %d R/Edit state regression" % (stage_index + 1))
			if not bottom_workspace.visible or not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 740.0):
				failures.append("Stage %d EDIT layout restore regression" % (stage_index + 1))
		root.remove_child(main)
		main.free()


func _validate_edit_play_result_states(failures: Array[String]) -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = main_scene.instantiate()
	var editor: Node = main.get_node("GraphEditor")
	root.add_child(main)
	var player: Node2D = main.get_node("Player") as Node2D
	var current_stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var player_position: Vector2 = player.position
	var stage_positions: Dictionary = _capture_node2d_positions(current_stage)
	var map_host: ColorRect = main.get_node("MapHost") as ColorRect
	var right_context: Control = editor.get("mini_hud") as Control
	if not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 740.0):
		failures.append("Initial EDIT layout is not using the compact map region")
	if not main.find_children("*", "Camera2D", true, false).is_empty():
		failures.append("UI layout fix unexpectedly introduced a Camera2D")
	editor.call("_on_add_pressed")
	var formula_input: LineEdit = editor.get("formula_input") as LineEdit
	formula_input.text = "0"
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	if not bool(editor.get("game_started")):
		failures.append("EDIT to PLAY transition failed")
	if not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 864.0):
		failures.append("PLAY map did not expand into the hidden edit workspace")
	if not player.position.is_equal_approx(player_position):
		failures.append("EDIT to PLAY layout transition moved the Player")
	_validate_node2d_positions(current_stage, stage_positions, failures, "EDIT to PLAY layout transition")
	var play_context: Label = editor.get("context_graph_label") as Label
	var play_rules: Label = editor.get("stage_rules_label") as Label
	var play_hint: Label = editor.get("stage_hint_label") as Label
	var context_status: Label = editor.get("context_status_label") as Label
	var context_box: Control = editor.get("context_normal_box") as Control
	var help_action: Button = context_box.get_child(context_box.get_child_count() - 1) as Button
	# B9g: status only (no goal / key lines); Gravity only where a Gravity item exists.
	if play_hint.visible and not play_hint.text.is_empty():
		failures.append("PLAY Right Status still shows the objective")
	if play_rules.text.contains("중력") != current_stage.data.allowed_items.has("gravity"):
		failures.append("PLAY Gravity row should appear only with a Gravity item")
	for status_name: String in ["코인", "그래프", "점수"]:
		if not play_rules.text.contains(status_name):
			failures.append("PLAY Right Status is missing %s" % status_name)
	if not play_context.text.contains("사용 중인 그래프") or not play_context.text.contains("A  y = 0"):
		failures.append("PLAY Active Graphs list is missing Graph A")
	if context_status.text.contains("R  편집으로") or help_action.visible:
		failures.append("PLAY Right Status still lists keys (they belong to the key guide)")
	var context_edit_button: Button = editor.get("context_edit_button") as Button
	var context_delete_button: Button = editor.get("context_delete_button") as Button
	if context_edit_button.visible or context_delete_button.visible:
		failures.append("PLAY Right Status still exposes graph editing controls")
	var bottom_workspace: Control = editor.get("bottom_panel") as Control
	if bottom_workspace.visible:
		failures.append("Bottom Edit Workspace remained visible in PLAY")
	var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	if graphs.is_empty() or not graphs[0].collision_active:
		failures.append("Graph collision did not activate in PLAY")
	graphs[0].try_set_formula("x+x+x+x+x+x+x+x+x+x+x+x+x+x+x")
	editor.call("_update_context_panel")
	if not play_context.text.contains("…"):
		failures.append("Long Active Graph formula was not truncated")
	var play_map_size: Vector2 = map_host.size
	editor.call("toggle_help")
	var help: Control = editor.get("help_panel") as Control
	if help.visible or not context_box.visible or map_host.size != play_map_size or bottom_workspace.visible:
		failures.append("PLAY H changed the expanded map layout")
	editor.call("toggle_help")
	if help.visible or not context_box.visible or map_host.size != play_map_size:
		failures.append("PLAY Help did not restore Right Status")
	editor.call("respawn_player")
	for _frame: int in range(4):
		await physics_frame
	if not bool(editor.get("game_started")) or bottom_workspace.visible:
		failures.append("Death respawn did not preserve PLAY UI state")
	if not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 864.0):
		failures.append("Death respawn did not preserve the expanded PLAY map")
	graphs[0].try_set_formula("x")
	editor.call("_finish_return_to_edit")
	if bool(editor.get("game_started")) or not bottom_workspace.visible:
		failures.append("PLAY to EDIT transition failed")
	if not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 740.0):
		failures.append("R/Edit transition did not restore the compact EDIT map")
	if graphs[0].formula != "0":
		failures.append("R/Edit transition did not restore the attempt formula")
	editor.set("game_started", true)
	editor.set("stage_cleared", true)
	editor.call("_show_play_ui")
	editor.set("last_score", current_stage.data.calculate_score(0, int(editor.get("total_coins")), graphs.size()))
	editor.call("_finish_clear")
	var clear_overlay: Control = editor.get("clear_overlay") as Control
	var clear_details: Label = editor.get("clear_details") as Label
	if not clear_overlay.visible or not clear_details.text.contains("점수"):
		failures.append("Clear Result did not show the current run score")
	if bottom_workspace.visible or not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 864.0):
		failures.append("Clear Result did not preserve the PLAY layout")
	editor.set("game_started", false)
	editor.set("stage_cleared", false)
	editor.call("load_stage", 1)
	if not bottom_workspace.visible or not is_equal_approx(map_host.offset_bottom - map_host.offset_top, 740.0):
		failures.append("Stage transition did not restore the EDIT layout")
	root.remove_child(main)
	main.free()


func _capture_node2d_positions(node_root: Node) -> Dictionary:
	var positions: Dictionary = {}
	for child: Node in node_root.find_children("*", "Node2D", true, false):
		var node_2d: Node2D = child as Node2D
		positions[String(node_root.get_path_to(node_2d))] = node_2d.position
	return positions


func _validate_node2d_positions(
	node_root: Node,
	expected_positions: Dictionary,
	failures: Array[String],
	context: String
) -> void:
	for path_text: String in expected_positions:
		var node: Node2D = node_root.get_node_or_null(NodePath(path_text)) as Node2D
		if node == null:
			failures.append("%s removed map node %s" % [context, path_text])
			continue
		var expected: Vector2 = expected_positions[path_text] as Vector2
		if not node.position.is_equal_approx(expected):
			failures.append("%s moved map node %s" % [context, path_text])
