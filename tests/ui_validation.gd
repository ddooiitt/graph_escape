extends SceneTree

const PROGRESS: GDScript = preload("res://scripts/stage_progress.gd")
var failures: Array[String] = []
var render_ui: bool = false


func _init() -> void:
	render_ui = "--render-ui" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _run() -> void:
	await _validate_stage_select()
	_validate_domain_sampling()
	await _validate_stage_13()
	await _validate_regression()
	if failures.is_empty():
		print("UI VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _validate_stage_select() -> void:
	var packed: PackedScene = load("res://scenes/stage_select.tscn") as PackedScene
	var menu: Control = packed.instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	var fixture: Dictionary = PROGRESS.load_progress("res://.godot/ui-missing-fixture.cfg")
	menu.call("_apply_progress_ui", fixture)
	var buttons: Array[Button] = menu.get("stage_buttons") as Array[Button]
	_check(buttons.size() == 16, "16 Stage buttons")
	_check(not bool(menu.call("_is_stage_locked", 0)) and bool(menu.call("_is_stage_locked", 12)), "Initial lock state")
	menu.call("_preview_stage", 12)
	var play: Button = menu.get_node("StageDetail/Content/PlayButton") as Button
	_check(play.disabled, "Locked Stage PLAY disabled")
	fixture["highest_unlocked_stage"] = 12
	fixture["cleared_stages"] = PackedInt32Array([0, 4])
	var coins: PackedInt32Array = fixture["best_coins_by_stage"] as PackedInt32Array
	var scores: PackedInt32Array = fixture["best_score_by_stage"] as PackedInt32Array
	var totals: PackedInt32Array = fixture["coin_totals_by_stage"] as PackedInt32Array
	coins[4] = 3
	scores[4] = 78
	totals[4] = 5
	fixture["best_coins_by_stage"] = coins
	fixture["best_score_by_stage"] = scores
	fixture["coin_totals_by_stage"] = totals
	menu.call("_apply_progress_ui", fixture)
	menu.call("_preview_stage", 4)
	_check(buttons[4].text.contains("3/5") and buttons[4].text.contains("78점"), "Coin and score records")
	_check(buttons[4].theme_type_variation == &"SelectedStage", "Selection accent")
	_check(menu.get_node("StageDetail/Content/State").text == "클리어", "Clear status")
	_check(not play.disabled, "Unlocked PLAY")
	menu.call("_preview_stage", 12)
	if render_ui:
		await _capture("stage-select")
		root.size = Vector2i(1280, 720)
		await process_frame
		await _capture("stage-select-1280")
		_check_stage_layout(menu)
		root.size = Vector2i(1900, 960)
		await process_frame
	# Exercise real GUI mouse events, including Godot's double-click flag.
	for double_click: bool in [false, true]:
		var pointer: Vector2 = buttons[5].get_global_rect().get_center()
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = pointer
		root.push_input(motion, true)
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.position = pointer
		click.button_index = MOUSE_BUTTON_LEFT
		click.double_click = double_click
		click.pressed = true
		root.push_input(click, true)
		await process_frame
		var release: InputEventMouseButton = click.duplicate() as InputEventMouseButton
		release.pressed = false
		root.push_input(release, true)
		await process_frame
		_check(current_scene == menu and int(menu.get("selected_stage_index")) == 5, "Mouse card click only selects")
		_check((menu.get_node("StageDetail/Content/Number") as Label).text == "스테이지 6", "Mouse selection refreshes detail")
	# Cards select; only PLAY enters. Cover the new required Stage entry samples.
	for index: int in [0, 5, 11, 12]:
		menu.call("_apply_progress_ui", fixture)
		menu.call("_preview_stage", index)
		buttons[index].pressed.emit()
		_check(current_scene == menu and int(menu.get("selected_stage_index")) == index, "Card selects without entry")
		play.pressed.emit()
		await process_frame
		_check(current_scene.get_node("GraphEditor").get("current_stage_index") == index, "Stage entry %d" % (index + 1))
		var main: Node = current_scene
		current_scene = null
		root.remove_child(main)
		main.free()
		menu = packed.instantiate() as Control
		root.add_child(menu)
		current_scene = menu
		await process_frame
		buttons = menu.get("stage_buttons") as Array[Button]
		play = menu.get_node("StageDetail/Content/PlayButton") as Button
	menu.get_node("CenterContainer/Menu/BackContainer/BackButton").pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene.scene_file_path == "res://scenes/home.tscn", "BACK to Home")
	var home: Node = current_scene
	current_scene = null
	root.remove_child(home)
	home.free()


func _check_stage_layout(menu: Control) -> void:
	var grid: Control = menu.get_node("CenterContainer/Menu/StageGrid") as Control
	var detail: Control = menu.get_node("StageDetail") as Control
	var back: Control = menu.get_node("CenterContainer/Menu/BackContainer/BackButton") as Control
	_check(not grid.get_global_rect().intersects(detail.get_global_rect()), "Stage list/detail separation")
	for control: Control in [grid, detail, back]:
		_check(menu.get_global_rect().encloses(control.get_global_rect()), "Stage Select content fits")


func _capture(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	var result: Error = root.get_texture().get_image().save_png("res://.godot/" + filename + ".png")
	_check(result == OK, "Render " + filename)


func _check(condition: bool, description: String) -> void:
	if not condition:
		failures.append(description)


func _validate_domain_sampling() -> void:
	var scene: PackedScene = load("res://scenes/graph_platform.tscn") as PackedScene
	var graph: GraphPlatform = scene.instantiate() as GraphPlatform
	graph.x_min = -6.0
	graph.x_max = 20.0
	root.add_child(graph)
	for formula: String in ["x", "x^2", "sin(x)"]:
		_check(graph.try_set_formula(formula) and graph.set_domain(false, -6.0, 20.0), "Domain OFF formula " + formula)
		_check(_graph_has_range(graph, -6.0, 20.0, formula != "x^2"), "Domain OFF Line/Collision range " + formula)
	for sample: Dictionary in [
		{"formula": "x", "min": -5.0, "max": 5.0},
		{"formula": "sin(x)", "min": 0.0, "max": 10.0},
		{"formula": "x^2", "min": -6.0, "max": -2.0},
	]:
		var source: String = sample["formula"] as String
		var minimum: float = float(sample["min"])
		var maximum: float = float(sample["max"])
		_check(graph.try_set_formula(source) and graph.set_domain(true, minimum, maximum), "Domain ON formula " + source)
		_check(_graph_has_range(graph, minimum, maximum), "Domain ON Line/Collision range " + source)
	_check(not graph.set_domain(true, 2.0, 2.0) and not graph.set_domain(true, 3.0, 2.0), "Invalid Domain order rejected")
	_check(graph.domain_min == -6.0 and graph.domain_max == -2.0, "Invalid Domain preserves previous values")
	var other: GraphPlatform = scene.instantiate() as GraphPlatform
	other.x_min = -6.0
	other.x_max = 20.0
	root.add_child(other)
	_check(not other.domain_enabled and other.set_domain(true, 0.0, 10.0) and graph.domain_max == -2.0, "Each Graph owns its Domain")
	root.remove_child(other)
	other.free()
	root.remove_child(graph)
	graph.free()


func _graph_has_range(graph: GraphPlatform, minimum: float, maximum: float, reaches_maximum: bool = true) -> bool:
	if graph.graph_line.get_point_count() < 2 or graph.collision_body.get_child_count() < 1:
		return false
	var first: CollisionShape2D = graph.collision_body.get_child(0) as CollisionShape2D
	var last: CollisionShape2D = graph.collision_body.get_child(graph.collision_body.get_child_count() - 1) as CollisionShape2D
	var collision_end: float = (last.shape as SegmentShape2D).b.x / graph.pixels_per_unit
	return is_equal_approx(graph.get_effective_x_min(), minimum) and is_equal_approx(graph.get_effective_x_max(), maximum) \
		and is_equal_approx(graph.graph_line.get_point_position(0).x / graph.pixels_per_unit, minimum) \
		and is_equal_approx((first.shape as SegmentShape2D).a.x / graph.pixels_per_unit, minimum) \
		and collision_end <= maximum + 0.001 \
		and (not reaches_maximum or is_equal_approx(collision_end, maximum))


func _validate_stage_13() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	var main: Node = packed.instantiate()
	var editor: Node = main.get_node("GraphEditor")
	# Redirect only the save dependency in a test copy; run the real Exit/Clear code.
	var stage_scenes: Array[PackedScene] = editor.get("stage_scenes") as Array[PackedScene]
	var test_script: GDScript = GDScript.new()
	test_script.source_code = (editor.get_script() as GDScript).source_code.replace(
		'res://scripts/stage_progress.gd',
		'res://tests/ui_progress_fixture.gd'
	)
	_check(test_script.reload() == OK, "Isolated save test script")
	editor.set_script(test_script)
	editor.set("stage_scenes", stage_scenes)
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	current_scene = main
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	player.set_physics_process(false)
	await process_frame
	await process_frame
	_check(not (editor.get("editor_panel") as Control).visible, "Formula editor is collapsed initially")
	_check((editor.get("bottom_panel") as Control).size.y <= 132.0, "Compact graph bar initially")
	_check((inventory_bar(editor)).size.y <= 64.0, "Compact top HUD")
	var hint_height: float = (editor.get("hint_box") as Control).get_combined_minimum_size().y + 12.0 # B9d star goals + bulb.
	_check((editor.get("mini_hud") as Control).size.y <= 200.0 + hint_height, "Empty context fits its content")
	if render_ui:
		await _capture("stage-13-empty")
	(editor.get("start_button") as Button).pressed.emit()
	_check(not bool(editor.get("game_started")) and (editor.get("status_label") as Label).visible, "Empty PLAY retains warning feedback")
	editor.call("_on_add_pressed")
	var input: LineEdit = editor.get("formula_input") as LineEdit
	input.text = "0.3x"
	editor.call("_on_formula_text_changed", input.text)
	input.text = "x+"
	input.text_changed.emit(input.text)
	_check((editor.get("save_button") as Button).disabled and (editor.get("formula_error") as Label).visible, "Invalid formula error remains visible")
	input.text = "0.3x"
	input.text_changed.emit(input.text)
	var preview: GraphPlatform = editor.get("editing_graph") as GraphPlatform
	_check(not preview.collision_active, "Formula preview keeps EDIT collision disabled")
	var domain_toggle: CheckBox = editor.get("domain_toggle") as CheckBox
	_check(not domain_toggle.button_pressed and not (editor.get("domain_min_input") as LineEdit).visible, "New graph Domain defaults OFF")
	domain_toggle.button_pressed = true
	_check((editor.get("domain_min_input") as LineEdit).visible and (editor.get("domain_max_input") as LineEdit).visible, "Domain ON shows bounds")
	(editor.get("domain_min_input") as LineEdit).text = "-4"
	(editor.get("domain_max_input") as LineEdit).text = "18"
	editor.call("_on_domain_value_changed", "")
	(editor.get("domain_max_input") as LineEdit).text = "-5"
	(editor.get("domain_max_input") as LineEdit).text_changed.emit("-5")
	_check((editor.get("save_button") as Button).disabled and (editor.get("domain_error") as Label).visible, "Invalid domain error remains visible")
	(editor.get("domain_max_input") as LineEdit).text = "-4"
	editor.call("_on_domain_value_changed", "-4")
	_check((editor.get("save_button") as Button).disabled, "Equal Domain bounds block Apply")
	(editor.get("domain_max_input") as LineEdit).text = "oops"
	editor.call("_on_domain_value_changed", "oops")
	_check((editor.get("save_button") as Button).disabled, "Non-numeric Domain blocks Apply")
	(editor.get("domain_max_input") as LineEdit).text = "18"
	(editor.get("domain_max_input") as LineEdit).text_changed.emit("18")
	editor.call("_on_save_pressed")
	var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	_check(graphs.size() == 1 and graphs[0].domain_enabled, "Apply formula and domain")
	_check(is_equal_approx(graphs[0].graph_line.get_point_position(0).x / graphs[0].pixels_per_unit, -4.0), "Domain limits Line start")
	var final_segment: CollisionShape2D = graphs[0].collision_body.get_child(graphs[0].collision_body.get_child_count() - 1) as CollisionShape2D
	_check(is_equal_approx((final_segment.shape as SegmentShape2D).b.x / graphs[0].pixels_per_unit, 18.0), "Domain limits Collision end")
	var original_collision_ids: Array[int] = []
	for segment: Node in graphs[0].collision_body.get_children():
		original_collision_ids.append(segment.get_instance_id())
	editor.call("_on_edit_pressed", 0)
	input.text = "0.6x"
	editor.call("_on_formula_text_changed", input.text)
	(editor.get("domain_min_input") as LineEdit).text = "-2"
	editor.call("_on_domain_value_changed", "-2")
	_check(graphs[0].formula == "0.3x" and graphs[0].domain_min == -4.0, "Edit Preview preserves committed Formula and Domain")
	var preview_collision_ids: Array[int] = []
	for segment: Node in graphs[0].collision_body.get_children():
		preview_collision_ids.append(segment.get_instance_id())
	_check(original_collision_ids == preview_collision_ids, "Edit Preview preserves committed Collision")
	(editor.get("domain_max_input") as LineEdit).text = "-3"
	editor.call("_on_domain_value_changed", "-3")
	_check((editor.get("save_button") as Button).disabled, "Invalid Domain blocks Apply")
	editor.call("_on_save_pressed")
	_check(graphs[0].domain_min == -4.0, "Invalid Domain does not change committed Graph")
	editor.call("_on_cancel_pressed")
	_check(graphs[0].formula == "0.3x" and graphs[0].domain_min == -4.0, "Cancel restores graph")
	editor.call("_on_add_pressed")
	input.text = "1"
	editor.call("_on_save_pressed")
	_check(graphs.size() == 2, "Multiple graphs")
	editor.call("_on_delete_pressed", 1)
	_check(graphs.size() == 1 and graphs[0].graph_name == "그래프 A", "Delete reindexes graphs")
	graphs[0].set_domain(false, -6.0, 22.0)
	if render_ui:
		await _capture("stage-13-edit")
		editor.call("_on_edit_pressed", 0)
		await _capture("stage-13-formula")
		_check_workspace(editor)
		root.size = Vector2i(1280, 720)
		await process_frame
		await _capture("stage-13-formula-1280")
		_check_workspace(editor)
		root.size = Vector2i(1900, 960)
		editor.call("_on_cancel_pressed")
	var original_position: Vector2 = player.position
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var world_positions: Dictionary = {}
	for node: Node in stage.find_children("*", "Node2D", true, false):
		world_positions[String(stage.get_path_to(node))] = (node as Node2D).position
	editor.call("_on_start_pressed")
	_check(player.position == original_position, "PLAY does not move player")
	for path: String in world_positions:
		_check((stage.get_node(path) as Node2D).position == world_positions[path], "PLAY world coordinate " + path)
	var bottom: Control = editor.get("bottom_panel") as Control
	var map: Control = editor.get("map_host") as Control
	var context: Label = editor.get("context_graph_label") as Label
	await process_frame
	await process_frame
	_check(not bottom.visible and map.size.y == 864.0, "PLAY map expansion")
	_check(context.text.contains("사용 중인 그래프") and context.text.contains("0.3x"), "Active graph status")
	_check((editor.get("coin_hud_label") as Label).text == "코인  0 / 7", "Minimal top bar")
	_check(bool(editor.get("stage_13_ui").get("active")), "Stage 13 PLAY skin")
	_check((editor.get("mini_hud") as Control).size.y < 440.0, "Compact PLAY status HUD")
	if render_ui:
		await _capture("stage-13-play")
		root.size = Vector2i(1280, 720)
		await process_frame
		await _capture("stage-13-play-1280")
		root.size = Vector2i(1900, 960)
	editor.call("toggle_help")
	_check((editor.get("key_guide_label") as Label).text == "H  키 설명" and not (editor.get("help_panel") as Control).visible and map.size.y == 864.0, "H (key guide) preserves PLAY layout")
	if render_ui:
		await _capture("stage-13-help")
	editor.call("toggle_help")
	# Use the existing Area2D signal handlers to exercise contact-driven state.
	var coin: Node = stage.get_node("Coins/CoinNegativeXY")
	coin.call("_on_body_entered", player)
	_check(int(player.get("coin_count")) == 1, "Coin pickup")
	for item: Node in stage.find_children("*", "Area2D", true, false):
		if item.get_script() == preload("res://scripts/math_item.gd"):
			item.call("_on_body_entered", player)
	var order: Array[StringName] = editor.get("inventory_order") as Array[StringName]
	_check(order.size() == 3, "Stage 13 three-item pickup")
	if render_ui:
		await _capture("stage-13-inventory")
		_check((inventory_bar(editor)).get_global_rect().end.y <= 72.0, "Inventory fits compact top bar")
	var inventory: Control = editor.get("inventory_box") as Control
	(inventory.get_child(0) as Button).pressed.emit()
	_check((editor.get("item_panel") as Control).visible, "Inventory mouse action")
	editor.call("use_math_item", &"differentiate", 0)
	await process_frame
	_check(order.size() == 2 and not order.has(&"differentiate"), "Differentiate consume/reindex")
	editor.call("use_math_item", &"integrate", 0)
	_check((editor.get("integration_panel") as Control).visible and paused, "Integration constant selection")
	if render_ui:
		await _capture("stage-13-integration")
	editor.call("_apply_integration_preview")
	await process_frame
	_check(not paused and order.size() == 1, "Integration apply/consume")
	var number: InputEventKey = InputEventKey.new()
	number.keycode = KEY_A
	number.pressed = true
	editor.call("_unhandled_input", number)
	_check((editor.get("gravity_panel") as Control).visible and paused, "Reindexed item shortcut")
	if render_ui:
		await _capture("stage-13-gravity")
	editor.call("_apply_gravity_selection", Vector2.UP)
	_check(not paused and order.is_empty(), "Gravity consume")
	_check((player.call("get_gravity_direction") as Vector2) == Vector2.UP, "Gravity direction")
	editor.call("respawn_player")
	for _frame: int in range(4):
		await physics_frame
	_check(bool(editor.get("game_started")) and not bottom.visible, "Death keeps PLAY")
	_check(int(player.get("coin_count")) == 0 and graphs[0].formula == "0.3x", "Death resets coins/formula")
	editor.call("_finish_return_to_edit")
	_check(bottom.visible and map.size.y == 740.0, "R restores compact EDIT layout")
	editor.call("_on_start_pressed")
	for node: Node in stage.find_children("*", "Area2D", true, false):
		if node.get_script() == preload("res://scripts/exit.gd"):
			node.call("_on_body_entered", player)
	await process_frame
	_check(bool(editor.get("stage_cleared")) and (editor.get("clear_overlay") as Control).visible, "Exit to Result")
	var clear_details: Label = editor.get("clear_details") as Label
	_check(clear_details.text.contains("점수"), "Result score")
	_check((editor.get("clear_overlay") as Control).theme.resource_path == "res://themes/prototype_ui_theme.tres", "Result uses Gameplay palette")
	var saved: Dictionary = PROGRESS.load_progress("res://.godot/ui-progress-fixture.cfg")
	_check((saved["cleared_stages"] as PackedInt32Array).has(12), "Clear progress saved in fixture")
	if render_ui:
		await _capture("stage-13-result")
	root.remove_child(main)
	main.free()
	current_scene = null


func inventory_bar(editor: Node) -> Control:
	return editor.get("inventory_box").get_parent().get_parent().get_parent() as Control


func _check_workspace(editor: Node) -> void:
	var panel: Control = editor.get("editor_panel") as Control
	var save: Control = editor.get("save_button") as Control
	_check(root.get_visible_rect().encloses(panel.get_global_rect()), "Formula workspace fits viewport")
	_check(panel.get_global_rect().encloses(save.get_global_rect()), "APPLY button fits workspace")


func _validate_regression() -> void:
	var packed: PackedScene = load("res://scenes/main.tscn") as PackedScene
	root.size = Vector2i(1280, 720)
	for index: int in range(12):
		var main: Node = packed.instantiate()
		var editor: Node = main.get_node("GraphEditor")
		editor.set("initial_stage_index", index)
		root.add_child(main)
		current_scene = main
		var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
		player.set_physics_process(false)
		await process_frame
		await process_frame
		_check(bool(editor.get("stage_13_ui").get("active")), "Stage %d shares Gameplay skin" % (index + 1))
		_check((editor.get("bottom_panel") as Control).size.y <= 132.0, "Stage %d compact EDIT Graph bar" % (index + 1))
		_check(inventory_bar(editor).size.y <= 72.0, "Stage %d compact Top HUD" % (index + 1))
		_check(root.get_visible_rect().encloses((editor.get("bottom_panel") as Control).get_global_rect()) and root.get_visible_rect().encloses(inventory_bar(editor).get_global_rect()), "Stage %d EDIT HUD fits 1280x720" % (index + 1))
		var stage: EscapeStage = editor.get("current_stage") as EscapeStage
		var data: StageData = stage.data
		if render_ui and index in [0, 4, 6, 11]:
			await _capture("stage-%d-edit" % (index + 1))
		_check(data.validate_formula("sin(x)").is_empty() and data.validate_formula("x^2").is_empty() and not data.validate_formula("sin(").is_empty(), "Stage %d allows supported formulas only" % (index + 1))
		_check(main.get_node("Player/Polygon2D/WorldVisual") != null and stage.get_node("Coins").get_child(0).has_node("WorldVisual") and stage.get_node("Exit").has_node("WorldVisual"), "Stage %d uses Kenney World visuals" % (index + 1))
		_check(stage.get_node("Ground").has_node("WorldVisual") and stage.get_node("GoalGround").has_node("WorldVisual"), "Stage %d Ground Visual without Scene replacement" % (index + 1))
		if index == 6:
			var upper_coin: Area2D = stage.get_node("Coins/Coin1") as Area2D
			var lower_coin: Area2D = stage.get_node("Coins/Coin2") as Area2D
			var player_shape: RectangleShape2D = (player.get_node("CollisionShape2D") as CollisionShape2D).shape as RectangleShape2D
			var coin_shape: CircleShape2D = (upper_coin.get_node("CollisionShape2D") as CollisionShape2D).shape as CircleShape2D
			var jump_height: float = 450.0 * 450.0 / (2.0 * float(player.get("gravity_strength")))
			_check(lower_coin.position.y - upper_coin.position.y > jump_height + player_shape.size.y + 2.0 * coin_shape.radius, "Stage 7 alternating Coins exceed one flat Graph's jump reach")
		if index == 4:
			_check(stage.get_node("Hazard").has_node("WorldVisual") and stage.get_node("MovingHazardH").has_node("WorldVisual"), "Stage 5 static/moving Hazard Visual")
		_check((editor.get("context_delete_button") as Button).text == "삭제", "Stage %d Delete label" % (index + 1))
		_check((editor.get("inventory_box") as Control).get_child_count() == mini(3, data.allowed_items.size()), "Stage %d only shows available Item slots" % (index + 1))
		var map_rect: Rect2 = (editor.get("map_host") as Control).get_global_rect()
		# B9g: H toggles the key guide; formula help is the FormulaHelp box (checked on Add).
		var guide: Control = editor.get("key_guide") as Control
		var formula_box: Control = editor.get("formula_help") as Control
		editor.call("toggle_help")
		await process_frame
		_check((editor.get("map_host") as Control).get_global_rect() == map_rect, "Stage %d EDIT H keeps Map" % (index + 1))
		editor.call("toggle_help")
		await process_frame
		_check(root.get_visible_rect().encloses(guide.get_global_rect()), "Stage %d key guide fits 1280x720" % (index + 1))
		var original_ui: Dictionary = _editor_signature(editor)
		editor.call("load_stage", 12)
		editor.call("load_stage", index)
		await process_frame
		await process_frame
		var restored: Dictionary = _editor_signature(editor)
		_check(original_ui == restored, "Stage %d shared UI survives Stage switch" % (index + 1))
		stage = editor.get("current_stage") as EscapeStage
		editor.call("_on_add_pressed")
		await process_frame
		_check(formula_box.visible and root.get_visible_rect().encloses(formula_box.get_global_rect()), "Stage %d Add shows the Formula Help box" % (index + 1))
		_check(not formula_box.get_global_rect().intersects((editor.get("editor_panel") as Control).get_global_rect()) and not formula_box.get_global_rect().intersects((editor.get("mini_hud") as Control).get_global_rect()), "Stage %d Formula Help overlaps neither editor nor Context" % (index + 1))
		_check((editor.get("domain_row") as Control).visible and not (editor.get("domain_toggle") as CheckBox).button_pressed, "Stage %d Domain defaults OFF" % (index + 1))
		_check(not (editor.get("domain_min_input") as LineEdit).visible and not (editor.get("domain_max_input") as LineEdit).visible, "Stage %d Domain inputs hidden when OFF" % (index + 1))
		_check(root.get_visible_rect().encloses((editor.get("editor_panel") as Control).get_global_rect()), "Stage %d Formula Editor fits 1280x720" % (index + 1))
		_check(not (editor.get("editor_panel") as Control).get_global_rect().intersects((editor.get("mini_hud") as Control).get_global_rect()), "Stage %d Formula Editor and Context do not overlap" % (index + 1))
		if render_ui and index in [0, 4, 6, 11]:
			await _capture("stage-%d-formula" % (index + 1))
		var regression_formula: String = "x" if index in [4, 9, 11] else "0"
		if index == 6:
			regression_formula = "0.1+1.1*cos(x-1.6)"
		(editor.get("formula_input") as LineEdit).text = regression_formula
		editor.call("_on_save_pressed")
		_check(not formula_box.visible, "Stage %d Apply hides Formula Help" % (index + 1))
		if index == 0:
			editor.call("_on_edit_pressed", 0)
			(editor.get("domain_toggle") as CheckBox).button_pressed = true
			(editor.get("domain_min_input") as LineEdit).text = "1"
			(editor.get("domain_max_input") as LineEdit).text = "4"
			editor.call("_on_domain_value_changed", "4")
			editor.call("_on_save_pressed")
			var first_graph: GraphPlatform = (editor.get("graphs") as Array[GraphPlatform])[0]
			_check(first_graph.domain_enabled and first_graph.domain_min == 1.0 and first_graph.domain_max == 4.0 and _graph_has_range(first_graph, 1.0, 4.0), "Stage 1 Edit saves per-Graph Domain")
			editor.call("_on_edit_pressed", 0)
			_check((editor.get("domain_toggle") as CheckBox).button_pressed and (editor.get("domain_min_input") as LineEdit).text == "1", "Stage 1 Edit restores Domain inputs")
			editor.call("_on_cancel_pressed")
		if index == 2:
			editor.call("_on_add_pressed")
			(editor.get("formula_input") as LineEdit).text = "x"
			editor.call("_on_save_pressed")
			_check((editor.get("graphs") as Array).size() == 2, "Stage 3 Multi Graph remains available")
		var spawn: Vector2 = player.position
		editor.call("_on_start_pressed")
		_check(player.position == spawn, "Stage %d PLAY preserves Player spawn" % (index + 1))
		await process_frame
		_check(not (editor.get("bottom_panel") as Control).visible, "Stage %d PLAY hides Workspace" % (index + 1))
		if render_ui and index in [0, 4, 6, 11]:
			await _capture("stage-%d-play" % (index + 1))
		_check((editor.get("context_graph_label") as Label).text.contains("사용 중인 그래프"), "Stage %d PLAY status" % (index + 1))
		_check((editor.get("coin_hud_label") as Label).text.begins_with("코인"), "Stage %d Coin HUD" % (index + 1))
		_check(inventory_bar(editor).size.y <= 72.0, "Stage %d PLAY Top HUD" % (index + 1))
		# On-screen map rect: PLAY shifts only the World canvas; the map backdrop stays fixed.
		var play_map: Control = editor.get("map_host") as Control
		_check(Rect2(play_map.get_global_transform_with_canvas().origin, play_map.size).end.y > map_rect.end.y, "Stage %d PLAY Map expands" % (index + 1))
		var play_keys: String = (editor.get("key_guide_label") as Label).text
		_check(play_keys.contains("A S D F  아이템") == not data.allowed_items.is_empty(), "Stage %d Item keys only with Items" % (index + 1))
		_check(play_keys.contains("중력 아이템") == data.allowed_items.has("gravity"), "Stage %d Gravity keys only with Gravity" % (index + 1))
		_check(root.get_visible_rect().encloses(guide.get_global_rect()) and root.get_visible_rect().encloses((editor.get("mini_hud") as Control).get_global_rect()), "Stage %d PLAY key guide and status fit 1280x720" % (index + 1))
		if index in [4, 9, 11]:
			var item_id: StringName = &"differentiate" if index == 4 else &"integrate"
			_check(bool(editor.call("collect_math_item", item_id)), "Stage %d allowed Item inventory" % (index + 1))
			_check((editor.get("inventory_box") as Control).get_child_count() == mini(3, data.allowed_items.size()), "Stage %d collected Item slot" % (index + 1))
			var item_slot: Button = (editor.get("inventory_box") as Control).get_child(0) as Button
			_check(item_slot.icon != null and item_slot.icon.resource_path == preload("res://scripts/stage_13_entity_visual.gd").item_icon(item_id).resource_path, "Stage %d Item icon matches World" % (index + 1))
			for child: Node in stage.get_children():
				if child.get_script() == preload("res://scripts/math_item.gd") and child.get("item_id") == item_id:
					var sprite: Sprite2D = child.get_node("WorldVisual").find_children("*", "Sprite2D", true, false)[0] as Sprite2D
					_check(sprite.texture == item_slot.icon, "Stage %d World/Inventory Item texture matches" % (index + 1))
					break
			var original_formula: String = (editor.get("graphs") as Array[GraphPlatform])[0].formula
			var item_count: int = int((editor.get("inventory") as Dictionary).get(item_id, 0))
			editor.call("_open_item_targets", item_id)
			var item_workspace: Control = editor.get("item_panel") as Control
			if render_ui and index in [4, 11]:
				await _capture("stage-%d-item" % (index + 1))
			_check(item_workspace.visible and paused and root.get_visible_rect().encloses(item_workspace.get_global_rect()), "Stage %d Bottom Item Workspace" % (index + 1))
			_check(not item_workspace.get_global_rect().intersects((editor.get("mini_hud") as Control).get_global_rect()), "Stage %d Item Workspace leaves Context visible" % (index + 1))
			_check(editor.get("transform_preview") != null and (editor.get("graphs") as Array[GraphPlatform])[0].collision_active, "Stage %d Item Transform line without Collision change" % (index + 1))
			_check((editor.get("graphs") as Array[GraphPlatform])[0].formula == original_formula and int((editor.get("inventory") as Dictionary).get(item_id, 0)) == item_count, "Stage %d Preview does not commit or consume" % (index + 1))
			editor.call("_cancel_calculus_workspace")
			_check(not paused and editor.get("transform_preview") == null, "Stage %d Item Cancel restores PLAY" % (index + 1))
		elif index == 0:
			_check(not bool(editor.call("collect_math_item", &"differentiate")), "Stage 1 unavailable Item stays blocked")
		var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
		_check(graphs[0].collision_active, "Legacy graph collision %d" % (index + 1))
		for node: Node in stage.find_children("*", "Area2D", true, false):
			if node.get_script() == preload("res://scripts/coin.gd"):
				node.call("_on_body_entered", player)
				break
		_check(int(player.get("coin_count")) > 0, "Legacy coin %d" % (index + 1))
		editor.call("respawn_player")
		for _frame: int in range(4):
			await physics_frame
		_check(int(player.get("coin_count")) == 0 and bool(editor.get("game_started")), "Legacy Death %d" % (index + 1))
		editor.call("_finish_return_to_edit")
		_check(not bool(editor.get("game_started")), "Legacy R %d" % (index + 1))
		editor.call("_on_start_pressed")
		editor.set("stage_cleared", true)
		editor.set("last_score", stage.data.calculate_score(0, int(editor.get("total_coins")), 1))
		editor.call("_finish_clear")
		_check((editor.get("clear_overlay") as Control).visible, "Legacy Result %d" % (index + 1))
		if index in [0, 4, 11]:
			var clear_panel: Control = (editor.get("clear_overlay") as Control).get_child(0).get_child(0) as Control
			_check(root.get_visible_rect().encloses(clear_panel.get_global_rect()), "Stage %d Clear panel fits 1280x720" % (index + 1))
		root.remove_child(main)
		main.free()
		current_scene = null
	root.size = Vector2i(1900, 960)


func _editor_signature(editor: Node) -> Dictionary:
	var result: Dictionary = {}
	for name: String in ["mini_hud", "bottom_panel", "editor_panel", "help_panel", "gravity_panel", "item_panel", "integration_panel", "map_host", "clear_overlay"]:
		_control_signature(editor.get(name) as Control, name, result)
	_control_signature(inventory_bar(editor), "top", result)
	return result


func _control_signature(control: Control, path: String, output: Dictionary) -> void:
	var values: Dictionary = {}
	for property: Dictionary in control.get_property_list():
		var key: String = String(property["name"])
		if key.begins_with("theme_override_") or key in [
			"theme", "theme_type_variation", "custom_minimum_size",
			"offset_left", "offset_top", "offset_right", "offset_bottom",
			"color", "modulate",
		]:
			var value: Variant = control.get(key)
			if value is StyleBox:
				var style_values: Dictionary = {}
				for style_property: Dictionary in value.get_property_list():
					var style_key: String = String(style_property["name"])
					if int(style_property["usage"]) & PROPERTY_USAGE_STORAGE and not style_key.begins_with("resource_"):
						style_values[style_key] = value.get(style_key)
				values[key] = style_values
			elif value is Resource:
				values[key] = value.resource_path
			else:
				values[key] = value
	output[path] = values
	var index: int = 0
	for child: Node in control.get_children():
		if child is Control:
			_control_signature(child as Control, path + "/" + str(index), output)
			index += 1
