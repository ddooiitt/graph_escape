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
var _motion: Tween
var _active: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(660, 400)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	margin.add_child(box)
	var title: Label = Label.new()
	title.text = "ONLINE CO-OP / STAGE SELECT"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	carousel = Control.new()
	carousel.custom_minimum_size = Vector2(612, 260)
	carousel.clip_contents = true
	box.add_child(carousel)
	for index: int in range(2): # UI placeholders, not an approved map count.
		var card: PanelContainer = PanelContainer.new()
		card.size = Vector2(360, 240)
		card.pivot_offset = card.size / 2.0
		carousel.add_child(card)
		cards.append(card)
		var label: Label = Label.new()
		label.text = "STAGE %d" % (index + 1)
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 52)
		card.add_child(label)
		labels.append(label)
	carousel.resized.connect(func() -> void: _layout_cards(false))
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	left_button = _button(row, "<", func() -> void: selection_requested.emit(maxi(1, selected - 1)))
	right_button = _button(row, ">", func() -> void: selection_requested.emit(mini(2, selected + 1)))
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(notice)
	enter_button = _button(box, "ENTER", func() -> void: enter_requested.emit())
	var actions: HBoxContainer = HBoxContainer.new()
	box.add_child(actions)
	ping_button = _button(actions, "PING", func() -> void: ping_requested.emit())
	close_button = _button(actions, "연결 해제", func() -> void: disconnect_requested.emit())
	refresh(false, 1, false, 0)
	_layout_cards.call_deferred(false)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_layout_cards.call_deferred(false)
	)

func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(120, 48)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func refresh(is_host: bool, stage: int, active: bool, presses: int, error: String = "") -> void:
	var moved: bool = selected != stage
	selected = stage
	_active = active
	stage_label = labels[selected - 1]
	if moved:
		_layout_cards(is_visible_in_tree())
	left_button.disabled = not is_host or not active or selected == 1
	right_button.disabled = not is_host or not active or selected == 2
	enter_button.disabled = not is_host or not active or selected != 1
	ping_button.disabled = not active
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	notice.text = "Host: ← / → 선택 · Enter / Space 확인 · ESC Lobby"
	if selected == 2:
		notice.text = "STAGE 2 · 미구현 placeholder (진입 불가)"
	elif presses > 0:
		notice.text = "Co-op 테스트 Stage 1 · EDIT UI 확인"
	if not error.is_empty():
		notice.text = error

func _layout_cards(animate: bool) -> void:
	if _motion != null:
		_motion.kill()
	if animate:
		_motion = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	for index: int in range(cards.size()):
		var card: PanelContainer = cards[index]
		var position_target: Vector2 = Vector2(carousel.size.x / 2.0 + (index + 1 - selected) * 400.0 - 180.0, 10.0)
		var scale_target: Vector2 = Vector2.ONE if index + 1 == selected else Vector2(0.82, 0.82)
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("142a3a") if index + 1 == selected else Color("0c1928")
		style.border_color = Color("68dbc3") if index + 1 == selected else Color("304654")
		style.set_border_width_all(3 if index + 1 == selected else 1)
		style.set_corner_radius_all(18)
		card.add_theme_stylebox_override("panel", style)
		if animate:
			_motion.tween_property(card, "position", position_target, 0.24)
			_motion.tween_property(card, "scale", scale_target, 0.24)
		else:
			card.position = position_target
			card.scale = scale_target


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
