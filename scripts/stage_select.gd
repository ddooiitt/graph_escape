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
var _coin_totals: Dictionary[int, int] = {} # Current Stage Coin totals, one rule for card and detail (B9d).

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
	# Puzzle mode: buttons are mouse only; keys are ESC (back) and Enter (start) (B9c).
	for button: Button in stage_buttons + [play_button, back_button]:
		button.focus_mode = Control.FOCUS_NONE
	play_button.text = "시작"
	_refresh_progress_ui()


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

	for stage_index: int in range(stage_buttons.size()):
		var button: Button = stage_buttons[stage_index]
		button.set_meta("locked", stage_index > highest_unlocked_stage)
		if cleared_stages.has(stage_index):
			button.text = "%02d   %s\n코인 %d/%d   ·   %d점" % [
				stage_index + 1,
				STAGE_PROGRESS.star_text(STAGE_PROGRESS.best_stars(progress, stage_index, _coin_total(stage_index))),
				best_coins[stage_index],
				_coin_total(stage_index),
				best_scores[stage_index],
			]
			button.disabled = false
		elif stage_index <= highest_unlocked_stage:
			button.text = "%02d\n—" % (stage_index + 1)
			button.disabled = false
		else:
			button.text = "%02d\n잠김" % (stage_index + 1)
			# Locked stages remain selectable for their preview, but cannot be entered.
			button.disabled = false
	# Back from a Stage: open on it (user request 2026-10-10); else the newest unlocked.
	var last_played: int = int(STAGE_PROGRESS.last_played_stage)
	var opening: int = last_played if last_played >= 0 and last_played <= highest_unlocked_stage else highest_unlocked_stage
	_preview_stage(clampi(opening, 0, stage_buttons.size() - 1))


func _preview_stage(index: int) -> void:
	selected_stage_index = index
	for button_index: int in range(stage_buttons.size()):
		_style_card(stage_buttons[button_index], button_index == index, _is_stage_locked(button_index))
	var stage_scene: PackedScene = load("res://stages/stage_%d.tscn" % (index + 1)) as PackedScene
	var stage: EscapeStage = stage_scene.instantiate() as EscapeStage
	var cleared: PackedInt32Array = progress_data["cleared_stages"] as PackedInt32Array
	var best_coins: PackedInt32Array = progress_data["best_coins_by_stage"] as PackedInt32Array
	var best_scores: PackedInt32Array = progress_data["best_score_by_stage"] as PackedInt32Array
	var locked: bool = _is_stage_locked(index)
	var coin_total: int = _coin_total(index)
	$StageDetail/Content/Number.text = "스테이지 %d" % (index + 1)
	$StageDetail/Content/Name.text = stage.data.stage_title.get_slice(" · ", 1)
	$StageDetail/Content/State.text = "잠김" if locked else ("클리어" if cleared.has(index) else "도전 가능")
	var stars: int = STAGE_PROGRESS.best_stars(progress_data, index, coin_total)
	$StageDetail/Content/Records.text = "별점    %s\n최고 코인    %d / %d\n최고 점수    %d" % [
		STAGE_PROGRESS.star_text(stars), best_coins[index], coin_total, best_scores[index],
	]
	$StageDetail/Content/PlayButton.disabled = locked
	map_preview.call("set_stage", stage)
	stage.free()


## Coin total of the Stage as it is now (saved totals can be missing or from an
## older layout), so a card and its detail always show the same stars.
func _coin_total(index: int) -> int:
	if not _coin_totals.has(index):
		var stage: Node = (load("res://stages/stage_%d.tscn" % (index + 1)) as PackedScene).instantiate()
		var total: int = 0
		for node: Node in stage.find_children("*", "Area2D", true, false):
			if node.get_script() == preload("res://scripts/coin.gd"):
				total += int(node.get("value"))
		stage.free()
		_coin_totals[index] = total
	return _coin_totals[index]


## Adventure card look (B9c): cream card, Navy edge; the selection gets the Coral edge.
func _style_card(card: Button, chosen: bool, locked: bool) -> void:
	card.theme_type_variation = &"SelectedStage" if chosen else &"StageTile"
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("e6dccb") if locked else (Color("fbe2c4") if state == &"hover" and not chosen else Color("f8ead5"))
		style.border_color = Color("e2725b") if chosen else Color("21384f")
		style.set_border_width_all(4 if chosen else 1)
		style.set_corner_radius_all(10)
		style.content_margin_left = 12.0
		style.content_margin_right = 12.0
		card.add_theme_stylebox_override(state, style)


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
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		_on_play_button_pressed()
