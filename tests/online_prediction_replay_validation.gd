extends "res://tests/wedged_jump_validation.gd"

func _run() -> void:
	for kind: String in ["floor", "gentle", "steep", "valley", "intersection", "sin", "air", "wall"]:
		await _replay_fixture(kind)
	_input_contract()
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
	_check(jumps == 2 and receiver.last_input_sequence == 4 and not receiver.take_client_input()["jump"], "Burst preserves two different jump sequences and consumes each once")
	receiver.set("_input_received_ms", Time.get_ticks_msec() - 251)
	_check(receiver.take_client_input() == {"axis": 0.0, "jump": false}, "250ms silence expires axis and jump")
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
	_check(sender.input_history[0].keys().size() == 4 and sender.input_history[0]["step"] == 1, "History stores only sequence/fixed step/axis/jump, no Node or Player state")
	sender.call("_reset_players")
	_check(sender.input_history.is_empty() and sender.get("_input_sequence") == 0 and sender.last_ack == 0, "Reset clears Client sequence/history/ACK")
	sender.free()
