extends RefCounted
## Shared look of the 2026-10-17 UI redesign (rules: .claude/skills/graph-escape-ui).
## Flat fills, navy border with a thicker bottom edge, one yellow focus ring
## everywhere. Values are Godot units (Figma 1280x720 value x 4/3).
## Presentation only: no gameplay, physics, network or input logic here.

const BG: Color = Color("fcf0dd")
const SURFACE: Color = Color("fff8ec")
const SURFACE_2: Color = Color("f3e2c4")
const NAVY: Color = Color("21384f")
const TEXT_SUB: Color = Color("5f6b73")
const TITLE: Color = Color("247b72")
const CORAL: Color = Color("e2725b")
const SECONDARY: Color = Color("5fc2b8")
const MINT: Color = Color("73e0cc")
const MINT_DARK: Color = Color("3fa894")
const YELLOW: Color = Color("edc76b")
const RED: Color = Color("d83a3a")
const RED_SOFT: Color = Color("f9d4cf")
const DISABLED: Color = Color("e3d9c6")
const DISABLED_TEXT: Color = Color("9a9a92")
const GRID: Color = Color("ddd6c8")
const IVORY: Color = Color("f4efe3")
const P1: Color = Color("37cfc8")
const P2: Color = Color("ff946b")
const DIM: Color = Color(0.13, 0.22, 0.31, 0.45)

const BORDER: int = 3
const BORDER_BOTTOM: int = 7
const RADIUS: int = 8
const FONT_BODY: int = 24
const FONT_SMALL: int = 20
const FONT_TITLE: int = 40
const FONT_PANEL_TITLE: int = 30

const UI_ICON_DIR: String = "res://assets/sprites/ui/"
const WORLD_ICON_DIR: String = "res://assets/sprites/world/"
const COLORED_UI_ICONS: Array[String] = ["star", "star_empty"]

static var _theme: Theme


## [fill, font color] of each button variation.
const BUTTON_KINDS: Dictionary = {
	"Button": [SURFACE_2, NAVY],
	"CoralButton": [CORAL, NAVY],
	"PrimaryButton": [SECONDARY, NAVY], # Legacy name: the teal secondary action.
	"MintButton": [MINT, NAVY],
	"YellowButton": [YELLOW, NAVY],
	"DangerButton": [RED, Color.WHITE],
	"CardButton": [SURFACE_2, NAVY],
	"KeyButton": [Color.WHITE, NAVY],
	"KeyButtonBad": [RED, Color.WHITE],
	"KeyButtonCapture": [YELLOW, NAVY],
}


static func flat(fill: Color, border: Color = NAVY, width: int = BORDER, bottom: int = BORDER_BOTTOM, radius: int = RADIUS) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.border_width_left = width
	style.border_width_top = width
	style.border_width_right = width
	style.border_width_bottom = bottom
	style.set_corner_radius_all(radius)
	return style


static func padded(style: StyleBoxFlat, horizontal: float, vertical: float) -> StyleBoxFlat:
	style.content_margin_left = horizontal
	style.content_margin_right = horizontal
	style.content_margin_top = vertical
	style.content_margin_bottom = vertical
	return style


static func focus_ring() -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.draw_center = false
	style.border_color = YELLOW
	style.set_border_width_all(4)
	style.set_corner_radius_all(RADIUS + 4)
	style.set_expand_margin_all(4)
	return style


static func panel_style(fill: Color = SURFACE) -> StyleBoxFlat:
	return padded(flat(fill, NAVY, BORDER, 8, 13), 32, 28)


static func card_style(fill: Color) -> StyleBoxFlat:
	return padded(flat(fill, NAVY, BORDER, BORDER_BOTTOM, 11), 28, 24)


static func chip_style(fill: Color = NAVY) -> StyleBoxFlat:
	return padded(flat(fill, fill, 0, 0, 20), 16, 4)


## Button styles of one fill: hover is lighter, pressed sinks (thin bottom edge).
static func set_button_styles(theme: Theme, type: String, fill: Color, font: Color, horizontal: float = 32, vertical: float = 12) -> void:
	var radius: int = 5 if type.begins_with("Key") else RADIUS
	var bottom: int = 5 if type.begins_with("Key") else BORDER_BOTTOM
	var normal: StyleBoxFlat = padded(flat(fill, NAVY, BORDER, bottom, radius), horizontal, vertical)
	var hover: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	hover.bg_color = fill.lightened(0.12)
	var pressed: StyleBoxFlat = normal.duplicate() as StyleBoxFlat
	pressed.border_width_bottom = BORDER
	pressed.content_margin_top = vertical + 4
	pressed.content_margin_bottom = vertical - 4 + bottom - BORDER
	var disabled: StyleBoxFlat = padded(flat(DISABLED, DISABLED_TEXT, BORDER, BORDER, radius), horizontal, vertical)
	theme.set_stylebox("normal", type, normal)
	theme.set_stylebox("hover", type, hover)
	theme.set_stylebox("pressed", type, pressed)
	theme.set_stylebox("hover_pressed", type, pressed)
	theme.set_stylebox("disabled", type, disabled)
	theme.set_stylebox("focus", type, focus_ring())
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		theme.set_color(state, type, font)
	theme.set_color("font_disabled_color", type, DISABLED_TEXT)
	if type != "Button":
		theme.set_type_variation(type, "Button")


## One Theme for every redesigned screen (built once, then shared).
static func theme() -> Theme:
	if _theme != null:
		return _theme
	var t: Theme = Theme.new()
	t.default_font_size = FONT_BODY
	for type: String in BUTTON_KINDS:
		var pair: Array = BUTTON_KINDS[type]
		if type.begins_with("Key"):
			set_button_styles(t, type, pair[0], pair[1], 14, 2)
		elif type == "CardButton":
			set_button_styles(t, type, pair[0], pair[1], 28, 24)
			t.set_stylebox("focus", type, focus_ring())
		else:
			set_button_styles(t, type, pair[0], pair[1])
	t.set_font_size("font_size", "Button", FONT_BODY)
	t.set_font_size("font_size", "KeyButton", FONT_SMALL)
	# Tabs (toggle buttons): the chosen one is navy with white text.
	set_button_styles(t, "TabButton", SURFACE_2, NAVY, 20, 10)
	var chosen: StyleBoxFlat = padded(flat(NAVY, NAVY, BORDER, BORDER, RADIUS), 20, 10)
	t.set_stylebox("pressed", "TabButton", chosen)
	t.set_stylebox("hover_pressed", "TabButton", chosen)
	t.set_color("font_pressed_color", "TabButton", Color.WHITE)
	t.set_color("font_hover_pressed_color", "TabButton", Color.WHITE)
	t.set_stylebox("panel", "PanelContainer", panel_style())
	t.set_type_variation("ChipPanel", "PanelContainer")
	t.set_stylebox("panel", "ChipPanel", chip_style())
	t.set_type_variation("KeyCap", "PanelContainer")
	t.set_stylebox("panel", "KeyCap", padded(flat(Color.WHITE, NAVY, BORDER, 5, 5), 10, 1))
	t.set_type_variation("CardPanel", "PanelContainer")
	t.set_stylebox("panel", "CardPanel", card_style(SURFACE))
	t.set_color("font_color", "Label", NAVY)
	t.set_font_size("font_size", "Label", FONT_BODY)
	t.set_type_variation("TitleLabel", "Label")
	t.set_font_size("font_size", "TitleLabel", FONT_TITLE)
	t.set_type_variation("SubLabel", "Label")
	t.set_color("font_color", "SubLabel", TEXT_SUB)
	t.set_font_size("font_size", "SubLabel", FONT_SMALL)
	t.set_type_variation("SectionLabel", "Label")
	t.set_color("font_color", "SectionLabel", TITLE)
	t.set_font_size("font_size", "SectionLabel", FONT_PANEL_TITLE)
	var field: StyleBoxFlat = padded(flat(Color.WHITE, NAVY, BORDER, BORDER, RADIUS), 18, 10)
	var field_focus: StyleBoxFlat = field.duplicate() as StyleBoxFlat
	field_focus.border_color = YELLOW
	field_focus.set_border_width_all(4)
	t.set_stylebox("normal", "LineEdit", field)
	t.set_stylebox("focus", "LineEdit", field_focus)
	t.set_stylebox("read_only", "LineEdit", field)
	t.set_color("font_color", "LineEdit", NAVY)
	t.set_color("font_uneditable_color", "LineEdit", NAVY)
	t.set_color("font_placeholder_color", "LineEdit", DISABLED_TEXT)
	t.set_color("caret_color", "LineEdit", NAVY)
	t.set_font_size("font_size", "LineEdit", FONT_BODY)
	# Slider: white track with a coral fill and a pixel grabber.
	var track: StyleBoxFlat = flat(Color.WHITE, NAVY, BORDER, BORDER, 8)
	track.content_margin_top = 8
	track.content_margin_bottom = 8
	var filled: StyleBoxFlat = flat(CORAL, NAVY, BORDER, BORDER, 8)
	filled.content_margin_top = 8
	filled.content_margin_bottom = 8
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", filled)
	t.set_stylebox("grabber_area_highlight", "HSlider", filled)
	t.set_stylebox("focus", "HSlider", focus_ring())
	t.set_icon("grabber", "HSlider", _block_texture(Vector2i(24, 36), Color.WHITE))
	t.set_icon("grabber_highlight", "HSlider", _block_texture(Vector2i(24, 36), YELLOW))
	# Check button: a pixel switch.
	t.set_icon("checked", "CheckButton", _switch_texture(true))
	t.set_icon("unchecked", "CheckButton", _switch_texture(false))
	# U2: same size when disabled — the engine's smaller default cut the label short.
	t.set_icon("checked_disabled", "CheckButton", _switch_texture(true, true))
	t.set_icon("unchecked_disabled", "CheckButton", _switch_texture(false, true))
	t.set_stylebox("focus", "CheckButton", focus_ring())
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		t.set_color(state, "CheckButton", NAVY)
	var line: StyleBoxLine = StyleBoxLine.new()
	line.color = GRID
	line.thickness = 3
	line.vertical = true
	t.set_stylebox("separator", "VSeparator", line)
	t.set_constant("separation", "VSeparator", 24)
	_theme = t
	return t


## Navy-bordered block, used for the slider grabber.
static func _block_texture(size: Vector2i, fill: Color) -> ImageTexture:
	var image: Image = Image.create_empty(size.x, size.y, false, Image.FORMAT_RGBA8)
	image.fill(NAVY)
	image.fill_rect(Rect2i(Vector2i(3, 3), size - Vector2i(6, 8)), fill)
	return ImageTexture.create_from_image(image)


## 64x32 pixel switch: mint with the knob right when on, grey with it left when off.
static func _switch_texture(on: bool, disabled: bool = false) -> ImageTexture:
	var image: Image = Image.create_empty(64, 32, false, Image.FORMAT_RGBA8)
	image.fill(Color(0, 0, 0, 0))
	var edge: Color = DISABLED_TEXT if disabled else NAVY
	image.fill_rect(Rect2i(2, 2, 60, 28), edge)
	image.fill_rect(Rect2i(5, 5, 54, 22), MINT if on and not disabled else DISABLED)
	var knob_x: int = 37 if on else 9
	image.fill_rect(Rect2i(knob_x, 7, 18, 18), edge)
	image.fill_rect(Rect2i(knob_x + 3, 10, 12, 12), Color.WHITE)
	return ImageTexture.create_from_image(image)


static func icon_texture(icon_name: String) -> Texture2D:
	var path: String = UI_ICON_DIR + icon_name + ".png"
	if not ResourceLoader.exists(path):
		path = WORLD_ICON_DIR + icon_name + ".png"
	return load(path) as Texture2D


## A pixel icon at an integer multiple of its 16 px grid, sharp (nearest filter).
## Mono UI icons are white PNGs, tinted here.
static func icon_rect(icon_name: String, size: float = 32, tint: Color = NAVY) -> TextureRect:
	var rect: TextureRect = TextureRect.new()
	rect.name = "Icon_" + icon_name
	rect.texture = icon_texture(icon_name)
	rect.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	var texture_size: Vector2 = rect.texture.get_size() if rect.texture != null else Vector2(16, 16)
	rect.custom_minimum_size = Vector2(size, size * texture_size.y / texture_size.x)
	# Only the white mono icons take a tint; coloured pictures keep their colours.
	var mono: bool = rect.texture != null and rect.texture.resource_path.begins_with(UI_ICON_DIR) and icon_name not in COLORED_UI_ICONS
	rect.self_modulate = tint if mono else Color.WHITE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


## Puts a sharp pixel icon at the left edge inside a button (text moves right).
## A child TextureRect keeps the button's text smooth; Button.icon would share
## the button's texture filter.
static func add_button_icon(button: Button, icon_name: String, size: float = 32, tint: Color = NAVY) -> TextureRect:
	var rect: TextureRect = icon_rect(icon_name, size, tint)
	button.add_child(rect)
	var left: float = 24.0
	rect.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	rect.offset_left = left
	rect.offset_right = left + size
	rect.offset_top = -rect.custom_minimum_size.y * 0.5
	rect.offset_bottom = rect.custom_minimum_size.y * 0.5 - 2
	if not button.text.is_empty():
		var type: String = "Button" if button.theme_type_variation.is_empty() else String(button.theme_type_variation)
		for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			# Outside the tree the button cannot see its screen's theme yet: use the shared one.
			var style: StyleBox = button.get_theme_stylebox(state) if button.is_inside_tree() or button.has_theme_stylebox_override(state) else theme().get_stylebox(state, type)
			if style == null:
				continue
			var copy: StyleBox = style.duplicate() as StyleBox
			copy.content_margin_left = left + size + 14
			button.add_theme_stylebox_override(state, copy)
	return rect


## Key hint row: [key][key] label   [key] label ... (keys stay English).
static func key_hints(items: Array, on_surface: bool = false) -> Control:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "KeyHints"
	row.add_theme_constant_override("separation", 22)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for item: Array in items:
		var group: HBoxContainer = HBoxContainer.new()
		group.add_theme_constant_override("separation", 6)
		group.mouse_filter = Control.MOUSE_FILTER_IGNORE
		for key: String in item[0]:
			group.add_child(key_cap(key))
		var label: Label = Label.new()
		label.text = String(item[1])
		label.theme_type_variation = &"SubLabel"
		group.add_child(label)
		row.add_child(group)
	if on_surface:
		var back: PanelContainer = PanelContainer.new()
		var style: StyleBoxFlat = padded(flat(Color(SURFACE, 0.92), SURFACE, 0, 0, RADIUS), 14, 6)
		back.add_theme_stylebox_override("panel", style)
		back.add_child(row)
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		return back
	return row


static func key_cap(key: String) -> PanelContainer:
	var cap: PanelContainer = PanelContainer.new()
	cap.theme_type_variation = &"KeyCap"
	cap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var label: Label = Label.new()
	label.text = key
	label.add_theme_font_size_override("font_size", 18)
	cap.add_child(label)
	return cap


## Navy pill with optional icon, e.g. counters and "호스트만" notes.
static func chip(text: String, font: Color = Color.WHITE, fill: Color = NAVY, icon_name: String = "") -> PanelContainer:
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", chip_style(fill))
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	panel.add_child(row)
	if not icon_name.is_empty():
		row.add_child(icon_rect(icon_name, 24, font))
	var label: Label = Label.new()
	label.name = "Text"
	label.text = text
	label.add_theme_color_override("font_color", font)
	label.add_theme_font_size_override("font_size", FONT_SMALL)
	row.add_child(label)
	return panel


## Step chips over a picker's cards (R3-2, 2026-10-20): "① 월드 › ② 스테이지" so each
## level of a world → stage picker reads differently. The current step is a navy
## chip, a done one mint with a check, a later one the neutral fill.
static func step_chips(labels: PackedStringArray) -> HBoxContainer:
	var steps: HBoxContainer = HBoxContainer.new()
	steps.name = "StepChips"
	steps.alignment = BoxContainer.ALIGNMENT_CENTER
	steps.add_theme_constant_override("separation", 12)
	steps.mouse_filter = Control.MOUSE_FILTER_IGNORE
	steps.set_meta("labels", labels)
	set_step(steps, 0)
	return steps


static func set_step(steps: HBoxContainer, current: int) -> void:
	for child: Node in steps.get_children():
		steps.remove_child(child)
		child.queue_free()
	var labels: PackedStringArray = steps.get_meta("labels")
	for index: int in range(labels.size()):
		if index > 0:
			var arrow: Label = Label.new()
			arrow.text = "›"
			arrow.add_theme_color_override("font_color", TEXT_SUB)
			steps.add_child(arrow)
		var text: String = "%d  %s" % [index + 1, labels[index]]
		var step: PanelContainer
		if index == current:
			step = chip(text, Color.WHITE, NAVY)
		elif index < current:
			step = chip(text, NAVY, MINT, "check")
		else:
			step = chip(text, TEXT_SUB, SURFACE_2)
		step.name = "Step%d" % index
		steps.add_child(step)


## Screen header (UI-3/UI-4): [← icon button] title + one sub line at (64, 40).
## Returns the back button (mouse; Esc stays with the screen's own input).
static func header(parent: Control, title: String, sub: String, back: Callable) -> Button:
	var back_button: Button = Button.new()
	back_button.name = "HeaderBackButton"
	back_button.focus_mode = Control.FOCUS_NONE
	back_button.custom_minimum_size = Vector2(68, 60)
	back_button.size = back_button.custom_minimum_size
	back_button.tooltip_text = "뒤로 (Esc)"
	back_button.position = Vector2(64, 48)
	back_button.pressed.connect(back)
	parent.add_child(back_button)
	var arrow: TextureRect = icon_rect("back", 32)
	back_button.add_child(arrow)
	arrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arrow.offset_left = 18
	arrow.offset_top = 12
	arrow.offset_right = -18
	arrow.offset_bottom = -16
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Header"
	box.position = Vector2(150, 36)
	box.add_theme_constant_override("separation", -4)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(box)
	var title_label: Label = Label.new()
	title_label.name = "Title"
	title_label.text = title
	title_label.theme_type_variation = &"TitleLabel"
	box.add_child(title_label)
	var sub_label: Label = Label.new()
	sub_label.name = "Sub"
	sub_label.text = sub
	sub_label.theme_type_variation = &"SubLabel"
	sub_label.visible = not sub.is_empty()
	box.add_child(sub_label)
	return back_button


## Key hint row pinned to the bottom-left corner (64, -48).
static func bottom_hints(parent: Control, items: Array, on_surface: bool = false, left: float = 64, bottom: float = 48) -> Control:
	var hints: Control = key_hints(items, on_surface)
	parent.add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hints.offset_left = left
	hints.offset_bottom = -bottom
	return hints


## Dialog title row: pixel icon + 40 px navy text.
static func window_title(text: String, icon_name: String = "", font_size: int = FONT_TITLE) -> HBoxContainer:
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "TitleRow"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if not icon_name.is_empty():
		row.add_child(icon_rect(icon_name, 36))
	var label: Label = Label.new()
	label.name = "Title"
	label.text = text
	label.add_theme_font_size_override("font_size", font_size)
	row.add_child(label)
	return row


## Square icon-only button (pause, arrows): neutral fill, sharp icon in the middle.
static func icon_button(icon_name: String, size: Vector2 = Vector2(64, 60), icon_size: float = 32) -> Button:
	var button: Button = Button.new()
	button.custom_minimum_size = size
	button.focus_mode = Control.FOCUS_NONE
	var icon: TextureRect = icon_rect(icon_name, icon_size)
	button.add_child(icon)
	icon.set_anchors_preset(Control.PRESET_CENTER)
	icon.offset_left = -icon_size * 0.5
	icon.offset_right = icon_size * 0.5
	icon.offset_top = -icon.custom_minimum_size.y * 0.5 - 2
	icon.offset_bottom = icon.custom_minimum_size.y * 0.5 - 2
	return button


## Chip text setter (chip() keeps its Label named "Text").
static func set_chip_text(chip_panel: Control, text: String) -> void:
	var label: Label = chip_panel.find_child("Text", true, false) as Label
	if label != null:
		label.text = text


## A CheckButton drawn as text + pixel switch only (no button box behind it).
static func flat_check(check: CheckButton) -> void:
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		check.add_theme_stylebox_override(state, StyleBoxEmpty.new())
