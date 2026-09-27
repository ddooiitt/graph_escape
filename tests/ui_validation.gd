extends SceneTree

const PROGRESS: GDScript = preload("res://scripts/stage_progress.gd")
var failures: Array[String] = []
var render_ui: bool = false


func _init() -> void:
	render_ui = "--render-ui" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _run() -> void:
	await _validate_stage_select()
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
	_check(buttons.size() == 13, "13 Stage buttons")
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
	_check(buttons[4].text.contains("3/5") and buttons[4].text.contains("78 PT"), "Coin and score records")
	_check(buttons[4].theme_type_variation == &"SelectedStage", "Selection accent")
	_check(menu.get_node("StageDetail/Content/State").text == "CLEARED", "Clear status")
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
	_check((editor.get("mini_hud") as Control).size.y <= 200.0, "Empty context fits its content")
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
	domain_toggle.button_pressed = true
	(editor.get("domain_min_input") as LineEdit).text = "-4"
	(editor.get("domain_max_input") as LineEdit).text = "18"
	editor.call("_on_domain_value_changed", "")
	(editor.get("domain_max_input") as LineEdit).text = "-5"
	(editor.get("domain_max_input") as LineEdit).text_changed.emit("-5")
	_check((editor.get("save_button") as Button).disabled and (editor.get("domain_error") as Label).visible, "Invalid domain error remains visible")
	(editor.get("domain_max_input") as LineEdit).text = "18"
	(editor.get("domain_max_input") as LineEdit).text_changed.emit("18")
	editor.call("_on_save_pressed")
	var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	_check(graphs.size() == 1 and graphs[0].domain_enabled, "Apply formula and domain")
	editor.call("_on_edit_pressed", 0)
	input.text = "0.6x"
	editor.call("_on_formula_text_changed", input.text)
	editor.call("_on_cancel_pressed")
	_check(graphs[0].formula == "0.3x" and graphs[0].domain_min == -4.0, "Cancel restores graph")
	editor.call("_on_add_pressed")
	input.text = "1"
	editor.call("_on_save_pressed")
	_check(graphs.size() == 2, "Multiple graphs")
	editor.call("_on_delete_pressed", 1)
	_check(graphs.size() == 1 and graphs[0].graph_name == "Graph A", "Delete reindexes graphs")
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
	_check(context.text.contains("ACTIVE GRAPHS") and context.text.contains("0.3x"), "Active graph status")
	_check((editor.get("coin_hud_label") as Label).text == "COINS  0 / 7", "Minimal top bar")
	_check(bool(editor.get("stage_13_ui").get("active")), "Stage 13 PLAY skin")
	_check((editor.get("mini_hud") as Control).size.y < 440.0, "Compact PLAY status HUD")
	if render_ui:
		await _capture("stage-13-play")
		root.size = Vector2i(1280, 720)
		await process_frame
		await _capture("stage-13-play-1280")
		root.size = Vector2i(1900, 960)
	editor.call("toggle_help")
	_check((editor.get("help_panel") as Control).visible and map.size.y == 864.0, "Help preserves PLAY layout")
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
	number.keycode = KEY_1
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
	_check(clear_details.text.contains("SCORE"), "Result score")
	_check((editor.get("clear_overlay") as Control).theme.resource_path == "res://ui_theme.tres", "Result theme unchanged")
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
	for index: int in range(12):
		var main: Node = packed.instantiate()
		var editor: Node = main.get_node("GraphEditor")
		editor.set("initial_stage_index", index)
		root.add_child(main)
		current_scene = main
		var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
		player.set_physics_process(false)
		var original_ui: Dictionary = _editor_signature(editor)
		_check(not bool(editor.get("stage_13_ui").get("active")), "Legacy Stage %d has no prototype" % (index + 1))
		editor.call("load_stage", 12)
		editor.call("load_stage", index)
		var restored: Dictionary = _editor_signature(editor)
		_check(original_ui == restored, "Legacy Stage %d UI restored exactly" % (index + 1))
		var stage: EscapeStage = editor.get("current_stage") as EscapeStage
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = "0"
		editor.call("_on_save_pressed")
		editor.call("_on_start_pressed")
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
		root.remove_child(main)
		main.free()
		current_scene = null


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
