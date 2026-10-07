extends SceneTree
## B1 Multiplayer Adventure flow with two real processes: Lobby → Host-only
## mode window → Adventure Stage Select (Host progress locks) → Stage 1 enters
## the placeholder 1-1 straight into PLAY (no EDIT) → both players move with
## real input/physics → menu back to Stage Select → mode window → Lobby.

const MARKS: String = "res://.godot/adventure/"
const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const PROGRESS: GDScript = preload("res://scripts/adventure_progress.gd")
var screen: Control
var transport: Node
var failures: Array[String] = []
var phases_seen: Array[String] = []

func _init() -> void:
	if "--test-port" in OS.get_cmdline_user_args():
		# Test-only port (same approach as the MP pair runner); production stays 7777.
		var source: GDScript = load("res://scripts/online_transport.gd")
		source.source_code = source.source_code.replace("const PORT: int = 7777", "const PORT: int = 17777")
		if source.reload() != OK:
			push_error("Test-port fixture compilation failed")
			quit(1)
			return
	_run.call_deferred()

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	# Never read or write the real player's progress file during checks.
	transport.set("adventure_progress_path", MARKS + "missing-progress.cfg")
	transport.changed.connect(func() -> void:
		if phases_seen.is_empty() or phases_seen.back() != transport.phase:
			phases_seen.append(transport.phase)
	)
	transport.message.connect(func(text: String) -> void: print(text))
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		_rules_checks()
		await _stack_physics_checks()
		_inventory_checks()
		_progress_checks()
		transport.host_session("호스트")
		await _host()
	else:
		transport.join_session("127.0.0.1", "손님")
		await _client()
	for action: String in ["move_left", "move_right", "jump", "ui_up"]:
		Input.action_release(action)
	transport.close_session()
	await process_frame
	current_scene = null
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("ADVENTURE B1 VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _check(value: bool, text: String) -> void:
	if not value:
		failures.append(text)

func _wait(predicate: Callable, text: String, timeout: int = 15000) -> void:
	var deadline: int = Time.get_ticks_msec() + timeout
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(bool(predicate.call()), text)
	if not failures.is_empty():
		for failure: String in failures:
			push_error(failure)
		print("ADVENTURE B1 VALIDATION FAILED")
		quit(1)
		await process_frame

func _mark(value: String) -> void:
	var file: FileAccess = FileAccess.open(MARKS + value + "-" + transport.role, FileAccess.WRITE)
	file.store_string("ready")
	file.close()

func _sync(value: String) -> void:
	_mark(value)
	var other: String = "client" if transport.role == "host" else "host"
	await _wait(func() -> bool: return FileAccess.file_exists(MARKS + value + "-" + other), "Both peers reached " + value)

func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func _hold(code: Key, pressed: bool) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = pressed
	Input.parse_input_event(key) # Real InputMap/Gameplay path, not moved transforms.

func _ticks(count: int) -> void:
	for index: int in range(count):
		await physics_frame
		await process_frame

func _stage() -> Control:
	return screen.get("coop_stage") as Control

func _body(slot: int) -> CharacterBody2D:
	return _stage().get("players")[slot] as CharacterBody2D

## Optional screenshots (non-headless `--capture`) at both reference sizes.
func _capture(name: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	var sizes: Array[Vector2i] = [Vector2i(1280, 720)]
	if "--capture-1900" in OS.get_cmdline_user_args():
		sizes.append(Vector2i(1900, 960)) # Resizing live windows can stall a busy PC.
	for dimensions: Vector2i in sizes:
		root.size = dimensions
		await _ticks(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s%s-%s-%d.png" % [MARKS, name, transport.role, dimensions.x])
	root.size = Vector2i(1280, 720)
	await _ticks(2)

func _view(name: String) -> Control:
	return screen.get(name) as Control

func _rules_checks() -> void:
	_check(RULES.ZONE_SIZE == Vector2(2800, 700) and RULES.ZONE_SIZE / RULES.PIXELS_PER_UNIT == Vector2(56, 14), "Zone size 2800×700 = 56×14 units")
	_check(", ".join(RULES.zone_ids(1)) == "1-1, 1-2, 1-3" and ", ".join(RULES.zone_ids(3)) == "3-1, 3-2, 3-3" and RULES.zone_ids(4).is_empty(), "Three checkpoint zones per Stage, World 1 only")
	_check(RULES.is_boss_stage(3) and not RULES.is_boss_stage(1) and RULES.world_of(3) == 1, "Boss on Stage 3 of World 1")
	_check(RULES.has_content(1) and not RULES.has_content(2) and not RULES.zone_layout("1-1").is_empty(), "B1 content: placeholder 1-1 only")

## Offline real-physics check of the stacking rules on a StaticBody floor.
func _stack_physics_checks() -> void:
	var lab: Node2D = Node2D.new()
	root.add_child(lab)
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.position = Vector2(400, 700)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(800, 100)
	shape.shape = box
	floor_body.add_child(shape)
	lab.add_child(floor_body)
	var bodies: Array[CharacterBody2D] = []
	for slot: int in [1, 2]:
		var body: CharacterBody2D = (load("res://scenes/coop_player.tscn") as PackedScene).instantiate() as CharacterBody2D
		body.set("slot", slot)
		body.set("authoritative", true)
		body.set("player_mask", 3)
		body.position = Vector2(400, 635 - 30 * (slot - 1)) # Slot 2 on slot 1's head.
		lab.add_child(body)
		bodies.append(body)
	bodies[0].set("stack_partner", bodies[1])
	bodies[1].set("stack_partner", bodies[0])
	for frozen: bool in [true, false]:
		for step: int in range(20): # Settle both on the floor / head.
			await physics_frame
			for body: CharacterBody2D in bodies:
				body.call("simulate", 1.0 / 60.0, 0.0, false)
		var start_y: float = bodies[0].position.y
		var top_start: float = bodies[1].position.y
		bodies[0].set("partner_frozen", frozen)
		for step: int in range(10):
			await physics_frame
			bodies[0].call("simulate", 1.0 / 60.0, 0.0, step == 0)
			bodies[1].call("simulate", 1.0 / 60.0, 0.0, false)
			var gap: float = bodies[0].position.y - bodies[1].position.y
			if not frozen and gap > 15.0 and gap < 30.0:
				bodies[1].call("lift_by", gap - 30.0, bodies[0])
		if frozen:
			_check(absf(bodies[0].position.y - start_y) < 1.0 and absf(bodies[1].position.y - top_start) < 1.0, "Lower player cannot jump into the frozen editor on its head")
		else:
			_check(start_y - bodies[0].position.y > 30.0 and top_start - bodies[1].position.y > 30.0, "Lower player's jump lifts a non-editor on its head")
	lab.queue_free()
	await process_frame

func _inventory_checks() -> void:
	var inventory: RefCounted = load("res://scripts/adventure_inventory.gd").new()
	for kind: String in ["gravity", "key", "gravity", "shield", "bomb"]:
		inventory.call("add", kind)
	_check(not inventory.call("add", "fifth") and inventory.get("slots").size() == 4 and inventory.get("slots")[0]["count"] == 2, "Kinds stack in first-acquired order; four slots only")
	inventory.call("press", 1)
	inventory.call("press", 2)
	_check(inventory.get("selected") == 2, "Another slot key switches the selection")
	inventory.call("press", 1)
	_check(inventory.call("use_selected") == "key" and inventory.get("slots")[1]["kind"] == "shield" and inventory.get("selected") == -1, "Using the last of a kind pulls later slots forward")
	inventory.call("press", 0)
	_check(inventory.call("use_selected") == "gravity" and inventory.get("slots")[0]["count"] == 1 and inventory.get("selected") == 0, "Using one of a stack keeps the slot")

func _progress_checks() -> void:
	var path: String = MARKS + "progress-unit.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(PROGRESS.load_unlocked(path) == 1, "No progress file → Stage 1 open")
	_check(PROGRESS.record_clear(1, path) == 2 and PROGRESS.load_unlocked(path) == 2, "Clear Stage 1 → Stage 2 saved")
	_check(PROGRESS.record_clear(1, path) == 2, "Re-clear never lowers progress")
	_check(PROGRESS.record_clear(3, path) == 3 and PROGRESS.record_clear(9, path) == 3, "Last Stage clamps; invalid Stage ignored")
	_check(PROGRESS.SAVE_PATH != "user://stage_progress.cfg", "Separate from the SP puzzle progress file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _mode_window_checks(is_host: bool) -> void:
	await _wait(func() -> bool: return transport.phase == "stage_select" and _view("mode_screen").visible, "Lobby READY → mode window")
	_check(transport.game_mode == "" and not _view("stage_select_screen").visible and not _view("adventure_select").visible, "Only the mode window is shown")
	var adventure_button: Button = _view("mode_screen").get("adventure_button") as Button
	_check(adventure_button.disabled != is_host and (_view("mode_screen").get("legacy_button") as Button).disabled != is_host, "Only the Host can choose the mode")
	if not is_host:
		_check(screen.get_viewport().gui_get_focus_owner() == null, "Client mode window has no default focus (no accidental disconnect)")
	_check(transport.select_stage(1) == ERR_UNAUTHORIZED and transport.request_stage_enter() != OK, "No Stage choice/entry before a mode")

func _host() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Client joined")
	transport.set_ready(true)
	await _mode_window_checks(true)
	await _capture("mode")
	await _sync("mode-window")
	# Keyboard: Enter on the focused 모험 모드 button.
	_check((_view("mode_screen").get("adventure_button") as Button).has_focus(), "Host focus on 모험 모드")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.game_mode == "adventure" and _view("adventure_select").visible, "Host picks Adventure")
	_check(transport.adventure_unlocked == 1 and transport.selected_stage == 1, "Fresh Host progress: Stage 1 open")
	var select: Control = _view("adventure_select")
	await _key(KEY_RIGHT)
	await _wait(func() -> bool: return transport.selected_stage == 2, "→ selects Stage 2")
	_check((select.get("enter_button") as Button).disabled and transport.request_stage_enter() == ERR_UNAVAILABLE, "Locked Stage 2 cannot be entered")
	_check(transport.select_stage(4) == ERR_UNAUTHORIZED, "Only World 1 Stages")
	await _capture("select-locked")
	await _sync("stage-2-selected")
	await _sync("client-requested")
	await _ticks(10)
	_check(transport.selected_stage == 2 and transport.phase == "stage_select", "Client select/enter requests are ignored in Adventure")
	# ESC returns to the mode window; picking Adventure again starts at Stage 1.
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.game_mode == "" and _view("mode_screen").visible, "ESC → mode window")
	await _sync("back-to-mode")
	_check(transport.select_mode("adventure") == OK, "Host re-picks Adventure")
	await _wait(func() -> bool: return transport.selected_stage == 1 and _view("adventure_select").visible, "Stage 1 selected again")
	await _sync("adventure-again")
	# Enter acts on the focused button: 모드 선택으로 must not enter Stage 1.
	(select.get("mode_button") as Button).grab_focus()
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.game_mode == "" and transport.phase == "stage_select", "Enter on focused 모드 선택으로 → mode window, no entry")
	_check(transport.select_mode("adventure") == OK, "Host picks Adventure for entry")
	await _wait(func() -> bool: return _view("adventure_select").visible and (select.get("enter_button") as Button).has_focus(), "입장 has default focus")
	await _key(KEY_ENTER)
	await _play_checks()
	await _sync("pause-sent")
	await _ticks(10)
	_check(not transport.coop_paused and transport.phase == "play", "Adventure ignores the legacy shared pause request")
	await _edit_host()
	await _b3_host()
	await _sync("moved")
	await _wait(func() -> bool: return transport.phase == "stage_select" and _stage() == null and _view("adventure_select").visible and transport.game_mode == "adventure", "Client menu → shared Adventure Stage Select")
	await _sync("returned")
	_check(transport.select_mode("") == OK, "Back to the mode window")
	await _wait(func() -> bool: return _view("mode_screen").visible, "Mode window again")
	(_view("mode_screen").get("back_button") as Button).pressed.emit()
	await _wait(func() -> bool: return transport.phase == "lobby" and transport.game_mode == "" and (screen.get("lobby_panel") as Control).visible, "Mode window → Lobby")
	await _sync("lobby")

func _client() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Joined")
	transport.set_ready(true)
	await _mode_window_checks(false)
	_check(transport.select_mode("adventure") == ERR_UNAUTHORIZED, "Client cannot choose the mode")
	await _sync("mode-window")
	await _wait(func() -> bool: return transport.game_mode == "adventure" and transport.selected_stage == 2 and _view("adventure_select").visible, "Client mirrors Adventure / Stage 2")
	_check((_view("adventure_select").get("enter_button") as Button).disabled and (_view("adventure_select").get("right_button") as Button).disabled, "Client Adventure select is view-only")
	await _sync("stage-2-selected")
	_check(transport.select_stage(1) == ERR_UNAUTHORIZED, "Client cannot change the Stage directly")
	transport.request_flow("select", 1)
	transport.request_flow("enter")
	await _sync("client-requested")
	await _wait(func() -> bool: return transport.game_mode == "" and _view("mode_screen").visible, "Client follows the mode window")
	await _sync("back-to-mode")
	await _wait(func() -> bool: return transport.game_mode == "adventure" and transport.selected_stage == 1, "Client mirrors Stage 1")
	await _sync("adventure-again")
	await _play_checks()
	_check(transport.request_flow("pause") == OK, "Client can send the legacy pause request")
	await _sync("pause-sent")
	await _edit_client()
	await _b3_client()
	# Local menu: ESC → 스테이지 선택으로 (Client requests, Host executes).
	await _key(KEY_ESCAPE)
	var menu: Control = _stage().get("menu") as Control
	_check(menu.visible and (_stage().get("menu_resume") as Button).has_focus(), "ESC opens the local menu")
	await _sync("moved")
	(_stage().get("menu_leave") as Button).pressed.emit()
	await _wait(func() -> bool: return transport.phase == "stage_select" and _stage() == null and _view("adventure_select").visible, "Client back on Adventure Stage Select")
	await _sync("returned")
	await _wait(func() -> bool: return transport.phase == "lobby" and transport.game_mode == "", "Client follows to Lobby")
	await _sync("lobby")

const POINT: String = "1-1/edit/0"

func _window() -> Control:
	return _stage().get("edit_window") as Control

func _formula() -> LineEdit:
	return _window().get("formula_input") as LineEdit

func _graph() -> GraphPlatform:
	return _stage().get("edit_graphs")[POINT] as GraphPlatform

func _hint() -> Label:
	return _stage().get("edit_hints")[POINT] as Label

## Walk the own player with real keys until it reaches the target x.
func _walk_to(target: float) -> void:
	var own: int = transport.local_slot()
	for step: int in range(600):
		var dx: float = target - _body(own).position.x
		if absf(dx) < 6.0:
			break
		_hold(KEY_RIGHT, dx > 0.0)
		_hold(KEY_LEFT, dx < 0.0)
		await _ticks(1)
	_hold(KEY_RIGHT, false)
	_hold(KEY_LEFT, false)
	await _ticks(4)

func _type(text: String) -> void:
	for character: String in text:
		var key: InputEventKey = InputEventKey.new()
		key.pressed = true
		key.unicode = character.unicode_at(0)
		root.push_input(key, true)
	await process_frame

func _type_replace(text: String) -> void:
	_formula().grab_focus()
	_formula().select_all()
	await _key(KEY_BACKSPACE)
	await _type(text)

## Focus a keypad button by its label and activate it with Enter.
func _press_button(label: String) -> void:
	for button: Button in _window().get("buttons"):
		if button.text == label:
			button.grab_focus()
	await _key(KEY_ENTER)

func _edit_host() -> void:
	await _sync("edit-start")
	await _walk_to(400.0)
	await _wait(func() -> bool: return _hint().visible and _hint().text == "E 수정하기", "Hint E 수정하기 on the pencil")
	await _key(KEY_E)
	await _wait(func() -> bool: return transport.edit_owner == 1 and _window().visible, "E opens the editor after Host confirmation")
	_check((_stage().get("edit_grids")[POINT] as Node2D).visible and bool(_stage().get("_overview")) and _formula().has_focus(), "Editor: own grid, whole-zone view, typing focus")
	var x: float = _body(1).position.x
	_hold(KEY_RIGHT, true)
	await _ticks(15)
	_hold(KEY_RIGHT, false)
	_check(absf(_body(1).position.x - x) < 1.0, "Editor stands still")
	await _type("0.5x+1")
	await _wait(func() -> bool: return transport.edit_draft == "0.5x+1", "Draft for the screenshots")
	await _capture("edit-editor")
	await _type_replace("")
	await _wait(func() -> bool: return transport.edit_draft == "", "Empty line clears the draft")
	await _sync("p1-editing")
	await _sync("p2-busy-checked")
	_check(absf(_body(1).position.x - x) < 1.0 and _body(2).position.x - _body(1).position.x >= 29.0, "The frozen editor is a wall: the partner cannot push it")
	await _type("1")
	await _wait(func() -> bool: return transport.edit_draft == "1", "Typed draft reaches the Host state")
	await _sync("draft-seen")
	await _type_replace("sin(")
	await _key(KEY_BACKSLASH)
	_check(transport.edit_owner == 1 and transport.edit_graphs.is_empty() and (_window().get("error_label") as Label).text.contains("완전하지") and not _formula().text.contains("\\"), "Incomplete formula: warning, editor stays open, nothing confirmed")
	await _wait(func() -> bool: return transport.edit_draft == "", "Incomplete text clears the partner preview")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.edit_owner == 0 and not _window().visible and not bool(_stage().get("_overview")), "ESC cancels the draft; camera returns")
	_check(transport.edit_graphs.is_empty() and not _graph().visible and not (_stage().get("menu") as Control).visible, "Cancel keeps no Graph; ESC did not open the menu")
	await _key(KEY_E)
	await _wait(func() -> bool: return transport.edit_owner == 1 and _window().visible, "Re-open the editor")
	_check(_formula().text.is_empty(), "No confirmed formula yet → empty line")
	await _press_button("1")
	_check(_formula().text == "1", "Focused button + Enter inserts the token")
	await _press_button("◀")
	await _press_button("2")
	_check(_formula().text == "21", "◀ moves the caret left before inserting")
	await _press_button("⌫")
	_check(_formula().text == "1", "⌫ deletes before the caret")
	await _capture("edit-buttons")
	await _key(KEY_BACKSLASH)
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT) == "1" and transport.edit_owner == 0 and _graph().visible and _graph().collision_active, "Confirm key closes the editor with a real-collision Graph")
	await _sync("p1-confirmed")
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT) == "1.5" and _graph().formula == "1.5", "Client re-edit confirmed by the Host")
	await _sync("p2-confirmed")
	await _sync("p2-cleared") # P2 waits under the Graph's far end (B3 collision).
	# Real collision: run and jump onto y = 1.5 (75px above the floor).
	await _walk_to(820.0)
	_hold(KEY_RIGHT, true)
	_hold(KEY_UP, true)
	await _ticks(2)
	_hold(KEY_UP, false)
	await _ticks(45)
	_hold(KEY_RIGHT, false)
	await _wait(func() -> bool: return _body(1).is_on_floor() and _body(1).position.x > 905.0 and absf(_body(1).position.y - (640.0 - 75.0 - 15.0)) < 4.0, "P1 stands on the confirmed Graph (real collision)")
	await _sync("on-graph")

func _edit_client() -> void:
	await _sync("edit-start")
	await _sync("p1-editing")
	await _wait(func() -> bool: return transport.edit_owner == 1 and (_stage().get("edit_banner") as Control).visible and bool(_stage().get("_overview")), "Partner: banner and whole-zone view while P1 edits")
	_check(not _window().visible and not (_stage().get("edit_grids")[POINT] as Node2D).visible, "Partner has no edit window or grid")
	var x: float = _body(2).position.x
	_hold(KEY_RIGHT, true)
	await _ticks(10)
	_hold(KEY_RIGHT, false)
	_check(_body(2).position.x > x + 10.0, "Partner keeps moving while P1 edits")
	await _capture("edit-partner")
	await _walk_to(440.0) # Beside the editor: players collide (B3).
	await _wait(func() -> bool: return _hint().visible and _hint().text == "편집 사용 중입니다", "Busy hint on the pencil")
	await _key(KEY_E)
	_check(transport.request_adventure_edit("open", POINT) == OK, "Client may still send an open request")
	await _ticks(10)
	_check(transport.edit_owner == 1 and not _window().visible, "Host keeps one editor at a time")
	_hold(KEY_LEFT, true) # Walk into the editor from the side.
	await _ticks(20)
	_hold(KEY_LEFT, false)
	await _sync("p2-busy-checked")
	var preview: GraphPlatform = _stage().get("edit_previews")[POINT] as GraphPlatform
	await _wait(func() -> bool: return preview.visible and preview.formula == "1" and not preview.collision_active, "Partner sees the draft preview without collision")
	await _sync("draft-seen")
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT) == "1" and _graph().visible and _graph().collision_active and not bool(_stage().get("_overview")) and not preview.visible, "Confirmed Graph on the Client; camera back")
	await _sync("p1-confirmed")
	await _key(KEY_E)
	await _wait(func() -> bool: return transport.edit_owner == 2 and _window().visible, "Anyone can re-edit (Client)")
	_check(_formula().text == "1", "Re-edit starts from the confirmed formula")
	await _type_replace("1.5")
	await _key(KEY_BACKSLASH)
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT) == "1.5" and transport.edit_owner == 0 and _graph().formula == "1.5", "Client re-edit confirmed")
	await _sync("p2-confirmed")
	await _walk_to(1400.0) # Walks under the y=1.5 Graph, out of P1's way.
	await _sync("p2-cleared")
	await _sync("on-graph")
	await _wait(func() -> bool: return _body(1).position.y < 560.0, "Client sees P1 on the Graph")

func _b3_host() -> void:
	# P1 leaves the Graph and waits on the floor at x=600; P2 comes from x≈400.
	await _walk_to(600.0)
	await _wait(func() -> bool: return _body(1).is_on_floor() and _body(1).position.y > 600.0, "P1 back on the floor")
	await _sync("b3-p1-ready")
	var before: float = _body(1).position.x
	await _wait(func() -> bool: return _body(1).position.x < before - 20.0, "P2 walking into P1 pushes it (Host physics)", 20000)
	_check(_body(2).position.x - _body(1).position.x >= 29.0, "Side contact never overlaps the bodies")
	await _sync("b3-pushed")
	await _wait(func() -> bool: return _body(2).is_on_floor() and absf(_body(2).position.y - (_body(1).position.y - 30.0)) < 3.0 and absf(_body(2).position.x - _body(1).position.x) < 30.0, "P2 stands on P1's head", 20000)
	# The lower player's jump lifts the one on its head (user decision 2026-10-08).
	await _sync("b3-lift-start")
	var start_y: float = _body(2).position.y
	var lowest: float = start_y
	_hold(KEY_UP, true)
	await _ticks(2)
	_hold(KEY_UP, false)
	for tick: int in range(45):
		await _ticks(1)
		lowest = minf(lowest, _body(2).position.y)
	_check(start_y - lowest > 40.0, "P1's jump lifts P2 on its head (Host, rose %.1f)" % (start_y - lowest))
	await _wait(func() -> bool: return _body(1).is_on_floor() and absf(_body(2).position.y - (_body(1).position.y - 30.0)) < 3.0 and absf(_body(2).position.x - _body(1).position.x) < 30.0, "P2 lands back on P1's head after the lift")
	await _sync("b3-lift-end")
	var top_x: float = _body(2).position.x
	var p1_start: float = _body(1).position.x
	_hold(KEY_RIGHT, true)
	await _ticks(5)
	_hold(KEY_RIGHT, false)
	_check(absf(_body(2).position.x - top_x) < 2.0 and _body(1).position.x > p1_start + 15.0, "Lower P1 walks out; P2 on its head is not carried (P2 %.1f→%.1f, P1 %.1f→%.1f)" % [top_x, _body(2).position.x, p1_start, _body(1).position.x])
	await _sync("b3-head")

func _b3_client() -> void:
	# A/D/S/F are inventory slots in Adventure, never movement.
	var x: float = _body(2).position.x
	_hold(KEY_D, true)
	await _ticks(12)
	_hold(KEY_D, false)
	_check(absf(_body(2).position.x - x) < 1.0, "D does not move in Adventure (arrows only)")
	var inventory: RefCounted = _stage().get("inventory")
	inventory.call("clear")
	inventory.call("add", "gravity")
	await _key(KEY_A)
	_check(inventory.get("selected") == 0 and (_stage().get("slot_labels")[0] as Label).text.contains("gravity"), "A selects the first slot")
	await _key(KEY_A)
	_check(inventory.get("selected") == -1, "Same key clears the selection")
	inventory.call("clear")
	await _sync("b3-p1-ready")
	_hold(KEY_LEFT, true) # From the right side, into P1.
	await _wait(func() -> bool: return _marked_other("b3-pushed"), "Host saw the push", 20000)
	_hold(KEY_LEFT, false)
	await _sync("b3-pushed")
	# Jump onto P1's head: hold ← for a few ticks, then stop over it.
	_hold(KEY_UP, true)
	_hold(KEY_LEFT, true)
	await _ticks(2)
	_hold(KEY_UP, false)
	await _ticks(7)
	_hold(KEY_LEFT, false)
	await _sync("b3-lift-start")
	var start_y: float = _body(2).position.y
	var lowest: float = start_y
	_mark("b3-lift-end")
	while not FileAccess.file_exists(MARKS + "b3-lift-end-host"):
		lowest = minf(lowest, _body(2).position.y)
		await process_frame
	_check(start_y - lowest > 40.0, "Client P2 rises with the remote P1's jump (rose %.1f)" % (start_y - lowest))
	await _wait(func() -> bool: return absf(_body(2).position.y - (_body(1).position.y - 30.0)) < 3.0, "Client P2 rests on P1 again")
	await _sync("b3-lift-end")
	await _sync("b3-head")

func _marked_other(value: String) -> bool:
	_mark(value)
	return FileAccess.file_exists(MARKS + value + "-" + ("client" if transport.role == "host" else "host"))

func _play_checks() -> void:
	await _wait(func() -> bool: return transport.phase == "play" and _stage() != null and _stage().get_script() == load("res://scripts/adventure_stage.gd") and (_stage().get("players") as Dictionary).size() == 2, "Stage 1 → Adventure 1-1 PLAY")
	_check("edit" not in phases_seen and "play_preparing" not in phases_seen and transport.graph_states.is_empty(), "No EDIT/PLAY preparation phase in Adventure")
	var spawn: Vector2 = RULES.zone_layout("1-1")["spawn"]
	_check(_body(1).position.distance_to(spawn + Vector2(-20, 0)) < 1.0 and _body(2).position.distance_to(spawn + Vector2(20, 0)) < 1.0, "Both start at the zone spawn, side by side")
	await _wait(func() -> bool: return _body(1).position.y > 600 and _body(2).position.y > 600 and absf(_body(1).velocity.y) < 1.0, "Both land on the real floor")
	await _sync("landed")
	# Each peer walks its own player right with the real key path.
	var own: int = transport.local_slot()
	var start: float = _body(own).position.x
	_hold(KEY_RIGHT, true)
	await _ticks(40)
	_hold(KEY_RIGHT, false)
	_check(_body(own).position.x > start + 100.0, "Own player walks right by real input")
	await _sync("walked")
	var partner: int = 3 - own
	await _wait(func() -> bool: return _body(partner).position.x > spawn.x + 100.0, "Partner movement arrives (Host authority / snapshot)")
	var zoom: float = (_stage().get("camera") as Camera2D).zoom.y
	_check(is_equal_approx(zoom, maxf(_stage().size.y / RULES.ZONE_SIZE.y, 0.25)), "Camera shows the full zone height")
	await _capture("play")
	await _sync("captured")
