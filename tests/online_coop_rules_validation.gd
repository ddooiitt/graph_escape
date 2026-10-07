extends "res://tests/online_objectives_validation.gd"
## Co-op rules on Stage 2 with two real processes: personal Items (real pickup
## contact, number keys), derivative/integral on either Graph with previews on
## both screens while the World keeps running, joint gravity, joint Death/reset
## (fall, hazard, after one exit), joint R, Clear RETRY / STAGE SELECT and the
## Client's Stage request. Movement, pickups, deaths and exits use real input and
## real physics contacts only.

const MARKS: String = "res://.godot/coop-rules/"
var edit_spawns: Dictionary[int, Vector2] = {}
## Known-issue checks are reported at the end; _wait aborts on any failure.
var deferred_failures: Array[String] = []
var replays: int = 0

func _mark(value: String) -> void:
	var file: FileAccess = FileAccess.open(MARKS + value, FileAccess.WRITE)
	file.store_string("ready")
	file.close()

func _marked(value: String) -> bool:
	return FileAccess.file_exists(MARKS + value)

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set("preset_mode", "coop") # Legacy Co-op checks skip the B1 mode window.
	transport.changed.connect(_latch_stage_select)
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		transport.host_session("준호")
		await _host_rules()
	else:
		transport.join_session("127.0.0.1", "준호")
		await _client_rules()
	transport.close_session()
	await _ticks(2)
	current_scene = null
	screen.queue_free()
	await process_frame
	failures.append_array(deferred_failures)
	for failure: String in failures:
		push_error(failure)
	print("COOP RULES VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _tap(code: Key) -> void:
	_hold(code, true)
	await _ticks(1)
	_hold(code, false)
	await _ticks(2)

func _r() -> void:
	_hold(KEY_R, true)
	await _ticks(2)
	_hold(KEY_R, false)
	await _ticks(1)

func _sync(name: String) -> void:
	_mark(name + "-" + transport.role)
	var other: String = "client" if transport.role == "host" else "host"
	await _wait(func() -> bool: return _marked(name + "-" + other), "Both peers reached " + name)

func _enter_stage(stage: int) -> void:
	await _ready_pair()
	if transport.role == "host":
		_check(transport.select_stage(stage) == OK, "Host selects Stage %d" % stage)
		await _ticks(2)
		_key(KEY_ENTER)
	await _edit_ready()
	_check(_stage().get("stage_number") == stage and (_stage().get("title") as Label).text.begins_with("STAGE %d" % stage), "Stage %d EDIT loaded from its own Scene" % stage)

func _edit_spawn_checks() -> void:
	await _wait(func() -> bool: return not (_stage().get("spawn_markers")[1] as Node2D).visible and not (_stage().get("spawn_markers")[2] as Node2D).visible and (_stage().get("edit_status_labels")[1] as Label).text.contains("시작 위치 미정") and (_stage().get("edit_status_labels")[2] as Label).text.contains("시작 위치 미정"), "No start marker before a confirmed partner Graph")
	await _sync("markers-unset-%d" % transport.load_id)
	_type_formula("2")
	_confirm_ui(true)
	await _wait(func() -> bool: return _state(1).get("valid", false) and _state(2).get("valid", false), "Both flat Graphs confirmed")
	await _ticks(3)
	for slot: int in [1, 2]:
		var marker: Node2D = _stage().get("spawn_markers")[slot]
		_check(marker.visible and (_stage().get("edit_status_labels")[slot] as Label).text.contains("시작 위치 표시됨"), "EDIT shows the computed start of P%d" % slot)
		edit_spawns[slot] = marker.position

func _play() -> void:
	_ready_ui()
	await _wait(func() -> bool: return transport.play_available, "Both READY")
	await _sync("ready-%d" % transport.load_id)
	if transport.role == "host":
		_check(transport.request_play() == OK, "Host starts shared PLAY")
	await _wait(func() -> bool: return transport.phase == "play" and transport.world_revision > 0 and transport.player_states.size() == 2, "Shared PLAY with Host world snapshot")
	await _wait(func() -> bool: return _grounded(1) and _grounded(2), "Both bodies settle on real Graphs")

func _replay() -> void:
	await _wait(func() -> bool: return transport.phase == "edit" and transport.graph_states.size() == 2 and _state(1)["valid"] and _state(2)["valid"] and not _state(1)["ready"] and not _state(2)["ready"], "EDIT with PLAY start formulas confirmed, READY off")
	_check(_state(1)["formula"] == "2" and _state(2)["formula"] == "2" and not _state(1)["ready"] and not _state(2)["ready"], "PLAY start formulas kept; READY off")
	# Both peers observe READY off before either presses READY again.
	replays += 1
	await _sync("replay-%d" % replays)
	await _play()

func _graph(slot: int) -> GraphPlatform:
	return _stage().get("confirmed_graphs")[slot] as GraphPlatform

## Non-fatal wait: records the failure but lets the later flows still run.
func _soft_wait(predicate: Callable, text: String, timeout: int = 5000) -> void:
	var deadline: int = Time.get_ticks_msec() + timeout
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	_soft_check(bool(predicate.call()), text)

func _soft_check(value: bool, text: String) -> void:
	if not value:
		deferred_failures.append(text)

func _reset_checks(attempt: int) -> void:
	await _wait(func() -> bool: return transport.attempt_id == attempt and _body(2).get("respawn_generation") == attempt, "Joint reset attempt %d" % attempt)
	await _soft_wait(func() -> bool: return _body(1).get("respawn_generation") == attempt and _grounded(1) and _grounded(2) and absf(_body(1).position.x - 470.0) < 2.0 and absf(_body(2).position.x - 1170.0) < 2.0 and not transport.exited[1] and not transport.exited[2], "Both players back on this PLAY's Spawn, neither exited (attempt %d)" % attempt)
	_check(transport.phase == "play" and transport.terrain == {1: "2", 2: "2"} and _graph(1).formula == "2" and _graph(2).formula == "2" and _graph(1).collision_active and _graph(2).collision_active, "PLAY start formulas restored with real collision")
	_check(transport.gravity == Vector2.DOWN and (_body(1).get("gravity_direction") as Vector2) == Vector2.DOWN and (_body(2).get("gravity_direction") as Vector2) == Vector2.DOWN, "Stage default gravity restored")
	_check(transport.inventories == {1: {}, 2: {}} and transport.items_taken.is_empty() and transport.previews == {1: {}, 2: {}}, "Both inventories cleared, field Items restored, previews cleared")
	for area: Area2D in _stage().get("items").values():
		_check(area.visible, "Field Item visible again")
	_check(transport.collected_coins.is_empty() and not transport.coop_clear and transport.edit_requests == {1: false, 2: false}, "Coin 0, Clear and R requests reset")
	_soft_check(not transport.exited[1] and not transport.exited[2], "Exit flags reset")
	for area: Area2D in _stage().get("coins").values():
		_check(area.visible, "Coin reappears")
	_soft_check(_body(1).visible and _body(2).visible and _body(1).get("stage_active") and _body(2).get("stage_active"), "Both bodies active (an exited one revived)")
	_check(not bool(_stage().get("_overview")) and (_stage().get("_item_kind") as String).is_empty(), "Item UI and overview Camera closed")

func _host_rules() -> void:
	await _enter_stage(2)
	await _edit_spawn_checks()
	await _play()
	_check(transport.terrain == {1: "2", 2: "2"} and transport.attempt_id == 0 and transport.gravity == Vector2.DOWN, "World starts from PLAY start formulas/default gravity")
	for slot: int in [1, 2]:
		_check(_stage().get("spawn_positions")[slot].is_equal_approx(edit_spawns[slot]), "EDIT marker equals the PLAY Spawn of P%d" % slot)
	# Real pickup: P1 walks onto the derivative Item.
	await _move_to(330)
	await _wait(func() -> bool: return int(transport.inventories[1].get("differentiate", 0)) == 1 and transport.items_taken.get("stage2/item/differentiate") == 1, "Host confirms P1 pickup")
	_check(not (_stage().get("items")["stage2/item/differentiate"] as Area2D).visible, "Picked Item hidden")
	# The gravity Item is reachable only from the original y = 2 floor.
	await _move_to(660)
	await _wait(func() -> bool: return int(transport.inventories[1].get("gravity", 0)) == 1, "P1 picks the gravity Item")
	await _sync("items")
	# Open, preview the partner Graph, cancel: nothing consumed.
	var follow_zoom: Vector2 = (_stage().get("camera") as Camera2D).zoom
	await _tap(KEY_1)
	_check(_stage().get("_item_kind") == "differentiate" and bool(_stage().get("_overview")) and (_stage().get("camera") as Camera2D).zoom.x < follow_zoom.x, "Item UI opens with the user's overview Camera")
	await _tap(KEY_RIGHT)
	await _wait(func() -> bool: return transport.previews[1].get("target") == "2:0" and transport.previews[1].get("formula") == "0", "Host-confirmed preview of the P2 Graph")
	var x_before: float = _body(1).position.x
	await _ticks(30)
	_check(transport.player_tick > 0 and not transport.coop_paused and (_stage().get("preview_graphs")[1] as GraphPlatform).visible and not (_stage().get("preview_graphs")[1] as GraphPlatform).collision_active, "World keeps running; preview drawn without collision")
	_check(absf(_body(1).position.x - x_before) < 1.0, "Item UI owns keys; body still simulated in place")
	await _sync("preview")
	await _sync("preview-seen")
	await _tap(KEY_ESCAPE)
	_check((_stage().get("_item_kind") as String).is_empty() and not bool(_stage().get("_overview")) and transport.previews[1].is_empty() and int(transport.inventories[1].get("differentiate", 0)) == 1 and transport.phase == "play" and not transport.coop_paused, "ESC cancels the Item first; nothing consumed")
	# Apply the derivative to the partner-owned Graph under P1: real fall to y=0.
	await _tap(KEY_1)
	await _tap(KEY_RIGHT)
	await _tap(KEY_ENTER)
	await _wait(func() -> bool: return transport.terrain[2] == "0" and _graph(2).formula == "0" and _graph(2).collision_active and not transport.inventories[1].has("differentiate"), "APPLY changes the real P2 Graph and consumes one")
	await _wait(func() -> bool: return _grounded(1) and _body(1).position.y > 535.0, "P1 lands on the transformed real collision")
	_check(_graph(2).graph_color == preload("res://scripts/coop_palette.gd").owner_color(2) and _graph(2).domain_min == 0.0 and _graph(2).domain_max == 14.0, "Owner color/Domain kept")
	await _sync("derivative-applied")
	await _sync("integral-applied")
	await _wait(func() -> bool: return transport.terrain[2] == "(0)+(-0.5)" and _grounded(1) and _body(1).position.y > 560.0, "Client integral lowers the real floor under P1")
	# Shared pause: ESC pauses both, then resumes.
	await _tap(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.coop_paused and (_stage().get("pause_overlay") as Control).visible, "ESC opens the shared pause")
	await _sync("paused")
	await _sync("pause-checked")
	await _tap(KEY_ESCAPE)
	await _wait(func() -> bool: return not transport.coop_paused, "ESC resumes")
	await _sync("resumed")
	# Shared gravity: both bodies fall upward together, then one joint reset.
	await _sync("gravity-ready")
	await _tap(KEY_1)
	await _tap(KEY_UP)
	await _wait(func() -> bool: return transport.gravity == Vector2.UP and (_body(1).get("gravity_direction") as Vector2) == Vector2.UP and (_body(2).get("gravity_direction") as Vector2) == Vector2.UP and not transport.inventories[1].has("gravity"), "Gravity applies to both players and consumes one")
	await _reset_checks(1)
	await _ticks(30)
	_check(transport.attempt_id == 1, "Near-simultaneous double fall resets exactly once")
	await _sync("reset-1")
	# Joint R keeps the existing EDIT return policy and clears the new world.
	await _r()
	await _wait(func() -> bool: return transport.phase == "edit", "Joint R returns both to EDIT")
	_check(transport.world_revision == 0 and transport.attempt_id == 0 and transport.inventories == {1: {}, 2: {}} and transport.terrain.is_empty(), "EDIT return clears the shared PLAY world")
	await _replay()
	await _jump_exit(1)
	await _wait(func() -> bool: return transport.coop_clear, "Joint Clear")
	await _ticks(3)
	_check((_stage().get("clear_actions") as Control).visible and (_stage().get("clear_retry") as Button).visible and not (_stage().get("clear_next") as Button).visible, "Clear offers RETRY/STAGE SELECT; no NEXT on the last Stage")
	await _sync("clear-1")
	# Client requested RETRY → same Stage EDIT with PLAY start formulas.
	await _replay()
	# One player exits; the other dies on a real hazard: both restart.
	await _jump_exit(1)
	await _sync("p1-exited")
	await _reset_checks(1)
	await _sync("reset-2")
	if transport.exited[1]:
		_soft_check(false, "Revived P1 must not re-trigger the Exit at its Spawn")
	else:
		await _jump_exit(1)
	await _sync("p1-exit-again")
	await _wait(func() -> bool: return transport.coop_clear, "Second joint Clear")
	await _sync("clear-2")
	(_stage().get("clear_select") as Button).pressed.emit()
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.remote_id != 0 and screen.get("coop_stage") == null, "Host STAGE SELECT keeps the connection")
	await _sync("stage-select")
	await _wait(func() -> bool: return transport.selected_stage == 1, "Client request selects Stage 1; Host confirms")
	await _sync("stage-1-selected")

func _client_rules() -> void:
	await _enter_stage(2)
	await _edit_spawn_checks()
	await _play()
	await _move_to(1310)
	await _wait(func() -> bool: return int(transport.inventories[2].get("integrate", 0)) == 1 and transport.items_taken.get("stage2/item/integrate") == 2, "Host confirms P2 pickup")
	await _sync("items")
	await _sync("preview")
	var preview: GraphPlatform = _stage().get("preview_graphs")[1]
	_check(preview.visible and preview.formula == "0" and preview.domain_min == 0.0 and not preview.collision_active, "Partner preview visible on the Client, no collision")
	_check(_stage().get("camera_target_slot") == 2 and not bool(_stage().get("_overview")) and (_stage().get("_item_kind") as String).is_empty(), "Client keeps its own follow Camera; no forced UI")
	await _sync("preview-seen")
	await _sync("derivative-applied")
	_check(transport.terrain[2] == "0" and _graph(2).formula == "0" and _graph(2).collision_active, "Client mirrors the applied terrain")
	# Integral on the P2 Graph with C typed into the real LineEdit.
	await _tap(KEY_1)
	_check(_stage().get("_item_kind") == "integrate" and _stage().get("_item_target") == 2, "Integral UI targets own Graph by default")
	var field: LineEdit = _stage().get("item_constant")
	field.grab_focus()
	field.select_all()
	_key(KEY_BACKSPACE)
	for character: String in "-0.5":
		var key: InputEventKey = InputEventKey.new()
		key.pressed = true
		key.unicode = character.unicode_at(0)
		root.push_input(key, true)
	await _wait(func() -> bool: return transport.previews[2].get("formula") == "(0)+(-0.5)", "C preview confirmed by Host")
	# A stale base is rejected without consuming.
	transport.request_item("apply", "integrate", "2:0", -0.5, "stale")
	await _ticks(10)
	_check(int(transport.inventories[2].get("integrate", 0)) == 1, "Stale/failed apply consumes nothing")
	await _tap(KEY_ENTER)
	await _wait(func() -> bool: return transport.terrain[2] == "(0)+(-0.5)" and not transport.inventories[2].has("integrate"), "Integral applied and consumed once")
	await _sync("integral-applied")
	await _sync("paused")
	var x_paused: float = _body(2).position.x
	_hold(KEY_D, true)
	await _ticks(20)
	_hold(KEY_D, false)
	_check(transport.coop_paused and absf(_body(2).position.x - x_paused) < 1.0 and (_stage().get("pause_overlay") as Control).visible, "Shared pause stops the Client's own prediction")
	await _sync("pause-checked")
	await _sync("resumed")
	await _sync("gravity-ready")
	await _reset_checks(1)
	await _sync("reset-1")
	await _r()
	await _wait(func() -> bool: return transport.phase == "edit", "Client joint EDIT")
	await _replay()
	await _jump_exit(2)
	await _wait(func() -> bool: return transport.coop_clear and (_stage().get("clear_actions") as Control).visible, "Client Clear actions")
	await _sync("clear-1")
	(_stage().get("clear_retry") as Button).pressed.emit() # Client requests; Host confirms.
	await _replay()
	await _sync("p1-exited")
	_check(transport.exited[1], "Client sees P1 exited")
	# Real spike contact on the right: hold D until the Host confirms the reset.
	_hold(KEY_D, true)
	await _wait(func() -> bool: return transport.attempt_id == 1, "P2 walks into the real spike Area")
	_hold(KEY_D, false)
	await _reset_checks(1)
	await _sync("reset-2")
	await _sync("p1-exit-again")
	await _jump_exit(2)
	await _wait(func() -> bool: return transport.coop_clear, "Client second Clear")
	await _sync("clear-2")
	await _wait(func() -> bool: return transport.phase == "stage_select" and screen.get("coop_stage") == null, "Client follows Host to Stage Select")
	await _sync("stage-select")
	_check(transport.select_stage(1) == ERR_UNAUTHORIZED and transport.request_flow("select", 1) == OK, "Client cannot mutate, only request")
	await _wait(func() -> bool: return transport.selected_stage == 1, "Client sees confirmed Stage 1")
	await _sync("stage-1-selected")
