extends Control
## Adventure Stage Select (World 1). The Host chooses and enters; the Client
## sees the same Host-confirmed selection and lock state.

signal selection_requested(stage: int)
signal enter_requested
signal mode_requested(mode: String)
signal disconnect_requested

const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
var cards: Dictionary[int, PanelContainer] = {}
var card_labels: Dictionary[int, Label] = {}
var card_states: Dictionary[int, Label] = {}
var left_button: Button
var right_button: Button
var enter_button: Button
var mode_button: Button
var close_button: Button
var notice: Label
var selected: int = 1
var unlocked: int = 1
var _host: bool = false
var _active: bool = false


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
	var title: Label = Label.new()
	title.text = "모험 모드 · WORLD 1 스테이지 선택"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	box.add_child(row)
	for stage: int in range(1, RULES.STAGE_COUNT + 1):
		var card: PanelContainer = PanelContainer.new()
		card.custom_minimum_size = Vector2(290, 220)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(card)
		cards[stage] = card
		var content: VBoxContainer = VBoxContainer.new()
		content.alignment = BoxContainer.ALIGNMENT_CENTER
		content.add_theme_constant_override("separation", 10)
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
	var navigation: HBoxContainer = HBoxContainer.new()
	navigation.add_theme_constant_override("separation", 16)
	box.add_child(navigation)
	left_button = _button(navigation, "← 이전", func() -> void: selection_requested.emit(selected - 1))
	enter_button = _button(navigation, "입장", func() -> void: enter_requested.emit())
	enter_button.theme_type_variation = &"CoralButton"
	enter_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_button = _button(navigation, "다음 →", func() -> void: selection_requested.emit(selected + 1))
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	box.add_child(actions)
	mode_button = _button(actions, "모드 선택으로", func() -> void: mode_requested.emit(""))
	close_button = _corner_button(box, "연결 해제", func() -> void: disconnect_requested.emit())
	refresh(false, 1, false, 1)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(140, 48)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func refresh(is_host: bool, stage: int, active: bool, unlocked_stage: int, error: String = "") -> void:
	_host = is_host
	_active = active
	selected = stage
	unlocked = unlocked_stage
	for value: int in cards:
		var locked: bool = value > unlocked
		card_labels[value].text = "STAGE %d" % value
		card_states[value].text = "잠김" if locked else ("열림" if RULES.has_content(value) else "열림 · 준비 중")
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("e6dccb") if locked else Color("f8ead5")
		style.border_color = Color("e2725b") if value == selected else Color("21384f")
		style.set_border_width_all(4 if value == selected else 2)
		style.set_corner_radius_all(10)
		cards[value].add_theme_stylebox_override("panel", style)
	var host_active: bool = active and is_host
	left_button.disabled = not host_active or not RULES.valid_stage(selected - 1)
	right_button.disabled = not host_active or not RULES.valid_stage(selected + 1)
	enter_button.disabled = not host_active or not can_enter(selected)
	mode_button.disabled = not host_active
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	if not is_host:
		notice.text = "Host가 스테이지를 고르는 중입니다."
	elif selected > unlocked:
		notice.text = "잠긴 스테이지입니다. 앞 스테이지를 클리어하면 열립니다."
	elif not RULES.has_content(selected):
		notice.text = "아직 준비 중인 스테이지입니다."
	else:
		notice.text = "←/→ 선택 · Enter 입장 · ESC 모드 선택으로"
	if not error.is_empty():
		notice.text = error


func can_enter(stage: int) -> bool:
	return RULES.valid_stage(stage) and stage <= unlocked and RULES.has_content(stage)


func focus_default() -> void:
	if _host:
		(enter_button if not enter_button.disabled else mode_button).grab_focus()
	else:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused != null:
			focused.release_focus() # Client: nothing to choose, no accidental leave.

## Leaving the room is a small corner action, never the default focus.
func _corner_button(parent: Node, text: String, action: Callable) -> Button:
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_END
	parent.add_child(row)
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(96, 32)
	button.add_theme_font_size_override("font_size", 14)
	button.pressed.connect(action)
	row.add_child(button)
	return button



func _input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not _active or not _host or not event is InputEventKey or not event.pressed:
		return
	if event.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_ESCAPE]:
		return
	if event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused is Button and focused != enter_button and is_ancestor_of(focused):
			return # Let the focused button (모드 선택으로 / 방 종료 …) act natively.
	get_viewport().set_input_as_handled() # Before native Button focus handling.
	if event.echo:
		return
	if event.keycode == KEY_LEFT and not left_button.disabled:
		left_button.pressed.emit()
	elif event.keycode == KEY_RIGHT and not right_button.disabled:
		right_button.pressed.emit()
	elif event.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] and not enter_button.disabled:
		enter_requested.emit()
	elif event.keycode == KEY_ESCAPE:
		mode_requested.emit("")
