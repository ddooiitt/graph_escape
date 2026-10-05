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

func _settled() -> void:
	await create_timer(0.35).timeout
	var select: Control = screen.get("stage_select_screen")
	var cards: Array = select.get("cards")
	var card: Control = cards[transport.selected_stage - 1]
	var viewport: Control = select.get("carousel")
	_check(absf(card.position.x + 180.0 - viewport.size.x / 2.0) < 1.0, "Selected card snapped centrally")
	_check(card.scale.is_equal_approx(Vector2.ONE), "Selected card largest")
	_check((cards[2 - transport.selected_stage] as Control).scale.x < card.scale.x, "Adjacent card smaller")
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp51/carousel-%s.png" % transport.role)

func _host() -> void:
	_check(transport.host_session("Host51") == OK, "Host session")
	transport.set_ready(true)
	_check(transport.phase == "lobby", "Solo Ready cannot transition")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Shared Fade completed")
	await _settled()
	_key(KEY_LEFT)
	_check(transport.selected_stage == 1, "Left boundary")
	_key(KEY_RIGHT)
	_check(transport.selected_stage == 2, "Right selects one card")
	_key(KEY_LEFT, true)
	_key(KEY_A)
	_key(KEY_D)
	_check(transport.selected_stage == 2, "Echo and A/D ignored")
	await _settled()
	_key(KEY_ENTER)
	_key(KEY_SPACE)
	_key(KEY_SPACE, true)
	_check(transport.enter_count == 0, "Placeholder ignores Enter/Space and echo")
	await _wait(func() -> bool: return transport.phase == "lobby", "Client ESC confirms shared Lobby")
	_check(not transport.lobby[1] and not transport.lobby[transport.remote_id], "ESC clears both Ready, keeps peers")
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Ready/Fade again after ESC")
	_key(KEY_RIGHT)
	await create_timer(0.4).timeout
	_key(KEY_LEFT)
	_check(transport.selected_stage == 1, "Left selects previous card")
	await _settled()
	await _wait(func() -> bool: return transport.ping_count > 0, "Client saw reverse selection and Ping works")
	_key(KEY_ESCAPE)
	_check(transport.phase == "lobby", "Host ESC returns Lobby")
	await create_timer(0.4).timeout
	transport.close_session()

func _client() -> void:
	_check(transport.join_session("127.0.0.1", "Client51") == OK, "Client session")
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Names synchronized")
	_check(transport.phase == "lobby", "One Ready stays Lobby")
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.selected_stage == 2, "Host keyboard selection synchronized")
	await _settled()
	_check(transport.selected_stage == 2, "Client follows Host selection")
	_key(KEY_LEFT)
	_key(KEY_RIGHT)
	_key(KEY_A)
	_key(KEY_D)
	_key(KEY_ENTER)
	_key(KEY_SPACE)
	_check(transport.selected_stage == 2 and transport.enter_count == 0, "Client cannot select or enter via keys")
	_key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.phase == "lobby", "Client ESC gets Host confirmation")
	_check(transport.lobby.size() == 2 and not transport.lobby[_id()], "Lobby preserves connection, clears Ready")
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.selected_stage == 2, "Second shared transition / next card")
	await _wait(func() -> bool: return transport.selected_stage == 1, "Host reverse selection")
	_check(transport.selected_stage == 1, "Host Left synchronized")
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
