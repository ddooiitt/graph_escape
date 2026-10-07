extends "res://tests/online_play_phase_validation.gd"

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	screen.set_script(load("res://tests/online_play_phase_fixture.gd"))
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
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
	print("MP8B1 VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _body(slot: int) -> CharacterBody2D:
	return _stage().get("players")[slot] as CharacterBody2D

func _hold(code: Key, pressed: bool) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = pressed
	Input.parse_input_event(key) # Actual InputMap/Gameplay key path, not simulated transforms.

func _ticks(count: int) -> void:
	for index: int in range(count):
		await physics_frame
		await process_frame

func _grounded(slot: int) -> bool:
	return _body(slot).is_on_floor() if transport.role == "host" else (_body(slot).is_on_floor() if slot == 2 else bool(_body(slot).get("snapshot_grounded")))

func _flat_edit() -> void:
	await _enter_clean()
	_check(_stage().get("players").is_empty() and transport.player_tick == 0 and transport.last_input_sequence == 0, "EDIT/reset has no Player/physics/input state")
	_hold(KEY_D, true)
	await _ticks(3)
	_hold(KEY_D, false)
	_check(_stage().get("players").is_empty() and transport.submit_player_input(1.0, true) == ERR_UNAUTHORIZED, "EDIT keys cannot move/spawn Player")
	_type_formula("2")
	_confirm_ui(true)
	await _wait(func() -> bool: return _state(transport.local_slot()).get("valid", false), "Flat Graph confirmed")
	_ready_ui()
	await _wait(func() -> bool: return transport.play_available, "Both flat Graphs READY")
	await _visuals()
	var button: Button = _play_button()
	_check(button.get_parent() == (_stage().get("ready_button") as Button).get_parent(), "PLAY beside Confirm/READY, away from network header")
	_check(button.visible == (transport.role == "host") and (_stage().get("host_start_label") as Label).visible == (transport.role == "client"), "Client has noninteractive Host-start label")

func _play_checks() -> void:
	_check(_stage().get("players").size() == 2, "Both peers display two slot bodies")
	for slot: int in [1, 2]:
		var body: CharacterBody2D = _body(slot)
		_check(body.get("slot") == slot and body.get("authoritative") == (transport.role == "host"), "Only Host simulates both slot bodies")
		_check(body.get("start_global_position") == Vector2(470 if slot == 1 else 1170, 355), "Spawn 105px above opposite owner's flat y2 terrain")
		_check(body.collision_mask == (1 if transport.role == "host" or slot == 2 else 0), "Real Graph mask on Host bodies and local P2 prediction; remote P1 nonphysical")
		_check((_stage().get("confirmed_graphs")[slot] as GraphPlatform).collision_active, "Both Graph collision ON")
	_check(not (_stage().get("confirm_button") as Button).is_visible_in_tree() and not (_stage().get("ready_button") as Button).is_visible_in_tree() and not _play_button().is_visible_in_tree(), "PLAY hides all three editor actions")
	_check(_stage().get("camera_target_slot") == transport.local_slot() and (_stage().get("camera") as Camera2D).position_smoothing_enabled, "PLAY Camera follows local slot independently of authority")

func _edit_collision_off() -> void:
	var probe: CharacterBody2D = (load("res://scenes/coop_player.tscn") as PackedScene).instantiate() as CharacterBody2D
	probe.set("slot", 1)
	probe.set("authoritative", true)
	probe.position = Vector2(470, 355)
	_stage().get("world").add_child(probe)
	await process_frame
	for index: int in range(40):
		await physics_frame
		probe.call("simulate", 1.0 / 60.0, 0.0, false)
		await process_frame
	_check(not probe.is_on_floor() and probe.position.y > 460, "Fixture body falls through actual Collision-OFF EDIT Graph")
	probe.get_parent().remove_child(probe)
	probe.queue_free()
	await process_frame

func _snapshot_checks() -> void:
	var state: Dictionary = transport.player_states[1]
	_check(_body(1).position == Vector2(state["position"][0], state["position"][1]), "Remote P1 body displays latest Host state; visual separately interpolates")
	_check(_body(2).get("predicted") and transport.last_ack <= transport.get("_input_sequence") and transport.input_history.size() <= transport.MAX_INPUT_HISTORY, "Local P2 prediction retains bounded unacked history")

func _bytes(data: Dictionary) -> PackedByteArray:
	var packet: PackedByteArray = PackedByteArray()
	packet.resize(4)
	packet.encode_u32(0, transport.MP5_MAGIC)
	packet.append_array(JSON.stringify(data).to_utf8_buffer())
	return packet

func _raw(data: Dictionary) -> void:
	transport.api.send_bytes(_bytes(data), 1, MultiplayerPeer.TRANSFER_MODE_RELIABLE)

func _host() -> void:
	transport.host_session("PhysicsHost")
	await _flat_edit()
	await _edit_collision_off()
	await _wait(func() -> bool: return _marked("physics-client-ready"), "Client ready for held barrier")
	_click_play()
	await _wait(func() -> bool: return transport.phase == "play_preparing" and transport.get("_barrier").get(1, false), "Host prepared")
	await _ticks(8)
	_check(_stage().get("players").is_empty(), "One ACK cannot spawn/move Player")
	_mark("physics-release")
	await _wait(func() -> bool: return transport.phase == "play" and _stage().get("players").size() == 2, "Barrier spawns Host two players")
	await _ticks(2)
	_play_checks()
	await _wait(func() -> bool: return _grounded(1) and _grounded(2), "Host actual CharacterBody2D landing on both cross Graphs")
	for slot: int in [1, 2]:
		var supported: bool = false
		for index: int in range(_body(slot).get_slide_collision_count()):
			supported = supported or _body(slot).get_slide_collision(index).get_collider() == (_stage().get("confirmed_graphs")[3 - slot] as GraphPlatform).collision_body
		_check(supported, "Slot lands on opposite owner's real StaticBody2D segments")
	_mark("physics-grounded")
	await _wait(func() -> bool: return _marked("physics-client-spawn"), "Client applies authoritative bodies")
	var other: float = _body(2).position.x
	var start: float = _body(1).position.x
	_hold(KEY_A, true)
	await _ticks(24)
	_hold(KEY_A, false)
	await _ticks(3)
	_check(_body(1).position.x < start - 70 and absf(_body(2).position.x - other) < 1, "Host A moves only P1")
	_hold(KEY_RIGHT, true)
	await _ticks(24)
	_hold(KEY_RIGHT, false)
	await _ticks(3)
	_check(_body(1).position.x > start - 15, "Host Right Arrow movement")
	_hold(KEY_SPACE, true)
	await _ticks(1)
	_hold(KEY_SPACE, false)
	_check(_body(1).velocity.y < -300, "Host Space uses existing jump speed")
	var rise_velocity: float = _body(1).velocity.y
	await _ticks(8)
	_check(_body(1).velocity.y > rise_velocity and not _grounded(1), "Airborne gravity changes jump velocity")
	await _wait(func() -> bool: return _grounded(1), "Host lands again")
	transport.physics_trace("test_p1_move_jump", {"p1": str(_body(1).position), "p2": str(_body(2).position)})
	_mark("physics-host-moved")
	await _wait(func() -> bool: return _marked("physics-client-moved"), "Client movement/jump complete")
	_check(absf(_body(1).position.x - start) < 20 and transport.last_input_sequence > 0, "Client inputs never move P1; Host accepts P2 intents")
	await _wait(func() -> bool: return _grounded(2) and _body(2).velocity.is_zero_approx(), "Host P2 settled before forged-state comparison")
	var before_bad: Vector2 = _body(2).position
	var before_sequence: int = transport.last_input_sequence
	_mark("physics-bad-now")
	await _wait(func() -> bool: return _marked("physics-bad-sent"), "Bad authority/input packets sent")
	await _ticks(10)
	_check(_body(2).position.distance_to(before_bad) < 1 and transport.last_input_sequence >= before_sequence and transport.last_input_sequence < 999999, "Forged state/position/stale input cannot overwrite Host physics")
	_mark("physics-fall-now")
	await _host_fall_checks()
	_mark("physics-disconnect")
	await _wait(func() -> bool: return transport.remote_id == 0 and transport.phase == "lobby", "PLAY Client departure safe Lobby")
	_check(transport.player_states.is_empty() and transport.player_tick == 0 and transport.last_input_sequence == 0 and screen.get("coop_stage") == null, "Authority/snapshot/intents cleared")
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Host closes")
	transport.host_session("FreshHost")
	_mark("physics-new-host")
	await _flat_edit()
	_click_play()
	await _wait(func() -> bool: return transport.phase == "play" and _stage().get("players").size() == 2, "New session PLAY spawn")
	await _ticks(2)
	_play_checks()
	_check(_body(1).position.y < 410 and _body(2).position.y < 410 and transport.last_input_sequence < 30, "Fresh spawn never inherits falling transforms/queue")
	await _wait(func() -> bool: return _marked("physics-new-client"), "Client new session spawn")
	transport.close_session()

func _host_fall_checks() -> void:
	_hold(KEY_A, true)
	await _ticks(110)
	_hold(KEY_A, false)
	_check(_body(1).position.x < 120 and _body(1).position.y > 460 and _body(1).velocity.y > 0 and not _grounded(1), "P1 falls past real Graph end; no wall/Death/Respawn")
	await _wait(func() -> bool: return _marked("physics-client-fell"), "P2 Graph-end fall")
	_check(_body(2).position.x > 1520 and _body(2).position.y > 460 and not _grounded(2), "Host authoritative P2 fall confirmed")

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
	_mark("physics-client-spawn")
	await _wait(func() -> bool: return _marked("physics-host-moved"), "Host first controls P1")
	var other: float = _body(1).position.x
	var start: float = _body(2).position.x
	_hold(KEY_D, true)
	await _ticks(24)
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
	await _wait(func() -> bool: return _body(2).velocity.y < -200, "Client jump acknowledged by Host physics")
	var rise_velocity: float = _body(2).velocity.y
	await _ticks(8)
	_check(_body(2).velocity.y > rise_velocity and not _grounded(2), "Replicated airborne gravity")
	await _wait(func() -> bool: return _grounded(2), "P2 real re-landing snapshot")
	_snapshot_checks()
	transport.physics_trace("test_p2_move_jump", {"p1": str(_body(1).position), "p2": str(_body(2).position)})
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
	_hold(KEY_RIGHT, true)
	await _ticks(110)
	_hold(KEY_RIGHT, false)
	await _ticks(5)
	_check(_body(2).position.x > 1520 and _body(2).position.y > 460 and _body(2).velocity.y > 0 and not _grounded(2), "P2 falls at actual Graph end; replica shows Host fall")
	_snapshot_checks()
	_mark("physics-client-fell")
	await _wait(func() -> bool: return _marked("physics-disconnect"), "Host inspected actual fall")
	var previous_session: String = transport.session_id
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client departure")
	_check(transport.player_states.is_empty() and transport.player_tick == 0 and screen.get("coop_stage") == null, "Client clears replicas/tick/input queue")
	await _wait(func() -> bool: return _marked("physics-new-host"), "Fresh Host")
	transport.join_session("127.0.0.1", "FreshGuest")
	await _flat_edit()
	await _wait(func() -> bool: return transport.phase == "play" and transport.player_states.size() == 2, "Fresh Client PLAY")
	_check(transport.session_id != previous_session, "New transport session differs")
	_play_checks()
	_snapshot_checks()
	_mark("physics-new-client")
	await _wait(func() -> bool: return transport.role == "idle", "Host close resets Client PLAY")
	_check(transport.player_states.is_empty() and transport.last_input_sequence == 0 and screen.get("coop_stage") == null, "Host close clears all authority/replica state")
