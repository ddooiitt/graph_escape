extends "res://tests/wedged_jump_validation.gd"

func _run() -> void:
	for kind: String in ["floor", "gentle", "steep", "valley", "intersection", "sin", "air", "wall"]:
		await _replay_fixture(kind)
	_input_contract()
	_restart_contract()
	await _jitter_edge_stop()
	await _jump_feel_replay()
	for failure: String in failures:
		push_error(failure)
	print("MP8B2 REPLAY PHYSICS " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _replay_fixture(kind: String) -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	match kind:
		"floor": _segment(holder, Vector2(-500, 0), Vector2(500, 0), 0)
		"gentle": _segment(holder, Vector2(-500, -250), Vector2(500, 250), 0)
		"steep": _segment(holder, Vector2(-800, -1200), Vector2(800, 1200), 0)
		"valley":
			_segment(holder, Vector2(-200, -300), Vector2.ZERO, 0)
			_segment(holder, Vector2.ZERO, Vector2(200, -300), 0)
		"intersection":
			_segment(holder, Vector2(-200, -300), Vector2(200, 300), 0)
			_segment(holder, Vector2(-200, 300), Vector2(200, -300), 0)
		"wall": _segment(holder, Vector2(25, -1000), Vector2(25, 1000), 0)
		"sin":
			var graph: GraphPlatform = load("res://scenes/graph_platform.tscn").instantiate() as GraphPlatform
			graph.formula = "sin(2x)"
			graph.x_min = -2
			graph.x_max = 1
			holder.add_child(graph)
			graph.confirm_graph()
			graph.activate_collision()
	var host: CharacterBody2D = load("res://scenes/coop_player.tscn").instantiate() as CharacterBody2D
	var predicted_body: CharacterBody2D = load("res://scenes/coop_player.tscn").instantiate() as CharacterBody2D
	host.set("authoritative", true)
	host.set("slot", 2)
	predicted_body.set("predicted", true)
	predicted_body.set("slot", 2)
	var spawn: Vector2 = Vector2(-PI / 4 * 50 if kind == "sin" else (10.0 if kind == "wall" else 0.0), -160)
	host.position = spawn
	predicted_body.position = spawn
	holder.add_child(host)
	holder.add_child(predicted_body)
	var input_transport: Node = load("res://scripts/online_transport.gd").new()
	input_transport.role = "client"
	input_transport.remote_id = 1
	input_transport.phase = "play"
	holder.add_child(input_transport)
	for tick: int in range(50):
		await physics_frame
		host.call("simulate", 1.0 / 60.0, 0.0, false)
		predicted_body.call("simulate", 1.0 / 60.0, 0.0, false)
	var checkpoint: Dictionary = host.call("physical_state", 0)
	for sequence: int in range(1, 7):
		await physics_frame
		var jump: bool = sequence == 2
		var axis: float = 0.0 if kind in ["valley", "intersection", "sin", "air", "wall"] else 1.0
		input_transport.submit_player_input(axis, jump)
		host.call("simulate", 1.0 / 60.0, axis, jump)
		predicted_body.call("simulate", 1.0 / 60.0, axis, jump)
	await physics_frame
	predicted_body.position.x += 8.0 # Local drift fixture, Host untouched.
	predicted_body.call("queue_snapshot", checkpoint, 1)
	predicted_body.call("reconcile", input_transport)
	var error: float = predicted_body.position.distance_to(host.position)
	print("MP8B2 REPLAY %s error=%.5f host=%s predicted=%s history=%d" % [kind, error, host.position, predicted_body.position, input_transport.input_history.size()])
	_check(error < 1.0 and predicted_body.velocity.distance_to(host.velocity) < 1.0, "Host state + six real physics replay steps match: " + kind)
	_check(predicted_body.get("last_reconcile")["replay_count"] == 6, "All unacked steps replayed exactly once: " + kind)
	if kind in ["floor", "gentle", "valley", "intersection", "sin"]:
		_check(host.velocity.y < -200, "Host/local replay preserve actual supported jump: " + kind)
	if kind in ["air", "wall"]:
		_check(host.velocity.y > 0, "Replay cannot double/wall jump: " + kind)
	predicted_body.call("reset_prediction")
	_check(predicted_body.get("last_host_tick") == 0 and predicted_body.get("_remote_buffer").is_empty() and predicted_body.get("correction_offset") == Vector2.ZERO, "Body reset clears prediction/render state")
	holder.free()
	await process_frame

func _input_contract() -> void:
	var receiver: Node = load("res://scripts/online_transport.gd").new()
	root.add_child(receiver)
	receiver.role = "host"
	receiver.remote_id = 42
	receiver.phase = "play"
	receiver.session_id = "contract"
	for sequence: int in range(1, 5):
		var packet: Dictionary = {"kind": "player_input", "session": "contract", "load": 0, "transition": 0, "phase": "play", "slot": 2, "generation": 0, "sequence": sequence, "axis": 1.0, "jump": sequence == 2 or sequence == 4}
		receiver.call("_receive_players", 42, packet)
		receiver.call("_receive_players", 42, packet) # Duplicate/retransmission.
	_check(receiver.last_input_sequence == 0 and receiver.get("_host_inputs").size() == 4, "Received sequence never ACKed before simulation; duplicates rejected")
	var jumps: int = 0
	for step: int in range(4):
		if receiver.take_client_input()["jump"]:
			jumps += 1
	_check(jumps == 2 and receiver.last_input_sequence == 4 and int(receiver.take_client_input()["step"]) == 0, "Burst preserves two different jump sequences and consumes each once; an empty queue has no step")
	receiver.set("_input_defend", 1)
	receiver.set("_input_turn", 1)
	receiver.set("_input_grab", true)
	var idle: Dictionary = receiver.take_client_input()
	_check(int(idle["step"]) == 0 and float(idle["axis"]) == 0.0 and bool(idle["grab"]) and receiver.client_defend() == 1 and receiver.client_turn() == 1, "Short gap: no movement step or stale push, held shield/turn/grab stay")
	receiver.set("_input_received_ms", Time.get_ticks_msec() - 251)
	var silent: Dictionary = receiver.take_client_input()
	_check(int(silent["step"]) == 0 and not bool(silent.get("grab", false)) and receiver.client_defend() == 0 and receiver.client_turn() == 0, "250ms silence releases held actions without an unnumbered physics step")
	var waiting: Array = receiver.get("_host_inputs")
	waiting.append({"sequence": 5, "axis": 0.0, "jump": true, "held": true, "defend": 0, "turn": 0})
	_check(int(receiver.take_client_input()["step"]) == 0 and waiting.size() == 1 and receiver.last_input_sequence == 4, "Silence preserves queued reliable edges without ACK or simulation")
	receiver.set("_input_received_ms", Time.get_ticks_msec())
	_check(bool(receiver.take_client_input()["jump"]) and waiting.is_empty() and receiver.last_input_sequence == 5, "Recovery consumes the preserved edge once")
	var bad: Dictionary = {"kind": "player_input", "session": "contract", "load": 0, "transition": 0, "phase": "play", "slot": 2, "generation": 0, "sequence": 5, "axis": 1.0, "jump": true, "grounded": true}
	receiver.call("_receive_players", 42, bad)
	_check(receiver.get("_received_input_sequence") == 4, "Client grounded forgery rejected")
	receiver.call("_reset_players")
	_check(receiver.last_input_sequence == 0 and receiver.get("_received_input_sequence") == 0 and receiver.get("_host_inputs").is_empty(), "Session reset clears Host received/applied/queued inputs")
	receiver.free()
	var sender: Node = load("res://scripts/online_transport.gd").new()
	root.add_child(sender)
	sender.role = "client"
	sender.phase = "play"
	sender.remote_id = 1
	for sequence: int in range(4):
		sender.submit_player_input(0.0, sequence == 2)
	sender.acknowledge_inputs(2)
	_check(sender.input_history.size() == 2 and sender.input_history[0]["sequence"] == 3 and sender.last_ack == 2, "Host snapshot ACK removes exactly acknowledged history")
	_check(sender.input_history[0].keys().size() == 8 and sender.input_history[0]["step"] == 1 and sender.input_history[0].has("held") and sender.input_history[0].has("door") and sender.input_history[0].has("grab") and sender.input_history[0].has("swap"), "History stores only sequence/fixed step/axis/jump/held/door/grab/swap (W3-3), no Node or Player state")
	sender.call("_reset_players")
	_check(sender.input_history.is_empty() and sender.get("_input_sequence") == 0 and sender.last_ack == 0, "Reset clears Client sequence/history/ACK")
	sender.free()


func _restart_contract() -> void:
	var host: Node = load("res://scripts/online_transport.gd").new()
	root.add_child(host)
	host.role = "host"
	host.remote_id = 42
	host.phase = "play"
	host.game_mode = "adventure"
	host.session_id = "restart-contract"
	host.adventure_restart_requested.connect(func() -> void: host.begin_adventure_death("restart"))
	var packet: Dictionary = {"session": host.session_id, "load": host.load_id, "transition": host.transition_id, "deaths": 0}
	host.call("_receive_adventure_restart", 42, packet)
	_check(host.adventure_deaths == 1, "Restart: current Client request accepted by the Host")
	host.call("_receive_adventure_restart", 42, packet)
	_check(host.adventure_deaths == 1, "Restart: a delayed duplicate cannot reset the new attempt")
	packet["deaths"] = 1
	host.begin_adventure_death("test")
	host.call("_receive_adventure_restart", 42, packet)
	_check(host.adventure_deaths == 2, "Restart: request sent before another joint death is stale")
	packet["deaths"] = 2
	for field: String in ["session", "load", "transition", "deaths"]:
		var stale: Dictionary = packet.duplicate()
		stale[field] = "old" if field == "session" else -1
		host.call("_receive_adventure_restart", 42, stale)
	host.call("_receive_adventure_restart", 99, packet)
	host.phase = "stage_loading"
	host.call("_receive_adventure_restart", 42, packet)
	host.phase = "play"
	host.adventure_clear = true
	host.call("_receive_adventure_restart", 42, packet)
	_check(host.adventure_deaths == 2, "Restart: wrong identity/tokens, loading and clear rejected")
	host.free()


## A short real collision ledge; reliable inputs arrive in bursts, with the
## stop held back for twelve Host ticks. No unnumbered motion may cross its end.
func _jitter_edge_stop() -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	_segment(holder, Vector2(-500, 0), Vector2(100, 0), 0.0)
	var host: CharacterBody2D = load("res://scenes/coop_player.tscn").instantiate() as CharacterBody2D
	var predicted: CharacterBody2D = load("res://scenes/coop_player.tscn").instantiate() as CharacterBody2D
	host.set("authoritative", true)
	predicted.set("predicted", true)
	for body: CharacterBody2D in [host, predicted]:
		body.set("slot", 2)
		body.position = Vector2(0, -160)
		holder.add_child(body)
	var receiver: Node = load("res://scripts/online_transport.gd").new()
	holder.add_child(receiver)
	receiver.role = "host"
	receiver.remote_id = 42
	receiver.phase = "play"
	receiver.session_id = "jitter-edge"
	for tick: int in range(50):
		await physics_frame
		for body: CharacterBody2D in [host, predicted]:
			body.call("simulate", 1.0 / 60.0, 0.0, false)
	var sent: int = 0
	var received: int = 0
	var steps: int = 0
	var empty_ticks: int = 0
	for tick: int in range(1, 101):
		await physics_frame
		if tick <= 60:
			sent += 1
			predicted.call("simulate", 1.0 / 60.0, 1.0 if sent <= 18 else 0.0, false)
		var deliver: int = sent
		if tick >= 3 and tick < 8:
			deliver = 2
		elif tick >= 19 and tick < 31:
			deliver = 18
		for sequence: int in range(received + 1, deliver + 1):
			receiver.call("_receive_players", 42, {"kind": "player_input", "session": receiver.session_id, "load": 0, "transition": 0, "phase": "play", "slot": 2, "generation": 0, "sequence": sequence, "axis": 1.0 if sequence <= 18 else 0.0, "jump": false})
			received = sequence
		for intent: Dictionary in receiver.take_client_inputs():
			if int(intent["step"]) == 1:
				steps += 1
				host.call("simulate", 1.0 / 60.0, float(intent["axis"]), bool(intent["jump"]))
			else:
				empty_ticks += 1
	_check(empty_ticks >= 12 and steps == sent and receiver.last_input_sequence == sent, "Jitter edge: exactly one physics step per numbered input, none during gaps")
	_check(host.position.x < 100.0 and host.is_on_floor() and host.position.distance_to(predicted.position) < 0.1, "Jitter edge: Host-confirmed stop remains inside the ledge and matches Client prediction")
	print("F3 JITTER EDGE host=%s client=%s steps=%d empty_ticks=%d" % [host.position, predicted.position, steps, empty_ticks])
	holder.free()
	await process_frame

## Adventure jump feel (2026-10-11): held jump repeats on landing, and a jump
## buffered before landing survives reconciliation because the timers are part
## of the Host snapshot (a drifted local timer is overwritten, then replayed).
func _jump_feel_replay() -> void:
	var holder: Node2D = Node2D.new()
	root.add_child(holder)
	_segment(holder, Vector2(-500, 0), Vector2(500, 0), 0)
	var host: CharacterBody2D = load("res://scenes/coop_player.tscn").instantiate() as CharacterBody2D
	var predicted_body: CharacterBody2D = load("res://scenes/coop_player.tscn").instantiate() as CharacterBody2D
	host.set("authoritative", true)
	host.set("slot", 2)
	predicted_body.set("predicted", true)
	predicted_body.set("slot", 2)
	host.position = Vector2(0, -160)
	predicted_body.position = host.position
	holder.add_child(host)
	holder.add_child(predicted_body)
	var input_transport: Node = load("res://scripts/online_transport.gd").new()
	input_transport.role = "client"
	input_transport.remote_id = 1
	input_transport.phase = "play"
	holder.add_child(input_transport)
	for tick: int in range(50):
		await physics_frame
		host.call("simulate", 1.0 / 60.0, 0.0, false)
	# Held: take-offs while the key stays down.
	var takeoffs: int = 0
	var was_floor: bool = host.is_on_floor()
	for tick: int in range(150):
		await physics_frame
		host.call("simulate", 1.0 / 60.0, 0.0, tick == 0, true)
		if was_floor and not host.is_on_floor() and host.velocity.y < 0.0:
			takeoffs += 1
		was_floor = host.is_on_floor()
	_check(takeoffs >= 2, "Adventure held jump repeats on landing (%d take-offs)" % takeoffs)
	for tick: int in range(90): # Settle on the floor, key up.
		await physics_frame
		host.call("simulate", 1.0 / 60.0, 0.0, false)
	predicted_body.position = host.position
	predicted_body.velocity = host.velocity
	# One jump, then a press a few ticks before landing (buffered).
	var air: int = 0
	host.call("simulate", 1.0 / 60.0, 0.0, true)
	while air < 200:
		await physics_frame
		host.call("simulate", 1.0 / 60.0, 0.0, false)
		air += 1
		if host.is_on_floor() and air > 3:
			break
	for tick: int in range(30):
		await physics_frame
		host.call("simulate", 1.0 / 60.0, 0.0, false)
	host.call("simulate", 1.0 / 60.0, 0.0, true)
	for tick: int in range(air - 4):
		await physics_frame
		host.call("simulate", 1.0 / 60.0, 0.0, false)
	await physics_frame
	input_transport.submit_player_input(0.0, true)
	host.call("simulate", 1.0 / 60.0, 0.0, true) # The buffered press (two ticks before landing).
	var checkpoint: Dictionary = host.call("physical_state", 0)
	_check(float(checkpoint.get("buffer", 0.0)) > 0.0 and not host.is_on_floor(), "Snapshot carries the pending jump buffer")
	var rebounded: bool = false
	for sequence: int in range(6):
		await physics_frame
		input_transport.submit_player_input(0.0, false)
		host.call("simulate", 1.0 / 60.0, 0.0, false)
		if host.velocity.y < -200.0:
			rebounded = true
	_check(rebounded, "Host performs the buffered jump on landing")
	predicted_body.set("sp_jump_buffer_left", 0.0) # Local timer drift.
	predicted_body.call("queue_snapshot", checkpoint, 1)
	# The checkpoint already includes the buffered press: replay only the six steps after it.
	input_transport.acknowledge_inputs(1)
	predicted_body.call("reconcile", input_transport)
	var error: float = predicted_body.position.distance_to(host.position)
	_check(error < 1.0 and predicted_body.velocity.distance_to(host.velocity) < 1.0, "Replay restores the Host jump timers and matches the buffered jump (error %.3f)" % error)
	# U11: a frozen editor standing on our head is a ceiling; a pending buffer
	# must not fire under it (Codex review B8c: 0.08 s buffer jumped at -450).
	for tick: int in range(90):
		await physics_frame
		host.call("simulate", 1.0 / 60.0, 0.0, false)
	var editor_body: CharacterBody2D = load("res://scenes/coop_player.tscn").instantiate() as CharacterBody2D
	editor_body.set("slot", 1)
	editor_body.position = host.position + Vector2(0, -30)
	holder.add_child(editor_body)
	host.set("stack_partner", editor_body)
	host.set("partner_frozen", true)
	host.set("sp_jump_buffer_left", 0.08)
	await physics_frame
	for tick: int in range(3):
		host.call("simulate", 1.0 / 60.0, 0.0, false, true)
	_check(host.velocity.y >= 0.0 and is_zero_approx(float(host.get("sp_jump_buffer_left"))), "No buffered or held jump under the frozen editor (U11)")
	holder.free()
	await process_frame
