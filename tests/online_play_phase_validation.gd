extends "res://tests/online_graph_edit_validation.gd"

# "<session>/<load>" of the latest Stage Select seen via transport.changed.
var _select_seen: String = ""

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	screen.set_script(load("res://tests/online_play_phase_fixture.gd"))
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set("preset_mode", "coop") # Legacy Co-op checks skip the B1 mode window.
	transport.message.connect(func(text: String) -> void: print(text))
	transport.changed.connect(_latch_stage_select)
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		await _host()
	elif "--client" in OS.get_cmdline_user_args():
		await _client()
	else:
		_check(transport.request_play() == ERR_UNAUTHORIZED, "Idle cannot enter PLAY")
	transport.close_session()
	await process_frame
	await process_frame
	current_scene = null
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("MP8A VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _play_button() -> Button:
	return _stage().get("play_button") as Button

func _click_play() -> void:
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.position = _play_button().get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)

func _ack(token: int, session: String = "", snapshot: int = -1) -> void:
	var packet: Dictionary = {"kind": "play_ready", "session": transport.session_id if session.is_empty() else session, "load": transport.load_id, "transition": token, "graph_snapshot": transport.play_snapshot if snapshot < 0 else snapshot, "graph_revisions": transport.play_revisions, "ok": true}
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0, transport.MP5_MAGIC)
	bytes.append_array(JSON.stringify(packet).to_utf8_buffer())
	transport.api.send_bytes(bytes, 1, MultiplayerPeer.TRANSFER_MODE_RELIABLE)

func _locked() -> void:
	_check(not (_stage().get("formula_input") as LineEdit).editable and _play_button().disabled, "Transition/PLAY locks editor and PLAY input")
	var slot: int = transport.local_slot()
	_check(transport.request_graph("confirm", slot, _state(slot)["revision"], "x", true, _state(slot)["min"], _state(slot)["max"]) == ERR_UNAUTHORIZED, "Confirm rejected outside EDIT")
	_check(transport.request_graph("ready", slot, _state(slot)["revision"], "", true, _state(slot)["min"], _state(slot)["max"], false) == ERR_UNAUTHORIZED, "READY rejected outside EDIT")

func _presentation(play: bool) -> void:
	_check(transport.phase == ("play" if play else "play_preparing"), "Host-authoritative phase")
	_check(not (_stage().get("editor_panel") as Control).is_visible_in_tree(), "PLAY editor/formula/Domain hidden")
	_check(not (_stage().get_node("WorldView/Viewport/World/CoordinateGrid") as Node2D).is_visible_in_tree(), "Grid/axes/ticks/numbers hidden together")
	_check(not (_stage().get("preview") as GraphPlatform).visible and not (_stage().get("edit_status_panel") as Control).visible, "Draft Preview and formula reference hidden")
	if play:
		_check(_stage().get("camera_target_slot") == transport.local_slot(), "PLAY Camera follows local body")
	else:
		_check((_stage().get("camera") as Camera2D).position == Vector2(470 if transport.local_slot() == 1 else 1170, 360), "Preparation preserves area view until body exists")
	for slot: int in [1, 2]:
		var graph: GraphPlatform = _stage().get("confirmed_graphs")[slot]
		_check(graph.confirmed and graph.visible and graph.global_position == Vector2(120, 560) and graph.scale == Vector2.ONE and graph.formula == _state(slot)["formula"], "Two confirmed Graphs retained in identical World")
		_check(graph.collision_active == play and graph.collision_body.collision_layer == (1 if play else 0), "Collision OFF while preparing, ON only after shared PLAY")
		_check(not graph.graph_label.visible, "Formula/domain labels absent from PLAY")
		_check(graph.collision_body.get_child_count() > 0, "Existing actual collision segments retained")
		for shape: Node in graph.collision_body.get_children():
			_check(shape is CollisionShape2D and (shape as CollisionShape2D).shape is SegmentShape2D, "Real StaticBody2D/SegmentShape2D")
	_check(_stage().get("players").size() == (2 if play else 0), "MP8B1 Players spawn only after shared PLAY; none while preparing")
	_check((screen.get("fade") as ColorRect).color.a == 0.0, "No EDIT/PLAY Fade added")
	_locked()

func _latch_stage_select() -> void:
	if transport.phase == "stage_select":
		_select_seen = "%s/%d" % [transport.session_id, transport.load_id]

func _ready_pair() -> void:
	# Derived validators override _run(), so connect on their shared entry path.
	if not transport.changed.is_connected(_latch_stage_select):
		transport.changed.connect(_latch_stage_select)
	# The Client may hold Stage Select for ~1ms before the Host's Enter moves on,
	# so latch it from the phase signal instead of polling the current phase.
	_select_seen = ""
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Two names")
	transport.set_ready(true)
	await _wait(func() -> bool: return _select_seen.begins_with(transport.session_id + "/"), "Ready/Fade Stage Select")

func _enter_clean() -> void:
	await _ready_pair()
	if transport.role == "host":
		_key(KEY_ENTER)
	await _edit_ready()
	_check(transport.play_snapshot == 0 and transport.play_revisions.is_empty(), "New EDIT has no stale PLAY context")
	_check(_state(1)["revision"] == 0 and _state(2)["revision"] == 0 and not _state(1)["ready"] and not _state(2)["ready"], "New EDIT Graph/READY clean")
	# Neither peer may Confirm until both verified this session/load's clean EDIT.
	var key: String = "%s-%d" % [transport.session_id, transport.load_id]
	var other: String = "client" if transport.role == "host" else "host"
	_mark("clean-edit-%s-%s" % [transport.role, key])
	await _wait(func() -> bool: return _marked("clean-edit-%s-%s" % [other, key]), "Both peers verified clean EDIT for this load")

func _confirm_and_ready() -> void:
	_type_formula("0.1x" if transport.role == "host" else "sin(x)+1")
	_confirm_ui(true)
	await _wait(func() -> bool: return _state(transport.local_slot()).get("valid", false), "Own graph confirmed")
	_ready_ui()
	await _wait(func() -> bool: return transport.play_available, "Both confirmed and READY")

func _host() -> void:
	transport.host_session("PlayHost")
	await _enter_clean()
	_check(_play_button().disabled and not transport.can_start_play(), "Missing Graph disables PLAY")
	_type_formula("0.1x")
	_confirm_ui(true)
	_ready_ui()
	_check(_play_button().disabled, "One READY/missing P2 confirmed disables PLAY")
	_mark("one-ready")
	await _wait(func() -> bool: return transport.play_available and _marked("client-ready"), "Both graphs READY")
	_check(not _play_button().disabled and transport.phase == "edit", "Host PLAY enabled; no automatic transition")
	await _visuals()
	_click_play()
	await _wait(func() -> bool: return transport.phase == "play_preparing" and transport.get("_barrier").get(1, false), "Host prepared ACK")
	await _wait(func() -> bool: return _marked("stale-acks"), "Client stale/legacy ACKs sent")
	await create_timer(0.2).timeout
	_check(transport.phase == "play_preparing" and not transport.get("_barrier").get(transport.remote_id, false), "One ACK plus stale/session/revision/legacy ACKs never commit PLAY")
	_presentation(false)
	_mark("disconnect-transition")
	await _wait(func() -> bool: return transport.remote_id == 0 and transport.phase == "lobby", "Disconnect during transition cleanup")
	_check(transport.graph_states.is_empty() and transport.play_snapshot == 0 and transport.get("_barrier").is_empty() and screen.get("coop_stage") == null, "No partial PLAY/Graph/ACK state after disconnect")
	await _enter_clean()
	await _confirm_and_ready()
	_mark("attempt-two-ready")
	_click_play()
	await _wait(func() -> bool: return transport.phase == "edit" and _marked("client-saw-failure"), "Failed preparation safely restores EDIT")
	_check((_stage().get("editor_panel") as Control).visible and (_stage().get_node("WorldView/Viewport/World/CoordinateGrid") as Node2D).visible, "Rollback restores EDIT editor/grid")
	await _visuals()
	# Re-check at click even if a previously rendered enabled button is stale.
	_state(1)["ready"] = false
	_check(transport.request_play() == ERR_UNAUTHORIZED and transport.phase == "edit", "Click revalidates live READY")
	_state(1)["ready"] = true
	_mark("invalidate-retry")
	_click_play()
	await _wait(func() -> bool: return transport.phase == "play_preparing" and transport.get("_barrier").get(1, false), "Held graph invalidation attempt")
	await _wait(func() -> bool: return _marked("client-saw-held-retry"), "Client observes held retry before fixture invalidates revision")
	_state(1)["revision"] = int(_state(1)["revision"]) + 1
	await _wait(func() -> bool: return transport.phase == "edit", "Revision change while preparing cancels PLAY")
	_mark("revision-cancelled")
	await _wait(func() -> bool: return _marked("client-ready-final"), "Both peers back in EDIT")
	_click_play()
	await _wait(func() -> bool: return transport.phase == "play_preparing" and transport.get("_barrier").get(1, false), "Final attempt waits for Client ACK")
	_check(transport.phase != "play", "Host alone cannot start")
	_mark("release-play")
	await _wait(func() -> bool: return transport.phase == "play" and _marked("client-play"), "Two ACKs commit PLAY on both peers")
	_presentation(true)
	transport.call("_confirm_mp") # Idempotent current PLAY snapshot also stays PLAY.
	await _probe()
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp8a/play-host.png")
	_mark("host-play")
	await _wait(func() -> bool: return transport.remote_id == 0 and transport.phase == "lobby", "Disconnect during PLAY returns Host Lobby")
	_check(transport.graph_states.is_empty() and transport.play_revisions.is_empty() and not transport.play_available and screen.get("coop_stage") == null, "PLAY state cleared on departure")
	# New transport session, not just a new stage load.
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Host closed")
	transport.host_session("PlayHostNew")
	_mark("fresh-host")
	await _enter_clean()
	await _wait(func() -> bool: return _marked("fresh-client"), "Fresh Client confirms clean state")
	transport.close_session()

func _client() -> void:
	screen.set("play_behavior", "hold")
	transport.join_session("127.0.0.1", "PlayClient")
	await _enter_clean()
	await _wait(func() -> bool: return _marked("one-ready"), "Only P1 READY")
	_check(_play_button().disabled and transport.request_play() == ERR_UNAUTHORIZED, "Client has no PLAY authority")
	await _confirm_and_ready()
	_mark("client-ready")
	await _wait(func() -> bool: return transport.phase == "play_preparing", "Client transition presentation")
	_presentation(false)
	_ack(transport.transition_id - 1)
	_ack(transport.transition_id, "old-session")
	_ack(transport.transition_id, "", transport.play_snapshot - 1)
	transport.call("_send_mp", {"kind": "ack", "phase": "play_preparing", "transition": transport.transition_id})
	transport.call("_send_mp", {"kind": "graph_request", "load": transport.load_id, "transition": transport.transition_id, "action": "ready", "owner": 2, "revision": _state(2)["revision"], "ready": false})
	transport.call("_send_mp", {"kind": "graph_request", "load": transport.load_id, "transition": transport.transition_id, "action": "confirm", "owner": 2, "revision": _state(2)["revision"], "formula": "x", "domain": true, "min": 0.0, "max": 14.0})
	_mark("stale-acks")
	await _wait(func() -> bool: return _marked("disconnect-transition"), "Host verified one ACK barrier")
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client transition disconnect")
	_check(transport.graph_states.is_empty() and transport.play_snapshot == 0 and screen.get("coop_stage") == null, "Client cleans interrupted preparation")
	await create_timer(0.3).timeout
	screen.set("play_behavior", "fail")
	transport.join_session("127.0.0.1", "PlayClient")
	await _enter_clean()
	await _confirm_and_ready()
	await _wait(func() -> bool: return _marked("attempt-two-ready") and transport.phase == "edit" and transport.transition_id >= 7, "Failure rollback received")
	screen.set("play_behavior", "hold")
	_mark("client-saw-failure")
	await _wait(func() -> bool: return _marked("invalidate-retry") and transport.phase == "play_preparing", "Held second preparation")
	var old_token: int = transport.transition_id
	_mark("client-saw-held-retry")
	await _wait(func() -> bool: return _marked("revision-cancelled") and transport.phase == "edit" and _state(1).get("revision", 0) == 2, "Changed revision cancels both presentations")
	_check((_stage().get("editor_panel") as Control).visible and (_stage().get("camera") as Camera2D).position == Vector2(470, 360), "EDIT cross-area camera restored for P2")
	_mark("client-ready-final")
	await _wait(func() -> bool: return transport.phase == "play_preparing" and _marked("release-play"), "Final transition held until Host inspection")
	_ack(old_token)
	await create_timer(0.1).timeout
	_check(transport.phase == "play_preparing", "Old cancelled transition cannot commit retry")
	screen.set("play_behavior", "normal")
	await _wait(func() -> bool: return transport.phase == "play", "Host confirms PLAY after both ACKs")
	_presentation(true)
	_mark("client-play")
	await _probe()
	await _wait(func() -> bool: return _marked("host-play"), "Both screens PLAY")
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp8a/play-client.png")
	var previous_session: String = transport.session_id
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client disconnect during PLAY")
	_check(transport.graph_states.is_empty() and transport.play_revisions.is_empty() and transport.get("_barrier").is_empty(), "Client clears all PLAY state")
	await _wait(func() -> bool: return _marked("fresh-host"), "Host opens new session")
	transport.join_session("127.0.0.1", "ClientNew")
	await _enter_clean()
	_check(transport.session_id != previous_session and transport.phase == "edit" and transport.play_snapshot == 0, "Fresh session never inherits PLAY/transition")
	_mark("fresh-client")
	await _wait(func() -> bool: return transport.role == "idle", "Host end clears fresh session")
