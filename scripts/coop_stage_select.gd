extends Control

const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S15).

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
var prev_card: Button # Side mini cards: the Stage before / after (UX-3 2026-10-18).
var next_card: Button
var _titles: Dictionary[int, String] = {}

func _ready() -> void:
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	# Header back = 모드 선택으로 (Host only, user feedback 2026-10-16).
	mode_button = UI.header(self, "멀티 퍼즐", "함께 풀 스테이지를 골라요", func() -> void: mode_requested.emit(""))
	mode_button.tooltip_text = "모드 선택으로 (Esc)"
	var host_chip: PanelContainer = UI.chip("호스트만 고를 수 있어요", Color.WHITE, UI.NAVY, "person")
	host_chip.name = "HostOnly"
	add_child(host_chip)
	host_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	host_chip.offset_right = -64
	host_chip.offset_top = 58
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 20
	center.offset_bottom = -60
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	select_panel = panel
	panel.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 18)
	panel.add_child(box)
	var stage_row: HBoxContainer = HBoxContainer.new()
	stage_row.add_theme_constant_override("separation", 20)
	box.add_child(stage_row)
	left_button = _arrow_button(stage_row, "arrow_left", func() -> void: selection_requested.emit(selected - 1))
	prev_card = _mini_card(stage_row, -1)
	carousel = Control.new()
	carousel.custom_minimum_size = Vector2(760, 300)
	carousel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carousel.clip_contents = true
	stage_row.add_child(carousel)
	var card: PanelContainer = PanelContainer.new()
	card.size = Vector2(720, 280)
	carousel.add_child(card)
	cards.append(card)
	var content: VBoxContainer = VBoxContainer.new()
	content.add_theme_constant_override("separation", 10)
	card.add_child(content)
	var label: Label = Label.new()
	label.text = "스테이지 1"
	label.add_theme_font_size_override("font_size", 34)
	content.add_child(label)
	labels.append(label)
	preview = preload("res://scripts/coop_stage_preview.gd").new() as Control
	preview.custom_minimum_size = Vector2(0, 220)
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(preview)
	detail = Label.new()
	detail.add_theme_font_size_override("font_size", 20)
	detail.add_theme_color_override("font_color", UI.TEXT_SUB)
	content.add_child(detail)
	carousel.resized.connect(func() -> void: _layout_cards(false))
	next_card = _mini_card(stage_row, 1)
	right_button = _arrow_button(stage_row, "arrow_right", func() -> void: selection_requested.emit(selected + 1))
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.theme_type_variation = &"SubLabel"
	box.add_child(notice)
	# The Host action loads the shared Stage into EDIT, not PLAY.
	# Host confirms, a Client requests (same signals).
	enter_button = _button(box, "편집 시작", func() -> void: enter_requested.emit())
	enter_button.theme_type_variation = &"CoralButton"
	enter_button.custom_minimum_size = Vector2(400, 80)
	enter_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	enter_button.add_theme_font_size_override("font_size", 30)
	UI.add_button_icon(enter_button, "arrow_right", 32)
	# Bottom-left: who is in the room, then the keys.
	var participants: HBoxContainer = HBoxContainer.new()
	participants.add_theme_constant_override("separation", 14)
	add_child(participants)
	participants.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	participants.grow_vertical = Control.GROW_DIRECTION_BEGIN
	participants.offset_left = 64
	participants.offset_bottom = -100
	for slot: int in [1, 2]:
		var chip: PanelContainer = PanelContainer.new()
		participants.add_child(chip)
		participant_rows[slot] = chip
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		chip.add_child(row)
		var marker: ColorRect = ColorRect.new()
		marker.custom_minimum_size = Vector2(16, 16)
		marker.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		marker.color = PALETTE.owner_color(slot)
		row.add_child(marker)
		var name_label: Label = Label.new()
		name_label.add_theme_font_size_override("font_size", 20)
		row.add_child(name_label)
		participant_labels[slot] = name_label
	set_participants("", false, "", false)
	UI.bottom_hints(self, [[["←", "→"], "고르기"], [["Enter"], "편집 시작"], [["Esc"], "모드 창"]])
	# Bottom-right: room actions and developer mode (mouse).
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	add_child(actions)
	actions.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	actions.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	actions.grow_vertical = Control.GROW_DIRECTION_BEGIN
	actions.offset_right = -64
	actions.offset_bottom = -40
	# Developer mode here too (Host only), like the Adventure Stage Select.
	dev_toggle = CheckButton.new()
	dev_toggle.text = "개발자 모드 (모든 스테이지)"
	dev_toggle.focus_mode = Control.FOCUS_NONE
	dev_toggle.add_theme_font_size_override("font_size", 20)
	UI.flat_check(dev_toggle)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		dev_toggle.add_theme_color_override(state, UI.TEXT_SUB)
	dev_toggle.toggled.connect(func(on: bool) -> void: dev_mode_requested.emit(on))
	actions.add_child(dev_toggle)
	_button(actions, "로비로", func() -> void: lobby_requested.emit())
	ping_button = _button(actions, "연결 확인", func() -> void: ping_requested.emit())
	close_button = _button(actions, "연결 해제", func() -> void: disconnect_requested.emit())
	refresh(false, 1, false, 0)
	resized.connect(_resize_select)
	_resize_select()
	_layout_cards.call_deferred(false)
	visibility_changed.connect(func() -> void:
		if is_visible_in_tree():
			_layout_cards.call_deferred(false)
	)


## A small card for the neighbouring Stage; clicking it is the same as its arrow.
func _mini_card(parent: Node, step: int) -> Button:
	var card: Button = Button.new()
	card.name = "PrevCard" if step < 0 else "NextCard"
	card.theme_type_variation = &"CardButton"
	card.custom_minimum_size = Vector2(230, 120)
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.focus_mode = Control.FOCUS_NONE
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card.add_theme_font_size_override("font_size", 22)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBoxFlat = UI.padded(UI.flat(UI.SURFACE if state != "hover" else UI.SURFACE_2, UI.NAVY, 3, 7, 11), 18, 12)
		card.add_theme_stylebox_override(state, style)
	card.add_theme_color_override("font_disabled_color", UI.TEXT_SUB)
	card.pressed.connect(func() -> void: selection_requested.emit(selected + step))
	parent.add_child(card)
	return card


## Stage title for a mini card, read once from its scene's data (cached).
func _stage_title(stage: int) -> String:
	if not _titles.has(stage):
		var title: String = ""
		var packed: PackedScene = load(RULES.stage_path(stage)) as PackedScene
		if packed != null:
			var scene: Node = packed.instantiate()
			var grid: Node = scene.get_node_or_null("WorldView/Viewport/World/CoordinateGrid")
			var data: StageData = grid.get("data") as StageData if grid != null else null
			title = data.stage_title if data != null else ""
			scene.free()
		_titles[stage] = title
	return _titles[stage]


func _paint_mini_cards() -> void:
	for entry: Array in [[prev_card, selected - 1, left_button], [next_card, selected + 1, right_button]]:
		var card: Button = entry[0]
		var stage: int = entry[1]
		card.visible = RULES.valid_stage(stage)
		if not card.visible:
			continue
		card.text = "스테이지 %d\n%s" % [stage, _stage_title(stage)]
		card.disabled = (entry[2] as Button).disabled # Same rule as the arrow beside it.


func _arrow_button(parent: Node, icon_name: String, action: Callable) -> Button:
	var button: Button = UI.icon_button(icon_name, Vector2(62, 74))
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _resize_select() -> void:
	select_panel.custom_minimum_size.x = clampf(size.x * 0.86, 1300, 1700) # Room for the side mini cards (UX-3).
	carousel.custom_minimum_size = Vector2(0, clampf(size.y * 0.52, 380, 520))


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(130, 56)
	button.add_theme_font_size_override("font_size", 22)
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
	labels[0].text = "스테이지 %d · %s%s" % [selected, data.stage_title if data != null else "", "  (잠김)" if locked else ""]
	labels[0].add_theme_color_override("font_color", UI.DISABLED_TEXT if locked else UI.NAVY)
	detail.text = "그래프 각자 %d개 · 코인 %d (각자 자기 색) · 출구 2 (각자) · 아이템 %d" % [data.max_graph_count if data != null else 1, preview.call("count_kind", ["coin"] as Array[String]), preview.call("count_kind", ["differentiate", "integrate", "gravity"] as Array[String])]
	left_button.disabled = not active or not RULES.valid_stage(selected - 1)
	right_button.disabled = not active or not RULES.valid_stage(selected + 1)
	enter_button.disabled = not active or not RULES.valid_stage(selected) or locked
	_paint_mini_cards()
	ping_button.disabled = not active
	mode_button.disabled = not (active and is_host)
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	notice.text = "←/→ 스테이지 선택 · Enter / Space로 두 사람 모두 편집 시작" if is_host else "호스트가 스테이지를 고르고 있어요"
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
		var style: StyleBoxFlat = UI.padded(UI.flat(Color.WHITE, PALETTE.owner_color(slot), 4, 4, 20), 16, 6)
		participant_rows[slot].add_theme_stylebox_override("panel", style)


func _layout_cards(_animate: bool) -> void:
	var card: PanelContainer = cards[0]
	card.size = Vector2(carousel.size.x - 8, carousel.size.y - 8)
	card.position = Vector2(4, 4)
	# The shown Stage is the chosen card: white, yellow ring (S15).
	card.add_theme_stylebox_override("panel", UI.padded(UI.flat(Color.WHITE, UI.YELLOW, 5, 10, 13), 28, 22))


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
