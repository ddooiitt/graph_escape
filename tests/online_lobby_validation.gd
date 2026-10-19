extends SceneTree

var failures: Array[String] = []
var screen: Control
var transport: Node
var third_ever_connected: bool = false

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.message.connect(func(text: String) -> void: print(text))
	await process_frame
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if "--third" in args:
		await _third()
	elif "--host" in args:
		await _host()
	elif "--client" in args:
		await _client()
	else:
		await _screen()
	transport.close_session()
	await process_frame
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("MP2 VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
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

func _local_id() -> int:
	return transport.api.get_unique_id() if transport.api != null else 0

func _both(host_ready: bool, client_ready: bool) -> bool:
	if transport.lobby.size() != 2:
		return false
	var id: int = transport.remote_id if transport.role == "host" else _local_id()
	return transport.lobby.get(1) == host_ready and transport.lobby.get(id) == client_ready

func _request(value: bool) -> void:
	var before: bool = transport.lobby[_local_id()]
	_check(transport.set_ready(value) == OK, "Client sends Ready request")
	_check(transport.lobby[_local_id()] == before, "Client does not confirm its own request")

func _probe() -> void:
	_check(transport.send_ping() == OK, "MP1 Ping preserved")
	await _wait(func() -> bool: return transport.pong_count > 0 and transport.ping_count > 0, "MP1 bidirectional Ping/Pong")
	_check(root.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "Single Player API remains offline")

func _host() -> void:
	(screen.get("host_button") as Button).pressed.emit()
	_check(transport.role == "host" and transport.lobby == {1: false}, "Host initial Not Ready")
	(screen.get("ready_button") as Button).pressed.emit()
	_check(transport.lobby[1], "Host Ready committed")
	await _wait(func() -> bool: return transport.lobby.size() == 2, "Client enters two-player Lobby")
	await _probe()
	await _wait(func() -> bool: return _both(true, true), "Client Ready confirmed by Host")
	transport.set_ready(false)
	await _wait(func() -> bool: return _both(false, false), "Client Not Ready confirmed")
	transport.set_ready(true)
	await _wait(func() -> bool: return _both(true, true), "Client signals third rejection completed")
	_check(transport.api.get_peers().size() == 1 and transport.lobby.size() == 2, "Third admission cannot alter Lobby")
	transport.set_ready(false)
	await _wait(func() -> bool: return transport.remote_id == 0, "Client leave detected")
	_check(transport.lobby == {1: false}, "Departing Client/Ready removed")
	transport.set_ready(true)
	await _wait(func() -> bool: return _both(true, true), "Rejoined Client can Ready")
	await create_timer(0.3).timeout
	(screen.get("close_button") as Button).pressed.emit()
	await _wait(func() -> bool: return transport.role == "idle", "Host room closed")
	_check(transport.lobby.is_empty() and transport.lobby_revision == 0, "Host Lobby cleared")

func _client() -> void:
	(screen.get("join_button") as Button).pressed.emit()
	await _wait(func() -> bool: return _both(true, false), "Host snapshot received / Client defaults Not Ready")
	_check(str(screen.get("host_label").text).contains("호스트 · 준비 완료") and str(screen.get("client_label").text).contains("참가자 · 준비 전"), "Role/Ready labels")
	await _probe()
	_request(true)
	await _wait(func() -> bool: return _both(false, true), "Host Not Ready synchronized")
	# Invalid Ready and Client-authored snapshots must not mutate confirmed state.
	transport.call("_send", 3, 2)
	var spoof: PackedByteArray = PackedByteArray()
	spoof.resize(13)
	spoof.encode_u32(0, 0x47454c32)
	spoof.encode_u32(4, 9999)
	spoof.encode_u32(8, _local_id())
	spoof[12] = 3
	transport.api.send_bytes(spoof, 1, MultiplayerPeer.TRANSFER_MODE_RELIABLE)
	await create_timer(0.2).timeout
	_check(_both(false, true), "Invalid request / Client snapshot ignored")
	_request(false)
	await _wait(func() -> bool: return _both(true, false), "Client Not Ready then Host Ready synchronized")
	var child_pid: int = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", ProjectSettings.globalize_path("res://.godot/mp2/third.log"), "--script", "res://tests/online_lobby_validation.gd", "--", "--third"])
	_check(child_pid > 0, "Third separate process launched")
	await _wait(func() -> bool: return FileAccess.file_exists("res://.godot/mp2/third-result.json"), "Third rejection result", 10000)
	var result: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://.godot/mp2/third-result.json"))
	_check(result is Dictionary and result.get("passed", false), "Third cannot enter full Lobby")
	_check(_both(true, false), "Existing Client session survives third rejection")
	_request(true)
	await _wait(func() -> bool: return _both(false, true), "Host acknowledges third test")
	(screen.get("close_button") as Button).pressed.emit()
	await _wait(func() -> bool: return transport.role == "idle", "Client leave cleanup")
	_check(transport.lobby.is_empty() and transport.lobby_revision == 0, "Client Lobby cleared")
	await create_timer(0.3).timeout
	(screen.get("join_button") as Button).pressed.emit()
	await _wait(func() -> bool: return _both(true, false), "Rejoin resets Client Ready")
	_request(true)
	await _wait(func() -> bool: return _both(true, true), "Both Ready stays Lobby")
	_check(current_scene == screen and screen.get_node_or_null("Player") == null, "Ready does not start Gameplay")
	await _wait(func() -> bool: return transport.role == "idle", "Host room closure reaches Client")
	_check(transport.lobby.is_empty() and not (screen.get("lobby_box") as Control).visible, "Client Lobby/UI cleared")

func _third() -> void:
	transport.changed.connect(func() -> void:
		if transport.role == "client" or not transport.lobby.is_empty():
			third_ever_connected = true
	)
	_check(transport.join_session("127.0.0.1") == OK, "Third Join initiated")
	await _wait(func() -> bool: return transport.role == "idle", "Third connection rejected", 8000)
	_check(not third_ever_connected and transport.lobby.is_empty(), "Third never admitted")
	var output: FileAccess = FileAccess.open("res://.godot/mp2/third-result.json", FileAccess.WRITE)
	output.store_string(JSON.stringify({"passed": failures.is_empty()}))
	output.close()

func _screen() -> void:
	_check((screen.get("lobby_box") as Control).visible and transport.lobby.is_empty(), "Lobby column shown empty before Host/Join (UI redesign 2026-10-17)")
	(screen.get("player_name") as LineEdit).text = "호스트" # A room needs a name (1~12 letters).
	(screen.get("host_button") as Button).pressed.emit()
	_check(transport.role == "host" and transport.lobby.has(1) and (screen.get("lobby_box") as Control).visible, "Host enters Lobby")
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1900, 960)]:
		root.size = size
		await process_frame
		await process_frame
		for control: Control in [screen.get("host_label"), screen.get("client_label"), screen.get("ready_button"), screen.get("log_label")]:
			_check(screen.get_global_rect().encloses(control.get_global_rect()), "Lobby fits " + str(size))
	var ready: Button = screen.get("ready_button") as Button
	_check(not ready.disabled, "Ready button live in the Host's room")
	ready.pressed.emit() # The lobby is mouse only (UI redesign 2026-10-17).
	await process_frame
	_check(bool(transport.lobby.get(1, false)), "Ready by click")
	if "--render" in OS.get_cmdline_user_args():
		root.size = Vector2i(1280, 720)
		await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp2/lobby.png")
	(screen.get("close_button") as Button).pressed.emit()
	await process_frame
	_check(transport.lobby.is_empty() and ready.disabled, "Exit resets Lobby UI (the room column stays, Ready off — UI redesign 2026-10-17)")
	_check(not (screen.get("host_button") as Button).disabled, "Can create again")
