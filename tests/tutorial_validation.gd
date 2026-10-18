extends SceneTree
## Tutorial T1 (2026-10-11): tutorial-only functions, the Home corner entry,
## step cards, the free graph (rows, errors, zoom/pan) and ESC navigation.
## `--render-ui` saves screenshots to .godot/.

var failures: Array[String] = []
var render_ui: bool = false


func _init() -> void:
	render_ui = "--render-ui" in OS.get_cmdline_user_args()
	_run.call_deferred()


func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.physical_keycode = code
	root.push_input(event, true)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)


func _capture(name: String) -> void:
	if not render_ui:
		return
	for size: Vector2i in [Vector2i(1900, 960), Vector2i(1280, 720)]:
		root.size = size
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/tutorial-%s-%d.png" % [name, size.x])
	root.size = Vector2i(1900, 960)


func _run() -> void:
	_parser_checks()
	await _home_entry()
	await _tutorial_flow()
	await _practice_flow()
	await _t3_flow()
	for failure: String in failures:
		push_error(failure)
	print("TUTORIAL VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)


func _parser_checks() -> void:
	var base: MathFormula = MathFormula.new()
	_check(not base.compile("ln(x)") and not base.compile("floor(x)") and base.compile("sin(x)+log(x)"), "Puzzle/Adventure parser keeps the base functions only")
	var cases: Array[Array] = [
		["ln(e)", 0.0, 1.0], ["log10(x)", 100.0, 2.0], ["asin(x)", 1.0, PI / 2.0], ["acos(x)", 1.0, 0.0],
		["atan(x)", 1.0, PI / 4.0], ["floor(x)", 1.7, 1.0], ["ceil(x)", 1.2, 2.0], ["round(x)", 2.5, 3.0],
		["sign(x)", -3.0, -1.0], ["cbrt(x)", -8.0, -2.0], ["sec(x)", 0.0, 1.0], ["csc(x)", PI / 2.0, 1.0],
		["cot(x)", PI / 4.0, 1.0], ["2log10(x)+1", 10.0, 3.0],
		["log10 (x)", 100.0, 2.0], ["log10	(x)", 100.0, 2.0], # Codex review T1: spaces / tabs.
	]
	for entry: Array in cases:
		var formula: MathFormula = MathFormula.new()
		formula.allow_extended = true
		var ok: bool = formula.compile(String(entry[0]))
		_check(ok and is_equal_approx(formula.evaluate(float(entry[1])), float(entry[2])), "Tutorial function %s(%s) = %s" % entry)
	var outside: MathFormula = MathFormula.new()
	outside.allow_extended = true
	_check(outside.compile("asin(x)") and is_nan(outside.evaluate(2.0)) and outside.compile("ln(x)") and is_nan(outside.evaluate(-1.0)), "Outside the domain gives a gap, not a value")
	# Codex review T1: steps and poles break the line; steep but continuous curves do not.
	var canvas_script: GDScript = preload("res://scripts/tutorial_graph_canvas.gd")
	var step: MathFormula = MathFormula.new()
	step.allow_extended = true
	step.compile("floor(x)")
	var steep: MathFormula = MathFormula.new()
	steep.compile("50x")
	var pole: MathFormula = MathFormula.new()
	pole.compile("tan(x)")
	_check(canvas_script.is_jump(step, 0.98, 1.02, 50.0) and not canvas_script.is_jump(step, 1.2, 1.24, 50.0), "floor(x): a jump at 1, none between integers")
	_check(not canvas_script.is_jump(steep, 0.98, 1.02, 50.0), "A steep continuous line is not a jump")
	_check(canvas_script.is_jump(pole, PI / 2.0 - 0.02, PI / 2.0 + 0.02, 50.0), "tan(x) pole is a jump")


func _home_entry() -> void:
	var home: Control = (load("res://scenes/home.tscn") as PackedScene).instantiate() as Control
	root.add_child(home)
	current_scene = home
	await process_frame
	await process_frame
	var button: Button = home.get_node_or_null("TutorialButton") as Button
	_check(button != null and button.focus_mode == Control.FOCUS_NONE and root.get_visible_rect().encloses(button.get_global_rect()), "Home corner button (mouse only, on screen)")
	if button != null:
		_check(button.get_global_rect().position.x > root.get_visible_rect().size.x * 0.7 and button.get_global_rect().position.y > root.get_visible_rect().size.y * 0.8, "Tutorial button sits in the bottom-right corner")
		_check(button.get_index() < (home.get_node("QuitOverlay") as Node).get_index(), "Overlays draw over the tutorial button")
		_check(button.text == "튜토리얼" and (button.get_theme_stylebox("normal") as StyleBoxFlat).bg_color.is_equal_approx(Color("edc76b")), "Named 튜토리얼, in its own yellow")
		await _capture("home")
		button.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/tutorial.tscn", "Corner button opens the tutorial")


func _tutorial_flow() -> void:
	var tutorial: Control = current_scene as Control
	if tutorial == null:
		return
	var steps: GDScript = preload("res://scripts/tutorial_steps.gd")
	_check((tutorial.get("cards") as Array).size() == 13 and steps.STEPS[0]["id"] == "free", "13 step cards: free graph + 10 basic + 2 applied")
	_check(not (tutorial.get("start_button") as Button).disabled, "Free graph card can start")
	await _capture("select")
	for press: int in range(3):
		_key(KEY_RIGHT)
	await process_frame
	_check(int(tutorial.get("selected")) == 3 and not (tutorial.get("start_button") as Button).disabled, "→ selects later cards; every step is built and can start (T3)")
	for press: int in range(3):
		_key(KEY_LEFT)
	await process_frame
	var hold: InputEventKey = InputEventKey.new()
	hold.pressed = true
	hold.keycode = KEY_RIGHT
	root.push_input(hold, true)
	for frame: int in range(12):
		await process_frame
	var after_tap: int = int(tutorial.get("selected"))
	var started: int = Time.get_ticks_msec()
	while Time.get_ticks_msec() - started < 700:
		await process_frame
	var after_hold: int = int(tutorial.get("selected"))
	hold = hold.duplicate() as InputEventKey
	hold.pressed = false
	root.push_input(hold, true)
	await process_frame
	var settled: int = int(tutorial.get("selected"))
	for frame: int in range(20):
		await process_frame
	_check(after_tap == 1 and after_hold >= 4 and int(tutorial.get("selected")) == settled, "Holding → moves one card, pauses, then runs on; release stops (%d → %d)" % [after_tap, after_hold])
	tutorial.call("_select", 0)
	_key(KEY_ENTER)
	await process_frame
	var view: Control = tutorial.get("step_view") as Control
	_check(view != null and not (tutorial.get("select_view") as Control).visible, "Enter starts the free graph")
	if view == null:
		return
	await process_frame
	var rows: Array = view.get("rows") as Array
	var canvas: Control = view.get("canvas") as Control
	_check(rows.size() == 2 and (canvas.get("curves") as Array).size() == 2 and (canvas.get("curves") as Array)[0]["formula"] != null, "Starts with sin(x) drawn and one empty line")
	var second: LineEdit = rows[1]["input"] as LineEdit
	second.text = "floor(x) + sec(x"
	second.text_changed.emit(second.text)
	_check((rows[1]["error"] as Label).visible and (canvas.get("curves") as Array)[1]["formula"] == null, "A broken formula shows its error and draws nothing")
	second.text = "cbrt(x) + ln(x)"
	second.text_changed.emit(second.text)
	_check(not (rows[1]["error"] as Label).visible and (canvas.get("curves") as Array)[1]["formula"] != null, "Tutorial functions draw in the free graph")
	var add: Button = view.get("add_button") as Button
	for index: int in range(6):
		add.pressed.emit()
	_check(rows.size() == 6 and add.disabled, "At most six formulas")
	(rows[0]["swatch"] as Button).pressed.emit()
	_check(not bool((canvas.get("curves") as Array)[0]["visible"]), "Color swatch hides a curve")
	(rows[0]["swatch"] as Button).pressed.emit()
	# Zoom keeps the math point under the pointer; drag pans.
	var at: Vector2 = canvas.size * Vector2(0.7, 0.3)
	var before: Vector2 = canvas.call("screen_to_math", at)
	var wheel: InputEventMouseButton = InputEventMouseButton.new()
	wheel.button_index = MOUSE_BUTTON_WHEEL_UP
	wheel.pressed = true
	wheel.position = at
	canvas.call("_gui_input", wheel)
	var after: Vector2 = canvas.call("screen_to_math", at)
	_check(float(canvas.get("unit")) > 50.0 and before.distance_to(after) < 0.001, "Wheel zooms in around the pointer")
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = Vector2(400, 300)
	canvas.call("_gui_input", press)
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = Vector2(500, 300)
	canvas.call("_gui_input", motion)
	press.pressed = false
	canvas.call("_gui_input", press)
	_check((canvas.get("center") as Vector2).x < before.x - 0.5 or (canvas.get("center") as Vector2).x < 0.0, "Dragging right moves the view left")
	_check(is_equal_approx(canvas.call("nice_step", 50.0), 2.0) and is_equal_approx(canvas.call("nice_step", 400.0), 0.2) and is_equal_approx(canvas.call("nice_step", 5.0), 20.0), "Grid steps 1·2·5 × 10^k")
	canvas.call("reset_view")
	_check(is_equal_approx(float(canvas.get("unit")), 50.0) and (canvas.get("center") as Vector2) == Vector2.ZERO, "처음 화면 resets the view")
	(rows[2]["input"] as LineEdit).text = "tan(x)"
	(rows[2]["input"] as LineEdit).text_changed.emit("tan(x)")
	(rows[3]["input"] as LineEdit).text = "x^2/4 - 2"
	(rows[3]["input"] as LineEdit).text_changed.emit("x^2/4 - 2")
	(rows[4]["input"] as LineEdit).text = "floor(x)"
	(rows[4]["input"] as LineEdit).text_changed.emit("floor(x)")
	await _capture("free")
	(rows[1]["input"] as LineEdit).grab_focus()
	var menu: Control = tutorial.get("menu") as Control
	_key(KEY_ESCAPE)
	await process_frame
	_check(menu.visible and tutorial.get("step_view") != null and root.gui_get_focus_owner() == menu.find_child("ResumeButton", true, false), "ESC (even from a formula line) opens the menu, focus on 계속하기 (↑ ↓ Enter, 2026-10-18)")
	await _capture("menu")
	var menu_texts: Array[String] = []
	for button: Node in menu.find_children("*", "Button", true, false):
		menu_texts.append((button as Button).text)
	_check(menu_texts == ["계속하기", "설정", "튜토리얼 선택"] and (menu.find_child("BackButton", true, false) as Button).size.x >= 280.0, "Free graph menu = practice pause look (계속하기 · 설정 · 튜토리얼 선택)")
	(menu.find_child("AudioSettingsButton", true, false) as Button).pressed.emit()
	await process_frame
	var audio: Control = tutorial.get("audio_settings") as Control
	_check(audio.visible and not menu.visible, "설정 opens from the free graph menu")
	_key(KEY_ESCAPE)
	await process_frame
	_check(not audio.visible and menu.visible and tutorial.get("step_view") != null, "ESC in 설정 returns to the menu")
	_key(KEY_ESCAPE)
	await process_frame
	_check(not menu.visible and tutorial.get("step_view") != null, "ESC again = 계속하기")
	_key(KEY_ESCAPE)
	(menu.find_child("BackButton", true, false) as Button).pressed.emit()
	await process_frame
	await process_frame
	_check(not menu.visible and tutorial.get("step_view") == null and (tutorial.get("select_view") as Control).visible, "단계 선택으로 returns to the cards")
	_key(KEY_ESCAPE)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/home.tscn", "ESC on the cards returns Home")


## T2: practice steps run in the puzzle editor with pass points, a function
## restriction, the lesson text, tutorial-only clear and progress, and return.
func _practice_flow() -> void:
	var progress: GDScript = preload("res://scripts/tutorial_progress.gd")
	var fixture: String = "res://.godot/tutorial-progress-fixture.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
	progress.use_save_path(fixture)
	for node: Node in root.get_children():
		if node is Control or node.scene_file_path.ends_with(".tscn"):
			node.queue_free() # Home left from the first part.
	await process_frame
	var tutorial: Control = (load("res://scenes/tutorial.tscn") as PackedScene).instantiate() as Control
	root.add_child(tutorial)
	current_scene = tutorial
	await process_frame
	tutorial.call("_select", 1)
	tutorial.call("_start_selected")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/main.tscn", "Practice step opens in the puzzle editor")
	var editor: Node = current_scene.get_node("GraphEditor")
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	_check(stage.data.is_tutorial() and stage.data.tutorial_id == "constant" and stage.get_node_or_null("PassPoints") != null and stage.get_node_or_null("Lesson") != null, "Constant step: pass points and lesson on the map")
	_check(not (editor.get("star_goal_label") as Control).visible and not (editor.get("coin_hud_label") as Control).visible, "No stars or coins in practice")
	var input: LineEdit = editor.get("formula_input") as LineEdit
	editor.call("_on_add_pressed")
	input.text = "x"
	editor.call("_on_formula_text_changed", "x")
	_check(not bool(editor.get("formula_valid")) and (editor.get("formula_error") as Label).text.contains("x 없이"), "Constant step refuses x")
	input.text = "2"
	editor.call("_on_formula_text_changed", "2")
	editor.call("_on_save_pressed")
	editor.call("_update_pass_points")
	editor.call("_on_start_pressed")
	var warning: Label = editor.get("pass_warning_label") as Label
	_check(not bool(editor.get("game_started")) and warning.visible and warning.text.begins_with("통과 점") and warning.text.contains("0 / 3") and warning.get_theme_color("font_color") == Color("d23c3c") and int(editor.call("_passed_count")) == 0, "PLAY waits until every pass point is passed (red line above 실행)")
	await _capture("practice-warning")
	editor.call("_on_edit_pressed", 0)
	input.text = "3"
	editor.call("_on_formula_text_changed", "3")
	editor.call("_update_pass_points")
	_check(int(editor.call("_passed_count")) == 3 and not warning.visible, "Typing y = 3 turns all three points green (live) and hides the red line")
	editor.call("_on_save_pressed")
	await _capture("practice-edit")
	_check((editor.get("add_button") as Button).text.ends_with("그래프 추가  G") and (editor.get("bar_edit_button") as Button).text == "수정  E" and (editor.get("bar_delete_button") as Button).text == "삭제  D", "Edit row buttons show their keys (G / E / D)")
	editor.call("_on_start_pressed")
	_check(bool(editor.get("game_started")), "All points passed: PLAY starts")
	await _walk_to_clear(editor)
	_check(bool(editor.get("stage_cleared")) and (editor.get("clear_title") as Label).text.contains("상수 함수") and (editor.get("clear_stars") as Label).text.is_empty(), "Walking y = 3 clears the constant step (no stars)")
	_check(progress.cleared_steps().has("constant"), "Tutorial progress records the step (own file)")
	_check((editor.get("next_button") as Button).text == "다음 연습" and (editor.get("clear_stage_select_button") as Button).text == "튜토리얼 선택" and (editor.get("pause_select_button") as Button).text == "튜토리얼 선택", "Tutorial wording: 다음 연습 · 튜토리얼 선택")
	await _capture("practice-clear")
	editor.call("_on_next_pressed")
	await process_frame
	await process_frame
	stage = editor.get("current_stage") as EscapeStage
	_check(stage.data.tutorial_id == "linear", "다음 → the linear step")
	editor.call("_on_add_pressed")
	input.text = "sin(x)"
	editor.call("_on_formula_text_changed", "sin(x)")
	_check(not bool(editor.get("formula_valid")) and (editor.get("formula_error") as Label).text.contains("함수"), "Linear step refuses functions")
	input.text = "0.25x"
	editor.call("_on_formula_text_changed", "0.25x")
	editor.call("_on_save_pressed")
	editor.call("_on_start_pressed")
	_check(bool(editor.get("game_started")), "y = 0.25x passes the linear points")
	await _walk_to_clear(editor)
	_check(bool(editor.get("stage_cleared")), "Walking y = 0.25x clears the linear step (5px ledge stepped)")
	editor.call("_on_stage_select_pressed")
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/tutorial.tscn" and int(current_scene.get("selected")) == 2, "스테이지 선택 returns to the tutorial cards on this step")
	var card_state: Label = (current_scene.get("cards") as Array)[1].find_child("State", true, false) as Label
	_check(card_state != null and card_state.text == "클리어", "Cleared card shows 클리어")
	progress.use_save_path(progress.SAVE_PATH)


func _walk_to_clear(editor: Node, ticks: int = 600) -> void:
	Input.action_press("adv_right")
	for tick: int in range(ticks):
		await physics_frame
		if bool(editor.get("stage_cleared")):
			break
	Input.action_release("adv_right")
	await process_frame
	await process_frame


## T3 (2026-10-11): each of the ten remaining steps refuses another family,
## draws its hint example through the hint button path, passes every point and
## is walked to the exit (holding right only). Lesson lines break at spaces only.
func _t3_flow() -> void:
	var progress: GDScript = preload("res://scripts/tutorial_progress.gd")
	var fixture: String = "res://.godot/tutorial-progress-fixture.cfg"
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fixture))
	progress.use_save_path(fixture)
	for node: Node in root.get_children():
		if node is Control or node.scene_file_path.ends_with(".tscn"):
			node.queue_free()
	await process_frame
	var tutorial: Control = (load("res://scenes/tutorial.tscn") as PackedScene).instantiate() as Control
	root.add_child(tutorial)
	current_scene = tutorial
	await process_frame
	tutorial.call("_select", 3)
	tutorial.call("_start_selected")
	await process_frame
	await process_frame
	var editor: Node = current_scene.get_node("GraphEditor")
	var input: LineEdit = editor.get("formula_input") as LineEdit
	var refused: Dictionary = {"quadratic": "sqrt(x)", "abs": "sin(x)", "sqrt": "abs(x)", "exp": "log(x)", "log": "exp(x)",
		"sin": "cos(x)", "cos": "sin(x)", "tan": "sin(x)", "domain": "sin(x)"}
	for id: String in ["quadratic", "abs", "sqrt", "exp", "log", "sin", "cos", "tan", "shift", "domain"]:
		var stage: EscapeStage = editor.get("current_stage") as EscapeStage
		var data: StageData = stage.data
		_check(data.tutorial_id == id, "T3 order: %s (got %s)" % [id, data.tutorial_id])
		var lesson: Label = stage.get_node_or_null("Lesson") as Label
		var source: String = data.lesson_title + " " + data.lesson.replace("
", " ")
		_check(lesson != null and lesson.text.replace("
", " ") == source and lesson.text.split("
").size() >= data.lesson.split("
").size() + 1, "%s lesson breaks only at spaces" % id)
		if refused.has(id):
			editor.call("_on_add_pressed")
			input.text = String(refused[id])
			editor.call("_on_formula_text_changed", input.text)
			_check(not bool(editor.get("formula_valid")), "%s step refuses %s" % [id, refused[id]])
			editor.call("_on_cancel_pressed")
		if id == "domain": # Full-range lines block each other: x 범위 is needed.
			for formula: String in ["0.5x", "4"]:
				editor.call("_on_add_pressed")
				input.text = formula
				editor.call("_on_formula_text_changed", formula)
				editor.call("_on_save_pressed")
			editor.call("_update_pass_points")
			editor.call("_on_start_pressed")
			_check(bool(editor.get("game_started")), "domain: uncut lines still pass the points")
			await _walk_to_clear(editor, 420)
			_check(not bool(editor.get("stage_cleared")), "domain: uncut lines block the walk")
			editor.call("return_to_edit_mode")
			await process_frame
		for example: int in range(data.hint_graphs.size()): # Each example button, slot by slot.
			editor.call("_apply_hint_graph", example)
		editor.call("_update_pass_points")
		_check(int(editor.call("_passed_count")) == data.pass_points.size(), "%s hint example passes every point (%d / %d)" % [id, int(editor.call("_passed_count")), data.pass_points.size()])
		await _capture("t3-" + id)
		editor.call("_on_start_pressed")
		_check(bool(editor.get("game_started")), "%s: PLAY starts" % id)
		await _walk_to_clear(editor, 900)
		_check(bool(editor.get("stage_cleared")), "%s: walking right reaches the exit" % id)
		if id != "domain":
			editor.call("_on_next_pressed")
			await process_frame
			await process_frame
	_check(progress.cleared_steps().size() == 10, "T3: ten steps recorded")
	var lesson_font: Font = (editor.get("current_stage") as EscapeStage).get_node("Lesson").get_theme_font("font")
	var wrapped: String = String(editor.call("_wrap_at_spaces", "음수면 내려가요 기울기 a만큼 변해요", lesson_font, 22, 150.0))
	_check(wrapped.split("
").size() >= 2 and wrapped.replace("
", " ") == "음수면 내려가요 기울기 a만큼 변해요", "Long lesson lines wrap at spaces, never inside a word")
	progress.use_save_path(progress.SAVE_PATH)
