extends "res://tests/online_player_physics_validation.gd"

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	screen.set_script(load("res://tests/online_play_phase_fixture.gd"))
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set_script(load("res://tests/online_prediction_transport_fixture.gd"))
	transport.configure()
	transport.set("preset_mode", "coop") # Legacy Co-op checks skip the B1 mode window.
	transport.message.connect(func(text: String) -> void: print(text))
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		await _host()
	elif "--client" in OS.get_cmdline_user_args():
		await _client()
	else:
		_check(transport.submit_player_input(1.0, true) == ERR_UNAUTHORIZED and transport.publish_players([]) == ERR_UNAUTHORIZED, "Idle input/snapshot forbidden")
	for action: String in ["move_left", "move_right", "jump", "ui_up"]:
		Input.action_release(action)
	transport.close_session()
	await process_frame
	await process_frame
	current_scene = null
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("MP8B2 VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)


var max_unacked: int = 0
var max_replay: int = 0
var max_correction: float = 0.0
var interp_between_frames: int = 0

func _process(_delta: float) -> bool:
	if transport != null and transport.role == "client" and transport.phase == "play" and screen.get("coop_stage") != null and _stage().get("players").size() == 2:
		max_unacked = maxi(max_unacked, transport.input_history.size())
		var trace: Dictionary = _body(2).get("last_reconcile")
		max_replay = maxi(max_replay, int(trace.get("replay_count", 0)))
		max_correction = maxf(max_correction, float(trace.get("correction_error", 0)))
		if _body(1).get("remote_interp_from_tick") < _body(1).get("remote_interp_to_tick"):
			interp_between_frames += 1
	return false

func _correction_checks() -> void:
	# Controlled fixture fault: move only the local predicted body, then wait
	# for a real Host snapshot to restore it. No forged Client authority sent.
	var body: CharacterBody2D = _body(2)
	body.position.x += 12.0
	var before_tick: int = int(body.get("last_host_tick"))
	await _wait(func() -> bool: return int(body.get("last_reconcile").get("host_tick", 0)) > before_tick, "Small correction real Host snapshot")
	_check(body.get("last_reconcile")["correction_mode"] == "smooth" and absf(body.get("correction_offset").x) > 0.1 and absf(body.position.x - 1170) < 1, "Small error fixes physics immediately and keeps visual offset")
	body.position.x += 150.0
	before_tick = int(body.get("last_host_tick"))
	await _wait(func() -> bool: return int(body.get("last_reconcile").get("host_tick", 0)) > before_tick, "Large correction real Host snapshot")
	_check(body.get("last_reconcile")["correction_mode"] == "snap" and body.get("correction_offset").length() < 0.01 and absf(body.position.x - 1170) < 1, "Large correction snaps physics and visual")
	await _ticks(12)
	max_correction = 0.0 # Exclude intentional 12px/150px corruption from movement metric.
	_check(body.get("correction_offset").length() < 0.1, "Small correction converges briefly")

func _host() -> void:
	await super._host()
	_check(transport.host_jump_steps == 1, "Host consumes each P2 jump sequence once despite duplicate delivery")

func _respawn_checks(slot: int, generation: int) -> void:
	var spawn: Vector2 = _stage().get("spawn_positions")[slot]
	var state: Dictionary = transport.respawn_states[slot]["state"]
	_check(transport.respawn_generations[slot] == generation + 1 and int(_body(slot).get("respawn_generation")) == generation + 1, "Exactly one personal Respawn generation for slot " + str(slot))
	_check(Vector2(state["position"][0], state["position"][1]).is_equal_approx(spawn) and Vector2(state["velocity"][0], state["velocity"][1]).is_zero_approx() and not state["grounded"], "Host Respawn resets original Spawn/velocity/support for slot " + str(slot))
	_check(absf(_body(slot).position.x - spawn.x) < 1 and _body(slot).velocity.is_zero_approx() and _grounded(slot), "Respawn lands on actual Graph without replaying old direction for slot " + str(slot))

func _host_fall_checks() -> void:
	var generations: Dictionary = transport.respawn_generations.duplicate()
	_hold(KEY_A, true)
	await _wait(func() -> bool: return _body(1).position.x < 120 and _body(1).position.y > 460 and _body(1).velocity.y > 0 and not _grounded(1), "P1 actually falls past real Graph end before Death")
	await _wait(func() -> bool: return transport.respawn_generations[1] == generations[1] + 1, "Host P1 bounds Death returns to original Spawn")
	_hold(KEY_A, false)
	await _wait(func() -> bool: return _marked("physics-client-fell") and transport.respawn_generations[2] == generations[2] + 1 and _grounded(1) and _grounded(2), "Both personal Respawns land before disconnect")
	for slot: int in [1, 2]:
		_respawn_checks(slot, int(generations[slot]))

func _client() -> void:
	screen.set("play_behavior", "hold")
	transport.join_session("127.0.0.1", "PhysicsGuest")
	await _flat_edit()
	_mark("physics-client-ready")
	await _wait(func() -> bool: return transport.phase == "play_preparing", "Client held preparation")
	_check(_stage().get("players").is_empty(), "Client has no early Player during barrier")
	await _wait(func() -> bool: return _marked("physics-release"), "Host inspects barrier")
	screen.set("play_behavior", "normal")
	await _wait(func() -> bool: return transport.phase == "play" and transport.player_states.size() == 2 and _stage().get("players").size() == 2, "Client has two Host snapshots")
	_play_checks()
	await _wait(func() -> bool: return _marked("physics-grounded") and _grounded(1) and _grounded(2), "Both replicated landings")
	_snapshot_checks()
	await _correction_checks()
	_mark("physics-client-spawn")
	await _wait(func() -> bool: return _marked("physics-host-moved"), "Host first controls P1")
	var other: float = _body(1).position.x
	var start: float = _body(2).position.x
	_hold(KEY_D, true)
	await _ticks(1)
	_check(_body(2).position.x > start + 3.0, "P2 reacts within one physics step before delayed Host ACK")
	_check(not transport.input_history.is_empty(), "Predicted step stored before ACK")
	await _ticks(23)
	_hold(KEY_D, false)
	await _ticks(5)
	_check(_body(2).position.x > start + 70 and absf(_body(1).position.x - other) < 1, "Client D intent moves only P2 via Host")
	_hold(KEY_LEFT, true)
	await _ticks(24)
	_hold(KEY_LEFT, false)
	await _ticks(5)
	_check(_body(2).position.x < start + 20, "Client Left Arrow intent")
	_hold(KEY_SPACE, true)
	await _ticks(1)
	_hold(KEY_SPACE, false)
	_check(_body(2).velocity.y < -300, "Local jump prediction immediate on real floor")
	await _wait(func() -> bool: return _body(2).velocity.y < -200, "Client jump acknowledged by Host physics")
	var rise_velocity: float = _body(2).velocity.y
	await _ticks(8)
	_check(_body(2).velocity.y > rise_velocity and not _grounded(2), "Replicated airborne gravity")
	await _wait(func() -> bool: return _grounded(2), "P2 real re-landing snapshot")
	_snapshot_checks()
	transport.physics_trace("test_p2_move_jump", {"p1": str(_body(1).position), "p2": str(_body(2).position)})
	_check(transport.jump_packets == 1, "One local jump edge, no replay resend")
	print("MP8B2 METRICS " + JSON.stringify({"max_unacked": max_unacked, "max_replay": max_replay, "max_correction": max_correction, "stale_snapshots": transport.stale_snapshot_count, "interp_between_frames": interp_between_frames}))
	_check(max_replay > 0 and max_unacked > 0 and interp_between_frames > 0, "Unacked replay and intermediate remote render frames observed")
	_mark("physics-client-moved")
	await _wait(func() -> bool: return _marked("physics-bad-now"), "Host ready for rejection checks")
	var snapshot: Dictionary = {"kind": "players", "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "phase": "play", "tick": 999999, "states": transport.player_states.values()}
	_raw(snapshot) # Real Client-to-Host fake authority packet.
	var input: Dictionary = {"kind": "player_input", "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "phase": "play", "slot": 2, "sequence": 1, "axis": 1.0, "jump": true}
	_raw(input) # Old input sequence.
	input["sequence"] = 999999
	input["position"] = [0, 0]
	input["velocity"] = [500, 500]
	_raw(input)
	input.erase("position")
	input.erase("velocity")
	input["session"] = "previous-session"
	_raw(input)
	input["session"] = transport.session_id
	input["slot"] = 1
	_raw(input)
	var tick: int = transport.player_tick
	snapshot["tick"] = tick
	transport.call("_receive_mp", 1, _bytes(snapshot)) # Receive-side duplicate/stale Host tick fixture.
	_check(transport.player_tick == tick, "Same/old snapshot tick ignored")
	snapshot["session"] = "previous-session"
	snapshot["tick"] = 999999
	transport.call("_receive_mp", 1, _bytes(snapshot))
	_check(transport.player_tick == tick and transport.publish_players([]) == ERR_UNAUTHORIZED, "Stale snapshot session and Client authority rejected")
	_mark("physics-bad-sent")
	await _wait(func() -> bool: return _marked("physics-fall-now"), "Both Graph-end falls")
	var generation: int = transport.respawn_generations[2]
	_hold(KEY_RIGHT, true)
	await _wait(func() -> bool: return _body(2).position.x > 1520 and _body(2).position.y > 460 and _body(2).velocity.y > 0 and not _grounded(2), "P2 actually falls past real Graph end before Death")
	await _wait(func() -> bool: return transport.respawn_generations[2] == generation + 1 and int(_body(2).get("respawn_generation")) == generation + 1, "Client applies Host personal P2 Spawn Respawn")
	_hold(KEY_RIGHT, false)
	await _wait(func() -> bool: return _grounded(2) and transport.player_states.size() == 2 and transport.player_states[2]["grounded"], "Client and Host agree on real post-Respawn landing")
	_respawn_checks(2, generation)
	_snapshot_checks()
	_mark("physics-client-fell")
	await _wait(func() -> bool: return _marked("physics-disconnect"), "Host inspected actual fall")
	var previous_session: String = transport.session_id
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client departure")
	_check(transport.player_states.is_empty() and transport.player_tick == 0 and transport.input_history.is_empty() and transport.last_ack == 0 and transport.delayed.is_empty() and screen.get("coop_stage") == null, "Client clears prediction/history/ACK/scheduled packets on disconnect")
	await _wait(func() -> bool: return _marked("physics-new-host"), "Fresh Host")
	transport.join_session("127.0.0.1", "FreshGuest")
	await _flat_edit()
	await _wait(func() -> bool: return transport.phase == "play" and transport.player_states.size() == 2, "Fresh Client PLAY")
	_check(transport.session_id != previous_session, "New transport session differs")
	_play_checks()
	_snapshot_checks()
	_check(transport.last_ack < 20 and transport.input_history.size() < 20 and _body(1).get("last_host_tick") < 20, "Fresh session has no old ACK/history/interpolation ticks")
	_mark("physics-new-client")
	await _wait(func() -> bool: return transport.role == "idle", "Host close resets Client PLAY")
	_check(transport.player_states.is_empty() and transport.last_input_sequence == 0 and screen.get("coop_stage") == null, "Host close clears all authority/replica state")
