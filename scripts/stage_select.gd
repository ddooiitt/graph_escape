extends Control

signal stage_selected(stage_number: int)
signal back_requested

const HOME_SCENE_PATH: String = "res://scenes/home.tscn"
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STAGE_PROGRESS: GDScript = preload("res://scripts/stage_progress.gd")
const MAP_PREVIEW: GDScript = preload("res://scripts/stage_map_preview.gd")

var selected_stage_index: int = 0
var progress_data: Dictionary = {}
var map_preview: Control

@onready var play_button: Button = $StageDetail/Content/PlayButton
@onready var back_button: Button = $CenterContainer/Menu/BackContainer/BackButton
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
	$CenterContainer/Menu/StageGrid/Stage14Button,
	$CenterContainer/Menu/StageGrid/Stage15Button,
	$CenterContainer/Menu/StageGrid/Stage16Button,
]


func _ready() -> void:
	get_node("/root/GameAudio").request_music(&"menu")
	stage_selected.connect(_on_stage_selected)
	back_requested.connect(_on_back_requested)
	map_preview = MAP_PREVIEW.new() as Control
	map_preview.name = "MapPreview"
	map_preview.custom_minimum_size = Vector2(0, 180)
	map_preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	$StageDetail/Content.add_child(map_preview)
	$StageDetail/Content.move_child(map_preview, 3)
	$StageDetail/Content.add_theme_constant_override("separation", 12)
	_refresh_progress_ui()
	for index: int in range(stage_buttons.size()):
		stage_buttons[index].focus_entered.connect(_preview_stage.bind(index))
	stage_buttons[selected_stage_index].grab_focus()


func _on_stage_1_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(0)


func _on_stage_2_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(1)


func _on_stage_3_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(2)


func _on_stage_4_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(3)


func _on_stage_5_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(4)


func _on_stage_6_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(5)


func _on_stage_7_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(6)


func _on_stage_8_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(7)


func _on_stage_9_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(8)


func _on_stage_10_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(9)


func _on_stage_11_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(10)


func _on_stage_12_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(11)


func _on_stage_13_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(12)


func _on_stage_14_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(13)


func _on_stage_15_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(14)


func _on_stage_16_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	_preview_stage(15)


func _on_back_button_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	back_requested.emit()


func _on_back_requested() -> void:
	get_tree().change_scene_to_file(HOME_SCENE_PATH)


func _on_stage_selected(stage_number: int) -> void:
	if _is_stage_locked(stage_number - 1):
		return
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
	_apply_progress_ui(progress)


func _apply_progress_ui(progress: Dictionary) -> void:
	progress_data = progress
	var highest_unlocked_stage: int = int(progress["highest_unlocked_stage"])
	var cleared_stages: PackedInt32Array = progress["cleared_stages"] as PackedInt32Array
	var best_coins: PackedInt32Array = progress["best_coins_by_stage"] as PackedInt32Array
	var best_scores: PackedInt32Array = progress["best_score_by_stage"] as PackedInt32Array
	var coin_totals: PackedInt32Array = progress["coin_totals_by_stage"] as PackedInt32Array

	for stage_index: int in range(stage_buttons.size()):
		var button: Button = stage_buttons[stage_index]
		button.set_meta("locked", stage_index > highest_unlocked_stage)
		if cleared_stages.has(stage_index):
			button.text = "%02d   ✓\nCOINS %d/%d   ·   %d PT" % [
				stage_index + 1,
				best_coins[stage_index],
				coin_totals[stage_index],
				best_scores[stage_index],
			]
			button.disabled = false
		elif stage_index <= highest_unlocked_stage:
			button.text = "%02d\n—" % (stage_index + 1)
			button.disabled = false
		else:
			button.text = "%02d\nLOCKED" % (stage_index + 1)
			# Locked stages remain selectable for their preview, but cannot be entered.
			button.disabled = false
	_preview_stage(clampi(highest_unlocked_stage, 0, stage_buttons.size() - 1))


func _preview_stage(index: int) -> void:
	selected_stage_index = index
	for button_index: int in range(stage_buttons.size()):
		stage_buttons[button_index].theme_type_variation = &"SelectedStage" if button_index == index else &"StageTile"
	var stage_scene: PackedScene = load("res://stages/stage_%d.tscn" % (index + 1)) as PackedScene
	var stage: EscapeStage = stage_scene.instantiate() as EscapeStage
	var cleared: PackedInt32Array = progress_data["cleared_stages"] as PackedInt32Array
	var best_coins: PackedInt32Array = progress_data["best_coins_by_stage"] as PackedInt32Array
	var best_scores: PackedInt32Array = progress_data["best_score_by_stage"] as PackedInt32Array
	var locked: bool = _is_stage_locked(index)
	var coin_total: int = 0
	for node: Node in stage.find_children("*", "Area2D", true, false):
		if node.get_script() == preload("res://scripts/coin.gd"):
			coin_total += int(node.get("value"))
	$StageDetail/Content/Number.text = "STAGE %02d" % (index + 1)
	$StageDetail/Content/Name.text = stage.data.stage_title.get_slice(" · ", 1)
	$StageDetail/Content/State.text = "LOCKED" if locked else ("CLEARED" if cleared.has(index) else "READY")
	$StageDetail/Content/Records.text = "BEST COINS    %d / %d\nBEST SCORE    %d" % [
		best_coins[index], coin_total, best_scores[index],
	]
	$StageDetail/Content/PlayButton.disabled = locked
	_update_focus_navigation()
	map_preview.call("set_stage", stage)
	stage.free()


func _update_focus_navigation() -> void:
	var columns: int = $CenterContainer/Menu/StageGrid.columns
	var last_index: int = stage_buttons.size() - 1
	var selected: Button = stage_buttons[selected_stage_index]
	var next_action: Button = back_button if play_button.disabled else play_button
	for index: int in range(stage_buttons.size()):
		var card: Button = stage_buttons[index]
		card.focus_mode = Control.FOCUS_ALL
		# Preserve the existing +/-1 and +/-columns Stage selection rules.
		card.focus_neighbor_left = card.get_path_to(stage_buttons[maxi(0, index - 1)])
		card.focus_neighbor_top = card.get_path_to(stage_buttons[maxi(0, index - columns)])
		card.focus_neighbor_right = card.get_path_to(next_action if index == last_index else stage_buttons[index + 1])
		card.focus_neighbor_bottom = card.get_path_to(back_button if index == last_index else stage_buttons[mini(last_index, index + columns)])
	play_button.focus_mode = Control.FOCUS_ALL
	back_button.focus_mode = Control.FOCUS_ALL
	play_button.focus_neighbor_left = play_button.get_path_to(selected)
	play_button.focus_neighbor_top = play_button.get_path_to(selected)
	play_button.focus_neighbor_right = play_button.get_path_to(back_button)
	play_button.focus_neighbor_bottom = play_button.get_path_to(back_button)
	back_button.focus_neighbor_left = back_button.get_path_to(selected)
	back_button.focus_neighbor_top = back_button.get_path_to(selected)
	back_button.focus_neighbor_right = back_button.get_path_to(next_action if next_action != back_button else selected)
	back_button.focus_neighbor_bottom = back_button.get_path_to(selected)


func _on_play_button_pressed() -> void:
	if not _is_stage_locked(selected_stage_index):
		get_node("/root/GameAudio").play_sound(&"ui")
		stage_selected.emit(selected_stage_index + 1)


func _is_stage_locked(index: int) -> bool:
	return index < 0 or index >= stage_buttons.size() or bool(stage_buttons[index].get_meta("locked", true))


func _input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	var key: InputEventKey = event as InputEventKey
	if key.keycode == KEY_ESCAPE:
		# Scene changes detach this node immediately, so consume input first.
		get_viewport().set_input_as_handled()
		_on_back_button_pressed()
		return
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		# Buttons use native ui_accept; cards retain Enter/Space = Stage entry.
		if back_button.has_focus() or play_button.has_focus():
			return
		get_viewport().set_input_as_handled()
		_on_play_button_pressed()
	elif key.keycode in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN]:
		return # Native focus neighbors update the preview through focus_entered.
	else:
		return
