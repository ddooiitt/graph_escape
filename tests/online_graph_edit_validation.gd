extends "res://tests/online_stage_load_validation.gd"

func _stage() -> Control:
	return screen.get("coop_stage") as Control

func _state(slot: int) -> Dictionary:
	# Polling may legitimately cross a disconnect/reset. Assertions in _edit_ready
	# require both initialized slots rather than treating an empty EDIT as PASS.
	return transport.graph_states.get(slot, {})

func _type_formula(formula: String) -> void:
	var field: LineEdit = _stage().get("formula_input")
	field.grab_focus()
	if "--signal" in OS.get_cmdline_user_args():
		field.text = formula
		field.text_changed.emit(formula)
	else:
		field.select_all()
		_key(KEY_BACKSPACE)
		for index: int in range(formula.length()):
			var key: InputEventKey = InputEventKey.new()
			key.pressed = true
			key.unicode = formula.unicode_at(index)
			root.push_input(key, true)
	_check(field.text == formula, "GUI formula text matches actual key/signal input")

func _confirm_ui(enter: bool = false) -> void:
	if enter and "--signal" not in OS.get_cmdline_user_args():
		_key(KEY_ENTER)
	elif "--signal" not in OS.get_cmdline_user_args():
		var button: Button = _stage().get("confirm_button")
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.position = button.get_global_rect().get_center()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = true
		root.push_input(click, true)
		click.pressed = false
		root.push_input(click, true)
	else:
		(_stage().get("confirm_button") as Button).pressed.emit()

func _ready_ui() -> void:
	var button: Button = _stage().get("ready_button")
	_check(not button.disabled, "Separate READY enabled with confirmed Graph")
	if "--signal" in OS.get_cmdline_user_args():
		button.pressed.emit()
	else:
		button.grab_focus()
		_key(KEY_ENTER) # Focused Ready GUI activation, never Graph Confirm.

func _edit_ready() -> void:
	await _wait(func() -> bool: return transport.phase == "edit" and transport.graph_states.size() == 2, "Shared EDIT/initialized slot states")
	_check(_stage().get("owner_slot") == transport.local_slot() and _stage().get("view_area") == 3 - transport.local_slot(), "Slot-owned cross-area EDIT camera")
	_check(_stage().get("confirmed_graphs").size() == 2, "Exactly one confirmed Graph per owner")
	_check(not (_stage().get("domain_toggle") as Control).is_visible_in_tree() and (_stage().get("domain_toggle") as CheckBox).disabled and not (_stage().get("domain_min_input") as LineEdit).editable, "Stage 1 X RANGE hidden/locked")
	_check(_state(1)["min"] == 14.0 and _state(1)["max"] == 28.0 and _state(2)["min"] == 0.0 and _state(2)["max"] == 14.0, "Fixed World domains P1→P2 / P2→P1")
	await _probe()

func _visuals() -> void:
	for slot: int in [1, 2]:
		var state: Dictionary = _state(slot)
		var graph: GraphPlatform = _stage().get("confirmed_graphs")[slot]
		_check(graph.formula == state["formula"] and graph.domain_enabled and graph.domain_min == state["min"] and graph.domain_max == state["max"], "Both World Graphs match authoritative formula/Domain")
		_check(graph.global_position == Vector2(120, 560) and graph.scale == Vector2.ONE, "Same World origin and scale on both PCs")
		_check(graph.visible and not graph.collision_active and graph.collision_body.collision_layer == 0, "EDIT Graph physics disabled")
		var points: PackedVector2Array = graph.graph_line.points
		_check(points.size() > 1 and is_equal_approx(points[0].x / 50.0, state["min"]) and is_equal_approx(points[-1].x / 50.0, state["max"]), "Graph samples confined to assigned half")
	_check(transport.phase == "edit" and _stage().get_node_or_null("Player") == null, "PLAY_CAPABLE never starts PLAY/Player")
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp7-fix/graphs-%s.png" % transport.role)

func _bad_packet(owner: int, revision: float, formula: String = "x", minimum: float = 0.0, maximum: float = 14.0) -> void:
	transport.call("_send_mp", {"kind": "graph_request", "load": transport.load_id, "transition": transport.transition_id, "action": "confirm", "owner": owner, "revision": revision, "formula": formula, "domain": true, "min": minimum, "max": maximum})

func _snapshot_duplicate() -> void:
	transport.call("_send_mp", {"kind": "graphs", "load": transport.load_id, "transition": transport.transition_id, "revision": transport.graph_revision, "p1": _state(1), "p2": _state(2), "play_available": transport.play_available})

func _host() -> void:
	transport.host_session("GraphHost")
	await _ready_pair()
	_key(KEY_ENTER)
	await _edit_ready()
	_type_formula("0.1x")
	await process_frame
	await process_frame
	_check((_stage().get("preview") as GraphPlatform).visible and (_stage().get("preview") as GraphPlatform).formula == "0.1x", "P1 real typing updates local implicit-product Preview")
	_check(_state(1)["revision"] == 0, "Local draft sends no graph revision")
	_check(transport.request_graph("confirm", 2, 0, "x") == ERR_UNAUTHORIZED, "P1 cannot change P2")
	_confirm_ui(true)
	_check(_state(1)["revision"] == 1 and not _state(1)["ready"], "One Enter confirms exactly once, never READY")
	_mark("p1-confirmed")
	await _wait(func() -> bool: return _state(2).get("valid", false), "P2 Graph confirmed separately")
	_ready_ui()
	await _wait(func() -> bool: return _state(1).get("ready", false), "P1 separate READY")
	_check(not _state(2)["ready"] and not transport.play_available, "P1 READY alone does not allow PLAY")
	_mark("p1-ready")
	await _wait(func() -> bool: return transport.play_available and _marked("client-both-ready"), "Both READY remain ON")
	await _visuals()
	_snapshot_duplicate()
	transport.call("_confirm_graphs") # New snapshot, same confirmed graph state.
	_check(transport.request_graph("confirm", 1, 1, "nope(x)", true, 14.0, 28.0) == ERR_INVALID_PARAMETER, "Invalid Host confirmation rejected")
	_check(_state(1)["ready"] and _state(1)["revision"] == 1, "Invalid confirm preserves confirmed/READY")
	_type_formula("0.2x")
	await process_frame
	await process_frame
	_check(_state(1)["ready"] and transport.play_available and _state(1)["formula"] == "0.1x", "Typing/Preview does not unready or change confirmed Graph")
	_mark("host-draft")
	await _wait(func() -> bool: return _marked("client-sees-draft"), "Client keeps both READY with unchanged confirmed formula")
	_confirm_ui()
	_check(_state(1)["revision"] == 2 and not _state(1)["ready"] and _state(2)["ready"] and not transport.play_available, "Changed confirm unready only owner; graph revision +1")
	await _wait(func() -> bool: return _marked("client-sees-confirm"), "Remote confirm does not clear Client READY")
	_ready_ui()
	_mark("p1-ready-again")
	await _wait(func() -> bool: return _marked("attacks-sent"), "Forged owner/revision/formula/range requests")
	await create_timer(0.25).timeout
	_check(_state(1)["formula"] == "0.2x" and _state(1)["revision"] == 2 and _state(2)["formula"] == "sin(x)+1" and _state(2)["revision"] == 1 and transport.play_available, "Host rejects invalid requests without damaging good graphs/READY")
	_snapshot_duplicate()
	transport.call("_confirm_graphs")
	_mark("attacks-checked")
	await _wait(func() -> bool: return _state(2).get("revision", 0) == 2 and not _state(2).get("ready", true), "P2 changed confirm automatically clears P2 READY only")
	_check(_state(1)["ready"] and not transport.play_available, "P1 READY survives remote confirm")
	_mark("p2-confirm-checked")
	await _wait(func() -> bool: return transport.play_available and _marked("client-final"), "P2 READY toggled OFF/ON independently of revision")
	_confirm_ui() # Same current formula: no new Graph revision, no READY OFF.
	_check(_state(1)["revision"] == 2 and _state(1)["ready"] and transport.play_available, "Unchanged confirm idempotent")
	_snapshot_duplicate()
	var final: Dictionary = {"p1": _state(1), "p2": _state(2)}
	var file: FileAccess = FileAccess.open("res://.godot/mp6/final-state.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(final))
	file.close()
	_mark("final-checked")
	await _wait(func() -> bool: return transport.remote_id == 0, "Client disconnect")
	_check(transport.graph_states.is_empty() and not transport.play_available and transport.phase == "lobby", "Disconnect clears graphs/READY/availability")
	await _ready_pair()
	_key(KEY_SPACE)
	await _edit_ready()
	_check(_state(1)["revision"] == 0 and _state(2)["revision"] == 0 and not _state(1)["ready"] and not transport.play_available, "New EDIT clean slot states")
	await _wait(func() -> bool: return _marked("stale-sent"), "Previous load/session requests sent")
	await create_timer(0.2).timeout
	_check(not _state(2)["valid"] and _state(2)["revision"] == 0, "Old load/session packets ignored")
	_mark("stale-checked")
	await _wait(func() -> bool: return _state(2).get("ready", false), "New peer owns P2 slot and can confirm/READY")
	_check(_state(2)["owner"] == 2 and _state(2)["revision"] == 1 and not transport.play_available, "Peer ID never becomes graph owner")
	transport.close_session()

func _client() -> void:
	transport.join_session("127.0.0.1", "GraphClient")
	await _ready_pair()
	await _edit_ready()
	await _wait(func() -> bool: return _marked("p1-confirmed") and _state(1).get("revision", 0) == 1, "P1 confirmed snapshot")
	_check(not _state(1)["ready"] and not transport.play_available, "Confirm is distinct from READY")
	_check(transport.request_graph("confirm", 1, 1, "x") == ERR_UNAUTHORIZED, "P2 cannot edit P1")
	_type_formula("sin(x)+1")
	await process_frame
	await process_frame
	_check((_stage().get("preview") as GraphPlatform).visible, "P2 real typing local Preview")
	_confirm_ui(true)
	_check(not _state(2)["valid"], "Client submits request; does not commit locally")
	await _wait(func() -> bool: return _state(2).get("revision", 0) == 1, "P2 confirmed by Host")
	_check(not _state(2)["ready"], "Client Enter does not combine READY")
	await _wait(func() -> bool: return _marked("p1-ready") and _state(1).get("ready", false), "Only P1 READY first")
	_ready_ui()
	await _wait(func() -> bool: return transport.play_available, "Both READY/play-capable")
	await _visuals()
	_mark("client-both-ready")
	await _wait(func() -> bool: return _marked("host-draft"), "Host local typing after READY")
	await create_timer(0.15).timeout
	_check(_state(1)["formula"] == "0.1x" and _state(1)["revision"] == 1 and _state(1)["ready"] and _state(2)["ready"], "Duplicates/remote draft never unready either slot")
	_mark("client-sees-draft")
	await _wait(func() -> bool: return _state(1).get("revision", 0) == 2, "P1 new confirmed snapshot")
	_check(not _state(1)["ready"] and _state(2)["ready"] and not transport.play_available, "Other confirmed snapshot preserves my READY")
	_mark("client-sees-confirm")
	await _wait(func() -> bool: return _marked("p1-ready-again") and transport.play_available, "Host READY again")
	_type_formula("nope(x)")
	await process_frame
	_confirm_ui(true)
	_check((_stage().get("confirm_button") as Button).disabled and _state(2)["ready"] and _state(2)["formula"] == "sin(x)+1", "Invalid typing/Enter preserves confirmed Graph and READY")
	_bad_packet(1, 2, "x", 14.0, 28.0)
	_bad_packet(2, 0)
	_bad_packet(2, 1, "nope(x)")
	_bad_packet(2, 1, "x", 2.0, 6.0)
	_bad_packet(2, 1.5) # Fractional stale revision.
	_mark("attacks-sent")
	await _wait(func() -> bool: return _marked("attacks-checked"), "Host validated rejected packets")
	_check(_state(2)["revision"] == 1 and _state(2)["ready"] and transport.play_available, "Rejected request/identical snapshot preserves READY")
	_type_formula("sin(x)+2")
	_confirm_ui(true) # Immediate Enter before deferred text_changed: regression trigger.
	await _wait(func() -> bool: return _state(2).get("revision", 0) == 2 and _marked("p2-confirm-checked"), "P2 new confirmation committed")
	await process_frame
	await process_frame
	_check(not _state(2)["ready"] and _state(1)["ready"] and not transport.play_available, "Delayed text event cannot recreate READY side effects")
	_ready_ui()
	await _wait(func() -> bool: return transport.play_available, "P2 READY ON")
	_ready_ui()
	await _wait(func() -> bool: return not _state(2).get("ready", true), "P2 READY Toggle OFF")
	_check(_state(2)["revision"] == 2 and _state(1)["ready"] and not transport.play_available, "READY toggle does not increment Graph revision")
	_ready_ui()
	await _wait(func() -> bool: return transport.play_available, "P2 READY Toggle ON again")
	_mark("client-final")
	await _wait(func() -> bool: return _marked("final-checked"), "Host final unchanged-confirm snapshot")
	await create_timer(0.15).timeout
	var final: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/mp6/final-state.json"))
	_check(final == {"p1": _state(1), "p2": _state(2)} and transport.play_available, "Identical final formula/Domain/revision/READY on both peers")
	var stale_p1: Dictionary = _state(1).duplicate()
	stale_p1["revision"] = 1
	stale_p1["formula"] = "0.1x"
	var before_snapshot: int = transport.graph_revision
	transport.call("_receive_graphs", 1, {"kind": "graphs", "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "revision": before_snapshot + 1, "p1": stale_p1, "p2": _state(2), "play_available": true})
	_check(transport.graph_revision == before_snapshot and _state(1)["revision"] == 2 and transport.play_available, "New sequence cannot roll back confirmed Graph revision")
	var old_load: int = transport.load_id
	var old_transition: int = transport.transition_id
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client session cleanup")
	_check(transport.graph_states.is_empty() and not transport.play_available and screen.get("coop_stage") == null, "Normal empty state after disconnect")
	await create_timer(0.3).timeout
	transport.join_session("127.0.0.1", "GraphClient")
	await _ready_pair()
	await _edit_ready()
	_check(not _state(1)["valid"] and not _state(2)["ready"] and _state(2)["revision"] == 0, "Rejoin EDIT clean state")
	transport.call("_send_mp", {"kind": "graph_request", "load": old_load, "transition": old_transition, "action": "confirm", "owner": 2, "revision": 0, "formula": "x", "domain": true, "min": 0.0, "max": 14.0})
	transport.call("_receive_graphs", 1, {"kind": "graphs", "session": "old-session", "load": transport.load_id, "transition": transport.transition_id})
	_mark("stale-sent")
	await _wait(func() -> bool: return _marked("stale-checked"), "Old-session packet rejected")
	_type_formula("x+1")
	_confirm_ui(true)
	await _wait(func() -> bool: return _state(2).get("valid", false), "New session confirms normally")
	_ready_ui()
	await _wait(func() -> bool: return transport.role == "idle", "Host close clears Client")
	_check(transport.graph_states.is_empty() and not transport.play_available and screen.get("coop_stage") == null, "Empty Graph dictionary accessed safely only across reset/disconnect")

func _scene() -> void:
	var rules: Script = load("res://scripts/coop_graph_rules.gd")
	_check(rules.validate("2x+sin(x)", true, 0.0, 4.0).is_empty(), "Existing implicit-product/function Parser policy")
	_check(not rules.validate("x", true, 4.0, 2.0).is_empty(), "Existing Domain reversed blocked")
	_check(not rules.validate("x", true, -1.0, 4.0).is_empty(), "Existing Domain outside Stage blocked")
	_check(not rules.validate("not_supported(x)", false, 0.0, 28.0).is_empty(), "Unsupported function rejected")
	_check(rules.validate_stage1(1, "x", true, 14.0, 28.0).is_empty() and not rules.validate_stage1(1, "x", true, 0.0, 14.0).is_empty(), "Stage 1 fixed cross-area policy")
