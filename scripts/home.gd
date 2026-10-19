extends Control

signal start_requested

const STAGE_SELECT_SCENE_PATH: String = "res://scenes/stage_select.tscn"
const AUDIO_SETTINGS: PackedScene = preload("res://scenes/audio_settings.tscn")
const UI: GDScript = preload("res://scripts/ui_style.gd")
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
	theme = UI.theme() # UI redesign 2026-10-17; home_theme.tres stays as the scene default.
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
	_style_home()
	start_button.grab_focus()


## UI redesign 2026-10-17 (S1·S2): look only. Node names, paths and focus
## order stay as they were.
func _style_home() -> void:
	($Background as ColorRect).color = UI.BG
	($TopRule as CanvasItem).hide()
	var menu: VBoxContainer = $CenterContainer/Menu
	var brand: Label = $Brand
	brand.reparent(menu, false) # The tagline sits under the logo.
	menu.move_child(brand, 1)
	brand.add_theme_color_override("font_color", UI.TITLE)
	brand.add_theme_font_size_override("font_size", 24)
	($CenterContainer/Menu/Title as Label).add_theme_color_override("font_color", UI.NAVY)
	($CenterContainer/Menu/KeyHint as CanvasItem).hide()
	for entry: Array in [[start_button, "person"], [online_button, "people"], [settings_button, "gear"]]:
		var button: Button = entry[0]
		button.custom_minimum_size.y = 76
		button.alignment = HORIZONTAL_ALIGNMENT_LEFT
		button.add_theme_font_size_override("font_size", 30)
		UI.add_button_icon(button, String(entry[1]), 32)
	var hints: Control = UI.key_hints([[["↑", "↓"], "고르기"], [["Enter"], "선택"], [["Esc"], "종료"]])
	add_child(hints)
	move_child(hints, quit_overlay.get_index()) # Overlays draw over it.
	hints.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	hints.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hints.offset_left = 64
	hints.offset_bottom = -48
	($GraphPanel/Content/Header/Formula as Label).add_theme_font_size_override("font_size", 26)
	# Quit dialog (S2a): navy dim, mint 계속하기 first, red 게임 종료.
	quit_overlay.color = UI.DIM
	($QuitOverlay/Center/Panel/Content/Title as Label).text = "게임을 끝낼까요?"
	($QuitOverlay/Center/Panel/Content/Title as Label).add_theme_font_size_override("font_size", 40)
	var quit_hint: Label = $QuitOverlay/Center/Panel/Content/Hint
	quit_hint.text = "저장된 진행도는 그대로 남아요."
	quit_hint.theme_type_variation = &"SubLabel"
	continue_button.text = "계속하기"
	continue_button.theme_type_variation = &"MintButton"
	quit_button.text = "게임 종료"
	quit_button.theme_type_variation = &"DangerButton"
	continue_button.get_parent().move_child(continue_button, 0)
	for button: Button in [continue_button, quit_button]:
		button.custom_minimum_size = Vector2(280, 68)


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
	get_node("/root/GameAudio").play_sound(&"ui_back")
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
	_style_mode_overlay()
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


## S2b: the two modes are cards with a picture and one line on what you do;
## 뒤로 and the key hints sit under them.
func _style_mode_overlay() -> void:
	mode_overlay.color = UI.DIM
	var content: VBoxContainer = mode_overlay.get_node("Center/Panel/Content")
	var title: Label = content.get_node("Title")
	title.text = "싱글플레이"
	title.add_theme_font_size_override("font_size", 40)
	(content.get_node("Hint") as CanvasItem).hide()
	(content.get_node("Actions") as HBoxContainer).add_theme_constant_override("separation", 32)
	_mode_card(puzzle_button, "graph", "퍼즐 모드", "그래프를 그려 길을 만들고\n코인을 모아 탈출해요")
	_mode_card(adventure_button, "flag", "모험 모드", "맵을 돌아다니며\n편집점에서 그래프를 바꿔요")
	var footer: HBoxContainer = HBoxContainer.new()
	footer.name = "Footer"
	footer.add_theme_constant_override("separation", 24)
	content.add_child(footer)
	mode_back_button.reparent(footer, false)
	mode_back_button.text = "뒤로"
	mode_back_button.theme_type_variation = &""
	mode_back_button.custom_minimum_size = Vector2(170, 60)
	mode_back_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	UI.add_button_icon(mode_back_button, "back", 28)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(spacer)
	var hints: Control = UI.key_hints([[["←", "→"], "고르기"], [["Enter"], "시작"], [["Esc"], "뒤로"]])
	hints.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	footer.add_child(hints)


func _mode_card(button: Button, icon_name: String, heading: String, description: String) -> void:
	button.theme_type_variation = &"CardButton"
	# The button keeps its name (checks and screen readers read it); the card
	# labels draw it, so the button's own text is transparent.
	button.text = heading
	for state: String in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(state, Color(0, 0, 0, 0))
	button.custom_minimum_size = Vector2(408, 250)
	button.tooltip_text = heading
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "CardContent"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 30
	box.offset_top = 26
	box.offset_right = -30
	box.offset_bottom = -30
	box.add_theme_constant_override("separation", 10)
	button.add_child(box)
	box.add_child(UI.icon_rect(icon_name, 64))
	var name_label: Label = Label.new()
	name_label.text = heading
	name_label.add_theme_font_size_override("font_size", 32)
	box.add_child(name_label)
	var info: Label = Label.new()
	info.text = description
	info.theme_type_variation = &"SubLabel"
	box.add_child(info)


## Tutorial (graph practice) entry (user decision 2026-10-11): a small corner
## button, not one of the three main menu buttons. Mouse only, so the menu's
## arrow-key navigation is unchanged; overlays drawn later cover it.
func _build_tutorial_button() -> void:
	var button: Button = Button.new()
	button.name = "TutorialButton"
	button.text = "튜토리얼 · 그래프 연습"
	button.tooltip_text = "그래프 연습: 함수 모양을 직접 그려 보며 익힙니다"
	button.focus_mode = Control.FOCUS_NONE
	button.custom_minimum_size = Vector2(0, 60)
	# Coin yellow: a color none of the three menu buttons use (user request 2026-10-11).
	button.theme_type_variation = &"YellowButton"
	button.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	button.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	button.grow_vertical = Control.GROW_DIRECTION_BEGIN
	button.offset_right = -64.0
	button.offset_bottom = -40.0
	add_child(button)
	UI.add_button_icon(button, "graph", 28)
	remove_child(button)
	button.pressed.connect(func() -> void:
		if quit_overlay.visible or audio_settings.visible or mode_overlay.visible:
			return
		get_node("/root/GameAudio").play_sound(&"ui")
		get_tree().change_scene_to_file("res://scenes/tutorial.tscn"))
	add_child(button)
	move_child(button, quit_overlay.get_index()) # Below the quit / mode / audio overlays.


func _close_mode_overlay() -> void:
	get_node("/root/GameAudio").play_sound(&"ui_back")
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
	var width: float = clampf(size.x * 0.31, 480, 620)
	menu.custom_minimum_size.x = width
	for button: Button in [start_button, settings_button, online_button]:
		button.custom_minimum_size.x = width
	var title_label: Label = $CenterContainer/Menu/Title
	var title_size: int = int(clampf(size.x * 0.045, 56, 84))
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
