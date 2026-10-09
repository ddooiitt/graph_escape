extends SceneTree

var screen: Control
var transport: Node
var failures: Array[String] = []

func _init() -> void:
	_run.call_deferred()

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set("preset_mode", "coop") # Legacy Co-op checks skip the B1 mode window.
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
	if is_instance_valid(transport):
		transport.close_session()
	await process_frame
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("MP5 VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _check(value: bool, text: String) -> void:
	if not value:
		failures.append(text)

func _wait(predicate: Callable, text: String, timeout: int = 15000) -> void:
	var deadline: int = Time.get_ticks_msec() + timeout
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(bool(predicate.call()), text)
	if not failures.is_empty():
		for failure: String in failures:
			push_error(failure)
		quit(1)
		# Stop the failed coroutine at the frame boundary; never continue after
		# quit into snapshots that a disconnect has correctly cleared.
		await process_frame

func _id() -> int:
	return transport.api.get_unique_id() if transport.api != null else 0

func _press(name: String) -> void:
	(screen.get(name) as Button).pressed.emit()

func _probe() -> void:
	_check(transport.send_ping() == OK, "Ping remains available")
	await _wait(func() -> bool: return transport.pong_count > 0 and transport.ping_count > 0, "Bidirectional Ping/Pong")
	_check(root.multiplayer.multiplayer_peer is OfflineMultiplayerPeer, "Single Player remains offline")

func _host() -> void:
	(screen.get("player_name") as LineEdit).text = "  호스트A  "
	_press("host_button")
	_check(transport.player_names.get(1) == "호스트A", "Trimmed Host session name")
	_press("ready_button")
	_check(transport.phase == "lobby", "Host alone Ready stays Lobby")
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Client name registered")
	_check(transport.player_names.get(transport.remote_id) == "클라이언트B", "Client different name")
	await _probe()
	await _wait(func() -> bool: return transport.phase == "stage_select", "Both Ready barriers completed")
	_check(transport.lobby[1] and transport.lobby[transport.remote_id], "Ready kept confirmed")
	_check((screen.get("stage_select_screen") as Control).visible, "New Stage Select UI visible")
	_check(not (screen.get("lobby_panel") as Control).visible, "Lobby hidden only after fade")
	_check(screen.get_node_or_null("Player") == null, "No Gameplay actor loaded")
	_check(transport.select_stage(2) == OK, "Host changes Stage")
	_check(transport.select_stage(3) == ERR_UNAUTHORIZED, "Invalid Stage rejected")
	# Stage 2 is a real Stage now (Co-op rules batch); this flow only checks selection.
	_check(transport.selected_stage == 2 and transport.enter_count == 0, "Stage 2 selected without entering")
	await _wait(func() -> bool: return transport.remote_id == 0, "Client leaves Stage Select")
	_check(transport.phase == "lobby" and transport.selected_stage == 1 and transport.enter_count == 0, "Host selection reset on disconnect")
	_check(transport.player_names == {1: "호스트A"} and transport.lobby == {1: false}, "Client name/Ready removed")
	_press("ready_button")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Rejoin can transition again")
	_check(transport.player_names.get(transport.remote_id) == "호스트A", "Duplicate display names allowed")
	await create_timer(0.4).timeout
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Host ends session")
	_check(transport.player_names.is_empty() and transport.phase == "lobby", "Host session state cleared")

func _client() -> void:
	(screen.get("player_name") as LineEdit).text = "클라이언트B"
	_press("join_button")
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Both names on Client")
	_check(transport.player_names.get(1) == "호스트A" and transport.player_names.get(_id()) == "클라이언트B", "Confirmed names correct")
	_check(str(screen.get("host_label").text).contains("호스트A") and str(screen.get("client_label").text).contains("클라이언트B"), "Lobby labels show names")
	await _probe()
	_check(transport.phase == "lobby" and transport.lobby[1] and not transport.lobby[_id()], "One Ready cannot enter Stage Select")
	_check(str(screen.get("host_label").text).contains("호스트 · 준비 완료") and str(screen.get("client_label").text).contains("참가자 · 준비 전"), "Korean role/ready labels (B7)")
	_check(transport.select_stage(2) == ERR_UNAUTHORIZED, "Client cannot choose")
	# A previous run result must not complete this new third-peer check early.
	if FileAccess.file_exists("res://.godot/mp5/third.json"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path("res://.godot/mp5/third.json"))
	var child: int = OS.create_process(OS.get_executable_path(), ["--headless", "--path", ProjectSettings.globalize_path("res://"), "--log-file", ProjectSettings.globalize_path("res://.godot/mp5/third.log"), "--script", "res://tests/online_coop_entry_validation.gd", "--", "--third"])
	_check(child > 0, "Third process launched")
	await _wait(func() -> bool: return FileAccess.file_exists("res://.godot/mp5/third.json"), "Third rejected", 10000)
	_check(JSON.parse_string(FileAccess.get_file_as_string("res://.godot/mp5/third.json")).get("passed", false), "Two-player limit preserved")
	_check(transport.phase == "lobby" and transport.lobby.size() == 2, "Third does not change Lobby")
	transport.call("_send", 3, 2)
	transport.call("_send_mp", {"kind": "state", "phase": "stage_select", "stage": 2})
	await create_timer(0.15).timeout
	_check(transport.phase == "lobby" and not transport.lobby[_id()], "Invalid Ready and Client phase spoof ignored")
	_press("ready_button")
	_check(not transport.lobby[_id()], "Client requests Ready without local confirmation")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Host confirmed shared transition")
	await _wait(func() -> bool: return transport.selected_stage == 2 and transport.enter_count == 0, "Host selection synchronized / not entered")
	# Client controls are requests the Host confirms (Co-op rules batch).
	_check(not (screen.get("stage_select_screen").get("left_button") as Button).disabled and not (screen.get("stage_select_screen").get("enter_button") as Button).disabled and (screen.get("stage_select_screen").get("notice") as Label).text.contains("Host가 확정"), "Client controls request; Host confirms")
	_check(transport.select_stage(1) == ERR_UNAUTHORIZED and transport.request_stage_enter() == ERR_UNAUTHORIZED, "Client mutation APIs rejected")
	transport.call("_send_mp", {"kind": "select", "stage": 1})
	await create_timer(0.1).timeout
	_check(transport.selected_stage == 2 and current_scene == screen, "No unauthorized choice or Stage load")
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client disconnect cleanup")
	_check(transport.player_names.is_empty() and not (screen.get("stage_select_screen") as Control).visible, "Name/Stage UI cleared")
	await create_timer(0.3).timeout
	(screen.get("player_name") as LineEdit).text = "호스트A"
	_press("join_button")
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Rejoin names ready")
	_check(not transport.lobby[_id()] and transport.phase == "lobby", "Rejoin starts Not Ready Lobby")
	_press("ready_button")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Rejoin transitions")
	_check(transport.selected_stage == 1 and transport.enter_count == 0, "Rejoin selection fresh")
	await _wait(func() -> bool: return transport.role == "idle", "Host closure reaches Client")
	_check(transport.player_names.is_empty() and not (screen.get("stage_select_screen") as Control).visible, "Host closure clears Client UI")

func _third() -> void:
	var connected: bool = false
	transport.changed.connect(func() -> void:
		if transport.role == "client":
			failures.append("Third admitted")
	)
	_check(transport.join_session("127.0.0.1", "Third") == OK, "Third tries Join")
	await _wait(func() -> bool: return transport.role == "idle", "Third timeout", 8000)
	var output: FileAccess = FileAccess.open("res://.godot/mp5/third.json", FileAccess.WRITE)
	output.store_string(JSON.stringify({"passed": failures.is_empty() and not connected}))
	output.close()

func _screen() -> void:
	_press("host_button")
	_check(transport.role == "idle", "Empty name blocked")
	_check(transport.host_session("             ") == ERR_INVALID_PARAMETER, "Whitespace name blocked")
	_check(transport.host_session("1234567890123") == ERR_INVALID_PARAMETER, "13-character name blocked")
	(screen.get("player_name") as LineEdit).text = "123456789012"
	_press("host_button")
	_check(transport.player_names.get(1) == "123456789012", "12-character name allowed")
	_press("ready_button")
	_check(transport.phase == "lobby", "Solo Ready stays Lobby")
	for size: Vector2i in [Vector2i(1280, 720), Vector2i(1900, 960)]:
		root.size = size
		await process_frame
		await process_frame
		for control: Control in [screen.get("player_name"), screen.get("ready_button"), screen.get("host_label")]:
			_check(screen.get_global_rect().encloses(control.get_global_rect()), "Lobby fits viewport")
	transport.close_session()
	await process_frame
	_check(transport.host_session("A") == OK, "One-character name allowed")
	transport.close_session()
	await process_frame
	var select: Control = screen.get("stage_select_screen")
	select.show()
	select.call("refresh", true, 2, true, 1)
	(screen.get("lobby_panel") as Control).hide()
	root.size = Vector2i(1280, 720)
	await process_frame
	await process_frame
	_check(screen.get_global_rect().encloses((select.get("stage_label") as Control).get_global_rect()), "Stage Select fits")
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp5/stage-select.png")
	select.hide()
	screen.call("_back")
	await process_frame
	_check(current_scene != screen and current_scene.scene_file_path == "res://scenes/home.tscn", "Back enters existing Home")
	# Home Scene owns cleanup after changing scenes.
	screen = current_scene
