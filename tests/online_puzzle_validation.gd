extends "res://tests/online_adventure_validation.gd"
## MPZ-0 multiplayer puzzle with two real processes (2026-10-16): mode window →
## puzzle Stage Select → temporary Stage 1 EDIT → each player confirms its own
## Graphs (up to 2: add, remove, the limit) → READY both → the Host starts PLAY →
## each body stands only on its own Graph and passes the partner's → own coins
## and own exit only → R from both takes both back to EDIT (one R only asks) →
## the ESC menu's 편집으로 goes back at once → a held jump repeats → a fall
## restarts the attempt for both → both out: Clear → Stage Select. Real keys.

const PUZZLE: GDScript = preload("res://scripts/coop_graph_rules.gd")
const P1_FORMULA: String = "0.3*x+1.5"
const P2_FORMULA: String = "1"


func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set("adventure_progress_path", MARKS + "missing-progress.cfg")
	transport.message.connect(func(text: String) -> void: print(text))
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		_rule_checks()
		transport.host_session("호스트")
		await _puzzle_host()
	else:
		for attempt: int in range(10):
			if transport.join_session("127.0.0.1", "손님") == OK:
				var deadline: int = Time.get_ticks_msec() + 20000
				while transport.role == "connecting" and Time.get_ticks_msec() < deadline:
					await process_frame
			if transport.role == "client":
				break
			await create_timer(1.0).timeout
		await _puzzle_client()
	for action: String in ["move_left", "move_right", "jump", "ui_up"]:
		Input.action_release(action)
	transport.close_session()
	await process_frame
	current_scene = null
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("PUZZLE MPZ-0 VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)


func _rule_checks() -> void:
	var limits: Dictionary = PUZZLE.rules(2, 0.0, 20.0)
	_check(PUZZLE.validate_graph({"formula": "x", "domain": false, "min": 0.0, "max": 20.0}, limits).is_empty() and not PUZZLE.validate_graph({"formula": "x", "domain": true, "min": 5.0, "max": 25.0}, limits).is_empty() and not PUZZLE.validate_graph({"formula": "x+", "domain": false, "min": 0.0, "max": 20.0}, limits).is_empty(), "Graph entry rules: formula compiles, x range inside the grid")
	_check(PUZZLE.graph_owner("2:1") == 2 and PUZZLE.graph_index("2:1") == 1 and PUZZLE.graph_owner("3:0") == 0 and PUZZLE.graph_owner("1:9") == 0, "Graph ids: owner and index")
	var gravity: Dictionary = PUZZLE.item_result("differentiate", {"formula": "x^2", "domain": true, "min": 2.0, "max": 6.0}, 0.0, limits)
	_check(not String(gravity["formula"]).is_empty(), "An item result keeps the Graph's own x range")
	# Codex MPZ-0: a jump kept while waiting for ACKs never fires after the shared menu.
	var stage: Control = (load("res://scenes/coop_stage_1.tscn") as PackedScene).instantiate() as Control
	var client: Node = load("res://scripts/online_transport.gd").new()
	client.role = "client"
	client.remote_id = 1
	client.phase = "play"
	root.add_child(client)
	for index: int in range(client.MAX_INPUT_HISTORY):
		client.call("submit_player_input", 0.0, false)
	client.call("submit_player_input", 0.0, true) # Kept while waiting…
	stage.set("transport", client)
	stage.get("players")[1] = CharacterBody2D.new()
	stage.get("players")[2] = CharacterBody2D.new()
	client.set("remote_id", 1)
	client.set("coop_paused", true)
	stage.call("_physics_process", 1.0 / 60.0) # …the paused tick drops it.
	client.call("acknowledge_inputs", 200)
	client.set("coop_paused", false)
	_check(client.call("submit_player_input", 0.0, false) == OK and not bool(client.input_history.back()["jump"]), "Pause drops a jump kept while waiting (no jump after Resume)")
	for body: Node in (stage.get("players") as Dictionary).values():
		body.free()
	stage.free()
	client.free()


func _puzzle_stage() -> Control:
	return screen.get("coop_stage") as Control


func _in_edit() -> bool:
	return transport.phase == "edit" and _puzzle_stage() != null and _puzzle_stage().get_script() == load("res://scripts/coop_stage.gd")


func _own_graphs() -> Array:
	return (transport.graph_states.get(transport.local_slot(), {}) as Dictionary).get("graphs", [])


## Type into the stage's formula line and press Enter (real keys).
func _enter_formula(text: String) -> void:
	var line: LineEdit = _puzzle_stage().get("formula_input")
	line.grab_focus()
	line.select_all()
	await _key(KEY_BACKSPACE)
	await _type(text)
	await _ticks(2)
	await _key(KEY_ENTER)


func _walk_until(code: Key, done: Callable, ticks: int = 900) -> void:
	_hold(code, true)
	for step: int in range(ticks):
		await _ticks(1)
		if done.call():
			break
		if not Input.is_action_pressed("adv_right" if code == KEY_RIGHT else "adv_left"):
			_hold(code, true)
	_hold(code, false)
	await _ticks(2)


func _puzzle_body(slot: int) -> CharacterBody2D:
	return (_puzzle_stage().get("players") as Dictionary)[slot] as CharacterBody2D


func _landed(slot: int) -> bool:
	if not (_puzzle_stage().get("players") as Dictionary).has(slot):
		return false
	var body: CharacterBody2D = _puzzle_body(slot)
	return body.is_on_floor() or (transport.role == "client" and slot == 1 and absf(body.velocity.y) < 1.0)


func _puzzle_host() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Client joined", 30000)
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select" and _view("mode_screen").visible, "Lobby READY → mode window", 20000)
	await _sync("mode")
	await _click(_view("mode_screen").get("puzzle_button") as Control)
	await _wait(func() -> bool: return transport.game_mode == "puzzle" and (screen.get("stage_select_screen") as Control).visible, "Host clicks 퍼즐 모드 → puzzle Stage Select")
	_check(transport.select_mode("coop") == ERR_UNAUTHORIZED, "The archived Co-op id is not a mode")
	await _ticks(10)
	await _capture("puzzle-select")
	await _sync("select")
	_check(transport.request_stage_enter() == OK, "Host enters puzzle Stage 1")
	await _wait(_in_edit, "Puzzle Stage 1 EDIT", 20000)
	var stage: Control = _puzzle_stage()
	await _ticks(6)
	_check(int(transport.puzzle_limits["max_graphs"]) == 2 and transport.graph_states[1]["graphs"].is_empty() and not transport.can_start_play(), "Fresh EDIT: no Graphs, Stage limit 2, no start yet")
	await _capture("puzzle-edit")
	# Own Graphs: confirm one, add a second (x range), remove it, the limit holds.
	await _enter_formula(P1_FORMULA)
	await _wait(func() -> bool: return _own_graphs().size() == 1 and _own_graphs()[0]["formula"] == P1_FORMULA, "Enter confirms P1's first Graph")
	await _click(stage.get("tab_buttons")[1] as Control)
	await _ticks(2)
	(stage.get("domain_toggle") as CheckBox).button_pressed = true
	(stage.get("domain_min_input") as LineEdit).text = "5"
	(stage.get("domain_max_input") as LineEdit).text = "8"
	await _enter_formula("2")
	await _wait(func() -> bool: return _own_graphs().size() == 2 and bool(_own_graphs()[1]["domain"]) and float(_own_graphs()[1]["max"]) == 8.0, "+ 새 그래프: a second Graph with an x range")
	var revision: int = int(transport.graph_states[1]["revision"])
	_check(transport.request_graph("set", revision, 2, {"formula": "x", "domain": false, "min": 0.0, "max": 20.0}) == ERR_INVALID_PARAMETER, "Stage limit: no third Graph")
	await _click(stage.get("remove_button") as Control)
	await _wait(func() -> bool: return _own_graphs().size() == 1, "삭제 removes the second Graph")
	await _sync("p1-graphs")
	await _wait(func() -> bool: return (transport.graph_states[2]["graphs"] as Array).size() == 1, "The Client's Graph arrives")
	var p2_graph: GraphPlatform = (stage.get("graph_nodes") as Dictionary)["2:0"]
	var p1_graph: GraphPlatform = (stage.get("graph_nodes") as Dictionary)["1:0"]
	_check(p2_graph.visible and is_equal_approx(p2_graph.display_alpha, 0.35) and is_equal_approx(p1_graph.display_alpha, 1.0), "The partner's Graph is drawn faint, our own in full")
	await _capture("puzzle-graphs")
	(stage.get("formula_input") as LineEdit).grab_focus()
	await _key(KEY_ENTER) # Enter once more on the confirmed Graph: READY.
	await _wait(func() -> bool: return bool(transport.graph_states[1]["ready"]), "Enter on a confirmed Graph sets READY (user feedback 2026-10-16)")
	await _wait(func() -> bool: return transport.can_start_play(), "Both READY: the Host can start")
	await _click(stage.get("play_button") as Control)
	await _wait(func() -> bool: return transport.phase == "play" and (stage.get("players") as Dictionary).size() == 2, "Start → PLAY")
	await _play_host(stage)


func _play_host(stage: Control) -> void:
	var p1_graph: GraphPlatform = (stage.get("graph_nodes") as Dictionary)["1:0"]
	var p2_graph: GraphPlatform = (stage.get("graph_nodes") as Dictionary)["2:0"]
	_check(p1_graph.collision_body.collision_layer == 128 and p2_graph.collision_body.collision_layer == 256 and _puzzle_body(1).collision_mask == 129 and _puzzle_body(2).collision_mask == 257, "Each player's Graphs sit on its own layer; each body stands on terrain + its own")
	await _wait(func() -> bool: return _landed(1) and _landed(2), "Both land")
	await _ticks(10)
	# P1 lands on its line (x 1.5 → y 1.95 → 462.5 px), P2 passed it and stands on y = 1 (510 px).
	_check(absf(_puzzle_body(1).position.y - (462.5 - 15.0)) < 8.0 and absf(_puzzle_body(2).position.y - (510.0 - 15.0)) < 4.0, "P1 stands on its own Graph; P2 falls through P1's and stands on its own (P1 %.1f, P2 %.1f)" % [_puzzle_body(1).position.y, _puzzle_body(2).position.y])
	_check(not transport.accept_objective_contact("puzzle1/coin/p2a", 1), "P1 cannot collect a P2 coin")
	await _capture("puzzle-play")
	await _sync("landed")
	# The Client's R only asks; R from both takes both back to EDIT (user decision).
	await _wait(func() -> bool: return bool(transport.edit_requests[2]), "The Client's R: an edit request")
	await _ticks(10)
	_check(transport.phase == "play", "One R alone does not leave PLAY")
	await _key(KEY_R)
	await _wait(func() -> bool: return transport.phase == "edit", "R from both: back to EDIT", 15000)
	_check(_own_graphs().size() == 1 and not transport.graph_states[1]["ready"], "Back in EDIT: Graphs kept, READY off")
	await _start_again(stage, "p1-ready-again")
	# The ESC menu's 편집으로 (the Client's) goes back at once.
	await _wait(func() -> bool: return transport.phase == "edit", "The ESC menu's 편집으로: both back to EDIT at once", 15000)
	await _start_again(stage, "p1-ready-third")
	# A held jump jumps again on every landing (the single puzzle's keys).
	var jumps: int = 0
	var was_floor: bool = true
	_hold(KEY_SPACE, true)
	for step: int in range(150):
		await _ticks(1)
		var on_floor: bool = _puzzle_body(1).is_on_floor()
		if was_floor and not on_floor:
			jumps += 1
		was_floor = on_floor
	_hold(KEY_SPACE, false)
	await _wait(func() -> bool: return _landed(1), "P1 lands after the held jumps")
	_check(jumps >= 2, "Holding jump jumps again on landing (%d jumps)" % jumps)
	# A fall restarts the attempt for both, still in PLAY (like the single puzzle).
	var attempt: int = int(transport.attempt_id)
	var spawn2: Vector2 = (stage.get("spawn_positions") as Dictionary)[2]
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.collected_coins.has("puzzle1/coin/p1a"), 400)
	_check(int(transport.collected_coins.get("puzzle1/coin/p1a", 0)) == 1, "P1 collects its own coin on its own path")
	_puzzle_body(1).position = Vector2(400, 900) # Test shortcut: P1 off the Stage.
	await _wait(func() -> bool: return int(transport.attempt_id) == attempt + 1, "P1 falls: the attempt restarts for both")
	await _ticks(4)
	_check(transport.phase == "play" and transport.collected_coins.is_empty() and _puzzle_body(2).position.distance_to(spawn2) < 40.0, "Both back at their starts, coins reset, still in PLAY")
	await _sync("restarted")
	await _wait(func() -> bool: return _landed(1), "P1 lands again")
	# P1 walks its line to its own exit, collecting both own coins.
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.exited[1], 900)
	_check(transport.exited[1] and transport.collected_coins.size() >= 2, "P1 reaches its own exit with its own coins (%d)" % transport.collected_coins.size())
	await _sync("p1-out")
	await _wait(func() -> bool: return transport.coop_clear, "Both out of their own exits: Stage Clear", 20000)
	_check(transport.collected_coins.size() == 4, "Team coins: all four (two each)")
	await _capture("puzzle-clear")
	await _sync("clear")
	_check(transport.request_flow("stage_select") == OK, "Back to Stage Select")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Stage Select again", 15000)
	await _sync("done")


## Host: READY (Enter) after a return to EDIT, then start once the Client is ready.
func _start_again(stage: Control, mark: String) -> void:
	await _ticks(4)
	(stage.get("formula_input") as LineEdit).grab_focus()
	await _key(KEY_ENTER)
	await _sync(mark)
	await _wait(func() -> bool: return transport.can_start_play(), "Both READY again (%s)" % mark)
	await _click(stage.get("play_button") as Control)
	await _wait(func() -> bool: return transport.phase == "play" and (stage.get("players") as Dictionary).size() == 2, "PLAY again (%s)" % mark)
	await _wait(func() -> bool: return _landed(1) and _landed(2), "Both land again (%s)" % mark)
	await _sync(mark + "-landed")


func _puzzle_client() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Joined", 30000)
	await _ticks(10)
	transport.set_ready(true)
	await _sync("mode")
	await _sync("select")
	await _wait(_in_edit, "Client: puzzle Stage 1 EDIT", 20000)
	var stage: Control = _puzzle_stage()
	await _ticks(6)
	_check(not (stage.get("play_button") as Button).visible and (stage.get("host_start_label") as Label).visible, "Client: no Start button, the Host starts")
	await _sync("p1-graphs")
	await _enter_formula(P2_FORMULA)
	await _wait(func() -> bool: return _own_graphs().size() == 1 and _own_graphs()[0]["formula"] == P2_FORMULA, "Client confirms its own Graph")
	_check(((stage.get("graph_nodes") as Dictionary)["1:0"] as GraphPlatform).visible and is_equal_approx(((stage.get("graph_nodes") as Dictionary)["1:0"] as GraphPlatform).display_alpha, 0.35), "Client: P1's Graph faint")
	await _click(stage.get("ready_button") as Control)
	await _wait(func() -> bool: return transport.phase == "play" and (stage.get("players") as Dictionary).size() == 2, "Client: PLAY")
	await _wait(func() -> bool: return _landed(2), "Client: P2 lands")
	await _ticks(10)
	_check(absf(_puzzle_body(2).position.y - (510.0 - 15.0)) < 4.0, "Client: P2 on its own Graph (%.1f)" % _puzzle_body(2).position.y)
	await _sync("landed")
	await _key(KEY_R)
	await _wait(func() -> bool: return transport.phase == "edit", "Client: R from both → EDIT", 15000)
	await _ticks(4)
	await _click(stage.get("ready_button") as Control)
	await _sync("p1-ready-again")
	await _wait(func() -> bool: return transport.phase == "play" and (stage.get("players") as Dictionary).size() == 2, "Client: PLAY again")
	await _wait(func() -> bool: return _landed(2), "Client: P2 lands (second PLAY)")
	await _sync("p1-ready-again-landed")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.coop_paused and (stage.get("pause_overlay") as Control).visible, "Client: ESC opens the shared menu")
	var menu_edit: Button = null
	for button: Node in (stage.get("pause_resume") as Control).get_parent().get_children():
		if button is Button and (button as Button).text == "편집으로":
			menu_edit = button
	_check(menu_edit != null, "The ESC menu has 편집으로")
	await _click(menu_edit)
	await _wait(func() -> bool: return transport.phase == "edit", "Client: 편집으로 → EDIT")
	await _ticks(4)
	await _click(stage.get("ready_button") as Control)
	await _sync("p1-ready-third")
	await _wait(func() -> bool: return transport.phase == "play" and (stage.get("players") as Dictionary).size() == 2, "Client: PLAY a third time")
	await _sync("p1-ready-third-landed")
	await _sync("restarted")
	await _wait(func() -> bool: return _landed(2), "Client: P2 lands after the restart")
	await _sync("p1-out")
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.exited[2], 900)
	_check(transport.exited[2], "Client: P2 reaches its own exit")
	await _wait(func() -> bool: return transport.coop_clear, "Client: Stage Clear")
	await _sync("clear")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Client: Stage Select again", 15000)
	await _sync("done")
