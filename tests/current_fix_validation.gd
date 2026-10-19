extends SceneTree

var failures: Array[String] = []
var phase: int = 1


func _init() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--phase="):
			phase = argument.trim_prefix("--phase=").to_int()
	_run.call_deferred()


func _run() -> void:
	_validate_coordinates()
	if phase >= 2:
		await _validate_input()
	if phase >= 3:
		await _validate_stage_select()
	if phase >= 4:
		_validate_integration()
	if phase >= 5:
		await _validate_calculus_workspace()
	if phase >= 6:
		await _validate_gravity_overlay()
	if phase >= 7:
		await _validate_stage_13_ui()
	if phase >= 8:
		_validate_world_visual()
	if phase >= 9:
		await _validate_integrated_stage_13()
	if phase >= 10:
		await _validate_legacy_items_and_scope()
	if "--render-current" in OS.get_cmdline_user_args():
		await _render_current()
	if failures.is_empty():
		print("CURRENT FIX VALIDATION PASSED: FIX-%d" % phase)
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _validate_coordinates() -> void:
	var data: StageData = StageData.new()
	data.graph_origin = Vector2(600, 500)
	data.graph_x_min = -12
	data.graph_x_max = 8
	data.graph_y_min = -9
	data.graph_y_max = 12
	data.bounds_use_graph_range = true
	data.spawn_uses_math_coordinates = true
	var points: Array[Vector2] = [Vector2(3, -7), Vector2(-9, 10), Vector2(2, 5), Vector2(-3, 6), Vector2(-8, -4)]
	for point: Vector2 in points:
		var position: Vector2 = data.math_to_stage_position(point)
		_check(data.stage_to_math_position(position).is_equal_approx(point), "Free coordinate round trip: %s" % point)
		_check(data.get_play_bounds().has_point(position), "Free coordinate inside bounds: %s" % point)
		data.spawn_math_position = point
		_check(data.get_spawn_position() == position, "Free Spawn: %s" % point)
	_check(data.get_play_bounds() == Rect2(0, -100, 1000, 1050), "Bounds agree with Grid, without screen clamps")
	for index: int in range(1, 13):
		var legacy: StageData = load("res://stages/stage_%d.tres" % index) as StageData
		_check(legacy.get_play_bounds() == legacy.play_bounds, "Legacy bounds unchanged: %d" % index)
	var holder: Node2D = Node2D.new()
	var editor_stub: Node = Node.new()
	editor_stub.name = "GraphEditor"
	holder.add_child(editor_stub)
	var player: CharacterBody2D = (load("res://scenes/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	holder.add_child(player)
	root.add_child(holder)
	player.set_physics_process(false)
	player.set("play_bounds", data.get_play_bounds())
	var expanded: Rect2 = player.call("_expanded_play_bounds") as Rect2
	for partial: Vector2 in [Vector2(-160, 0), Vector2(1160, 0), Vector2(500, -260), Vector2(500, 1110)]:
		_check(expanded.has_point(partial), "Partial overlap survives: %s" % partial)
	for outside: Vector2 in [Vector2(-170, 0), Vector2(1170, 0), Vector2(500, -270), Vector2(500, 1120)]:
		_check(not expanded.has_point(outside), "Fully outside dies: %s" % outside)
	var graph: GraphPlatform = (load("res://scenes/graph_platform.tscn") as PackedScene).instantiate() as GraphPlatform
	graph.position = data.graph_origin
	graph.x_min = -12
	graph.x_max = 8
	graph.formula = "-x"
	holder.add_child(graph)
	_check(graph.set_domain(true, -9, -2), "Negative domain accepted")
	_check(graph.to_global(graph.math_to_local(-9, 9)) == data.math_to_stage_position(Vector2(-9, 9)), "Graph and entity coordinates agree")
	root.remove_child(holder)
	holder.free()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event


func _validate_input() -> void:
	_check(InputMap.event_is_action(_key(KEY_LEFT), "adv_left"), "Left Arrow movement binding")
	_check(InputMap.event_is_action(_key(KEY_RIGHT), "adv_right"), "Right Arrow movement binding")
	_check(not InputMap.event_is_action(_key(KEY_A), "adv_left"), "A is an item key, not movement (B9a)")
	_check(InputMap.event_is_action(_key(KEY_SPACE), "jump"), "Space jump binding")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	await process_frame
	await process_frame
	editor.call("_unhandled_input", _key(KEY_P))
	_check(not bool(editor.get("game_started")), "P with no graph uses existing refusal")
	editor.call("_on_add_pressed")
	var formula: LineEdit = editor.get("formula_input") as LineEdit
	formula.grab_focus()
	editor.call("_unhandled_input", _key(KEY_P))
	_check(not bool(editor.get("game_started")) and (editor.get("editor_panel") as Control).visible, "P does not interrupt text input")
	editor.call("_unhandled_input", _key(KEY_ESCAPE))
	_check(not (editor.get("editor_panel") as Control).visible and (editor.get("graphs") as Array).is_empty(), "Esc cancels Formula editor")
	editor.call("_on_add_pressed")
	formula.text = "0.3x"
	editor.call("_on_formula_text_changed", "0.3x")
	editor.call("_on_save_pressed")
	formula.release_focus()
	editor.call("_unhandled_input", _key(KEY_P))
	_check(bool(editor.get("game_started")), "P reuses PLAY callback")
	_check((editor.get("start_button") as Button).text.contains("P"), "PLAY shortcut hint")
	editor.call("_finish_return_to_edit")
	root.remove_child(main)
	main.free()


func _validate_stage_select() -> void:
	var menu: Control = (load("res://scenes/stage_select.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	await process_frame
	var progress: Dictionary = preload("res://scripts/stage_progress.gd").load_progress("res://.godot/current-fix-missing.cfg")
	menu.call("_apply_progress_ui", progress)
	menu.call("_preview_stage", 12)
	_check((menu.get_node("StageDetail/Content/PlayButton") as Button).disabled, "Locked Stage entry disabled")
	_check((menu.get("map_preview") as Control).get("shapes").size() > 10, "Locked Stage still has visual preview")
	progress["highest_unlocked_stage"] = 12
	menu.call("_apply_progress_ui", progress)
	menu.disconnect("stage_selected", Callable(menu, "_on_stage_selected"))
	var entries: Array[int] = []
	menu.connect("stage_selected", func(number: int) -> void: entries.append(number))
	var cards: Array[Button] = menu.get("stage_buttons") as Array[Button]
	for index: int in [0, 5, 11, 12]:
		cards[index].pressed.emit()
		_check(int(menu.get("selected_stage_index")) == index and entries.is_empty(), "Card selects without entering: %d" % (index + 1))
		var preview: Control = menu.get("map_preview") as Control
		_check((preview.get("bounds") as Rect2) == (load("res://stages/stage_%d.tres" % (index + 1)) as StageData).get_play_bounds(), "Preview covers Stage bounds")
		_check(preview.get_child_count() == 0, "Preview has no live gameplay nodes")
		menu.call("_on_play_button_pressed")
		_check(entries == [index + 1], "PLAY uses selected Stage entry")
		entries.clear()
	menu.call("_preview_stage", 0)
	# Puzzle mode: cards have no GUI focus; arrows move the chosen card (2026-10-19), Space does nothing.
	var right: InputEventKey = _key(KEY_RIGHT)
	root.push_input(right, true)
	await process_frame
	right.pressed = false
	root.push_input(right, true)
	await process_frame
	_check(int(menu.get("selected_stage_index")) == 1 and root.gui_get_focus_owner() == null, "Right arrow moves the Stage selection to the next card")
	menu.call("_input", _key(KEY_SPACE))
	_check(entries.is_empty(), "Space does not enter")
	menu.call("_input", _key(KEY_ENTER))
	_check(entries == [2], "Enter uses selected entry")
	root.remove_child(menu)
	menu.free()


func _validate_integration() -> void:
	for source: String in ["0.3x", "2x", "2x + 3", "x^2", "sin(x)", "cos(x)", "y = sin(x)", "SIN(x)"]:
		var integral: MathIntegration = MathIntegration.new()
		var output: String = integral.integrate(source)
		var original: MathFormula = MathFormula.new()
		var result: MathFormula = MathFormula.new()
		_check(not output.is_empty() and original.compile(source) and result.compile(output), "Integration compiles: " + source)
		if output.is_empty(): continue
		for x: float in [-2.0, -0.5, 0.0, 1.0, 3.0]:
			var derivative: float = (result.evaluate(x + 0.0001) - result.evaluate(x - 0.0001)) / 0.0002
			_check(absf(derivative - original.evaluate(x)) < 0.001, "Integral numerical derivative matches: " + source)
	for source: String in ["e^(sin(x))", "x*x", "sin(x^2)"]:
		var integral: MathIntegration = MathIntegration.new()
		_check(integral.integrate(source).is_empty() and not integral.last_error.is_empty(), "Unsupported result rejected: " + source)


func _validate_calculus_workspace() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	(main.get_node("Player") as Node).set_physics_process(false)
	await process_frame
	editor.call("_on_add_pressed")
	(editor.get("formula_input") as LineEdit).text = "sin(x)"
	editor.call("_on_formula_text_changed", "sin(x)")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	editor.call("collect_math_item", &"integrate")
	editor.call("collect_math_item", &"differentiate")
	var graph: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
	var collision_ids: Array[int] = []
	for child: Node in graph.collision_body.get_children(): collision_ids.append(child.get_instance_id())
	editor.call("_open_item_targets", &"integrate")
	_check((editor.get("item_panel") as Control).anchor_top == 1.0, "Calculus bottom workspace")
	_check((editor.get("calculus_preview_label") as Label).text.contains("-cos(x)"), "sin(x) integral focus preview")
	var preview: Node = editor.get("transform_preview") as Node
	_check(preview != null and preview.find_children("*", "CollisionObject2D", true, false).is_empty(), "Transform preview has no collision")
	_check(graph.formula == "sin(x)" and graph.collision_active, "Preview leaves live formula and physics active")
	editor.call("_apply_calculus_workspace")
	(editor.get("integration_constant_input") as LineEdit).text = "2"
	editor.call("_update_integration_preview", "2")
	_check(graph.formula == "sin(x)", "C live preview leaves real formula unchanged")
	var after_ids: Array[int] = []
	for child: Node in graph.collision_body.get_children(): after_ids.append(child.get_instance_id())
	_check(collision_ids == after_ids, "Preview does not rebuild collision")
	editor.call("_cancel_integration_preview")
	_check(int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 1 and graph.formula == "sin(x)", "Cancel keeps Item and formula")
	editor.call("_open_item_targets", &"integrate")
	editor.call("_apply_calculus_workspace")
	(editor.get("integration_constant_input") as LineEdit).text = "2"
	editor.call("_update_integration_preview", "2")
	editor.call("_apply_integration_preview")
	_check(graph.formula.contains("-cos(x)") and graph.formula.contains("2"), "sin(x) integration applies C")
	_check(not (editor.get("inventory_order") as Array).has(&"integrate"), "Only Apply consumes Item")
	graph.try_set_formula("abs(x)")
	editor.call("collect_math_item", &"integrate")
	editor.call("_open_item_targets", &"integrate")
	_check((editor.get("calculus_apply_button") as Button).disabled and (editor.get("calculus_preview_label") as Label).text.contains("적용할 수 없음"), "Unsupported disables Apply")
	_check(editor.get("transform_preview") == null, "Unsupported has no Preview")
	editor.call("_input", _key(KEY_ESCAPE))
	_check(not paused and not (editor.get("inventory_order") as Array).is_empty(), "Esc closes without consuming")
	graph.try_set_formula("x^2")
	editor.call("_open_item_targets", &"differentiate")
	_check(graph.formula == "x^2", "Differentiation preview preserves original")
	editor.call("_input", _key(KEY_ENTER))
	await process_frame
	_check(graph.formula != "x^2" and not (editor.get("inventory_order") as Array).has(&"differentiate"), "Differentiation Apply consumes once")
	editor.call("_finish_return_to_edit")
	root.remove_child(main)
	main.free()


func _validate_gravity_overlay() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	(main.get_node("Player") as Node).set_physics_process(false)
	await process_frame
	editor.call("_on_add_pressed")
	(editor.get("formula_input") as LineEdit).text = "x"
	editor.call("_on_formula_text_changed", "x")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	for direction: Dictionary in [{"key": KEY_UP, "vector": Vector2.UP}, {"key": KEY_DOWN, "vector": Vector2.DOWN}, {"key": KEY_LEFT, "vector": Vector2.LEFT}, {"key": KEY_RIGHT, "vector": Vector2.RIGHT}]:
		editor.call("collect_math_item", &"differentiate")
		editor.call("collect_math_item", &"gravity")
		editor.call("_open_gravity_selector")
		await process_frame
		var panel: Control = editor.get("gravity_panel") as Control
		var map_control: Control = editor.get("map_host") as Control
		_check(panel.get_global_rect() == Rect2(map_control.get_global_transform_with_canvas().origin, map_control.size), "Gravity Overlay covers only Map on screen")
		_check(paused and (editor.get("gravity_map_overlay") as Control).get_child_count() == 5, "Map overlay pauses Gameplay and has 4 arrows / ESC")
		editor.call("_input", _key(KEY_H))
		editor.call("_input", _key(KEY_R))
		editor.call("_input", _key(KEY_P))
		(editor.get("inventory_box").get_child(0) as Button).pressed.emit()
		editor.call("toggle_help")
		_check(not (editor.get("item_panel") as Control).visible and not bool(editor.get("help_mode")), "Gravity Overlay blocks mouse Items / Help too")
		_check(panel.visible and paused and bool(editor.get("game_started")), "Gravity Overlay blocks H/R/P")
		editor.call("_input", _key(direction["key"] as Key))
		_check(not paused and not panel.visible and (editor.get("player").call("get_gravity_direction") as Vector2) == direction["vector"], "One direction applies and resumes")
		_check(not (editor.get("inventory_order") as Array).has(&"gravity"), "Direction consumes Item")
	editor.call("collect_math_item", &"gravity")
	var before: Vector2 = editor.get("player").call("get_gravity_direction") as Vector2
	editor.call("_open_gravity_selector")
	editor.call("_input", _key(KEY_ESCAPE))
	_check(not paused and (editor.get("inventory_order") as Array).has(&"gravity") and (editor.get("player").call("get_gravity_direction") as Vector2) == before, "Gravity Esc cancels without consumption")
	editor.call("_finish_return_to_edit")
	editor.call("load_stage", 0)
	_check(not (editor.get("gravity_map_overlay") as Control).visible, "Stage 1 has no new Gravity Overlay")
	root.remove_child(main)
	main.free()


func _validate_stage_13_ui() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	(main.get_node("Player") as Node).set_physics_process(false)
	await process_frame
	await process_frame
	var bottom: Control = editor.get("bottom_panel") as Control
	var map: Control = editor.get("map_host") as Control
	_check(bottom.size.y < 160, "Compact EDIT graph bar")
	editor.call("_on_add_pressed")
	var formula: LineEdit = editor.get("formula_input") as LineEdit
	_check(formula.has_focus(), "ADD begins with Formula focus")
	formula.text = "x^2"
	editor.call("_on_formula_text_changed", "x^2")
	formula.text_submitted.emit("x^2")
	_check((editor.get("graphs") as Array).size() == 1 and root.gui_get_focus_owner() == null, "Enter Apply releases focus so P/H work (mouse-only buttons, B9a)")
	editor.call("_unhandled_input", _key(KEY_P))
	await process_frame
	_check(not bottom.visible and not (editor.get("editor_panel") as Control).visible, "PLAY removes EDIT Workspace")
	_check(map.size.y > 800, "PLAY Map expands")
	var before: Rect2 = map.get_rect()
	editor.call("_unhandled_input", _key(KEY_H))
	await process_frame
	# B9g: H toggles the key guide; the old right-panel help never opens.
	_check((editor.get("key_guide_label") as Label).text == "H  키 설명" and not (editor.get("help_panel") as Control).visible and map.get_rect() == before, "H toggles the key guide without resizing Map")
	editor.call("_unhandled_input", _key(KEY_H))
	_check((editor.get("key_guide_label") as Label).text.contains("R  편집으로"), "H reopens the PLAY key guide")
	editor.call("_finish_return_to_edit")
	_check(bottom.visible, "R restores EDIT")
	root.remove_child(main)
	main.free()


func _validate_world_visual() -> void:
	var stage: Node = (load("res://stages/stage_13.tscn") as PackedScene).instantiate()
	root.add_child(stage)
	for path: String in ["StartGround", "GravityCeiling", "Exit", "RouteHazard", "MovingHazardVertical", "MovingHazardCeiling", "DifferentiateItem", "IntegrationItem", "GravityItem"]:
		var parent: Node2D = stage.get_node(path) as Node2D
		var visual: Node2D = parent.get_node("WorldVisual") as Node2D
		_check(visual != null, path + " visual")
		_check((parent.get_node("CollisionShape2D") as Node2D).rotation == 0.0, path + " collision orientation unchanged")
	_check((stage.get_node("GravityCeiling/WorldVisual") as Node2D).rotation_degrees == 180, "Ceiling visual faces downward")
	_check((stage.get_node("Exit/WorldVisual") as Node2D).rotation_degrees == 180, "Exit faces ceiling walking surface")
	for angle: int in [0, 90, 180, 270]:
		var visual: Node2D = preload("res://scripts/stage_13_entity_visual.gd").new() as Node2D
		visual.set("kind", &"ground")
		visual.set("extent", Vector2(190, 40))
		visual.set("visual_orientation_degrees", angle)
		stage.add_child(visual)
		var extent: Vector2 = visual.get("extent") as Vector2
		var oriented: Vector2 = extent if angle % 180 == 0 else Vector2(extent.y, extent.x)
		_check(oriented == Vector2(190, 40), "Ground rotation fits original collision at %d" % angle)
	root.remove_child(stage)
	stage.free()


func _validate_integrated_stage_13() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	var stage_scenes: Array[PackedScene] = editor.get("stage_scenes") as Array[PackedScene]
	var test_script: GDScript = GDScript.new()
	test_script.source_code = (editor.get_script() as GDScript).source_code.replace("res://scripts/stage_progress.gd", "res://tests/ui_progress_fixture.gd")
	_check(test_script.reload() == OK, "Isolated Save dependency")
	editor.set_script(test_script)
	editor.set("stage_scenes", stage_scenes)
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	current_scene = main
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	await process_frame
	await process_frame
	# Exercise actual card→entry callback separately from the selection signal tests.
	for source: String in ["0.3x", "sin(x)"]:
		(editor.get("add_button") as Button).pressed.emit()
		var input: LineEdit = editor.get("formula_input") as LineEdit
		input.text = source
		editor.call("_on_formula_text_changed", source)
		(editor.get("domain_toggle") as CheckBox).button_pressed = true
		(editor.get("domain_min_input") as LineEdit).text = "-6"
		(editor.get("domain_max_input") as LineEdit).text = "22"
		input.text_submitted.emit(source)
	Input.parse_input_event(_key(KEY_P))
	await process_frame
	_release_key(KEY_P)
	_check(bool(editor.get("game_started")), "Actual P event starts PLAY")
	for frame: int in range(12): await physics_frame
	_check(player.is_on_floor(), "Player lands on Ground")
	var start_x: float = player.position.x
	Input.parse_input_event(_key(KEY_RIGHT))
	for frame: int in range(6): await physics_frame
	_release_key(KEY_RIGHT)
	_check(player.position.x > start_x + 15, "Actual Right Arrow moves Player")
	Input.parse_input_event(_key(KEY_UP))
	await physics_frame
	await physics_frame
	_release_key(KEY_UP)
	_check(player.velocity.y < -350, "Up Arrow jumps")
	player.call("reset_to_start_position")
	for frame: int in range(12): await physics_frame
	Input.parse_input_event(_key(KEY_SPACE))
	await physics_frame
	await physics_frame
	_release_key(KEY_SPACE)
	_check(player.velocity.y < -350, "Space jumps")
	player.set_physics_process(false)
	var stage: Node = editor.get("current_stage") as Node
	(stage.get_node("Coins/CoinNegativeXY") as Node).call("_on_body_entered", player)
	_check(int(player.get("coin_count")) == 1, "Negative X/Y Coin pickup")
	for path: String in ["DifferentiateItem", "IntegrationItem", "GravityItem"]:
		stage.get_node(path).call("_on_body_entered", player)
	_check((editor.get("inventory_order") as Array).size() == 3, "Pickup order inventory")
	(editor.get("inventory_box").get_child(0) as Button).pressed.emit()
	editor.call("_focus_calculus_graph", 1)
	editor.call("_input", _key(KEY_ENTER))
	await process_frame
	var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	_check(graphs[1].formula.contains("cos"), "Keyboard Differentiation Apply")
	editor.call("_unhandled_input", _key(KEY_1)) # Item keys 1 2 3 4 (2026-10-18).
	(item_target(editor, 1) as Button).mouse_entered.emit()
	_check(int(editor.get("calculus_graph_index")) == 1, "Mouse Hover uses same preview selection")
	editor.call("_apply_calculus_workspace")
	(editor.get("integration_constant_input") as LineEdit).text = "-3"
	editor.call("_update_integration_preview", "-3")
	editor.call("_input", _key(KEY_ENTER))
	_check(graphs[1].formula.contains("sin") and graphs[1].formula.contains("-3"), "Integration and C Apply")
	editor.call("_unhandled_input", _key(KEY_1)) # Item keys 1 2 3 4 (2026-10-18).
	_check(paused, "Reindexed Gravity shortcut opens Overlay")
	player.call("reset_to_start_position")
	player.set_physics_process(true)
	Input.parse_input_event(_key(KEY_UP))
	await process_frame
	await physics_frame
	await physics_frame
	_release_key(KEY_UP)
	_check(player.velocity.y < 100, "Gravity selection key does not trigger an extra Jump")
	player.set_physics_process(false)
	_check(not paused and (player.call("get_gravity_direction") as Vector2) == Vector2.UP, "Gravity applied")
	stage.get_node("RouteHazard").call("_on_body_entered", player)
	for frame: int in range(5): await physics_frame
	_check(bool(editor.get("game_started")) and int(player.get("coin_count")) == 0 and player.position == stage.data.get_spawn_position(), "Death restores PLAY / Spawn / Coins")
	_check(graphs[1].formula == "sin(x)" and (editor.get("inventory_order") as Array).is_empty(), "Death restores attempt formulas and Items")
	player.set_physics_process(true)
	Input.parse_input_event(_key(KEY_R))
	await physics_frame
	await physics_frame
	_release_key(KEY_R)
	player.set_physics_process(false)
	_check(not bool(editor.get("game_started")) and (editor.get("bottom_panel") as Control).visible, "R flow returns to EDIT")
	editor.call("_unhandled_input", _key(KEY_P))
	# Escape bounds at any edge; center-only overlap survives in FIX-1.
	player.position = Vector2((player.get("play_bounds") as Rect2).position.x - float(player.get("death_margin_pixels")) - 25, 300)
	player.call("_physics_process", 1.0 / 60.0)
	for frame: int in range(5): await physics_frame
	_check(player.position == stage.data.get_spawn_position() and bool(editor.get("game_started")), "Left Bounds Death respawns")
	stage.get_node("Exit").call("_on_body_entered", player)
	await process_frame
	_check(bool(editor.get("stage_cleared")) and (editor.get("clear_overlay") as Control).visible, "Exit enters Result")
	var saved: Dictionary = preload("res://scripts/stage_progress.gd").load_progress("res://.godot/ui-progress-fixture.cfg")
	_check((saved["cleared_stages"] as PackedInt32Array).has(12), "Result Save / Load through isolated fixture")
	_check((editor.get("clear_overlay") as Control).theme.resource_path == "res://themes/prototype_ui_theme.tres", "Result uses shared design")
	root.remove_child(main)
	current_scene = null
	main.free()


func item_target(editor: Node, index: int) -> Node:
	return editor.get("item_targets").get_child(index)


func _release_key(code: Key) -> void:
	var event: InputEventKey = _key(code)
	event.pressed = false
	Input.parse_input_event(event)


func _validate_legacy_items_and_scope() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	var stage_scenes: Array[PackedScene] = editor.get("stage_scenes") as Array[PackedScene]
	var test_script: GDScript = GDScript.new()
	test_script.source_code = (editor.get_script() as GDScript).source_code.replace("res://scripts/stage_progress.gd", "res://tests/ui_progress_fixture.gd")
	_check(test_script.reload() == OK, "Legacy Save fixture")
	editor.set_script(test_script)
	editor.set("stage_scenes", stage_scenes)
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	player.set_physics_process(false)
	for index: int in range(12):
		editor.call("load_stage", 12)
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = "x"
		editor.call("_on_formula_text_changed", "x")
		editor.call("_on_save_pressed")
		editor.call("_on_start_pressed")
		editor.call("collect_math_item", &"differentiate")
		editor.call("_open_item_targets", &"differentiate")
		editor.call("_cancel_calculus_workspace")
		editor.call("collect_math_item", &"gravity")
		editor.call("_open_gravity_selector")
		editor.call("_cancel_gravity_selection")
		editor.call("_finish_return_to_edit")
		editor.call("load_stage", index)
		var stage: EscapeStage = editor.get("current_stage") as EscapeStage
		_check(bool(editor.get("stage_13_ui").get("active")), "Stage %d uses shared UI" % (index + 1))
		_check(player.get_node_or_null("Polygon2D/WorldVisual") != null and not stage.find_children("WorldVisual", "", true, false).is_empty(), "Stage %d uses shared World Visual" % (index + 1))
		_check(player.position == stage.data.get_spawn_position(), "Legacy Spawn unchanged")
		_check(not (editor.get("gravity_map_overlay") as Control).visible, "Legacy Gravity Overlay absent")
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = "x"
		editor.call("_on_formula_text_changed", "x")
		editor.call("_on_save_pressed")
		editor.call("_on_start_pressed")
		var graph: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
		_check(graph.collision_active, "Legacy PLAY graph collision")
		for item_name: String in stage.data.allowed_items:
			var item: StringName = StringName(item_name)
			editor.call("collect_math_item", item)
			if item == &"gravity":
				editor.call("_open_gravity_selector")
				_check((editor.get("gravity_panel").get_child(0) as Control).visible, "Legacy Gravity UI restored")
				editor.call("_apply_gravity_selection", Vector2.UP)
			else:
				editor.call("_open_item_targets", item)
				_check((editor.get("item_panel") as Control).anchor_top == 1.0, "Item UI uses bottom workspace")
				_check((editor.get("calculus_actions") as Control).visible, "Calculus workspace available")
				var original: String = graph.formula
				editor.call("_apply_calculus_workspace")
				if item == &"integrate":
					_check(graph.formula == original, "Legacy integral preview preserves live formula")
					editor.call("_cancel_integration_preview")
					editor.call("_open_item_targets", item)
					editor.call("_apply_calculus_workspace")
					editor.call("_apply_integration_preview")
				await process_frame
			_check(not (editor.get("inventory_order") as Array).has(item), "Legacy Item consumes after effect: %d %s" % [index + 1, item])
		editor.call("respawn_player")
		for frame: int in range(5): await physics_frame
		_check(graph.formula == "x" and bool(editor.get("game_started")), "Legacy Death formula / PLAY restoration")
		editor.call("_finish_return_to_edit")
		editor.call("_on_start_pressed")
		stage.get_node("Exit").call("_on_body_entered", player)
		await process_frame
		_check((editor.get("clear_overlay") as Control).visible, "Legacy Exit / Result: %d" % (index + 1))
		editor.call("_finish_return_to_edit")
	root.remove_child(main)
	main.free()


func _capture(name: String) -> void:
	await process_frame
	await process_frame
	await RenderingServer.frame_post_draw
	_check(root.get_texture().get_image().save_png("res://.godot/current-" + name + ".png") == OK, "Rendered " + name)


func _render_current() -> void:
	var menu: Control = (load("res://scenes/stage_select.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	menu.call("_preview_stage", 12)
	await _capture("stage-select")
	root.remove_child(menu)
	menu.free()
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	(main.get_node("Player") as Node).set_physics_process(false)
	await _capture("edit")
	editor.call("_on_add_pressed")
	(editor.get("formula_input") as LineEdit).text = "sin(x)"
	editor.call("_on_formula_text_changed", "sin(x)")
	await _capture("formula")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	await _capture("play")
	editor.call("collect_math_item", &"integrate")
	editor.call("_open_item_targets", &"integrate")
	await _capture("calculus")
	_check((editor.get("item_panel") as Control).get_global_rect().end.y <= 944.1, "Calculus Workspace stays inside screen")
	editor.call("_apply_calculus_workspace")
	(editor.get("integration_constant_input") as LineEdit).text = "2"
	editor.call("_update_integration_preview", "2")
	await _capture("constant")
	_check((editor.get("integration_panel") as Control).get_global_rect().end.y <= 944.1, "Constant Workspace stays inside screen")
	editor.call("_cancel_integration_preview")
	editor.call("collect_math_item", &"gravity")
	editor.call("_open_gravity_selector")
	await _capture("gravity")
	root.size = Vector2i(1280, 720)
	await _capture("gravity-1280")
	editor.call("_cancel_gravity_selection")
	await _capture("play-1280")
	root.size = Vector2i(1900, 960)
	editor.call("_finish_return_to_edit")
	root.remove_child(main)
	main.free()
