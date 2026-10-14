extends Control
## Adventure Stage Select (World 1). The Host chooses and enters; the Client
## sees the same Host-confirmed selection and lock state.
## Mouse only (user decision 2026-10-08): the Host drags the card strip
## sideways; on release the nearest card snaps to the center and becomes the
## selection. Clicking a card selects it too. No keyboard, no button focus.

signal selection_requested(stage: int)
signal enter_requested
signal mode_requested(mode: String)
signal disconnect_requested
signal dev_mode_requested(on: bool)

const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const CARD_SIZE: Vector2 = Vector2(300, 220)
const CARD_GAP: float = 40.0
const CLICK_SLOP: float = 8.0 # Less movement than this is a click, not a drag.
var cards: Dictionary[int, PanelContainer] = {}
var card_labels: Dictionary[int, Label] = {}
var card_states: Dictionary[int, Label] = {}
var strip_view: Control # Clipped window the cards slide in.
var enter_button: Button
var mode_button: Button
var close_button: Button
var dev_toggle: CheckButton
var notice: Label
var selected: int = 1
var unlocked: int = 1
var scroll: float = 0.0 # Strip offset in px; card n is centered at (n-1)*step.
var dragging: bool = false
var _drag_start_x: float = 0.0
var _drag_start_scroll: float = 0.0
var _host: bool = false
var _active: bool = false
var title: Label # "월드 N" follows the selected Stage.


func _ready() -> void:
	theme = WARM_THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(980, 0)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	title = Label.new()
	title.text = "모험 모드 · 월드 1 스테이지 선택"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	strip_view = Control.new()
	strip_view.custom_minimum_size = Vector2(940, CARD_SIZE.y + 20)
	strip_view.clip_contents = true
	strip_view.mouse_filter = Control.MOUSE_FILTER_STOP
	strip_view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	strip_view.gui_input.connect(_strip_input)
	strip_view.resized.connect(_layout_cards)
	box.add_child(strip_view)
	for stage: int in range(1, RULES.STAGE_COUNT + 1):
		var card: PanelContainer = PanelContainer.new()
		card.size = CARD_SIZE
		card.pivot_offset = CARD_SIZE * 0.5
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE # The strip handles the mouse.
		strip_view.add_child(card)
		cards[stage] = card
		var content: VBoxContainer = VBoxContainer.new()
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 10)
		content.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card.add_child(content)
		var label: Label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 30)
		content.add_child(label)
		card_labels[stage] = label
		var zones: Label = Label.new()
		zones.text = "%s ~ %s%s" % [RULES.zone_ids(stage)[0], RULES.zone_ids(stage)[-1], " · 보스" if RULES.is_boss_stage(stage) else ""]
		zones.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		zones.add_theme_font_size_override("font_size", 18)
		content.add_child(zones)
		var state: Label = Label.new()
		state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		state.add_theme_font_size_override("font_size", 17)
		content.add_child(state)
		card_states[stage] = state
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(notice)
	enter_button = _button(box, "입장", func() -> void: enter_requested.emit())
	enter_button.theme_type_variation = &"CoralButton"
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	box.add_child(actions)
	mode_button = _button(actions, "모드 선택으로", func() -> void: mode_requested.emit(""))
	# Developer mode: Host only, mouse (user decision 2026-10-09).
	dev_toggle = CheckButton.new()
	dev_toggle.text = "개발자 모드 (피격 무적)"
	dev_toggle.focus_mode = Control.FOCUS_NONE
	dev_toggle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dev_toggle.alignment = HORIZONTAL_ALIGNMENT_RIGHT
	dev_toggle.toggled.connect(func(on: bool) -> void: dev_mode_requested.emit(on))
	actions.add_child(dev_toggle)
	close_button = _corner_button(box, "연결 해제", func() -> void: disconnect_requested.emit())
	refresh(false, 1, false, 1)
	visibility_changed.connect(_snap) # Shown again: start on the selection, no slide.
	_snap()


func _snap() -> void:
	dragging = false
	scroll = _target_scroll()
	_layout_cards()


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(140, 48)
	button.focus_mode = Control.FOCUS_NONE # Mouse only.
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func refresh(is_host: bool, stage: int, active: bool, unlocked_stage: int, error: String = "") -> void:
	_host = is_host
	_active = active
	selected = stage
	unlocked = unlocked_stage
	title.text = "모험 모드 · 월드 %d 스테이지 선택" % RULES.world_of(stage) # World 2 from Stage 4 (W2-0).
	if not is_visible_in_tree():
		_snap() # Hidden: no slide to watch later.
	for value: int in cards:
		var locked: bool = value > unlocked
		card_labels[value].text = "스테이지 %d" % value
		card_states[value].text = "잠김" if locked else ("열림" if RULES.has_content(value) else "열림 · 준비 중")
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("e6dccb") if locked else Color("f8ead5")
		style.border_color = Color("e2725b") if value == selected else Color("21384f")
		style.set_border_width_all(4 if value == selected else 2)
		style.set_corner_radius_all(10)
		cards[value].add_theme_stylebox_override("panel", style)
	var host_active: bool = active and is_host
	strip_view.mouse_default_cursor_shape = Control.CURSOR_DRAG if host_active else Control.CURSOR_ARROW
	enter_button.disabled = not host_active or not can_enter(selected)
	mode_button.disabled = not host_active
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	if not is_host:
		notice.text = "호스트가 스테이지를 고르는 중입니다."
	elif selected > unlocked:
		notice.text = "잠긴 스테이지입니다. 앞 스테이지를 클리어하면 열립니다."
	elif not RULES.has_content(selected):
		notice.text = "아직 준비 중인 스테이지입니다."
	else:
		notice.text = "카드를 끌어서 고르고 입장을 누르세요."
	if not error.is_empty():
		notice.text = error


func show_dev_mode(on: bool, is_host: bool) -> void:
	dev_toggle.set_pressed_no_signal(on)
	dev_toggle.disabled = not is_host


func can_enter(stage: int) -> bool:
	return RULES.valid_stage(stage) and stage <= unlocked and RULES.has_content(stage)


## Nothing takes keyboard focus here (mouse only); clear any leftover focus.
func focus_default() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()


func _step() -> float:
	return CARD_SIZE.x + CARD_GAP


func _target_scroll() -> float:
	return (selected - 1) * _step()


## Host drag: the strip follows the mouse; release snaps to the nearest card,
## a click (no real movement) selects the card under the pointer.
func _strip_input(event: InputEvent) -> void:
	if not _active or not _host:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			_drag_start_x = event.position.x
			_drag_start_scroll = scroll
		elif dragging:
			dragging = false
			var moved: float = event.position.x - _drag_start_x
			var stage: int = _card_at(event.position.x) if absf(moved) < CLICK_SLOP else roundi(scroll / _step()) + 1
			stage = clampi(stage, 1, RULES.STAGE_COUNT)
			if stage != selected:
				selection_requested.emit(stage)
		accept_event()
	elif event is InputEventMouseMotion and dragging:
		var max_scroll: float = (RULES.STAGE_COUNT - 1) * _step()
		scroll = clampf(_drag_start_scroll - (event.position.x - _drag_start_x), -CARD_SIZE.x * 0.4, max_scroll + CARD_SIZE.x * 0.4)
		_layout_cards()
		accept_event()


## Stage of the card under this x in the strip (the strip is centered).
func _card_at(x: float) -> int:
	return roundi((x - strip_view.size.x * 0.5 + scroll) / _step()) + 1


func _process(delta: float) -> void:
	if not is_visible_in_tree() or dragging:
		return
	var target: float = _target_scroll()
	if not is_equal_approx(scroll, target):
		scroll = lerpf(scroll, target, 1.0 - exp(-delta * 14.0))
		if absf(scroll - target) < 0.5:
			scroll = target
		_layout_cards()


## Cards sit on one row; the centered one is full size, the others smaller.
func _layout_cards() -> void:
	if strip_view == null:
		return
	var middle: float = strip_view.size.x * 0.5 if strip_view.size.x > 0.0 else strip_view.custom_minimum_size.x * 0.5
	for stage: int in cards:
		var card: PanelContainer = cards[stage]
		var x: float = middle + (stage - 1) * _step() - scroll
		var distance: float = clampf(absf(x - middle) / _step(), 0.0, 1.0)
		card.position = Vector2(x - CARD_SIZE.x * 0.5, 10)
		card.scale = Vector2.ONE * lerpf(1.0, 0.86, distance)
		card.modulate.a = lerpf(1.0, 0.7, distance)


## Leaving the room is a small corner action, never the default focus.
func _corner_button(parent: Node, text: String, action: Callable) -> Button:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	parent.add_child(row)
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(96, 32)
	button.add_theme_font_size_override("font_size", 14)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	row.add_child(button)
	return button
