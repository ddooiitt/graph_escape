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
# MPZ-1 Stage 2: a straight line runs into the spikes; a dip passes under them.
const S2_P1: String = "6-0.28*x-1.2*exp(-((x-10)/1.6)^2)"
const S2_P2: String = "1.5+0.33*x-1.2*exp(-((x-13)/1.6)^2)"
# Stage 3: P2 under the spike ceiling; P1 integrates it mid-run.
const S3_P1: String = "3+0.25*x"
const S3_P2: String = "-0.8"
# MPZ-2 Stages 4-6.
const S5_P1: String = "0.1*x+6.5"
const S5_P2: String = "0.8"


func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set("adventure_progress_path", MARKS + "missing-progress.cfg")
	transport.set("puzzle_progress_path", MARKS + "missing-puzzle-progress.cfg") # Never the player's file.
	transport.message.connect(func(text: String) -> void: print(text))
	transport.changed.connect(func() -> void:
		if phases_seen.is_empty() or phases_seen.back() != transport.phase:
			phases_seen.append(transport.phase)
	)
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		if FileAccess.file_exists(MARKS + "missing-puzzle-progress.cfg"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(MARKS + "missing-puzzle-progress.cfg")) # Last run's clears.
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
	for action: String in ["adv_left", "adv_right", "jump", "ui_up"]:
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
	_check(transport.select_stage(2) == OK and transport.request_stage_enter() == ERR_UNAVAILABLE, "Fresh progress: Stage 2 is locked (MPZ-2)")
	_check(transport.select_stage(1) == OK and transport.request_stage_enter() == OK, "Host enters puzzle Stage 1")
	# ESC while the Stage fades in does nothing, as in the adventure (R1, 2026-10-19).
	var seen: int = phases_seen.size()
	_check(transport.phase == "stage_fade_out", "Puzzle entry starts with the fade-out")
	await _key(KEY_ESCAPE)
	await _wait(_in_edit, "Puzzle Stage 1 EDIT", 20000)
	_check(not phases_seen.slice(seen).has("lobby"), "Host: ESC during the puzzle entry fade stays in the Stage (%s)" % [phases_seen.slice(seen)])
	var stage: Control = _puzzle_stage()
	await _ticks(6)
	_check(int(transport.puzzle_limits["max_graphs"]) == 1 and transport.graph_states[1]["graphs"].is_empty() and not transport.can_start_play(), "Fresh Stage 1 EDIT: no Graphs, one Graph each, no start yet")
	await _capture("puzzle-edit")
	await _enter_formula(P1_FORMULA)
	await _wait(func() -> bool: return _own_graphs().size() == 1 and _own_graphs()[0]["formula"] == P1_FORMULA, "Enter confirms P1's Graph")
	await _ticks(2)
	_check(not (stage.get("tab_buttons")[1] as Button).visible and transport.request_graph("set", int(transport.graph_states[1]["revision"]), 1, {"formula": "x", "domain": false, "min": 0.0, "max": 20.0}) == ERR_INVALID_PARAMETER, "Stage 1 limit: no second Graph")
	await _sync("p1-graphs")
	await _wait(func() -> bool: return (transport.graph_states[2]["graphs"] as Array).size() == 1, "The Client's Graph arrives")
	var p2_graph: GraphPlatform = (stage.get("graph_nodes") as Dictionary)["2:0"]
	var p1_graph: GraphPlatform = (stage.get("graph_nodes") as Dictionary)["1:0"]
	_check(p2_graph.visible and is_equal_approx(p2_graph.display_alpha, 0.35) and is_equal_approx(p1_graph.display_alpha, 1.0), "The partner's Graph is drawn faint, our own in full")
	await _capture("puzzle-graphs")
	(stage.get("formula_input") as LineEdit).grab_focus()
	await _key(KEY_ENTER) # Enter once more on the confirmed Graph: READY.
	await _wait(func() -> bool: return bool(transport.graph_states[1]["ready"]), "Enter on a confirmed Graph sets READY (user feedback 2026-10-16)")
	await _ticks(2)
	_check(not (stage.get("formula_input") as LineEdit).has_focus(), "READY: the formula line lets go, so P works (user feedback 2026-10-16)")
	(stage.get("formula_input") as LineEdit).grab_focus()
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return not bool(transport.graph_states[1]["ready"]), "Enter again: not READY (Enter toggles; P only starts)")
	await _ticks(2)
	_check((stage.get("formula_input") as LineEdit).has_focus(), "Not READY: the caret is back in the formula line")
	(stage.get("formula_input") as LineEdit).release_focus() # Shortcuts work with no text focus.
	await _key(KEY_P)
	await _ticks(4)
	_check(not bool(transport.graph_states[1]["ready"]) and transport.phase == "edit" and (stage.get("formula_input") as LineEdit).text == P1_FORMULA, "P never toggles READY")
	# Codex review: Enter from an x range box sets READY and lets that box go too.
	(stage.get("domain_min_input") as LineEdit).grab_focus()
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return bool(transport.graph_states[1]["ready"]), "Enter: READY again (from the x range box)")
	await _ticks(2)
	_check(get_root().gui_get_focus_owner() == null or not get_root().gui_get_focus_owner() is LineEdit, "READY from the x range box: no text box keeps the focus, so P works")
	await _wait(func() -> bool: return transport.can_start_play(), "Both READY: the Host can start")
	await _click(stage.get("play_button") as Control)
	await _wait(func() -> bool: return transport.phase == "play" and (stage.get("players") as Dictionary).size() == 2, "Start → PLAY")
	await _play_host(stage)


func _play_host(stage: Control) -> void:
	var p1_graph: GraphPlatform = (stage.get("graph_nodes") as Dictionary)["1:0"]
	var p2_graph: GraphPlatform = (stage.get("graph_nodes") as Dictionary)["2:0"]
	var view: Control = stage.get_node("WorldView")
	_check((stage.get("camera") as Camera2D).zoom.x <= view.size.x / (stage.get("camera_bounds") as Rect2).size.x + 0.001 and int(stage.get("camera_target_slot")) == 0, "PLAY shows the whole Stage, fixed (user feedback 2026-10-16)")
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
	_check(int(transport.adventure_unlocked) == 2 and String((stage.get("clear_label") as Label).text).contains("점"), "Stage 1 clear opens Stage 2 and shows the score (%s)" % (stage.get("clear_label") as Label).text)
	await _capture("puzzle-clear")
	await _sync("clear")
	_check(transport.request_flow("next") == OK, "다음 스테이지 → Stage 2")
	await _stage2_host()
	await _stage3_host()
	_check(transport.request_flow("next") == OK, "다음 스테이지 → Stage 4")
	await _stage4_host()
	await _stage5_host()
	await _stage6_host()
	_check(int(transport.adventure_unlocked) == 7 and not (_puzzle_stage().get("clear_next") as Button).visible, "All six cleared (saved as 7 = the last cleared too): no next Stage")
	_check(transport.request_flow("goto", 2) == ERR_UNAUTHORIZED, "No Stage jump without developer mode")
	transport.set_dev_mode(true)
	_check(transport.request_flow("goto", 2) == OK, "Developer mode: jump to Stage 2")
	await _wait(func() -> bool: return _in_stage(2), "Developer jump lands in Stage 2 EDIT", 20000)
	var load_before: int = int(transport.load_id)
	await _sync("dev-on")
	await _sync("client-goto-sent")
	await _ticks(40)
	_check(_in_stage(2) and int(transport.load_id) == load_before, "A Client's goto is ignored (Codex MPZ review)")
	transport.set_dev_mode(false)
	_check(transport.request_flow("stage_select") == OK, "Back to Stage Select")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Stage Select again", 15000)
	# User feedback 2026-10-16: developer mode and 모드 선택으로 on the puzzle Stage Select.
	var select: Control = screen.get("stage_select_screen")
	await _ticks(6)
	await _click(select.get("dev_toggle") as Control)
	await _wait(func() -> bool: return transport.dev_mode, "The puzzle Stage Select turns developer mode on")
	# T2-D1b: developer mode opens every Stage, but only saved clears get a check / "클리어".
	await _wait(func() -> bool: return int(select.get("cleared_below")) == transport.adventure_unlocked, "T2-D1b: developer mode keeps the saved clears")
	var strip_cells: Array = (select.get("strip") as Node).get_children()
	var checks_right: bool = true
	for index: int in range(strip_cells.size()):
		checks_right = checks_right and ((strip_cells[index] as Node).find_child("Check", true, false) as Control).visible == (index + 1 < transport.adventure_unlocked) and not ((strip_cells[index] as Node).find_child("Lock", true, false) as Control).visible
	_check(checks_right, "T2-D1b: every Stage open, checks only on the saved clears (progress %d)" % transport.adventure_unlocked)
	await _click(select.get("dev_toggle") as Control)
	await _wait(func() -> bool: return not transport.dev_mode, "…and off")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.game_mode == "" and _view("mode_screen").visible and transport.phase == "stage_select", "ESC → the mode window, not the Lobby (user report 2026-10-16)")
	_check(transport.select_mode("puzzle") == OK, "Puzzle again")
	await _wait(func() -> bool: return select.visible, "Puzzle Stage Select again")
	await _ticks(4)
	await _click(select.get("mode_button") as Control)
	await _wait(func() -> bool: return transport.game_mode == "" and _view("mode_screen").visible, "모드 선택으로 → the mode window, not the Lobby")
	await _sync("done")


func _in_stage(number: int) -> bool:
	return _in_edit() and int(_puzzle_stage().get("stage_number")) == number


## Host: confirm one of P1's Graphs (with an x range when given).
func _confirm_graph(stage: Control, index: int, formula: String, low: float = -1.0, high: float = -1.0) -> void:
	await _click(stage.get("tab_buttons")[index] as Control)
	await _ticks(2)
	(stage.get("domain_toggle") as CheckBox).button_pressed = low >= 0.0
	if low >= 0.0:
		(stage.get("domain_min_input") as LineEdit).text = str(low)
		(stage.get("domain_max_input") as LineEdit).text = str(high)
	await _enter_formula(formula)
	await _wait(func() -> bool: return _own_graphs().size() > index and _own_graphs()[index]["formula"] == formula, "Graph %d: %s" % [index + 1, formula])


## Open the own item `slot` (1-based key), aim at `target`, set C, apply.
func _use_item(stage: Control, key: Key, target: String, constant: String = "") -> void:
	await _key(key)
	await _ticks(2)
	if not target.is_empty():
		await _click((stage.get("item_targets") as Dictionary)[target] as Control)
	if not constant.is_empty():
		var c_line: LineEdit = stage.get("item_constant")
		c_line.grab_focus()
		c_line.select_all()
		await _key(KEY_BACKSPACE)
		await _type(constant)
		await _ticks(3)
	await _click(stage.get("item_apply") as Control)


## Host: wait until the moving spike ball is at its top, so P1 can pass under it.
func _wait_ball_top(stage: Control) -> void:
	var ball: Node2D = stage.get_node("WorldView/Viewport/World/SpikeBall")
	await _wait(func() -> bool: return ball.position.y < 235.0, "The spike ball rises", 10000)


## T1-D (user 2026-10-20): Stage 5's orbit sits on P2's climb. Waits until it
## has just gone past this spot (screen degrees on its circle, clockwise).
func _wait_orbit_past(stage: Control, spot_degrees: float) -> void:
	var orbit: Node2D = stage.get_node("WorldView/Viewport/World/OrbitHazard")
	await _wait(func() -> bool:
		var gone: float = fposmod(rad_to_deg((orbit.position - (orbit.get("orbit_center") as Vector2)).angle()) - spot_degrees, 360.0)
		return gone > 40.0 and gone < 70.0, "The orbit hazard goes past %d°" % roundi(spot_degrees), 12000)


## T1-D: Stage 6's blink points A·B·C sit on the routes; waits for this point.
func _wait_blink_at(stage: Control, index: int) -> void:
	var blink: Node = stage.get_node("WorldView/Viewport/World/BlinkHazard")
	await _wait(func() -> bool: return int(blink.get("point_index")) == index, "The blink hazard moves to point %d" % index, 15000)


func _stage4_host() -> void:
	await _wait(func() -> bool: return _in_stage(4), "Stage 4 EDIT", 20000)
	var stage: Control = _puzzle_stage()
	await _ticks(6)
	await _confirm_graph(stage, 0, "2.5", 0.0, 12.0)
	await _confirm_graph(stage, 1, "8", 0.0, 12.0) # To hang from after the flip.
	await _start_again(stage, "s4-start")
	await _walk_until(KEY_RIGHT, func() -> bool: return int(transport.inventories[1].get("gravity", 0)) == 1, 400)
	_check(int(transport.inventories[1].get("gravity", 0)) == 1, "Stage 4: P1 picks up G")
	await _sync("s4-item")
	await _sync("s4-p2-under")
	await _key(KEY_1)
	await _ticks(2)
	_check((stage.get("gravity_ui") as Control).visible and bool(stage.get("_overview")), "G opens the direction picker; the user's view zooms out")
	await _key(KEY_UP)
	await _wait(func() -> bool: return transport.gravity == Vector2.UP, "Gravity UP for both")
	await _sync("s4-flipped")
	await _wait(func() -> bool: return _landed(1), "P1 hangs from its upper Graph")
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.exited[1], 600)
	_check(transport.exited[1], "Stage 4: P1 walks upside down to its exit")
	await _wait(func() -> bool: return transport.coop_clear, "Stage 4 Clear", 20000)
	await _sync("s4-clear")
	_check(transport.request_flow("next") == OK, "다음 스테이지 → Stage 5")


func _stage5_host() -> void:
	await _wait(func() -> bool: return _in_stage(5), "Stage 5 EDIT", 20000)
	var stage: Control = _puzzle_stage()
	await _ticks(6)
	await _enter_formula(S5_P1)
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Stage 5: P1's line over the spike floor")
	await _start_again(stage, "s5-start")
	var orbit: Area2D = stage.get_node("WorldView/Viewport/World/OrbitHazard")
	_check(not (orbit.get_node("CollisionShape2D") as CollisionShape2D).disabled and bool(orbit.get("gameplay_enabled")), "Stage 5: the orbit hazard is armed in PLAY (R1 audit: it never hurt)")
	await _walk_until(KEY_LEFT, func() -> bool: return _puzzle_body(1).position.x <= 220.0, 600)
	_check(int(transport.inventories[1].get("integrate", 0)) == 1 and int(transport.attempt_id) == 0, "Stage 5: P1 picks up ∫ on top and waits at the left end")
	await _sync("s5-wait")
	var x: float = (_puzzle_body(2).position.x - 120.0) / 50.0
	await _use_item(stage, KEY_1, "2:0", "%.2f" % (0.7 - 0.8 * (x + 0.3)))
	await _wait(func() -> bool: return transport.terrain.get("2:0", "") != S5_P2, "P1's ∫ lifts P2's Graph")
	await _sync("s5-p2-lifted")
	await _wait(func() -> bool: return transport.terrain.get("1:0", "") != S5_P1, "P2's d/dx lowers P1's Graph", 20000)
	await _sync("s5-p1-lowered")
	await _wait(func() -> bool: return _landed(1) and _puzzle_body(1).position.y > 500.0, "P1 drops under the spike floor")
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.exited[1], 600)
	_check(transport.exited[1], "Stage 5: P1 reaches its exit below the spike floor")
	await _wait(func() -> bool: return transport.coop_clear, "Stage 5 Clear", 20000)
	await _sync("s5-clear")
	_check(transport.request_flow("next") == OK, "다음 스테이지 → Stage 6")


func _stage6_host() -> void:
	await _wait(func() -> bool: return _in_stage(6), "Stage 6 EDIT", 20000)
	var stage: Control = _puzzle_stage()
	await _ticks(6)
	await _enter_formula("3")
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Stage 6: P1's lane")
	await _start_again(stage, "s6-start")
	await _walk_until(KEY_RIGHT, func() -> bool: return _puzzle_body(1).position.x >= 400.0, 300)
	await _wait_ball_top(stage)
	await _walk_until(KEY_RIGHT, func() -> bool: return _puzzle_body(1).position.x >= 545.0, 300) # ∫, short of A.
	await _wait_blink_at(stage, 1) # A just went out.
	await _walk_until(KEY_RIGHT, func() -> bool: return int(transport.inventories[1].get("gravity", 0)) == 1, 600)
	_check(int(transport.inventories[1].get("integrate", 0)) == 1 and int(transport.inventories[1].get("gravity", 0)) == 1 and int(transport.attempt_id) == 0, "Stage 6: P1 passes the spike ball and picks up ∫ and G")
	await _sync("s6-items")
	await _sync("s6-p2-waiting")
	var x: float = (_puzzle_body(2).position.x - 120.0) / 50.0
	await _use_item(stage, KEY_1, "2:0", "%.2f" % (0.8 * x - 1.14))
	await _wait(func() -> bool: return transport.terrain.get("2:0", "") != S3_P2, "Stage 6: P1's ∫ lifts P2")
	await _sync("s6-lifted")
	await _wait(func() -> bool: return transport.exited[2], "Stage 6: P2 out first", 20000)
	await _walk_until(KEY_LEFT, func() -> bool: return _puzzle_body(1).position.x <= 665.0, 300)
	await _wait_blink_at(stage, 1) # Past A while it waits for its turn again.
	await _walk_until(KEY_LEFT, func() -> bool: return _puzzle_body(1).position.x <= 560.0, 300)
	await _wait_ball_top(stage)
	await _walk_until(KEY_LEFT, func() -> bool: return _puzzle_body(1).position.x <= 430.0, 300) # Past the ball, short of C.
	await _wait_blink_at(stage, 0) # C just went out.
	await _walk_until(KEY_LEFT, func() -> bool: return _puzzle_body(1).position.x <= 325.0, 300)
	await _ticks(10)
	_check(int(transport.attempt_id) == 0, "Stage 6: P1 back under its spike cup")
	await _key(KEY_1) # G, now the only item.
	await _ticks(2)
	await _key(KEY_UP)
	await _wait(func() -> bool: return transport.coop_clear, "Stage 6 Clear: gravity UP lifts P1 into its cup exit", 20000)
	await _capture("puzzle-stage6-clear")
	await _sync("s6-clear")


func _stage2_host() -> void:
	await _wait(func() -> bool: return _in_stage(2), "Stage 2 EDIT", 20000)
	var stage: Control = _puzzle_stage()
	await _ticks(6)
	# Own Graphs: confirm one, add a second (x range), remove it, the limit holds.
	await _enter_formula(S2_P1)
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Stage 2: P1's curve")
	await _ticks(2)
	_check(stage.get_viewport().gui_get_focus_owner() == null, "After a confirm the formula line lets go (shortcuts work)")
	await _key(KEY_G)
	await _ticks(2)
	_check(int(stage.get("edit_index")) == 1 and (stage.get("formula_input") as LineEdit).has_focus(), "G: a new Graph, ready to type")
	(stage.get("domain_toggle") as CheckBox).button_pressed = true
	(stage.get("domain_min_input") as LineEdit).text = "5"
	(stage.get("domain_max_input") as LineEdit).text = "8"
	await _enter_formula("2")
	await _wait(func() -> bool: return _own_graphs().size() == 2 and bool(_own_graphs()[1]["domain"]) and float(_own_graphs()[1]["max"]) == 8.0, "+ 새 그래프: a second Graph with an x range")
	_check(transport.request_graph("set", int(transport.graph_states[1]["revision"]), 2, {"formula": "x", "domain": false, "min": 0.0, "max": 20.0}) == ERR_INVALID_PARAMETER, "Stage 2 limit: no third Graph")
	await _click(stage.get("remove_button") as Control)
	await _wait(func() -> bool: return _own_graphs().size() == 1 and _own_graphs()[0]["formula"] == S2_P1, "삭제 removes the second Graph")
	await _start_again(stage, "s2-start")
	var attempt: int = int(transport.attempt_id)
	var began: int = Time.get_ticks_msec()
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.exited[1], 900)
	print("S2 P1 walk %d ms, at %s, attempts %d -> %d" % [Time.get_ticks_msec() - began, str(_puzzle_body(1).position), attempt, int(transport.attempt_id)])
	_check(transport.exited[1] and int(transport.attempt_id) == attempt, "Stage 2: P1 dips under its spikes, crosses P2's path and reaches its exit (P1 at %s, attempts %d → %d)" % [str(_puzzle_body(1).position), attempt, int(transport.attempt_id)])
	await _sync("s2-p1-out")
	await _wait(func() -> bool: return transport.coop_clear, "Stage 2 Clear", 20000)
	await _sync("s2-clear")
	_check(transport.request_flow("next") == OK, "다음 스테이지 → Stage 3")


func _stage3_host() -> void:
	await _wait(func() -> bool: return _in_stage(3), "Stage 3 EDIT", 20000)
	var stage: Control = _puzzle_stage()
	await _ticks(6)
	await _enter_formula(S3_P1)
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Stage 3: P1's line")
	await _start_again(stage, "s3-start")
	await _walk_until(KEY_RIGHT, func() -> bool: return int(transport.inventories[1].get("integrate", 0)) == 1, 400)
	_check(int(transport.inventories[1].get("integrate", 0)) == 1 and transport.inventories[2].is_empty(), "P1 picks up ∫ on its path; it is P1's alone")
	await _sync("s3-item")
	await _sync("s3-p2-waiting")
	# P1 integrates P2's y = -0.8 so the new slope sits just under P2's feet.
	var x: float = (_puzzle_body(2).position.x - 120.0) / 50.0
	var constant: String = "%.2f" % (0.8 * x - 1.14)
	await _key(KEY_1)
	await _ticks(2)
	_check((stage.get("item_ui") as Control).visible and (stage.get("item_targets") as Dictionary).has("2:0"), "Key 1 opens ∫ with every Graph as a target (P2's too)")
	var view: Control = stage.get_node("WorldView")
	var bounds: Rect2 = stage.get("camera_bounds")
	_check(bool(stage.get("_overview")) and (stage.get("camera") as Camera2D).zoom.x <= view.size.x / bounds.size.x + 0.001, "The item user's view zooms out to the whole Stage (user feedback 2026-10-16)")
	_check((stage.get("item_ui") as Control).get_global_rect().position.x >= view.get_global_rect().end.x - 1.0, "The item panel sits in the right column, not over the map (user feedback 2026-10-16)")
	_check((stage.get("item_ui") as Control).get_global_rect().position.y >= (stage.get("coin_row") as Control).get_global_rect().end.y, "The item panel opens below the team coins (UI list 2)")
	await _capture("puzzle-item-overview")
	await _click((stage.get("item_targets") as Dictionary)["2:0"] as Control)
	var c_line: LineEdit = stage.get("item_constant")
	c_line.grab_focus()
	c_line.select_all()
	await _key(KEY_BACKSPACE)
	await _type(constant)
	await _ticks(3)
	await _key(KEY_LEFT)
	_check(c_line.caret_column == constant.length() - 1 and c_line.text == constant, "← moves the caret inside C (user feedback 2026-10-16)")
	await _click(stage.get("item_apply") as Control)
	await _wait(func() -> bool: return transport.terrain.get("2:0", "") != S3_P2 and transport.inventories[1].is_empty(), "P1 applies ∫ to P2's Graph (C %s): P2's Graph rises, the item is used" % constant)
	await _sync("s3-lifted")
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.exited[1], 900)
	_check(transport.exited[1], "Stage 3: P1 reaches its exit")
	await _wait(func() -> bool: return transport.coop_clear, "Stage 3 Clear: P2 walked up its lifted Graph over the ceiling to its exit", 30000)
	await _capture("puzzle-stage3-clear")
	await _sync("s3-clear")


## Host: READY (Enter) after a return to EDIT, then start once the Client is ready.
func _start_again(stage: Control, mark: String) -> void:
	await _ticks(4)
	(stage.get("formula_input") as LineEdit).grab_focus()
	await _key(KEY_ENTER)
	await _sync(mark)
	await _wait(func() -> bool: return transport.can_start_play(), "Both READY again (%s)" % mark)
	var focused: Control = stage.get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	await _key(KEY_P) # The start shortcut (user feedback 2026-10-16).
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
	# Stage 2
	await _wait(func() -> bool: return _in_stage(2), "Client: Stage 2 EDIT", 20000)
	stage = _puzzle_stage()
	await _ticks(6)
	await _enter_formula(S2_P2)
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Client: Stage 2 curve")
	await _ready_and_play(stage, "s2-start")
	await _sync("s2-p1-out")
	var attempt: int = int(transport.attempt_id)
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.exited[2], 900)
	_check(transport.exited[2] and int(transport.attempt_id) == attempt, "Client: P2 dips under its spikes and reaches its exit (P2 at %s, attempts %d → %d)" % [str(_puzzle_body(2).position), attempt, int(transport.attempt_id)])
	await _wait(func() -> bool: return transport.coop_clear, "Client: Stage 2 Clear")
	await _sync("s2-clear")
	# Stage 3
	await _wait(func() -> bool: return _in_stage(3), "Client: Stage 3 EDIT", 20000)
	stage = _puzzle_stage()
	await _ticks(6)
	await _enter_formula(S3_P2)
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Client: Stage 3 y = -0.8")
	await _ready_and_play(stage, "s3-start")
	await _sync("s3-item")
	attempt = int(transport.attempt_id)
	await _walk_until(KEY_RIGHT, func() -> bool: return _puzzle_body(2).position.x >= 1085.0, 900)
	await _ticks(10)
	_check(int(transport.attempt_id) == attempt and _puzzle_body(2).position.x > 1060.0, "Client: P2 walks under the spike ceiling to the right end and waits")
	await _sync("s3-p2-waiting")
	await _wait(func() -> bool: return transport.terrain.get("2:0", "") != S3_P2, "Client: P2's Graph lifted by P1's ∫")
	_check(not bool(stage.get("_overview")), "Client: only the item user zooms out; P2's view stays")
	await _sync("s3-lifted")
	await _ticks(20)
	await _walk_until(KEY_LEFT, func() -> bool: return transport.exited[2], 900)
	_check(transport.exited[2], "Client: P2 walks up over the ceiling to its exit")
	await _wait(func() -> bool: return transport.coop_clear, "Client: Stage 3 Clear", 20000)
	await _sync("s3-clear")
	# Stage 4
	await _wait(func() -> bool: return _in_stage(4), "Client: Stage 4 EDIT", 20000)
	stage = _puzzle_stage()
	await _ticks(6)
	await _enter_formula("1")
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Client: Stage 4 y = 1")
	await _ready_and_play(stage, "s4-start")
	await _sync("s4-item")
	await _walk_until(KEY_RIGHT, func() -> bool: return _puzzle_body(2).position.x >= 865.0, 600)
	await _ticks(10)
	_check(absf(_puzzle_body(2).position.x - 870.0) < 30.0, "Client: P2 waits under the cup (%.0f)" % _puzzle_body(2).position.x)
	await _sync("s4-p2-under")
	await _wait(func() -> bool: return transport.exited[2], "Client: gravity UP lifts P2 into its cup exit", 20000)
	await _sync("s4-flipped")
	await _wait(func() -> bool: return transport.coop_clear, "Client: Stage 4 Clear", 20000)
	await _sync("s4-clear")
	# Stage 5
	await _wait(func() -> bool: return _in_stage(5), "Client: Stage 5 EDIT", 20000)
	stage = _puzzle_stage()
	await _ticks(6)
	await _enter_formula(S5_P2)
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Client: Stage 5 y = 0.8")
	await _ready_and_play(stage, "s5-start")
	await _walk_until(KEY_LEFT, func() -> bool: return _puzzle_body(2).position.x <= 220.0, 600)
	_check(int(transport.inventories[2].get("differentiate", 0)) == 1, "Client: P2 picks up d/dx under the spike ceiling")
	await _sync("s5-wait")
	await _sync("s5-p2-lifted")
	await _use_item(stage, KEY_1, "1:0")
	await _wait(func() -> bool: return transport.terrain.get("1:0", "") != S5_P1, "Client: P2's d/dx applied to P1's Graph")
	await _sync("s5-p1-lowered")
	await _walk_until(KEY_RIGHT, func() -> bool: return _puzzle_body(2).position.x >= 320.0, 300)
	await _wait_orbit_past(stage, 141.4) # Its lower crossing of the climb (body path through the center).
	await _walk_until(KEY_RIGHT, func() -> bool: return _puzzle_body(2).position.x >= 405.0, 300) # The middle by the coin: safe.
	await _wait_orbit_past(stage, 321.4) # Its upper crossing.
	await _walk_until(KEY_RIGHT, func() -> bool: return transport.exited[2], 600)
	_check(transport.exited[2], "Client: P2 walks up its lifted Graph to its exit")
	await _wait(func() -> bool: return transport.coop_clear, "Client: Stage 5 Clear", 20000)
	await _sync("s5-clear")
	# Stage 6
	await _wait(func() -> bool: return _in_stage(6), "Client: Stage 6 EDIT", 20000)
	stage = _puzzle_stage()
	await _ticks(6)
	await _enter_formula(S3_P2)
	await _wait(func() -> bool: return _own_graphs().size() == 1, "Client: Stage 6 y = -0.8")
	await _ready_and_play(stage, "s6-start")
	await _sync("s6-items")
	await _walk_until(KEY_RIGHT, func() -> bool: return _puzzle_body(2).position.x >= 1085.0, 900)
	await _ticks(10)
	await _sync("s6-p2-waiting")
	await _wait(func() -> bool: return transport.terrain.get("2:0", "") != S3_P2, "Client: Stage 6 P2 lifted")
	await _sync("s6-lifted")
	await _ticks(20)
	await _wait_blink_at(stage, 2) # B on the climb just went out.
	await _walk_until(KEY_LEFT, func() -> bool: return transport.exited[2], 900)
	_check(transport.exited[2], "Client: Stage 6 P2 out")
	await _wait(func() -> bool: return transport.coop_clear, "Client: Stage 6 Clear", 30000)
	await _sync("s6-clear")
	await _sync("dev-on")
	transport.request_flow("goto", 5) # Not the Client's to send.
	await _sync("client-goto-sent")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Client: Stage Select again", 15000)
	await _sync("done")


## Client: READY by Enter, then wait for the Host's start and landing.
func _ready_and_play(stage: Control, mark: String) -> void:
	await _ticks(2)
	(stage.get("formula_input") as LineEdit).grab_focus()
	await _key(KEY_ENTER)
	await _sync(mark)
	await _wait(func() -> bool: return transport.phase == "play" and (stage.get("players") as Dictionary).size() == 2, "Client: PLAY (%s)" % mark)
	await _wait(func() -> bool: return _landed(2), "Client: P2 lands (%s)" % mark)
	await _sync(mark + "-landed")
