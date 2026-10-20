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
var number_label: Label
var state_chip: PanelContainer
var fact_values: Array[Label] = []
var strip: HBoxContainer
var _active: bool = false
var mode_button: Button
var dev_toggle: CheckButton
var cleared_below: int = 1 # T2-D1b: Stages below this are really cleared (developer mode opens more).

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
	# U2 (2026-10-20): like the SP Stage Select — the map card on the left with
	# ◀ ▶, the Stage number strip under it, an info panel with the start button
	# on the right.
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 28)
	panel.add_child(columns)
	var left: VBoxContainer = VBoxContainer.new()
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left.add_theme_constant_override("separation", 18)
	columns.add_child(left)
	var stage_row: HBoxContainer = HBoxContainer.new()
	stage_row.add_theme_constant_override("separation", 20)
	left.add_child(stage_row)
	left_button = _arrow_button(stage_row, "arrow_left", func() -> void: selection_requested.emit(selected - 1))
	carousel = Control.new()
	carousel.custom_minimum_size = Vector2(0, 300)
	carousel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carousel.clip_contents = true
	stage_row.add_child(carousel)
	var card: PanelContainer = PanelContainer.new()
	card.size = Vector2(720, 280)
	carousel.add_child(card)
	cards.append(card)
	preview = preload("res://scripts/coop_stage_preview.gd").new() as Control
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(preview)
	carousel.resized.connect(func() -> void: _layout_cards(false))
	right_button = _arrow_button(stage_row, "arrow_right", func() -> void: selection_requested.emit(selected + 1))
	# Display only: which Stage of how many, and which are still locked.
	strip = HBoxContainer.new()
	strip.name = "StageStrip"
	strip.alignment = BoxContainer.ALIGNMENT_CENTER
	strip.add_theme_constant_override("separation", 12)
	strip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left.add_child(strip)
	for stage: int in range(1, RULES.STAGE_COUNT + 1):
		var cell: PanelContainer = PanelContainer.new()
		cell.custom_minimum_size = Vector2(76, 48)
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		strip.add_child(cell)
		var cell_row: HBoxContainer = HBoxContainer.new()
		cell_row.alignment = BoxContainer.ALIGNMENT_CENTER
		cell_row.add_theme_constant_override("separation", 4)
		cell.add_child(cell_row)
		var lock: TextureRect = UI.icon_rect("lock", 24, UI.DISABLED_TEXT)
		lock.name = "Lock"
		cell_row.add_child(lock)
		var check: TextureRect = UI.icon_rect("check", 24, UI.MINT_DARK) # T2-D1b: a cleared Stage.
		check.name = "Check"
		check.hide()
		cell_row.add_child(check)
		var number: Label = Label.new()
		number.name = "Number"
		number.text = "%02d" % stage
		number.add_theme_font_size_override("font_size", UI.FONT_SMALL)
		cell_row.add_child(number)
	var info: PanelContainer = PanelContainer.new()
	info.name = "InfoPanel"
	info.custom_minimum_size.x = 440
	info.add_theme_stylebox_override("panel", UI.padded(UI.panel_style(), 30, 26))
	columns.add_child(info)
	var info_box: VBoxContainer = VBoxContainer.new()
	info_box.add_theme_constant_override("separation", 12)
	info.add_child(info_box)
	number_label = Label.new()
	number_label.add_theme_color_override("font_color", UI.TITLE)
	number_label.add_theme_font_size_override("font_size", UI.FONT_BODY)
	info_box.add_child(number_label)
	var label: Label = Label.new()
	label.text = "스테이지 1"
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", 32)
	info_box.add_child(label)
	labels.append(label)
	state_chip = UI.chip("열림", UI.NAVY, UI.MINT)
	state_chip.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	info_box.add_child(state_chip)
	var facts: GridContainer = GridContainer.new()
	facts.columns = 2
	facts.add_theme_constant_override("h_separation", 22)
	facts.add_theme_constant_override("v_separation", 6)
	info_box.add_child(facts)
	for fact: String in ["그래프", "코인", "출구", "아이템"]:
		var key: Label = Label.new()
		key.text = fact
		key.add_theme_font_size_override("font_size", UI.FONT_BODY)
		facts.add_child(key)
		var value: Label = Label.new()
		value.add_theme_font_size_override("font_size", UI.FONT_BODY)
		facts.add_child(value)
		fact_values.append(value)
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info_box.add_child(spacer)
	notice = Label.new()
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.theme_type_variation = &"SubLabel"
	info_box.add_child(notice)
	# The Host action loads the shared Stage into EDIT, not PLAY.
	# Host confirms, a Client requests (same signals).
	enter_button = _button(info_box, "편집 시작", func() -> void: enter_requested.emit())
	enter_button.theme_type_variation = &"CoralButton"
	enter_button.custom_minimum_size = Vector2(0, 76)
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
	# U2: the switch on its own line above the buttons (it was cut off at 1280×720).
	var corner: VBoxContainer = VBoxContainer.new()
	corner.alignment = BoxContainer.ALIGNMENT_END
	corner.add_theme_constant_override("separation", 10)
	add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -64
	corner.offset_bottom = -40
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 14)
	# Developer mode here too (Host only), like the Adventure Stage Select.
	dev_toggle = CheckButton.new()
	dev_toggle.text = "개발자 모드 (모든 스테이지)"
	dev_toggle.focus_mode = Control.FOCUS_NONE
	dev_toggle.add_theme_font_size_override("font_size", 20)
	UI.flat_check(dev_toggle)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		dev_toggle.add_theme_color_override(state, UI.TEXT_SUB)
	dev_toggle.toggled.connect(func(on: bool) -> void: dev_mode_requested.emit(on))
	dev_toggle.size_flags_horizontal = Control.SIZE_SHRINK_END
	corner.add_child(dev_toggle)
	corner.add_child(actions)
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


func _arrow_button(parent: Node, icon_name: String, action: Callable) -> Button:
	var button: Button = UI.icon_button(icon_name, Vector2(62, 74))
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func _resize_select() -> void:
	# T1-B (user 2026-10-20): only ◀ ▶ beside the card, no side mini cards.
	select_panel.custom_minimum_size.x = clampf(size.x - 128, 1400, 1700)
	carousel.custom_minimum_size = Vector2(0, clampf(size.y * 0.5, 380, 500))


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 52)
	button.add_theme_font_size_override("font_size", 20)
	button.pressed.connect(action)
	parent.add_child(button)
	return button

func refresh(is_host: bool, stage: int, active: bool, _presses: int, error: String = "", unlocked: int = 1, cleared_stage: int = -1) -> void:
	cleared_below = unlocked if cleared_stage < 0 else cleared_stage
	var moved: bool = selected != stage
	selected = stage
	_active = active
	stage_label = labels[0]
	if moved:
		_layout_cards(is_visible_in_tree())
	var locked: bool = selected > unlocked # MPZ-2: opens when the one before is cleared.
	preview.call("load_stage", selected)
	var data: StageData = preview.get("data") as StageData
	labels[0].text = data.stage_title if data != null else "스테이지 %d" % selected
	labels[0].add_theme_color_override("font_color", UI.DISABLED_TEXT if locked else UI.NAVY)
	number_label.text = "스테이지 %d / %d" % [selected, RULES.STAGE_COUNT]
	var cleared: bool = selected < cleared_below # T2-D1b: the saved progress, even in developer mode.
	UI.set_chip_text(state_chip, "잠김" if locked else ("클리어" if cleared else "열림"))
	state_chip.add_theme_stylebox_override("panel", UI.chip_style(UI.DISABLED if locked else (UI.MINT_DARK if cleared else UI.MINT)))
	(state_chip.find_child("Text", true, false) as Label).add_theme_color_override("font_color", UI.DISABLED_TEXT if locked else (Color.WHITE if cleared else UI.NAVY))
	fact_values[0].text = "각자 %d개" % (data.max_graph_count if data != null else 1)
	fact_values[1].text = "%d (각자 자기 색)" % preview.call("count_kind", ["coin"] as Array[String])
	fact_values[2].text = "2 (각자)"
	fact_values[3].text = "%d" % preview.call("count_kind", ["differentiate", "integrate", "gravity"] as Array[String])
	_paint_strip(unlocked)
	left_button.disabled = not active or not RULES.valid_stage(selected - 1)
	right_button.disabled = not active or not RULES.valid_stage(selected + 1)
	enter_button.disabled = not active or not RULES.valid_stage(selected) or locked
	ping_button.disabled = not active
	mode_button.disabled = not (active and is_host)
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	# The keys are in the bottom hints; the panel only says what is different.
	notice.text = "" if is_host else "호스트가 스테이지를 고르고 있어요"
	if locked:
		notice.text = "앞 스테이지를 클리어하면 열려요"
	if not error.is_empty():
		notice.text = error
	notice.visible = not notice.text.is_empty()


func _paint_strip(unlocked: int) -> void:
	for index: int in range(strip.get_child_count()):
		var stage: int = index + 1
		var cell: PanelContainer = strip.get_child(index) as PanelContainer
		var open: bool = stage <= unlocked
		var chosen: bool = stage == selected
		var fill: Color = Color.WHITE if chosen else (UI.SURFACE if open else UI.DISABLED)
		var edge: Color = UI.YELLOW if chosen else (UI.NAVY if open else UI.DISABLED_TEXT)
		cell.add_theme_stylebox_override("panel", UI.flat(fill, edge, 4 if chosen else 3, 6 if chosen else 5, 8))
		(cell.find_child("Lock", true, false) as Control).visible = not open
		(cell.find_child("Check", true, false) as Control).visible = open and stage < cleared_below
		(cell.find_child("Number", true, false) as Label).add_theme_color_override("font_color", UI.NAVY if open else UI.DISABLED_TEXT)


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
	card.add_theme_stylebox_override("panel", UI.padded(UI.flat(Color.WHITE, UI.YELLOW, 5, 10, 13), 20, 18))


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
