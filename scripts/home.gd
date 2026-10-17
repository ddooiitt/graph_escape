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
# Single-player mode window: puzzle mode or the Single Adventure (SA0, 2026-10-13).
var mode_overlay: ColorRect
var puzzle_button: Button
var adventure_button: Button
var mode_back_button: Button


func _ready() -> void:
	get_node("/root/GameAudio").request_music(&"menu")
	audio_settings = AUDIO_SETTINGS.instantiate() as Control
	add_child(audio_settings)
	_build_mode_overlay() # Copy the quit dialog before its red Quit styling below.
	_build_tutorial_button()
	settings_button.pressed.connect(_open_audio_settings)
	audio_settings.connect("closed", _audio_settings_closed)
	online_button.pressed.connect(func() -> void:
		if not quit_overlay.visible and not audio_settings.visible and not mode_overlay.visible:
			get_tree().change_scene_to_file("res://scenes/online_transport.tscn")
	)
	var menu_buttons: Array[Button] = [start_button, online_button, settings_button]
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
		if mode_overlay.visible:
			_close_mode_overlay()
		elif quit_overlay.visible:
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
	if quit_overlay.visible or audio_settings.visible:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	_set_menu_enabled(false)
	mode_overlay.show()
	puzzle_button.grab_focus()


## Same panel/buttons as the quit dialog: 퍼즐 모드 enters the SP Stage Select.
func _build_mode_overlay() -> void:
	mode_overlay = quit_overlay.duplicate() as ColorRect
	mode_overlay.name = "ModeOverlay"
	add_child(mode_overlay)
	(mode_overlay.get_node("Center/Panel/Content/Title") as Label).text = "싱글플레이 · 모드 선택"
	(mode_overlay.get_node("Center/Panel/Content/Hint") as Label).text = "ESC를 누르면 홈으로 돌아갑니다."
	puzzle_button = mode_overlay.get_node("Center/Panel/Content/Actions/QuitButton") as Button
	puzzle_button.name = "PuzzleButton"
	puzzle_button.text = "퍼즐 모드"
	puzzle_button.theme_type_variation = &"CoralButton"
	mode_back_button = mode_overlay.get_node("Center/Panel/Content/Actions/ContinueButton") as Button
	mode_back_button.name = "ModeBackButton"
	mode_back_button.text = "뒤로"
	mode_back_button.theme_type_variation = &""
	adventure_button = puzzle_button.duplicate() as Button
	adventure_button.name = "AdventureButton"
	adventure_button.text = "모험 모드"
	puzzle_button.add_sibling(adventure_button)
	var order: Array[Button] = [puzzle_button, adventure_button, mode_back_button]
	for index: int in range(order.size()):
		var button: Button = order[index]
		var next_path: NodePath = button.get_path_to(order[(index + 1) % order.size()])
		var previous_path: NodePath = button.get_path_to(order[(index + order.size() - 1) % order.size()])
		button.focus_neighbor_left = previous_path
		button.focus_neighbor_right = next_path
		button.focus_neighbor_top = previous_path
		button.focus_neighbor_bottom = next_path
		button.focus_next = next_path
		button.focus_previous = previous_path
	adventure_button.pressed.connect(func() -> void:
		get_node("/root/GameAudio").play_sound(&"ui")
		get_tree().change_scene_to_file("res://scenes/single_adventure_select.tscn"))
	puzzle_button.pressed.connect(func() -> void:
		mode_overlay.hide()
		start_requested.emit()
	)
	mode_back_button.pressed.connect(_close_mode_overlay)


## Tutorial (graph practice) entry (user decision 2026-10-11): a small corner
## button, not one of the three main menu buttons. Mouse only, so the menu's
## arrow-key navigation is unchanged; overlays drawn later cover it.
func _build_tutorial_button() -> void:
	var button: Button = Button.new()
	button.name = "TutorialButton"
	button.text = "튜토리얼"
	button.tooltip_text = "그래프 연습: 함수 모양을 직접 그려 보며 익힙니다"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(170, 52)
	button.add_theme_font_size_override("font_size", 20)
	# Coin yellow: a color none of the three menu buttons use (user request 2026-10-11).
	for state: StringName in [&"normal", &"hover", &"pressed"]:
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("edc76b") if state == &"normal" else (Color("f3d68a") if state == &"hover" else Color("d9ae4f"))
		style.border_color = Color("21384f")
		style.set_border_width_all(2)
		style.border_width_bottom = 5
		style.set_corner_radius_all(10)
		button.add_theme_stylebox_override(state, style)
	button.add_theme_color_override("font_color", Color("21384f"))
	button.add_theme_color_override("font_hover_color", Color("21384f"))
	button.add_theme_color_override("font_pressed_color", Color("21384f"))
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	button.offset_right = -28.0
	button.offset_bottom = -24.0
	button.pressed.connect(func() -> void:
		if quit_overlay.visible or audio_settings.visible or mode_overlay.visible:
			return
		get_node("/root/GameAudio").play_sound(&"ui")
		get_tree().change_scene_to_file("res://scenes/tutorial.tscn"))
	add_child(button)
	move_child(button, quit_overlay.get_index()) # Below the quit / mode / audio overlays.


func _close_mode_overlay() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	mode_overlay.hide()
	_set_menu_enabled(true)
	start_button.grab_focus()


func _set_menu_enabled(enabled: bool) -> void:
	for button: Button in [start_button, settings_button, online_button]:
		button.disabled = not enabled
		button.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE


func _on_start_requested() -> void:
	if quit_overlay.visible or audio_settings.visible:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	get_tree().change_scene_to_file(STAGE_SELECT_SCENE_PATH)


func _open_audio_settings() -> void:
	if quit_overlay.visible or mode_overlay.visible:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	start_button.disabled = true
	settings_button.disabled = true
	online_button.disabled = true
	audio_settings.call("open_panel", settings_button, false, true)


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
