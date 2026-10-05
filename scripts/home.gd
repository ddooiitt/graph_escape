extends Control

signal start_requested

const STAGE_SELECT_SCENE_PATH: String = "res://scenes/stage_select.tscn"
const AUDIO_SETTINGS: PackedScene = preload("res://scenes/audio_settings.tscn")
@onready var online_button: Button = $CenterContainer/Menu/OnlineButton
var audio_settings: Control
@onready var settings_button: Button = $CenterContainer/Menu/SettingsButton

@onready var start_button: Button = $CenterContainer/Menu/StartButton
@onready var quit_overlay: Control = $QuitOverlay
@onready var quit_button: Button = $QuitOverlay/Center/Panel/Content/Actions/QuitButton
@onready var continue_button: Button = $QuitOverlay/Center/Panel/Content/Actions/ContinueButton


func _ready() -> void:
	get_node("/root/GameAudio").request_music(&"menu")
	audio_settings = AUDIO_SETTINGS.instantiate() as Control
	add_child(audio_settings)
	settings_button.pressed.connect(_open_audio_settings)
	audio_settings.connect("closed", _audio_settings_closed)
	online_button.pressed.connect(func() -> void:
		if not quit_overlay.visible and not audio_settings.visible:
			get_tree().change_scene_to_file("res://scenes/online_transport.tscn")
	)
	var menu_buttons: Array[Button] = [start_button, settings_button, online_button]
	for index: int in range(menu_buttons.size()):
		var button: Button = menu_buttons[index]
		button.focus_next = button.get_path_to(menu_buttons[(index + 1) % menu_buttons.size()])
		button.focus_previous = button.get_path_to(menu_buttons[posmod(index - 1, menu_buttons.size())])
		button.focus_neighbor_bottom = button.focus_next
		button.focus_neighbor_top = button.focus_previous
	resized.connect(_layout_home)
	_layout_home()
	start_requested.connect(_on_start_requested)
	quit_button.pressed.connect(_on_quit_pressed)
	continue_button.pressed.connect(_close_quit_dialog)
	# Reuse Home's button shape and yellow focus outline with a red quit fill.
	for state: String in ["normal", "hover", "pressed"]:
		var style: StyleBoxFlat = quit_button.get_theme_stylebox(state).duplicate() as StyleBoxFlat
		style.bg_color = Color("8b3444") if state == "normal" else (Color("a34252") if state == "hover" else Color("6e2938"))
		style.border_color = Color("e7848d")
		quit_button.add_theme_stylebox_override(state, style)
	start_button.grab_focus()


func _input(event: InputEvent) -> void:
	if audio_settings.visible:
		audio_settings.call("handle_modal_input", event)
		return
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if quit_overlay.visible:
			_close_quit_dialog()
		else:
			start_button.disabled = true
			start_button.focus_mode = Control.FOCUS_NONE
			settings_button.disabled = true
			settings_button.focus_mode = Control.FOCUS_NONE
			online_button.disabled = true
			quit_overlay.show()
			continue_button.grab_focus()


func _close_quit_dialog() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	quit_overlay.hide()
	online_button.disabled = false
	start_button.disabled = false
	start_button.focus_mode = Control.FOCUS_ALL
	settings_button.disabled = false
	settings_button.focus_mode = Control.FOCUS_ALL
	start_button.grab_focus()


func _on_quit_pressed() -> void:
	get_node("/root/GameAudio").save_settings()
	get_tree().quit()


func _on_start_button_pressed() -> void:
	start_requested.emit()


func _on_start_requested() -> void:
	if quit_overlay.visible or audio_settings.visible:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	get_tree().change_scene_to_file(STAGE_SELECT_SCENE_PATH)


func _open_audio_settings() -> void:
	if quit_overlay.visible:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	start_button.disabled = true
	settings_button.disabled = true
	online_button.disabled = true
	audio_settings.call("open_panel", settings_button)


func _audio_settings_closed() -> void:
	online_button.disabled = false
	start_button.disabled = false
	settings_button.disabled = false


func _layout_home() -> void:
	var menu: Control = $CenterContainer/Menu
	var width: float = size.x * 0.38
	menu.custom_minimum_size.x = width
	for button: Button in [start_button, settings_button, online_button]:
		button.custom_minimum_size.x = width
	var title_label: Label = $CenterContainer/Menu/Title
	var title_size: int = int(clampf(size.x * 0.04, 48, 76))
	title_label.add_theme_font_size_override("font_size", title_size)
	# A literal CRLF in the scene produces an extra blank line in Label.
	title_label.text = "GRAPH\nESCAPE"
	title_label.add_theme_constant_override("line_spacing", 0)
	($CenterContainer as Control).offset_left = size.x * 0.055
	($CenterContainer as Control).offset_right = -size.x * 0.025
	($CenterContainer as Control).offset_top = 120
	($CenterContainer as Control).offset_bottom = -40
	($GraphPanel as Control).offset_right = -size.x * 0.055
	($GraphPanel as Control).offset_top = -size.y * 0.30
	($GraphPanel as Control).offset_bottom = size.y * 0.30
	($GraphPanel/Content/Diagram as Control).custom_minimum_size.y = size.y * 0.38
