extends Control
## Multiplayer mode window shown after the Lobby. The Host decides; the Client
## only sees the choice: Adventure or the multiplayer puzzle mode (MPZ-0).
## Mouse only (user decision 2026-10-08): no keys, no button focus.

signal mode_requested(mode: String)
signal lobby_requested
signal disconnect_requested

const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S13).
var adventure_button: Button
var puzzle_button: Button
var back_button: Button
var close_button: Button
var notice: Label
var _host: bool = false
var _active: bool = false


func _ready() -> void:
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(960, 0)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	margin.add_child(box)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	head.add_child(UI.icon_rect("people", 40))
	var title: Label = Label.new()
	title.text = "무엇을 할까요?"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", UI.FONT_TITLE)
	head.add_child(title)
	var host_chip: PanelContainer = UI.chip("호스트가 골라요", Color.WHITE, UI.NAVY, "person")
	host_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(host_chip)
	var cards: HBoxContainer = HBoxContainer.new()
	cards.add_theme_constant_override("separation", 32)
	box.add_child(cards)
	# Puzzle first, then Adventure (user request 2026-10-17).
	puzzle_button = _button(cards, "퍼즐 모드", func() -> void: mode_requested.emit("puzzle"))
	_mode_card(puzzle_button, "graph", "각자 색 그래프로\n함께 탈출해요")
	adventure_button = _button(cards, "모험 모드", func() -> void: mode_requested.emit("adventure"))
	_mode_card(adventure_button, "flag", "맵을 함께 다니며\n서로를 지켜 줘요")
	notice = Label.new()
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.theme_type_variation = &"SubLabel"
	box.add_child(notice)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 16)
	box.add_child(actions)
	back_button = _button(actions, "로비로", func() -> void: lobby_requested.emit())
	back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	back_button.custom_minimum_size = Vector2(200, 60)
	UI.add_button_icon(back_button, "back", 28)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	actions.add_child(spacer)
	close_button = _corner_button(actions, "연결 해제", func() -> void: disconnect_requested.emit())
	for button: Button in [adventure_button, puzzle_button, back_button, close_button]:
		button.focus_mode = Control.FOCUS_NONE
	refresh(false, false)


## Mode as a card (S13): the button text is drawn by the card labels.
func _mode_card(button: Button, icon_name: String, line: String) -> void:
	var heading: String = button.text
	button.theme_type_variation = &"CardButton"
	button.custom_minimum_size = Vector2(0, 250)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(state, Color(0, 0, 0, 0))
	button.tooltip_text = heading
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "CardContent"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 10)
	button.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 30
	box.offset_top = 26
	box.offset_right = -30
	box.offset_bottom = -30
	var icon: TextureRect = UI.icon_rect(icon_name, 64)
	icon.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	box.add_child(icon)
	var name_label: Label = Label.new()
	name_label.text = heading
	name_label.add_theme_font_size_override("font_size", 32)
	box.add_child(name_label)
	var info: Label = Label.new()
	info.text = line
	info.theme_type_variation = &"SubLabel"
	info.add_theme_font_size_override("font_size", 22)
	box.add_child(info)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(160, 60)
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
	notice.text = "카드를 클릭해 모드를 고르세요. 모드와 맵은 호스트가 정해요." if is_host else "호스트가 모드를 고르고 있어요… (카드는 보기만 해요)"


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
	button.custom_minimum_size = Vector2(150, 52)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	row.add_child(button)
	return button
