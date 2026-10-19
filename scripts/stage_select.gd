extends Control

signal stage_selected(stage_number: int)
signal back_requested

const HOME_SCENE_PATH: String = "res://scenes/home.tscn"
const MAIN_SCENE: PackedScene = preload("res://scenes/main.tscn")
const STAGE_PROGRESS: GDScript = preload("res://scripts/stage_progress.gd")
const MAP_PREVIEW: GDScript = preload("res://scripts/stage_map_preview.gd")
const UI: GDScript = preload("res://scripts/ui_style.gd")

const ARROW_STEPS: Dictionary = {KEY_LEFT: -1, KEY_RIGHT: 1, KEY_UP: -4, KEY_DOWN: 4}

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
	# Puzzle mode: buttons have no focus; keys are arrows (choose), ESC (back) and Enter (start) (B9c, 2026-10-19).
	for button: Button in stage_buttons + [play_button, back_button]:
		button.focus_mode = Control.FOCUS_NONE
	play_button.text = "시작"
	_style_screen()
	_refresh_progress_ui()


## UI redesign 2026-10-17 (S5): back button + title header, total stars chip,
## key hints. Card and detail texts stay as before.
func _style_screen() -> void:
	theme = UI.theme()
	($Background as ColorRect).color = UI.BG
	var title: Label = $Title
	title.text = "퍼즐 모드 · 스테이지 선택"
	title.remove_theme_font_override("font")
	title.add_theme_font_size_override("font_size", 40)
	title.offset_left = 150
	title.offset_top = 48
	var header_back: Button = Button.new()
	header_back.name = "HeaderBackButton"
	header_back.focus_mode = Control.FOCUS_NONE
	header_back.custom_minimum_size = Vector2(68, 60)
	header_back.tooltip_text = "뒤로 (Esc)"
	header_back.position = Vector2(64, 48)
	header_back.pressed.connect(_on_back_button_pressed)
	add_child(header_back)
	var arrow: TextureRect = UI.icon_rect("back", 32)
	header_back.add_child(arrow)
	arrow.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	arrow.offset_left = 18
	arrow.offset_top = 12
	arrow.offset_right = -18
	arrow.offset_bottom = -16
	back_button.hide() # The header button replaces the old bottom 뒤로.
	var stars_chip: PanelContainer = UI.chip("", UI.YELLOW, UI.NAVY, "star")
	stars_chip.name = "TotalStars"
	add_child(stars_chip)
	stars_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	stars_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	stars_chip.offset_right = -64
	stars_chip.offset_top = 60
	for button: Button in stage_buttons:
		button.add_theme_font_size_override("font_size", 20)
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.custom_minimum_size = Vector2(220, 116)
	var content: VBoxContainer = $StageDetail/Content
	(content.get_node("Number") as Label).remove_theme_font_override("font")
	(content.get_node("Number") as Label).add_theme_color_override("font_color", UI.TITLE)
	(content.get_node("Number") as Label).add_theme_font_size_override("font_size", 26)
	(content.get_node("Name") as Label).add_theme_font_size_override("font_size", 34)
	(content.get_node("State") as Label).add_theme_font_size_override("font_size", 20)
	(content.get_node("Records") as Label).add_theme_font_size_override("font_size", 24)
	play_button.theme_type_variation = &"CoralButton"
	play_button.custom_minimum_size.y = 76
	play_button.add_theme_font_size_override("font_size", 30)
	UI.add_button_icon(play_button, "arrow_right", 32)
	var hints: Control = UI.key_hints([[["←", "→", "↑", "↓"], "고르기"], [["Enter"], "시작"], [["Esc"], "뒤로"]])
	add_child(hints)
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hints.offset_left = 64
	hints.offset_bottom = -48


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
	get_node("/root/GameAudio").play_sound(&"ui_back")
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
	var star_sum: int = 0
	for stage_index: int in range(stage_buttons.size()):
		star_sum += STAGE_PROGRESS.best_stars(progress, stage_index, _coin_total(stage_index))
	var stars_chip: Node = get_node_or_null("TotalStars")
	if stars_chip != null:
		(stars_chip.find_child("Text", true, false) as Label).text = "%d / %d" % [star_sum, stage_buttons.size() * 3]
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


## Card look (UI redesign 2026-10-17): surface card with a thick bottom edge;
## the chosen card is white with the yellow ring, a locked one grey with a lock.
func _style_card(card: Button, chosen: bool, locked: bool) -> void:
	card.theme_type_variation = &"SelectedStage" if chosen else &"StageTile"
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var fill: Color = UI.DISABLED if locked else (Color.WHITE if chosen else (UI.SURFACE_2 if state == &"hover" else UI.SURFACE))
		var edge: Color = UI.DISABLED_TEXT if locked else (UI.YELLOW if chosen else UI.NAVY)
		var style: StyleBoxFlat = UI.flat(fill, edge, 5 if chosen else 3, 3 if locked else (9 if chosen else 7), 11)
		style.content_margin_left = 14.0
		style.content_margin_right = 8.0
		card.add_theme_stylebox_override(state, style)
	card.add_theme_color_override("font_color", UI.DISABLED_TEXT if locked else UI.NAVY)
	card.add_theme_color_override("font_hover_color", UI.DISABLED_TEXT if locked else UI.NAVY)
	var lock: Node = card.get_node_or_null("LockIcon")
	if locked and lock == null:
		var icon: TextureRect = UI.icon_rect("lock", 32, UI.DISABLED_TEXT)
		icon.name = "LockIcon"
		card.add_child(icon)
		icon.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		icon.position = Vector2(card.custom_minimum_size.x - 48, 14)
	elif not locked and lock != null:
		lock.queue_free()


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
	elif key.keycode in ARROW_STEPS:
		# Arrow keys move the chosen card on the 4-column grid (user request 2026-10-19).
		get_viewport().set_input_as_handled()
		var next: int = selected_stage_index + int(ARROW_STEPS[key.keycode])
		if next >= 0 and next < stage_buttons.size() and next != selected_stage_index:
			get_node("/root/GameAudio").play_sound(&"ui_move")
			_preview_stage(next)
