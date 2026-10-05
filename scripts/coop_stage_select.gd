extends Control

signal selection_requested(stage: int)
signal enter_requested
signal disconnect_requested
signal ping_requested
signal lobby_requested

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
var _motion: Tween
var _active: bool = false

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
	title.text = "ONLINE CO-OP / STAGE SELECT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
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
	label.text = "STAGE 1"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 28)
	content.add_child(label)
	labels.append(label)
	var preview: Control = preload("res://scripts/coop_stage_preview.gd").new() as Control
	preview.custom_minimum_size = Vector2(0, 220)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(preview)
	var detail: Label = Label.new()
	detail.text = "TEAM COIN 3 · SHARED EXIT 1"
	detail.add_theme_font_size_override("font_size", 16)
	content.add_child(detail)
	carousel.resized.connect(func() -> void: _layout_cards(false))
	# Preserve signal fields for callers; there is one real playable Stage.
	left_button = Button.new()
	right_button = Button.new()
	left_button.hide()
	right_button.hide()
	box.add_child(left_button)
	box.add_child(right_button)
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(notice)
	enter_button = _button(box, "PLAY", func() -> void: enter_requested.emit())
	enter_button.theme_type_variation = &"CoralButton"
	var actions: HBoxContainer = HBoxContainer.new()
	box.add_child(actions)
	_button(actions, "BACK", func() -> void: lobby_requested.emit())
	ping_button = _button(actions, "PING", func() -> void: ping_requested.emit())
	close_button = _button(actions, "연결 해제", func() -> void: disconnect_requested.emit())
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

func refresh(is_host: bool, stage: int, active: bool, _presses: int, error: String = "") -> void:
	var moved: bool = selected != stage
	selected = stage
	_active = active
	stage_label = labels[0]
	if moved:
		_layout_cards(is_visible_in_tree())
	left_button.disabled = true
	right_button.disabled = true
	enter_button.disabled = not is_host or not active or selected != 1
	ping_button.disabled = not active
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	notice.text = "READY · P1 / P2" if is_host else "READY · Host 시작 대기"
	if selected != 1:
		notice.text = "이 Stage는 사용할 수 없습니다."
	if not error.is_empty():
		notice.text = error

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
	elif event.keycode == KEY_ESCAPE:
		lobby_requested.emit()
