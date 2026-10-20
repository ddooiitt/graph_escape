extends Control

@onready var transport: Node = $Transport
const STAGE_SELECT: PackedScene = preload("res://scenes/coop_stage_select.tscn")
const RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")
const MODE_SELECT: GDScript = preload("res://scripts/online_mode_select.gd")
const ADVENTURE_SELECT: GDScript = preload("res://scripts/adventure_stage_select.gd")
const ADVENTURE_RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const ROLE_NAMES: Dictionary = {"host": "호스트", "client": "참가자", "connecting": "연결 중"}
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S12).
var mode_screen: Control
var adventure_select: Control
var player_name: LineEdit
var stage_select_screen: Control
var coop_stage: Control
var lobby_panel: Control
var fade: ColorRect
var _tween: Tween
var _heard_remote: int = 0 # Partner joined / left sound.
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
var slots: Array[Dictionary] = [] # Lobby rows (S12): {"name", "chip", "chip_text", "check"}.
var lobby_count: Label
var _lines: PackedStringArray = PackedStringArray()
var address_caption: Label # R3-4 (UI list 13): the friend's IP field shows for 참가하기 only.
var public_row: HBoxContainer
var _was_idle: bool = true


func _ready() -> void:
	theme = UI.theme()
	($Background as ColorRect).color = UI.BG
	lobby_panel = Control.new()
	lobby_panel.name = "LobbyScreen"
	lobby_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lobby_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(lobby_panel)
	back_button = UI.header(lobby_panel, "멀티플레이", "같은 공유기 또는 인터넷의 친구와 둘이서", _back) # Home: with the connection settings.
	title = lobby_panel.find_child("Title", true, false) as Label
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 40
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lobby_panel.add_child(center)
	var layout: VBoxContainer = VBoxContainer.new()
	center.add_child(layout)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 64)
	layout.add_child(columns)
	var connection: VBoxContainer = _column(columns, 760)
	_caption(connection, "내 이름").theme_type_variation = &"SectionLabel"
	player_name = LineEdit.new()
	player_name.placeholder_text = "이름 입력"
	player_name.keep_editing_on_text_submit = true
	# Arrow-key focus can focus a LineEdit without entering its native edit mode.
	# Let LineEdit itself activate/position the Windows IME, including after Enter.
	player_name.focus_entered.connect(player_name.edit.call_deferred)
	player_name.custom_minimum_size.y = 56
	connection.add_child(player_name)
	_caption(connection, "1~12자 · 대기실과 게임 속 이름표에 보여요").theme_type_variation = &"SubLabel"
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 24)
	connection.add_child(tabs)
	# UI list 13 (R3-4): the address shows once, in the address rows below.
	mode_host = _mode_card(tabs, "plus", "방 만들기", "친구가 내 IP로 들어와요", func() -> void: _select_mode("host"))
	mode_join = _mode_card(tabs, "join", "참가하기", "친구(호스트)의 IP로 들어가요", func() -> void: _select_mode("join"))
	address_caption = _caption(connection, "친구(호스트)의 IP")
	address_caption.theme_type_variation = &"SubLabel"
	address = LineEdit.new()
	address.text = "127.0.0.1"
	address.placeholder_text = "호스트 IP"
	address.custom_minimum_size.y = 56
	connection.add_child(address)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 16)
	connection.add_child(actions)
	host_button = _button(actions, "방 만들기", _host)
	host_button.theme_type_variation = &"CoralButton"
	join_button = _button(actions, "방 참가", _join)
	join_button.theme_type_variation = &"CoralButton"
	for action: Button in [host_button, join_button]:
		action.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ping_button = _button(actions, "연결 확인", _ping)
	status = Label.new()
	status.add_theme_font_size_override("font_size", 20)
	status.add_theme_color_override("font_color", Color.WHITE)
	status.add_theme_stylebox_override("normal", UI.chip_style())
	status.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	connection.add_child(status)
	_build_address_box(connection)
	lobby_box = _column(columns, 760)
	var lobby_head: HBoxContainer = HBoxContainer.new()
	lobby_head.add_theme_constant_override("separation", 12)
	lobby_box.add_child(lobby_head)
	lobby_head.add_child(UI.icon_rect("people", 32))
	var lobby_title: Label = Label.new()
	lobby_title.text = "대기실"
	lobby_title.add_theme_font_size_override("font_size", 30)
	lobby_head.add_child(lobby_title)
	lobby_count = Label.new()
	lobby_count.theme_type_variation = &"SubLabel"
	lobby_count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	lobby_head.add_child(lobby_count)
	host_label = _slot(lobby_box, UI.P1, "P1 · 호스트", UI.TITLE)
	client_label = _slot(lobby_box, UI.P2, "P2 · 참가자", UI.CORAL)
	_caption(lobby_box, "둘 다 준비하면 호스트가 모드를 골라요.\n퍼즐 모드 / 모험 모드").theme_type_variation = &"SubLabel"
	var room: HBoxContainer = HBoxContainer.new()
	room.add_theme_constant_override("separation", 16)
	lobby_box.add_child(room)
	ready_button = _button(room, "준비", _ready_pressed)
	ready_button.theme_type_variation = &"PrimaryButton"
	close_button = _button(room, "연결 종료", transport.close_session) # Room action, by the ready button.
	for button: Button in [ready_button, close_button]:
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.custom_minimum_size.y = 64
	log_label = Label.new()
	log_label.custom_minimum_size.y = 60
	log_label.theme_type_variation = &"SubLabel"
	log_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lobby_box.add_child(log_label)
	UI.bottom_hints(lobby_panel, [[["Tab"], "다음 칸"], [["Enter"], "입력 확인"], [["Esc"], "뒤로 (방이 없을 때)"]])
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
	panel.custom_minimum_size = Vector2(width, 600)
	parent.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	return box


func _caption(parent: Node, text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.add_theme_font_size_override("font_size", 20)
	parent.add_child(label)
	return label


## Connection choice as a card (S12): icon, name, one line. Toggles the mode only.
func _mode_card(parent: Node, icon_name: String, heading: String, line: String, action: Callable) -> Button:
	var card: Button = Button.new()
	card.theme_type_variation = &"CardButton"
	card.custom_minimum_size = Vector2(0, 200)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.tooltip_text = heading
	card.pressed.connect(action)
	parent.add_child(card)
	var box: VBoxContainer = VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 6)
	card.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 26
	box.offset_top = 22
	box.offset_right = -20
	box.offset_bottom = -20
	var icon: TextureRect = UI.icon_rect(icon_name, 32)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(icon)
	var name_label: Label = Label.new()
	name_label.name = "Heading"
	name_label.text = heading
	name_label.add_theme_font_size_override("font_size", 30)
	box.add_child(name_label)
	var info: Label = Label.new()
	info.text = line
	info.theme_type_variation = &"SubLabel"
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(info)
	return card


## Lobby row: player-colour avatar, role line, name, ready chip. The old text
## Label (kept for the record and the checks) stays hidden inside the row.
func _slot(parent: Node, color: Color, role: String, role_color: Color) -> Label:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UI.padded(UI.flat(Color.WHITE, UI.NAVY, 3, 7, 11), 20, 16))
	parent.add_child(panel)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	panel.add_child(row)
	var avatar: PanelContainer = PanelContainer.new()
	avatar.custom_minimum_size = Vector2(60, 60)
	avatar.add_theme_stylebox_override("panel", UI.flat(color, UI.NAVY, 3, 5, 8))
	avatar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(avatar)
	var person: TextureRect = UI.icon_rect("person", 32)
	person.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	person.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	avatar.add_child(person)
	var texts: VBoxContainer = VBoxContainer.new()
	texts.add_theme_constant_override("separation", -2)
	texts.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(texts)
	var role_label: Label = Label.new()
	role_label.text = role
	role_label.add_theme_font_size_override("font_size", 20)
	role_label.add_theme_color_override("font_color", role_color)
	texts.add_child(role_label)
	var name_label: Label = Label.new()
	name_label.add_theme_font_size_override("font_size", 30)
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	texts.add_child(name_label)
	var chip: PanelContainer = UI.chip("", UI.NAVY, UI.SURFACE_2, "check")
	chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(chip)
	var label: Label = Label.new()
	label.hide() # No wrap: a hidden 1 px wide wrapping label grew 600 px tall (R3-4).
	texts.add_child(label)
	slots.append({"name": name_label, "chip": chip, "check": chip.find_child("Icon_check", true, false)})
	return label


func _select_mode(value: String) -> void:
	connection_mode = value
	for entry: Array in [[mode_host, value == "host"], [mode_join, value == "join"]]:
		var card: Button = entry[0]
		var chosen: bool = entry[1]
		var style: StyleBoxFlat = UI.card_style(Color.WHITE if chosen else UI.SURFACE)
		style.border_color = UI.YELLOW if chosen else UI.NAVY
		if chosen:
			style.set_border_width_all(5)
			style.border_width_bottom = 9
		for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
			card.add_theme_stylebox_override(state, style)
	host_button.visible = value == "host"
	join_button.visible = value == "join"
	address_caption.visible = value == "join" # UI list 13: 참가하기 = the friend's IP only,
	address.visible = value == "join" # 방 만들기 = my own addresses only.
	_refresh_addresses()


## Lobby rows (S12) from the same data as the hidden text labels.
func _refresh_slots(idle: bool) -> void:
	var client_id: int = transport.remote_id if transport.role == "host" else _local_id()
	var both: bool = transport.lobby.size() == 2
	var rows: Array = [[1, true], [client_id, both]]
	for index: int in range(2):
		var slot: Dictionary = slots[index]
		var id: int = rows[index][0]
		var present: bool = not idle and bool(rows[index][1]) and transport.player_names.has(id)
		var ready: bool = present and bool(transport.lobby.get(id, false))
		(slot["name"] as Label).text = String(transport.player_names.get(id, "")) if present else ("연결 전" if idle else "비어 있음")
		(slot["name"] as Label).add_theme_color_override("font_color", UI.NAVY if present else UI.DISABLED_TEXT)
		var chip: PanelContainer = slot["chip"]
		UI.set_chip_text(chip, "준비 완료" if ready else ("준비 전" if present else ("연결 전" if idle else "기다리는 중…")))
		chip.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.MINT if ready else (UI.SURFACE_2 if present else UI.DISABLED), UI.NAVY if present else UI.DISABLED_TEXT, 3, 3, 20), 16, 4))
		(chip.find_child("Text", true, false) as Label).add_theme_color_override("font_color", UI.NAVY if present else UI.DISABLED_TEXT)
		(slot["check"] as Control).visible = ready
	lobby_count.text = "%d / 2명" % (0 if idle else transport.lobby.size())


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(170, 64)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _host() -> void:
	transport.host_session(player_name.text)
	if transport.role == "host":
		_public = {"state": "checking", "ip": "", "text": "공유기에 공인 IP를 묻는 중이에요…"}
		upnp.start(transport.PORT) # Background; the lobby stays responsive.
		_refresh_addresses()


# ---------- Room addresses (user request 2026-10-18) ----------
# The host sees two addresses with copy buttons: the local one (same router)
# and the public one from UPnP (another network), with what to do when UPnP
# is off, the router gives no address, the IP is carrier-shared or the port
# could not be opened.

const UPNP_HELPER: GDScript = preload("res://scripts/upnp_helper.gd")
var upnp: Node
var _public: Dictionary = {}
var address_box: VBoxContainer
var local_value: Label
var local_copy: Button
var public_value: Label
var public_copy: Button
var public_note: Label
var retry_upnp: Button
var reveal_public: Button
var _public_shown: bool = false # Hidden by default (streams, screenshots; user 2026-10-18).


func _build_address_box(parent: Control) -> void:
	upnp = UPNP_HELPER.new()
	upnp.name = "Upnp"
	add_child(upnp)
	upnp.finished.connect(func(result: Dictionary) -> void:
		if transport.role == "host":
			_public = result
			_refresh_addresses()
		else:
			upnp.release()) # The room closed meanwhile.
	address_box = VBoxContainer.new()
	address_box.add_theme_constant_override("separation", 6)
	parent.add_child(address_box)
	var local_row: HBoxContainer = _address_row("같은 공유기 (로컬)")
	local_value = local_row.get_child(1) as Label
	local_copy = local_row.get_child(2) as Button
	local_copy.pressed.connect(func() -> void: _copy(_local_ips()[0] if _local_ips().size() == 1 else _local_ip(), local_copy))
	public_row = _address_row("다른 곳 (인터넷)")
	public_value = public_row.get_child(1) as Label
	public_copy = public_row.get_child(2) as Button
	public_copy.pressed.connect(func() -> void: _copy(String(_public.get("ip", "")), public_copy))
	reveal_public = Button.new()
	reveal_public.text = "보기"
	reveal_public.custom_minimum_size = Vector2(80, 44)
	reveal_public.pressed.connect(func() -> void:
		_public_shown = not _public_shown
		_refresh_addresses())
	public_row.add_child(reveal_public)
	public_row.move_child(reveal_public, 2) # Value · 보기 · 복사.
	retry_upnp = Button.new()
	retry_upnp.text = "다시 확인"
	retry_upnp.pressed.connect(func() -> void:
		_public = {"state": "checking", "ip": "", "text": "공유기에 공인 IP를 묻는 중이에요…"}
		upnp.start(transport.PORT)
		_refresh_addresses())
	public_row.add_child(retry_upnp)
	public_note = Label.new()
	public_note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	public_note.theme_type_variation = &"SubLabel"
	public_note.size_flags_horizontal = Control.SIZE_FILL # Wraps inside the column, never widens it.
	public_note.custom_minimum_size.x = 1
	address_box.add_child(public_note)
	address_box.hide()


func _address_row(caption: String) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	address_box.add_child(row)
	var label: Label = Label.new()
	label.text = caption
	label.custom_minimum_size.x = 160
	label.theme_type_variation = &"SubLabel"
	row.add_child(label)
	var value: Label = Label.new()
	value.custom_minimum_size.x = 200
	value.add_theme_font_size_override("font_size", 22)
	row.add_child(value)
	var copy: Button = Button.new()
	copy.text = "복사"
	copy.custom_minimum_size = Vector2(96, 44)
	row.add_child(copy)
	return row


## "121.175.***.***": who sees the screen cannot read the public address.
static func _masked(ip: String) -> String:
	var parts: PackedStringArray = ip.split(".")
	return "%s.%s.***.***" % [parts[0], parts[1]] if parts.size() == 4 else "***"


func _copy(text: String, button: Button) -> void:
	if text.is_empty():
		return
	DisplayServer.clipboard_set(text)
	get_node("/root/GameAudio").play_sound(&"ui")
	button.text = "복사됨"
	get_tree().create_timer(1.2).timeout.connect(func() -> void:
		if is_instance_valid(button):
			button.text = "복사")


func _refresh_addresses() -> void:
	if address_box == null:
		return
	var hosting: bool = transport.role == "host"
	# UI list 13 (R3-4): 방 만들기 shows my addresses before the room opens too;
	# the internet one is looked up once the room is open.
	address_box.visible = hosting or (connection_mode == "host" and transport.role == "idle")
	public_row.visible = hosting
	var local: String = _local_ip()
	local_value.text = local if not local.is_empty() else "찾지 못함"
	local_copy.disabled = local.is_empty()
	if not hosting:
		if not _public.is_empty():
			upnp.release() # Room closed: give the port back.
			_public = {}
			_public_shown = false # The next room starts hidden again.
		public_note.text = "방을 만들면 다른 곳(인터넷) 주소도 확인해요."
		public_note.add_theme_color_override("font_color", UI.TEXT_SUB)
		return
	var state: String = String(_public.get("state", "checking"))
	var ip: String = String(_public.get("ip", ""))
	public_value.text = (ip if _public_shown else _masked(ip)) if not ip.is_empty() else ("확인 중…" if state == "checking" else "없음")
	reveal_public.visible = not ip.is_empty()
	reveal_public.text = "숨기기" if _public_shown else "보기"
	public_copy.disabled = ip.is_empty() or state == "shared"
	retry_upnp.visible = state not in ["checking", "ok", "manual"]
	public_note.text = String(_public.get("text", ""))
	public_note.add_theme_color_override("font_color", Color("2f8f5b") if state == "ok" else (UI.TEXT_SUB if state in ["checking", "manual"] else Color("c0603a")))


func _join() -> void:
	transport.join_session(address.text, player_name.text)


func _ping() -> void:
	transport.send_ping()


func _refresh() -> void:
	if not is_inside_tree():
		return # BACK may change scenes before the closing session signals change.
	if (transport.remote_id != 0) != (_heard_remote != 0):
		get_node("/root/GameAudio").play_sound(&"join" if transport.remote_id != 0 else &"leave")
	_heard_remote = transport.remote_id
	var idle: bool = transport.role == "idle"
	var locked: bool = transport.phase not in ["lobby", "stage_select"]
	player_name.editable = idle
	back_button.disabled = locked
	host_button.disabled = not idle
	join_button.disabled = not idle
	address.editable = idle
	close_button.disabled = idle or locked
	ping_button.disabled = transport.remote_id == 0 or locked
	# Plain words (UI redesign): no port or protocol names on screen.
	if transport.role == "host":
		status.text = "방을 열었어요 · 친구가 들어왔어요" if transport.remote_id != 0 else "방을 열었어요 · 친구를 기다리는 중" # The IP is in the address rows (UI list 13).
	else:
		status.text = "방에 들어왔어요" if transport.remote_id != 0 else "연결하는 중이에요…"
	if idle:
		status.text = "방을 만들거나 친구 방에 참가하세요"
	elif _was_idle: # A room starts: lines from before it go (UI list 13); the reason a room ended stays.
		_lines.clear()
		log_label.text = ""
	_was_idle = idle
	_refresh_addresses()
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
	_refresh_slots(idle)
	stage_select_screen.call("refresh", transport.role == "host", transport.selected_stage, transport.phase == "stage_select", transport.enter_count, transport.load_error, RULES.STAGE_COUNT if transport.dev_mode else transport.adventure_unlocked, transport.adventure_unlocked) # T2-D1b: clears stay real.
	var client_id: int = transport.remote_id if transport.role == "host" else _local_id()
	stage_select_screen.call("set_participants", transport.player_names.get(1, ""), transport.lobby.get(1, false), transport.player_names.get(client_id, ""), transport.lobby.get(client_id, false))
	if transport.phase in ["stage_select", "select_loading", "fade_in", "stage_fade_out"]:
		mode_screen.call("refresh", transport.role == "host", transport.phase == "stage_select")
		# Developer mode opens every Stage (user decision 2026-10-09).
		adventure_select.call("refresh", transport.role == "host", transport.selected_stage, transport.phase == "stage_select", ADVENTURE_RULES.STAGE_COUNT if transport.dev_mode else transport.adventure_unlocked, transport.load_error, transport.adventure_world, transport.adventure_unlocked) # D1: clears stay real.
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
	var line: String = _plain(text)
	if line.is_empty() or (not _lines.is_empty() and _lines[-1] == line):
		return # Said by the status chip already, or the same line again (UI list 13).
	_lines.append(line)
	if _lines.size() > 3:
		_lines.remove_at(0)
	log_label.text = "\n".join(_lines)


## Lobby log in plain words (UX 2026-10-17): the Transport's messages keep
## their technical form for the logs; only what the screen shows changes.
func _plain(text: String) -> String:
	if text.begins_with("호스트: UDP") or text in ["호스트 종료", "연결 취소/해제"]:
		return "" # The status chip says it (UI list 13: no "호스트 종료" left behind).
	if text.begins_with("참가: "):
		return "%s 방에 연결하는 중이에요." % text.trim_prefix("참가: ").get_slice(":", 0)
	if text.begins_with("참가자 연결 성공"):
		return "친구가 들어왔어요."
	if text == "호스트 연결 성공":
		return "방에 들어왔어요."
	if text.begins_with("참가자 연결 해제"):
		return "친구가 나갔어요. 다시 기다리는 중이에요."
	if text.begins_with("생성 실패"):
		return "방을 만들지 못했어요. 이 PC에 이미 열린 방이 있는지 확인해 주세요."
	if text.begins_with("연결 확인 →"):
		return "연결 확인을 보냈어요."
	if text.begins_with("연결 확인 ←"):
		return "친구가 연결 확인을 보냈어요."
	if text.begins_with("응답 ←"):
		var found: RegExMatch = RegEx.create_from_string("(\\d+) ms").search(text)
		return "연결 좋아요 · 응답 %s ms" % found.get_string(1) if found != null else "연결 좋아요."
	if text == "연결 확인 시간 초과":
		return "친구의 응답이 없어요. 연결을 확인해 주세요."
	return text


## This PC's addresses on private networks (shown so a friend can join; UX
## 2026-10-17). Several (VPN, virtual adapters) are all listed, none is
## singled out as "the" address (Codex review UX-1).
func _local_ips() -> PackedStringArray:
	var found: PackedStringArray = PackedStringArray()
	for address: String in IP.get_local_addresses():
		var private: bool = address.begins_with("192.168.") or address.begins_with("10.")
		if address.begins_with("172."):
			var second: int = int(address.get_slice(".", 1))
			private = second >= 16 and second <= 31
		if private and not found.has(address):
			found.append(address)
	return found


func _local_ip() -> String:
	var found: PackedStringArray = _local_ips()
	return " / ".join(found)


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
			return # Entry or zone fade, adventure and puzzle alike: ESC does nothing (user report 2026-10-19); the Host timeout still aborts a stuck load.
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
		get_node("/root/GameAudio").request_music(&"menu")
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
		get_node("/root/GameAudio").request_music(&"menu")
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
