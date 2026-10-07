extends "res://tests/online_objectives_validation.gd"

var old_context: Dictionary = {}

func _mark(value: String) -> void:
	var file: FileAccess = FileAccess.open("res://.godot/mp6/mp9c-" + value, FileAccess.WRITE)
	file.store_string("ready")
	file.close()

func _marked(value: String) -> bool:
	return FileAccess.file_exists("res://.godot/mp6/mp9c-" + value)

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set_script(load("res://tests/online_prediction_transport_fixture.gd"))
	transport.configure()
	transport.set("preset_mode", "coop") # Legacy Co-op checks skip the B1 mode window.
	transport.changed.connect(_latch_stage_select)
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		transport.host_session("준호")
		await _host_requests()
	else:
		transport.join_session("127.0.0.1", "준호")
		await _client_requests()
	transport.close_session()
	await _ticks(2)
	_check(transport.edit_requests == {1: false, 2: false}, "Session close clears edit requests")
	current_scene = null
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("MP9C VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _r() -> void:
	_hold(KEY_R, true)
	await _ticks(2)
	_hold(KEY_R, false)
	await _ticks(1)

func _request(slot: int, sequence: int, requested: bool) -> Dictionary:
	return {"kind": "edit_request", "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "phase": "play", "slot": slot, "sequence": sequence, "requested": requested}

func _request_hud() -> void:
	for slot: int in [1, 2]:
		var label: Label = _stage().get("edit_request_labels")[slot]
		_check(label.visible == transport.edit_requests[slot], "HUD shows only Host-confirmed request")
		_check(label.get_theme_color("font_color") == preload("res://scripts/coop_palette.gd").owner_color(slot), "Request row retains owner color")
		if label.visible:
			_check(label.text.contains("EDIT 요청") and label.global_position.y > (_stage().get("status_labels")[slot] as Control).global_position.y, "Request appears below name")

func _reset_checks() -> void:
	_check(transport.phase == "edit" and transport.transition_id > int(old_context["transition"]) and transport.load_id == int(old_context["load"]), "Host joint EDIT invalidates PLAY transition without changing load")
	_check(transport.edit_requests == {1: false, 2: false} and transport.play_snapshot == 0 and transport.play_revisions.is_empty(), "Request and PLAY context reset")
	_check(transport.collected_coins.is_empty() and transport.gameplay_revision == 0 and transport.coin_revision == 0 and not transport.exited[1] and not transport.exited[2] and not transport.coop_clear, "Coin/Exit/Clear attempt reset")
	_check(transport.player_states.is_empty() and transport.input_history.is_empty() and transport.get("_host_inputs").is_empty() and transport.player_tick == 0 and transport.last_ack == 0 and transport.last_input_sequence == 0, "Physics/input/ACK/history reset")
	_check(transport.respawn_generations == {1: 0, 2: 0} and transport.respawn_states.is_empty() and _stage().get("players").is_empty() and _stage().get("camera_target_slot") == 0, "Respawn/bodies/follow cleared")
	for slot: int in [1, 2]:
		_check(_state(slot)["valid"] and _state(slot)["formula"] == "2" and not _state(slot)["ready"], "PLAY start formula remains CONFIRMED; READY OFF")
		_check(not (_stage().get("confirmed_graphs")[slot] as GraphPlatform).collision_active, "Actual Graph Collision OFF in EDIT")
	_check((_stage().get("formula_input") as LineEdit).text == "2" and (_stage().get("formula_input") as LineEdit).editable, "Local draft restored to PLAY start formula")
	_check(not transport.play_available and (_stage().get("ready_button") as Button).disabled == false, "Explicit READY required again")
	_hud_reset_checks()

func _hud_reset_checks() -> void:
	_check(not (_stage().get("status_hud") as Control).visible and not (_stage().get("clear_label") as Control).visible, "PLAY HUD/Clear hidden in EDIT")
	for area: Area2D in _stage().get("coins").values():
		_check(area.visible, "Collected Coin visual restored")

func _wait_reset() -> void:
	await _wait(func() -> bool: return transport.phase == "edit" and transport.graph_states.size() == 2 and not _state(1)["ready"] and not _state(2)["ready"], "Both EDIT with restored graph snapshot")
	await _ticks(2)
	_reset_checks()
	_mark("reset-" + transport.role)
	await _wait(func() -> bool: return _marked("reset-client") and _marked("reset-host"), "Both reset checks finished before READY")

func _next_play() -> void:
	# Reconfirming the same formula must retain existing READY/Confirm semantics.
	var revision: int = int(_state(transport.local_slot())["revision"])
	_confirm_ui(true)
	await _ticks(2)
	_check(int(_state(transport.local_slot())["revision"]) == revision, "Same formula Confirm remains idempotent")
	_ready_ui()
	await _wait(func() -> bool: return transport.play_available, "Both explicitly READY after joint EDIT")
	if transport.role == "host":
		_check(transport.request_play() == OK, "Host can restart shared PLAY through existing barrier")
	await _wait(func() -> bool: return transport.phase == "play" and transport.player_states.size() == 2 and transport.gameplay_revision > 0, "Second shared PLAY")
	await _wait(func() -> bool: return _grounded(1) and _grounded(2), "New bodies settle")
	_check(transport.edit_requests == {1: false, 2: false}, "Fresh PLAY requests start OFF")

func _host_rejections() -> void:
	var before: Dictionary = transport.edit_requests.duplicate()
	var packet: Dictionary = _request(2, 1, true)
	transport.call("_receive_mp", 1, _bytes(packet))
	for field: String in ["session", "load", "transition", "phase", "slot", "sequence", "requested"]:
		var bad: Dictionary = packet.duplicate(true)
		bad[field] = "old" if field in ["session", "phase", "requested"] else (1 if field == "slot" else -1)
		transport.call("_receive_mp", transport.remote_id, _bytes(bad))
	transport.call("_receive_mp", transport.remote_id, _bytes({"kind": "edit_requests", "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "phase": "play", "revision": 999, "p1": true, "p2": true}))
	_check(transport.edit_requests == before and transport.phase == "play", "Wrong sender/slot/context/shape/Client final state all rejected")
	var duplicate: Dictionary = _request(1, int(transport.get("_edit_sequences")[1]), true)
	transport.call("_accept_edit_request", 1, duplicate)
	_check(transport.edit_requests == before, "Duplicate sequence never reapplies ON")

func _client_rejections_mp9c() -> void:
	var before: Dictionary = transport.edit_requests.duplicate()
	var packet: Dictionary = {"kind": "edit_requests", "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "phase": "play", "revision": 999, "p1": true, "p2": true}
	transport.call("_receive_mp", transport.api.get_unique_id(), _bytes(packet))
	for field: String in ["session", "load", "transition", "phase"]:
		var bad: Dictionary = packet.duplicate(true)
		bad[field] = "old" if field in ["session", "phase"] else -1
		transport.call("_receive_mp", 1, _bytes(bad))
	packet["revision"] = transport.get("_edit_revision")
	transport.call("_receive_mp", 1, _bytes(packet))
	_check(transport.edit_requests == before and transport.phase == "play", "Client rejects non-Host, stale context and duplicate snapshots")

func _host_requests() -> void:
	await _start_play()
	old_context = _request(2, 999, true)
	await _r()
	_check(transport.edit_requests[1] and not transport.edit_requests[2] and transport.phase == "play", "Host R ON does not end PLAY")
	_mark("host-on")
	await _move_to(600)
	_check(transport.phase == "play" and not transport.collected_coins.is_empty(), "Real Host movement and Coin contact continue with one request")
	_request_hud()
	await _r()
	_check(not transport.edit_requests[1], "Host second R OFF")
	_host_rejections()
	_mark("host-off")
	await _wait(func() -> bool: return _marked("client-off") and not transport.edit_requests[2], "Client ON/OFF while PLAY continues")
	# Real individual Exit, then the exited Host may still request EDIT.
	await _jump_exit(1)
	await _r()
	_check(transport.exited[1] and transport.edit_requests[1] and transport.phase == "play", "Exited Host may request while partner keeps PLAY")
	_mark("host-exited-request")
	await _wait_reset()
	await _next_play()
	transport.call("_receive_mp", transport.remote_id, _bytes(old_context))
	_check(transport.edit_requests == {1: false, 2: false} and transport.phase == "play", "Previous PLAY request rejected in new transition")
	# Host-only fixture mutation proves restoration, without adding gameplay items.
	_state(1)["formula"] = "3"
	(_stage().get("formula_input") as LineEdit).text = "x"
	_mark("second-play")
	await _wait(func() -> bool: return _marked("client-second-request") and transport.edit_requests[2], "Client starts reverse request order")
	old_context = _request(2, 999, true)
	await _r()
	await _wait(func() -> bool: return transport.phase == "edit", "Reverse order joint EDIT")
	await _ticks(3)
	_reset_checks()
	_mark("second-reset-host")
	await _wait(func() -> bool: return _marked("second-reset-client"), "Client reverse reset checks")
	# Host-confirmed Clear fixture checks policy without altering Stage content.
	_ready_ui()
	await _wait(func() -> bool: return transport.play_available, "Clear policy attempt READY")
	transport.request_play()
	await _wait(func() -> bool: return transport.phase == "play" and transport.gameplay_revision > 0, "Clear policy PLAY")
	transport.accept_objective_contact("", 1)
	transport.accept_objective_contact("", 2)
	_check(transport.coop_clear and transport.toggle_edit_request() == ERR_UNAUTHORIZED, "Host R blocked after STAGE CLEAR")
	_mark("clear-policy")
	await _wait(func() -> bool: return _marked("clear-client"), "Client Clear policy checked")
	transport.close_session()

func _client_requests() -> void:
	await _start_play()
	old_context = _request(2, 999, true)
	await _wait(func() -> bool: return _marked("host-on") and transport.edit_requests[1], "Host confirmed request visible on Client")
	_request_hud()
	await _wait(func() -> bool: return _marked("host-off") and not transport.edit_requests[1], "Host OFF visible on Client")
	_client_rejections_mp9c()
	await _r()
	await _wait(func() -> bool: return transport.edit_requests[2], "Client R confirmed ON")
	var tick: int = transport.player_tick
	var start: float = _body(2).position.x
	await _move_to(1040)
	_check(transport.phase == "play" and transport.player_tick > tick and _body(2).position.x < start - 70 and not transport.collected_coins.is_empty(), "P2 actual prediction/Host input/physics continues with one request")
	_request_hud()
	# Two rapid presses must cancel, even before confirmation round-trip.
	_hold(KEY_R, true)
	_hold(KEY_R, false)
	_hold(KEY_R, true)
	_hold(KEY_R, false)
	await _ticks(3)
	await _wait(func() -> bool: return transport.edit_requests[2], "Quick OFF/ON retains latest intent")
	await _r()
	await _wait(func() -> bool: return not transport.edit_requests[2], "Client second R OFF")
	_mark("client-off")
	await _wait(func() -> bool: return _marked("host-exited-request") and transport.edit_requests[1] and transport.exited[1], "Exited partner requests joint EDIT")
	await _r()
	await _wait_reset()
	await _next_play()
	transport.call("_send_mp", old_context) # Actual stale packet sent through ENet.
	await _wait(func() -> bool: return _marked("second-play"), "Host checks old-transition rejection")
	(_stage().get("formula_input") as LineEdit).text = "x"
	await _r()
	await _wait(func() -> bool: return transport.edit_requests[2], "Reverse order Client ON")
	_mark("client-second-request")
	old_context = _request(2, 999, true)
	await _wait(func() -> bool: return transport.phase == "edit" and not _state(1)["ready"] and not _state(2)["ready"], "Reverse order Client EDIT")
	await _ticks(3)
	_reset_checks()
	_mark("second-reset-client")
	await _wait(func() -> bool: return _marked("second-reset-host"), "Host reverse reset checks")
	_ready_ui()
	await _wait(func() -> bool: return transport.coop_clear and _marked("clear-policy"), "Host confirms STAGE CLEAR")
	_check(transport.toggle_edit_request() == ERR_UNAUTHORIZED and transport.edit_requests == {1: false, 2: false}, "Client R blocked after STAGE CLEAR")
	_mark("clear-client")
	await _wait(func() -> bool: return transport.role == "idle", "Host end cleans session")
