extends ColorRect

signal closed

var sliders: Dictionary = {}
var value_labels: Dictionary = {}
var mute_button: Button
var back_button: Button
var panel: PanelContainer
var return_focus: Control


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	z_index = 100
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(520, 380)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 24)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)
	var title: Label = Label.new()
	title.text = "오디오 설정"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	box.add_child(title)
	var controls: Array[Control] = []
	for key: String in ["master", "bgm", "sfx"]:
		var row: HBoxContainer = HBoxContainer.new()
		row.add_theme_constant_override("separation", 16)
		box.add_child(row)
		var label: Label = Label.new()
		label.text = {"master": "전체 음량", "bgm": "배경음", "sfx": "효과음"}[key]
		label.custom_minimum_size.x = 100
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
		controls.append(slider)
		var number: Label = Label.new()
		number.custom_minimum_size.x = 36
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		row.add_child(number)
		value_labels[key] = number
	mute_button = Button.new()
	mute_button.name = "MuteButton"
	mute_button.toggle_mode = true
	mute_button.custom_minimum_size.y = 48
	mute_button.toggled.connect(_mute_changed)
	box.add_child(mute_button)
	controls.append(mute_button)
	back_button = Button.new()
	back_button.name = "BackButton"
	back_button.text = "뒤로"
	back_button.custom_minimum_size.y = 48
	back_button.pressed.connect(close_panel)
	box.add_child(back_button)
	controls.append(back_button)
	for index: int in range(controls.size()):
		var control: Control = controls[index]
		control.focus_neighbor_top = control.get_path_to(controls[posmod(index - 1, controls.size())])
		control.focus_neighbor_bottom = control.get_path_to(controls[(index + 1) % controls.size()])
		control.focus_previous = control.focus_neighbor_top
		control.focus_next = control.focus_neighbor_bottom


func open_panel(origin: Control, mint_focus: bool = false) -> void:
	return_focus = origin
	for key: String in sliders:
		(sliders[key] as HSlider).set_value_no_signal(float(get_node("/root/GameAudio").settings[key]))
		(value_labels[key] as Label).text = str(int(get_node("/root/GameAudio").settings[key]))
	mute_button.set_pressed_no_signal(bool(get_node("/root/GameAudio").settings["muted"]))
	_update_mute_text()
	var focus: StyleBoxFlat = origin.get_theme_stylebox("focus", "Button").duplicate() as StyleBoxFlat
	if focus != null:
		if mint_focus:
			focus.border_color = Color("#73e0cc")
			focus.set_border_width_all(2)
		for slider: HSlider in sliders.values():
			slider.add_theme_stylebox_override("focus", focus)
		for button: Button in [mute_button, back_button]:
			button.add_theme_stylebox_override("focus", focus)
	show()
	(sliders["master"] as HSlider).grab_focus()


func close_panel() -> void:
	get_node("/root/GameAudio").save_settings()
	get_node("/root/GameAudio").play_sound(&"ui")
	hide()
	closed.emit()
	if is_instance_valid(return_focus) and return_focus.focus_mode != Control.FOCUS_NONE: # Puzzle buttons are mouse-only.
		return_focus.grab_focus()


func handle_modal_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		if event.keycode == KEY_ESCAPE:
			if not event.echo:
				close_panel()
			get_viewport().set_input_as_handled()
		elif event.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_TAB, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
			get_viewport().set_input_as_handled()


func _volume_changed(value: float, key: String) -> void:
	(value_labels[key] as Label).text = str(int(value))
	get_node("/root/GameAudio").set_volume(key, value)


func _mute_changed(value: bool) -> void:
	get_node("/root/GameAudio").set_muted(value)
	_update_mute_text()
	get_node("/root/GameAudio").play_sound(&"ui")


func _update_mute_text() -> void:
	mute_button.text = "음소거: 켬" if mute_button.button_pressed else "음소거: 끔"
