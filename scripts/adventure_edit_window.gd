extends PanelContainer
## Adventure edit window (1-x / 2-x type, U13): a formula line plus number /
## function / operator buttons. Mouse, arrow keys + Enter and direct typing
## all work. `\` confirms; ESC cancels only the draft. No time limit.

signal draft_changed(formula: String)
signal confirm_requested(formula: String)
signal cancel_requested

const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
# Button label → inserted text. A trailing "()" puts the caret inside.
# Three wide rows (numbers / operators / functions + caret) keep the window low.
const COLUMNS: int = 10
const KEYS: Array[Array] = [
	["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"], ["6", "6"], ["7", "7"], ["8", "8"], ["9", "9"], ["0", "0"],
	["x", "x"], [".", "."], ["+", "+"], ["-", "-"], ["×", "*"], ["÷", "/"], ["^", "^"], ["(", "("], [")", ")"], ["⌫", "back"],
	["sin", "sin()"], ["cos", "cos()"], ["tan", "tan()"], ["√", "sqrt()"], ["abs", "abs()"], ["exp", "exp()"], ["log", "log()"], ["◀", "left"], ["▶", "right"], ["C", "clear"],
]
const MULTIPLY_HINT: String = " 곱셈은 *로 이어 주세요(예: x*log(x))."
var formula_input: LineEdit
var error_label: Label
var buttons: Array[Button] = []
var confirm_button: Button
var cancel_button: Button


func _ready() -> void:
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 14)
	add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var prefix: Label = Label.new()
	prefix.text = "y ="
	prefix.add_theme_font_size_override("font_size", 22)
	row.add_child(prefix)
	formula_input = LineEdit.new()
	formula_input.custom_minimum_size = Vector2(420, 44)
	formula_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formula_input.max_length = RULES.MAX_FORMULA_LENGTH
	formula_input.placeholder_text = "예: 0.5x+1"
	formula_input.add_theme_font_size_override("font_size", 22)
	formula_input.text_changed.connect(_on_text_changed)
	formula_input.caret_force_displayed = true # Visible while ◀ ▶ buttons have focus.
	formula_input.add_theme_constant_override("caret_width", 2) # Same color, thicker.
	row.add_child(formula_input)
	confirm_button = _action(row, "확정  \\", func() -> void: try_confirm())
	confirm_button.theme_type_variation = &"CoralButton"
	cancel_button = _action(row, "취소  ESC", func() -> void: cancel_requested.emit())
	error_label = Label.new()
	error_label.add_theme_font_size_override("font_size", 16)
	error_label.add_theme_color_override("font_color", Color("b23a48"))
	box.add_child(error_label)
	var grid: GridContainer = GridContainer.new()
	grid.columns = COLUMNS
	grid.add_theme_constant_override("h_separation", 6)
	grid.add_theme_constant_override("v_separation", 6)
	box.add_child(grid)
	for entry: Array in KEYS:
		var button: Button = Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(64, 38)
		button.add_theme_font_size_override("font_size", 17)
		button.pressed.connect(_insert.bind(String(entry[1])))
		grid.add_child(button)
		buttons.append(button)
	formula_input.focus_neighbor_bottom = formula_input.get_path_to(buttons[0])
	for index: int in range(COLUMNS):
		buttons[index].focus_neighbor_top = buttons[index].get_path_to(formula_input)
	var hint: Label = Label.new()
	hint.text = "직접 입력 · 방향키+Enter 또는 마우스로 버튼(◀ ▶ 커서 이동) · \\ 확정 · ESC 취소(확정된 그래프는 유지)"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color(0.13, 0.22, 0.31, 0.7))
	box.add_child(hint)
	hide()


func _action(parent: Node, text: String, callback: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(120, 44)
	button.pressed.connect(callback)
	parent.add_child(button)
	return button


## Re-editing starts from the point's confirmed formula (empty the first time).
func open(formula: String) -> void:
	formula_input.text = formula
	formula_input.caret_column = formula.length()
	error_label.text = ""
	show()
	formula_input.grab_focus()


func close() -> void:
	hide()
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null and is_ancestor_of(focused):
		focused.release_focus()


func try_confirm() -> void:
	var error: String = RULES.validate_formula(formula_input.text)
	if not error.is_empty():
		error_label.text = error + MULTIPLY_HINT # The editor stays open; nothing is sent.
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
	elif token in ["left", "right"]:
		# Caret only; focus stays on the button so Enter can repeat.
		formula_input.caret_column = clampi(caret + (-1 if token == "left" else 1), 0, text.length())
		return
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
	error_label.text = ""
	# Only complete formulas reach the partner's preview; otherwise it clears.
	draft_changed.emit(text.strip_edges() if RULES.validate_formula(text).is_empty() else "")


func _input(event: InputEvent) -> void:
	if not visible or not event is InputEventKey or not event.pressed or event.echo:
		return
	# Before the LineEdit: `\` would otherwise be typed into the formula.
	if event.keycode == KEY_BACKSLASH or event.unicode == 92:
		get_viewport().set_input_as_handled()
		try_confirm()
	elif event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		cancel_requested.emit()
