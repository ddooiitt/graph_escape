extends Control

@onready var transport: Node = $Transport
const STAGE_SELECT: PackedScene = preload("res://scenes/coop_stage_select.tscn")
const RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")
const MODE_SELECT: GDScript = preload("res://scripts/online_mode_select.gd")
const ADVENTURE_SELECT: GDScript = preload("res://scripts/adventure_stage_select.gd")
const ADVENTURE_RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const ROLE_NAMES: Dictionary = {"host": "호스트", "client": "참가자", "connecting": "연결 중"}
var mode_screen: Control
var adventure_select: Control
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
var mode_host: Button
var mode_join: Button
var connection_mode: String = "host"
var title: Label
var _lines: PackedStringArray = PackedStringArray()


func _ready() -> void:
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	lobby_panel = center
	var layout: VBoxContainer = VBoxContainer.new()
	layout.custom_minimum_size = Vector2(1080, 0)
	center.add_child(layout)
	title = Label.new()
	title.text = "멀티플레이"
	title.add_theme_font_size_override("font_size", 32)
	layout.add_child(title)
	status = Label.new()
	layout.add_child(status)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	layout.add_child(columns)
	var connection: VBoxContainer = _column(columns, 440)
	var tabs: HBoxContainer = HBoxContainer.new()
	connection.add_child(tabs)
	mode_host = _button(tabs, "호스트", func() -> void: _select_mode("host"))
	mode_join = _button(tabs, "참가", func() -> void: _select_mode("join"))
	_caption(connection, "표시 이름 · 1~12자")
	player_name = LineEdit.new()
	player_name.placeholder_text = "이름 입력"
	player_name.keep_editing_on_text_submit = true
	# Arrow-key focus can focus a LineEdit without entering its native edit mode.
	# Let LineEdit itself activate/position the Windows IME, including after Enter.
	player_name.focus_entered.connect(player_name.edit.call_deferred)
	player_name.custom_minimum_size.y = 44
	connection.add_child(player_name)
	_caption(connection, "IP 주소 · UDP 7777")
	address = LineEdit.new()
	address.text = "127.0.0.1"
	address.placeholder_text = "호스트 IP"
	address.custom_minimum_size.y = 44
	connection.add_child(address)
	host_button = _button(connection, "방 만들기", _host)
	host_button.theme_type_variation = &"PrimaryButton"
	join_button = _button(connection, "방 참가", _join)
	join_button.theme_type_variation = &"CoralButton"
	_caption(connection, "호스트: 방 만들기 · 참가: 호스트 IP 입력")
	var utility: HBoxContainer = HBoxContainer.new()
	connection.add_child(utility)
	ping_button = _button(utility, "연결 확인", _ping)
	back_button = _button(utility, "뒤로", _back) # Home: with the connection settings.
	lobby_box = _column(columns, 620)
	_caption(lobby_box, "로비 · 2인")
	host_label = _slot_label(lobby_box)
	client_label = _slot_label(lobby_box)
	_caption(lobby_box, "둘 다 준비 → 호스트가 모드 선택
모험 모드 / 퍼즐 모드")
	ready_button = _button(lobby_box, "준비", _ready_pressed)
	ready_button.theme_type_variation = &"PrimaryButton"
	close_button = _button(lobby_box, "연결 종료", transport.close_session) # Room action, by the ready button.
	log_label = Label.new()
	log_label.custom_minimum_size.y = 60
	log_label.add_theme_font_size_override("font_size", 14)
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_box.add_child(log_label)
	_select_mode("host")
	# Lobby buttons are mouse only (user decision 2026-10-08); only the name and
	# address fields take keyboard focus, for typing.
	for button: Button in [mode_host, mode_join, host_button, join_button, ping_button, back_button, ready_button, close_button]:
		button.focus_mode = Control.FOCUS_NONE
	stage_select_screen = STAGE_SELECT.instantiate() as Control
	add_child(stage_select_screen)
	stage_select_screen.hide()
	# Host confirms; a Client requests (the Host validates and executes).
	stage_select_screen.selection_requested.connect(func(stage: int) -> void: transport.select_stage(stage) if transport.role == "host" else transport.request_flow("select", stage))
	stage_select_screen.enter_requested.connect(func() -> void: transport.request_stage_enter() if transport.role == "host" else transport.request_flow("enter"))
	stage_select_screen.disconnect_requested.connect(transport.close_session)
	stage_select_screen.ping_requested.connect(transport.send_ping)
	stage_select_screen.lobby_requested.connect(transport.request_lobby_return)
	stage_select_screen.mode_requested.connect(func(mode: String) -> void: transport.select_mode(mode))
	stage_select_screen.dev_mode_requested.connect(func(on: bool) -> void: transport.set_dev_mode(on))
	# Mode window and Adventure Stage Select: the Host decides, the Client watches.
	mode_screen = MODE_SELECT.new() as Control
	add_child(mode_screen)
	mode_screen.hide()
	mode_screen.mode_requested.connect(func(mode: String) -> void: transport.select_mode(mode))
	mode_screen.lobby_requested.connect(transport.request_lobby_return)
	mode_screen.disconnect_requested.connect(transport.close_session)
	adventure_select = ADVENTURE_SELECT.new() as Control
	add_child(adventure_select)
	adventure_select.hide()
	adventure_select.selection_requested.connect(func(stage: int) -> void: transport.select_stage(stage))
	adventure_select.world_requested.connect(func(world: int) -> void: transport.select_world(world))
	adventure_select.enter_requested.connect(transport.request_stage_enter)
	adventure_select.mode_requested.connect(func(mode: String) -> void: transport.select_mode(mode))
	adventure_select.disconnect_requested.connect(transport.close_session)
	adventure_select.dev_mode_requested.connect(func(on: bool) -> void: transport.set_dev_mode(on))
	fade = ColorRect.new()
	fade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	fade.color = Color(0.018, 0.043, 0.058, 0)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fade)
	transport.changed.connect(_refresh)
	transport.message.connect(_message)
	_refresh()
	player_name.grab_focus()


func _column(parent: Node, width: float) -> VBoxContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(width, 400)
	parent.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	return box


func _caption(parent: Node, text: String) -> void:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 18)
	parent.add_child(label)


func _slot_label(parent: Node) -> Label:
	var panel: PanelContainer = PanelContainer.new()
	parent.add_child(panel)
	var label: Label = Label.new()
	label.custom_minimum_size.y = 44
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	panel.add_child(label)
	return label


func _select_mode(value: String) -> void:
	connection_mode = value
	mode_host.theme_type_variation = &"PrimaryButton" if value == "host" else &"Button"
	mode_join.theme_type_variation = &"PrimaryButton" if value == "join" else &"Button"
	host_button.visible = value == "host"
	join_button.visible = value == "join"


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
	if not is_inside_tree():
		return # BACK may change scenes before the closing session signals change.
	var idle: bool = transport.role == "idle"
	var locked: bool = transport.phase not in ["lobby", "stage_select"]
	player_name.editable = idle
	back_button.disabled = locked
	host_button.disabled = not idle
	join_button.disabled = not idle
	address.editable = idle
	close_button.disabled = idle or locked
	ping_button.disabled = transport.remote_id == 0 or locked
	status.text = "UDP 7777 · %s · %s" % [ROLE_NAMES.get(transport.role, transport.role), "연결됨" if transport.remote_id != 0 else ("참가자 대기" if transport.role == "host" else "연결 대기")]
	if idle:
		status.text = "UDP 7777 · 연결 전"
	mode_host.disabled = not idle
	mode_join.disabled = not idle
	title.text = "멀티플레이"
	host_button.visible = connection_mode == "host"
	join_button.visible = connection_mode == "join"
	close_button.text = "방 종료" if transport.role == "host" else "연결 해제"
	host_label.text = "P1 · %s · 호스트 · " % transport.player_names.get(1, "참가 대기") + ("준비 완료" if transport.lobby.get(1, false) else "준비 전")
	client_label.text = "P2 · %s · 참가자 · " % transport.player_names.get(transport.remote_id if transport.role == "host" else _local_id(), "참가 대기") + (("준비 완료" if transport.lobby.get(transport.remote_id if transport.role == "host" else _local_id(), false) else "준비 전") if transport.lobby.size() == 2 else "참가 대기")
	if idle: # No room: no stale slots from a previous connection.
		host_label.text = "P1 · 연결 전"
		client_label.text = "P2 · 연결 전"
	ready_button.disabled = locked or transport.phase != "lobby" or not transport.lobby.has(_local_id()) or not transport.player_names.has(_local_id())
	ready_button.text = "준비 취소" if transport.lobby.get(_local_id(), false) else "준비"
	host_label.add_theme_color_override("font_color", Color("247b72") if transport.lobby.get(1, false) else Color("21384f"))
	client_label.add_theme_color_override("font_color", Color("247b72") if transport.lobby.size() == 2 and transport.lobby.get(transport.remote_id if transport.role == "host" else _local_id(), false) else Color("21384f"))
	stage_select_screen.call("refresh", transport.role == "host", transport.selected_stage, transport.phase == "stage_select", transport.enter_count, transport.load_error, RULES.STAGE_COUNT if transport.dev_mode else transport.adventure_unlocked)
	var client_id: int = transport.remote_id if transport.role == "host" else _local_id()
	stage_select_screen.call("set_participants", transport.player_names.get(1, ""), transport.lobby.get(1, false), transport.player_names.get(client_id, ""), transport.lobby.get(client_id, false))
	if transport.phase in ["stage_select", "select_loading", "fade_in", "stage_fade_out"]:
		mode_screen.call("refresh", transport.role == "host", transport.phase == "stage_select")
		# Developer mode opens every Stage (user decision 2026-10-09).
		adventure_select.call("refresh", transport.role == "host", transport.selected_stage, transport.phase == "stage_select", ADVENTURE_RULES.STAGE_COUNT if transport.dev_mode else transport.adventure_unlocked, transport.load_error, transport.adventure_world)
	adventure_select.call("show_dev_mode", transport.dev_mode, transport.role == "host")
	stage_select_screen.call("show_dev_mode", transport.dev_mode, transport.role == "host")
	_update_phase()
	# The Host may switch the mode inside the same stage_select phase.
	if transport.phase == "stage_select" and not _select_view().visible:
		_show_select_view(true)
	if is_instance_valid(coop_stage):
		coop_stage.call("present_phase", transport.phase)
	# Move focus off disabled Host/Join and the hidden Ready button on transition.
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused == address and not idle:
		focused.release_focus() # Connected: no typing target left in the lobby.


func _local_id() -> int:
	return transport.api.get_unique_id() if transport.api != null else 0


func _ready_pressed() -> void:
	transport.set_ready(not transport.lobby.get(_local_id(), false))


func _message(text: String) -> void:
	_lines.append(text)
	if _lines.size() > 3:
		_lines.remove_at(0)
	log_label.text = "\n".join(_lines)


func _input(event: InputEvent) -> void:
	# No room yet (not hosting / joined): ESC goes back Home, like the BACK button
	# (user decision 2026-10-11). While a room exists ESC never leaves the lobby.
	# An unfinished IME composition keeps its own ESC (cancel).
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE \
			and transport.role == "idle" and transport.phase == "lobby" and lobby_panel.visible \
			and not (DisplayServer.has_feature(DisplayServer.FEATURE_IME) and not DisplayServer.ime_get_text().is_empty()):
		get_viewport().set_input_as_handled()
		_back()
		return
	if player_name.has_focus() and player_name.editable:
		return # All text/composition/cancel keys belong to the native LineEdit.
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if transport.phase == "stage_select":
			return # Stage Select requests a shared Lobby return without disconnecting.
		if transport.phase in ["edit", "play_preparing", "play"]:
			return # The Co-op Stage owns ESC: Item cancel → Pause, EDIT → Stage Select.
		get_viewport().set_input_as_handled()
		if transport.phase in ["stage_fade_out", "stage_loading", "edit_fade_in"]:
			transport.request_lobby_return()
			return
		# The lobby is mouse only: ESC never leaves it (BACK button does).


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
		_hide_select_views()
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
		_show_select_view(false)
		transport.acknowledge_phase.call_deferred(value, token)
	elif value in ["fade_in", "edit_fade_in"]:
		_tween = create_tween()
		_tween.tween_property(fade, "color:a", 0.0, 0.25)
		_tween.tween_callback(func() -> void: transport.acknowledge_phase(value, token))
	elif value == "stage_select":
		_clear_coop_stage()
		lobby_panel.hide()
		fade.color.a = 0.0
		_show_select_view(true)
	elif value == "stage_loading":
		fade.color.a = 1.0
		_hide_select_views()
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


## Stage Select view of the Host-confirmed mode: "" = mode window.
func _select_view() -> Control:
	if transport.game_mode == "puzzle":
		return stage_select_screen
	if transport.game_mode == "adventure":
		return adventure_select
	return mode_screen


func _hide_select_views() -> void:
	for view: Control in [mode_screen, stage_select_screen, adventure_select]:
		view.hide()


func _show_select_view(focus: bool) -> void:
	var wanted: Control = _select_view()
	for view: Control in [mode_screen, stage_select_screen, adventure_select]:
		view.visible = view == wanted
	if not focus:
		return
	if wanted == stage_select_screen:
		if transport.role == "host":
			(stage_select_screen.get("enter_button") as Button).grab_focus()
		elif get_viewport().gui_get_focus_owner() != null:
			get_viewport().gui_get_focus_owner().release_focus() # Client: no accidental leave.
	else:
		wanted.call("focus_default")


func _clear_coop_stage() -> void:
	if is_instance_valid(coop_stage):
		remove_child(coop_stage)
		coop_stage.queue_free()
	coop_stage = null


func _load_coop_stage(session: String, attempt: int, token: int) -> void:
	if transport.session_id != session or transport.load_id != attempt or transport.transition_id != token or transport.phase != "stage_loading":
		return
	_clear_coop_stage()
	var adventure: bool = transport.game_mode == "adventure"
	var packed: PackedScene = load(ADVENTURE_RULES.SCENE_PATH if adventure else RULES.stage_path(transport.selected_stage)) as PackedScene
	if packed == null:
		transport.report_stage_loaded(session, attempt, token, false)
		return
	coop_stage = packed.instantiate() as Control
	if coop_stage == null:
		transport.report_stage_loaded(session, attempt, token, false)
		return
	if adventure:
		coop_stage.set("zone_id", transport.adventure_zone_id()) # Before _ready builds it.
	add_child(coop_stage)
	move_child(fade, get_child_count() - 1)
	if not adventure:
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
