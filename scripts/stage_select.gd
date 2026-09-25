extends Control

signal stage_selected(stage_number: int)
signal back_requested

const HOME_SCENE_PATH: String = "res://scenes/home.tscn"
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STAGE_PROGRESS: GDScript = preload("res://scripts/stage_progress.gd")

@onready var stage_buttons: Array[Button] = [
	$CenterContainer/Menu/StageGrid/Stage1Button,
	$CenterContainer/Menu/StageGrid/Stage2Button,
	$CenterContainer/Menu/StageGrid/Stage3Button,
	$CenterContainer/Menu/StageGrid/Stage4Button,
	$CenterContainer/Menu/StageGrid/Stage5Button,
	$CenterContainer/Menu/StageGrid/Stage6Button,
	$CenterContainer/Menu/StageGrid/Stage7Button,
	$CenterContainer/Menu/StageGrid/Stage8Button,
	$CenterContainer/Menu/StageGrid/Stage9Button,
	$CenterContainer/Menu/StageGrid/Stage10Button,
	$CenterContainer/Menu/StageGrid/Stage11Button,
	$CenterContainer/Menu/StageGrid/Stage12Button,
	$CenterContainer/Menu/StageGrid/Stage13Button,
]


func _ready() -> void:
	stage_selected.connect(_on_stage_selected)
	back_requested.connect(_on_back_requested)
	_refresh_progress_ui()


func _on_stage_1_button_pressed() -> void:
	stage_selected.emit(1)


func _on_stage_2_button_pressed() -> void:
	stage_selected.emit(2)


func _on_stage_3_button_pressed() -> void:
	stage_selected.emit(3)


func _on_stage_4_button_pressed() -> void:
	stage_selected.emit(4)


func _on_stage_5_button_pressed() -> void:
	stage_selected.emit(5)


func _on_stage_6_button_pressed() -> void:
	stage_selected.emit(6)


func _on_stage_7_button_pressed() -> void:
	stage_selected.emit(7)


func _on_stage_8_button_pressed() -> void:
	stage_selected.emit(8)


func _on_stage_9_button_pressed() -> void:
	stage_selected.emit(9)


func _on_stage_10_button_pressed() -> void:
	stage_selected.emit(10)


func _on_stage_11_button_pressed() -> void:
	stage_selected.emit(11)


func _on_stage_12_button_pressed() -> void:
	stage_selected.emit(12)


func _on_stage_13_button_pressed() -> void:
	stage_selected.emit(13)


func _on_back_button_pressed() -> void:
	back_requested.emit()


func _on_back_requested() -> void:
	get_tree().change_scene_to_file(HOME_SCENE_PATH)


func _on_stage_selected(stage_number: int) -> void:
	var main_scene: Node = MAIN_SCENE.instantiate()
	var graph_editor: Node = main_scene.get_node("GraphEditor")
	graph_editor.set("initial_stage_index", stage_number - 1)

	var scene_tree: SceneTree = get_tree()
	var previous_scene: Node = scene_tree.current_scene
	scene_tree.root.add_child(main_scene)
	scene_tree.current_scene = main_scene
	previous_scene.queue_free()


func _refresh_progress_ui() -> void:
	var progress: Dictionary = STAGE_PROGRESS.load_progress()
	var highest_unlocked_stage: int = int(progress["highest_unlocked_stage"])
	var cleared_stages: PackedInt32Array = progress["cleared_stages"] as PackedInt32Array
	var best_coins: PackedInt32Array = progress["best_coins_by_stage"] as PackedInt32Array
	var best_scores: PackedInt32Array = progress["best_score_by_stage"] as PackedInt32Array
	var coin_totals: PackedInt32Array = progress["coin_totals_by_stage"] as PackedInt32Array

	for stage_index: int in range(stage_buttons.size()):
		var button: Button = stage_buttons[stage_index]
		button.custom_minimum_size.y = 108.0
		if cleared_stages.has(stage_index):
			button.text = "STAGE %d\nCoins: %d / %d\nScore: %d\nCLEARED" % [
				stage_index + 1,
				best_coins[stage_index],
				coin_totals[stage_index],
				best_scores[stage_index],
			]
			button.disabled = false
		elif stage_index <= highest_unlocked_stage:
			button.text = "STAGE %d" % (stage_index + 1)
			button.disabled = false
		else:
			button.text = "STAGE %d  LOCKED" % (stage_index + 1)
			button.disabled = true
