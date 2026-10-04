extends Control

signal start_requested

const STAGE_SELECT_SCENE_PATH: String = "res://scenes/stage_select.tscn"
const AUDIO_SETTINGS: PackedScene = preload("res://scenes/audio_settings.tscn")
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
	for button: Button in [start_button, settings_button]:
		var other: Button = settings_button if button == start_button else start_button
		button.focus_neighbor_top = button.get_path_to(other)
		button.focus_neighbor_bottom = button.get_path_to(other)
		button.focus_next = button.get_path_to(other)
		button.focus_previous = button.get_path_to(other)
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
			quit_overlay.show()
			continue_button.grab_focus()


func _close_quit_dialog() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	quit_overlay.hide()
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
	audio_settings.call("open_panel", settings_button)


func _audio_settings_closed() -> void:
	start_button.disabled = false
	settings_button.disabled = false
