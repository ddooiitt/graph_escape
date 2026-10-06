extends "res://tests/online_coop_entry_validation.gd"

func _key(code: Key, echo: bool = false) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	event.echo = echo
	root.push_input(event, true)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)

# Stage 2 is a real Co-op Stage now (Co-op rules batch): one card shows the
# confirmed Stage, and ←/→ only reach real Stages 1..2.
func _settled(stage: int = 1) -> void:
	await create_timer(0.35).timeout
	var select: Control = screen.get("stage_select_screen")
	var cards: Array = select.get("cards")
	_check(cards.size() == 1, "One card shows the confirmed Stage")
	_check((select.get("stage_label") as Label).text.contains("STAGE %d" % stage), "Selected Stage text")
	_check((select.get("left_button") as Button).disabled == (stage == 1) and (select.get("right_button") as Button).disabled == (stage == 2), "Navigation only toward real Stages")

func _host_keys_marker() -> String:
	return "res://.godot/mp51/host-keys-" + transport.session_id

func _host() -> void:
	_check(transport.host_session("Host51") == OK, "Host session")
	transport.set_ready(true)
	_check(transport.phase == "lobby", "Solo Ready cannot transition")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Shared Fade completed")
	await _settled()
	for code: Key in [KEY_LEFT, KEY_A, KEY_D]:
		_key(code)
	_check(transport.selected_stage == 1, "Left at Stage 1 and A/D do not select")
	_key(KEY_RIGHT)
	_check(transport.selected_stage == 2, "Host → confirms the real Stage 2")
	_key(KEY_RIGHT, true)
	_key(KEY_RIGHT)
	_check(transport.selected_stage == 2, "Echo ignored; no Stage beyond the last")
	await _settled(2)
	_key(KEY_LEFT)
	_check(transport.selected_stage == 1, "Host ← back to Stage 1")
	var marker: FileAccess = FileAccess.open(_host_keys_marker(), FileAccess.WRITE)
	marker.store_string("done")
	marker.close()
	await _wait(func() -> bool: return transport.phase == "lobby", "Client ESC confirms shared Lobby")
	_check(not transport.lobby[1] and not transport.lobby[transport.remote_id], "ESC clears both Ready, keeps peers")
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Ready/Fade again after ESC")
	await _settled()
	await _wait(func() -> bool: return transport.ping_count > 0, "Client Stage Select Ping works")
	_key(KEY_ESCAPE)
	_check(transport.phase == "lobby", "Host ESC returns Lobby")
	await create_timer(0.4).timeout
	transport.close_session()

func _client() -> void:
	_check(transport.join_session("127.0.0.1", "Client51") == OK, "Client session")
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Names synchronized")
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Shared Stage Select")
	# Let the Host finish its own key checks before checking the Client view.
	await _wait(func() -> bool: return FileAccess.file_exists(_host_keys_marker()), "Host key checks finished")
	await _wait(func() -> bool: return transport.selected_stage == 1, "Host Stage 1 confirmed on Client")
	await _settled()
	for code: Key in [KEY_A, KEY_D]:
		_key(code)
	_check(transport.select_stage(2) == ERR_UNAUTHORIZED and transport.request_stage_enter() == ERR_UNAUTHORIZED and transport.selected_stage == 1 and transport.enter_count == 0, "Client cannot choose or enter directly; A/D ignored")
	_key(KEY_RIGHT) # A request only; the Host confirms.
	await _wait(func() -> bool: return transport.selected_stage == 2, "Client → request confirmed by Host")
	_key(KEY_LEFT)
	await _wait(func() -> bool: return transport.selected_stage == 1, "Client ← request confirmed by Host")
	_key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.phase == "lobby", "Client ESC gets Host confirmation")
	_check(transport.lobby.size() == 2 and not transport.lobby[_id()], "Lobby preserves connection, clears Ready")
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Second shared transition")
	await _settled()
	transport.send_ping()
	await _wait(func() -> bool: return transport.phase == "lobby", "Host ESC synchronized")
	await _wait(func() -> bool: return transport.role == "idle", "Host close clears Client")

func _screen() -> void:
	# Existing Stage Select is already arrows-only; exercise native GUI input.
	screen.hide()
	var menu: Control = load("res://scenes/stage_select.tscn").instantiate() as Control
	root.add_child(menu)
	await process_frame
	var fixture: Dictionary = load("res://scripts/stage_progress.gd").load_progress("res://.godot/mp51/missing.cfg")
	fixture["highest_unlocked_stage"] = 15
	menu.call("_apply_progress_ui", fixture)
	var buttons: Array = menu.get("stage_buttons")
	buttons[0].grab_focus()
	_key(KEY_A)
	_key(KEY_D)
	await process_frame
	_check(menu.get("selected_stage_index") == 0 and buttons[0].has_focus(), "SP A/D do not navigate")
	_key(KEY_RIGHT)
	await process_frame
	_check(menu.get("selected_stage_index") == 1, "SP right native navigation")
	_key(KEY_LEFT)
	await process_frame
	_check(menu.get("selected_stage_index") == 0, "SP left native navigation")
	# Prevent scene entry while checking actual Enter/Space signal.
	menu.stage_selected.disconnect(Callable(menu, "_on_stage_selected"))
	var entries: Array[int] = []
	menu.stage_selected.connect(func(stage: int) -> void: entries.append(stage))
	_key(KEY_ENTER)
	_key(KEY_SPACE)
	_check(entries == [1, 1], "SP Enter/Space preserved")
	menu.queue_free()
	await process_frame
	var game: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(game)
	await process_frame
	var player: CharacterBody2D = game.get_node("Player")
	player.set("gameplay_enabled", true)
	for code: Key in [KEY_A, KEY_D]:
		var key: InputEventKey = InputEventKey.new()
		key.physical_keycode = code
		key.pressed = true
		Input.parse_input_event(key)
		await physics_frame
		await physics_frame
		_check(player.velocity.x < 0 if code == KEY_A else player.velocity.x > 0, "Actual Player A/D movement preserved")
		key.pressed = false
		Input.parse_input_event(key)
	game.queue_free()
	await process_frame
	screen.show()
