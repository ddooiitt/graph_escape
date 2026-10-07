extends "res://tests/online_objectives_validation.gd"

var seen_generations: Dictionary[int, int] = {1: 0, 2: 0}
var reset_observations: Array[Dictionary] = []

func _mark(value: String) -> void:
	var file: FileAccess = FileAccess.open("res://.godot/mp9b/" + value, FileAccess.WRITE)
	file.store_string("ready")

func _marked(value: String) -> bool:
	return FileAccess.file_exists("res://.godot/mp9b/" + value)

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set_script(load("res://tests/online_prediction_transport_fixture.gd"))
	transport.configure()
	transport.set("preset_mode", "coop") # Legacy Co-op checks skip the B1 mode window.
	transport.objectives_changed.connect(func() -> void:
		if transport.coop_clear and not observed_clear:
			clear_commits += 1
		observed_clear = transport.coop_clear
	)
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		await _name_checks()
		await _host_respawn()
	else:
		await _client_respawn()
	transport.close_session()
	await _ticks(2)
	current_scene = null
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("MP9B VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _process(_delta: float) -> bool:
	if transport == null or screen == null or screen.get("coop_stage") == null or _stage().get("players").size() != 2:
		return false
	for slot: int in [1, 2]:
		var generation: int = int(_body(slot).get("respawn_generation"))
		if generation < seen_generations[slot]:
			seen_generations[slot] = generation # Fresh Stage/session.
		elif generation > seen_generations[slot]:
			seen_generations[slot] = generation
			var spawn: Vector2 = _stage().get("spawn_positions")[slot]
			var history: Array = transport.input_history.duplicate(true)
			reset_observations.append({"slot": slot, "generation": generation, "position": _body(slot).position, "camera": (_stage().get("camera") as Camera2D).position, "history": history})
			_check(_body(slot).position.distance_to(spawn) < 2, "Respawn generation first applied at original Spawn")
			_check((_body(slot).get("correction_offset") as Vector2).length() < 1, "Respawn discards old visual smoothing")
			for sample: Dictionary in _body(slot).get("_remote_buffer"):
				_check(int(sample["tick"]) >= int(transport.respawn_states[slot]["tick"]), "Remote buffer contains no pre-death snapshot")
			if transport.role == "client" and slot == 2:
				_check(transport.get("_input_sequence") < 10 and transport.last_ack < 10, "New P2 sequence/ACK generation starts safely")
				for input: Dictionary in history:
					_check(input["axis"] == 0 and not input["jump"], "No pre-death directional input/jump replayed")
			if slot == transport.local_slot():
				_check((_stage().get("camera") as Camera2D).position.distance_to(spawn) < 2, "Respawn Camera immediately aligns to Spawn")
	return false

func _render(label: String) -> void:
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp9b/%s-%s.png" % [label, transport.role])

func _camera_checks() -> void:
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(1900, 960)]:
		var body_before: Array[Vector2] = [_body(1).position, _body(2).position]
		root.size = dimensions
		await _ticks(5)
		var camera: Camera2D = _stage().get("camera")
		var bounds: Rect2 = _stage().get("camera_bounds")
		var half: Vector2 = camera.get_viewport_rect().size / camera.zoom / 2.0
		var center: Vector2 = camera.get_screen_center_position()
		_check(camera.position.distance_to(_body(transport.local_slot()).position) < 1 and _stage().get("camera_target_slot") == transport.local_slot(), "Camera follows only local Player")
		_check(center.x - half.x >= bounds.position.x - 1 and center.x + half.x <= bounds.end.x + 1 and center.y - half.y >= bounds.position.y - 1 and center.y + half.y <= bounds.end.y + 1, "Camera viewport limited to Stage grid bounds at " + str(dimensions))
		_check(_body(1).position.distance_to(body_before[0]) < 1 and _body(2).position.distance_to(body_before[1]) < 1, "Resize/Camera never moves physical bodies")
		for graph: GraphPlatform in _stage().get("confirmed_graphs").values():
			_check(graph.position == Vector2(120, 560) and graph.scale == Vector2.ONE, "Camera never changes Graph transform")
		await _render("follow-%dx%d" % [dimensions.x, dimensions.y])
		print("CAMERA " + str(dimensions) + " slot=" + str(transport.local_slot()) + " target=" + str(camera.position) + " center=" + str(center) + " bounds=" + str(bounds))
	root.size = Vector2i(1280, 720)
	await _ticks(3)

func _personal_fall(slot: int) -> void:
	var generation: int = transport.respawn_generations[slot]
	var attempt: int = transport.attempt_id
	_hold(KEY_A if slot == 1 else KEY_D, true)
	await _wait(func() -> bool: return transport.respawn_generations[slot] > generation and int(_body(slot).get("respawn_generation")) > generation, "Actual Graph-end fall -> personal authoritative Respawn", 15000)
	# Old movement key is deliberately still held when the reset arrives.
	await _ticks(3)
	_hold(KEY_A if slot == 1 else KEY_D, false)
	_check(absf(_body(slot).position.x - (_stage().get("spawn_positions")[slot] as Vector2).x) < 1, "Held pre-death direction does not move freshly respawned body")
	# Co-op rules batch: one death resets the whole attempt and respawns both
	# players (Coin 0 restore is covered by online_coop_rules_validation; the
	# partner may legitimately re-collect a Coin by real contact right after).
	_check(transport.attempt_id > attempt and not transport.exited[1] and not transport.exited[2] and not transport.coop_clear, "Death joint reset: new attempt, Exit state clear")
	await _wait(func() -> bool: return _grounded(slot), "Respawn lands on existing actual Graph")
	_hud_checks()

func _cleanup_checks() -> void:
	super._cleanup_checks()
	_check(transport.respawn_generations == {1: 0, 2: 0} and transport.respawn_states.is_empty(), "Cleanup clears respawn generations/state")

func _first_death_probes() -> void:
	var before: int = transport.player_tick
	var state: Array = transport.player_states.values().duplicate(true)
	for entry: Dictionary in state:
		entry["generation"] = 0 # Previous life, even with a forged future tick.
	transport.call("_receive_mp", 1, _bytes({"kind": "players", "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "phase": "play", "tick": before + 9999, "states": state}))
	_check(transport.player_tick == before, "Old pre-death movement generation rejected even with higher tick")
	# Joint resets advance both slots together; probe against the current life.
	var current: int = transport.respawn_generations[2]
	var respawn: Dictionary = transport.respawn_states[2].duplicate(true)
	transport.call("_receive_mp", 1, _bytes(respawn))
	_check(transport.respawn_generations[2] == current, "Duplicate reliable Respawn ignored")
	respawn["generation"] = current + 1
	respawn["state"]["generation"] = current + 1
	for context: String in ["session", "load", "transition"]:
		var bad: Dictionary = respawn.duplicate(true)
		bad[context] = "old-session" if context == "session" else -1
		transport.call("_receive_mp", 1, _bytes(bad))
	_check(transport.respawn_generations[2] == current, "Respawn session/load/transition rejected")
	_check(transport.publish_respawn(2, respawn["state"]) == ERR_UNAUTHORIZED, "Client cannot finalize personal Death/Respawn")
	transport.call("_send_mp", respawn) # Real forged Client -> Host result packet.
	transport.call("_send_mp", {"kind": "player_input", "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "phase": "play", "slot": 2, "generation": 0, "sequence": transport.get("_input_sequence") + 1, "axis": 1.0, "jump": true})
	_mark("death-probes")

func _reload_play(label: String) -> void:
	if transport.role == "host":
		transport.request_lobby_return()
	await _wait(func() -> bool: return transport.phase == "lobby", "Lobby cleanup before " + label)
	_cleanup_checks()
	await _start_play()
	_check(transport.respawn_generations == {1: 0, 2: 0}, "New load never inherits old generation")
	_check(_stage().get("exits").size() == 1, "Exactly one shared Exit in fresh Scene")

func _host_respawn() -> void:
	await _start_play()
	_check(_stage().get("exits").size() == 1 and (_stage().get("exits")[0] as Area2D).position == Vector2(820, 310), "Single shared Exit exact position")
	await _move_to(600)
	await _wait(func() -> bool: return _marked("coin-client"), "P2 coin collection")
	await _move_to(900)
	_check(_body(1).position.x > 820, "P1 crosses central Graph boundary freely")
	_mark("cross-host")
	await _wait(func() -> bool: return _marked("cross-client"), "P2 crosses central boundary")
	await _move_to(820)
	_mark("meet-host")
	await _wait(func() -> bool: return _marked("meet-client"), "Both Players can meet in same shared World")
	_check(_body(1).position.distance_to(_body(2).position) < 30, "Players meet without mutual collision/walls")
	await _camera_checks()
	_mark("camera-host")
	await _wait(func() -> bool: return _marked("camera-client"), "Both resolution checks finished")
	# Co-op rules batch: one fall is a joint reset that respawns both players.
	await _personal_fall(1)
	_check(transport.respawn_generations == {1: 1, 2: 1} and absf(_body(2).position.x - (_stage().get("spawn_positions")[2] as Vector2).x) < 1, "P1 fall jointly resets P2 to its Spawn")
	_mark("p1-respawn")
	await _wait(func() -> bool: return _marked("p2-respawn") and transport.respawn_generations[2] == 2, "P2 fall joint reset complete")
	_check(transport.respawn_generations[1] == 2, "P2 fall jointly resets P1")
	await _wait(func() -> bool: return _marked("death-probes"), "Client stale/forgery probes")
	await _ticks(6)
	_check(transport.respawn_generations == {1: 2, 2: 2} and _body(2).velocity.is_zero_approx(), "Forged Death/old-life jump cannot overwrite Host")
	_mark("probes-checked")
	await _wait(func() -> bool: return _marked("fresh-prediction"), "Fresh P2 prediction/jump after reset")
	_mark("both-go")
	_hold(KEY_A, true)
	await _wait(func() -> bool: return transport.respawn_generations[1] == 3 and transport.respawn_generations[2] == 3, "Near-simultaneous real falls trigger a joint reset")
	_hold(KEY_A, false)
	await _wait(func() -> bool: return _marked("both-client") and _grounded(1) and _grounded(2), "Both next-life Spawns land")
	_check(transport.respawn_generations == {1: 3, 2: 3} and not transport.exited[1] and not transport.exited[2], "Near-simultaneous deaths reset exactly once")
	await _jump_exit(1)
	var frozen: Vector2 = (_stage().get("camera") as Camera2D).get_screen_center_position()
	var generation: int = transport.respawn_generations[1]
	_body(1).position = Vector2(820, 2000) # Hidden exited-body exclusion fixture.
	await _ticks(6)
	_check(transport.respawn_generations[1] == generation, "Exited body is excluded from Death even outside bounds")
	_mark("first-exit")
	await _wait(func() -> bool: return transport.coop_clear and _marked("first-clear-client"), "Second Player reaches same shared Exit")
	await _clear_checks(3)
	_check((_stage().get("camera") as Camera2D).get_screen_center_position().distance_to(frozen) < 1, "Exited Camera stays frozen; no spectator follow")
	_check(clear_commits == 1, "Normal shared Exit Clear once")
	await _reload_play("reverse")
	_mark("reverse-go")
	await _wait(func() -> bool: return transport.exited[2] and _marked("reverse-exit-client"), "P2 first at same shared Exit")
	await _jump_exit(1)
	await _clear_checks(3)
	await _wait(func() -> bool: return _marked("reverse-done-client"), "Reverse shared Exit synchronized")
	_check(clear_commits == 2, "Reverse Clear once")
	await _reload_play("simultaneous")
	await _wait(func() -> bool: return _marked("sim-client-ready"), "Both peers ready for simultaneous Area contact fixture")
	_stage().set_physics_process(false)
	for slot: int in [1, 2]:
		_body(slot).position = (_stage().get("exits")[0] as Area2D).position
	await _wait(func() -> bool: return transport.coop_clear, "Same-frame single Exit real Area contact")
	await _clear_checks(0)
	_check(clear_commits == 3, "Simultaneous shared Exit Clear once")
	_mark("sim-host-clear")
	await _wait(func() -> bool: return _marked("sim-client-clear"), "Simultaneous Clear synchronized")
	await _wait(func() -> bool: return transport.remote_id == 0 and transport.phase == "lobby", "Client disconnect cleanup")
	_cleanup_checks()
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Host session ended")
	transport.host_session("준호")
	_mark("fresh-host")
	await _start_play()
	_check(transport.respawn_generations == {1: 0, 2: 0} and _stage().get("camera_target_slot") == 1, "Fresh session respawn/Camera target initialized")
	await _wait(func() -> bool: return _marked("fresh-client"), "Fresh session Client initialized")
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Final Host close")
	_cleanup_checks()
	print("HOST personal/simultaneous falls, shared Exit normal/reverse/simultaneous, Camera/cleanup PASS")

func _client_respawn() -> void:
	await _wait(func() -> bool: return _marked("names-ready"), "Host name checks")
	transport.join_session("127.0.0.1", "준호")
	await _start_play()
	await _move_to(1040)
	_mark("coin-client")
	await _move_to(740)
	_check(_body(2).position.x < 820, "P2 crosses central boundary freely")
	_mark("cross-client")
	await _wait(func() -> bool: return _marked("cross-host"), "P1 crosses boundary")
	await _move_to(820)
	_mark("meet-client")
	await _wait(func() -> bool: return _marked("meet-host"), "Players meet")
	await _camera_checks()
	_mark("camera-client")
	await _wait(func() -> bool: return _marked("p1-respawn"), "Host P1 first fall complete")
	_check(_body(1).get("respawn_generation") == 1, "P1 remote Respawn generation applied")
	for sample: Dictionary in _body(1).get("_remote_buffer"):
		_check(int(sample["tick"]) >= int(transport.respawn_states[1]["tick"]), "P1 remote interpolation contains only new-life samples")
	await _personal_fall(2)
	_mark("p2-respawn")
	_first_death_probes()
	await _wait(func() -> bool: return _marked("probes-checked"), "Host validates old-life packet rejection")
	var before: float = _body(2).position.x
	_hold(KEY_D, true)
	await _ticks(1)
	_hold(KEY_D, false)
	_check(_body(2).position.x > before + 3, "New input starts immediate local prediction after Respawn")
	await _ticks(12)
	await _wait(func() -> bool: return _grounded(2), "P2 real floor ready for new jump")
	_hold(KEY_SPACE, true)
	await _ticks(1)
	_check(_body(2).velocity.y < -300, "New post-Respawn jump immediate")
	var velocity: float = _body(2).velocity.y
	await _ticks(4)
	_check(_body(2).velocity.y > velocity, "Held jump never duplicates/reset velocity in air")
	_hold(KEY_SPACE, false)
	await _wait(func() -> bool: return _grounded(2), "P2 lands after new jump")
	_mark("fresh-prediction")
	await _wait(func() -> bool: return _marked("both-go"), "Nearly simultaneous real falls")
	_hold(KEY_D, true)
	await _wait(func() -> bool: return transport.respawn_generations[2] == 3 and int(_body(2).get("respawn_generation")) == 3, "P2 joint reset after near-simultaneous falls")
	_hold(KEY_D, false)
	await _wait(func() -> bool: return transport.respawn_generations[1] == 3 and _grounded(2), "Both respawn generations received")
	_mark("both-client")
	await _wait(func() -> bool: return transport.exited[1] and _marked("first-exit"), "P1 first shared Exit")
	_check(not transport.coop_clear and _body(2).get("stage_active"), "P2 keeps gameplay after P1 exits")
	await _jump_exit(2)
	await _clear_checks(3)
	_mark("first-clear-client")
	await _reload_play("reverse")
	await _wait(func() -> bool: return _marked("reverse-go"), "Reverse order begins")
	await _jump_exit(2)
	var frozen: Vector2 = (_stage().get("camera") as Camera2D).get_screen_center_position()
	_mark("reverse-exit-client")
	await _wait(func() -> bool: return transport.coop_clear, "P1 later reaches same Exit")
	await _clear_checks(3)
	_check((_stage().get("camera") as Camera2D).get_screen_center_position().distance_to(frozen) < 1, "Exited P2 Camera frozen while P1 plays")
	_mark("reverse-done-client")
	await _reload_play("simultaneous")
	_mark("sim-client-ready")
	await _wait(func() -> bool: return transport.coop_clear and _marked("sim-host-clear"), "Simultaneous single Exit Clear")
	await _clear_checks(0)
	_check(clear_commits == 3, "Client sees exactly three Clears")
	_mark("sim-client-clear")
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client deferred disconnect")
	_cleanup_checks()
	await _wait(func() -> bool: return _marked("fresh-host"), "Fresh Host session available")
	transport.join_session("127.0.0.1", "준호")
	await _start_play()
	_check(transport.respawn_generations == {1: 0, 2: 0} and _stage().get("camera_target_slot") == 2, "New Client session no stale Camera/generation")
	_mark("fresh-client")
	await _wait(func() -> bool: return transport.role == "idle", "Host termination cleanup")
	_cleanup_checks()
	print("CLIENT prediction reset/new input, interpolation, follow Camera, shared Exit/cleanup PASS observations=" + str(reset_observations.size()))
