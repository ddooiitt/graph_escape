extends Control
## Tutorial (graph practice) mode (T1, 2026-10-11). Entered from the yellow
## Home corner button. Step cards slide like the Adventure Stage Select: drag or
## click a card (or ← →), then start. Every step is open (user decision).
## ESC: inside a step opens the menu (계속하기 / 오디오 설정 / 튜토리얼 선택), on the cards goes Home.

const HOME_SCENE_PATH: String = "res://scenes/home.tscn"
const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
const STEPS: GDScript = preload("res://scripts/tutorial_steps.gd")
const FREE_GRAPH: GDScript = preload("res://scripts/tutorial_free_graph.gd")
const PROGRESS: GDScript = preload("res://scripts/tutorial_progress.gd")
const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const SCENE_PATH: String = "res://scenes/tutorial.tscn"
const CARD_SIZE: Vector2 = Vector2(280, 200)
const CARD_GAP: float = 36.0
const CLICK_SLOP: float = 8.0
const HOLD_DELAY: float = 0.4 # Holding ← →: one card, a pause, then a quick run.
const HOLD_REPEAT: float = 0.08
const PAUSE_THEME: Theme = preload("res://themes/prototype_ui_theme.tres") # Puzzle pause window.
const AUDIO_SETTINGS: PackedScene = preload("res://scenes/audio_settings.tscn")
const NAVY: Color = Color("21384f")

var select_view: Control
var strip_view: Control
var cards: Array[PanelContainer] = []
var notice: Label
var start_button: Button
var step_view: Control # The running step (free graph now; practice steps in T2).
var menu: ColorRect # ESC menu over a running step.
var menu_audio_button: Button
var audio_settings: Control
var selected: int = 0
var scroll: float = 0.0
var dragging: bool = false
var _drag_start_x: float = 0.0
var _drag_start_scroll: float = 0.0
var hold_direction: int = 0
var hold_time: float = 0.0


func _ready() -> void:
	theme = WARM_THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("/root/GameAudio").request_music(&"menu")
	var background: ColorRect = ColorRect.new()
	background.color = Color("fff3df")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	select_view = Control.new()
	select_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(select_view)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	select_view.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1000, 0)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 20)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	var title: Label = Label.new()
	title.text = "튜토리얼"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	var subtitle: Label = Label.new()
	subtitle.text = "그래프 연습 · 함수 모양을 직접 그려 보며 익힙니다. 모든 단계를 바로 고를 수 있습니다."
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	box.add_child(subtitle)
	strip_view = Control.new()
	strip_view.custom_minimum_size = Vector2(960, CARD_SIZE.y + 20)
	strip_view.clip_contents = true
	strip_view.mouse_filter = Control.MOUSE_FILTER_STOP
	strip_view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	strip_view.gui_input.connect(_strip_input)
	strip_view.resized.connect(_layout_cards)
	box.add_child(strip_view)
	for index: int in range(STEPS.STEPS.size()):
		strip_view.add_child(_make_card(index))
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size", 17)
	box.add_child(notice)
	start_button = _button(box, "시작", _start_selected)
	start_button.theme_type_variation = &"CoralButton"
	start_button.custom_minimum_size.y = 56.0
	var actions: HBoxContainer = HBoxContainer.new()
	box.add_child(actions)
	_button(actions, "홈으로", _go_home)
	var keys: Label = Label.new()
	keys.text = "카드 끌기·클릭 또는 ← →  ·  Enter 시작  ·  ESC 홈"
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	keys.add_theme_font_size_override("font_size", 15)
	keys.add_theme_color_override("font_color", Color(0.13, 0.22, 0.31, 0.7))
	actions.add_child(keys)
	# Back from a practice step: open on its card (session memory).
	selected = clampi(int(PROGRESS.last_step), 0, cards.size() - 1) if int(PROGRESS.last_step) >= 0 else 0
	scroll = selected * _step()
	_refresh()
	_layout_cards()
	_build_menu()


## ESC menu (user request 2026-10-11): the practice pause window's look
## (warm dim, cream window, Navy edge) with the items that fit the free graph.
func _build_menu() -> void:
	menu = ColorRect.new()
	menu.name = "StepMenu"
	menu.color = Color(0.99, 0.95, 0.87, 0.86)
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	menu.theme = PAUSE_THEME
	add_child(menu)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fff3df")
	style.border_color = NAVY
	style.set_border_width_all(2)
	style.set_corner_radius_all(10)
	style.content_margin_left = 28.0
	style.content_margin_right = 28.0
	style.content_margin_top = 18.0
	style.content_margin_bottom = 22.0
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title: Label = Label.new()
	title.text = "일시정지"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", NAVY)
	box.add_child(title)
	var resume: Button = _button(box, "계속하기", _close_menu)
	resume.name = "ResumeButton"
	resume.theme_type_variation = &"CoralButton"
	menu_audio_button = _button(box, "오디오 설정", _open_audio_settings)
	menu_audio_button.name = "AudioSettingsButton"
	var back: Button = _button(box, "튜토리얼 선택", func() -> void:
		menu.hide()
		_close_step())
	back.name = "BackButton"
	for button: Node in box.get_children():
		if button is Button:
			(button as Button).custom_minimum_size = Vector2(280.0, 48.0)
			(button as Button).add_theme_font_size_override("font_size", 18)
	menu.hide()
	audio_settings = AUDIO_SETTINGS.instantiate() as Control
	audio_settings.theme = PAUSE_THEME
	add_child(audio_settings)
	audio_settings.connect("closed", func() -> void: menu.show())


func _open_audio_settings() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	menu.hide()
	move_child(audio_settings, get_child_count() - 1)
	audio_settings.call("open_panel", menu_audio_button, true)


func _open_menu() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	get_viewport().gui_release_focus() # No typing behind the menu.
	move_child(menu, get_child_count() - 1)
	menu.show()


func _close_menu() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	menu.hide()


func _make_card(index: int) -> PanelContainer:
	var step: Dictionary = STEPS.STEPS[index]
	var card: PanelContainer = PanelContainer.new()
	card.size = CARD_SIZE
	card.pivot_offset = CARD_SIZE * 0.5
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE # The strip handles the mouse.
	var content: VBoxContainer = VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 8)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(content)
	var number: Label = Label.new()
	number.text = "연습 %d" % index if index > 0 else "시작하기"
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 16)
	content.add_child(number)
	var name_label: Label = Label.new()
	name_label.text = String(step["title"])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 28)
	content.add_child(name_label)
	var form: Label = Label.new()
	form.text = String(step["form"])
	form.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	form.add_theme_font_size_override("font_size", 18)
	content.add_child(form)
	var state: Label = Label.new()
	state.name = "State"
	state.text = ("클리어" if PROGRESS.cleared_steps().has(String(step["id"])) else "열림") if bool(step["ready"]) else "준비 중"
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.add_theme_font_size_override("font_size", 15)
	content.add_child(state)
	cards.append(card)
	return card


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(140, 48)
	button.focus_mode = Control.FOCUS_NONE # Mouse or the listed keys.
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _refresh() -> void:
	var step: Dictionary = STEPS.STEPS[selected]
	for index: int in range(cards.size()):
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("f8ead5") if bool(STEPS.STEPS[index]["ready"]) else Color("ece3d3")
		style.border_color = Color("e2725b") if index == selected else Color("21384f")
		style.set_border_width_all(4 if index == selected else 2)
		style.set_corner_radius_all(10)
		cards[index].add_theme_stylebox_override("panel", style)
	start_button.disabled = not bool(step["ready"])
	notice.text = "카드를 고르고 시작을 누르세요." if bool(step["ready"]) else "이 단계는 준비 중입니다."


func _select(index: int) -> void:
	index = clampi(index, 0, cards.size() - 1)
	if index != selected:
		selected = index
		get_node("/root/GameAudio").play_sound(&"ui")
	_refresh()


func _start_selected() -> void:
	var step: Dictionary = STEPS.STEPS[selected]
	if not bool(step["ready"]) or step_view != null:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	if step.has("scene"):
		_launch_practice(selected)
		return
	if step["id"] == "free":
		step_view = FREE_GRAPH.new() as Control
	if step_view == null:
		return
	select_view.hide()
	add_child(step_view)


## Practice steps run in the puzzle editor (edit → PLAY, hints, keypad) with the
## tutorial Stages; "스테이지 선택" there comes back to these cards (T2).
func _launch_practice(card: int) -> void:
	var scenes: Array[PackedScene] = []
	for step: Dictionary in STEPS.STEPS:
		if step.has("scene") and bool(step["ready"]):
			scenes.append(load(String(step["scene"])) as PackedScene)
	var main_scene: Node = (load(MAIN_SCENE_PATH) as PackedScene).instantiate()
	var editor: Node = main_scene.get_node("GraphEditor")
	editor.set("stage_scenes", scenes)
	editor.set("initial_stage_index", card - 1) # Card 0 is the free graph.
	editor.set("stage_select_scene_path", SCENE_PATH)
	PROGRESS.remember_step(card)
	var tree: SceneTree = get_tree()
	tree.root.add_child(main_scene)
	tree.current_scene = main_scene
	queue_free()


func _close_step() -> void:
	if step_view == null:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	step_view.queue_free()
	step_view = null
	select_view.show()
	get_viewport().gui_release_focus()


func _go_home() -> void:
	get_tree().change_scene_to_file(HOME_SCENE_PATH)


func _unhandled_input(event: InputEvent) -> void:
	if event is not InputEventKey:
		return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed:
		if key.keycode == KEY_LEFT and hold_direction < 0 or key.keycode == KEY_RIGHT and hold_direction > 0:
			hold_direction = 0
		return
	if key.echo:
		if key.keycode in [KEY_LEFT, KEY_RIGHT] and step_view == null:
			get_viewport().set_input_as_handled() # _process repeats at its own pace.
		return
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if step_view == null:
			_go_home()
		return
	if step_view != null:
		return # Typing belongs to the step.
	if key.keycode in [KEY_LEFT, KEY_RIGHT]:
		hold_direction = 1 if key.keycode == KEY_RIGHT else -1
		hold_time = 0.0
		_select(selected + hold_direction)
		get_viewport().set_input_as_handled()
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		_start_selected()
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	# Inside a step ESC toggles the menu, even from a formula line (a LineEdit
	# would eat it), unless an IME composition is in progress.
	if audio_settings.visible:
		audio_settings.call("handle_modal_input", event) # ESC there returns to the menu.
		return
	if step_view == null or event is not InputEventKey or not event.pressed or event.echo or (event as InputEventKey).keycode != KEY_ESCAPE:
		return
	if DisplayServer.has_feature(DisplayServer.FEATURE_IME) and not DisplayServer.ime_get_text().is_empty():
		return
	get_viewport().set_input_as_handled()
	if menu.visible:
		_close_menu()
	else:
		_open_menu()


func _step() -> float:
	return CARD_SIZE.x + CARD_GAP


func _strip_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			dragging = true
			_drag_start_x = event.position.x
			_drag_start_scroll = scroll
		elif dragging:
			dragging = false
			var moved: float = event.position.x - _drag_start_x
			_select(_card_at(event.position.x) if absf(moved) < CLICK_SLOP else roundi(scroll / _step()))
		strip_view.accept_event()
	elif event is InputEventMouseMotion and dragging:
		var max_scroll: float = (cards.size() - 1) * _step()
		scroll = clampf(_drag_start_scroll - (event.position.x - _drag_start_x), -CARD_SIZE.x * 0.4, max_scroll + CARD_SIZE.x * 0.4)
		_layout_cards()
		strip_view.accept_event()


func _card_at(x: float) -> int:
	return roundi((x - strip_view.size.x * 0.5 + scroll) / _step())


func _process(delta: float) -> void:
	if not select_view.visible or dragging:
		hold_direction = 0
		return
	if hold_direction != 0:
		hold_time += delta
		while hold_time >= HOLD_DELAY:
			hold_time -= HOLD_REPEAT
			_select(selected + hold_direction)
	var target: float = selected * _step()
	if not is_equal_approx(scroll, target):
		scroll = lerpf(scroll, target, 1.0 - exp(-delta * 14.0))
		if absf(scroll - target) < 0.5:
			scroll = target
		_layout_cards()


func _layout_cards() -> void:
	if strip_view == null:
		return
	var middle: float = strip_view.size.x * 0.5 if strip_view.size.x > 0.0 else strip_view.custom_minimum_size.x * 0.5
	for index: int in range(cards.size()):
		var x: float = middle + index * _step() - scroll
		var distance: float = clampf(absf(x - middle) / _step(), 0.0, 1.0)
		cards[index].position = Vector2(x - CARD_SIZE.x * 0.5, 10)
		cards[index].scale = Vector2.ONE * lerpf(1.0, 0.86, distance)
		cards[index].modulate.a = lerpf(1.0, 0.7, distance)
