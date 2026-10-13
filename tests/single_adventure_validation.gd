extends SceneTree
## Single Adventure SA0 (2026-10-13): Home → 모험 모드 → world / stage cards,
## falling back to the zone start, editing at a pencil (frozen editor, whole
## zone shown), walking a confirmed Graph to a flag and the next zone, the
## Backspace window, a death keeping the Graph, the exit saving the clear,
## wheel zoom and the developer stage. `--render-ui` saves captures to .godot/.

const PROGRESS: GDScript = preload("res://scripts/single_adventure_progress.gd")
const FIXTURE: String = "res://.godot/single-adventure-progress-fixture.cfg"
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


func _wheel(button: MouseButton) -> void:
	var event: InputEventMouseButton = InputEventMouseButton.new()
	event.button_index = button
	event.pressed = true
	event.position = Vector2(400, 300)
	root.push_input(event, true)


func _capture(name: String) -> void:
	if not render_ui:
		return
	for size: Vector2i in [Vector2i(1900, 960), Vector2i(1280, 720)]:
		root.size = size
		await process_frame
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/single-adventure-%s-%d.png" % [name, size.x])
	root.size = Vector2i(1900, 960)


func _frames(count: int) -> void:
	for frame: int in range(count):
		await physics_frame


## Holds → until the condition holds (or the tick budget runs out).
func _walk_until(condition: Callable, ticks: int) -> void:
	Input.action_press("adv_right")
	for tick: int in range(ticks):
		await physics_frame
		if condition.call():
			break
	Input.action_release("adv_right")
	await physics_frame


func _run() -> void:
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FIXTURE))
	PROGRESS.use_save_path(FIXTURE)
	PROGRESS.set_dev_mode(false)
	PROGRESS.remember(0, "")
	root.size = Vector2i(1900, 960)
	await _home_entry()
	await _select_flow()
	await _stage_flow()
	await _dev_stage()
	PROGRESS.use_save_path(PROGRESS.SAVE_PATH)
	PROGRESS.set_dev_mode(false)
	for failure: String in failures:
		push_error(failure)
	print("SINGLE ADVENTURE VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)


func _home_entry() -> void:
	change_scene_to_file("res://scenes/home.tscn")
	await process_frame
	await process_frame
	var home: Node = current_scene
	home.call("_on_start_button_pressed")
	await process_frame
	var puzzle: Button = home.get("puzzle_button") as Button
	var adventure: Button = home.get("adventure_button") as Button
	_check(adventure != null and adventure.text == "모험 모드" and adventure.get_parent() == puzzle.get_parent() and adventure.get_index() == puzzle.get_index() + 1, "Single mode window: 퍼즐 모드 · 모험 모드 · 뒤로")
	_check(puzzle.focus_neighbor_right == puzzle.get_path_to(adventure), "Arrow focus moves 퍼즐 → 모험")
	await _capture("home-mode")
	adventure.pressed.emit()
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/single_adventure_select.tscn", "모험 모드 opens the Single Adventure select")


func _select_flow() -> void:
	var select: Control = current_scene as Control
	var cards: Array = select.get("cards")
	_check(cards.size() == 2 and int(select.get("world_id")) == 0, "World cards: 월드 1, 월드 2 (no developer card yet)")
	_check(not bool((cards[1] as Button).get_meta("open")), "월드 2 is not open yet")
	await _capture("worlds")
	(select.find_child("DevSwitch", true, false) as CheckButton).button_pressed = true
	await process_frame
	cards = select.get("cards")
	_check(cards.size() == 3 and String(select.get("card_ids")[2]) == "dev", "Developer mode shows 개발자 스테이지")
	(select.find_child("DevSwitch", true, false) as CheckButton).button_pressed = false
	await process_frame
	_key(KEY_ENTER) # 월드 1
	await process_frame
	cards = select.get("cards")
	_check(int(select.get("world_id")) == 1 and cards.size() == 1 and String(select.get("card_ids")[0]) == "1-1", "월드 1 lists its stages")
	await _capture("stages")
	_key(KEY_ESCAPE)
	await process_frame
	_check(int(select.get("world_id")) == 0, "ESC: stages → worlds")
	_key(KEY_ENTER)
	await process_frame
	_key(KEY_ENTER) # Stage 1-1
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/single_adventure_stage.tscn", "Enter starts the stage")


func _stage_flow() -> void:
	var stage: Control = current_scene as Control
	await _frames(2)
	var player: CharacterBody2D = stage.get("player")
	var guide: String = ((stage.get("key_guide") as PanelContainer).get_child(0) as Label).text
	_check(player != null and String(stage.get("stage_id")) == "1-1" and int(stage.get("zone_index")) == 0, "Stage 1-1 zone 1 with one player")
	_check(not guide.contains("A S D F") and guide.contains("Backspace") and guide.contains("G  편집점"), "Key guide: no item slots, Backspace and G")
	_check((stage.get("zone_label") as Label).text.contains("구역 1 / 2") and (stage.get("flag_label") as Label).text == "깃발 0 / 1", "HUD: zone and flag count")
	# No Graph yet: walking off the start floor falls into the gap.
	await _walk_until(func() -> bool: return int(stage.get("deaths")) > 0, 400)
	await _frames(3)
	player = stage.get("player")
	_check(int(stage.get("deaths")) == 1 and player.position.distance_to(stage.get("spawn_position")) < 60.0, "Falling returns to the zone start")
	# Edit at the pencil: frozen editor, whole zone shown, the world keeps going.
	player.position = Vector2(830, 600)
	await _frames(4)
	_check(String(stage.call("_standing_point")) == "1-1/a", "Standing on the pencil")
	_key(KEY_G)
	await process_frame
	var window: Control = stage.get("edit_window")
	_check(window.visible and String(stage.get("editing_point")) == "1-1/a" and bool(stage.get("_overview")), "G opens the edit window and shows the whole zone")
	var before: Vector2 = player.position
	(window.get("formula_input") as LineEdit).text = "0.15x"
	window.call("_on_text_changed", "0.15x")
	await _frames(10)
	_check(player.position.distance_to(before) < 1.0 and (stage.get("edit_previews") as Dictionary)["1-1/a"].visible, "The editor stays still; the preview follows the draft")
	await _capture("edit")
	window.call("try_confirm")
	await process_frame
	var graph: GraphPlatform = (stage.get("edit_graphs") as Dictionary)["1-1/a"]
	_check(not window.visible and graph.visible and graph.formula == "0.15x" and not bool(stage.get("_overview")), "Confirm: the Graph becomes terrain, the camera follows again")
	await _walk_until(func() -> bool: return int(stage.get("active_flag")) == 0, 600)
	_check(int(stage.get("active_flag")) == 0 and (stage.get("flag_label") as Label).text == "깃발 1 / 1", "Walking the Graph reaches the flag")
	await _capture("flag")
	# Backspace window: ESC cancels, Backspace twice goes back to the flag.
	player = stage.get("player")
	var flag_spot: Vector2 = player.position
	player.position.x -= 200
	await _frames(2)
	_key(KEY_BACKSPACE)
	await process_frame
	var dialog: Control = stage.get("back_dialog")
	_check(dialog.visible, "Backspace opens the confirm window")
	await _capture("back-dialog")
	_key(KEY_ESCAPE)
	await process_frame
	_check(not dialog.visible and not (stage.get("menu") as Control).visible, "ESC cancels it (no menu)")
	_key(KEY_BACKSPACE)
	await process_frame
	_key(KEY_BACKSPACE)
	await _frames(3)
	_check(not dialog.visible and player.position.distance_to(flag_spot) < 70.0 and graph.visible, "Backspace again: back at the flag, the Graph stays")
	# Wheel: zoom in, never out past the base view.
	var base_zoom: float = (stage.get("camera") as Camera2D).zoom.x
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await process_frame
	_check(is_equal_approx(float(stage.get("zoom_factor")), 1.1) and (stage.get("camera") as Camera2D).zoom.x > base_zoom, "Wheel up zooms in")
	await _capture("zoom")
	for step: int in range(3):
		_wheel(MOUSE_BUTTON_WHEEL_DOWN)
	await process_frame
	_check(is_equal_approx(float(stage.get("zoom_factor")), 1.0), "Wheel down stops at the base view")
	# Door → zone 2.
	await _walk_until(func() -> bool: return int(stage.get("zone_index")) == 1, 600)
	await _frames(3)
	_check(int(stage.get("zone_index")) == 1 and (stage.get("zone_label") as Label).text.contains("구역 2 / 2") and int(stage.get("active_flag")) == -1, "The door leads to zone 2")
	player = stage.get("player")
	player.position = Vector2(440, 600)
	await _frames(4)
	stage.call("open_edit", "1-1/b")
	stage.call("confirm_edit", "x/6")
	graph = (stage.get("edit_graphs") as Dictionary)["1-1/b"]
	# A death (the spike pit) keeps the confirmed Graph.
	player.position = Vector2(1200, 640)
	await _frames(4)
	_check(int(stage.get("deaths")) == 2 and graph.visible, "Spikes kill; the Graph stays after the respawn")
	player = stage.get("player")
	await _walk_until(func() -> bool: return bool(stage.get("cleared")), 900)
	_check(bool(stage.get("cleared")) and (stage.get("clear_panel") as Control).visible and PROGRESS.cleared_stages().has("1-1"), "The exit clears the stage and saves it")
	await _capture("clear")
	stage.call("leave_to_select")
	await process_frame
	await process_frame
	var select: Control = current_scene as Control
	_check(select.scene_file_path == "res://scenes/single_adventure_select.tscn" and int(select.get("world_id")) == 1 and ((select.get("cards") as Array)[0] as Button).text.contains("클리어"), "Back on the stage cards, 1-1 shows 클리어")


func _dev_stage() -> void:
	PROGRESS.set_dev_mode(true)
	var select: Control = current_scene as Control
	select.call("start_stage", "dev")
	await process_frame
	await process_frame
	var stage: Control = current_scene as Control
	await _frames(2)
	_check(String(stage.get("stage_id")) == "dev" and (stage.get("dev_badge") as Control).visible, "Developer stage with the badge")
	_key(KEY_ESCAPE)
	await process_frame
	var jump: VBoxContainer = stage.get("menu_jump")
	_check((stage.get("menu") as Control).visible and jump.visible and jump.find_children("*", "Button", true, false).size() == 4, "Menu: zone and flag jumps (2 zones + 2 flags)")
	await _capture("dev-menu")
	(jump.find_children("*", "Button", true, false)[1] as Button).pressed.emit()
	await _frames(3)
	_check(int(stage.get("zone_index")) == 1 and not (stage.get("menu") as Control).visible, "Jump to zone 2")
	# Keyboard menu (Codex review SA0): ESC focuses 계속하기, ↓ ↓ Enter = 스테이지 선택으로.
	_key(KEY_ESCAPE)
	await process_frame
	_check(root.gui_get_focus_owner() == stage.get("menu_resume"), "ESC menu opens with 계속하기 focused")
	_key(KEY_DOWN)
	await process_frame
	_key(KEY_DOWN)
	await process_frame
	_check(root.gui_get_focus_owner() is Button and (root.gui_get_focus_owner() as Button).text == "스테이지 선택으로", "↓ ↓ moves to 스테이지 선택으로")
	_key(KEY_ENTER)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/single_adventure_select.tscn", "Enter picks it with the keyboard")
