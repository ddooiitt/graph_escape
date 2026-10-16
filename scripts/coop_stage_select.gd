extends Control

const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")

signal selection_requested(stage: int)
signal enter_requested
signal disconnect_requested
signal ping_requested
signal lobby_requested
signal mode_requested(mode: String)
signal dev_mode_requested(on: bool)

var stage_label: Label
var notice: Label
var left_button: Button
var right_button: Button
var enter_button: Button
var close_button: Button
var ping_button: Button
var selected: int = 1
var carousel: Control
var cards: Array[PanelContainer] = []
var labels: Array[Label] = []
var select_panel: PanelContainer
var participant_labels: Dictionary[int, Label] = {}
var participant_rows: Dictionary[int, PanelContainer] = {}
var _motion: Tween
var preview: Control
var detail: Label
var _active: bool = false
var mode_button: Button
var dev_toggle: CheckButton

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	select_panel = panel
	panel.custom_minimum_size = Vector2(1000, 400)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	margin.add_child(box)
	var title: Label = Label.new()
	title.text = "멀티 퍼즐 · 스테이지 선택"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	var participants: HBoxContainer = HBoxContainer.new()
	participants.alignment = BoxContainer.ALIGNMENT_CENTER
	participants.add_theme_constant_override("separation", 12)
	box.add_child(participants)
	for slot: int in [1, 2]:
		var chip: PanelContainer = PanelContainer.new()
		participants.add_child(chip)
		participant_rows[slot] = chip
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		chip.add_child(row)
		var marker: Label = Label.new()
		marker.text = "●"
		marker.add_theme_color_override("font_color", PALETTE.owner_color(slot))
		row.add_child(marker)
		var name_label: Label = Label.new()
		name_label.add_theme_font_size_override("font_size", 17)
		row.add_child(name_label)
		participant_labels[slot] = name_label
	set_participants("", false, "", false)
	carousel = Control.new()
	carousel.custom_minimum_size = Vector2(760, 300)
	carousel.clip_contents = true
	box.add_child(carousel)
	var card: PanelContainer = PanelContainer.new()
	card.size = Vector2(720, 280)
	carousel.add_child(card)
	cards.append(card)
	var content: VBoxContainer = VBoxContainer.new()
	card.add_child(content)
	var label: Label = Label.new()
	label.text = "스테이지 1"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	content.add_child(label)
	labels.append(label)
	preview = preload("res://scripts/coop_stage_preview.gd").new() as Control
	preview.custom_minimum_size = Vector2(0, 220)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(preview)
	detail = Label.new()
	detail.add_theme_font_size_override("font_size", 16)
	content.add_child(detail)
	carousel.resized.connect(func() -> void: _layout_cards(false))
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(notice)
	# One row keeps 1280×720 inside the screen: ← Stage / EDIT 시작 / Stage →.
	# Host confirms, a Client requests (same signals).
	var navigation: HBoxContainer = HBoxContainer.new()
	navigation.alignment = BoxContainer.ALIGNMENT_CENTER
	navigation.add_theme_constant_override("separation", 16)
	box.add_child(navigation)
	left_button = _button(navigation, "← 이전", func() -> void: selection_requested.emit(selected - 1))
	# The Host action loads the shared Stage into EDIT, not PLAY.
	enter_button = _button(navigation, "편집 시작", func() -> void: enter_requested.emit())
	enter_button.theme_type_variation = &"CoralButton"
	enter_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_button = _button(navigation, "다음 →", func() -> void: selection_requested.emit(selected + 1))
	var actions: HBoxContainer = HBoxContainer.new()
	box.add_child(actions)
	mode_button = _button(actions, "모드 선택으로", func() -> void: mode_requested.emit("")) # User feedback 2026-10-16.
	_button(actions, "로비로", func() -> void: lobby_requested.emit())
	ping_button = _button(actions, "연결 확인", func() -> void: ping_requested.emit())
	close_button = _button(actions, "연결 해제", func() -> void: disconnect_requested.emit())
	# Developer mode here too (Host only), like the Adventure Stage Select.
	dev_toggle = CheckButton.new()
	dev_toggle.text = "개발자 모드 (모든 스테이지)"
	dev_toggle.focus_mode = Control.FOCUS_NONE
	dev_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dev_toggle.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dev_toggle.toggled.connect(func(on: bool) -> void: dev_mode_requested.emit(on))
	actions.add_child(dev_toggle)
	refresh(false, 1, false, 0)
	resized.connect(_resize_select)
	_resize_select()
	_layout_cards.call_deferred(false)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_layout_cards.call_deferred(false)
	)

func _resize_select() -> void:
	select_panel.custom_minimum_size.x = clampf(size.x * 0.82, 1000, 1450)
	carousel.custom_minimum_size = Vector2(0, clampf(size.y * 0.49, 350, 470))


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(120, 48)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func refresh(is_host: bool, stage: int, active: bool, _presses: int, error: String = "", unlocked: int = 1) -> void:
	var moved: bool = selected != stage
	selected = stage
	_active = active
	stage_label = labels[0]
	if moved:
		_layout_cards(is_visible_in_tree())
	var locked: bool = selected > unlocked # MPZ-2: opens when the one before is cleared.
	preview.call("load_stage", selected)
	var data: StageData = preview.get("data") as StageData
	labels[0].text = "스테이지 %d · %s%s" % [selected, data.stage_title if data != null else "", "  🔒" if locked else ""]
	detail.text = "그래프 각자 %d개 · 코인 %d (각자 자기 색) · 출구 2 (각자) · 아이템 %d" % [data.max_graph_count if data != null else 1, preview.call("count_kind", ["coin"] as Array[String]), preview.call("count_kind", ["differentiate", "integrate", "gravity"] as Array[String])]
	left_button.disabled = not active or not RULES.valid_stage(selected - 1)
	right_button.disabled = not active or not RULES.valid_stage(selected + 1)
	enter_button.disabled = not active or not RULES.valid_stage(selected) or locked
	ping_button.disabled = not active
	mode_button.disabled = not (active and is_host)
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	notice.text = "←/→ 스테이지 선택 · Enter / Space로 두 사람 모두 편집 시작" if is_host else "호스트가 스테이지를 고릅니다"
	if locked:
		notice.text = "앞 스테이지를 클리어하면 열려요"
	if not error.is_empty():
		notice.text = error

func show_dev_mode(on: bool, is_host: bool) -> void:
	dev_toggle.set_pressed_no_signal(on)
	dev_toggle.disabled = not is_host


## Display-only copy of the Lobby names/Ready flags held by the Transport.
func set_participants(host_name: String, host_ready: bool, client_name: String, client_ready: bool) -> void:
	var entries: Dictionary[int, Array] = {1: [host_name, host_ready], 2: [client_name, client_ready]}
	for slot: int in entries:
		var entry_name: String = entries[slot][0]
		var ready: bool = entries[slot][1]
		participant_labels[slot].text = "P%d %s · %s" % [slot, entry_name if not entry_name.is_empty() else "참가 대기", "준비" if ready else "준비 안 됨"]
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("fff3df")
		style.border_color = PALETTE.owner_color(slot)
		style.set_border_width_all(2)
		style.set_corner_radius_all(16)
		style.content_margin_left = 14
		style.content_margin_right = 16
		style.content_margin_top = 4
		style.content_margin_bottom = 4
		participant_rows[slot].add_theme_stylebox_override("panel", style)


func _layout_cards(_animate: bool) -> void:
	var card: PanelContainer = cards[0]
	card.size = Vector2(carousel.size.x - 8, carousel.size.y - 8)
	card.position = Vector2(4, 4)
	var style: StyleBoxFlat = get_theme_stylebox("panel", "PanelContainer").duplicate() as StyleBoxFlat
	style.bg_color = Color("f8ead5")
	style.border_color = Color("21384f")
	style.set_border_width_all(2)
	card.add_theme_stylebox_override("panel", style)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _active or not event is InputEventKey or not event.pressed:
		return
	if event.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE, KEY_A, KEY_D]:
		return
	# Consume before native Button handling, including held-key echo.
	get_viewport().set_input_as_handled()
	if event.echo:
		return
	if event.keycode == KEY_LEFT and not left_button.disabled:
		left_button.pressed.emit()
	elif event.keycode == KEY_RIGHT and not right_button.disabled:
		right_button.pressed.emit()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not enter_button.disabled:
		enter_requested.emit()
	elif event.keycode == KEY_ESCAPE and not mode_button.disabled:
		mode_requested.emit("") # Host: the mode window, not the Lobby (user report 2026-10-16).
