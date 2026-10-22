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
var finished_steps: int = 0 # A script error ends a step early: count the ones that ran to the end.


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
	# `--only=kinds` / `--only=roles`: just that developer-stage step (test only
	# what changed, user rule 2026-10-14).
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	if only.begins_with("world1-"): # SA6: one World 1 stage solved with real input.
		await _world1_flow(int(only.trim_prefix("world1-")))
		_check(finished_steps == 1, "The chosen step ran to its end (%s)" % only)
		_finish()
		return
	if not only.is_empty():
		PROGRESS.remember(0, "dev")
		change_scene_to_file("res://scenes/single_adventure_stage.tscn")
		await process_frame
		await process_frame
		await _frames(3)
		if only == "kinds":
			await _edit_kinds_flow()
		elif only == "roles":
			await _roles_flow()
		elif only == "carry":
			await _carry_flow()
		elif only == "devices":
			await _devices_flow()
		elif only == "menu":
			await _menu_flow()
		elif only == "calculus":
			await _calculus_flow()
		elif only == "cannon":
			await _cannon_flow()
		elif only == "clone":
			await _clone_flow()
		elif only == "r2":
			await _r2_devices_flow()
		_check(finished_steps == 1, "The chosen step ran to its end (%s)" % only)
		_finish()
		return
	await _home_entry()
	await _select_flow()
	await _stage_flow()
	await _dev_stage()
	await _interaction_flow()
	await _edit_kinds_flow()
	await _roles_flow()
	await _carry_flow()
	await _devices_flow()
	await _menu_flow()
	await _calculus_flow()
	await _cannon_flow()
	await _clone_flow()
	await _r2_devices_flow()
	for number: int in range(2, 7): # 1-1 is the entry flow above.
		await _world1_flow(number)
	_check(finished_steps == 19, "Every test step ran to its end (%d / 19)" % finished_steps)
	_finish()


func _finish() -> void:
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
	finished_steps += 1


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
	_check(int(select.get("world_id")) == 1 and cards.size() == 6 and String(select.get("card_ids")[0]) == "1-1" and (cards[0] as Button).text.begins_with("(월드1) 1 - 1"), "월드 1 lists its six stages as (월드1) 1 - 1 …")
	_check(not bool((cards[1] as Button).get_meta("open")), "1-2 opens after 1-1")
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
	finished_steps += 1


func _stage_flow() -> void:
	var stage: Control = current_scene as Control
	await _frames(2)
	var player: CharacterBody2D = stage.get("player")
	var guide: String = ((stage.get("key_guide") as PanelContainer).get_child(0) as Label).text
	_check(player != null and String(stage.get("stage_id")) == "1-1" and int(stage.get("zone_index")) == 0, "Stage 1-1 zone 1 with one player")
	_check(not guide.contains("A S D F") and guide.contains("Backspace") and guide.contains("G  편집점"), "Key guide: no item slots, Backspace and G")
	_check((stage.get("zone_label") as Label).text == "(월드1) 1 - 1 · 구역 1 / 3" and (stage.get("flag_label") as Label).text == "깃발 0 / 1", "HUD: zone and flag count")
	# No Graph yet: walking off the start floor falls into the gap.
	await _walk_until(func() -> bool: return int(stage.get("deaths")) > 0, 400)
	await _frames(3)
	player = stage.get("player")
	_check(int(stage.get("deaths")) == 1 and player.position.distance_to(stage.get("spawn_position")) < 60.0, "Falling returns to the zone start")
	# Edit at the pencil: frozen editor, whole zone shown, the world keeps going.
	player.position = Vector2(830, 600)
	await _frames(4)
	_check(String(stage.call("_standing_point")) == "1-1/a", "Standing on the pencil")
	await _frames(1)
	_check((stage.get("edit_hints") as Dictionary)["1-1/a"].visible and ((stage.get("edit_hints") as Dictionary)["1-1/a"] as Label).text == "G  편집", "G hint like the F hints")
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
	# Door → zone 2 (over the spike gap onto the higher step, difficulty pass 2026-10-18).
	await _walk_to(stage, 1700.0)
	await _jump_right(stage)
	await _walk_until(func() -> bool: return int(stage.get("zone_index")) == 1, 600)
	await _frames(3)
	_check(int(stage.get("zone_index")) == 1 and (stage.get("zone_label") as Label).text.contains("구역 2 / 3") and int(stage.get("active_flag")) == -1, "The door leads to zone 2")
	await _w1_1_rest(stage) # SA6: the new 1-1 zones 2 and 3 with real input.
	_check(bool(stage.get("cleared")) and (stage.get("clear_panel") as Control).visible and PROGRESS.cleared_stages().has("1-1"), "The exit clears the stage and saves it")
	await _capture("clear")
	stage.call("leave_to_select")
	await process_frame
	await process_frame
	var select: Control = current_scene as Control
	_check(select.scene_file_path == "res://scenes/single_adventure_select.tscn" and int(select.get("world_id")) == 1 and ((select.get("cards") as Array)[0] as Button).text.contains("클리어"), "Back on the stage cards, 1-1 shows 클리어")
	finished_steps += 1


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
	_check((stage.get("menu") as Control).visible and jump.visible and jump.find_children("*", "Button", true, false).size() == 14, "Menu: collision outlines, zone restart + zone and flag jumps (10 zones + 2 flags)")
	await _capture("dev-menu")
	_menu_text_button(jump, "구역 2").pressed.emit()
	await _frames(3)
	_check(int(stage.get("zone_index")) == 1 and not (stage.get("menu") as Control).visible, "Jump to zone 2")
	# 5cbbca5 added 설정 before 스테이지 선택으로. Find the destination by
	# text, but reach it with real ↓ input so keyboard navigation is still checked.
	_key(KEY_ESCAPE)
	await process_frame
	_check(root.gui_get_focus_owner() == stage.get("menu_resume"), "ESC menu opens with 계속하기 focused")
	var menu: Control = stage.get("menu") as Control
	var select_button: Button = _menu_text_button(menu, "스테이지 선택으로")
	for step: int in range(menu.find_children("*", "Button", true, false).size()):
		if root.gui_get_focus_owner() == select_button:
			break
		_key(KEY_DOWN)
		await process_frame
	_check(select_button != null and root.gui_get_focus_owner() == select_button, "↓ navigation reaches 스테이지 선택으로")
	_key(KEY_ENTER)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/single_adventure_select.tscn", "Enter picks it with the keyboard")
	finished_steps += 1


func _physical(code: Key, pressed: bool) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.pressed = pressed
	event.keycode = code
	event.physical_keycode = code
	Input.parse_input_event(event)


## SA1 (2026-10-13): F lever → gate, a box held overhead and put on a plate
## stops the ceiling arrows, flag state restore, a ball pushed onto a plate
## opens the next gate (a jump lets go), arrows blocked with R, the developer
## flash, collision outlines.
func _interaction_flow() -> void:
	PROGRESS.set_dev_mode(false)
	(current_scene as Control).call("start_stage", "dev")
	await process_frame
	await process_frame
	var stage: Control = current_scene as Control
	stage.call("load_zone", 1)
	await _frames(3)
	var player: CharacterBody2D = stage.get("player")
	var levers: Dictionary = stage.get("levers")
	var gates: Array = stage.get("gates")
	var boxes: Array = stage.get("boxes")
	var balls: Array = stage.get("balls")
	var plates: Dictionary = stage.get("plates")
	_check(levers.size() == 1 and gates.size() == 2 and boxes.size() == 1 and balls.size() == 1 and plates.size() == 2 and (stage.get("launchers") as Array).size() == 2, "Developer zone 2 has the SA1 devices")
	var guide: String = ((stage.get("key_guide") as PanelContainer).get_child(0) as Label).text
	_check(guide.contains("F  잡기") and guide.contains("Q W E R  방어"), "Key guide lists F and Q W E R")
	# Lever: F once at the lever opens the first gate.
	player.position = Vector2(420, 610)
	await _frames(4)
	_check((stage.get("interact_hint") as Label).visible, "F hint shows at the lever")
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await _frames(2)
	_check(bool(levers["l1"]["on"]) and bool(gates[0]["open"]), "F on the lever opens the gate")
	# Box: held overhead while F is held, put down in front on release.
	var box: RigidBody2D = boxes[0]
	player.position = Vector2(715, 610)
	await _frames(6)
	Input.action_press("adv_interact")
	await _frames(3)
	_check(stage.get("carried") == box and box.position.y < player.position.y - 30.0, "F held: the box goes overhead")
	await _walk_until(func() -> bool: return player.position.x >= 1058.0, 300)
	await _frames(2)
	_check(stage.get("carried") == box and int(stage.get("active_flag")) == 0, "Carried past the first flag")
	await _capture("sa1-carry")
	Input.action_release("adv_interact")
	await _frames(30)
	_check(stage.get("carried") == null and bool(plates["p1"]["on"]), "Released in front: the box lands on plate 1")
	var launcher: Dictionary = (stage.get("launchers") as Array)[0]
	var before: int = (stage.get("arrows") as Array).size()
	await _frames(100)
	_check(stage.call("_all_on", launcher["off_when"]) and (stage.get("arrows") as Array).size() <= before, "Plate 1 on: the ceiling launcher stops")
	# Restore: the flag was touched while carrying, so a death puts the box
	# back overhead-height near the flag (not on the plate); the lever stays on.
	stage.call("_die", "test")
	await _frames(40)
	_check(not bool(plates["p1"]["on"]) and box.position.distance_to(Vector2(1000, 640)) < 120.0 and bool(levers["l1"]["on"]), "Flag restore: box back to its flag-time place, lever stays on")
	# Put it back and push the ball onto plate 2.
	stage.call("_place_body", box, Vector2(1100, 615), Vector2.ZERO)
	await _frames(20)
	var ball: RigidBody2D = balls[0]
	player.position = Vector2(1305, 610)
	await _frames(8)
	Input.action_press("adv_interact")
	await _frames(2)
	_check(stage.get("carried") == ball, "F held lifts the ball overhead (multi rule, 2026-10-18)")
	await _walk_until(func() -> bool: return player.position.x >= 1610.0, 400)
	await _frames(10)
	Input.action_release("adv_interact")
	await _frames(40)
	_check(stage.get("carried") == null and bool(plates["p2"]["on"]) and bool(gates[1]["open"]), "Ball set down on plate 2 opens the second gate")
	await _capture("sa1-ball")
	# F up lets the ball go (overhead like a box since 2026-10-18).
	player.position = ball.position + Vector2(-37, -10)
	await _frames(8)
	Input.action_press("adv_interact")
	await _frames(2)
	_check(stage.get("carried") == ball, "F lifts the ball again")
	Input.action_release("adv_interact")
	await _frames(2)
	_check(stage.get("carried") == null, "F up lets go of the ball")
	# Arrows from the right wall: R blocks them; unblocked they kill.
	player.position = Vector2(2300, 610)
	await _frames(4)
	var deaths: int = int(stage.get("deaths"))
	_physical(KEY_R, true)
	var blocks: int = int(stage.get("arrow_blocks"))
	for frame: int in range(240):
		await physics_frame
		if int(stage.get("arrow_blocks")) > blocks:
			break
	await _capture("sa1-shield")
	_physical(KEY_R, false)
	_check(int(stage.get("arrow_blocks")) > blocks and int(stage.get("deaths")) == deaths, "Holding R blocks the arrow from the right")
	player = stage.get("player")
	player.position = Vector2(2300, 610)
	for frame: int in range(240):
		await physics_frame
		if int(stage.get("deaths")) > deaths:
			break
	_check(int(stage.get("deaths")) > deaths, "An unblocked arrow kills")
	await _frames(3)
	PROGRESS.set_dev_mode(true)
	player = stage.get("player")
	player.position = Vector2(2300, 610)
	deaths = int(stage.get("deaths"))
	await _frames(200)
	_check(int(stage.get("deaths")) == deaths, "Developer mode: arrow hits only flash")
	# User video 2026-10-13: a box landing on the head never sinks the player,
	# and a box on the floor still stops arrows.
	PROGRESS.set_dev_mode(false)
	player = stage.get("player")
	player.position = Vector2(2200, 610)
	await _frames(20)
	var standing_y: float = player.position.y
	stage.call("_place_body", box, player.position + Vector2(0, -90), Vector2.ZERO)
	await _frames(120)
	_check(absf(player.position.y - standing_y) < 3.0 and player.position.y < 640.0, "A box falling on the head does not push the player into the floor (%.1f → %.1f)" % [standing_y, player.position.y])
	stage.call("_place_body", box, Vector2(2400, 615), Vector2.ZERO)
	player.position = Vector2(2300, 610)
	await _frames(20)
	deaths = int(stage.get("deaths"))
	await _frames(200)
	_check(int(stage.get("deaths")) == deaths and absf(box.position.x - 2400.0) < 20.0, "A box on the floor stops the arrows")
	# The player stands on a box (its one-way top) and shoves it by walking.
	PROGRESS.set_dev_mode(true) # No arrow deaths during these checks.
	stage.call("_place_body", box, Vector2(2200, 615), Vector2.ZERO)
	await _frames(10)
	player = stage.get("player")
	player.position = Vector2(2200, 540)
	await _frames(40)
	_check(absf(player.position.y - (box.position.y - 35.0)) < 4.0 and bool(player.is_on_floor()), "The player stands on top of a box")
	# User video 2026-10-13 (2): a box against the wall stops the player (no
	# slipping under it); the ball cannot be ridden; walking into it rolls it.
	stage.call("_place_body", box, Vector2(22, 615), Vector2.ZERO) # Against the left wall.
	player.position = Vector2(150, 610)
	await _frames(10)
	var floor_y: float = player.position.y
	Input.action_press("adv_left")
	await _frames(120)
	Input.action_release("adv_left")
	await _frames(2)
	_check(player.position.x > box.position.x + 33.0 and absf(player.position.y - floor_y) < 3.0, "A box against the wall blocks the player (%.1f, %.1f)" % [player.position.x, player.position.y])
	stage.call("_place_body", ball, Vector2(2200, 622), Vector2.ZERO)
	player.position = Vector2(2200, 540)
	await _frames(60)
	_check(absf(player.position.y - floor_y) < 3.0, "The player cannot ride the ball")
	stage.call("_place_body", ball, Vector2(2300, 622), Vector2.ZERO)
	player.position = Vector2(2200, 610)
	await _frames(10)
	await _walk_until(func() -> bool: return ball.position.x > 2340.0, 120)
	_check(ball.position.x > 2340.0, "Walking into the ball rolls it")
	# User feedback 2026-10-13: a box pushes (slower than walking), a ball
	# slows down a little, being stuck inside terrain or a gate is a death.
	_check(is_equal_approx(ball.linear_damp, 0.35) and is_equal_approx(box.linear_damp, 0.0), "Ball has damping, the box none")
	stage.call("_place_body", box, Vector2(2200, 615), Vector2.ZERO)
	player.position = Vector2(2150, 610)
	await _frames(10)
	var push_start: float = box.position.x
	Input.action_press("adv_right")
	await _frames(60)
	Input.action_release("adv_right")
	var pushed: float = box.position.x - push_start
	_check(pushed > 60.0 and pushed < 250.0 * 1.0 * 0.8, "Walking into a box pushes it, slower than walking (%.0f px in 1 s)" % pushed)
	await _frames(20)
	# Box, ball, player in a row: pushing the ball into the box never moves the
	# box faster than its own push speed; pushing a ball slows the player.
	stage.call("_place_body", box, Vector2(2320, 615), Vector2.ZERO)
	stage.call("_place_body", ball, Vector2(2275, 622), Vector2.ZERO)
	player.position = Vector2(2236, 610)
	await _frames(10)
	var chain_start: float = box.position.x
	Input.action_press("adv_right")
	await _frames(60)
	Input.action_release("adv_right")
	var chain: float = box.position.x - chain_start
	_check(chain > 30.0 and chain < 150.0, "Box pushed through a ball stays at box speed (%.0f px in 1 s)" % chain)
	stage.call("_place_body", ball, Vector2(1300, 622), Vector2.ZERO)
	player.position = Vector2(1255, 610)
	await _frames(10)
	var walk_start: float = player.position.x
	var kick_start: float = ball.position.x
	Input.action_press("adv_right")
	await _frames(60)
	Input.action_release("adv_right")
	var walked: float = player.position.x - walk_start
	var kicked: float = ball.position.x - kick_start
	_check(kicked > 150.0 and walked > 180.0 and ball.position.x > player.position.x, "Walking into a ball kicks it ahead, the walk barely slowed (ball %.0f px, player %.0f px in 1 s; multi rule 2026-10-18)" % [kicked, walked])
	stage.call("_place_body", ball, Vector2(2300, 622), Vector2.ZERO) # Off plate 2 again.
	await _frames(20)
	var before_wedge: int = int(stage.get("deaths"))
	# The user's screenshot: plate 2 empty, its gate closed, the body pressed
	# into the floor under it (no way out). User feedback 2026-10-14: no death,
	# a hint beside the body points to Backspace.
	_check(not bool(plates["p2"]["on"]) and not bool(gates[1]["open"]), "Gate 2 is closed again (plate 2 empty)")
	player.position = Vector2(1780, 655)
	await _frames(8)
	var wedge_hint: Label = stage.get("wedge_hint")
	_check(int(stage.get("deaths")) == before_wedge and wedge_hint.visible and wedge_hint.text.contains("Backspace") and wedge_hint.position.x > player.position.x, "Stuck in the floor under a closed gate: no death, the Backspace hint beside the body")
	await _capture("wedge-hint")
	_key(KEY_BACKSPACE)
	await process_frame
	_key(KEY_BACKSPACE)
	await _frames(4)
	_check(not wedge_hint.visible and (stage.get("player") as CharacterBody2D).position.y < 640.0, "Backspace twice: back at the flag, the hint gone")
	player = stage.get("player")
	var still: int = int(stage.get("deaths"))
	await _frames(30)
	_check(int(stage.get("deaths")) == still, "Standing normally is never a wedge death")
	# Codex review SA1: a box moved over a flying arrow still stops it.
	PROGRESS.set_dev_mode(true)
	player = stage.get("player")
	player.position = Vector2(1500, 610)
	var live: Array = stage.get("arrows")
	for frame: int in range(300):
		await physics_frame
		var found: bool = false
		for arrow: Dictionary in live:
			found = found or (float(arrow["position"].x) < 2600.0 and float(arrow["position"].x) > 1900.0)
		if found:
			break
	var target: Dictionary = {}
	for arrow: Dictionary in live:
		if float(arrow["position"].x) < 2600.0 and float(arrow["position"].x) > 1900.0:
			target = arrow
	_check(not target.is_empty(), "An arrow from the right wall is in flight")
	if not target.is_empty():
		box.freeze = true
		stage.call("_place_body", box, target["position"] + Vector2(-6, -10), Vector2.ZERO)
		await _frames(2)
		_check(not live.has(target), "An arrow inside a box moved over it is stopped")
		box.freeze = false
	# Lost objects (user decision 2026-10-13): back home before any flag, beside
	# the last flag after one, gone when no longer needed; a flag restore
	# brings a gone object back with its flag-time state.
	var info: Dictionary = stage.get("object_info")
	stage.set("active_flag", -1)
	stage.call("_place_body", box, Vector2(500, 900), Vector2.ZERO)
	await _frames(3)
	_check(box.position.distance_to(Vector2(760, 620)) < 30.0 and box.visible, "Before any flag a lost box comes back to its first place")
	stage.call("_activate_flag", 0)
	player.position = Vector2(2300, 610)
	stage.call("_place_body", ball, Vector2(1300, 900), Vector2.ZERO)
	await _frames(3)
	_check(absf(ball.position.x - 1070.0) < 30.0 and ball.visible, "After flag 1 a lost ball comes back beside that flag")
	player.position = Vector2(1070, 610)
	await _frames(2)
	stage.call("_place_body", ball, Vector2(1300, 900), Vector2.ZERO)
	await _frames(3)
	_check(absf(ball.position.x - 930.0) < 30.0, "The spot moves to the other side when the player stands on it")
	stage.call("_activate_flag", 1)
	stage.call("_place_body", box, Vector2(2300, 900), Vector2.ZERO)
	await _frames(3)
	_check(bool(info[box]["parked"]) and not box.visible, "After flag 2 (no longer needed) a lost box stays gone")
	# Codex review SA1 (2): a hidden box has no solid copy, cannot be grabbed and
	# does not block, even sitting right on the floor beside the player.
	stage.call("_place_body", box, Vector2(2330, 615), Vector2.ZERO)
	player = stage.get("player")
	player.position = Vector2(2290, 610)
	await _frames(10)
	var solid: AnimatableBody2D = (stage.get("object_tops") as Dictionary)[box]
	_check((solid.get_child(0) as CollisionShape2D).disabled and stage.call("_reachable", boxes) == null, "A hidden box keeps its solid copy off and is not grabbable")
	Input.action_press("adv_interact")
	await _frames(3)
	Input.action_release("adv_interact")
	_check(stage.get("carried") == null, "F next to a hidden box picks up nothing")
	await _walk_until(func() -> bool: return player.position.x > 2380.0, 60)
	_check(player.position.x > 2380.0, "A hidden box does not block the player")
	stage.call("_die", "test")
	await _frames(4)
	_check(not bool(info[box]["parked"]) and box.visible and box.position.distance_to(Vector2(760, 620)) < 30.0, "A flag restore brings it back with its flag-time place")
	PROGRESS.set_dev_mode(false)
	# Collision outlines (developer menu) show at once, no zone rebuild.
	_key(KEY_ESCAPE)
	await process_frame
	var outlines: CheckButton = (stage.get("menu_jump") as Control).find_child("CollisionOutlines", true, false) as CheckButton
	outlines.button_pressed = true
	await _frames(3)
	_check(debug_collisions_hint and int(stage.get("zone_index")) == 1, "Collision outlines on")
	_key(KEY_ESCAPE)
	await process_frame
	await _capture("sa1-outlines")
	debug_collisions_hint = false
	PROGRESS.set_dev_mode(false)
	# Downhill on a Graph (y = -0.3x from the pillar): a ball held overhead
	# stays held (2026-10-18: no more slipping, the ball is carried like a box).
	stage.call("load_zone", 0)
	await _frames(3)
	player = stage.get("player")
	player.position = Vector2(1415, 410)
	await _frames(4)
	stage.call("open_edit", "dev/b")
	stage.call("confirm_edit", "-0.3x")
	var slope_ball: RigidBody2D = stage.call("_add_object", Vector2(1537, 452), true)
	(stage.get("balls") as Array).append(slope_ball)
	player.position = Vector2(1500, 435)
	await _frames(10)
	Input.action_press("adv_interact")
	await _frames(2)
	var held_slope: bool = stage.get("carried") == slope_ball
	Input.action_press("adv_right")
	await _frames(20)
	Input.action_release("adv_right")
	_check(held_slope and stage.get("carried") == slope_ball, "Downhill: a ball held overhead stays held (multi rule 2026-10-18)")
	Input.action_release("adv_interact")
	await _frames(2)
	finished_steps += 1


## Ticks until the condition holds (or the budget runs out).
func _wait_until(condition: Callable, ticks: int) -> void:
	for tick: int in range(ticks):
		await physics_frame
		if condition.call():
			return


## SA2 (2026-10-13): edit point kinds in developer zone 3 — a crumbling bridge
## (a stepped cell shakes 1 s and falls, a box breaks it too, a flag return
## mends it), a spike Graph (spike stretches kill, the gaps are safe), an
## auto-move Graph (uphill rolls back, a steep jump drops off, an end launches
## onto the next floor) and a range Graph whose ends move with F + ← →.
func _edit_kinds_flow() -> void:
	PROGRESS.set_dev_mode(false)
	var stage: Control = current_scene as Control
	stage.call("load_zone", 2)
	await _frames(3)
	var kinds: Dictionary = stage.get("point_kinds")
	var edit_points: Dictionary = stage.get("edit_points")
	_check(kinds.get("dev/crumble") == "crumble" and kinds.get("dev/spike") == "spike" and kinds.get("dev/auto") == "auto" and kinds.get("dev/range") == "range", "Developer zone 3 has the four SA2 kinds")
	_check(edit_points.size() == 3 and not edit_points.has("dev/range") and (stage.get("range_handles") as Array).size() == 2, "Range has no pencil, two handles instead")
	var crumble_icon: Node = (edit_points["dev/crumble"] as Node).get_node("Icon")
	var auto_icon: Node = (edit_points["dev/auto"] as Node).get_node("Icon")
	var spike_icon: Node = (edit_points["dev/spike"] as Node).get_node("Icon")
	var spike_pencil: Node = spike_icon.get_node("Pencil")
	_check(crumble_icon.get_node("Pencil").get_child(2) is Line2D and auto_icon.get_child_count() == 3 and spike_pencil.get_child_count() == 8, "Every kind is a pencil: cracked, with », with spikes")
	# User video 2026-10-13: a box held overhead shields arrows from above.
	var shield_box: RigidBody2D = stage.call("_add_object", Vector2(335, 620), false)
	(stage.get("boxes") as Array).append(shield_box)
	var holder: CharacterBody2D = stage.get("player")
	holder.position = Vector2(300, 610)
	await _frames(6)
	Input.action_press("adv_interact")
	await _frames(3)
	_check(stage.get("carried") == shield_box, "Holding a box overhead")
	var held_deaths: int = int(stage.get("deaths"))
	stage.call("_spawn_arrow", {"position": holder.position + Vector2(0, -260), "direction": Vector2.DOWN, "speed": 380.0})
	await _frames(60)
	_check(int(stage.get("deaths")) == held_deaths and (stage.get("arrows") as Array).is_empty(), "An arrow from above stops at the box held overhead")
	Input.action_release("adv_interact")
	await _frames(3)
	(stage.get("boxes") as Array).erase(shield_box)
	(stage.get("object_tops") as Dictionary)[shield_box].queue_free()
	(stage.get("object_tops") as Dictionary).erase(shield_box)
	shield_box.queue_free()
	var graphs: Dictionary = stage.get("edit_graphs")
	# Crumbling bridge.
	var player: CharacterBody2D = stage.get("player")
	player.position = Vector2(440, 610)
	await _frames(4)
	stage.call("open_edit", "dev/crumble")
	_check((stage.get("edit_banner") as Label).text.contains("부서지는"), "The edit banner names the kind")
	stage.call("confirm_edit", "0")
	var cells: Array = (stage.get("crumble_cells") as Dictionary)["dev/crumble"]
	_check(cells.size() == 8 and not (graphs["dev/crumble"] as GraphPlatform).visible and (cells[0]["graph"] as GraphPlatform).visible, "Confirm: the crumbling Graph is 8 one-unit cells")
	player.position = Vector2(625, 600) # On cell 2.
	await _frames(20)
	_check(String(cells[2]["state"]) == "shake" and String(cells[1]["state"]) == "solid" and String(cells[3]["state"]) == "solid", "Standing on a cell shakes only that cell")
	await _capture("sa2-crumble")
	var deaths: int = int(stage.get("deaths"))
	await _wait_until(func() -> bool: return int(stage.get("deaths")) > deaths, 200)
	_check(int(stage.get("deaths")) == deaths + 1, "After 1 s the cell falls and the player with it")
	await _frames(3)
	var mended: bool = true
	for cell: Dictionary in cells:
		mended = mended and String(cell["state"]) == "solid" and (cell["graph"] as GraphPlatform).position == Vector2(500, 640)
	_check(mended, "Back at the flag (zone start) every cell is whole again")
	var box: RigidBody2D = stage.call("_add_object", Vector2(775, 600), false)
	(stage.get("boxes") as Array).append(box)
	await _frames(20)
	_check(String(cells[5]["state"]) == "shake", "A box on a cell breaks it too")
	(stage.get("boxes") as Array).erase(box)
	(stage.get("object_tops") as Dictionary)[box].queue_free()
	(stage.get("object_tops") as Dictionary).erase(box)
	box.queue_free()
	stage.call("_die", "test") # Mend the bridge.
	await _frames(4)
	player = stage.get("player")
	player.position = Vector2(440, 610)
	await _frames(4)
	await _walk_until(func() -> bool: return player.position.x > 920.0 or int(stage.get("deaths")) > deaths + 2, 300)
	_check(player.position.x > 920.0 and int(stage.get("deaths")) == deaths + 2, "Walking on without stopping crosses the crumbling bridge")
	# Spike Graph: stretches 2–3 and 5–6 kill, the rest is safe.
	player.position = Vector2(1040, 610)
	await _frames(4)
	stage.call("open_edit", "dev/spike")
	await _capture("sa2-spike-edit")
	stage.call("confirm_edit", "0")
	_check((stage.get("spike_marks") as Dictionary)["dev/spike"].get_child_count() >= 8, "Small spikes are drawn on the stretches")
	deaths = int(stage.get("deaths"))
	player.position = Vector2(1300, 600) # x 4: safe gap.
	await _frames(30)
	_check(int(stage.get("deaths")) == deaths and bool(player.is_on_floor()), "The gap between spikes is safe")
	player.position = Vector2(1225, 600) # x 2.5: spikes.
	await _wait_until(func() -> bool: return int(stage.get("deaths")) > deaths, 30)
	_check(int(stage.get("deaths")) == deaths + 1, "Stepping on a spike stretch kills")
	await _frames(3)
	# User video 2026-10-13: walking straight along the flat Graph onto the spikes kills too.
	player = stage.get("player")
	player.position = Vector2(1060, 610)
	await _frames(4)
	await _walk_until(func() -> bool: return int(stage.get("deaths")) > deaths + 1 or player.position.x > 1480.0, 200)
	_check(int(stage.get("deaths")) == deaths + 2, "Walking along the Graph into the spikes kills")
	await _frames(3)
	# Auto-move (user decision 2026-10-13): the same speed on any slope, a jump
	# leaves along the normal, an end lets go with a small hop.
	player = stage.get("player")
	player.position = Vector2(1600, 610)
	await _frames(4)
	stage.call("open_edit", "dev/auto")
	stage.call("confirm_edit", "3x")
	var riding: Callable = func() -> bool: return not (stage.get("ride") as Dictionary).is_empty()
	# Boarding from a walk; the jump comes on the next tick.
	Input.action_press("adv_right")
	await _wait_until(riding, 60)
	Input.action_release("adv_right")
	var ride: Dictionary = stage.get("ride")
	_check(riding.call() and float(ride.get("direction", 0.0)) > 0.0, "Walking onto the auto-move Graph boards it, moving right")
	var was_riding: bool = riding.call()
	Input.action_press("adv_jump")
	await _frames(2)
	Input.action_release("adv_jump")
	_check(was_riding and not riding.call() and player.velocity.x < -200.0, "A jump on a 72° slope leaves away from it (%.0f, %.0f)" % [player.velocity.x, player.velocity.y])
	await _frames(60)
	# User video 2026-10-13: no super jump — a jump while riding (held key too)
	# is one jump; the ride speed may add height, up to 1.6× a normal jump.
	stage.call("open_edit", "dev/auto")
	stage.call("confirm_edit", "0")
	player = stage.get("player")
	player.position = Vector2(1600, 610)
	await _frames(4)
	Input.action_press("adv_right")
	await _wait_until(riding, 60)
	Input.action_release("adv_right")
	await _frames(10)
	var ride_y: float = player.position.y
	var top: Array[float] = [ride_y]
	Input.action_press("adv_jump")
	for frame: int in range(50):
		await physics_frame
		top[0] = minf(top[0], player.position.y)
	Input.action_release("adv_jump")
	_check(ride_y - top[0] > 60.0 and ride_y - top[0] < 280.0, "A jump while riding is one jump, no super jump (rise %.0f px; normal ≈ 103)" % (ride_y - top[0]))
	stage.call("_die", "test")
	await _frames(4)
	# A climb ending at 64° up a 6-unit ledge: never slows or rolls back, the end
	# hops onto the ledge (flag 3) with a small hop, not a launch.
	stage.call("open_edit", "dev/auto")
	stage.call("confirm_edit", "x^3/115")
	player = stage.get("player")
	player.position = Vector2(1600, 610)
	await _frames(4)
	await _walk_until(riding, 60)
	var last_x: Array[float] = [player.position.x]
	var steady: Array[bool] = [true]
	var climb: Callable = func() -> bool:
		if riding.call():
			steady[0] = steady[0] and player.position.x >= last_x[0] - 0.01
			last_x[0] = player.position.x
		return not riding.call()
	await _wait_until(climb, 20)
	_check(riding.call(), "Riding moves on with no key held")
	await _capture("sa2-auto")
	await _wait_until(climb, 300)
	var end_y: float = player.position.y
	var hop_top: Array[float] = [end_y]
	var landing: Callable = func() -> bool:
		hop_top[0] = minf(hop_top[0], player.position.y)
		return bool(player.is_on_floor())
	await _wait_until(landing, 90)
	await _frames(2)
	_check(steady[0], "The rider never slows to a stop or rolls back on the steep climb")
	_check(int(stage.get("active_flag")) == 2 and player.position.y < 340.0 and player.position.x > 2100.0 and player.position.x < 2350.0, "The end hops the rider onto the ledge (%.0f, %.0f)" % [player.position.x, player.position.y])
	_check(end_y - hop_top[0] < 60.0 and float(stage.get("_flight_vx")) == 0.0, "A small hop, not a launch (rise %.0f px), then walking again" % (end_y - hop_top[0]))
	# Range: F at the right-end handle, ← → move that end (0.5 a press, repeat).
	var ranges: Dictionary = stage.get("ranges")
	var range_graph: GraphPlatform = ranges["dev/range"]["graph"]
	_check(is_equal_approx(float(ranges["dev/range"]["high"]), 2.0) and is_equal_approx(range_graph.domain_max, 2.0), "The range Graph starts at x 0 … 2")
	player.position = Vector2(2255, 310)
	await _frames(6)
	_check((stage.get("interact_hint") as Label).visible, "F hint at a range handle")
	var hold_x: float = player.position.x
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_press("adv_right")
	await _frames(1)
	Input.action_release("adv_right")
	await _frames(2)
	_check(is_equal_approx(float(ranges["dev/range"]["high"]), 2.5), "One press moves the right end 0.5")
	Input.action_press("adv_right")
	await _frames(60)
	Input.action_release("adv_right")
	_check(is_equal_approx(float(ranges["dev/range"]["high"]), 6.0) and is_equal_approx(range_graph.domain_max, 6.0), "Holding repeats up to the end of the grid")
	_check(absf(player.position.x - hold_x) < 2.0, "The player stays put while holding the handle")
	Input.action_release("adv_interact")
	await _frames(2)
	_check((stage.get("adjusting") as Dictionary).is_empty(), "Releasing F lets the handle go")
	await _capture("sa2-range")
	player.position = Vector2(2185, 310)
	await _frames(6)
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_press("adv_right")
	await _frames(1)
	Input.action_release("adv_right")
	await _frames(2)
	Input.action_release("adv_interact")
	_check(is_equal_approx(float(ranges["dev/range"]["low"]), 0.5), "The left handle moves the left end")
	# Flag return: the range goes back to its flag-time ends.
	stage.call("_die", "test")
	await _frames(4)
	_check(is_equal_approx(float(ranges["dev/range"]["low"]), 0.0) and is_equal_approx(float(ranges["dev/range"]["high"]), 2.0), "A flag return restores the range ends")
	stage.call("_set_range", "dev/range", 0.0, 6.0)
	player = stage.get("player")
	await _walk_until(func() -> bool: return int(stage.get("zone_index")) == 3, 400)
	_check(int(stage.get("zone_index")) == 3, "Across the widened range Graph to the door")
	finished_steps += 1


func _ctrl_key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.pressed = true
	event.ctrl_pressed = true
	event.keycode = code
	event.physical_keycode = code
	root.push_input(event, true)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)


## SA3 (2026-10-14): roles in developer zone 4 — Ctrl+Q/W/E/R pick the role
## (head icon, chips over the edit window, Ctrl never defends or types), an
## electric wire between the towers opens the gate, kills while live, is cut by
## a box resting on it; a wind path carries the body up to the ledge; fuse has
## no collision; re-editing opens with the Graph's own role.
func _roles_flow() -> void:
	PROGRESS.set_dev_mode(false)
	var stage: Control = current_scene as Control
	stage.call("load_zone", 3)
	await _frames(3)
	var towers: Dictionary = stage.get("towers")
	var gates: Array = stage.get("gates")
	_check(towers.size() == 2 and bool(towers["t1"]["powered"]) and not bool(towers["t2"]["powered"]) and not bool(gates[0]["open"]), "Zone 4: a powered source tower, a dark receiving tower, a closed gate")
	var guide: String = ((stage.get("key_guide") as PanelContainer).get_child(0) as Label).text
	_check(guide.contains("Ctrl + Q W E R  그래프 역할"), "Key guide lists the roles")
	_check(String(stage.get("current_role")) == "simple" and stage.get("role_icon") != null, "Simple role at first, icon over the head")
	_ctrl_key(KEY_W)
	await process_frame
	var icon: Node2D = stage.get("role_icon")
	_check(String(stage.get("current_role")) == "electric" and is_equal_approx((icon.get_child(0) as Polygon2D).color.r, Color("e0a81c").r), "Ctrl+W picks electric; the head icon turns its colour")
	# Ctrl held: Q W E R never defend.
	_physical(KEY_CTRL, true)
	_physical(KEY_W, true)
	await _frames(2)
	_check(int(stage.get("defend_mask")) == 0, "Ctrl+W does not raise a defense")
	_physical(KEY_W, false)
	_physical(KEY_CTRL, false)
	await _frames(1)
	# Edit window: chips, Ctrl changes the role, never typed into the formula.
	var player: CharacterBody2D = stage.get("player")
	player.position = Vector2(600, 610)
	await _frames(4)
	stage.call("open_edit", "dev/wire")
	await process_frame
	var chips: Control = stage.get("role_chips")
	var row: Node = chips.get_node("Row")
	_check(chips.visible and row.get_child_count() == 5 and (row.get_child(0) as Label).text.contains("지금: 전기") and (row.get_child(2) as Label).text.contains("Ctrl+W") and String(stage.get("edit_role")) == "electric", "Chips over the edit window: the current-role banner, electric in use")
	var window: Control = stage.get("edit_window")
	var field: LineEdit = window.get("formula_input")
	field.text = "0.1x+1.9"
	_ctrl_key(KEY_Q)
	await process_frame
	_check(String(stage.get("edit_role")) == "simple" and field.text == "0.1x+1.9", "Ctrl+Q in the window switches the chip, nothing typed")
	# Wheel over the edit view zooms about the cursor (user feedback 2026-10-14).
	var camera: Camera2D = stage.get("camera")
	var whole: float = camera.zoom.x
	var cursor: Vector2 = Vector2(400, 300)
	var under: Vector2 = camera.position + (cursor - stage.size * 0.5) / camera.zoom.x
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	_wheel(MOUSE_BUTTON_WHEEL_UP)
	await process_frame
	var kept: Vector2 = camera.position + (cursor - stage.size * 0.5) / camera.zoom.x
	_check(float(stage.get("edit_zoom")) > 1.2 and camera.zoom.x > whole * 1.2 and kept.distance_to(under) < 1.0, "Wheel zooms the edit view in about the cursor")
	await _capture("sa3-edit-zoom")
	await _capture("sa3-chips")
	_ctrl_key(KEY_W)
	await process_frame
	window.call("try_confirm")
	await _frames(3)
	_check(is_equal_approx(camera.zoom.x, maxf(stage.size.y / 700.0, 0.25) * float(stage.get("zoom_factor"))) and is_equal_approx(float(stage.get("edit_zoom")), 1.0), "Confirming returns to the play zoom")
	var wires: Dictionary = stage.get("wires")
	_check(wires.has("dev/wire") and Array(wires["dev/wire"]["pieces"]).size() == 1 and Array(wires["dev/wire"]["pieces"][0]).size() == 2 and bool(wires["dev/wire"]["powered"]), "The wire passes both terminals and carries current")
	_check(bool(towers["t2"]["powered"]) and bool(gates[0]["open"]), "The receiving tower lights and opens the gate")
	await _capture("sa3-wire")
	# A live wire kills; the player passes through (never stands on it).
	var deaths: int = int(stage.get("deaths"))
	player.position = Vector2(950, 420)
	await _wait_until(func() -> bool: return int(stage.get("deaths")) > deaths, 60)
	_check(int(stage.get("deaths")) == deaths + 1, "Touching the live wire is a shock death")
	await _frames(3)
	# Boxes and balls pass through wires and are insulators (user feedback
	# 2026-10-14): inside the wire it is cut, through it the current is back.
	var box: RigidBody2D = (stage.get("boxes") as Array)[0]
	var cut_seen: Array[bool] = [false]
	stage.call("_place_body", box, Vector2(900, 440), Vector2.ZERO)
	for frame: int in range(60):
		await physics_frame
		cut_seen[0] = cut_seen[0] or (not bool(wires["dev/wire"]["powered"]) and not bool(towers["t2"]["powered"]))
	_check(cut_seen[0], "A box passing through the wire cuts it while inside (insulator)")
	_check(box.position.y > 600.0 and bool(wires["dev/wire"]["powered"]) and bool(gates[0]["open"]), "It falls on through and the current comes back (box y %.0f)" % box.position.y)
	box.freeze = true
	stage.call("_place_body", box, Vector2(900, 520), Vector2.ZERO) # Held inside the wire.
	await _frames(3)
	_check(not bool(towers["t2"]["powered"]) and not bool(gates[0]["open"]), "Box inside the wire: the gate closes")
	player = stage.get("player")
	player.position = Vector2(1050, 420)
	await _frames(50)
	_check(int(stage.get("deaths")) == deaths + 1 and player.position.y > 600.0, "A dead wire is passed through, no shock")
	box.freeze = false
	stage.call("_place_body", box, Vector2(300, 620), Vector2.ZERO)
	await _frames(5)
	_check(bool(wires["dev/wire"]["powered"]) and bool(gates[0]["open"]), "Box gone: current again")
	var sparks: Node2D = (stage.get("wire_sparks") as Dictionary).get("dev/wire")
	_check(sparks != null and sparks.visible and sparks.get_child_count() > 0, "A live wire crackles")
	# Codex review SA3: a box held overhead inside the wire cuts it too.
	stage.set("carried", box)
	stage.call("_place_body", box, Vector2(900, 520), Vector2.ZERO)
	stage.call("_step_power")
	_check(not bool(wires["dev/wire"]["powered"]) and not bool(towers["t2"]["powered"]), "A held box inside the wire cuts it")
	stage.set("carried", null)
	stage.call("_place_body", box, Vector2(300, 620), Vector2.ZERO)
	await _frames(3)
	player = stage.get("player")
	player.position = Vector2(600, 610)
	await _frames(4)
	# Codex review SA3: a Graph torn at an asymptote is two wires — the source
	# side carries current, the far side (with the receiving tower) stays dead.
	stage.call("open_edit", "dev/wire")
	stage.call("confirm_edit", "3/(x-6)+2.5")
	await _frames(3)
	var torn: Dictionary = wires["dev/wire"]
	_check(Array(torn["pieces"]).size() >= 2 and not bool(towers["t2"]["powered"]) and not bool(gates[0]["open"]), "A torn wire does not carry current across the break")
	_check(Array(torn["live"]).has(true) and Array(torn["live"]).has(false), "Only the piece at the source is live")
	# Codex review SA3: a steep wire crossing the terminal ring connects (nearest
	# distance 7.9 px, though 25 px straight above it).
	stage.call("open_edit", "dev/wire")
	stage.call("confirm_edit", "3x-0.5")
	await _frames(3)
	_check(Array(wires["dev/wire"]["pieces"][0]).has("t1"), "A wire through the ring at a slant connects")
	stage.call("open_edit", "dev/wire")
	stage.call("confirm_edit", "0.1x+1.9")
	await _frames(3)
	_check(bool(towers["t2"]["powered"]), "The straight wire carries current again")
	# Re-editing opens with the Graph's own role, whatever is chosen now.
	_ctrl_key(KEY_Q)
	await process_frame
	player.position = Vector2(600, 610)
	await _frames(4)
	stage.call("open_edit", "dev/wire")
	_check(String(stage.get("edit_role")) == "electric" and String(stage.get("current_role")) == "simple", "A drawn Graph opens with its own role")
	stage.call("_close_edit")
	# Wind: walking into the path floats the body along it up to the ledge.
	_ctrl_key(KEY_R)
	await process_frame
	player.position = Vector2(1640, 610)
	await _frames(4)
	stage.call("open_edit", "dev/wind")
	stage.call("confirm_edit", "0.55x")
	var wind: GraphPlatform = (stage.get("edit_graphs") as Dictionary)["dev/wind"]
	_check(wind.collision_body.collision_layer == 0 and ((stage.get("wind_marks") as Dictionary)["dev/wind"] as Array).size() == 6, "Wind: no collision, flowing marks")
	stage.call("_place_body", box, Vector2(1770, 615), Vector2.ZERO)
	var box_y: float = box.position.y
	await _frames(40)
	_check((stage.get("wind_bodies") as Dictionary).has(box) and box.position.y < box_y - 60.0, "The wind lifts a box along the path too")
	await _frames(150)
	_check(not (stage.get("wind_bodies") as Dictionary).has(box) and is_equal_approx(box.gravity_scale, 1.0), "Past the end the box falls normally again")
	stage.call("_place_body", box, Vector2(300, 620), Vector2.ZERO)
	var floating: Callable = func() -> bool: return bool((stage.get("ride") as Dictionary).get("wind", false))
	# User feedback 2026-10-14: the wind carries only a body holding no arrow.
	Input.action_press("adv_right")
	await _wait_until(func() -> bool: return player.position.x > 1770.0, 60)
	_check(not floating.call(), "Walking through the wind path with → held: not caught")
	Input.action_release("adv_right")
	await _wait_until(floating, 30)
	_check(floating.call(), "Letting go of the arrow in the path: the wind catches the body")
	await _frames(10)
	Input.action_press("adv_left")
	await _frames(2)
	Input.action_release("adv_left")
	_check(not floating.call(), "An arrow while floating lets go of the wind")
	await _wait_until(func() -> bool: return bool(player.is_on_floor()), 90)
	await _walk_to(stage, 1755.0)
	await _wait_until(floating, 30)
	_check(floating.call(), "Standing still at the start of the path: caught again")
	# User 2026-10-18: a jump in the wind lets go with no jump, no catch before the floor.
	Input.action_press("adv_jump")
	await _frames(2)
	Input.action_release("adv_jump")
	_check(not floating.call() and player.velocity.y >= -1.0, "A jump while floating lets go, with no jump (vy %.0f)" % player.velocity.y)
	await _frames(8)
	_check(not floating.call(), "Not caught again before landing")
	await _wait_until(func() -> bool: return bool(player.is_on_floor()), 90)
	await _wait_until(floating, 30)
	_check(floating.call(), "Landed: the wind takes it again")
	var low_y: float = player.position.y
	await _frames(40)
	_check(floating.call() and player.position.y < low_y - 60.0, "It floats up along the path")
	await _capture("sa3-wind")
	await _wait_until(func() -> bool: return not floating.call(), 200)
	await _wait_until(func() -> bool: return bool(player.is_on_floor()), 90)
	_check(int(stage.get("active_flag")) == 1 and player.position.y < 340.0 and player.position.x > 2400.0, "The path end puts it on the ledge (%.0f, %.0f)" % [player.position.x, player.position.y])
	# Fuse: shape only, nothing to stand on; the wind marks go away.
	player = stage.get("player")
	player.position = Vector2(1640, 610)
	stage.call("_activate_flag", 0)
	stage.call("_respawn_at_flag")
	player.position = Vector2(1700, 610)
	await _frames(4)
	stage.call("open_edit", "dev/wind")
	_ctrl_key(KEY_E)
	await process_frame
	stage.call("confirm_edit", "0.55x")
	_check(wind.collision_body.collision_layer == 0 and not (stage.get("wind_marks") as Dictionary).has("dev/wind") and String((stage.get("graph_roles") as Dictionary)["dev/wind"]) == "fuse", "Fuse: no collision, no wind")
	# Other kinds: simple only.
	stage.call("load_zone", 2)
	await _frames(3)
	player = stage.get("player")
	player.position = Vector2(440, 610)
	await _frames(4)
	stage.call("open_edit", "dev/crumble")
	row = (stage.get("role_chips") as Control).get_node("Row")
	await process_frame
	_check(row.get_child_count() == 1 and (row.get_child(0) as Label).text.contains("단순 고정") and String(stage.get("edit_role")) == "simple", "A crumbling edit point shows simple only")
	stage.call("_close_edit")
	_ctrl_key(KEY_Q)
	await process_frame
	finished_steps += 1


## User feedback 2026-10-14: with a box overhead a slope up to 0.5 is walked
## as usual, steeper is hard (still climbable), so the wind is worth using.
func _carry_flow() -> void:
	var stage: Control = current_scene as Control
	stage.call("load_zone", 3)
	await _frames(3)
	var player: CharacterBody2D = stage.get("player")
	var box: RigidBody2D = (stage.get("boxes") as Array)[0]
	var climbs: Dictionary = {}
	for formula: String in ["0.4x", "0.8x"]:
		player.position = Vector2(1700, 610)
		await _frames(4)
		stage.call("open_edit", "dev/wind")
		stage.call("confirm_edit", formula) # A simple Graph (the role starts simple).
		for carrying: bool in [false, true]:
			player.position = Vector2(1850, 640 - 2.0 * float(formula.trim_suffix("x")) * 50.0 - 20.0) # x 2 on the Graph.
			stage.call("_place_body", box, player.position + Vector2(10, 0) if carrying else Vector2(300, 620), Vector2.ZERO)
			await _frames(8)
			if carrying:
				Input.action_press("adv_interact")
				await _frames(3)
			var start: float = player.position.x
			Input.action_press("adv_right")
			await _frames(30)
			Input.action_release("adv_right")
			climbs["%s %s" % [formula, carrying]] = player.position.x - start
			Input.action_release("adv_interact")
			await _frames(4)
			stage.call("_place_body", box, Vector2(300, 620), Vector2.ZERO)
	var easy: float = float(climbs["0.4x true"]) / float(climbs["0.4x false"])
	var hard: float = float(climbs["0.8x true"]) / float(climbs["0.8x false"])
	_check(easy > 0.55 and easy < 0.9, "Slope 0.4 with a box: a little slower (%.2f of empty-handed)" % easy)
	_check(hard > 0.1 and hard < 0.5 and hard < easy, "Slope 0.8 with a box: much slower, still climbs (%.2f of empty-handed)" % hard)
	# Hopping up the steep slope with the box is no faster than walking it.
	player.position = Vector2(1850, 640 - 2.0 * 0.8 * 50.0 - 20.0)
	stage.call("_place_body", box, player.position + Vector2(36, -32), Vector2.ZERO) # Beside it, up the slope.
	await _frames(12)
	Input.action_press("adv_interact")
	await _frames(3)
	var held_box: bool = stage.get("carried") == box
	var hop_start: float = player.position.x
	Input.action_press("adv_right")
	Input.action_press("adv_jump") # Held: a new jump on every landing.
	await _frames(30)
	Input.action_release("adv_jump")
	Input.action_release("adv_right")
	var hopped: float = player.position.x - hop_start
	Input.action_release("adv_interact")
	await _frames(4)
	_check(held_box and hopped <= float(climbs["0.8x true"]) * 1.15, "Hopping up with a box is no faster than walking (%.0f vs %.0f px)" % [hopped, float(climbs["0.8x true"])])
	# Pushing a box (not carried) uphill slows the same way.
	var pushes: Array[float] = []
	for spot: Vector2 in [Vector2(1300, 625), Vector2(1850, 640 - 2.0 * 0.8 * 50.0 - 20.0)]:
		player.position = spot
		var slope: float = 0.0 if spot.x < 1750.0 else 0.8
		stage.call("_place_body", box, spot + Vector2(36, -36.0 * slope - 6.0), Vector2.ZERO)
		await _frames(12)
		var box_start: float = box.position.x
		Input.action_press("adv_right")
		await _frames(30)
		Input.action_release("adv_right")
		pushes.append(box.position.x - box_start)
		await _frames(4)
	_check(pushes[1] > 3.0 and pushes[1] < pushes[0] * 0.6, "Pushing a box up slope 0.8 is slower than on the flat (%.0f vs %.0f px)" % [pushes[1], pushes[0]])
	finished_steps += 1


## SA4a (2026-10-14): developer zone 5 — a dial (F held: ← → change a by 0.5,
## dotted preview, applied on release), the repair device (← → turn function
## cards, ↑ ↓ fix the broken k), the A/B lever (a Graph turning solid waits
## while a body is inside it). A death drops a held preview.
func _devices_flow() -> void:
	var stage: Control = current_scene as Control
	stage.call("load_zone", 4)
	await _frames(3)
	var dials: Dictionary = stage.get("dials")
	var repairs: Dictionary = stage.get("repairs")
	var dial_graph: GraphPlatform = dials["d1"]["graph"]
	_check(is_equal_approx(float(dials["d1"]["value"]), 2.0) and dial_graph.formula == "(2.0)*sin(x)", "Dial starts at a = 2 (%s)" % dial_graph.formula)
	var player: CharacterBody2D = stage.get("player")
	player.position = Vector2(450, 610)
	await _frames(4)
	_check((stage.get("interact_hint") as Label).visible, "F hint at the dial")
	var stand_x: float = player.position.x
	Input.action_press("adv_interact")
	await _frames(2)
	for press: int in range(4):
		Input.action_press("adv_left")
		await _frames(1)
		Input.action_release("adv_left")
		await _frames(1)
	var preview: GraphPlatform = dials["d1"]["preview"]
	_check(preview.visible and float(dials["d1"]["pending"]["value"]) == 0.0 and dial_graph.formula == "(2.0)*sin(x)", "While F is held: dotted preview a = 0, the real Graph unchanged")
	_check((preview.graph_line.texture != null) and absf(player.position.x - stand_x) < 2.0, "The preview is dotted and the player stays put")
	await _capture("sa4a-dial")
	Input.action_release("adv_interact")
	await _frames(2)
	_check(dial_graph.formula == "(0.0)*sin(x)" and not preview.visible, "Releasing F applies a = 0")
	var start_deaths: int = int(stage.get("deaths")) # Earlier steps already died (full run).
	await _walk_until(func() -> bool: return int(stage.get("active_flag")) == 0 or int(stage.get("deaths")) > start_deaths, 200)
	_check(player.position.x > 1010.0 and int(stage.get("active_flag")) == 0, "The flat bridge is walked to flag 1")
	# Repair: tan → sin (one card right), k −2 → 0 (↑ ↑ ↑ ↑).
	var repair_graph: GraphPlatform = repairs["r1"]["graph"]
	player.position = Vector2(1150, 610)
	await _frames(4)
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_press("adv_left")
	await _frames(1)
	Input.action_release("adv_left")
	await _frames(1)
	_check(String(repairs["r1"]["pending"]["f"]) == "cos", "← turns one card back (tan → cos)")
	Input.action_press("adv_left")
	await _frames(1)
	Input.action_release("adv_left")
	await _frames(1)
	for press: int in range(4):
		_physical(KEY_UP, true)
		await _frames(1)
		_physical(KEY_UP, false)
		await _frames(1)
	var label: RichTextLabel = repairs["r1"]["label"]
	_check(String(repairs["r1"]["pending"]["f"]) == "sin" and is_equal_approx(float(repairs["r1"]["pending"]["k"]), 0.0) and label.text.contains("sin"), "Cards to sin, ↑ fixes k to 0 (%s)" % label.text.replace("
", " / "))
	await _capture("sa4a-repair")
	Input.action_release("adv_interact")
	await _frames(2)
	_check(repair_graph.formula == "(0.5)*sin(x-(0.0))+(0.0)", "Released: the repaired Graph (%s)" % repair_graph.formula)
	# Codex review SA4a: a menu or the Backspace window while F is still held
	# drops the preview, never applies it.
	for key: Key in [KEY_ESCAPE, KEY_BACKSPACE]:
		Input.action_press("adv_interact")
		await _frames(2)
		Input.action_press("adv_left")
		await _frames(1)
		Input.action_release("adv_left")
		await _frames(1)
		_key(key)
		await _frames(2)
		_check(repair_graph.formula == "(0.5)*sin(x-(0.0))+(0.0)" and not (repairs["r1"]["preview"] as GraphPlatform).visible and (stage.get("adjusting") as Dictionary).is_empty(), "%s with F held drops the preview" % OS.get_keycode_string(key))
		_key(KEY_ESCAPE) # Close the menu / the Backspace window.
		await process_frame
		Input.action_release("adv_interact")
		await _frames(2)
	# Held arrow riffles the cards.
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_press("adv_right")
	await _frames(40)
	Input.action_release("adv_right")
	var riffled: String = repairs["r1"]["pending"]["f"]
	_check(REPAIR_FUNCS_INDEX(riffled) >= 4, "Holding → riffles several cards (now %s)" % riffled)
	# A death while holding drops the preview; the flag return also puts the
	# device back to its flag-time state (flag 1 was passed before the repair).
	stage.call("_die", "test")
	await _frames(4)
	Input.action_release("adv_interact")
	await _frames(2)
	_check(repair_graph.formula == "(0.5)*tan(x-(0.0))+(-2.0)" and not (repairs["r1"]["preview"] as GraphPlatform).visible and (stage.get("adjusting") as Dictionary).is_empty(), "A death drops the held preview; the device is back to its flag-time state")
	# A/B: A (high shelf) solid, B (bridge) dotted; the lever swaps them; B waits
	# while the player is inside it.
	var phases: Array = stage.get("phases")
	_check(bool(phases[0]["solid"]) and not bool(phases[1]["solid"]), "Lever off: A solid, B dotted")
	var blocker: RigidBody2D = stage.call("_add_object", Vector2(2100, 640), false) # Held inside where B will be.
	(stage.get("boxes") as Array).append(blocker)
	blocker.freeze = true
	player = stage.get("player")
	player.position = Vector2(1900, 610)
	await _frames(3)
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await _frames(2)
	_check(bool((stage.get("levers") as Dictionary)["ab"]["on"]) and not bool(phases[0]["solid"]) and not bool(phases[1]["solid"]), "F on the lever with a box in B: A off, B waits (dotted)")
	stage.call("_place_body", blocker, Vector2(1800, 620), Vector2.ZERO)
	await _frames(3)
	_check(bool(phases[1]["solid"]), "Box out of B: B turns solid")
	await _capture("sa4a-ab")
	await _walk_until(func() -> bool: return player.position.x > 2420.0 or player.position.y > 700.0, 200)
	_check(player.position.x > 2420.0, "Across the B bridge")
	finished_steps += 1


func REPAIR_FUNCS_INDEX(name: String) -> int:
	return ["sin", "cos", "tan", "sqrt", "abs", "exp", "log", "x", "x2", "x3"].find(name)


func _menu_text_button(root_node: Node, text: String) -> Button:
	for button: Node in root_node.find_children("*", "Button", true, false):
		if (button as Button).text == text:
			return button as Button
	return null


## User feedback 2026-10-14: "체크포인트로", outlines apart from the zone
## restart, zone and flag jumps in their own rows; device formulas over the
## Graphs and text-only F hints.
func _menu_flow() -> void:
	PROGRESS.set_dev_mode(true)
	var stage: Control = current_scene as Control
	stage.call("load_zone", 4)
	await _frames(3)
	# R3-3 (UI list 16): the key guide folds a few seconds after the zone starts;
	# the guide key (K) opens it and folds it again; the folded tab never fades.
	var art: GDScript = preload("res://scripts/adventure_art.gd")
	art.set("guide_choice", "auto")
	var guide: PanelContainer = stage.get("key_guide")
	_check((guide.get_node("Text") as Control).visible, "Key guide: full lines when the zone starts")
	stage.set("_guide_since", Time.get_ticks_msec() - 7000)
	await _frames(2)
	_check(not (guide.get_node("Text") as Control).visible and (guide.get_node("Folded") as Label).visible and (guide.get_node("Folded") as Label).text.begins_with("K"), "Key guide: folded into the K tab after a few seconds")
	_key(KEY_K)
	await _frames(2)
	_check((guide.get_node("Text") as Control).visible and String(art.get("guide_choice")) == "open", "Key guide: K opens it (and it stays open)")
	_key(KEY_K)
	await _frames(2)
	_check((guide.get_node("Folded") as Label).visible and String(art.get("guide_choice")) == "closed", "Key guide: K folds it again")
	art.set("guide_choice", "auto")
	_key(KEY_ESCAPE)
	await process_frame
	var menu: Control = stage.get("menu")
	var jump: VBoxContainer = stage.get("menu_jump")
	_check(_menu_text_button(menu, "체크포인트로") != null and _menu_text_button(menu, "깃발에서 다시") == null, "Menu: 체크포인트로")
	var titles: Array[String] = []
	for child: Node in jump.get_children():
		if child is Label:
			titles.append((child as Label).text)
	_check(titles == ["개발자 · 구역 이동", "개발자 · 깃발 이동"] and _menu_text_button(jump, "구역 다시 시작") != null, "Zone and flag rows apart, a zone restart button (%s)" % ", ".join(titles))
	var outlines: CheckButton = jump.find_child("CollisionOutlines", true, false) as CheckButton
	outlines.button_pressed = true
	await _frames(2)
	_check(debug_collisions_hint and menu.visible and outlines.text == "충돌 경계 보기", "Outlines switch on at once, the menu stays")
	await _capture("menu-dev")
	outlines.button_pressed = false
	_menu_text_button(jump, "구역 다시 시작").pressed.emit()
	await _frames(3)
	_check(not menu.visible and int(stage.get("zone_index")) == 4, "Zone restart reloads this zone")
	var dial_label: RichTextLabel = (stage.get("dials") as Dictionary)["d1"]["formula_label"]
	_check(dial_label.text.contains("sin(x)") and dial_label.text.contains("[color="), "The dial Graph shows its formula, the coefficient coloured (%s)" % dial_label.text)
	var player: CharacterBody2D = stage.get("player")
	player.position = Vector2(1150, 610)
	await _frames(4)
	await process_frame # The hint text is set on a drawn frame.
	await process_frame
	var hint: Label = stage.get("interact_hint")
	_check(hint.visible and hint.text.contains("함수") and hint.modulate.a < 1.0 and hint.get_theme_stylebox("normal") is StyleBoxEmpty, "F hint at the repair device: text only, semi-transparent (%s)" % hint.text)
	PROGRESS.set_dev_mode(false)
	finished_steps += 1


func _hold_device(arrow: Key) -> void:
	Input.action_press("adv_interact")
	await _frames(2)
	if arrow != KEY_NONE:
		_physical(arrow, true)
		await _frames(2)
		_physical(arrow, false)
		await _frames(1)


## SA4b (2026-10-14): developer zone 6 — gravity (F + arrow, applied on
## release; boxes follow; a ceiling device brings it back down), derivative
## and integral devices (preview while held, F + ↓ resets, any number of
## times, the integral keeps the left end height), flag restore.
func _calculus_flow() -> void:
	PROGRESS.set_dev_mode(false)
	var stage: Control = current_scene as Control
	stage.call("load_zone", 5)
	await _frames(3)
	var player: CharacterBody2D = stage.get("player")
	player.position = Vector2(600, 610)
	await _frames(4)
	var box: RigidBody2D = stage.call("_add_object", Vector2(400, 620), false)
	(stage.get("boxes") as Array).append(box)
	await _hold_device(KEY_UP)
	_check(stage.get("gravity_dir") == Vector2.DOWN, "F + ↑ held: not applied yet")
	Input.action_release("adv_interact")
	await _frames(80) # About 1 s to fall 560 px.
	_check(stage.get("gravity_dir") == Vector2.UP and player.position.y < 120.0 and box.position.y < 120.0, "Released: gravity up, the player and the box fall to the ceiling (%.0f, %.0f)" % [player.position.y, box.position.y])
	await _capture("sa4b-gravity")
	await _walk_until(func() -> bool: return player.position.x > 1290.0, 300)
	_check(player.position.x > 1040.0 and player.position.y < 120.0, "Walking the ceiling past the tall wall")
	await _hold_device(KEY_DOWN)
	Input.action_release("adv_interact")
	await _frames(80)
	_check(stage.get("gravity_dir") == Vector2.DOWN and player.position.y > 600.0, "The ceiling device brings gravity back down (%.0f)" % player.position.y)
	# Derivative: x²/8 → x/4 → 1/4 (twice), F + ↓ resets.
	var calculus: Dictionary = stage.get("calculus")
	var dv: GraphPlatform = calculus["dv"]["graph"]
	player.position = Vector2(1500, 610)
	await _frames(4)
	await _hold_device(KEY_NONE)
	_check(String(calculus["dv"]["pending"]) != "" and (calculus["dv"]["preview"] as GraphPlatform).visible and dv.formula == "x^2/8", "Held: the derivative shows as a preview")
	await _capture("sa4b-derivative")
	Input.action_release("adv_interact")
	await _frames(2)
	var once: String = dv.formula
	await _hold_device(KEY_NONE)
	Input.action_release("adv_interact")
	await _frames(2)
	_check(once != "x^2/8" and is_equal_approx(dv.calculate_y(3.0), 0.25) and is_equal_approx(dv.calculate_y(7.0), 0.25), "Twice: x²/8 → %s → %s (constant 1/4)" % [once, dv.formula])
	await _hold_device(KEY_DOWN)
	Input.action_release("adv_interact")
	await _frames(2)
	_check(dv.formula == "x^2/8", "F + ↓: back to the map's Graph")
	await _hold_device(KEY_NONE)
	Input.action_release("adv_interact")
	await _hold_device(KEY_NONE)
	Input.action_release("adv_interact")
	await _frames(2)
	await _walk_until(func() -> bool: return int(stage.get("active_flag")) == 1, 300)
	_check(int(stage.get("active_flag")) == 1, "Over the flattened derivative bridge to flag 2")
	# Integral: keeps the left end height; twice reaches the ledge.
	var iv: GraphPlatform = calculus["iv"]["graph"]
	player.position = Vector2(2070, 610)
	await _frames(4)
	await _hold_device(KEY_NONE)
	Input.action_release("adv_interact")
	await _frames(2)
	_check(is_equal_approx(iv.calculate_y(0.0), 0.2) and is_equal_approx(iv.calculate_y(5.0), 1.2), "Integral of 0.2 keeps the start height: %s" % iv.formula)
	await _hold_device(KEY_NONE)
	Input.action_release("adv_interact")
	await _frames(2)
	_check(is_equal_approx(iv.calculate_y(0.0), 0.2) and is_equal_approx(iv.calculate_y(6.0), 0.2 + 1.2 + 3.6), "Twice: %s (5 units up at the ledge)" % iv.formula)
	await _capture("sa4b-integral")
	var shown: String = ((stage.get("calculus") as Dictionary)["iv"]["formula_label"] as RichTextLabel).text
	_check(shown == "y = 0.1x² + 0.2x + 0.2", "The formula over the Graph reads simply (%s)" % shown)
	# Codex review SA4b: no polynomial look for other functions; the integral
	# constant is not rounded; a held box's flag spot follows the gravity.
	_check(String(stage.call("_readable", "cos(20*pi*x)")) != "1" and String(stage.call("_readable", "1000000+sin(x)")).contains("sin"), "Functions never read as a polynomial")
	calculus["iv"]["formula"] = "0.004"
	_check(is_equal_approx(float(stage.call("_evaluate", stage.call("_calculus_step", "iv"), 0.0)), 0.004), "The integral keeps a small start height exactly")
	calculus["iv"]["formula"] = iv.formula
	var held_box: RigidBody2D = stage.call("_add_object", Vector2(300, 400), false)
	(stage.get("boxes") as Array).append(held_box)
	stage.set("gravity_dir", Vector2.UP)
	stage.set("carried", held_box)
	player.position = Vector2(1400, 75)
	var flag_state: Dictionary = (stage.get("_snapshot") as Dictionary).duplicate(true)
	stage.call("_take_snapshot")
	var spot: Vector2 = (stage.get("_snapshot") as Dictionary)["places"][(stage.get("boxes") as Array).size() - 1]
	_check(spot.is_equal_approx(Vector2(1400, 114)), "Gravity up: a held box is saved below the player, over its head (%s)" % spot)
	stage.set("carried", null)
	stage.set("gravity_dir", Vector2.DOWN)
	(stage.get("boxes") as Array).erase(held_box)
	(stage.get("object_tops") as Dictionary)[held_box].queue_free()
	(stage.get("object_tops") as Dictionary).erase(held_box)
	held_box.queue_free()
	stage.set("_snapshot", flag_state) # Keep the real flag-time state for the next check.
	# Flag restore: back to the flag-time Graphs and gravity.
	stage.call("_die", "test")
	await _frames(4)
	_check(is_equal_approx(iv.calculate_y(6.0), 0.2) and stage.get("gravity_dir") == Vector2.DOWN, "A flag return puts the integral Graph back (flag-time 0.2)")
	(stage.get("boxes") as Array).erase(box)
	(stage.get("object_tops") as Dictionary)[box].queue_free()
	(stage.get("object_tops") as Dictionary).erase(box)
	box.queue_free()
	# User feedback 2026-10-14: above an open ceiling only falling out the way
	# gravity pulls is a death — gravity down: up over the top and back down.
	await _frames(4)
	var above_deaths: int = int(stage.get("deaths"))
	player = stage.get("player")
	player.position = Vector2(2050, -120)
	player.velocity = Vector2.ZERO
	await _wait_until(func() -> bool: return bool(player.is_on_floor()), 120)
	_check(int(stage.get("deaths")) == above_deaths and player.position.y > 600.0, "Gravity down: above the zone top is no death, the body comes back down (%s)" % player.position)
	stage.call("set_gravity", Vector2.UP, true)
	player.position = Vector2(2050, -40)
	await _wait_until(func() -> bool: return int(stage.get("deaths")) > above_deaths, 60)
	_check(int(stage.get("deaths")) == above_deaths + 1, "Gravity up: falling out of the top is a death")
	await _frames(4)
	_check(stage.get("gravity_dir") == Vector2.DOWN, "The flag return puts gravity back down")
	finished_steps += 1


## R2 (2026-10-20): developer zone 8 — the extremum switch (only where the dial
## Graph is flat; a box resting there holds the gate), the tangent bridge (F on
## the curve: preview, release = bridge, F + ↓ takes it away, a flag return
## keeps the flag-time bridge) and the area lift (handles pick the interval,
## the lift rises by the area while stood on and comes back down).
func _r2_devices_flow() -> void:
	PROGRESS.set_dev_mode(false)
	var stage: Control = current_scene as Control
	stage.call("load_zone", 8)
	await _frames(3)
	var gates: Array = stage.get("gates")
	var switches: Dictionary = stage.get("extremums")
	_check(not bool(switches["e1"]["flat"]) and not bool(gates[0]["open"]), "Extremum switch: a = 0 puts no valley at x = 4, the gate is shut")
	await _walk_to(stage, 120.0)
	Input.action_press("adv_interact")
	await _frames(2)
	for press: int in range(8):
		Input.action_press("adv_right")
		await _frames(1)
		Input.action_release("adv_right")
		await _frames(1)
	Input.action_release("adv_interact")
	await _frames(3)
	_check(is_equal_approx(float((stage.get("dials") as Dictionary)["dx"]["value"]), 4.0) and bool(switches["e1"]["flat"]) and not bool(gates[0]["open"]), "Dial a = 4: the valley sits on the switch (armed), nothing on it yet")
	stage.call("_apply_device", "dial", "dx", {"value": 3.5})
	await _frames(2)
	_check(not bool(switches["e1"]["flat"]), "One dial step off (a = 3.5): the valley is not on the switch (review R2-2)")
	stage.call("_apply_device", "dial", "dx", {"value": 4.0})
	await _frames(2)
	var box: RigidBody2D = (stage.get("boxes") as Array)[0]
	var mark: Node2D = switches["e1"]["mark"]
	stage.call("_place_body", box, mark.position + Vector2(0, -60), Vector2.ZERO)
	await _wait_until(func() -> bool: return bool(switches["e1"]["on"]), 120)
	await _frames(3)
	_check(bool(switches["e1"]["on"]) and bool(gates[0]["open"]), "The box rests in the valley on the switch: the gate opens (box %s, switch %s)" % [box.position, mark.position])
	# Tangent bridge: F at the hill's top (x = 4) gives the level bridge.
	var player: CharacterBody2D = stage.get("player")
	player.position = Vector2(1200, 500)
	player.velocity = Vector2.ZERO
	await _wait_until(func() -> bool: return bool(player.is_on_floor()), 60)
	await _frames(2)
	var tangent: Dictionary = (stage.get("tangents") as Dictionary)["tg"]
	await _frames(10) # Settled on the top (window runs).
	Input.action_press("adv_interact")
	await _wait_until(func() -> bool: return String((stage.get("adjusting") as Dictionary).get("kind", "")) == "tangent", 30)
	_check(String((stage.get("adjusting") as Dictionary).get("kind", "")) == "tangent" and is_equal_approx(float((stage.get("adjusting") as Dictionary)["x0"]), 4.0) and (tangent["preview"] as GraphPlatform).visible, "F held on the curve's top: the tangent preview at x0 = 4 (player %s)" % player.position)
	Input.action_release("adv_interact")
	await _wait_until(func() -> bool: return (stage.get("adjusting") as Dictionary).is_empty(), 30)
	await _frames(2)
	var bridge: GraphPlatform = tangent["bridge"]
	_check(bridge.visible and absf(bridge.calculate_y(12.0) - 2.0) < 0.001 and bool(bridge.collision_active), "Released: a solid level bridge y = 2 (%s)" % bridge.formula)
	await _hold_device(KEY_DOWN)
	Input.action_release("adv_interact")
	await _frames(3)
	_check(not bridge.visible and not is_finite(float(tangent["x0"])), "F + ↓ takes the bridge away")
	await _tap_f()
	await _frames(2)
	_check(bridge.visible, "F again: the bridge is back")
	await _capture("r2-tangent")
	await _walk_to(stage, 1820.0)
	_check(player.position.y < 540.0 and int(stage.get("active_flag")) == 1, "Across the tangent bridge onto the ledge, flag 2 (%s)" % player.position)
	var deaths: int = int(stage.get("deaths"))
	stage.call("_die", "test")
	await _frames(4)
	_check(int(stage.get("deaths")) == deaths + 1 and bridge.visible and is_equal_approx(float(tangent["x0"]), 4.0), "A flag return keeps the flag-time tangent bridge")
	# Area lift: widen [0, 1] to [0, 4] (area 4), ride up 4 units.
	player = stage.get("player")
	await _walk_to(stage, 2040.0)
	Input.action_press("adv_interact")
	await _frames(2)
	for press: int in range(6):
		Input.action_press("adv_right")
		await _frames(1)
		Input.action_release("adv_right")
		await _frames(1)
	Input.action_release("adv_interact")
	await _frames(3)
	var lift: Dictionary = (stage.get("lifts") as Dictionary)["al"]
	_check(is_equal_approx(float((stage.get("ranges") as Dictionary)["al"]["high"]), 4.0) and absf(float(lift["area"]) - 4.0) < 0.001, "The right handle widens [0, 4]: area 4 (%.3f)" % float(lift["area"]))
	await _walk_to(stage, 2350.0)
	var lift_body: AnimatableBody2D = lift["body"]
	await _wait_until(func() -> bool: return lift_body.position.y <= 450.5, 180)
	_check(lift_body.position.y <= 450.5 and player.position.y < 430.0, "Standing on it the lift rises 200 px (4 units) with the player (lift %.0f, player %.0f)" % [lift_body.position.y, player.position.y])
	await _capture("r2-lift")
	await _walk_to(stage, 2520.0)
	_check(player.position.x > 2410.0 and player.position.y < 440.0, "Off the lift onto the far ledge (%s)" % player.position)
	await _wait_until(func() -> bool: return lift_body.position.y >= 649.5, 180)
	_check(lift_body.position.y >= 649.5, "Left alone the lift comes back down")
	_check(int(stage.get("deaths")) == deaths + 1, "No unplanned deaths")
	# Picture last: a window resize mid-flow swallowed the next test F press (window runs only).
	player.position = Vector2(650, 600)
	await _frames(20)
	await _capture("r2-extremum")
	finished_steps += 1


## SA4c (2026-10-14): developer zone 7 — the cannon (F at it: function buttons (T2-D4),
## Shift + ← → on the lever turns it, F fires; the shot lights the target and
## the gate opens; terrain cuts the path; a flag return resets both) and the
## linked doors (F: out of the pair facing its way, at least walking speed; a
## box passes by touching).
func _cannon_flow() -> void:
	PROGRESS.set_dev_mode(false)
	var stage: Control = current_scene as Control
	stage.call("load_zone", 6)
	await _frames(3)
	var cannons: Dictionary = stage.get("cannons")
	var targets: Dictionary = stage.get("targets")
	var gates: Array = stage.get("gates")
	var player: CharacterBody2D = stage.get("player")
	player.position = Vector2(400, 610) # T2-D4: at the cannon itself (no pencil).
	await _frames(4)
	var window: Control = stage.get("cannon_window")
	_key(KEY_G)
	await _frames(2)
	_check(not window.visible, "T2-D4: the edit key no longer opens the cannon")
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await process_frame
	_check(window.visible and root.gui_get_focus_owner() is Button, "T2-D4: F at the cannon opens the function buttons, focused")
	await _capture("sa4c-window")
	var preview: Line2D = stage.get("_cannon_preview")
	_check(preview != null and preview.visible and preview.points == stage.call("_cannon_path", "c1", "x"), "T3-F7: the dotted preview shows y = x from the cannon")
	_key(KEY_RIGHT)
	await process_frame
	_check(preview.visible and preview.points == stage.call("_cannon_path", "c1", "x^2") and preview.points != stage.call("_cannon_path", "c1", "x"), "T3-F7: → moves the preview to y = x²")
	_key(KEY_LEFT)
	await process_frame
	_key(KEY_ENTER) # The first button: y = x.
	await process_frame
	await process_frame
	_check(not window.visible and String(cannons["c1"]["fn"]) == "x" and (cannons["c1"]["path"] as Line2D).points.size() > 2, "Enter picks y = x: the blue path shows")
	_check(not preview.visible, "T3-F7: the preview closes with the window")
	player.position = Vector2(470, 610)
	await _frames(4)
	var stand_x: float = player.position.x
	_physical(KEY_SHIFT, true)
	await _frames(1)
	Input.action_press("adv_left")
	await _frames(28)
	Input.action_release("adv_left")
	_physical(KEY_SHIFT, false)
	var turned: float = float(cannons["c1"]["angle"])
	_check(turned > 35.0 and turned < 50.0 and absf(player.position.x - stand_x) < 2.0, "Shift + ← turns the cannon up (%.0f°), the player stays" % turned)
	# y = x already rises 45° from the barrel: find the barrel angle whose path
	# passes closest to the target, as a player would aim.
	var best_angle: float = 0.0
	var best_gap: float = INF
	for step: int in range(-60, 61):
		cannons["c1"]["angle"] = fposmod(step * 0.5, 360.0)
		stage.call("_show_cannon", "c1")
		for point: Vector2 in (cannons["c1"]["path"] as Line2D).points:
			if point.distance_to(Vector2(800, 250)) < best_gap:
				best_gap = point.distance_to(Vector2(800, 250))
				best_angle = fposmod(step * 0.5, 360.0)
	cannons["c1"]["angle"] = best_angle
	stage.call("_show_cannon", "c1")
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await _wait_until(func() -> bool: return bool(targets["tc"]["on"]), 90)
	await _frames(2)
	_check(bool(targets["tc"]["on"]) and bool(gates[0]["open"]), "F fires: the shot lights the target and the gate opens")
	# Codex review SA4c: a wall appearing in flight stops the shot.
	stage.call("_set_target", "tc", false)
	stage.call("_fire", "c1")
	var wall: StaticBody2D = StaticBody2D.new()
	var wall_shape: CollisionShape2D = CollisionShape2D.new()
	var wall_box: RectangleShape2D = RectangleShape2D.new()
	wall_box.size = Vector2(20, 400)
	wall_shape.shape = wall_box
	wall.add_child(wall_shape)
	wall.position = Vector2(650, 400)
	(stage.get("world") as Node2D).add_child(wall)
	await _frames(70)
	_check(not bool(targets["tc"]["on"]) and (stage.get("shots") as Array).is_empty(), "A wall put up after firing stops the shot")
	# Codex review SA4c (2): a wall right in front of the target (within its
	# radius) stops the shot without lighting it.
	wall.position = Vector2(796, 250)
	wall_box.size = Vector2(2, 200)
	await _frames(2)
	stage.call("_fire", "c1")
	await _frames(70)
	_check(not bool(targets["tc"]["on"]), "A wall just in front of the target: the target stays off")
	wall.queue_free()
	stage.call("_set_target", "tc", true)
	await _frames(2)
	await _capture("sa4c-cannon")
	cannons["c1"]["angle"] = 300.0 # The path heads 15° down, into the floor.
	stage.call("_show_cannon", "c1")
	var path: PackedVector2Array = (cannons["c1"]["path"] as Line2D).points
	_check(path[path.size() - 1].y > 630.0 and path[path.size() - 1].x < 800.0, "Terrain cuts the path (%s)" % path[path.size() - 1])
	stage.call("_die", "test")
	await _frames(4)
	_check(not bool(targets["tc"]["on"]) and String(cannons["c1"]["fn"]).is_empty() and not bool(gates[0]["open"]), "A flag return (zone start) resets the cannon and the target")
	# Linked doors.
	player = stage.get("player")
	player.position = Vector2(1700, 610)
	await _frames(4)
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await _frames(30)
	_check(player.position.x > 2280.0 and player.position.y < 340.0, "F at door A: out of door B on the ledge, moving right (%s)" % player.position)
	await _capture("sa4c-portal")
	var box: RigidBody2D = (stage.get("boxes") as Array)[0]
	stage.call("_place_body", box, Vector2(1680, 620), Vector2.ZERO) # Touching door A.
	await _wait_until(func() -> bool: return box.position.x > 2200.0, 60)
	_check(box.position.x > 2280.0 and box.position.y < 340.0, "A box rolling into door A comes out of door B (%s)" % box.position)
	# User feedback 2026-10-14: holding a box the door does nothing (F is busy);
	# jumping with it and letting go of F with → throws it; F works again after.
	player = stage.get("player")
	player.position = Vector2(1560, 610)
	stage.call("_place_body", box, Vector2(1600, 620), Vector2.ZERO)
	await _frames(8)
	Input.action_press("adv_interact")
	await _frames(3)
	_check(stage.get("carried") == box and box.z_index > 0, "F held: the box is overhead, drawn in front")
	player.position = Vector2(1690, 610) # Inside door A while holding.
	await _frames(10)
	_check(player.position.x < 1800.0 and stage.get("carried") == box, "Holding a box, the linked door does nothing")
	# Codex review SA4c: ESC in the air with F and → still held keeps the box.
	player.position = Vector2(1400, 610)
	await _frames(4)
	Input.action_press("adv_jump")
	await _frames(8)
	Input.action_press("adv_right")
	_key(KEY_ESCAPE)
	await _frames(3)
	_check(stage.get("carried") == box and not (stage.get("thrown") as Dictionary).has(box), "The menu opened with F held does not throw the box")
	_key(KEY_ESCAPE)
	Input.action_release("adv_right")
	Input.action_release("adv_jump")
	await _frames(40)
	player.position = Vector2(1400, 610)
	await _frames(4)
	Input.action_press("adv_jump")
	await _frames(8)
	Input.action_press("adv_right")
	Input.action_release("adv_interact")
	await _frames(2)
	Input.action_release("adv_right")
	Input.action_release("adv_jump")
	var throw_x: float = player.position.x
	await _frames(40)
	_check(stage.get("carried") == null and box.position.x > throw_x + 120.0, "Jump + let go of F with →: the box is thrown (%.0f px ahead)" % (box.position.x - throw_x))
	await _frames(40)
	player.position = box.position + Vector2(-35, -10)
	await _frames(8)
	Input.action_press("adv_interact")
	await _frames(3)
	_check(stage.get("carried") == box, "After the throw F picks the box up again")
	Input.action_release("adv_interact")
	await _frames(2)
	# User report 2026-10-14: a box sent through first rests at door B's exit;
	# F at door A must still take the player through (the box moves on).
	stage.call("_place_body", box, Vector2(1680, 620), Vector2.ZERO)
	await _wait_until(func() -> bool: return box.position.x > 2200.0, 30)
	await _frames(60)
	player = stage.get("player")
	player.position = Vector2(1700, 610)
	await _frames(4)
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await _frames(10)
	_check(player.position.x > 2280.0 and player.position.y < 340.0 and box.position.x > player.position.x + 20.0, "Box sent first: F at door A still works, the box is moved on (%s, %s)" % [player.position, box.position])
	finished_steps += 1


## SA5 (2026-10-14): developer zone 8 — F at the wall button pops one clone out
## of the machine (you keep your body), C switches bodies (a held box
## is put down), the resting body presses a plate and can be stood on, any body
## dying sends you to the flag and the clone is gone.
func _clone_flow() -> void:
	PROGRESS.set_dev_mode(false)
	var stage: Control = current_scene as Control
	stage.call("load_zone", 7)
	await _frames(3)
	var original: CharacterBody2D = stage.get("player")
	original.position = Vector2(400, 610) # Walking past the machine makes nothing.
	await _frames(6)
	original.position = Vector2(470, 610)
	await _frames(6)
	_check(stage.get("clone") == null, "Standing in the machine alone makes no clone")
	original.position = Vector2(330, 610)
	await _frames(6)
	_check((stage.get("interact_hint") as Label).text == "F  분신 만들기", "F hint at the wall button")
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await _frames(3)
	var clone: CharacterBody2D = stage.get("clone")
	_check(clone != null and stage.get("player") == original and absf(clone.position.x - 470.0) < 20.0 and clone.position.y < 615.0, "F at the button: the clone pops up out of the machine; you keep your body (%s)" % (clone.position if clone != null else Vector2.ZERO))
	await _frames(40)
	_check(clone.collision_mask & 2 != 0 and original.collision_mask & 2 != 0 and absf(clone.position.y - 625.0) < 3.0, "It lands in the machine; both bodies collide with each other")
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await _frames(3)
	_check(stage.get("clone") == clone, "F again with a clone makes no second one")
	# C: carry a box, switch — the box is put down, you control the clone.
	original.position = Vector2(560, 610)
	await _frames(6)
	Input.action_press("adv_interact")
	await _frames(3)
	var box: RigidBody2D = (stage.get("boxes") as Array)[0]
	var carrying: bool = stage.get("carried") == box
	_key(KEY_C)
	await _frames(2)
	Input.action_release("adv_interact")
	_check(carrying and stage.get("carried") == null and stage.get("player") == clone and stage.get("clone") == original, "C puts the box down and switches to the clone")
	await _capture("sa5-clone")
	# The clone walks onto the plate; switch back: the resting clone holds it.
	stage.call("_place_body", box, Vector2(300, 620), Vector2.ZERO) # Out of the clone's way.
	original.position = Vector2(250, 610) # The resting body is solid: not in the clone's way either.
	await _walk_until(func() -> bool: return clone.position.x > 890.0, 200)
	await _frames(10)
	var plates: Dictionary = stage.get("plates")
	var gates: Array = stage.get("gates")
	_check(bool(plates["pc"]["on"]) and bool(gates[0]["open"]), "The clone on the plate opens the gate")
	_key(KEY_C)
	await _frames(10)
	_check(stage.get("player") == original and bool(plates["pc"]["on"]) and bool(gates[0]["open"]), "Switched back: the resting clone keeps the plate down")
	# Stand on the resting body's head to reach the 120 px ledge.
	clone.position = Vector2(1650, 610)
	original.position = Vector2(1650, 560)
	await _frames(20)
	_check(original.position.y < clone.position.y - 25.0 and bool(original.is_on_floor()), "Standing on the clone's head")
	Input.action_press("adv_jump")
	Input.action_press("adv_right")
	await _frames(40)
	Input.action_release("adv_jump")
	Input.action_release("adv_right")
	await _frames(10)
	_check(original.position.y < 520.0 and original.position.x > 1700.0, "From the clone's head the jump reaches the ledge (%s)" % original.position)
	# User video 2026-10-14: standing on the clone, switch to it — the body
	# underneath walks and jumps out from under (it was stuck, its speed piled
	# up and flung a body on the switch back).
	clone.position = Vector2(600, 625)
	original.position = Vector2(600, 594)
	await _frames(20)
	_key(KEY_C)
	await _frames(2)
	Input.action_press("adv_right")
	await _frames(8)
	Input.action_release("adv_right")
	_check(clone.position.x > 620.0, "Under the resting body, the controlled clone walks out (%.0f)" % clone.position.x)
	await _frames(20)
	_check(absf(original.position.y - 625.0) < 3.0 and absf(original.position.x - 600.0) < 3.0, "The resting body drops straight down, not carried (%s)" % original.position)
	clone.position = Vector2(600, 625)
	original.position = Vector2(600, 594)
	await _frames(20)
	var jump_from: float = clone.position.y
	Input.action_press("adv_jump")
	Input.action_press("adv_right")
	await _frames(12)
	Input.action_release("adv_jump")
	_check(clone.position.y < jump_from - 5.0 and clone.position.x > 630.0, "Under the resting body, a jump (the body on the head is a ceiling) still moves sideways (%s)" % clone.position)
	await _frames(40)
	Input.action_release("adv_right")
	await _frames(20)
	var rest_at: Vector2 = original.position
	_key(KEY_C)
	await _frames(30)
	_check(stage.get("player") == original and original.position.distance_to(rest_at) < 3.0 and absf(clone.velocity.x) < 1.0 and bool(clone.is_on_floor()), "Switching back flings no one (%s → %s, clone v %s)" % [rest_at, original.position, clone.velocity])
	# The resting body falling out = a death; back at the flag, no clone.
	var deaths: int = int(stage.get("deaths"))
	clone.position = Vector2(300, 900)
	await _frames(4)
	_check(int(stage.get("deaths")) == deaths + 1 and stage.get("clone") == null, "The clone dying sends you to the flag and the clone is gone")
	# Codex review SA5: gravity reaches the resting body; a clone made and
	# removed in the same frame leaves the single body's mask alone; the
	# resting body dies on a spike Graph.
	await _frames(3)
	original = stage.get("player")
	original.position = Vector2(330, 610)
	await _frames(4)
	stage.call("_make_clone", (stage.get("clone_devices") as Array)[0])
	clone = stage.get("clone")
	stage.call("set_gravity", Vector2.UP, true)
	_check(clone.get("gravity_direction") == Vector2.UP, "Gravity changes reach the resting clone")
	stage.call("set_gravity", Vector2.DOWN, true)
	stage.call("_respawn_at_flag")
	await _frames(3)
	_check(stage.get("clone") == null and (stage.get("player") as CharacterBody2D).collision_mask & 2 == 0, "A clone removed in the same frame: the single body's mask stays without layer 2")
	stage.call("load_zone", 2) # The spike Graph zone (SA2).
	await _frames(3)
	original = stage.get("player")
	original.position = Vector2(1040, 610)
	await _frames(4)
	stage.call("open_edit", "dev/spike")
	stage.call("confirm_edit", "0")
	var spike_clone: CharacterBody2D = stage.call("_new_body", Vector2(1225, 600), "Clone")
	stage.set("clone", spike_clone)
	var before_spikes: int = int(stage.get("deaths"))
	await _wait_until(func() -> bool: return int(stage.get("deaths")) > before_spikes, 40)
	await _frames(2) # The flag return (clone removal) runs on the next tick.
	_check(int(stage.get("deaths")) == before_spikes + 1 and stage.get("clone") == null, "The resting clone on a spike stretch dies")
	await _frames(3)
	_check((stage.get("player") as CharacterBody2D).collision_mask & 2 == 0, "One body again: layer 2 leaves the mask")
	finished_steps += 1


# ------------------------------------------ SA6 World 1 solves
# Each stage is played with real input (walk, jump, G + formula + Enter, F,
# Ctrl roles, Shift, C) from its first zone to the exit, with the design's
# example answers (docs/single_adventure_world1.md). No teleports.

## Holds ← or → until the body you control is past x (or the budget runs out).
func _walk_to(stage: Control, x: float, ticks: int = 900) -> void:
	var right: bool = (stage.get("player") as CharacterBody2D).position.x < x
	var action: String = "adv_right" if right else "adv_left"
	Input.action_press(action)
	for tick: int in range(ticks):
		await physics_frame
		if ((stage.get("player") as CharacterBody2D).position.x >= x) == right:
			break
	Input.action_release(action)
	await _frames(3)


## Holds → (or ←) with jump held until the condition holds.
func _hop_until(stage: Control, right: bool, condition: Callable, ticks: int) -> void:
	var action: String = "adv_right" if right else "adv_left"
	Input.action_press(action)
	Input.action_press("adv_jump")
	for tick: int in range(ticks):
		await physics_frame
		if condition.call():
			break
	Input.action_release("adv_jump")
	Input.action_release(action)
	await _frames(3)


## One jump while walking right from where the player is, until landing.
func _jump_right(stage: Control) -> void:
	Input.action_press("adv_right")
	Input.action_press("adv_jump")
	await _frames(4)
	Input.action_release("adv_jump")
	var player: CharacterBody2D = stage.get("player")
	# Codex review: the jump may carry into the next zone (a new Player): that
	# ends the wait too, never a call on the freed body.
	var id: int = player.get_instance_id() # An id, not the body: the lambda never holds a freed one.
	var zone: int = int(stage.get("zone_index"))
	var landed_or_moved: Callable = func() -> bool:
		var now: Object = instance_from_id(id)
		return now == null or int(stage.get("zone_index")) != zone or bool(stage.get("cleared")) or stage.get("player") == null or (stage.get("player") as Object).get_instance_id() != id or bool((now as CharacterBody2D).is_on_floor())
	await _wait_until(landed_or_moved, 90)
	_check(landed_or_moved.call(), "Jump right: landed, into the next zone or out of the exit (zone %d, %s)" % [int(stage.get("zone_index")), (stage.get("player") as Node2D).position if stage.get("player") != null else "-"])
	Input.action_release("adv_right")
	await _frames(2)


## Walks up to the box from the side the player is on and holds F.
func _grab_box(stage: Control, box: RigidBody2D) -> void:
	var player: CharacterBody2D = stage.get("player")
	await _walk_to(stage, box.position.x + (-36.0 if player.position.x < box.position.x else 36.0))
	Input.action_press("adv_interact")


## G at the pencil you stand on, an optional Ctrl role, the formula, Enter.
func _draw(stage: Control, id: String, formula: String, role: Key = KEY_NONE) -> void:
	_key(KEY_G)
	await process_frame
	_check(String(stage.get("editing_point")) == id, "G opens %s (standing %s)" % [id, stage.call("_standing_point")])
	if role != KEY_NONE:
		_ctrl_key(role)
		await process_frame
	var window: Control = stage.get("edit_window")
	(window.get("formula_input") as LineEdit).text = formula
	window.call("_on_text_changed", formula)
	window.call("try_confirm")
	await _frames(3)


func _tap_f() -> void:
	Input.action_press("adv_interact")
	await _frames(2)
	Input.action_release("adv_interact")
	await _frames(2)


func _next_zone(stage: Control, index: int, door_x: float) -> void:
	await _walk_until(func() -> bool: return int(stage.get("zone_index")) == index, 900)
	await _frames(3)
	_check(int(stage.get("zone_index")) == index, "Walked to the door of zone %d (x %.0f of %.0f)" % [index, (stage.get("player") as CharacterBody2D).position.x, door_x])


func _exit(stage: Control) -> void:
	await _walk_until(func() -> bool: return bool(stage.get("cleared")), 900)
	_check(bool(stage.get("cleared")), "Walked out of the exit: stage %s cleared" % stage.get("stage_id"))


func _open_world_stage(stage_id: String) -> Control:
	PROGRESS.set_dev_mode(false)
	PROGRESS.remember(1, stage_id)
	change_scene_to_file("res://scenes/single_adventure_stage.tscn")
	await process_frame
	await process_frame
	await _frames(3)
	return current_scene as Control


func _world1_flow(number: int) -> void:
	var stage: Control = await _open_world_stage("1-%d" % number)
	_check((stage.get("zone_label") as Label).text.begins_with("(월드1) 1 - %d · 구역 1 / 3" % number), "HUD title (%s)" % (stage.get("zone_label") as Label).text)
	var deaths: int = int(stage.get("deaths"))
	match number:
		1:
			await _walk_to(stage, 830.0)
			await _capture("w1-1-z1")
			await _draw(stage, "1-1/a", "0")
			await _walk_to(stage, 1700.0) # Difficulty pass 2026-10-18: a spike gap onto a higher step.
			await _jump_right(stage)
			await _next_zone(stage, 1, 2700.0)
			await _w1_1_rest(stage)
		2:
			await _w1_2(stage)
		3:
			await _w1_3(stage)
		4:
			await _w1_4(stage)
		5:
			await _w1_5(stage)
		6:
			await _w1_6(stage)
	var expected: int = 1 if number == 1 else 0 # 1-1 falls once on purpose (the Graph stays).
	_check(int(stage.get("deaths")) == deaths + expected, "1-%d: no unplanned deaths (%d)" % [number, int(stage.get("deaths")) - deaths])
	finished_steps += 1


## 1-1 zones 2 and 3 (the full run's entry flow walks zone 1 itself).
func _w1_1_rest(stage: Control) -> void:
	await _walk_to(stage, 930.0)
	await _draw(stage, "1-1/b", "x/4")
	await _capture("w1-1-z2")
	await _walk_to(stage, 1930.0) # Under the ceiling, then the second bridge.
	await _draw(stage, "1-1/b2", "0")
	await _next_zone(stage, 2, 2700.0)
	await _walk_to(stage, 530.0)
	await _draw(stage, "1-1/c", "-x/3")
	await _walk_to(stage, 1000.0)
	_check(int(stage.get("active_flag")) == 0, "Down the Graph onto the low island, flag 1")
	# Off the island's end before the second Graph: the spikes, back at the flag,
	# the first Graph still there.
	var deaths: int = int(stage.get("deaths"))
	await _walk_until(func() -> bool: return int(stage.get("deaths")) > deaths, 300)
	await _frames(3)
	_check(int(stage.get("deaths")) == deaths + 1 and (stage.get("player") as CharacterBody2D).position.distance_to(Vector2(1000, 520)) < 60.0 and ((stage.get("edit_graphs") as Dictionary)["1-1/c"] as GraphPlatform).visible, "Spikes: back at the flag, the drawn Graph stays")
	await _walk_to(stage, 1230.0)
	await _draw(stage, "1-1/d", "x/2")
	await _capture("w1-1-z3")
	await _walk_to(stage, 2030.0) # A gentle third slope up to the door ledge.
	await _draw(stage, "1-1/e", "x/8")
	await _exit(stage)


func _w1_2(stage: Control) -> void:
	# Zone 1: lever, then the box left on the plate.
	await _walk_to(stage, 500.0)
	await _tap_f()
	var gates: Array = stage.get("gates")
	_check(bool(gates[0]["open"]), "1-2: the lever opens the first gate")
	await _walk_to(stage, 850.0) # Difficulty pass 2026-10-18: a bridge over the spike pit first.
	await _draw(stage, "1-2/z", "0")
	await _walk_to(stage, 962.0)
	Input.action_press("adv_interact")
	await _frames(3)
	_check(stage.get("carried") != null, "1-2: the box overhead")
	await _walk_to(stage, 1408.0)
	Input.action_release("adv_interact")
	await _frames(30)
	_check(bool((stage.get("plates") as Dictionary)["p1"]["on"]) and bool(gates[1]["open"]), "1-2: the box on the plate holds the second gate open")
	await _capture("w1-2-z1")
	await _jump_right(stage) # Over the box left on the plate.
	_check(bool((stage.get("plates") as Dictionary)["p1"]["on"]) and (stage.get("player") as CharacterBody2D).position.x > 1450.0, "1-2: jumped over the box, it stays on the plate")
	await _next_zone(stage, 1, 2700.0)
	# Zone 2: hop over the ball, draw the slope, push the ball down onto the plate.
	var ball: RigidBody2D = (stage.get("balls") as Array)[0]
	await _walk_to(stage, 440.0)
	await _jump_right(stage)
	await _walk_to(stage, 830.0)
	await _draw(stage, "1-2/a", "-x/3")
	Input.action_press("adv_left")
	Input.action_press("adv_jump")
	await _wait_until(func() -> bool: return (stage.get("player") as CharacterBody2D).position.x < ball.position.x - 40.0, 120)
	Input.action_release("adv_jump")
	await _wait_until(func() -> bool: return bool((stage.get("player") as CharacterBody2D).is_on_floor()), 90)
	Input.action_release("adv_left")
	await _frames(2)
	await _walk_until(func() -> bool: return ball.position.x > 1000.0, 300)
	await _wait_until(func() -> bool: return bool((stage.get("plates") as Dictionary)["p2"]["on"]), 300)
	await _frames(40)
	_check(bool((stage.get("plates") as Dictionary)["p2"]["on"]) and bool((stage.get("gates") as Array)[0]["open"]), "1-2: the ball rolls down the drawn slope and stays on the plate (ball %s)" % ball.position)
	await _capture("w1-2-z2")
	await _walk_to(stage, 1700.0)
	await _hop_until(stage, true, func() -> bool: return (stage.get("player") as CharacterBody2D).position.x > 1900.0, 120)
	await _walk_to(stage, 2250.0) # A second bridge over the spikes past the gate.
	await _draw(stage, "1-2/c", "0")
	await _next_zone(stage, 2, 2700.0)
	# Zone 3: draw behind the low wall, R held over the bridge to the lever.
	await _walk_to(stage, 700.0)
	await _draw(stage, "1-2/b", "0")
	var blocks: int = int(stage.get("arrow_blocks"))
	_physical(KEY_R, true)
	await _jump_right(stage)
	await _walk_to(stage, 1500.0)
	await _capture("w1-2-z3")
	await _tap_f()
	await _wait_until(func() -> bool: return (stage.get("arrows") as Array).is_empty(), 300) # Arrows already flying still come.
	_physical(KEY_R, false)
	_check(bool((stage.get("levers") as Dictionary)["l3"]["on"]) and int(stage.get("arrow_blocks")) > blocks, "1-2: R blocked arrows on the bridge (%d), the lever stops the launcher" % (int(stage.get("arrow_blocks")) - blocks))
	_physical(KEY_R, true) # The second launcher never stops: R to the door.
	await _exit(stage)
	_physical(KEY_R, false)


func _w1_3(stage: Control) -> void:
	# Zone 1: a crumbling bridge walked without stopping, a spike bridge hopped.
	await _walk_to(stage, 440.0)
	await _draw(stage, "1-3/a", "0")
	await _walk_to(stage, 1000.0)
	_check(int(stage.get("active_flag")) == 0, "1-3: over the crumbling bridge to the flag")
	await _walk_to(stage, 1140.0)
	await _draw(stage, "1-3/b", "0")
	await _capture("w1-3-z1")
	_physical(KEY_R, true) # Difficulty pass 2026-10-18: arrows from the right while hopping.
	await _walk_to(stage, 1284.0)
	await _jump_right(stage)
	await _walk_to(stage, 1534.0)
	await _jump_right(stage)
	_check((stage.get("player") as CharacterBody2D).position.x > 1600.0, "1-3: two hops over the spike stretches")
	await _next_zone(stage, 1, 2700.0)
	_physical(KEY_R, false)
	# Zone 2: the box carried up the 6-unit cliff on the auto-move Graph, onto the plate.
	await _grab_box(stage, (stage.get("boxes") as Array)[0])
	await _frames(3)
	_check(stage.get("carried") != null, "1-3: the box overhead")
	await _walk_to(stage, 630.0)
	await _draw(stage, "1-3/c", "1.5x")
	await _walk_until(func() -> bool: return not (stage.get("ride") as Dictionary).is_empty(), 60)
	await _wait_until(func() -> bool: return (stage.get("ride") as Dictionary).is_empty(), 200)
	await _capture("w1-3-z2")
	await _wait_until(func() -> bool: return bool((stage.get("player") as CharacterBody2D).is_on_floor()), 90)
	_check((stage.get("player") as CharacterBody2D).position.y < 340.0 and stage.get("carried") != null, "1-3: the ride ends on the cliff top, the box still overhead")
	await _walk_to(stage, 1460.0)
	Input.action_release("adv_interact")
	await _frames(30)
	_check(bool((stage.get("plates") as Dictionary)["pa"]["on"]) and bool((stage.get("gates") as Array)[0]["open"]), "1-3: the box on the cliff-top plate opens the gate")
	await _jump_right(stage)
	await _next_zone(stage, 2, 2700.0)
	# Zone 3 (R2): a spike bridge (one long stretch to jump), then a crumbling gap.
	await _walk_to(stage, 540.0)
	await _draw(stage, "1-3/d", "0")
	await _walk_to(stage, 680.0)
	await _jump_right(stage)
	await _capture("w1-3-z3")
	await _walk_to(stage, 1050.0)
	_check(int(stage.get("active_flag")) == 0, "1-3: over the spike bridge's stretch to the flag")
	await _walk_to(stage, 1240.0)
	await _draw(stage, "1-3/e", "0")
	await _walk_to(stage, 2030.0) # A second crumbling bridge to the raised exit.
	await _draw(stage, "1-3/f", "x/6")
	await _exit(stage)


func _w1_4(stage: Control) -> void:
	# Zone 1: a wire through both terminals.
	await _walk_to(stage, 580.0)
	await _draw(stage, "1-4/a", "x/4+1.75", KEY_W)
	_check(bool((stage.get("towers") as Dictionary)["t2"]["powered"]) and bool((stage.get("gates") as Array)[0]["open"]), "1-4: the wire lights the receiving tower, the gate opens")
	await _capture("w1-4-z1")
	await _walk_to(stage, 1730.0) # Difficulty pass 2026-10-18: a crumbling bridge, a spike gap up a step.
	await _draw(stage, "1-4/g", "0")
	await _walk_to(stage, 2250.0)
	await _jump_right(stage)
	await _next_zone(stage, 1, 2700.0)
	# Zone 2: two wires chain three towers.
	await _walk_to(stage, 380.0)
	await _draw(stage, "1-4/b", "x/2+1.5", KEY_W)
	await _walk_to(stage, 590.0)
	await _draw(stage, "1-4/c", "-x/4+4.25", KEY_W)
	var towers: Dictionary = stage.get("towers")
	_check(bool(towers["t2"]["powered"]) and bool(towers["t3"]["powered"]) and bool((stage.get("gates") as Array)[0]["open"]), "1-4: power runs through the middle tower to the last one")
	await _capture("w1-4-z2")
	await _walk_to(stage, 1700.0) # Lever gate, a bridge, the box onto the plate.
	await _tap_f()
	_check(bool((stage.get("gates") as Array)[1]["open"]), "1-4: the lever opens the second gate")
	await _walk_to(stage, 2080.0)
	await _draw(stage, "1-4/h", "0", KEY_Q) # Back to a simple Graph after the wires (the role is kept).
	await _grab_box(stage, (stage.get("boxes") as Array)[0])
	await _frames(3)
	await _walk_to(stage, 2461.0)
	Input.action_release("adv_interact")
	await _frames(30)
	_check(bool((stage.get("plates") as Dictionary)["pb"]["on"]) and bool((stage.get("gates") as Array)[2]["open"]), "1-4: the box on the plate opens the third gate")
	await _jump_right(stage)
	await _next_zone(stage, 2, 2700.0)
	# Zone 3: wind up the cliff carrying the box, the box onto the high plate.
	await _walk_to(stage, 1180.0)
	await _draw(stage, "1-4/d", "1.2x", KEY_R)
	await _grab_box(stage, (stage.get("boxes") as Array)[0]) # Pushed along the way, wherever it is now.
	await _frames(3)
	_check(stage.get("carried") != null, "1-4: the box overhead")
	await _walk_to(stage, 1255.0) # To the start of the wind path, then hands off the arrows.
	await _wait_until(func() -> bool: return bool((stage.get("ride") as Dictionary).get("wind", false)), 30)
	await _capture("w1-4-z3")
	await _wait_until(func() -> bool: return (stage.get("ride") as Dictionary).is_empty(), 200)
	await _wait_until(func() -> bool: return bool((stage.get("player") as CharacterBody2D).is_on_floor()), 90)
	_check(stage.get("carried") != null and (stage.get("player") as CharacterBody2D).position.y < 340.0, "1-4: the wind carries the player and the box up to the ledge")
	await _walk_to(stage, 1808.0)
	Input.action_release("adv_interact")
	await _frames(30)
	_check(bool((stage.get("plates") as Dictionary)["pw"]["on"]) and bool((stage.get("gates") as Array)[0]["open"]), "1-4: the box on the high plate opens the gate")
	await _jump_right(stage) # Over the box left on the plate.
	# The ball set down on the live floor wire cuts it.
	var ball: RigidBody2D = (stage.get("balls") as Array)[0]
	await _walk_to(stage, ball.position.x - 48.0) # In reach, short of kicking it.
	Input.action_press("adv_interact")
	await _frames(3)
	_check(stage.get("carried") == ball, "1-4: the ball overhead")
	await _walk_to(stage, 2260.0)
	Input.action_release("adv_interact")
	await _frames(20)
	_check(not bool((stage.get("towers") as Dictionary)["tw"].get("powered", true)) or not bool((stage.get("wires") as Dictionary)["1-4/wire"]["powered"]), "1-4: the ball on the floor wire cuts it")
	await _jump_right(stage)
	await _walk_to(stage, 2580.0)
	await _jump_right(stage) # Up the step to the door.
	await _exit(stage)


func _w1_5(stage: Control) -> void:
	# Zone 1 (R2): dial a = 4 puts the valley on the extremum switch, the box
	# left there holds the gate; then repair tan → sin and k → 0.
	await _walk_to(stage, 450.0)
	Input.action_press("adv_interact")
	await _frames(2)
	for press: int in range(8):
		Input.action_press("adv_right")
		await _frames(1)
		Input.action_release("adv_right")
		await _frames(1)
	Input.action_release("adv_interact")
	await _frames(2)
	await _grab_box(stage, (stage.get("boxes") as Array)[0])
	await _frames(3)
	_check(stage.get("carried") != null, "1-5: the box overhead")
	await _walk_to(stage, 760.0)
	Input.action_release("adv_interact")
	var switches: Dictionary = stage.get("extremums")
	await _wait_until(func() -> bool: return bool(switches["e1"]["on"]), 120)
	await _frames(3)
	_check(bool(switches["e1"]["on"]) and bool((stage.get("gates") as Array)[0]["open"]), "1-5: the box rests in the valley on the switch, the gate opens")
	await _jump_right(stage) # Over the box.
	await _walk_to(stage, 1150.0)
	Input.action_press("adv_interact")
	await _frames(2)
	for press: int in range(2):
		Input.action_press("adv_left")
		await _frames(1)
		Input.action_release("adv_left")
		await _frames(1)
	for press: int in range(4):
		_physical(KEY_UP, true)
		await _frames(1)
		_physical(KEY_UP, false)
		await _frames(1)
	await _capture("w1-5-z1")
	Input.action_release("adv_interact")
	await _frames(2)
	_check(int(stage.get("active_flag")) == 0, "1-5: over the dial bridge to the flag")
	await _walk_to(stage, 2150.0) # Difficulty pass 2026-10-18: a spike gap up a step.
	await _jump_right(stage)
	await _next_zone(stage, 1, 2700.0)
	# Zone 2: gravity up over the wall, down at the ceiling device, A/B lever.
	await _walk_to(stage, 600.0)
	await _hold_device(KEY_UP)
	Input.action_release("adv_interact")
	await _frames(80)
	await _walk_to(stage, 1250.0)
	await _capture("w1-5-z2")
	await _hold_device(KEY_DOWN)
	Input.action_release("adv_interact")
	await _frames(80)
	_check((stage.get("player") as CharacterBody2D).position.y > 600.0 and (stage.get("player") as CharacterBody2D).position.x > 1040.0, "1-5: over the wall on the ceiling and back down")
	await _walk_to(stage, 1430.0)
	await _tap_f()
	await _frames(3)
	_check(bool(((stage.get("phases") as Array)[1] as Dictionary)["solid"]), "1-5: the lever makes B the bridge")
	await _walk_to(stage, 2250.0)
	await _jump_right(stage)
	await _next_zone(stage, 2, 2700.0)
	var ledges: Array[Node] = (stage.get("world") as Node).find_children("SpikeLedge*", "StaticBody2D", false, false)
	_check(ledges.size() == 2 and ledges.all(func(ledge: Node) -> bool: return ledge.has_node("HalfBlock")), "T2-D5: zone 3's two floating spike strips stand under solid half blocks (%d)" % ledges.size())
	# Zone 3 (R2): the tangent at x0 = 3 up to the ledge; the area lift (T1-F) needs area 7: [1.5, 5.5].
	await _walk_to(stage, 450.0)
	await _tap_f()
	var tangent: Dictionary = (stage.get("tangents") as Dictionary)["t1"]
	_check(is_equal_approx(float(tangent["x0"]), 3.0), "1-5: the tangent bridge from x0 = 3 (%s)" % tangent["x0"])
	await _walk_to(stage, 1250.0)
	_check((stage.get("player") as CharacterBody2D).position.y < 465.0 and int(stage.get("active_flag")) == 1, "1-5: across the tangent bridge onto the ledge, flag 2")
	await _capture("w1-5-z3")
	await _walk_to(stage, 1520.0)
	await _wait_until(func() -> bool: return bool((stage.get("player") as CharacterBody2D).is_on_floor()), 90) # Down off the ledge first.
	Input.action_press("adv_interact")
	await _frames(2)
	for press: int in range(9):
		Input.action_press("adv_right")
		await _frames(1)
		Input.action_release("adv_right")
		await _frames(1)
	Input.action_release("adv_interact")
	await _frames(2)
	var lift: Dictionary = (stage.get("lifts") as Dictionary)["a1"]
	_check(absf(float(lift["area"]) - 7.5625) < 0.001 and not bool(lift["matched"]), "1-5: [0, 5.5] under 0.5x is 7.5625, not the target 7: the door stays locked (%.4f)" % float(lift["area"]))
	await _walk_to(stage, 1440.0)
	await _wait_until(func() -> bool: return bool((stage.get("player") as CharacterBody2D).is_on_floor()), 90)
	Input.action_press("adv_interact")
	await _frames(2)
	for press: int in range(3):
		Input.action_press("adv_right")
		await _frames(1)
		Input.action_release("adv_right")
		await _frames(1)
	Input.action_release("adv_interact")
	await _frames(2)
	_check(absf(float(lift["area"]) - 7.0) < 0.001 and bool(lift["matched"]), "1-5: [1.5, 5.5] is area 7, the target: the door opens (%.4f)" % float(lift["area"]))
	await _walk_to(stage, 2100.0)
	var lift_body: AnimatableBody2D = lift["body"]
	await _wait_until(func() -> bool: return lift_body.position.y <= 300.5, 240)
	_check(absf(lift_body.position.y - 300.0) < 0.5, "1-5: the lift stops at the door's sill (center %.1f)" % lift_body.position.y)
	await _exit(stage)


func _w1_6(stage: Control) -> void:
	# Zone 1: y = x, aim with Shift + ←, fire at the target; a bridge after the gate.
	await _walk_to(stage, 400.0) # T2-D4: F at the cannon itself.
	await _tap_f()
	await process_frame
	_key(KEY_ENTER)
	await _frames(2)
	await _walk_to(stage, 470.0)
	var cannons: Dictionary = stage.get("cannons")
	var best_angle: float = 0.0 # Where a player would aim: the path closest to the target.
	var best_gap: float = INF
	for step: int in range(0, 61):
		cannons["c1"]["angle"] = step * 1.5
		stage.call("_show_cannon", "c1")
		for point: Vector2 in (cannons["c1"]["path"] as Line2D).points:
			if point.distance_to(Vector2(800, 250)) < best_gap:
				best_gap = point.distance_to(Vector2(800, 250))
				best_angle = step * 1.5
	cannons["c1"]["angle"] = 0.0
	stage.call("_show_cannon", "c1")
	_physical(KEY_SHIFT, true)
	await _frames(1)
	Input.action_press("adv_left")
	await _wait_until(func() -> bool: return float(cannons["c1"]["angle"]) >= best_angle - 0.01, 200)
	Input.action_release("adv_left")
	_physical(KEY_SHIFT, false)
	await _tap_f()
	var targets: Dictionary = stage.get("targets")
	await _wait_until(func() -> bool: return bool(targets["tc"]["on"]), 90)
	await _frames(2)
	_check(bool(targets["tc"]["on"]) and bool((stage.get("gates") as Array)[0]["open"]), "1-6: the shot (%.1f°) lights the target, the gate opens" % float(cannons["c1"]["angle"]))
	# Difficulty pass 2026-10-18: a second target at another angle.
	var second_angle: float = 0.0
	var second_gap: float = INF
	var keep: float = float(cannons["c1"]["angle"])
	for step: int in range(0, 61):
		cannons["c1"]["angle"] = step * 1.5
		stage.call("_show_cannon", "c1")
		for point: Vector2 in (cannons["c1"]["path"] as Line2D).points:
			if point.distance_to(Vector2(545, 200)) < second_gap:
				second_gap = point.distance_to(Vector2(545, 200))
				second_angle = step * 1.5
	cannons["c1"]["angle"] = keep
	stage.call("_show_cannon", "c1")
	_physical(KEY_SHIFT, true)
	await _frames(1)
	var turn: String = "adv_right" if second_angle < keep else "adv_left"
	Input.action_press(turn)
	await _wait_until(func() -> bool: return absf(float(cannons["c1"]["angle"]) - second_angle) < 0.8, 200)
	Input.action_release(turn)
	_physical(KEY_SHIFT, false)
	await _tap_f()
	await _wait_until(func() -> bool: return bool(targets["tc2"]["on"]), 90)
	await _frames(2)
	_check(bool(targets["tc2"]["on"]) and bool((stage.get("gates") as Array)[1]["open"]), "1-6: the second shot (%.1f°, gap %.0f) opens the second gate" % [float(cannons["c1"]["angle"]), second_gap])
	await _capture("w1-6-z1")
	await _walk_to(stage, 1537.0) # R2: the tangent from x0 = 1.75 up to the raised far side.
	await _tap_f()
	_check(is_equal_approx(float((stage.get("tangents") as Dictionary)["t6"]["x0"]), 1.75), "1-6: the tangent bridge from x0 = 1.75 (%s)" % (stage.get("tangents") as Dictionary)["t6"]["x0"])
	await _next_zone(stage, 1, 2700.0)
	# Zone 2: push the box into door A, follow with F, the box onto the plate.
	var box: RigidBody2D = (stage.get("boxes") as Array)[0]
	await _walk_until(func() -> bool: return box.position.x > 2100.0, 900)
	await _frames(40)
	_check(box.position.x > 2100.0 and box.position.y < 340.0, "1-6: the pushed box comes out of door B on the ledge (%s)" % box.position)
	await _walk_to(stage, 1700.0)
	await _tap_f()
	await _frames(30)
	var player: CharacterBody2D = stage.get("player")
	_check(player.position.y < 340.0, "1-6: F at door A takes the player up too")
	_physical(KEY_R, true) # Arrows along the ledge now.
	var right: bool = box.position.x > player.position.x
	await _walk_to(stage, box.position.x + (-36.0 if right else 36.0))
	Input.action_press("adv_interact")
	await _frames(3)
	_check(stage.get("carried") == box, "1-6: the box overhead on the ledge")
	await _walk_to(stage, 2410.0 if player.position.x < 2450.0 else 2490.0)
	Input.action_release("adv_interact")
	await _frames(30)
	_check(bool((stage.get("plates") as Dictionary)["pp"]["on"]) and bool((stage.get("gates") as Array)[0]["open"]), "1-6: the box on the plate opens the gate (box %s)" % box.position)
	await _capture("w1-6-z2")
	if (stage.get("player") as CharacterBody2D).position.x < box.position.x:
		await _jump_right(stage) # Over the box left on the plate.
	await _next_zone(stage, 2, 2730.0)
	_physical(KEY_R, false)
	# Zone 3: a clone by the step, up on its head; the clone onto the plate.
	await _walk_to(stage, 250.0)
	await _tap_f()
	await _frames(40)
	var original: CharacterBody2D = stage.get("player")
	var clone: CharacterBody2D = stage.get("clone")
	_check(clone != null, "1-6: F at the button makes the clone")
	_key(KEY_C)
	await _frames(2)
	await _walk_to(stage, 990.0, 300)
	_key(KEY_C)
	await _frames(2)
	_check(stage.get("player") == original, "1-6: back to the first body")
	await _walk_to(stage, 940.0)
	await _hop_until(stage, true, func() -> bool: return original.position.x > 1020.0 and bool(original.is_on_floor()) and original.position.y < 520.0, 240)
	_check(original.position.y < 520.0, "1-6: up the 120 px step from the clone's head (%s)" % original.position)
	_key(KEY_C)
	await _frames(2)
	await _walk_to(stage, 752.0, 300)
	await _frames(10)
	_check(bool((stage.get("plates") as Dictionary)["pc"]["on"]), "1-6: the clone on the plate")
	_key(KEY_C)
	await _frames(10)
	_check(stage.get("player") == original and bool((stage.get("gates") as Array)[0]["open"]), "1-6: the resting clone holds the gate open")
	await _capture("w1-6-z3a")
	# The live wire over the shelf: the wind floats the box up first; it lands
	# in the wire and cuts it, then the player rides the same wind.
	await _walk_to(stage, 1400.0)
	await _walk_to(stage, 1540.0)
	await _draw(stage, "1-6/b", "0.6x", KEY_R)
	var wires: Dictionary = stage.get("wires")
	_check(bool(wires["1-6/wire"]["powered"]), "1-6: the map wire is live")
	box = (stage.get("boxes") as Array)[0]
	await _frames(20)
	if not (stage.get("wind_bodies") as Dictionary).has(box): # Not pushed into the wind on the way: carry it there.
		await _grab_box(stage, box)
		await _frames(3)
		_check(stage.get("carried") == box, "1-6: the box overhead")
		await _walk_to(stage, 1575.0)
		Input.action_release("adv_interact")
	await _wait_until(func() -> bool: return box.position.x > 1990.0 and box.linear_velocity.length() < 1.0 and not (stage.get("wind_bodies") as Dictionary).has(box), 400)
	await _frames(10)
	_check(not bool(wires["1-6/wire"]["powered"]) and box.position.x > 1990.0 and box.position.y < 330.0, "1-6: the box floats up, lands in the wire and cuts it (box %s)" % box.position)
	await _capture("w1-6-z3b")
	await _walk_to(stage, 1605.0)
	await _wait_until(func() -> bool: return bool((stage.get("ride") as Dictionary).get("wind", false)), 30)
	await _wait_until(func() -> bool: return (stage.get("ride") as Dictionary).is_empty(), 200)
	await _wait_until(func() -> bool: return bool((stage.get("player") as CharacterBody2D).is_on_floor()), 90)
	player = stage.get("player")
	_check(player.position.y < 330.0 and player.position.x > 1990.0, "1-6: the wind sets the player on the shelf, no shock (%s)" % player.position)
	await _hop_until(stage, true, func() -> bool: return (stage.get("player") as CharacterBody2D).position.y < 235.0 and (stage.get("player") as CharacterBody2D).position.x > 2160.0, 120)
	await _exit(stage)
