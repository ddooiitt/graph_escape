extends ColorRect

## The settings window (Home and every play menu). Categories on the left like
## a game options screen (user request 2026-10-17): 단축키 (keys per mode) and
## 음향 (volumes). Unsaved key changes are dropped when it closes.

signal closed

const CATEGORIES: Array[Array] = [["keys", "단축키", "keyboard"], ["audio", "음향", "volume"], ["screen", "화면", "monitor"]]
const UI: GDScript = preload("res://scripts/ui_style.gd")

var sliders: Dictionary = {}
var value_labels: Dictionary = {}
var mute_button: Button
var shake_button: CheckButton
var window_buttons: Dictionary = {} # R3-1: KeyBindings.WINDOW_SIZES value -> toggle Button
var back_button: Button
var panel: PanelContainer
var return_focus: Control
var title: Label
var category_buttons: Dictionary = {}
var pages: Dictionary = {}
var key_page: Control
var category: String = "keys"
var category_icons: Dictionary = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	# UI redesign 2026-10-17 (S3·S4): same theme on Home and every play menu.
	theme = UI.theme()
	color = UI.DIM
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1280, 800)
	center.add_child(panel)
	var main: VBoxContainer = VBoxContainer.new()
	main.add_theme_constant_override("separation", 20)
	panel.add_child(main)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 14)
	main.add_child(header)
	header.add_child(UI.icon_rect("gear", 40))
	title = Label.new()
	title.text = "설정"
	title.theme_type_variation = &"TitleLabel"
	header.add_child(title)
	var header_gap: Control = Control.new()
	header_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(header_gap)
	var esc_cap: PanelContainer = UI.key_cap("Esc")
	esc_cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(esc_cap)
	back_button = Button.new()
	back_button.name = "BackButton"
	back_button.text = "닫기"
	back_button.custom_minimum_size = Vector2(120, 56)
	back_button.pressed.connect(close_panel)
	header.add_child(back_button)
	var columns: HBoxContainer = HBoxContainer.new()
	columns.add_theme_constant_override("separation", 20)
	columns.size_flags_vertical = Control.SIZE_EXPAND_FILL
	main.add_child(columns)
	var side_box: VBoxContainer = VBoxContainer.new()
	side_box.custom_minimum_size.x = 260
	side_box.add_theme_constant_override("separation", 10)
	columns.add_child(side_box)
	var group: ButtonGroup = ButtonGroup.new()
	for entry: Array in CATEGORIES:
		var button: Button = Button.new()
		button.name = String(entry[0]).capitalize() + "Category"
		button.text = String(entry[1])
		button.toggle_mode = true
		button.button_group = group
		button.theme_type_variation = &"TabButton"
		button.custom_minimum_size.y = 62
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.pressed.connect(_show_category.bind(String(entry[0])))
		side_box.add_child(button)
		category_buttons[entry[0]] = button
		category_icons[entry[0]] = UI.add_button_icon(button, String(entry[2]), 32)
	columns.add_child(VSeparator.new())
	var content: MarginContainer = MarginContainer.new()
	content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	columns.add_child(content)
	main.add_child(UI.key_hints([[["↑", "↓"], "항목"], [["←", "→"], "값 조절"], [["Tab"], "다음 칸"], [["Esc"], "닫기"]]))
	key_page = preload("res://scripts/key_settings.gd").new()
	key_page.name = "KeySettings"
	content.add_child(key_page)
	pages["keys"] = key_page
	var audio_page: VBoxContainer = VBoxContainer.new()
	audio_page.name = "AudioPage"
	audio_page.add_theme_constant_override("separation", 28)
	content.add_child(audio_page)
	pages["audio"] = audio_page
	audio_page.add_child(_section_label("음향"))
	for key: String in ["master", "bgm", "sfx"]:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 24)
		audio_page.add_child(row)
		var label: Label = Label.new()
		label.text = {"master": "전체 음량", "bgm": "배경음", "sfx": "효과음"}[key]
		label.custom_minimum_size.x = 160
		row.add_child(label)
		var slider: HSlider = HSlider.new()
		slider.name = key.to_upper() + "Slider"
		slider.min_value = 0
		slider.max_value = 100
		slider.step = 1
		slider.custom_minimum_size = Vector2(240, 44)
		slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		slider.focus_mode = Control.FOCUS_ALL
		slider.value_changed.connect(_volume_changed.bind(key))
		slider.drag_ended.connect(func(_changed: bool) -> void: get_node("/root/GameAudio").save_settings())
		row.add_child(slider)
		sliders[key] = slider
		var number: Label = Label.new()
		number.custom_minimum_size.x = 80
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		value_labels[key] = number
	mute_button = Button.new()
	mute_button.name = "MuteButton"
	mute_button.toggle_mode = true
	mute_button.custom_minimum_size = Vector2(300, 60)
	mute_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	mute_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	mute_button.text = "음소거: 끔" # Sized before the icon margin is copied.
	mute_button.toggled.connect(_mute_changed)
	audio_page.add_child(mute_button)
	UI.add_button_icon(mute_button, "mute", 32)
	var screen_page: VBoxContainer = VBoxContainer.new()
	screen_page.name = "ScreenPage"
	screen_page.add_theme_constant_override("separation", 28)
	content.add_child(screen_page)
	pages["screen"] = screen_page
	screen_page.add_child(_section_label("화면"))
	shake_button = CheckButton.new()
	shake_button.name = "ShakeButton"
	shake_button.text = "화면 흔들림 (보스 피격 · 폭발)"
	shake_button.custom_minimum_size.y = 56
	shake_button.toggled.connect(func(on: bool) -> void:
		get_node("/root/KeyBindings").set_screen_shake(on)
		get_node("/root/GameAudio").play_sound(&"ui"))
	screen_page.add_child(shake_button)
	# R3-1 (2026-10-20): window size, applied and saved at once.
	var size_label: Label = Label.new()
	size_label.text = "창 크기"
	screen_page.add_child(size_label)
	var size_row: HBoxContainer = HBoxContainer.new()
	size_row.add_theme_constant_override("separation", 14)
	screen_page.add_child(size_row)
	var size_group: ButtonGroup = ButtonGroup.new()
	for value: String in ["1280x720", "1600x900", "1920x1080", "fullscreen"]:
		var size_button: Button = Button.new()
		size_button.name = "Window" + value.capitalize().replace(" ", "")
		size_button.text = "전체 화면" if value == "fullscreen" else value.replace("x", " × ")
		size_button.toggle_mode = true
		size_button.button_group = size_group
		size_button.theme_type_variation = &"TabButton"
		size_button.custom_minimum_size = Vector2(190, 58)
		size_button.pressed.connect(func() -> void:
			get_node("/root/KeyBindings").set_window_size(value)
			get_node("/root/GameAudio").play_sound(&"ui"))
		size_row.add_child(size_button)
		window_buttons[value] = size_button


## _mint_focus and _with_keys are kept for old callers: the redesign uses one
## yellow focus ring everywhere, and every window has all categories.
func open_panel(origin: Control, _mint_focus: bool = false, _with_keys: bool = false) -> void:
	return_focus = origin
	for key: String in sliders:
		(sliders[key] as HSlider).set_value_no_signal(float(get_node("/root/GameAudio").settings[key]))
		(value_labels[key] as Label).text = "%d%%" % int(get_node("/root/GameAudio").settings[key])
	mute_button.set_pressed_no_signal(bool(get_node("/root/GameAudio").settings["muted"]))
	shake_button.set_pressed_no_signal(bool(get_node("/root/KeyBindings").screen_shake))
	for value: String in window_buttons: # None lit while the default window is kept.
		(window_buttons[value] as Button).set_pressed_no_signal(value == String(get_node("/root/KeyBindings").window_size))
	_update_mute_text()
	key_page.call("open_page")
	show()
	_show_category(category)
	(category_buttons[category] as Button).grab_focus()


func _show_category(which: String) -> void:
	category = which
	key_page.call("cancel_capture")
	for id: String in category_buttons: # set_pressed_no_signal skips the ButtonGroup.
		(category_buttons[id] as Button).set_pressed_no_signal(id == which)
	for id: String in pages:
		(pages[id] as Control).visible = id == which
	for id: String in category_icons: # White icon on the chosen (navy) tab.
		(category_icons[id] as TextureRect).self_modulate = Color.WHITE if id == which else UI.NAVY
	# UI list 19 (R3-1): → on a category goes into its page's first control.
	var first: Control = key_page.call("first_focus") as Control if which == "keys" else _first_focusable(pages[which] as Control) # Keys: this mode's tab (review R3-1).
	for id: String in category_buttons:
		var tab: Button = category_buttons[id]
		tab.focus_neighbor_right = tab.get_path_to(first) if first != null else NodePath()


func _first_focusable(node: Node) -> Control:
	for child: Node in node.get_children():
		if child is Control and not (child as Control).visible:
			continue
		if child is Control and (child as Control).focus_mode == Control.FOCUS_ALL:
			return child as Control
		var inner: Control = _first_focusable(child)
		if inner != null:
			return inner
	return null


func _section_label(text: String) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.theme_type_variation = &"SectionLabel"
	return label


func close_panel() -> void:
	get_node("/root/GameAudio").save_settings()
	get_node("/root/GameAudio").play_sound(&"ui_back")
	hide()
	closed.emit()
	if is_instance_valid(return_focus) and return_focus.focus_mode != Control.FOCUS_NONE and return_focus.is_visible_in_tree(): # Puzzle buttons are mouse-only.
		return_focus.grab_focus()


func handle_modal_input(event: InputEvent) -> void:
	if event is not InputEventKey:
		return
	if bool(key_page.call("is_capturing")):
		get_viewport().set_input_as_handled()
		if event.pressed:
			key_page.call("capture_input", event)
		return
	if event.pressed:
		if event.keycode == KEY_ESCAPE:
			if not event.echo:
				close_panel()
			get_viewport().set_input_as_handled()
		elif event.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()


func _volume_changed(value: float, key: String) -> void:
	(value_labels[key] as Label).text = "%d%%" % int(value)
	get_node("/root/GameAudio").set_volume(key, value)


func _mute_changed(value: bool) -> void:
	get_node("/root/GameAudio").set_muted(value)
	_update_mute_text()
	get_node("/root/GameAudio").play_sound(&"ui")


func _update_mute_text() -> void:
	mute_button.text = "음소거: 켬" if mute_button.button_pressed else "음소거: 끔"
