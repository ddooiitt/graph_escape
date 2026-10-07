extends "res://tests/online_coop_entry_validation.gd"

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	screen.set_script(load("res://tests/online_stage_load_fixture.gd"))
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
		await _scene()
	transport.close_session()
	await process_frame
	await process_frame
	current_scene = null
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	var batch: String = "MP7" if get_script().resource_path.ends_with("online_graph_edit_validation.gd") else "MP6"
	print(batch + " VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _mark(name: String) -> void:
	var file: FileAccess = FileAccess.open("res://.godot/mp6/" + name, FileAccess.WRITE)
	file.store_string("ready")
	file.close()

func _marked(name: String) -> bool:
	return FileAccess.file_exists("res://.godot/mp6/" + name)

func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.pressed = true
	root.push_input(event, true)
	event.pressed = false
	root.push_input(event, true)

var _ready_select_seen: String = ""

func _ready_select_latch() -> void:
	if transport.phase == "stage_select":
		_ready_select_seen = "%s/%d" % [transport.session_id, transport.load_id]

func _ready_pair() -> void:
	# Same latch as MP8A: the Host's immediate Enter can leave Stage Select
	# before the Client's next poll, so latch the phase signal instead.
	if not transport.changed.is_connected(_ready_select_latch):
		transport.changed.connect(_ready_select_latch)
	_ready_select_seen = ""
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Two names")
	transport.set_ready(true)
	await _wait(func() -> bool: return _ready_select_seen.begins_with(transport.session_id + "/"), "Ready/Fade Stage Select")

func _editor() -> void:
	await _wait(func() -> bool: return transport.phase == "edit", "Host-confirmed EDIT after both load and fade")
	var stage: Control = screen.get("coop_stage")
	_check(stage != null and stage.scene_file_path == transport.COOP_STAGE_PATH, "Same separate Co-op Stage scene")
	_check((stage.get("editor_panel") as Control).is_visible_in_tree(), "Existing Editor panel visible")
	_check(screen.get_global_rect().encloses((stage.get("editor_panel") as Control).get_global_rect()), "Editor panel fits viewport")
	_check((stage.get("formula_input") as LineEdit).editable, "Draft enabled only in EDIT")
	_check(stage.has_node("WorldView/Viewport/World/CoordinateGrid") and not stage.has_node("Player"), "Grid displayed without Player")
	_check((screen.get("fade") as ColorRect).color.a == 0.0, "Fade In finished")
	_check((screen.get("fade") as ColorRect).mouse_filter == Control.MOUSE_FILTER_IGNORE, "Finished Fade does not block EDIT mouse input")
	(stage.get("formula_input") as LineEdit).release_focus()
	var click: InputEventMouseButton = InputEventMouseButton.new()
	click.position = (stage.get("formula_input") as Control).get_global_rect().get_center()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	root.push_input(click, true)
	click.pressed = false
	root.push_input(click, true)
	_check((stage.get("formula_input") as Control).has_focus(), "Editor mouse focus works after Fade")
	(stage.get("formula_input") as LineEdit).text = "x^2"
	_check((stage.get("domain_toggle") as CheckBox).disabled and stage.get_node_or_null("Player") == null, "EDIT Graph UI enabled without Player/PLAY")
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp6/edit-%s.png" % transport.role)

func _host() -> void:
	transport.host_session("Host6")
	await _ready_pair()
	# Stage 2 is a real Stage now (Co-op rules batch); only selection is checked here.
	_key(KEY_RIGHT)
	_check(transport.selected_stage == 2, "Stage 2 is selectable")
	_key(KEY_LEFT)
	_key(KEY_ENTER)
	await _wait(func() -> bool: return transport.phase == "stage_loading" and transport.loaded.get(1, false), "Host loaded first")
	await create_timer(0.2).timeout
	_check(transport.phase == "stage_loading" and not transport.loaded.get(transport.remote_id, false), "One loaded never enters EDIT")
	_check(not (screen.get("coop_stage").get("formula_input") as LineEdit).editable, "Early load input locked")
	_mark("disconnect-now")
	await _wait(func() -> bool: return transport.remote_id == 0 and transport.phase == "lobby", "Disconnect loading returns Host Lobby")
	_check(screen.get("coop_stage") == null, "Aborted stage freed")
	await _ready_pair()
	_key(KEY_SPACE)
	await _wait(func() -> bool: return transport.phase == "stage_select" and not transport.load_error.is_empty(), "Client load failure returns Stage Select")
	await _wait(func() -> bool: return _marked("failure-seen"), "Client received failure rollback")
	_key(KEY_ENTER)
	await _wait(func() -> bool: return _marked("held-third") and transport.loaded.get(1, false), "Held Client/loaded Host")
	await create_timer(0.2).timeout
	_check(transport.phase == "stage_loading" and not transport.loaded.get(transport.remote_id, false), "Stale session/load/phase messages ignored")
	_mark("release-third")
	await _editor()
	await _probe()
	await _wait(func() -> bool: return _marked("client-edit"), "Both actual Editor UIs displayed")
	# EDIT ESC now asks first (cancel focused), then returns both to Stage Select;
	# Stage Select ESC returns both to the Lobby with the connection kept.
	_key(KEY_ESCAPE)
	_check(transport.phase == "edit" and (screen.get("coop_stage").get("confirm_overlay") as Control).visible, "EDIT ESC asks before abandoning progress")
	_key(KEY_LEFT)
	_key(KEY_ENTER)
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.remote_id != 0 and _marked("client-select"), "Confirmed EDIT back returns both to Stage Select")
	_key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.phase == "lobby" and transport.remote_id != 0 and _marked("client-lobby"), "Stage Select back returns both to Lobby")
	await _ready_pair()
	screen.set("load_behavior", "fail")
	_key(KEY_ENTER)
	await _wait(func() -> bool: return transport.phase == "stage_select" and not transport.load_error.is_empty(), "Host local load failure rollback")
	await _wait(func() -> bool: return _marked("host-failure-seen"), "Client saw Host load failure")
	screen.set("load_behavior", "normal")
	_key(KEY_ENTER)
	await _editor()
	await _wait(func() -> bool: return _marked("last-edit"), "Retry successful on both peers")
	transport.close_session()

func _client() -> void:
	screen.set("load_behavior", "hold")
	transport.join_session("127.0.0.1", "Client6")
	await _ready_pair()
	_check(transport.request_stage_enter() == ERR_UNAUTHORIZED, "Client cannot start Stage")
	await _wait(func() -> bool: return _marked("disconnect-now"), "Disconnect while loading")
	_check(transport.phase == "stage_loading", "Client held before loaded")
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client cleanup")
	_check(screen.get("coop_stage") == null, "Client loading UI cleared")
	await create_timer(0.3).timeout
	screen.set("load_behavior", "fail")
	transport.join_session("127.0.0.1", "Client6")
	await _ready_pair()
	await _wait(func() -> bool: return transport.phase == "stage_select" and not transport.load_error.is_empty(), "Client failure shared rollback")
	screen.set("load_behavior", "hold")
	_mark("failure-seen")
	await _wait(func() -> bool: return transport.phase == "stage_loading", "Third attempt")
	transport.report_stage_loaded("stale-session", transport.load_id, transport.transition_id, true)
	transport.call("_send_mp", {"kind": "loaded", "load": transport.load_id - 1, "transition": transport.transition_id, "stage": 1, "ok": true})
	transport.call("_send_mp", {"kind": "loaded", "load": transport.load_id, "transition": transport.transition_id - 1, "stage": 1, "ok": true})
	var packet: PackedByteArray = PackedByteArray()
	packet.resize(4)
	packet.encode_u32(0, transport.MP5_MAGIC)
	packet.append_array(JSON.stringify({"kind": "loaded", "session": "old-session", "load": transport.load_id, "transition": transport.transition_id, "stage": 1, "ok": true}).to_utf8_buffer())
	transport.api.send_bytes(packet, 1, MultiplayerPeer.TRANSFER_MODE_RELIABLE)
	_mark("held-third")
	await _wait(func() -> bool: return _marked("release-third"), "Host validated barrier")
	screen.set("load_behavior", "normal")
	await _editor()
	await _probe()
	_mark("client-edit")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Host EDIT back → shared Stage Select")
	_check(screen.get("coop_stage") == null, "EDIT scene freed on Stage Select return")
	_mark("client-select")
	await _wait(func() -> bool: return transport.phase == "lobby", "Host Stage Select back → Lobby")
	_mark("client-lobby")
	await _ready_pair()
	await _wait(func() -> bool: return transport.phase == "stage_select" and not transport.load_error.is_empty(), "Host failure shared rollback")
	_mark("host-failure-seen")
	await _editor()
	_mark("last-edit")
	await _wait(func() -> bool: return transport.role == "idle", "Host closure clears Client")
	_check(screen.get("coop_stage") == null, "Host closure frees Co-op UI")

func _scene() -> void:
	var stage: Control = load("res://scenes/coop_stage_1.tscn").instantiate() as Control
	root.add_child(stage)
	await process_frame
	_check(not (stage.get("formula_input") as LineEdit).editable, "Loaded UI starts locked")
	stage.call("set_edit_enabled", true)
	_check((stage.get("formula_input") as LineEdit).editable, "EDIT UI activation")
	stage.queue_free()
	await process_frame
