extends Control

signal start_requested

const STAGE_SELECT_SCENE_PATH: String = "res://scenes/stage_select.tscn"


func _ready() -> void:
	start_requested.connect(_on_start_requested)
	$CenterContainer/Menu/StartButton.grab_focus()


func _on_start_button_pressed() -> void:
	start_requested.emit()


func _on_start_requested() -> void:
	get_tree().change_scene_to_file(STAGE_SELECT_SCENE_PATH)
