extends SceneTree

const TRANSPORT: Script = preload("res://scripts/online_transport.gd")
var transport: Node
var failures: Array[String] = []
var messages: PackedStringArray = PackedStringArray()


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	transport = Node.new()
	transport.set_script(TRANSPORT)
	root.add_child(transport)
	transport.message.connect(func(text: String) -> void:
		messages.append(text)
		print(text)
	)
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--host" in args:
		await _host()
	elif "--client" in args:
		await _client()
	else:
		await _failures()
	transport.close_session()
	await process_frame
	transport.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("MP1 VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)


func _check(condition: bool, text: String) -> void:
	if not condition:
		failures.append(text)


func _wait(predicate: Callable, text: String, milliseconds: int = 15000) -> void:
	var deadline: int = Time.get_ticks_msec() + milliseconds
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(bool(predicate.call()), text)
	if not failures.is_empty():
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _probe() -> void:
	await _wait(func() -> bool: return transport.remote_id != 0, "Remote connected")
	_check(transport.send_ping() == OK, "Send Ping")
	await _wait(func() -> bool: return transport.pong_count >= 1 and transport.ping_count >= 1, "Both directions Ping/Pong")
	_check(root.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "Default Single Player API remains offline")


func _host() -> void:
	_check(transport.host_session() == OK, "Host creation UDP 7777")
	print("HOST READY")
	await _probe()
	await _wait(func() -> bool: return transport.remote_id == 0, "Client disconnect detected")
	_check(transport.role == "host", "Host stays listening after Client leave")
	await _probe()
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Host cleanup")
	# Both existing processes switch roles after releasing the port.
	await create_timer(0.7).timeout
	_check(transport.join_session("127.0.0.1") == OK, "Former Host can Join")
	await _probe()
	await _wait(func() -> bool: return transport.role == "idle", "New Host shutdown detected")
	_check(transport.api == null and transport.peer == null, "Client references released")


func _client() -> void:
	_check(transport.join_session(" 127.0.0.1 ") == OK, "IP Join")
	await _probe()
	# Allow the other process to observe its Pong before disconnecting.
	await create_timer(0.25).timeout
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client cleanup")
	_check(transport.remote_id == 0 and transport.pong_count == 0, "Probe state reset")
	await create_timer(0.25).timeout
	_check(transport.join_session("127.0.0.1") == OK, "Client rejoin")
	await _probe()
	await _wait(func() -> bool: return transport.role == "idle", "Host shutdown detected")
	_check(transport.host_session() == OK, "Former Client can Host")
	await _probe()
	await create_timer(0.25).timeout
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Final Host cleanup")


func _failures() -> void:
	_check(transport.join_session("") == ERR_INVALID_PARAMETER, "Reject empty IP")
	_check(transport.join_session("127.0.0.999") == ERR_INVALID_PARAMETER, "Reject invalid IP")
	_check(transport.send_ping() == ERR_UNCONFIGURED, "No Ping offline")
	_check(transport.join_session("127.0.0.1") == OK, "Join absent Host started")
	_check(transport.host_session() == ERR_ALREADY_IN_USE, "Prevent duplicate session")
	await _wait(func() -> bool: return transport.role == "idle", "Absent Host fails and cleans up", 8000)
	_check(transport.host_session() == OK, "Host after failed Join")
	var other: Node = Node.new()
	other.set_script(TRANSPORT)
	root.add_child(other)
	_check(other.host_session() != OK, "Port conflict reported")
	_check(other.role == "idle", "Port conflict leaves idle")
	other.queue_free()
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Host cleanup after failure checks")
	_check(transport.host_session() == OK, "UDP port immediately reusable")
	transport.close_session()
	await process_frame
	_check(transport.join_session("127.0.0.1") == OK, "Join can be cancelled")
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Connecting cancel cleanup")
