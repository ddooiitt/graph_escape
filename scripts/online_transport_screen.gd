extends Control

@onready var transport: Node = $Transport
const STAGE_SELECT: PackedScene = preload("res://scenes/coop_stage_select.tscn")
var player_name: LineEdit
var stage_select_screen: Control
var coop_stage: Control
var lobby_panel: Control
var fade: ColorRect
var _tween: Tween
var _phase_seen: String = "lobby"
var _transition_seen: int = -1
var back_button: Button
var address: LineEdit
var status: Label
var log_label: Label
var host_button: Button
var join_button: Button
var close_button: Button
var ping_button: Button
var lobby_box: VBoxContainer
var host_label: Label
var client_label: Label
var ready_button: Button
var title: Label
var _lines: PackedStringArray = PackedStringArray()


func _ready() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	lobby_panel = center
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(660, 580)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)
	title = Label.new()
	title.text = "ONLINE CO-OP / TRANSPORT"
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	var hint: Label = Label.new()
	hint.text = "IP 직접 입력 · UDP 7777"
	box.add_child(hint)
	player_name = LineEdit.new()
	player_name.placeholder_text = "Player Name (1~12자)"
	player_name.custom_minimum_size.y = 44
	box.add_child(player_name)
	address = LineEdit.new()
	address.text = "127.0.0.1"
	address.placeholder_text = "Host IP"
	address.custom_minimum_size.y = 44
	box.add_child(address)
	var actions: HBoxContainer = HBoxContainer.new()
	box.add_child(actions)
	host_button = _button(actions, "HOST", _host)
	join_button = _button(actions, "JOIN", _join)
	ping_button = _button(actions, "PING", _ping)
	close_button = _button(actions, "연결 종료", transport.close_session)
	status = Label.new()
	box.add_child(status)
	lobby_box = VBoxContainer.new()
	box.add_child(lobby_box)
	host_label = Label.new()
	lobby_box.add_child(host_label)
	client_label = Label.new()
	lobby_box.add_child(client_label)
	ready_button = _button(lobby_box, "READY", _ready_pressed)
	var note: Label = Label.new()
	note.text = "둘 다 Ready → Co-op Stage Select. Gameplay는 시작하지 않습니다."
	lobby_box.add_child(note)
	log_label = Label.new()
	log_label.custom_minimum_size.y = 100
	box.add_child(log_label)
	back_button = _button(box, "BACK", _back)
	var controls: Array[Control] = [player_name, address, host_button, join_button, ping_button, close_button, ready_button, back_button]
	for index: int in range(controls.size()):
		var control: Control = controls[index]
		control.focus_next = control.get_path_to(controls[(index + 1) % controls.size()])
		control.focus_previous = control.get_path_to(controls[posmod(index - 1, controls.size())])
		control.focus_neighbor_bottom = control.focus_next
		control.focus_neighbor_top = control.focus_previous
	stage_select_screen = STAGE_SELECT.instantiate() as Control
	add_child(stage_select_screen)
	stage_select_screen.hide()
	stage_select_screen.selection_requested.connect(func(stage: int) -> void: transport.select_stage(stage))
	stage_select_screen.enter_requested.connect(func() -> void: transport.request_stage_enter())
	stage_select_screen.disconnect_requested.connect(transport.close_session)
	stage_select_screen.ping_requested.connect(transport.send_ping)
	stage_select_screen.lobby_requested.connect(transport.request_lobby_return)
	fade = ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.018, 0.043, 0.058, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	transport.changed.connect(_refresh)
	transport.message.connect(_message)
	address.text_submitted.connect(func(_text: String) -> void: _join())
	_refresh()
	player_name.grab_focus()


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(140, 48)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _host() -> void:
	transport.host_session(player_name.text)


func _join() -> void:
	transport.join_session(address.text, player_name.text)


func _ping() -> void:
	transport.send_ping()


func _refresh() -> void:
	var idle: bool = transport.role == "idle"
	var locked: bool = transport.phase not in ["lobby", "stage_select"]
	player_name.editable = idle
	back_button.disabled = locked
	host_button.disabled = not idle
	join_button.disabled = not idle
	address.editable = idle
	close_button.disabled = idle or locked
	ping_button.disabled = transport.remote_id == 0 or locked
	status.text = "상태: %s / 상대: %d" % [transport.role.to_upper(), transport.remote_id]
	lobby_box.visible = transport.role in ["host", "client"]
	title.text = "ONLINE CO-OP / LOBBY" if lobby_box.visible else "ONLINE CO-OP / TRANSPORT"
	close_button.text = "방 종료" if transport.role == "host" else "연결 해제"
	host_label.text = "P1 · %s / HOST: " % transport.player_names.get(1, "참가 대기") + ("Ready" if transport.lobby.get(1, false) else "Not Ready")
	client_label.text = "P2 · %s / CLIENT: " % transport.player_names.get(transport.remote_id if transport.role == "host" else _local_id(), "참가 대기") + (("Ready" if transport.lobby.get(transport.remote_id if transport.role == "host" else _local_id(), false) else "Not Ready") if transport.lobby.size() == 2 else "참가 대기")
	ready_button.disabled = locked or transport.phase != "lobby" or not transport.lobby.has(_local_id()) or not transport.player_names.has(_local_id())
	ready_button.text = "NOT READY로 변경" if transport.lobby.get(_local_id(), false) else "READY로 변경"
	stage_select_screen.call("refresh", transport.role == "host", transport.selected_stage, transport.phase == "stage_select", transport.enter_count, transport.load_error)
	_update_phase()
	if is_instance_valid(coop_stage):
		coop_stage.call("present_phase", transport.phase)
	# Move focus off disabled Host/Join and the hidden Ready button on transition.
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == host_button or focused == join_button:
		if not idle:
			(close_button if ready_button.disabled else ready_button).grab_focus()
	elif focused == ready_button and not lobby_box.visible:
		player_name.grab_focus()


func _local_id() -> int:
	return transport.api.get_unique_id() if transport.api != null else 0


func _ready_pressed() -> void:
	transport.set_ready(not transport.lobby.get(_local_id(), false))


func _message(text: String) -> void:
	_lines.append(text)
	if _lines.size() > 8:
		_lines.remove_at(0)
	log_label.text = "\n".join(_lines)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if transport.phase == "stage_select":
			return # Stage Select requests a shared Lobby return without disconnecting.
		get_viewport().set_input_as_handled()
		if transport.phase in ["stage_fade_out", "stage_loading", "edit_fade_in", "edit", "play_preparing", "play"]:
			transport.request_lobby_return()
			return
		if transport.phase == "lobby":
			_back()


func _back() -> void:
	transport.close_session()
	get_tree().change_scene_to_file("res://scenes/home.tscn")


func _update_phase() -> void:
	var value: String = transport.phase
	var token: int = transport.transition_id
	if value == _phase_seen and token == _transition_seen:
		return
	_phase_seen = value
	_transition_seen = token
	if _tween != null:
		_tween.kill()
	fade.mouse_filter = Control.MOUSE_FILTER_STOP if value not in ["lobby", "stage_select", "edit", "play_preparing", "play"] else Control.MOUSE_FILTER_IGNORE
	if value == "lobby":
		_clear_coop_stage()
		fade.color.a = 0.0
		stage_select_screen.hide()
		lobby_panel.show()
	elif value in ["fade_out", "stage_fade_out"]:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null:
			focused.release_focus()
		_tween = create_tween()
		_tween.tween_property(fade, "color:a", 1.0, 0.25)
		_tween.tween_callback(func() -> void: transport.acknowledge_phase(value, token))
	elif value == "select_loading":
		fade.color.a = 1.0
		lobby_panel.hide()
		stage_select_screen.show()
		transport.acknowledge_phase.call_deferred(value, token)
	elif value in ["fade_in", "edit_fade_in"]:
		_tween = create_tween()
		_tween.tween_property(fade, "color:a", 0.0, 0.25)
		_tween.tween_callback(func() -> void: transport.acknowledge_phase(value, token))
	elif value == "stage_select":
		_clear_coop_stage()
		lobby_panel.hide()
		stage_select_screen.show()
		fade.color.a = 0.0
		(stage_select_screen.get("enter_button") if transport.role == "host" else stage_select_screen.get("close_button")).grab_focus()
	elif value == "stage_loading":
		fade.color.a = 1.0
		stage_select_screen.hide()
		_load_coop_stage.call_deferred(transport.session_id, transport.load_id, token)
	elif value == "play_preparing":
		fade.color.a = 0.0 # No EDIT/PLAY tween; preparation stays input-locked.
		_prepare_play.call_deferred(transport.session_id, transport.load_id, token, transport.play_snapshot, transport.play_revisions.duplicate())
	elif value == "play":
		fade.color.a = 0.0
	elif value == "edit":
		fade.color.a = 0.0
		if is_instance_valid(coop_stage):
			(coop_stage.get("formula_input") as LineEdit).grab_focus()


func _clear_coop_stage() -> void:
	if is_instance_valid(coop_stage):
		remove_child(coop_stage)
		coop_stage.queue_free()
	coop_stage = null


func _load_coop_stage(session: String, attempt: int, token: int) -> void:
	if transport.session_id != session or transport.load_id != attempt or transport.transition_id != token or transport.phase != "stage_loading":
		return
	_clear_coop_stage()
	var packed: PackedScene = load(transport.COOP_STAGE_PATH) as PackedScene
	if packed == null:
		transport.report_stage_loaded(session, attempt, token, false)
		return
	coop_stage = packed.instantiate() as Control
	if coop_stage == null:
		transport.report_stage_loaded(session, attempt, token, false)
		return
	add_child(coop_stage)
	move_child(fade, get_child_count() - 1)
	coop_stage.lobby_requested.connect(transport.request_lobby_return)
	coop_stage.ping_requested.connect(transport.send_ping)
	coop_stage.disconnect_requested.connect(transport.close_session)
	coop_stage.call("set_participants", transport.player_names.get(1, ""), transport.player_names.get(transport.remote_id if transport.role == "host" else _local_id(), ""))
	coop_stage.call("bind_transport", transport)
	await get_tree().process_frame
	if is_instance_valid(coop_stage) and coop_stage.is_node_ready():
		transport.report_stage_loaded(session, attempt, token, true)


func _prepare_play(session: String, attempt: int, token: int, snapshot: int, revisions: Array[int]) -> void:
	if transport.session_id != session or transport.load_id != attempt or transport.transition_id != token or transport.phase != "play_preparing":
		return
	var success: bool = is_instance_valid(coop_stage) and coop_stage.call("prepare_play")
	await get_tree().process_frame
	transport.report_play_prepared(session, attempt, token, snapshot, revisions, success)
