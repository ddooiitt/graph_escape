extends PanelContainer
## Adventure edit window (1-x / 2-x type, U13): a formula line plus number /
## function / operator buttons. Typing always goes to the formula line (it
## keeps focus); the buttons are mouse-only and never take focus (user
## decision 2026-10-08). Enter or `\` confirms; ESC cancels only the draft.
## No time limit.

signal draft_changed(formula: String)
signal confirm_requested(formula: String)
signal cancel_requested

const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S11b).
# Button label → inserted text. A trailing "()" puts the caret inside.
# Labels show exactly what is typed (*, /, sqrt …) so keyboard users learn it.
# Three wide rows (numbers / operators / functions) keep the window low. No caret
# keys (user request 2026-10-10): ")" steps over an auto-closed ")" instead.
const COLUMNS: int = 10
const KEYS: Array[Array] = [
	["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"], ["6", "6"], ["7", "7"], ["8", "8"], ["9", "9"], ["0", "0"],
	["x", "x"], [".", "."], ["+", "+"], ["-", "-"], ["*", "*"], ["/", "/"], ["^", "^"], ["(", "("], [")", ")"], ["⌫", "back"],
	["sin", "sin()"], ["cos", "cos()"], ["tan", "tan()"], ["sqrt", "sqrt()"], ["abs", "abs()"], ["exp", "exp()"], ["log", "log()"], ["C", "clear"],
]
const MULTIPLY_HINT: String = " 곱셈은 *로 이어 주세요(예: x*log(x))."
var formula_input: LineEdit
var error_label: Label
var buttons: Array[Button] = []
var confirm_button: Button
var cancel_button: Button
var hint: Label
## Multi adventure (T4-E5, user 2026-10-24): a lower window, so more of the map
## shows above it. Set before add_child; single adventure keeps the full size.
var compact: bool = false


func _ready() -> void:
	add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.SURFACE, UI.NAVY, 3, 8, 13), 28, 10 if compact else 20))
	var margin: MarginContainer = MarginContainer.new()
	add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 6 if compact else 10)
	margin.add_child(box)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	var prefix: Label = Label.new()
	prefix.text = "y ="
	prefix.add_theme_font_size_override("font_size", 28)
	prefix.add_theme_color_override("font_color", UI.TEXT_SUB)
	row.add_child(prefix)
	formula_input = LineEdit.new()
	formula_input.custom_minimum_size = Vector2(420, 46 if compact else 52)
	formula_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formula_input.max_length = RULES.MAX_FORMULA_LENGTH
	formula_input.placeholder_text = "예: 0.5x+1"
	formula_input.add_theme_font_size_override("font_size", 28)
	formula_input.text_changed.connect(_on_text_changed)
	formula_input.caret_force_displayed = true # Always visible while editing.
	formula_input.add_theme_constant_override("caret_width", 2) # Same color, thicker.
	row.add_child(formula_input)
	confirm_button = _action(row, "확정", func() -> void: try_confirm())
	confirm_button.theme_type_variation = &"CoralButton"
	cancel_button = _action(row, "취소", func() -> void: cancel_requested.emit())
	error_label = Label.new()
	error_label.add_theme_font_size_override("font_size", 20)
	error_label.add_theme_color_override("font_color", UI.RED)
	if not compact:
		box.add_child(error_label)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 14 if compact else COLUMNS # Compact: the same keys in two rows.
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL # Buttons share the full width.
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for entry: Array in KEYS:
		var button: Button = Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(64, 40 if compact else 52)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 24)
		# White key caps; erase and clear stay the neutral fill (S11b).
		button.theme_type_variation = &"" if String(entry[1]) in ["back", "clear"] else &"KeyButton"
		button.focus_mode = Control.FOCUS_NONE # Mouse only: the caret stays in the line.
		button.pressed.connect(_insert.bind(String(entry[1])))
		grid.add_child(button)
		buttons.append(button)
	formula_input.focus_neighbor_top = NodePath(".") # Arrows never leave the line.
	formula_input.focus_neighbor_bottom = NodePath(".")
	hint = Label.new()
	hint.text = "키보드로 입력 · 버튼은 마우스 · Enter 또는 \\ 확정 · ESC 취소(확정된 그래프는 유지)"
	hint.theme_type_variation = &"SubLabel"
	box.add_child(hint)
	if compact:
		box.add_child(error_label) # Compact: an error takes the hint's line.
		error_label.hide()
	hide()


func _action(parent: Node, text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(170, 46 if compact else 60)
	button.add_theme_font_size_override("font_size", 24)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


## Re-editing starts from the point's confirmed formula (empty the first time).
func open(formula: String) -> void:
	formula_input.text = formula
	formula_input.caret_column = formula.length()
	_show_error("")
	show()
	_focus_line()


## Focus alone may leave the LineEdit out of edit mode (caret drawn, keys
## ignored); start editing explicitly so typing works at once.
func _focus_line() -> void:
	formula_input.grab_focus()
	if not formula_input.is_editing():
		formula_input.edit()


func close() -> void:
	hide()
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()


func try_confirm() -> void:
	var error: String = RULES.validate_formula(formula_input.text)
	if not error.is_empty():
		_show_error(error + MULTIPLY_HINT) # The editor stays open; nothing is sent.
		return
	confirm_requested.emit(formula_input.text.strip_edges())


func _insert(token: String) -> void:
	var text: String = formula_input.text
	var caret: int = formula_input.caret_column
	if token == "clear":
		text = ""
		caret = 0
	elif token == "back":
		if caret > 0:
			text = text.left(caret - 1) + text.substr(caret)
			caret -= 1
	elif token == ")" and text.substr(caret, 1) == ")":
		caret += 1 # Leave an auto-closed function without caret keys.
	else:
		var inner: bool = token.ends_with("()")
		var insert: String = token.trim_suffix(")") if inner else token
		text = text.left(caret) + insert + (")" if inner else "") + text.substr(caret)
		caret += insert.length()
	if text.length() > RULES.MAX_FORMULA_LENGTH:
		return
	formula_input.text = text
	formula_input.caret_column = caret
	_on_text_changed(text)


func _on_text_changed(text: String) -> void:
	_show_error("")
	# Only complete formulas reach the partner's preview; otherwise it clears.
	draft_changed.emit(text.strip_edges() if RULES.validate_formula(text).is_empty() else "")


func _show_error(text: String) -> void:
	error_label.text = text
	if compact:
		error_label.visible = not text.is_empty()
		hint.visible = text.is_empty()


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	if not formula_input.has_focus() or not formula_input.is_editing():
		_focus_line() # Typing always lands in the formula line.
	# Before the LineEdit: `\` would otherwise be typed into the formula.
	if event.keycode in [KEY_BACKSLASH, KEY_ENTER, KEY_KP_ENTER] or event.unicode == 92:
		get_viewport().set_input_as_handled()
		try_confirm()
	elif event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cancel_requested.emit()
