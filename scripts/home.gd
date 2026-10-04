extends Control

signal start_requested

const STAGE_SELECT_SCENE_PATH: String = "res://scenes/stage_select.tscn"

@onready var start_button: Button = $CenterContainer/Menu/StartButton
@onready var quit_overlay: Control = $QuitOverlay
@onready var quit_button: Button = $QuitOverlay/Center/Panel/Content/Actions/QuitButton
@onready var continue_button: Button = $QuitOverlay/Center/Panel/Content/Actions/ContinueButton


func _ready() -> void:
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
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if quit_overlay.visible:
			_close_quit_dialog()
		else:
			start_button.disabled = true
			start_button.focus_mode = Control.FOCUS_NONE
			quit_overlay.show()
			continue_button.grab_focus()


func _close_quit_dialog() -> void:
	quit_overlay.hide()
	start_button.disabled = false
	start_button.focus_mode = Control.FOCUS_ALL
	start_button.grab_focus()


func _on_quit_pressed() -> void:
	get_tree().quit()


func _on_start_button_pressed() -> void:
	start_requested.emit()


func _on_start_requested() -> void:
	if quit_overlay.visible:
		return
	get_tree().change_scene_to_file(STAGE_SELECT_SCENE_PATH)
