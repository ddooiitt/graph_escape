extends Control
## Multiplayer mode window shown after the Lobby. The Host decides; the Client
## only sees the choice: Adventure or the multiplayer puzzle mode (MPZ-0).
## Mouse only (user decision 2026-10-08): no keys, no button focus.

signal mode_requested(mode: String)
signal lobby_requested
signal disconnect_requested

const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
var adventure_button: Button
var puzzle_button: Button
var back_button: Button
var close_button: Button
var notice: Label
var _host: bool = false
var _active: bool = false


func _ready() -> void:
	theme = WARM_THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(620, 0)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	var title: Label = Label.new()
	title.text = "멀티플레이 · 모드 선택"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	box.add_child(title)
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(notice)
	adventure_button = _button(box, "모험 모드", func() -> void: mode_requested.emit("adventure"))
	adventure_button.theme_type_variation = &"CoralButton"
	adventure_button.custom_minimum_size.y = 72
	adventure_button.add_theme_font_size_override("font_size", 26)
	puzzle_button = _button(box, "퍼즐 모드", func() -> void: mode_requested.emit("puzzle"))
	puzzle_button.theme_type_variation = &"PrimaryButton"
	puzzle_button.custom_minimum_size.y = 72
	puzzle_button.add_theme_font_size_override("font_size", 26)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	box.add_child(actions)
	back_button = _button(actions, "로비로", func() -> void: lobby_requested.emit())
	close_button = _corner_button(box, "연결 해제", func() -> void: disconnect_requested.emit())
	for button: Button in [adventure_button, puzzle_button, back_button, close_button]:
		button.focus_mode = Control.FOCUS_NONE
	refresh(false, false)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(160, 48)
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func refresh(is_host: bool, active: bool) -> void:
	_host = is_host
	_active = active
	adventure_button.disabled = not (active and is_host)
	puzzle_button.disabled = not (active and is_host)
	back_button.disabled = not active
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	notice.text = "클릭으로 모드를 고르세요. 모드와 맵은 호스트가 정합니다." if is_host else "호스트가 모드를 고르는 중입니다."


## Nothing takes keyboard focus here (mouse only); clear any leftover focus.
func focus_default() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()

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
