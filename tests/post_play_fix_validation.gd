extends SceneTree

var failures: Array[String] = []
var render_ui: bool = "--render-ui" in OS.get_cmdline_user_args() # Hint path captures to .godot/.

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
	var graph_index_only: bool = "--graph-index-only" in OS.get_cmdline_user_args()
	var pause_only: bool = "--pause-only" in OS.get_cmdline_user_args()
	var clear_only: bool = "--clear-only" in OS.get_cmdline_user_args()
	var item_resume_only: bool = "--item-resume-only" in OS.get_cmdline_user_args()
	var edit_shortcuts_only: bool = "--edit-shortcuts-only" in OS.get_cmdline_user_args()
	var stage_focus_only: bool = "--stage-select-focus-only" in OS.get_cmdline_user_args()
	var hints_only: bool = "--hints-only" in OS.get_cmdline_user_args()
	if hints_only:
		await _stars_and_hints()
	elif stage_focus_only:
		await _stage_select_focus()
	elif edit_shortcuts_only:
		await _edit_shortcuts()
	elif item_resume_only:
		await _item_resume()
	elif clear_only:
		await _clear_navigation()
	elif graph_index_only:
		await _graph_index()
	elif pause_only:
		await _pause_navigation()
	elif legacy_only:
		await _legacy_movement()
	else:
		await _shortcuts()
		await _help()
		await _derivatives()
		await _integrals()
		await _previews()
		await _death_margin()
		await _integrated()
		await _pause_navigation()
		await _clear_navigation()
		await _item_resume()
		await _edit_shortcuts()
		await _stage_select_focus()
		await _stars_and_hints()
	if failures.is_empty():
		if item_resume_only: print("ITEM RESUME VALIDATION PASSED")
		if edit_shortcuts_only: print("EDIT SHORTCUT VALIDATION PASSED")
		if stage_focus_only: print("STAGE SELECT FOCUS VALIDATION PASSED")
		if hints_only: print("HINT VALIDATION PASSED")
		if not item_resume_only and not edit_shortcuts_only and not stage_focus_only and not hints_only:
			print("CLEAR VALIDATION PASSED" if clear_only else ("PAUSE VALIDATION PASSED" if pause_only else ("GRAPH INDEX VALIDATION PASSED" if graph_index_only else "POST PLAY FIX VALIDATION PASSED: " + ("FIX-I movement/jump" if legacy_only else "FIX-A/B/C/D/E/G/H + Pause/Clear + Item resume/EDIT/BACK"))))
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

## B9d: stars from the records, Clear stars, and the step-by-step hint button.
func _stars_and_hints() -> void:
	var progress: GDScript = preload("res://scripts/stage_progress.gd")
	_check(int(progress.stars_for(false, 5, 5, 100)) == 0 and int(progress.stars_for(true, 3, 5, 61)) == 1 and int(progress.stars_for(true, 5, 5, 85)) == 2 and int(progress.stars_for(true, 5, 5, 100)) == 3, "Stars: clear / all Coins / recommended Graph count")
	_check(String(progress.star_text(2)) == "★★☆", "Star text")
	# B9f star record: a capped clear never lowers stars earned earlier (also by old saves).
	var star_path: String = "res://.godot/stars-record-fixture.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(star_path))
	progress.mark_stage_cleared(0, 4, 4, 100, star_path) # Old-style clear (no star record).
	progress.mark_stage_cleared(0, 4, 4, 100, star_path, 2)
	progress.mark_stage_cleared(1, 4, 4, 100, star_path, 2)
	var star_save: Dictionary = progress.load_progress(star_path)
	_check(int(progress.best_stars(star_save, 0, 4)) == 3 and int(progress.best_stars(star_save, 1, 4)) == 2, "Star record: capped clear keeps earlier ★★★, first capped clear is ★★")
	for number: int in range(1, 17):
		var data: StageData = load("res://stages/stage_%d.tres" % number) as StageData
		_check(data.hint_steps.size() == 2 and not data.hint.is_empty(), "Stage %d has three hint steps" % number)
	# Card and detail use the same current Coin total (Codex Review B9d [P2]).
	var menu: Control = (load("res://scenes/stage_select.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	await process_frame
	for saved_total: int in [0, 3]: # Missing total / older 3-Coin layout; Stage 1 now has 4.
		var fixture: Dictionary = progress.load_progress("res://.godot/stars-missing-fixture.cfg")
		fixture["cleared_stages"] = PackedInt32Array([0])
		for record: Array in [["best_coins_by_stage", 3], ["best_score_by_stage", 100], ["coin_totals_by_stage", saved_total]]:
			var values: PackedInt32Array = fixture[record[0]] as PackedInt32Array # Packed arrays are copies.
			values[0] = int(record[1])
			fixture[record[0]] = values
		menu.call("_apply_progress_ui", fixture)
		menu.call("_preview_stage", 0)
		var card: String = (menu.get("stage_buttons") as Array[Button])[0].text
		var detail: String = (menu.get_node("StageDetail/Content/Records") as Label).text
		_check(card.contains("★☆☆") and detail.contains("★☆☆") and card.contains("3/4"), "Card and detail stars agree (saved total %d)" % saved_total)
	# B9f: back from a Stage, the selection opens on that Stage.
	var opened: Dictionary = progress.load_progress("res://.godot/stars-missing-fixture.cfg")
	opened["highest_unlocked_stage"] = 15
	progress.last_played_stage = 7
	menu.call("_apply_progress_ui", opened)
	_check(int(menu.get("selected_stage_index")) == 7, "Stage select opens on the last played Stage")
	progress.last_played_stage = -1
	menu.call("_apply_progress_ui", opened)
	_check(int(menu.get("selected_stage_index")) == 15, "Without one, the newest unlocked Stage")
	root.remove_child(menu)
	menu.free()
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 4)
	root.add_child(main)
	current_scene = main
	(main.get_node("Player") as Node).set_physics_process(false)
	await process_frame
	var hint_button: Button = editor.get("hint_button") as Button
	var hint_label: Label = editor.get("hint_label") as Label
	var hint_window: Control = editor.get("hint_window") as Control
	var hint_title: Label = editor.get("hint_window_title") as Label
	var hint_next: Button = editor.get("hint_next_button") as Button
	_check(hint_button.visible and hint_button.text.is_empty() and hint_button.get_node_or_null("BulbIcon") != null and not hint_label.visible and not hint_window.visible, "Bulb hint button, no hint shown yet")
	_check((editor.get("star_goal_label") as Label).text.contains("그래프 1개 이하"), "Star goals in EDIT")
	# B9e: the bulb opens a large hint window; "다음 힌트" opens one more step.
	hint_button.pressed.emit()
	_check(hint_window.visible and hint_title.text == "힌트 1" and int(editor.get("hint_level")) == 1 and hint_next.visible, "Bulb opens the hint window at step 1")
	_check(hint_window.get_global_rect().intersects((editor.get("map_host") as Control).get_global_rect()) and not hint_window.get_global_rect().intersects((editor.get("mini_hud") as Control).get_global_rect()), "Hint window sits over the map, not the side panel")
	for step: int in range(2, 5):
		if step == 3:
			_check(hint_next.text == "경로 보기 (최대 ★★)", "Before hint 3: 경로 보기 (최대 ★★)")
		if step == 4:
			_check(hint_next.text == "예시 답 보기 (최대 ★)", "Before hint 4: 예시 답 보기 (최대 ★)")
		hint_next.pressed.emit()
		_check(hint_title.text == "힌트 %d" % step and int(editor.get("hint_level")) == step, "Hint step %d opens one at a time" % step)
		if step == 3:
			var path: Node2D = (editor.get("current_stage") as Node).get_node_or_null("HintPath") as Node2D
			_check(path != null and path.visible and (path.get("points") as PackedVector2Array).size() == 4 and (path.get("labels") as PackedStringArray)[0].is_empty(), "Hint 3 shows four path circles on the map (one Graph: no letters)")
			_check(hint_window.find_child("HintGraph0", true, false) == null, "Hint 3 has no example buttons")
	_check(not hint_next.visible and hint_button.visible and hint_label.text.contains("4 / 4"), "Last step: no next button, bulb stays to reopen")
	var example: Button = hint_window.find_child("HintGraph0", true, false) as Button
	_check(example != null and example.text == "그래프 A" and hint_window.find_child("HintGraph1", true, false) == null, "Step 4 shows one example Graph button")
	var hint_texts: String = ""
	for label: Node in hint_window.find_children("*", "Label", true, false):
		hint_texts += (label as Label).text + "\n"
	_check(hint_texts.contains("y = 0.05x^2") and hint_texts.contains("x: [0, 20]"), "Example shows y = … and x: [min, max] lines")
	if example != null:
		example.pressed.emit()
	var graphs_now: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	_check(graphs_now.size() == 1 and graphs_now[0].formula == "0.05x^2" and not (editor.get("editor_panel") as Control).visible, "Example button draws the Graph right away")
	editor.call("_unhandled_input", _key(KEY_ESCAPE))
	_check(not hint_window.visible and not paused, "ESC closes the hint window (no pause)")
	hint_button.pressed.emit()
	_check(hint_window.visible and hint_title.text == "힌트 4", "Bulb reopens at the last opened step")
	var path_markers: Node2D = (editor.get("current_stage") as Node).get_node("HintPath") as Node2D
	await process_frame
	_check(int(editor.call("_points_passed", editor.get("hint_path_math")).count(true)) == 4, "The example Graph passes every path circle (green)")
	editor.call("_on_start_pressed")
	await process_frame
	_check(not (editor.get("hint_box") as Control).visible and not hint_window.visible and not path_markers.visible, "Hints and path circles hidden in PLAY")
	editor.set("last_score", {"total": 100})
	(main.get_node("Player") as Node).set("coin_count", int(editor.get("total_coins")))
	editor.set("stage_cleared", true)
	editor.call("_finish_clear")
	_check((editor.get("clear_stars") as Label).text == "★☆☆" and (editor.get("clear_goal") as Label).text.contains("힌트 4(예시 답)") and (editor.get("clear_goal") as Label).text.contains("최대 ★"), "Hint 4 opened: Clear caps at one star")
	editor.set("hint_level", 3)
	editor.call("_finish_clear")
	_check((editor.get("clear_stars") as Label).text == "★★☆" and (editor.get("clear_goal") as Label).text.contains("힌트 3(경로)") and (editor.get("clear_goal") as Label).text.contains("최대 ★★"), "Hint 3 opened: Clear caps at two stars")
	editor.set("hint_level", 2)
	editor.call("_finish_clear")
	_check((editor.get("clear_stars") as Label).text == "★★★", "Hints 1-2 keep three stars")
	editor.set("hint_level", 3)
	editor.call("_on_retry_pressed")
	await process_frame
	_check(int(editor.get("hint_level")) == 3 and (editor.get("hint_box") as Control).visible, "Opened hints stay on retry (EDIT)")
	var retry_path: Node2D = (editor.get("current_stage") as Node).get_node_or_null("HintPath") as Node2D
	_check(retry_path != null and retry_path.visible, "Path circles come back in EDIT after retry")
	editor.set("game_started", false)
	editor.set("stage_cleared", false)
	editor.call("load_stage", 5)
	_check(int(editor.get("hint_level")) == 0, "Another Stage starts with hints closed")
	# Every Stage's example Graphs are accepted by the normal Add/Confirm path (B9e).
	for stage_index: int in range(16):
		editor.call("load_stage", stage_index)
		await process_frame
		var data: StageData = load("res://stages/stage_%d.tres" % (stage_index + 1)) as StageData
		_check(not data.hint_graphs.is_empty() and data.hint_graphs.size() <= data.max_graph_count, "Stage %d has example Graphs within the limit" % (stage_index + 1))
		editor.call("_apply_hint_graph", data.hint_graphs.size() - 1) # Fills the earlier slots too.
		var placed: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
		var matches: bool = placed.size() == data.hint_graphs.size()
		for slot: int in range(mini(placed.size(), data.hint_graphs.size())):
			var parts: PackedStringArray = data.hint_graphs[slot].split("|")
			matches = matches and placed[slot].formula == parts[0] and placed[slot].domain_enabled == not parts[1].is_empty()
			if not parts[1].is_empty():
				matches = matches and is_equal_approx(placed[slot].domain_min, parts[1].to_float()) and is_equal_approx(placed[slot].domain_max, parts[2].to_float())
		_check(matches and not (editor.get("editor_panel") as Control).visible, "Stage %d example Graphs draw from the hint buttons" % (stage_index + 1))
		editor.set("hint_level", (editor.call("_hint_steps") as PackedStringArray).size() - 1)
		editor.call("_refresh_hint_path")
		var circles: Node2D = (editor.get("current_stage") as Node).get_node_or_null("HintPath") as Node2D
		var path_points: PackedVector2Array = editor.get("hint_path_math") as PackedVector2Array
		var letters: PackedStringArray = circles.get("labels") as PackedStringArray if circles != null else PackedStringArray()
		_check(circles != null and path_points.size() >= 3 * data.hint_graphs.size() and editor.call("_points_passed", path_points).count(false) == 0, "Stage %d: the example answer passes all %d path circles" % [stage_index + 1, path_points.size()])
		_check((data.hint_graphs.size() > 1) == (not letters.is_empty() and not letters[0].is_empty()), "Stage %d: letters only with several Graphs" % (stage_index + 1))
		if render_ui:
			await _capture_path(stage_index + 1)
	current_scene = null
	root.remove_child(main)
	main.free()
	await process_frame


## Hint 3 path circles of one Stage, with its example answer drawn.
func _capture_path(stage: int) -> void:
	for size: Vector2i in [Vector2i(1900, 960), Vector2i(1280, 720)]:
		root.size = size
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/hint-path-%d-%d.png" % [stage, size.x])
	root.size = Vector2i(1900, 960)


func _item_resume() -> void:
	for index: int in [4, 11]:
		var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		var editor: Node = main.get_node("GraphEditor")
		editor.set("initial_stage_index", index)
		root.add_child(main)
		await process_frame
		var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
		var stage: EscapeStage = editor.get("current_stage") as EscapeStage
		var hazard: Node2D = stage.find_children("*", "", true, false).filter(func(node: Node) -> bool: return node.get_script() == preload("res://scripts/moving_hazard.gd"))[0] as Node2D
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = "0.1x^2"
		editor.call("_on_save_pressed")
		editor.call("_on_start_pressed")
		for tick: int in range(12): await physics_frame
		_check(bool(editor.call("collect_math_item", &"differentiate")), "Stage %d gets derivative Item" % (index + 1))
		var graph: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
		editor.call("_use_inventory_slot", 0)
		_check(paused and graph.formula == "0.1x^2" and editor.get("transform_preview") != null, "Stage %d derivative Preview pauses without mutation" % (index + 1))
		(editor.get("calculus_apply_button") as Button).pressed.emit()
		await process_frame
		await process_frame
		_check(not paused and bool(editor.call("is_play_active")), "Stage %d derivative Apply resumes PLAY without ESC" % (index + 1))
		_check(not bool(editor.get("item_use_pending")) and String(editor.get("calculus_item")).is_empty() and int(editor.get("calculus_graph_index")) == -1 and editor.get("transform_preview") == null, "Stage %d derivative ends pending/preview state" % (index + 1))
		_check(not (editor.get("item_panel") as Control).visible and not (editor.get("pause_overlay") as Control).visible and not (editor.get("integration_panel") as Control).visible, "Stage %d derivative closes only Item UI" % (index + 1))
		_check(root.gui_get_focus_owner() == null or not (editor.get("item_panel") as Control).is_ancestor_of(root.gui_get_focus_owner()), "Stage %d hidden Item has no focus" % (index + 1))
		_check(graph.formula != "0.1x^2" and graph.collision_active and int((editor.get("inventory") as Dictionary).get(&"differentiate", 0)) == 0, "Stage %d derivative and consumption preserved" % (index + 1))
		_check(bool(player.get("gameplay_enabled")) and bool(hazard.get("gameplay_enabled")) and player.can_process() and hazard.can_process(), "Stage %d Player/Hazard process immediately" % (index + 1))
		var start_x: float = player.position.x
		var hazard_position: Vector2 = hazard.position
		Input.action_press("adv_right")
		if paused:
			await create_timer(0.1).timeout
		else:
			for tick: int in range(6): await physics_frame
		Input.action_release("adv_right")
		_check(player.position.x > start_x + 10, "Stage %d actual movement after derivative without ESC" % (index + 1))
		_check(hazard.position != hazard_position, "Stage %d MovingHazard advances after derivative without ESC" % (index + 1))
		Input.action_press("jump")
		if paused:
			await create_timer(0.03).timeout
		else:
			for tick: int in range(2): await physics_frame
		Input.action_release("jump")
		_check(player.velocity.dot(player.up_direction) > 300, "Stage %d actual jump after derivative without ESC" % (index + 1))
		# Keep a broken pause state from hanging the test runner on physics_frame.
		if paused: paused = false
		editor.call("_toggle_pause")
		_check(paused and (editor.get("pause_overlay") as Control).visible, "Stage %d Pause still opens after derivative" % (index + 1))
		await _send_ui_key(KEY_ESCAPE)
		_check(not paused and bool(editor.call("is_play_active")), "Stage %d ESC resumes Pause normally" % (index + 1))
		player.call("die")
		for tick: int in range(5): await physics_frame
		_check(graph.formula == "0.1x^2" and not paused and bool(editor.call("is_play_active")), "Stage %d Death restores original derivative formula in PLAY" % (index + 1))
		editor.call("return_to_edit_mode")
		await process_frame
		_check(not paused and not bool(editor.get("game_started")), "Stage %d R returns EDIT without pause" % (index + 1))
		root.remove_child(main)
		main.free()
		await process_frame

func _edit_shortcuts() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	root.add_child(main)
	await process_frame
	var panel: Control = editor.get("editor_panel") as Control
	var input: LineEdit = editor.get("formula_input") as LineEdit
	var apply: Button = editor.get("save_button") as Button
	var cancel: Button = editor.get("editor_cancel_button") as Button
	var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	var actions: Array[String] = []
	apply.pressed.connect(func() -> void: actions.append("apply"))
	cancel.pressed.connect(func() -> void: actions.append("cancel"))
	(editor.get("context_delete_button") as Button).pressed.connect(func() -> void: actions.append("delete"))
	editor.call("_on_add_pressed")
	for formula: String in ["abs(x)", "cos(x)", "tan(x)", "a+c+d"]:
		input.text = ""
		input.grab_focus()
		for character: String in formula.split(""):
			await _send(KEY_NONE, character.unicode_at(0))
		_check(input.text == formula and panel.visible and actions.is_empty() and graphs.is_empty(), "Formula input preserves characters: " + formula)
	# Keycode+unicode events must also bypass the shortcuts, not just text events.
	input.text = ""
	for pair: Array in [[KEY_A, "a"], [KEY_C, "c"], [KEY_D, "d"]]:
		await _send(pair[0] as Key, String(pair[1]).unicode_at(0))
	_check(input.text == "acd" and actions.is_empty(), "Formula focus bypasses actual A/C/D keys")
	(editor.get("domain_toggle") as CheckBox).button_pressed = true
	for field: LineEdit in [editor.get("domain_min_input"), editor.get("domain_max_input")]:
		field.text = ""
		field.grab_focus()
		for pair: Array in [[KEY_A, "a"], [KEY_C, "c"], [KEY_D, "d"]]:
			await _send(pair[0] as Key, String(pair[1]).unicode_at(0))
		_check(field.text == "acd" and panel.visible and actions.is_empty(), "Domain focus bypasses A/C/D")
	var text_edit: TextEdit = TextEdit.new()
	text_edit.size = Vector2(100, 50)
	editor.add_child(text_edit)
	text_edit.grab_focus()
	for pair: Array in [[KEY_A, "a"], [KEY_C, "c"], [KEY_D, "d"]]:
		await _send(pair[0] as Key, String(pair[1]).unicode_at(0))
	_check(text_edit.text == "acd" and actions.is_empty(), "TextEdit focus bypasses A/C/D")
	text_edit.queue_free()
	input.text = "0"
	editor.call("_on_formula_text_changed", "0")
	(editor.get("domain_toggle") as CheckBox).button_pressed = false
	# B9a (user decision 2026-10-09): letter shortcuts A/C/D/G/E are gone;
	# buttons are mouse-only. Outside a text field those keys do nothing.
	root.get_viewport().gui_release_focus()
	for code: Key in [KEY_A, KEY_C, KEY_D, KEY_G, KEY_E]:
		await _send_ui_key(code)
	_check(panel.visible and graphs.is_empty() and actions.is_empty(), "A/C/D/G/E no longer act in EDIT")
	_check(apply.focus_mode == Control.FOCUS_NONE and cancel.focus_mode == Control.FOCUS_NONE, "Editor buttons are mouse-only")
	apply.pressed.emit()
	_check(not panel.visible and graphs.size() == 1 and actions == ["apply"], "Apply button confirms")
	editor.call("_on_edit_pressed", 0)
	input.text = "x"
	editor.call("_on_formula_text_changed", "x")
	cancel.pressed.emit()
	_check(not panel.visible and graphs[0].formula == "0" and actions[-1] == "cancel", "Cancel button keeps the original Graph")
	(editor.get("context_delete_button") as Button).pressed.emit()
	_check(graphs.is_empty() and actions[-1] == "delete", "Delete button removes the Graph")
	editor.call("_on_add_pressed")
	input.text = "0"
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	for tick: int in range(12): await physics_frame
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	var start_x: float = player.position.x
	var event: InputEventKey = _key(KEY_LEFT)
	Input.parse_input_event(event)
	for tick: int in range(3): await physics_frame
	event.pressed = false
	Input.parse_input_event(event)
	_check(player.position.x < start_x - 5, "PLAY ← moves Player left")
	start_x = player.position.x
	event = _key(KEY_D)
	Input.parse_input_event(event)
	for tick: int in range(3): await physics_frame
	event.pressed = false
	Input.parse_input_event(event)
	await _send_ui_key(KEY_C)
	_check(absf(player.position.x - start_x) < 5 and graphs.size() == 1 and bool(editor.call("is_play_active")) and not panel.visible, "PLAY D (item key) does not move; C does nothing")
	root.remove_child(main)
	main.free()
	await process_frame

func _stage_select_focus() -> void:
	# Puzzle mode (B9c): mouse-only cards and buttons; keys are ESC (back) and Enter (start).
	var menu: Control = (load("res://scenes/stage_select.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	var buttons: Array[Button] = menu.get("stage_buttons") as Array[Button]
	var play: Button = menu.get("play_button") as Button
	var back: Button = menu.get("back_button") as Button
	var mouse_only: bool = play.focus_mode == Control.FOCUS_NONE and back.focus_mode == Control.FOCUS_NONE
	for card: Button in buttons:
		mouse_only = mouse_only and card.focus_mode == Control.FOCUS_NONE
	_check(mouse_only and root.gui_get_focus_owner() == null, "Stage Select buttons are mouse-only")
	_check(play.text == "시작", "Stage Select PLAY label has no key/arrow text")
	var fixture: Dictionary = preload("res://scripts/stage_progress.gd").load_progress("res://.godot/keyboard-missing-fixture.cfg")
	menu.call("_apply_progress_ui", fixture)
	buttons[1].pressed.emit()
	_check(int(menu.get("selected_stage_index")) == 1 and play.disabled, "Locked Card selectable by click with disabled PLAY")
	var chosen: StyleBoxFlat = buttons[1].get_theme_stylebox("normal") as StyleBoxFlat
	_check(chosen != null and buttons[1].theme_type_variation == &"SelectedStage" and chosen.border_width_left == 5 and chosen.border_color == preload("res://scripts/ui_style.gd").DISABLED_TEXT, "Selected Card has the thick chosen ring (UI redesign 2026-10-17: locked, so grey)")
	for code: Key in [KEY_RIGHT, KEY_DOWN, KEY_SPACE, KEY_ENTER]:
		await _send_ui_key(code)
	# Arrows move the card since 2026-10-19 (user request): 1 → 2 → 6; Space is ignored.
	_check(current_scene == menu and int(menu.get("selected_stage_index")) == 6 and play.disabled, "Arrows move the card, Space ignored, Enter cannot start a locked Stage")
	await _capture("stage-select-mouse-only")
	await _send_ui_key(KEY_ESCAPE)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/home.tscn", "ESC returns to Home")
	if current_scene != null:
		var remaining: Node = current_scene
		current_scene = null
		root.remove_child(remaining)
		remaining.free()
	await process_frame
	menu = (load("res://scenes/stage_select.tscn") as PackedScene).instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	fixture["highest_unlocked_stage"] = 15
	menu.call("_apply_progress_ui", fixture)
	(menu.get("stage_buttons") as Array[Button])[15].pressed.emit()
	await _send_ui_key(KEY_ENTER)
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/main.tscn" and int(current_scene.get_node("GraphEditor").get("current_stage_index")) == 15, "Enter enters the selected Stage")
	if current_scene != null:
		var remaining: Node = current_scene
		current_scene = null
		root.remove_child(remaining)
		remaining.free()
	await process_frame


func _graph_index() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	(main.get_node("Player") as Node).set_physics_process(false)
	await process_frame
	var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	var help: Control = editor.get("help_panel") as Control
	var left: Button = editor.get("context_move_left_button") as Button
	var right: Button = editor.get("context_move_right_button") as Button
	var input: LineEdit = editor.get("formula_input") as LineEdit

	# A new preview is not a committed Graph and must not become the selection.
	editor.call("_on_add_pressed")
	_check(graphs.is_empty() and int(editor.get("selected_graph_index")) == -1 and help.visible, "Empty Add keeps no committed selection")
	editor.call("_input", _key(KEY_H))
	left.pressed.emit()
	editor.call("_on_cancel_pressed")
	_check(graphs.is_empty() and int(editor.get("selected_graph_index")) == -1, "Empty Add Cancel keeps index valid")

	for count: int in range(1, 4):
		var selected_before: int = int(editor.get("selected_graph_index"))
		editor.call("_on_add_pressed")
		_check(int(editor.get("selected_graph_index")) == selected_before and not graphs.has(editor.get("editing_graph")), "Add preview keeps committed index at %d Graphs" % graphs.size())
		input.text = "%dx" % count
		editor.call("_on_formula_text_changed", input.text)
		editor.call("_on_save_pressed")
		_check(graphs.size() == count and int(editor.get("selected_graph_index")) == count - 1, "Add Apply selects committed Graph %d" % count)
		if count == 1:
			editor.call("_on_add_pressed")
			editor.call("_input", _key(KEY_H))
			left.pressed.emit()
			editor.call("_on_cancel_pressed")
			_check(graphs.size() == 1 and int(editor.get("selected_graph_index")) == 0, "One Graph Add H OFF left Cancel")
		if count == 2:
			var previous_a: GraphPlatform = graphs[0]
			var previous_b: GraphPlatform = graphs[1]
			editor.call("_on_add_pressed")
			editor.call("_input", _key(KEY_H))
			left.pressed.emit()
			_check(graphs[0] == previous_a and graphs[1] == previous_b and int(editor.get("selected_graph_index")) == 1, "Arrows do nothing while the editor is open (B9f)")
			editor.call("_input", _key(KEY_H))
			left.pressed.emit()
			editor.call("_on_cancel_pressed")
			_check(graphs.size() == 2 and int(editor.get("selected_graph_index")) == 0, "Two Graphs Add H ON left Cancel")

	_check(graphs.size() == 3, "Three Graphs remain committed")
	right.pressed.emit()
	_check(int(editor.get("selected_graph_index")) == 2, "Last Graph right boundary")
	for index: int in range(2):
		left.pressed.emit()
	_check(int(editor.get("selected_graph_index")) == 0, "Graph left movement")
	left.pressed.emit()
	_check(int(editor.get("selected_graph_index")) == 0, "First Graph left boundary")
	var order_before: Array[GraphPlatform] = graphs.duplicate()
	right.pressed.emit()
	_check(int(editor.get("selected_graph_index")) == 1 and graphs == order_before and graphs[1].graph_name == "그래프 B", "Arrows only select; order, names and colors stay (B9f)")
	var outline: Node = graphs[1].get_node_or_null("SelectionOutline")
	_check(outline != null and graphs[0].get_node_or_null("SelectionOutline") == null, "Moving dashed outline follows the selected Graph")
	editor.call("_on_edit_pressed", 1)
	_check(graphs[1].get_node_or_null("SelectionOutline") == null, "No dashed outline while editing")
	editor.call("_on_cancel_pressed")
	editor.call("_on_add_pressed")
	_check(graphs[1].get_node_or_null("SelectionOutline") == null, "No dashed outline while adding")
	editor.call("_on_cancel_pressed")
	_check(graphs[1].get_node_or_null("SelectionOutline") != null, "Dashed outline back after closing the editor")
	_check(left.visible and right.visible and not left.disabled and not right.disabled and left.get_index() == 0 and right.get_index() == right.get_parent().get_child_count() - 1, "Fixed < 수정 삭제 > row")

	editor.call("_on_edit_pressed", 1)
	_check(int(editor.get("selected_graph_index")) == 1 and not help.visible, "Edit keeps committed selection and Context")
	editor.call("_input", _key(KEY_H))
	editor.call("_input", _key(KEY_H))
	left.pressed.emit()
	editor.call("_on_cancel_pressed")
	_check(graphs.size() == 3 and int(editor.get("selected_graph_index")) == 1, "Edit Cancel: arrows ignored while editing")
	editor.call("_on_delete_pressed", 0)
	_check(graphs.size() == 2 and int(editor.get("selected_graph_index")) == 0, "Delete keeps selection in range")
	right.pressed.emit()
	_check(int(editor.get("selected_graph_index")) == 1 and right.disabled and not left.disabled, "Move after Delete; last Graph greys the right arrow")
	editor.call("_on_start_pressed")
	_check(bool(editor.get("game_started")), "EDIT to PLAY after Graph operations")
	var outline_left: Node = editor.get("selection_outline") as Node
	_check(outline_left == null and graphs.all(func(graph: GraphPlatform) -> bool: return graph.get_node_or_null("SelectionOutline") == null), "PLAY frees the dashed outline (no detached node)")
	editor.call("return_to_edit_mode")
	await process_frame
	_check(not bool(editor.get("game_started")) and int(editor.get("selected_graph_index")) < graphs.size(), "R to EDIT keeps selection valid")
	editor.call("_on_delete_pressed", 0)
	_check(graphs.size() == 1 and left.visible and right.visible and left.disabled and right.disabled, "One Graph: both arrows shown, greyed")
	root.remove_child(main)
	main.free()

func _pause_navigation() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	await process_frame
	editor.call("_on_add_pressed")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	_check(bool(editor.call("collect_math_item", &"differentiate")), "Pause fixture has an Item")
	var item_count: int = int((editor.get("inventory") as Dictionary).get(&"differentiate", 0))
	editor.call("_toggle_pause")
	await process_frame
	var overlay: Control = editor.get("pause_overlay") as Control
	var buttons: Array[Node] = overlay.find_children("*", "Button", true, false)
	_check(paused and overlay.visible and buttons.size() == 4, "PLAY ESC opens Pause with Audio Settings")
	await _capture("pause-menu")
	var map_rect: Rect2 = (editor.get("map_host") as Control).get_global_rect()
	var player: CharacterBody2D = main.get_node("Player") as CharacterBody2D
	var player_position: Vector2 = player.global_position
	# B9a (user decision 2026-10-09): pause buttons are mouse-only.
	_check(buttons.all(func(button: Node) -> bool: return (button as Button).focus_mode == Control.FOCUS_ALL), "Pause buttons take ↑ ↓ Enter (user request 2026-10-18)")
	_check(overlay.theme == editor.call("window_theme"), "Pause uses the shared window theme (UI redesign 2026-10-17)")
	var graph_count: int = (editor.get("graphs") as Array).size()
	await _send_ui_key(KEY_G)
	await _send_ui_key(KEY_P)
	await _send_ui_key(KEY_1)
	await _send_ui_key(KEY_H)
	await _send_ui_key(KEY_D)
	_check(paused and graph_count == (editor.get("graphs") as Array).size() and not (editor.get("editor_panel") as Control).visible, "Pause blocks Gameplay shortcuts")
	_check(int((editor.get("inventory") as Dictionary).get(&"differentiate", 0)) == item_count and not (editor.get("item_panel") as Control).visible, "Pause blocks Item shortcut")
	_check(not (editor.get("help_panel") as Control).visible, "Pause blocks H Help shortcut")
	_check(player.global_position == player_position, "Pause blocks Player movement")
	_check((editor.get("map_host") as Control).get_global_rect() == map_rect, "Pause keeps Map layout")
	(buttons[1] as Button).pressed.emit()
	await process_frame
	_check(not paused and not overlay.visible and not bool(editor.get("game_started")), "Restart button (click) restarts")
	editor.call("_on_add_pressed")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	editor.call("_toggle_pause")
	await process_frame
	(buttons[0] as Button).pressed.emit()
	await process_frame
	_check(not paused and not overlay.visible and bool(editor.get("game_started")), "Resume button (click) resumes")
	editor.call("_toggle_pause")
	await _send_ui_key(KEY_ESCAPE)
	_check(not paused and not overlay.visible, "ESC resumes Pause")
	editor.call("_toggle_pause")
	await process_frame
	var resume: Button = buttons[0] as Button
	var click_position: Vector2 = resume.get_global_rect().get_center()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = click_position
	click.pressed = true
	root.push_input(click, true)
	await process_frame
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	root.push_input(click, true)
	await process_frame
	_check(not paused and not overlay.visible, "Mouse click still executes Resume")
	root.remove_child(main)
	main.free()

func _send_ui_key(code: Key) -> void:
	var press: InputEventKey = _key(code)
	root.push_input(press, true)
	await process_frame
	var release: InputEventKey = press.duplicate() as InputEventKey
	release.pressed = false
	root.push_input(release, true)
	await process_frame

func _clear_navigation() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	var scenes: Array[PackedScene] = editor.get("stage_scenes") as Array[PackedScene]
	var fixture: GDScript = GDScript.new()
	fixture.source_code = (editor.get_script() as GDScript).source_code.replace("res://scripts/stage_progress.gd", "res://tests/ui_progress_fixture.gd")
	_check(fixture.reload() == OK, "Clear isolated save fixture parses")
	editor.set_script(fixture)
	editor.set("stage_scenes", scenes)
	root.add_child(main)
	current_scene = main
	await process_frame
	editor.call("_on_add_pressed")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	editor.call("clear_stage")
	await process_frame
	await process_frame
	var overlay: Control = editor.get("clear_overlay") as Control
	var retry: Button = editor.get("clear_retry_button") as Button
	var next: Button = editor.get("next_button") as Button
	var select: Button = editor.get("clear_stage_select_button") as Button
	var details: String = (editor.get("clear_details") as Label).text
	_check(overlay.visible and retry.focus_mode == Control.FOCUS_ALL and next.focus_mode == Control.FOCUS_ALL and select.focus_mode == Control.FOCUS_ALL, "Clear buttons take ← → Enter (user request 2026-10-18)")
	_check(next.visible and not next.disabled and overlay.find_children("*", "Button", true, false).size() == 3, "Clear keeps exactly the existing three actions")
	await _capture("clear-retry-focus")
	for code: Key in [KEY_H, KEY_G, KEY_E, KEY_P, KEY_ESCAPE, KEY_A]:
		await _send_ui_key(code)
	_check(overlay.visible and not bool(editor.get("help_mode")) and not paused and not bool(editor.call("is_play_active")), "Clear blocks Gameplay/Help/Pause shortcuts")
	_check((editor.get("clear_details") as Label).text == details and (editor.get("graphs") as Array).size() == 1, "Clear navigation preserves result and Graph data")
	_check(next.text == "다음 스테이지" and next.theme_type_variation == &"CoralButton" and retry.theme_type_variation != &"CoralButton", "Clear NEXT is the Coral main action (B9c)")
	await _send_ui_key(KEY_ENTER)
	await process_frame
	_check(int(editor.get("current_stage_index")) == 1 and not overlay.visible and not bool(editor.get("game_started")), "Enter loads the next Stage in EDIT (B9c)")
	editor.call("_on_add_pressed")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	editor.call("clear_stage")
	await process_frame
	await process_frame
	next.pressed.emit()
	await process_frame
	_check(int(editor.get("current_stage_index")) == 2 and not overlay.visible and not bool(editor.get("game_started")), "Next button (click) loads the next Stage in EDIT")
	editor.call("_on_add_pressed")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	editor.call("clear_stage")
	await process_frame
	retry.pressed.emit()
	await process_frame
	_check(not overlay.visible and not bool(editor.get("game_started")) and (editor.get("graphs") as Array).size() == 1, "Retry button (click) keeps Graphs and returns to EDIT")
	editor.call("load_stage", 15)
	editor.call("_on_add_pressed")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	editor.call("clear_stage")
	await process_frame
	await process_frame
	_check(not next.visible, "Final Stage hides Next")
	await _capture("clear-final-stage")
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.position = select.get_global_rect().get_center()
	click.pressed = true
	root.push_input(click, true)
	await process_frame
	click = click.duplicate() as InputEventMouseButton
	click.pressed = false
	root.push_input(click, true)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/stage_select.tscn", "Mouse Click keeps existing Stage Select transition")
	if current_scene != null:
		var remaining: Node = current_scene
		current_scene = null
		root.remove_child(remaining)
		remaining.free()

func _shortcuts() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 12)
	root.add_child(main)
	(main.get_node("Player") as Node).set_physics_process(false)
	await process_frame

	await process_frame
	# 2026-10-11 (user request): G add · E edit · D delete again, only in EDIT
	# with the formula window closed; plus edit / delete buttons on the add row.
	var bar_edit: Button = editor.get("bar_edit_button") as Button
	var bar_delete: Button = editor.get("bar_delete_button") as Button
	_check(bar_edit.disabled and bar_delete.disabled and bar_edit.get_parent() == (editor.get("add_button") as Node).get_parent(), "Edit / delete sit on the add row, disabled with no Graph")
	editor.call("_unhandled_input", _key(KEY_E))
	editor.call("_unhandled_input", _key(KEY_D))
	_check(not (editor.get("editor_panel") as Control).visible, "E / D do nothing without a Graph")
	editor.call("_unhandled_input", _key(KEY_G))
	_check((editor.get("editor_panel") as Control).visible, "G opens Add")
	(editor.get("formula_input") as LineEdit).text = "1"
	editor.call("_on_save_pressed")
	_check((editor.get("graphs") as Array).size() == 1 and not bar_edit.disabled and not bar_delete.disabled, "Saved Graph enables edit / delete")
	editor.call("_unhandled_input", _key(KEY_E))
	_check((editor.get("editor_panel") as Control).visible and bar_edit.disabled, "E edits the selected Graph (buttons off while open)")
	editor.call("_unhandled_input", _key(KEY_D))
	_check((editor.get("graphs") as Array).size() == 1, "D does nothing while the formula window is open")
	editor.call("_on_cancel_pressed")
	editor.call("_unhandled_input", _key(KEY_D))
	_check((editor.get("graphs") as Array).is_empty(), "D deletes the selected Graph")
	bar_edit.pressed.emit()
	_check(not (editor.get("editor_panel") as Control).visible, "Disabled state holds after delete")
	editor.call("_on_add_pressed")
	var input: LineEdit = editor.get("formula_input") as LineEdit
	_check(input.has_focus() and (editor.get("editor_panel") as Control).visible, "Add button opens the editor with formula focus")
	for code: Key in [KEY_G, KEY_E, KEY_P]:
		editor.call("_unhandled_input", _key(code))
	_check(not bool(editor.get("game_started")) and (editor.get("graphs") as Array).is_empty(), "Typing letters cannot create/edit/play")
	input.text = ""
	for character: String in "exp(x)+e".split(""):
		var event: InputEventKey = _key(KEY_E if character == "e" else (KEY_P if character == "p" else KEY_NONE))
		event.unicode = character.unicode_at(0)
		Input.parse_input_event(event)
		await process_frame
		event.pressed = false
		Input.parse_input_event(event)
	_check(input.text == "exp(x)+e" and not bool(editor.get("game_started")), "Actual text events keep exp(x) and e")
	input.text = "exp(x) + e"
	editor.call("_on_formula_text_changed", input.text)
	_check(bool(editor.get("formula_valid")), "exp(x) and e accepted")
	input.text_submitted.emit(input.text)
	_check(not (editor.get("editor_panel") as Control).visible, "Enter uses existing Apply")
	editor.call("_select_graph", 0)
	(editor.get("context_edit_button") as Button).pressed.emit()
	_check(input.has_focus() and (editor.get("editor_panel") as Control).visible, "Edit button opens selected graph")
	var domain: LineEdit = editor.get("domain_min_input") as LineEdit
	domain.grab_focus()
	editor.call("_unhandled_input", _key(KEY_P))
	_check(not bool(editor.get("game_started")), "Domain text focus blocks PLAY")
	editor.call("_on_cancel_pressed")
	editor.call("_unhandled_input", _key(KEY_P))
	_check(bool(editor.get("game_started")), "P uses existing PLAY")
	editor.call("_unhandled_input", _key(KEY_G))
	_check(not (editor.get("editor_panel") as Control).visible, "G unavailable in PLAY")
	_check((editor.get("add_button") as Button).text.contains("그래프 추가") and (editor.get("context_edit_button") as Button).text == "수정", "Korean button labels")
	# B9b: key guide follows the phase; empty slots add; the keypad types.
	_check((editor.get("key_guide_label") as Label).text.contains("아이템"), "PLAY key guide shows movement/items")
	editor.call("return_to_edit_mode")
	await process_frame
	_check((editor.get("key_guide_label") as Label).text.contains("P  실행"), "EDIT key guide shows P")
	var slot: Button = (editor.get("graph_list") as Node).get_node_or_null("EmptySlot1") as Button
	_check(slot != null and slot.focus_mode == Control.FOCUS_NONE, "Empty Graph slot B shown (mouse-only)")
	if slot != null:
		slot.pressed.emit()
	_check((editor.get("editor_panel") as Control).visible, "An empty slot click opens Add")
	input.text = "0"
	input.select_all()
	editor.call("_insert_formula_token", "x")
	_check(input.text == "x", "Keypad replaces the selected formula (Add opens with it selected)")
	input.select_all()
	editor.call("_insert_formula_token", "back")
	_check(input.text == "", "Keypad ⌫ deletes the selection")
	input.text = ""
	for token: String in ["sin()", "x", ")", "+", "1"]:
		editor.call("_insert_formula_token", token)
	_check(input.text == "sin(x)+1" and bool(editor.get("formula_valid")), "Keypad builds sin(x)+1 (\")\" steps over the auto-closed one)")
	var key_texts: Array[String] = []
	for key: Node in (editor.get("formula_keypad") as Node).get_children():
		key_texts.append((key as Button).text)
	_check(not key_texts.has("◀") and not key_texts.has("▶") and key_texts.size() == 28, "No caret keys on the keypad (B9e)")
	# B9e: after clicking an x range box the keypad types numbers there.
	var domain_toggle: CheckBox = editor.get("domain_toggle") as CheckBox
	domain_toggle.button_pressed = true
	var domain_min: LineEdit = editor.get("domain_min_input") as LineEdit
	domain_min.grab_focus()
	domain_min.text = ""
	for token: String in ["-", "2", "x", "sin()", ".", "5"]:
		editor.call("_insert_formula_token", token)
	_check(domain_min.text == "-2.5" and input.text == "sin(x)+1", "Keypad types numbers into the x range box only")
	input.grab_focus()
	domain_toggle.button_pressed = false
	editor.call("_insert_formula_token", "back")
	editor.call("_insert_formula_token", "clear")
	_check(input.text == "", "Keypad ⌫ and C")
	editor.call("_on_cancel_pressed")
	root.remove_child(main)
	main.free()
	await process_frame
func _help() -> void:
	# B9g: H opens/closes the key guide (all keys); formula help is its own box
	# beside the formula editor; the right panel help is no longer used.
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
	var guide: Label = editor.get("key_guide_label") as Label
	var formula_help: Control = editor.get("formula_help") as Control
	var context: Control = editor.get("context_normal_box") as Control
	_check(bool(editor.get("key_guide_open")) and guide.text.contains("P  실행") and guide.text.contains("H  키 설명 닫기"), "Key guide open by default (EDIT keys)")
	for repeat: int in range(3):
		editor.call("_unhandled_input", _key(KEY_H))
		await process_frame
		_check(guide.text == "H  키 설명" and not help.visible and context.visible, "H closes the key guide to a tag")
		_check(map.get_global_rect() == map_rect, "EDIT H keeps map size")
		editor.call("_unhandled_input", _key(KEY_H))
		_check(guide.text.contains("P  실행") and not help.visible, "H opens the key guide again")
	(editor.get("add_button") as Button).pressed.emit()
	await process_frame
	var formula: LineEdit = editor.get("formula_input") as LineEdit
	var help_text: String = ""
	for label: Node in formula_help.find_children("*", "Label", true, false):
		help_text += (label as Label).text + "
"
	_check(formula_help.visible and context.visible and not help.visible and formula.has_focus(), "Add shows the formula help box beside the editor")
	_check(help_text.contains("exp(x)") and help_text.contains("e 지수함수") and help_text.contains("log(x)") and help_text.contains("자연로그"), "Formula help explains each function")
	_check(root.get_visible_rect().encloses(formula_help.get_global_rect()) and not formula_help.get_global_rect().intersects((editor.get("editor_panel") as Control).get_global_rect()) and not formula_help.get_global_rect().intersects((editor.get("mini_hud") as Control).get_global_rect()), "Formula help fits the free bottom-right corner")
	await _capture("add-formula-help")
	var add_map_rect: Rect2 = map.get_global_rect()
	await _send(KEY_H, "h".unicode_at(0))
	_check(guide.text == "H  키 설명" and formula.text == "0" and map.get_global_rect() == add_map_rect and formula_help.visible, "Add H toggles the key guide without typing")
	await _send(KEY_H, "h".unicode_at(0))
	editor.call("_on_cancel_pressed")
	await process_frame
	_check(not formula_help.visible and context.visible and (editor.get("graphs") as Array).is_empty(), "Cancel hides the formula help")
	editor.call("_on_add_pressed")
	formula.text = "0"
	editor.call("_on_save_pressed")
	await process_frame
	_check(not formula_help.visible and (editor.get("graphs") as Array).size() == 1, "Confirm hides the formula help")
	editor.call("_edit_selected_graph")
	await process_frame
	_check(formula_help.visible and context.visible, "Edit shows the formula help too")
	editor.call("_on_cancel_pressed")
	editor.call("_on_start_pressed")
	await process_frame
	map_rect = map.get_global_rect()
	_check(guide.text.contains("1 2 3 4  아이템") and guide.text.contains("R  편집으로") and not formula_help.visible, "PLAY key guide lists the PLAY keys")
	var status: String = (editor.get("stage_rules_label") as Label).text + (editor.get("context_status_label") as Label).text + (editor.get("stage_hint_label") as Label).text
	_check(status.contains("코인") and status.contains("점수") and status.contains("중력") and not status.contains("R  편집") and not status.contains("목표"), "PLAY status: Coins, Graphs, Score, Gravity only")
	editor.call("_unhandled_input", _key(KEY_H))
	await process_frame
	_check(guide.text == "H  키 설명" and map.get_global_rect() == map_rect, "PLAY H closes the key guide, map unchanged")
	editor.call("collect_math_item", &"integrate")
	editor.call("_open_item_targets", &"integrate")
	editor.call("_unhandled_input", _key(KEY_H))
	_check(guide.text == "H  키 설명", "Item workspace reserves H")
	editor.call("_cancel_calculus_workspace")
	editor.call("_finish_return_to_edit")
	await process_frame
	_check(guide.text == "H  키 설명", "Closed key guide stays closed back in EDIT")
	editor.call("toggle_help")
	_check(guide.text.contains("P  실행"), "R returns EDIT keys")
	root.remove_child(main)
	main.free()
	await process_frame

func _derivatives() -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	for source: String in ["7", "3x^3+2x-5", "x*sin(x)", "sin(2x)", "sin(x^2)", "cos(3x+1)", "exp(-x^2)", "tan(2x)", "log(x+3)", "sqrt(x+4)", "abs(x-1)", "(x+2)^0.5"]: # T6: abs, real powers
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
	for source: String in ["x^x", "2^x", "x^sin(x)"]: # abs(x) is supported since T6.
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

func _send(code: Key, unicode_value: int = 0) -> void:
	var press: InputEventKey = _key(code)
	press.unicode = unicode_value
	Input.parse_input_event(press)
	await process_frame
	var release: InputEventKey = _key(code)
	release.pressed = false
	release.unicode = unicode_value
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
	(editor.get("add_button") as Button).pressed.emit()
	await process_frame
	var input: LineEdit = editor.get("formula_input") as LineEdit
	_check(input.has_focus(), "Add button opens formula input")
	input.text = "sin(2x)"
	input.text_changed.emit(input.text)
	input.text_submitted.emit(input.text)
	editor.call("_select_graph", 0)
	(editor.get("context_edit_button") as Button).pressed.emit()
	await process_frame
	_check((editor.get("editor_panel") as Control).visible and input.text == "sin(2x)", "Edit button edits selected graph")
	input.text_submitted.emit(input.text)
	var initial_graph: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
	initial_graph.set_domain(true, -2, 2)
	await _send(KEY_H)
	_check((editor.get("key_guide_label") as Label).text == "H  키 설명", "Integrated EDIT H closes the key guide")
	await _capture("edit-help")
	await _send(KEY_H)
	await _send(KEY_P)
	_check(bool(editor.get("game_started")), "Actual P starts PLAY")
	for tick: int in range(12): await physics_frame
	var start: Vector2 = player.position
	Input.action_press("adv_right")
	for tick: int in range(5): await physics_frame
	Input.action_release("adv_right")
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
	await _send(KEY_1) # First item slot (1 2 3 4 since 2026-10-18).
	await _capture("derivative-preview")
	await _send(KEY_ENTER)
	await process_frame
	var graph: GraphPlatform = (editor.get("graphs") as Array)[0] as GraphPlatform
	_check(graph.formula.contains("cos") and not paused, "Integrated derivative applied")
	await _send(KEY_1) # First item slot (1 2 3 4 since 2026-10-18).
	await _send(KEY_ENTER)
	var constant: LineEdit = editor.get("integration_constant_input") as LineEdit
	constant.text = "2"
	constant.text_changed.emit("2")
	await _capture("integral-constant")
	await _send(KEY_ENTER)
	_check(graph.formula.contains("sin") and not paused, "Integrated integral + C applied")
	await _send(KEY_1) # First item slot (1 2 3 4 since 2026-10-18).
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
	_check((editor.get("key_guide_label") as Label).text == "H  키 설명", "Death then H closes the key guide")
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
		_check(bool(editor.get("stage_13_ui").get("active")) and not main.find_children("WorldVisual", "", true, false).is_empty(), "Stage %d shared UI/World Visual" % (index+1))
		_check(float(player.get("death_margin_pixels")) == 3*stage.data.pixels_per_unit, "Legacy shared death margin: %d" % (index+1))
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = "0"
		editor.call("_on_save_pressed")
		editor.call("_on_start_pressed")
		for tick: int in range(12): await physics_frame
		_check(player.is_on_floor(), "Legacy normal floor: %d" % (index+1))
		var start_x: float = player.position.x
		Input.action_press("adv_right")
		for tick: int in range(5): await physics_frame
		Input.action_release("adv_right")
		_check(player.position.x > start_x+10, "Legacy actual movement: %d" % (index+1))
		Input.action_press("jump")
		await physics_frame
		await physics_frame
		Input.action_release("jump")
		_check(player.velocity.dot(player.up_direction) > 350, "Legacy actual jump: %d" % (index+1))
		root.remove_child(main)
		main.free()
		await process_frame
