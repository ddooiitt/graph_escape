extends "res://tests/online_player_physics_validation.gd"

var clear_commits: int = 0
var observed_clear: bool = false
var race_slots: Array[int] = []

func _mark(value: String) -> void:
	var file: FileAccess = FileAccess.open("res://.godot/mp9a/" + value, FileAccess.WRITE)
	file.store_string("ready")

func _marked(value: String) -> bool:
	return FileAccess.file_exists("res://.godot/mp9a/" + value)

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set("preset_mode", "coop") # Legacy Co-op checks skip the B1 mode window.
	transport.objectives_changed.connect(func() -> void:
		if transport.coop_clear and not observed_clear:
			clear_commits += 1
		observed_clear = transport.coop_clear
	)
	await process_frame
	if "--host" in OS.get_cmdline_user_args():
		await _name_checks()
		await _host_objectives()
	else:
		await _client_objectives()
	transport.close_session()
	await _ticks(2)
	current_scene = null
	screen.queue_free()
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("MP9A VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _name_checks() -> void:
	var field: LineEdit = screen.get("player_name")
	for value: String in ["준", "가나다라마바사아자차카타", "민수123", "Player가나다", "  준호  "]:
		field.text = ""
		field.grab_focus()
		for index: int in range(value.length()):
			var event: InputEventKey = InputEventKey.new()
			event.pressed = true
			event.unicode = value.unicode_at(index)
			root.push_input(event, true) # Unicode committed text path; not an OS IME claim.
		_check(field.text == value, "Korean text enters actual LineEdit: " + value)
		_check(transport.valid_name(field.text.strip_edges()), "1..12 Unicode character validation: " + value)
	for value: String in ["", "    ", "가나다라마바사아자차카타파"]:
		field.text = value
		(screen.get("host_button") as Button).pressed.emit()
		_check(transport.role == "idle", "Invalid name blocked in LineEdit-to-Host handler")
	field.text = "  준호  "
	(screen.get("host_button") as Button).pressed.emit()
	_check(transport.role == "host" and transport.local_name == "준호", "Trim at real Lobby Host entry")
	_mark("names-ready")
	print("NAME Unicode/LineEdit validation PASS; OS IME composition not automated")

func _start_play() -> void:
	await _flat_edit()
	_check(transport.collected_coins.is_empty() and transport.gameplay_revision == 0 and not transport.coop_clear and not transport.exited[1] and not transport.exited[2], "Fresh stage has no old objective state")
	# READY confirms Graph state, not completion of the other peer's EDIT checks.
	# Fence PLAY after both _flat_edit() and objective-reset assertions for this load.
	var key: String = "%s-%d-%d" % [transport.session_id, transport.load_id, transport.transition_id]
	var other: String = "client" if transport.role == "host" else "host"
	print("EDIT_CHECKS_DONE role=%s key=%s phase=%s" % [transport.role, key, transport.phase])
	_mark("play-edit-checked-%s-%s" % [transport.role, key])
	await _wait(func() -> bool: return _marked("play-edit-checked-%s-%s" % [other, key]), "Both peers completed EDIT checks before PLAY for this session/load/transition")
	if transport.role == "host":
		_check(transport.request_play() == OK, "Host requests shared PLAY")
	await _wait(func() -> bool: return transport.phase == "play" and transport.gameplay_revision == 1 and transport.player_states.size() == 2, "PLAY plus initial authoritative objective snapshot")
	await _wait(func() -> bool: return _grounded(1) and _grounded(2), "Both bodies settle on real y2 Graph")
	_play_checks()
	_hud_checks()

func _move_to(target: float) -> void:
	var slot: int = transport.local_slot()
	var right: bool = _body(slot).position.x < target
	var code: Key = KEY_D if right else KEY_A
	_hold(code, true)
	await _wait(func() -> bool: return _body(slot).position.x >= target if right else _body(slot).position.x <= target, "Real movement to x " + str(target))
	_hold(code, false)
	await _ticks(12)

func _jump_exit(slot: int) -> void:
	await _move_to(820) # Both slots use the same shared Exit.
	_hold(KEY_SPACE, true)
	await _ticks(1)
	_hold(KEY_SPACE, false)
	await _wait(func() -> bool: return transport.exited[slot], "Host actual Area2D Exit contact slot " + str(slot))
	await _ticks(3)
	await _exit_checks(slot)

func _exit_checks(slot: int) -> void:
	_check(not _body(slot).visible and not _body(slot).get("stage_active") and not _body(slot).get("gameplay_enabled"), "Exited body hidden and simulation disabled")
	_check(_body(slot).collision_layer == 0 and _body(slot).collision_mask == 0 and (_body(slot).get("player_shape") as CollisionShape2D).disabled, "Exited collision disabled")
	_check(_body(slot).velocity == Vector2.ZERO and _body(slot).get("_pending_snapshot").is_empty() and _body(slot).get("_remote_buffer").is_empty(), "Exited physics/prediction/interpolation cleared")
	if slot == 2:
		_check(transport.input_history.is_empty(), "P2 prediction history empty after Exit")
		if transport.role == "client":
			_check(transport.submit_player_input(1, true) == ERR_UNAUTHORIZED, "Exited P2 cannot submit or predict movement")
	var before: Vector2 = _body(slot).position
	_hold(KEY_D, true)
	await _ticks(6)
	_hold(KEY_D, false)
	if slot == transport.local_slot() or transport.coop_clear:
		_check(_body(slot).position == before, "Exited body ignores ongoing input and old movement snapshots")
	_hud_checks()

func _hud_checks() -> void:
	var labels: Dictionary = _stage().get("status_labels")
	_check((labels[1] as Label).text.contains("준호") and (labels[2] as Label).text.contains("준호"), "Duplicate Korean display names allowed; HUD uses names")
	_check((_stage().get("status_hud") as Control).position == Vector2(20, 20), "HUD fixed at top left")
	_check((labels[1] as Control).global_position.y < (labels[2] as Control).global_position.y and (labels[2] as Control).global_position.y < (_stage().get("coin_label") as Control).global_position.y, "P1/P2/Coin vertical order")
	for slot: int in [1, 2]:
		var panel: PanelContainer = _stage().get("status_rows")[slot]
		var marker: Label = panel.get_child(0).get_child(0) as Label
		_check(marker.get_theme_color("font_color") == preload("res://scripts/coop_palette.gd").owner_color(slot), "Persistent ownership marker color")
		if transport.exited[slot]:
			_check((labels[slot] as Label).text.contains("✓") and (labels[slot] as Label).text.contains("탈출 완료") and (panel.get_theme_stylebox("panel") as StyleBoxFlat).border_color == Color("55AD70"), "Exit checkmark/text/green border")
	_check((_stage().get("coin_label") as Label).text == "TEAM COIN %d / 3" % transport.collected_coins.size(), "HUD Team Coin from Host state")
	for coin_id: String in _stage().get("coins"):
		_check((_stage().get("coins")[coin_id] as Area2D).visible == not transport.collected_coins.has(coin_id), "Coin visual matches stable-ID snapshot on each peer")
	_check(not (_stage().get("header") as Control).visible and not (_stage().get("editor_panel") as Control).visible, "Ivory full-world presentation retained")

func _render(label: String) -> void:
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/mp9a/%s-%s.png" % [label, transport.role])

func _cleanup_checks() -> void:
	_check(transport.collected_coins.is_empty() and transport.coin_revision == 0 and transport.gameplay_revision == 0 and not transport.coop_clear and not transport.exited[1] and not transport.exited[2], "Disconnect/lobby resets Coin/Exit/Clear revisions")
	_check(transport.input_history.is_empty() and screen.get("coop_stage") == null, "HUD/World and prediction removed on cleanup")

func _clear_checks(expected_coins: int) -> void:
	_check(transport.exited[1] and transport.exited[2] and transport.coop_clear and transport.phase == "play", "Host joint Clear once both exited; phase/lifecycle preserved")
	_check(transport.collected_coins.size() == expected_coins and (_stage().get("clear_label") as Label).visible, "Clear locks collected state and minimal STAGE CLEAR")
	_check(_stage().get("players").size() == 2 and transport.player_names.size() == 2 and transport.remote_id != 0, "Exited participants retain slots and connection")
	for slot: int in [1, 2]:
		await _exit_checks(slot)
		_check(not (_stage().get("confirmed_graphs")[slot] as GraphPlatform).collision_active, "Clear terrain gameplay lock")
	await _render("clear-" + str(clear_commits))

func _client_rejections() -> void:
	var old: Dictionary = transport.objective_snapshot()
	_check(not transport.accept_objective_contact("stage1/coin/center", 2), "Client cannot finalize collection or Exit")
	_check(not transport.accept_objective_contact("", 2), "Client cannot finalize Exit/Clear")
	var forged: Dictionary = old.duplicate(true)
	forged["coins"] = {"stage1/coin/center": 2}
	forged["team_coin_count"] = 1
	forged["coin_revision"] = 1
	forged["revision"] = 2
	transport.call("_send_mp", forged) # Real forged Client-to-Host packet.
	transport.call("_receive_mp", transport.api.get_unique_id(), _bytes(forged))
	_check(transport.objective_snapshot() == old, "Non-Host objective sender rejected on Client")
	for field: String in ["session", "load", "transition"]:
		var stale: Dictionary = forged.duplicate(true)
		stale[field] = "old" if field == "session" else -1
		transport.call("_receive_mp", 1, _bytes(stale))
	_check(transport.objective_snapshot() == old, "Stale session/load/transition objectives ignored")
	transport.call("_receive_mp", 1, _bytes(old))
	_check(transport.objective_snapshot() == old, "Duplicate objective revision ignored")
	_mark("forged-sent")

func _host_objectives() -> void:
	await _start_play()
	await _wait(func() -> bool: return _marked("forged-sent"), "Client authority probes delivered")
	await _ticks(6)
	_check(transport.collected_coins.is_empty(), "Real Client forged coin state rejected by Host")
	await _move_to(600)
	_check(transport.collected_coins.get("stage1/coin/left") == 1 and transport.collected_coins.size() == 1, "P1 actual collection Team Coin +1")
	_mark("p1-coin")
	await _wait(func() -> bool: return transport.collected_coins.size() == 2 and _marked("p2-coin"), "P2 actual collection replicated")
	await _move_to(775)
	_mark("race-host-ready")
	await _wait(func() -> bool: return _marked("race-client-ready"), "Both approach center Coin")
	_mark("race-go")
	await _move_to(850)
	await _wait(func() -> bool: return transport.collected_coins.size() == 3 and _marked("race-client-done"), "Near-simultaneous center collection exactly once")
	_check(transport.coin_revision == 3 and not transport.accept_objective_contact("stage1/coin/center", 1) and not transport.accept_objective_contact("stage1/coin/center", 2), "Duplicate/racing coin ID never adds twice")
	_hud_checks()
	await _jump_exit(1)
	_check(not transport.coop_clear and not transport.exited[2] and _body(2).get("stage_active"), "P1 first Exit keeps P2 gameplay running")
	_mark("p1-exit")
	await _wait(func() -> bool: return transport.coop_clear, "P2 later Exit commits joint Clear")
	await _clear_checks(3)
	_check(clear_commits == 1, "One Clear commit for first attempt")
	await _wait(func() -> bool: return transport.remote_id == 0 and transport.phase == "lobby", "Client disconnect after Clear")
	_cleanup_checks()
	var old_session: String = transport.session_id
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Host deferred close releases session/port")
	_check(transport.host_session("준호") == OK, "Fresh Host session")
	_mark("fresh-host")
	await _start_play()
	_check(transport.session_id != old_session, "New session identity")
	await _wait(func() -> bool: return transport.exited[2] and _marked("reverse-first"), "Reverse order: P2 exits first")
	_check(not transport.coop_clear and _body(1).get("stage_active"), "Reverse P2 Exit leaves P1 active")
	var x: float = _body(1).position.x
	await _move_to(x + 35)
	_check(_body(1).position.x > x + 25, "P1 actual movement continues after P2 Exit")
	await _jump_exit(1)
	await _clear_checks(3)
	_check(clear_commits == 2, "Reverse order single Clear")
	await _wait(func() -> bool: return _marked("reverse-client-clear"), "Client sees reverse Clear")
	transport.request_lobby_return()
	await _wait(func() -> bool: return transport.phase == "lobby", "Existing Lobby return for fresh Stage load")
	_cleanup_checks()
	_mark("reload-now")
	await _start_play()
	await _wait(func() -> bool: return _marked("fixture-client-ready"), "Client also sees fresh physical landing before fixture")
	# Isolated race fixture: position both real bodies inside same actual Area.
	# Ordinary collection/exit routes above used only gameplay input.
	_stage().set_physics_process(false)
	var coin: Area2D = _stage().get("coins")["stage1/coin/center"]
	coin.body_entered.connect(func(body: Node2D) -> void:
		if body in _stage().get("players").values():
			race_slots.append(int(body.get("slot")))
	)
	for slot: int in [1, 2]:
		_body(slot).position = coin.position
		_body(slot).velocity = Vector2.ZERO
	await _ticks(3)
	_check(race_slots.size() == 2 and 1 in race_slots and 2 in race_slots and transport.collected_coins.size() == 1 and transport.coin_revision == 1, "Same physics-frame real Area contacts from BOTH players add +1 only")
	print("RACE actual Area contact slots=" + str(race_slots) + " count=" + str(transport.collected_coins.size()))
	for slot: int in [1, 2]:
		_body(slot).position = (_stage().get("exits")[0] as Area2D).position
	await _wait(func() -> bool: return transport.coop_clear, "Simultaneous real Exit overlap")
	await _clear_checks(1)
	_check(clear_commits == 3, "Simultaneous Exit Clear committed only once")
	_mark("fixture-clear")
	await _wait(func() -> bool: return _marked("fixture-client-clear"), "Client simultaneous fixture state")
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Final Host deferred close completed")
	_cleanup_checks()
	print("HOST normal/reverse/simultaneous/cleanup PASS")

func _client_objectives() -> void:
	await _wait(func() -> bool: return _marked("names-ready"), "Host completes name checks")
	(screen.get("player_name") as LineEdit).text = "준호"
	(screen.get("address") as LineEdit).text = "127.0.0.1"
	(screen.get("join_button") as Button).pressed.emit()
	await _start_play()
	_client_rejections()
	await _wait(func() -> bool: return _marked("p1-coin") and transport.collected_coins.size() == 1, "P1 Coin disappears/count matches Client")
	await _move_to(1040)
	await _wait(func() -> bool: return transport.collected_coins.size() == 2, "P2 Coin confirmed by Host")
	_check(transport.collected_coins.get("stage1/coin/right") == 2, "P2 collected right coin")
	_hud_checks()
	_mark("p2-coin")
	await _move_to(865)
	_mark("race-client-ready")
	await _wait(func() -> bool: return _marked("race-go"), "Center race begins")
	await _move_to(790)
	await _wait(func() -> bool: return transport.collected_coins.size() == 3, "Center race Host snapshot")
	var state: Dictionary = transport.objective_snapshot()
	var stale: Dictionary = state.duplicate(true)
	stale["revision"] = 1
	stale["coin_revision"] = 0
	stale["coins"] = {}
	stale["team_coin_count"] = 0
	transport.call("_receive_mp", 1, _bytes(stale))
	transport.call("_receive_mp", 1, _bytes(state))
	_check(transport.objective_snapshot() == state, "Old/duplicate coin snapshot cannot resurrect Coin")
	_mark("race-client-done")
	await _wait(func() -> bool: return transport.exited[1] and _marked("p1-exit"), "P1 hidden/HUD exited snapshot")
	_check(not transport.coop_clear and not transport.exited[2], "P1 Exit alone not Clear on Client")
	await _render("p1-exited")
	var x: float = _body(2).position.x
	await _move_to(x + 35)
	_check(_body(2).position.x > x + 25, "P2 continues prediction/movement after P1 Exit")
	await _jump_exit(2)
	await _wait(func() -> bool: return transport.coop_clear, "Joint Clear on Client")
	await _clear_checks(3)
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle", "Client deferred disconnect completed")
	_cleanup_checks()
	await _wait(func() -> bool: return _marked("fresh-host"), "Fresh session available")
	transport.join_session("127.0.0.1", "준호")
	await _start_play()
	await _jump_exit(2)
	_check(not transport.coop_clear and not transport.exited[1], "P2 first Exit no Clear")
	_mark("reverse-first")
	await _render("p2-exited")
	await _wait(func() -> bool: return transport.coop_clear, "Reverse order joint Clear")
	await _clear_checks(3)
	_mark("reverse-client-clear")
	await _wait(func() -> bool: return transport.phase == "lobby" and _marked("reload-now"), "Fresh stage reload same session")
	_cleanup_checks()
	await _start_play()
	_mark("fixture-client-ready")
	await _wait(func() -> bool: return transport.coop_clear and _marked("fixture-clear"), "Simultaneous race/Exit Host fixture snapshot")
	await _clear_checks(1)
	_check(clear_commits == 3, "One Clear per normal/reverse/simultaneous attempt on Client")
	_mark("fixture-client-clear")
	await _wait(func() -> bool: return transport.role == "idle", "Host close cleans Client")
	_cleanup_checks()
	print("CLIENT normal/reverse/simultaneous/cleanup PASS")
