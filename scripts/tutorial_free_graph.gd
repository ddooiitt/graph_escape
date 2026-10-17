extends Control
## Tutorial step 1 — free graph (T1, 2026-10-11): up to six y = f(x) formulas
## with every tutorial function, on a canvas that zooms with the wheel and pans
## by dragging. Drawing only; nothing here touches gameplay or progress.

const CANVAS: GDScript = preload("res://scripts/tutorial_graph_canvas.gd")
const STEPS: GDScript = preload("res://scripts/tutorial_steps.gd")
const MAX_FORMULAS: int = 6
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S9).
const NAVY: Color = Color("21384f")
const ERROR_RED: Color = Color("b8433a")
# Same order as the puzzle Graph colors, darkened enough for the ivory canvas.
const COLORS: Array[Color] = [Color("2f7cff"), Color("1f9e57"), Color("e04f8a"), Color("d99a1a"), Color("8a55e0"), Color("1aa6b3")]

var canvas: Control
var rows_box: VBoxContainer
var add_button: Button
var rows: Array[Dictionary] = [] # {"input", "error", "swatch", "formula", "visible", "color"}


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var background: ColorRect = ColorRect.new()
	background.color = UI.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var split: HBoxContainer = HBoxContainer.new()
	split.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	split.add_theme_constant_override("separation", 0)
	add_child(split)
	split.add_child(_build_side_panel())
	canvas = CANVAS.new() as Control
	canvas.name = "GraphCanvas"
	canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	split.add_child(canvas)
	# No corner buttons (user request 2026-10-11): ESC opens the step menu.
	var tip: Label = Label.new()
	tip.text = "휠: 확대·축소   ·   드래그: 화면 이동   ·   마우스를 그래프에 올리면 좌표"
	tip.add_theme_font_size_override("font_size", 20)
	tip.add_theme_color_override("font_color", UI.TEXT_SUB)
	tip.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	tip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	tip.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tip.offset_right = -16.0
	tip.offset_bottom = -12.0
	tip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tip)
	_add_row("sin(x)")
	_add_row("")


func _build_side_panel() -> Control:
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size.x = 540.0
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = UI.SURFACE
	style.border_color = NAVY
	style.border_width_right = 3
	style.content_margin_left = 24.0
	style.content_margin_right = 24.0
	style.content_margin_top = 20.0
	style.content_margin_bottom = 20.0
	panel.add_theme_stylebox_override("panel", style)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var title: Label = Label.new()
	title.text = "자유 그래프"
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", NAVY)
	box.add_child(title)
	var note: Label = Label.new()
	note.text = "함수를 마음껏 그려 보세요. 색 칸을 누르면 숨기기·보이기."
	note.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	note.add_theme_font_size_override("font_size", 20)
	note.add_theme_color_override("font_color", UI.TEXT_SUB)
	box.add_child(note)
	rows_box = VBoxContainer.new()
	rows_box.add_theme_constant_override("separation", 6)
	box.add_child(rows_box)
	add_button = _button(box, "수식 추가", func() -> void: _add_row("", true))
	add_button.theme_type_variation = &"PrimaryButton"
	UI.add_button_icon(add_button, "plus", 28)
	var help_title: Label = Label.new()
	help_title.text = "쓸 수 있는 함수"
	help_title.add_theme_font_size_override("font_size", 24)
	help_title.add_theme_color_override("font_color", UI.TITLE)
	box.add_child(help_title)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	scroll.add_child(grid)
	for entry: Array in STEPS.FUNCTION_HELP:
		for index: int in range(2):
			var cell: Label = Label.new()
			cell.text = String(entry[index])
			cell.add_theme_font_size_override("font_size", 20)
			cell.add_theme_color_override("font_color", NAVY if index == 0 else UI.TEXT_SUB)
			if index == 1:
				cell.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			grid.add_child(cell)
	return panel


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(120, 56)
	button.focus_mode = Control.FOCUS_NONE # Mouse only; typing stays in the formula lines.
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _add_row(text: String, focus: bool = false) -> void:
	if rows.size() >= MAX_FORMULAS:
		return
	var color: Color = _free_color()
	var row: Dictionary = {"color": color, "visible": true, "formula": null}
	var line: VBoxContainer = VBoxContainer.new()
	line.add_theme_constant_override("separation", 2)
	rows_box.add_child(line)
	row["line"] = line
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	line.add_child(top)
	var swatch: Button = Button.new()
	swatch.custom_minimum_size = Vector2(44, 50)
	swatch.focus_mode = Control.FOCUS_NONE
	swatch.tooltip_text = "숨기기 / 보이기"
	swatch.pressed.connect(func() -> void:
		row["visible"] = not bool(row["visible"])
		_style_swatch(row)
		_push_curves())
	top.add_child(swatch)
	row["swatch"] = swatch
	var prefix: Label = Label.new()
	prefix.text = "y ="
	prefix.add_theme_font_size_override("font_size", 24)
	prefix.add_theme_color_override("font_color", NAVY)
	top.add_child(prefix)
	var input: LineEdit = LineEdit.new()
	input.text = text
	input.placeholder_text = "예: 2sin(x) + 1"
	input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	input.custom_minimum_size.y = 50.0
	input.max_length = 256
	input.text_changed.connect(func(_value: String) -> void: _compile(row))
	top.add_child(input)
	row["input"] = input
	var remove: Button = Button.new()
	remove.text = "×"
	remove.custom_minimum_size = Vector2(50, 50)
	for state: String in ["normal", "hover", "pressed", "hover_pressed"]:
		var compact: StyleBoxFlat = (UI.theme().get_stylebox(state, "Button") as StyleBoxFlat).duplicate() as StyleBoxFlat
		compact.content_margin_left = 4.0
		compact.content_margin_right = 4.0
		remove.add_theme_stylebox_override(state, compact)
	remove.focus_mode = Control.FOCUS_NONE
	remove.tooltip_text = "삭제"
	remove.pressed.connect(func() -> void: _remove_row(row))
	top.add_child(remove)
	var error: Label = Label.new()
	error.add_theme_font_size_override("font_size", 20)
	error.add_theme_color_override("font_color", ERROR_RED)
	error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	error.hide()
	line.add_child(error)
	row["error"] = error
	rows.append(row)
	_style_swatch(row)
	_compile(row)
	add_button.disabled = rows.size() >= MAX_FORMULAS
	if focus:
		input.grab_focus()


## The first palette color no row uses, so a removed color comes back.
func _free_color() -> Color:
	for color: Color in COLORS:
		if not rows.any(func(row: Dictionary) -> bool: return (row["color"] as Color).is_equal_approx(color)):
			return color
	return COLORS[rows.size() % COLORS.size()]


func _remove_row(row: Dictionary) -> void:
	rows.erase(row)
	(row["line"] as Node).queue_free()
	add_button.disabled = rows.size() >= MAX_FORMULAS
	_push_curves()


func _style_swatch(row: Dictionary) -> void:
	var swatch: Button = row["swatch"] as Button
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = row["color"] if bool(row["visible"]) else UI.SURFACE
		style.border_color = UI.NAVY
		style.set_border_width_all(3)
		style.border_width_bottom = 6
		style.set_corner_radius_all(8)
		swatch.add_theme_stylebox_override(state, style)


## Live: every edit recompiles with the tutorial-only functions enabled.
func _compile(row: Dictionary) -> void:
	var text: String = (row["input"] as LineEdit).text.strip_edges()
	var error: Label = row["error"] as Label
	row["formula"] = null
	error.hide()
	if not text.is_empty():
		var formula: MathFormula = MathFormula.new()
		formula.allow_extended = true
		if formula.compile(text):
			row["formula"] = formula
		else:
			error.text = formula.last_error
			error.show()
	_push_curves()


func _push_curves() -> void:
	var entries: Array[Dictionary] = []
	for index: int in range(rows.size()):
		var row: Dictionary = rows[index]
		entries.append({"formula": row["formula"], "color": row["color"], "visible": row["visible"], "name": "식 %d" % (index + 1)})
	canvas.call("set_curves", entries)
