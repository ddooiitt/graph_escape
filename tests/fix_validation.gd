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
	_validate_stage_13(failures)
	_validate_graph_geometry(failures)
	_validate_stage_resources(failures)
	_validate_all_stage_entry(failures)
	_validate_edit_play_result_states(failures)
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
	if tutorial_data.validate_formula("x^2").is_empty():
		failures.append("Tutorial input restriction did not reject exponentiation")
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
	if not expanded_bounds.has_point(Vector2(-10.0, 50.0)) or expanded_bounds.has_point(Vector2(-20.0, 50.0)):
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
	if registered_stages.size() != 13:
		failures.append("Main scene did not register all 13 stages")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	if int(editor.get("current_stage_index")) != 12:
		failures.append("Main scene could not start Stage 13")
	var top_inventory: Control = editor.get("inventory_box") as Control
	if top_inventory == null or top_inventory.get_parent().get_parent().get_parent().name != "TopInventoryBar":
		failures.append("Inventory is not hosted in the independent top bar")
	elif top_inventory.custom_minimum_size.x < 9.0 * 112.0 + 8.0 * 8.0:
		failures.append("Top Inventory does not reserve enough width for nine shortcut slots")
	var right_context: Control = editor.get("mini_hud") as Control
	if right_context == null or right_context.name != "RightContextPanel":
		failures.append("Right Context Panel is missing")
	var bottom_workspace: Control = editor.get("bottom_panel") as Control
	if bottom_workspace == null or bottom_workspace.name != "GraphEditorBar":
		failures.append("Bottom Edit Workspace is missing")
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
	number_event.keycode = KEY_2
	if int(editor.call("_inventory_slot_for_key", number_event)) != 1:
		failures.append("Inventory number shortcut mapping failed")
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
	if not help.visible or context_box.visible:
		failures.append("Help did not replace the Right Context content")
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
	for stage_index: int in range(13):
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


func _validate_edit_play_result_states(failures: Array[String]) -> void:
	var main_scene: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = main_scene.instantiate()
	var editor: Node = main.get_node("GraphEditor")
	root.add_child(main)
	editor.call("_on_add_pressed")
	var formula_input: LineEdit = editor.get("formula_input") as LineEdit
	formula_input.text = "0"
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	if not bool(editor.get("game_started")):
		failures.append("EDIT to PLAY transition failed")
	var play_context: Label = editor.get("context_graph_label") as Label
	if not play_context.text.contains("Score") or not play_context.text.contains("Gravity"):
		failures.append("PLAY Right Context is missing Score or Gravity status")
	var bottom_workspace: Control = editor.get("bottom_panel") as Control
	if bottom_workspace.visible:
		failures.append("Bottom Edit Workspace remained visible in PLAY")
	var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	if graphs.is_empty() or not graphs[0].collision_active:
		failures.append("Graph collision did not activate in PLAY")
	graphs[0].try_set_formula("x")
	editor.call("_finish_return_to_edit")
	if bool(editor.get("game_started")) or not bottom_workspace.visible:
		failures.append("PLAY to EDIT transition failed")
	if graphs[0].formula != "0":
		failures.append("R/Edit transition did not restore the attempt formula")
	editor.set("game_started", true)
	editor.set("stage_cleared", true)
	var current_stage: EscapeStage = editor.get("current_stage") as EscapeStage
	editor.set("last_score", current_stage.data.calculate_score(0, int(editor.get("total_coins")), graphs.size()))
	editor.call("_finish_clear")
	var clear_overlay: Control = editor.get("clear_overlay") as Control
	var clear_details: Label = editor.get("clear_details") as Label
	if not clear_overlay.visible or not clear_details.text.contains("SCORE"):
		failures.append("Clear Result did not show the current run score")
	root.remove_child(main)
	main.free()
