extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	_run.call_deferred()

func _check(value: bool, message: String) -> void:
	if not value: failures.append(message)

func _key(code: Key) -> InputEventKey:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	return event

func _run() -> void:
	var legacy_only: bool = "--legacy-only" in OS.get_cmdline_user_args()
	if legacy_only:
		await _legacy_movement()
	else:
		await _shortcuts()
		await _help()
		await _derivatives()
		await _integrals()
		await _previews()
		await _death_margin()
		await _integrated()
	if failures.is_empty():
		print("POST PLAY FIX VALIDATION PASSED: " + ("FIX-I movement/jump" if legacy_only else "FIX-A/B/C/D/E/G/H"))
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _shortcuts() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	(main.get_node("Player") as Node).set_physics_process(false)
	await process_frame

	await process_frame
	editor.call("_unhandled_input", _key(KEY_E))
	_check((editor.get("status_label") as Label).visible, "E without selection shows existing status")
	editor.call("_unhandled_input", _key(KEY_G))
	var input: LineEdit = editor.get("formula_input") as LineEdit
	_check(input.has_focus() and (editor.get("editor_panel") as Control).visible, "G opens existing editor with formula focus")
	for code: Key in [KEY_G, KEY_E, KEY_P]:
		editor.call("_unhandled_input", _key(code))
	_check(not bool(editor.get("game_started")) and (editor.get("graphs") as Array).is_empty(), "Typing shortcut letters cannot create/edit/play")
	input.text = ""
	for character: String in "exp(x)+e".split(""):
		var event: InputEventKey = _key(KEY_E if character == "e" else (KEY_P if character == "p" else KEY_NONE))
		event.unicode = character.unicode_at(0)
		Input.parse_input_event(event)
		await process_frame
		event.pressed = false
		Input.parse_input_event(event)
	_check(input.text == "exp(x)+e" and not bool(editor.get("game_started")), "Actual text events prioritize exp(x) and e over shortcuts")
	await _send(KEY_TAB)
	_check(get_root().gui_get_focus_owner() != null and get_root().gui_get_focus_owner() != input and not bool(editor.get("game_started")), "Native Tab focus remains operable")
	input.grab_focus()
	input.text = "exp(x) + e"
	editor.call("_on_formula_text_changed", input.text)
	_check(bool(editor.get("formula_valid")), "exp(x) and e accepted")
	input.text_submitted.emit(input.text)
	_check(not (editor.get("editor_panel") as Control).visible, "Enter uses existing Apply")
	editor.call("_select_graph", 0)
	editor.call("_unhandled_input", _key(KEY_E))
	_check(input.has_focus() and (editor.get("editor_panel") as Control).visible, "E opens selected graph")
	var domain: LineEdit = editor.get("domain_min_input") as LineEdit
	domain.grab_focus()
	editor.call("_unhandled_input", _key(KEY_P))
	_check(not bool(editor.get("game_started")), "Domain text focus blocks PLAY")
	editor.call("_on_cancel_pressed")
	editor.call("_unhandled_input", _key(KEY_P))
	_check(bool(editor.get("game_started")), "P uses existing PLAY")
	editor.call("_unhandled_input", _key(KEY_G))
	_check(not (editor.get("editor_panel") as Control).visible, "G unavailable in PLAY")
	_check((editor.get("add_button") as Button).text.contains("[G]") and (editor.get("context_edit_button") as Button).text.contains("[E]"), "Stage 13 hints")
	root.remove_child(main)
	main.free()
	await process_frame
func _help() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	(main.get_node("Player") as Node).set_physics_process(false)
	await process_frame
	await process_frame
	var map: Control = editor.get("map_host") as Control
	var map_rect: Rect2 = map.get_global_rect()
	var help: Control = editor.get("help_panel") as Control
	var labels: Array[Node] = help.find_children("*", "Label", true, false)
	for repeat: int in range(3):
		editor.call("_unhandled_input", _key(KEY_H))
		await process_frame
		_check(help.visible and (labels[1] as Label).text.contains("CONSTANTS  pi · e"), "EDIT formula help")
		_check(map.get_global_rect() == map_rect, "EDIT H keeps map size")
		editor.call("_unhandled_input", _key(KEY_H))
		_check(not help.visible and (editor.get("context_normal_box") as Control).visible, "H restores Context")
	editor.call("_on_add_pressed")
	(editor.get("formula_input") as LineEdit).text = "0"
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	await process_frame
	map_rect = map.get_global_rect()
	editor.call("_unhandled_input", _key(KEY_H))
	await process_frame
	_check(help.visible and (labels[1] as Label).text.contains("ITEMS  1–9"), "PLAY item help")
	_check(map.get_global_rect() == map_rect, "PLAY H keeps map size")
	editor.call("collect_math_item", &"integrate")
	editor.call("_open_item_targets", &"integrate")
	var previous_help: bool = help.visible
	editor.call("_unhandled_input", _key(KEY_H))
	_check(help.visible == previous_help, "Item workspace reserves H")
	editor.call("_cancel_calculus_workspace")
	editor.call("_finish_return_to_edit")
	await process_frame
	if help.visible: editor.call("toggle_help")
	editor.call("toggle_help")
	_check((labels[0] as Label).text == "FORMULA HELP", "R returns EDIT help")
	root.remove_child(main)
	main.free()
	await process_frame

func _derivatives() -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	for source: String in ["7", "3x^3+2x-5", "x*sin(x)", "sin(2x)", "sin(x^2)", "cos(3x+1)", "exp(-x^2)", "tan(2x)", "log(x+3)", "sqrt(x+4)"]:
		var engine: MathDerivative = MathDerivative.new()
		var output: String = engine.differentiate(source)
		var original: MathFormula = MathFormula.new()
		var result: MathFormula = MathFormula.new()
		_check(not output.is_empty() and original.compile(source) and result.compile(output), "Derivative compiles: " + source)
		if output.is_empty(): continue
		for x: float in [-0.4, 0.0, 0.3]:
			var expected: float = (original.evaluate(x+0.00001)-original.evaluate(x-0.00001))/0.00002
			_check(absf(result.evaluate(x)-expected) < 0.001, "Derivative chain/product numerical match: " + source)
		var graph: GraphPlatform = (load("res://scenes/graph_platform.tscn") as PackedScene).instantiate() as GraphPlatform
		graph.formula = output
		graph.x_min = -0.4
		graph.x_max = 0.4
		holder.add_child(graph)
		_check(graph.collision_body.get_child_count() > 0, "Actual derivative graph renders and builds segments: " + source)
		holder.remove_child(graph)
		graph.free()
	for source: String in ["abs(x)", "x^x", "2^x", "x^sin(x)"]:
		var engine: MathDerivative = MathDerivative.new()
		_check(engine.differentiate(source).is_empty() and not engine.last_error.is_empty(), "Derivative safely unsupported: " + source)
	root.remove_child(holder)
	holder.free()

func _integrals() -> void:
	for source: String in ["7", "x", "0.3x", "2x+3", "3x^3+2x-5", "x^-2", "sin(x)", "cos(x)", "exp(x)", "sin(2x)", "cos(3x+1)", "exp(-2x)", "sin((2+1)*x/2-3)"]:
		var output: String = MathIntegration.new().integrate(source)
		var original: MathFormula = MathFormula.new()
		var result: MathFormula = MathFormula.new()
		_check(not output.is_empty() and original.compile(source) and result.compile(output), "Integral compiles: " + source)
		if output.is_empty(): continue
		for x: float in [0.3, 0.7, 1.2]:
			var derivative: float = (result.evaluate(x+0.0001)-result.evaluate(x-0.0001))/0.0002
			_check(absf(derivative-original.evaluate(x)) < 0.002, "Integral numerical match: " + source)
	for source: String in ["sin(x^2)", "exp(-x^2)", "e^sin(x)", "x^x", "x*sin(x)", "1/x", "sin(0x+3)", "sin(x-x)", "exp(0.000000001x)", "x/0.000000001", "x^-0.999999999"]:
		var engine: MathIntegration = MathIntegration.new()
		_check(engine.integrate(source).is_empty() and not engine.last_error.is_empty(), "Integral safely unsupported: " + source)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	player.set_physics_process(false)
	await process_frame
	for source: String in ["sin(x)", "cos(x)", "sin(2x)", "cos(3x+1)", "exp(-2x)"]:
		editor.set("game_started", false)
		editor.call("load_stage", 12)
		await process_frame
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = source
		editor.call("_on_formula_text_changed", source)
		editor.call("_on_save_pressed")
		editor.call("_on_start_pressed")
		var stage: Node2D = editor.get("current_stage") as Node2D
		var item: Area2D = stage.get_node("IntegrationItem") as Area2D
		player.global_position = item.global_position
		for tick: int in range(4): await physics_frame
		_check(bool(item.get("collected")) and int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 1, "Actual overlap pickup: " + source)
		var graph: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
		var before: Array[int] = []
		for child: Node in graph.collision_body.get_children(): before.append(child.get_instance_id())
		editor.call("_use_inventory_slot", 0)
		_check(editor.get("transform_preview") != null and graph.formula == source, "Item selection preview without mutation: " + source)
		editor.call("_apply_calculus_workspace")
		var constant: LineEdit = editor.get("integration_constant_input") as LineEdit
		constant.text = "2"
		constant.text_changed.emit("2")
		_check(not (editor.get("integration_apply_button") as Button).disabled and graph.formula == source, "C live preview: " + source)
		editor.call("_cancel_integration_preview")
		_check(graph.formula == source and int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 1, "Cancel keeps formula and item: " + source)
		editor.call("_use_inventory_slot", 0)
		editor.call("_apply_calculus_workspace")
		constant.text = "2"
		constant.text_changed.emit("2")
		(editor.get("integration_apply_button") as Button).pressed.emit()
		_check(graph.formula != source and graph.collision_active and int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 0, "Apply transforms and consumes once: " + source)
		var after: Array[int] = []
		for child: Node in graph.collision_body.get_children(): after.append(child.get_instance_id())
		_check(not after.is_empty() and before != after, "Actual collision rebuilt: " + source)
		graph.try_set_formula("sin(x^2)")
		editor.call("collect_math_item", &"integrate")
		editor.call("_open_item_targets", &"integrate")
		_check((editor.get("calculus_apply_button") as Button).disabled and editor.get("transform_preview") == null, "Unsupported disables Apply/preview")
		editor.call("_apply_calculus_workspace")
		_check(graph.formula == "sin(x^2)" and int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 1, "Unsupported never mutates or consumes")
		editor.call("_cancel_calculus_workspace")
	root.remove_child(main)
	main.free()
	await process_frame

func _previews() -> void:
	for number: int in [1, 5, 10, 13]:
		var stage: EscapeStage = (load("res://stages/stage_%d.tscn" % number) as PackedScene).instantiate() as EscapeStage
		var preview: Control = Control.new()
		preview.set_script(load("res://scripts/stage_map_preview.gd"))
		preview.size = Vector2(400, 180)
		root.add_child(preview)
		preview.call("set_stage", stage)
		var shapes: Array = preview.get("shapes") as Array
		var coins: int = 0
		var kinds: Array[String] = []
		for shape: Dictionary in shapes:
			kinds.append(shape["kind"])
			if shape["kind"] == "coin": coins += 1
			if shape["kind"] == "player":
				_check(shape["position"] == stage.data.get_spawn_position(), "Preview exact player spawn: %d" % number)
			else:
				var source: Node2D = stage.find_child(shape["source"], true, false) as Node2D
				_check(source != null, "Preview entity source exists")
				if source != null:
					var collider: CollisionShape2D = source.get_node("CollisionShape2D") as CollisionShape2D
					_check((shape["position"] as Vector2).is_equal_approx(source.global_transform * collider.position), "Preview exact entity start position: " + shape["source"])
		_check(coins == stage.get_node("Coins").get_child_count(), "Preview all coins: %d" % number)
		_check(kinds.has("player") and kinds.has("exit") and kinds.has("terrain"), "Preview required basic entities: %d" % number)
		if number == 13:
			for kind: String in ["hazard", "moving_hazard", "differentiate", "integrate", "gravity"]:
				_check(kinds.has(kind), "Stage 13 Preview: " + kind)
		_check(not stage.is_inside_tree() and preview.get_child_count() == 0, "Preview no gameplay processing or live nodes")
		root.remove_child(preview)
		preview.free()
		stage.free()
	if "--render-post" in OS.get_cmdline_user_args():
		var menu: Control = (load("res://scenes/stage_select.tscn") as PackedScene).instantiate() as Control
		root.add_child(menu)
		await process_frame
		for number: int in [1, 5, 10, 13]:
			menu.call("_preview_stage", number-1)
			await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("res://.godot/post-play-preview-%d.png" % number)
		root.remove_child(menu)
		menu.free()

func _death_margin() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	player.set_physics_process(false)
	await process_frame
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var world: Rect2 = stage.data.get_play_bounds()
	var grid: Rect2 = stage.data.get_grid_bounds()
	var margin: float = 3.0 * stage.data.pixels_per_unit
	_check(float(player.get("death_margin_pixels")) == margin, "Margin uses Stage coordinate scale")
	_check((player.call("_expanded_play_bounds") as Rect2) == world.grow(margin+15), "Death bounds grow 3 units plus collision extents")
	editor.call("_on_add_pressed")
	(editor.get("formula_input") as LineEdit).text = "0"
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	for gravity: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		for side: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			player.call("set_gravity_direction", gravity)
			var edge: Vector2 = world.get_center() + side * world.size * 0.5
			var safe: Vector2 = edge + side * (margin+10.0)
			player.global_position = safe
			var serial: int = int(editor.get("attempt_serial"))
			player.call("_physics_process", 1.0/60.0)
			_check(int(editor.get("attempt_serial")) == serial, "Partial collision beyond margin survives: " + str(side)+str(gravity))
			player.global_position = edge + side * (margin+20.0)
			player.call("_physics_process", 1.0/60.0)
			for frame: int in range(5): await physics_frame
			_check(player.position == stage.data.get_spawn_position() and bool(editor.get("game_started")), "Fully beyond margin respawns in PLAY: " + str(side)+str(gravity))
			_check(not bool(player.get("wedged_support")), "Death clears wedge state")
	_check(stage.data.get_play_bounds() == world and stage.data.get_grid_bounds() == grid, "Margin never expands world/grid")
	root.remove_child(main)
	main.free()
	await process_frame

func _send(code: Key) -> void:
	Input.parse_input_event(_key(code))
	await process_frame
	var release: InputEventKey = _key(code)
	release.pressed = false
	Input.parse_input_event(release)
	await process_frame

func _capture(name_value: String) -> void:
	if "--render-post" not in OS.get_cmdline_user_args(): return
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/post-play-%s.png" % name_value)

func _integrated() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	var scenes: Array[PackedScene] = editor.get("stage_scenes") as Array[PackedScene]
	var fixture: GDScript = GDScript.new()
	fixture.source_code = (editor.get_script() as GDScript).source_code.replace("res://scripts/stage_progress.gd", "res://tests/ui_progress_fixture.gd")
	_check(fixture.reload() == OK, "Integrated isolated save fixture parses")
	editor.set_script(fixture)
	editor.set("stage_scenes", scenes)
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	await process_frame
	await process_frame
	await _send(KEY_G)
	var input: LineEdit = editor.get("formula_input") as LineEdit
	_check(input.has_focus(), "Actual G event opens formula input")
	input.text = "sin(2x)"
	input.text_changed.emit(input.text)
	input.text_submitted.emit(input.text)
	editor.call("_select_graph", 0)
	await _send(KEY_E)
	_check((editor.get("editor_panel") as Control).visible and input.text == "sin(2x)", "Actual E edits selected graph")
	input.text_submitted.emit(input.text)
	var initial_graph: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
	initial_graph.set_domain(true, -2, 2)
	await _send(KEY_H)
	_check((editor.get("help_panel") as Control).visible, "Integrated EDIT help")
	await _capture("edit-help")
	await _send(KEY_H)
	await _send(KEY_P)
	_check(bool(editor.get("game_started")), "Actual P starts PLAY")
	for tick: int in range(12): await physics_frame
	var start: Vector2 = player.position
	Input.action_press("move_right")
	for tick: int in range(5): await physics_frame
	Input.action_release("move_right")
	_check(player.position.x > start.x + 10, "Integrated movement")
	Input.action_press("jump")
	await physics_frame
	await physics_frame
	Input.action_release("jump")
	_check(player.velocity.y < -250, "Integrated normal jump")
	await _send(KEY_H)
	await _capture("play-help")
	var help_rect: Rect2 = (editor.get("map_host") as Control).get_global_rect()
	await _send(KEY_H)
	_check((editor.get("map_host") as Control).get_global_rect() == help_rect, "Integrated help shares Right Context")
	player.set_physics_process(false)
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	for path: String in ["DifferentiateItem", "IntegrationItem", "GravityItem"]:
		player.global_position = (stage.get_node(path) as Node2D).global_position
		for tick: int in range(4): await physics_frame
		_check(bool(stage.get_node(path).get("collected")), "Integrated actual item pickup: " + path)
	await _send(KEY_1)
	await _capture("derivative-preview")
	await _send(KEY_ENTER)
	await process_frame
	var graph: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
	_check(graph.formula.contains("cos") and not paused, "Integrated derivative applied")
	await _send(KEY_1)
	await _send(KEY_ENTER)
	var constant: LineEdit = editor.get("integration_constant_input") as LineEdit
	constant.text = "2"
	constant.text_changed.emit("2")
	await _capture("integral-constant")
	await _send(KEY_ENTER)
	_check(graph.formula.contains("sin") and not paused, "Integrated integral + C applied")
	await _send(KEY_1)
	await _send(KEY_UP)
	_check((player.call("get_gravity_direction") as Vector2) == Vector2.UP and not paused, "Integrated gravity applied")
	# Gravity UP lands under sin(2x)'s peak, the inverted valley of the same graph.
	player.position = stage.data.math_to_stage_position(Vector2(PI/4, -1))
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)
	for tick: int in range(45): await physics_frame
	_check(player.is_on_floor() or bool(player.get("wedged_support")), "Stage 13 actual sin(2x) valley has jump support")
	var valley_start: Vector2 = player.position
	Input.action_press("jump")
	for tick: int in range(5): await physics_frame
	Input.action_release("jump")
	_check(player.position.y > valley_start.y + 15, "Stage 13 sin(2x) escape against changed gravity")
	player.set_physics_process(false)
	player.position = stage.data.get_play_bounds().position - Vector2(float(player.get("death_margin_pixels"))+20, 0)
	player.call("_physics_process", 1.0/60.0)
	for tick: int in range(5): await physics_frame
	_check(player.position == stage.data.get_spawn_position() and graph.formula == "sin(2x)", "Integrated margin death restores spawn/formula")
	await _send(KEY_H)
	_check((editor.get("help_panel") as Control).visible, "Death then H gameplay help")
	await _send(KEY_H)
	player.set_physics_process(true)
	await _send(KEY_R)
	for tick: int in range(3): await physics_frame
	player.set_physics_process(false)
	_check(not bool(editor.get("game_started")), "Integrated actual R returns EDIT")
	# Two real GraphPlatform terrains reproduce the rescued steep intersection in Stage 13.
	graph.try_set_formula("1.5x")
	editor.call("_on_add_pressed")
	input.text = "-1.5x"
	input.text_changed.emit(input.text)
	input.text_submitted.emit(input.text)
	await _send(KEY_P)
	player.position = stage.data.math_to_stage_position(Vector2(0, 3))
	player.velocity = Vector2.ZERO
	player.set_physics_process(true)
	for tick: int in range(45): await physics_frame
	# Godot can merge adjacent graph-segment contacts into a valid floor support.
	# That existing path stays valid; the no-floor rescue is covered by the V fixture.
	_check(player.is_on_floor() or bool(player.get("wedged_support")), "Actual Stage 13 graph intersection remains jumpable")
	var wedged_start: Vector2 = player.position
	Input.action_press("jump")
	for tick: int in range(5): await physics_frame
	Input.action_release("jump")
	_check(player.position.y < wedged_start.y-15, "Actual Stage 13 graph intersection rescue")
	player.set_physics_process(false)
	player.global_position = (stage.get_node("Exit") as Node2D).global_position
	for tick: int in range(5): await physics_frame
	await process_frame
	_check(bool(editor.get("stage_cleared")) and (editor.get("clear_overlay") as Control).visible, "Integrated actual Exit overlap opens unchanged Result")
	var saved: Dictionary = preload("res://scripts/stage_progress.gd").load_progress("res://.godot/ui-progress-fixture.cfg")
	_check((saved["cleared_stages"] as PackedInt32Array).has(12), "Integrated isolated save/load")
	root.remove_child(main)
	main.free()
	await process_frame

func _legacy_movement() -> void:
	for index: int in range(12):
		var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		var editor: Node = main.get_node("GraphEditor")
		editor.set("initial_stage_index", index)
		root.add_child(main)
		var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
		await process_frame
		var stage: EscapeStage = editor.get("current_stage") as EscapeStage
		_check(player.position == stage.data.get_spawn_position(), "Legacy exact Spawn: %d" % (index+1))
		_check(not bool(editor.get("stage_13_ui").get("active")) and main.find_children("WorldVisual", "", true, false).is_empty(), "Legacy no Stage 13 UI/World Visual: %d" % (index+1))
		_check(float(player.get("death_margin_pixels")) == 3*stage.data.pixels_per_unit, "Legacy shared death margin: %d" % (index+1))
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = "0"
		editor.call("_on_save_pressed")
		editor.call("_on_start_pressed")
		for tick: int in range(12): await physics_frame
		_check(player.is_on_floor(), "Legacy normal floor: %d" % (index+1))
		var start_x: float = player.position.x
		Input.action_press("move_right")
		for tick: int in range(5): await physics_frame
		Input.action_release("move_right")
		_check(player.position.x > start_x+10, "Legacy actual movement: %d" % (index+1))
		Input.action_press("jump")
		await physics_frame
		await physics_frame
		Input.action_release("jump")
		_check(player.velocity.dot(player.up_direction) > 350, "Legacy actual jump: %d" % (index+1))
		root.remove_child(main)
		main.free()
		await process_frame
