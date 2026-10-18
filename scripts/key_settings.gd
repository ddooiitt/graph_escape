extends VBoxContainer

## Key settings page of the settings window (user request 2026-10-17): one tab
## per mode, click a key and press the new one. Keys working at the same time
## in a mode, or a fixed key, show red, and red keys cannot be saved.

const RED: Color = Color("d83a3a")
const CAPTURE_HINT: String = "키를 누르면 바로 바뀝니다 · 계속 눌러 바꿀 수 있음 · ESC 끝 (다른 칸을 누르면 그 키로)"

var draft: Dictionary = {} # mode -> {id: Key}, saved only by the save button
var mode: String = "puzzle"
var capturing: String = ""
var mode_buttons: Dictionary = {}
var key_buttons: Dictionary = {}
var grid: HBoxContainer # One column per "when" group (UI redesign 2026-10-17).
var fixed_label: Label
var message: Label
var save_button: Button
var defaults_button: Button
@onready var kb: Node = get_node("/root/KeyBindings")


func _ready() -> void:
	add_theme_constant_override("separation", 12)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	add_child(tabs)
	var group: ButtonGroup = ButtonGroup.new()
	for each: String in kb.MODES:
		var tab: Button = Button.new()
		tab.text = kb.MODE_NAMES[each]
		tab.toggle_mode = true
		tab.button_group = group
		tab.theme_type_variation = &"TabButton"
		tab.custom_minimum_size = Vector2(150, 52)
		tab.pressed.connect(_show_mode.bind(each))
		tabs.add_child(tab)
		mode_buttons[each] = tab
	grid = HBoxContainer.new()
	grid.add_theme_constant_override("separation", 32)
	add_child(grid)
	fixed_label = Label.new()
	fixed_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	fixed_label.theme_type_variation = &"SubLabel"
	add_child(fixed_label)
	message = Label.new()
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.add_theme_font_size_override("font_size", 20)
	add_child(message)
	var spacer: Control = Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	add_child(spacer)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_END
	add_child(row)
	defaults_button = _bottom_button(row, "이 모드 기본값", _reset_mode)
	save_button = _bottom_button(row, "저장", _save)
	save_button.theme_type_variation = &"CoralButton"


func _bottom_button(row: HBoxContainer, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(170, 60)
	button.pressed.connect(action)
	row.add_child(button)
	return button


## Fresh copy of the saved keys, on the tab of the mode being played.
func open_page() -> void:
	draft = kb.keys.duplicate(true)
	capturing = ""
	message.text = ""
	_show_mode(kb.current)


func first_focus() -> Control:
	return mode_buttons[mode]


func is_capturing() -> bool:
	return not capturing.is_empty()


func cancel_capture() -> void:
	if not capturing.is_empty():
		capturing = ""
		_refresh()


func _show_mode(which: String) -> void:
	mode = which
	capturing = ""
	for each: String in mode_buttons: # set_pressed_no_signal skips the ButtonGroup.
		(mode_buttons[each] as Button).set_pressed_no_signal(each == mode)
	for child: Node in grid.get_children():
		grid.remove_child(child)
		child.queue_free()
	key_buttons.clear()
	# Grouped by when the key works, so "D 삭제 (편집 중)" and "D 아이템 (플레이 중)"
	# read as two different moments instead of a clash.
	var columns: Dictionary = {}
	var counts: Dictionary = {}
	for entry: Array in kb.ACTIONS[mode]:
		var kind: String = String(entry[3]) if entry.size() > 3 else "all"
		counts[kind] = int(counts.get(kind, 0)) + 1
		# At most 8 rows a column: the 15 multi-adventure keys fit the screen (Codex review UI-4).
		var when: String = kind if int(counts[kind]) <= 8 else kind + "2"
		if not columns.has(when):
			var column: VBoxContainer = VBoxContainer.new()
			column.add_theme_constant_override("separation", 6)
			column.custom_minimum_size.x = 290
			var heading: Label = Label.new()
			heading.text = {"play": "플레이 중", "edit": "편집 중", "all": "항상"}.get(when, " ")
			heading.add_theme_color_override("font_color", Color("247b72"))
			heading.add_theme_font_size_override("font_size", 20)
			column.add_child(heading)
			grid.add_child(column)
			columns[when] = column
		var id: String = entry[0]
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		(columns[when] as VBoxContainer).add_child(row)
		var label: Label = Label.new()
		label.text = String(entry[1])
		label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(label)
		var button: Button = Button.new()
		button.theme_type_variation = &"KeyButton"
		button.custom_minimum_size = Vector2(110, 44)
		button.pressed.connect(_start_capture.bind(id))
		row.add_child(button)
		key_buttons[id] = button
	fixed_label.text = kb.FIXED_TEXT[mode]
	_refresh()


func _refresh() -> void:
	var bad: Dictionary = kb.clashes(mode, draft[mode])
	for id: String in key_buttons:
		var button: Button = key_buttons[id]
		button.text = "▶ %s ◀" % kb.key_name(int(draft[mode][id])) if id == capturing else kb.key_name(int(draft[mode][id]))
		# Red key = clash, yellow key = waiting for a new key.
		button.theme_type_variation = &"KeyButtonCapture" if id == capturing else (&"KeyButtonBad" if bad.has(id) else &"KeyButton")
	var bad_modes: Array[String] = []
	for each: String in kb.MODES:
		if not kb.clashes(each, draft[each]).is_empty():
			bad_modes.append(String(kb.MODE_NAMES[each]))
	save_button.disabled = not bad_modes.is_empty()
	if not bad_modes.is_empty():
		message.text = "겹치는 키(빨간색)가 있어 저장할 수 없습니다 · %s" % " · ".join(bad_modes)
		message.add_theme_color_override("font_color", RED)
	elif message.text.begins_with("겹치는"):
		message.remove_theme_color_override("font_color")
		message.text = CAPTURE_HINT if not capturing.is_empty() else ""


func _start_capture(id: String) -> void:
	capturing = id
	message.remove_theme_color_override("font_color")
	message.text = CAPTURE_HINT
	_refresh()


func _reset_mode() -> void:
	capturing = ""
	draft[mode] = (kb.defaults()[mode] as Dictionary).duplicate()
	message.remove_theme_color_override("font_color")
	message.text = "%s 키를 기본값으로 되돌렸습니다 (저장해야 적용)" % kb.MODE_NAMES[mode]
	_refresh()


func _save() -> void:
	capturing = ""
	_refresh() # The waiting mark goes with it (Codex review).
	kb.save(draft)
	get_node("/root/GameAudio").play_sound(&"ui")
	message.remove_theme_color_override("font_color")
	message.text = "저장했습니다"


## The key being set takes every press until ESC (or 저장 / another key).
func capture_input(key: InputEventKey) -> void:
	if key.echo:
		return
	var button: Button = key_buttons[capturing]
	if key.keycode == KEY_ESCAPE:
		capturing = ""
		message.text = ""
	else:
		# User feedback 2026-10-17: the key keeps listening, every press replaces
		# it, until ESC, 저장 or another key's button.
		var code: int = key.physical_keycode if key.physical_keycode != KEY_NONE else key.keycode
		if code in kb.FIXED[mode] or code in [KEY_ENTER, KEY_KP_ENTER, KEY_TAB]:
			# User feedback 2026-10-18: fixed keys (Enter too) are never taken.
			message.remove_theme_color_override("font_color")
			message.text = "%s 키는 고정이라 쓸 수 없습니다 · 다른 키를 누르세요 (ESC 끝)" % kb.key_name(code)
			return
		draft[mode][capturing] = code
		message.text = CAPTURE_HINT
	_refresh()
	button.grab_focus()
