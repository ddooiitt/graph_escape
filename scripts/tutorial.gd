extends Control
## Tutorial (graph practice) mode (T1, 2026-10-11). Entered from the yellow
## Home corner button. Step cards slide like the Adventure Stage Select: drag or
## click a card (or ← →), then start. Every step is open (user decision).
## ESC: inside a step opens the menu (계속하기 / 설정 / 튜토리얼 선택), on the cards goes Home.

const HOME_SCENE_PATH: String = "res://scenes/home.tscn"
const STEPS: GDScript = preload("res://scripts/tutorial_steps.gd")
const FREE_GRAPH: GDScript = preload("res://scripts/tutorial_free_graph.gd")
const PROGRESS: GDScript = preload("res://scripts/tutorial_progress.gd")
const MAIN_SCENE_PATH: String = "res://scenes/main.tscn"
const SCENE_PATH: String = "res://scenes/tutorial.tscn"
const CARD_SIZE: Vector2 = Vector2(400, 440)
const CARD_GAP: float = -12.0 # Side cards are drawn at 0.74 scale (S9).
const CLICK_SLOP: float = 8.0
const HOLD_DELAY: float = 0.4 # Holding ← →: one card, a pause, then a quick run.
const HOLD_REPEAT: float = 0.08
const AUDIO_SETTINGS: PackedScene = preload("res://scenes/audio_settings.tscn")
const UI: GDScript = preload("res://scripts/ui_style.gd")

var select_view: Control
var strip_view: Control
var cards: Array[PanelContainer] = []
var notice: Label
var dots: Control # Step position dots under the cards (S9).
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
	theme = UI.theme() # UI redesign 2026-10-17 (S9).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("/root/GameAudio").request_music(&"tutorial")
	var background: ColorRect = ColorRect.new()
	background.color = UI.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	select_view = Control.new()
	select_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(select_view)
	UI.header(select_view, "튜토리얼", "그래프 연습 · 모든 단계가 처음부터 열려 있어요", _go_home)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE # Buttons under it stay clickable (Codex review).
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 70
	center.offset_bottom = -50
	select_view.add_child(center)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 22)
	center.add_child(box)
	var strip_row: HBoxContainer = HBoxContainer.new()
	strip_row.add_theme_constant_override("separation", 12)
	box.add_child(strip_row)
	var left_arrow: Button = UI.icon_button("arrow_left", Vector2(62, 74))
	left_arrow.name = "PrevButton"
	left_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	left_arrow.pressed.connect(func() -> void: _select(selected - 1))
	strip_row.add_child(left_arrow)
	strip_view = Control.new()
	strip_view.custom_minimum_size = Vector2(1120, CARD_SIZE.y + 24)
	strip_view.clip_contents = true
	strip_view.mouse_filter = Control.MOUSE_FILTER_STOP
	strip_view.mouse_default_cursor_shape = Control.CURSOR_DRAG
	strip_view.gui_input.connect(_strip_input)
	strip_view.resized.connect(_layout_cards)
	strip_row.add_child(strip_view)
	var right_arrow: Button = UI.icon_button("arrow_right", Vector2(62, 74))
	right_arrow.name = "NextButton"
	right_arrow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	right_arrow.pressed.connect(func() -> void: _select(selected + 1))
	strip_row.add_child(right_arrow)
	for index: int in range(STEPS.STEPS.size()):
		strip_view.add_child(_make_card(index))
	dots = Control.new()
	dots.name = "StepDots"
	dots.custom_minimum_size = Vector2(0, 24)
	dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dots.draw.connect(_draw_dots)
	box.add_child(dots)
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.theme_type_variation = &"SubLabel"
	box.add_child(notice)
	start_button = _button(box, "시작", _start_selected)
	start_button.theme_type_variation = &"CoralButton"
	start_button.custom_minimum_size = Vector2(400, 80)
	start_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	start_button.add_theme_font_size_override("font_size", 30)
	UI.add_button_icon(start_button, "arrow_right", 32)
	UI.bottom_hints(select_view, [[["←", "→"], "단계 고르기"], [["Enter"], "시작"], [["Esc"], "홈으로"]])
	# Back from a practice step: open on its card (session memory).
	selected = clampi(int(PROGRESS.last_step), 0, cards.size() - 1) if int(PROGRESS.last_step) >= 0 else 0
	scroll = selected * _step()
	_refresh()
	_layout_cards()
	_build_menu()


## ESC menu (user request 2026-10-11) in the redesign pause look (S8b): navy
## dim, surface window, mint 계속하기 first.
func _build_menu() -> void:
	menu = ColorRect.new()
	menu.name = "StepMenu"
	menu.color = UI.DIM
	menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(menu)
	var center: CenterContainer = CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE # Buttons under it stay clickable (Codex review).
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	menu.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(UI.window_title("일시정지", "pause"))
	var resume: Button = _button(box, "계속하기", _close_menu)
	resume.name = "ResumeButton"
	resume.theme_type_variation = &"MintButton"
	menu_audio_button = _button(box, "설정", _open_audio_settings)
	menu_audio_button.name = "AudioSettingsButton"
	var back: Button = _button(box, "튜토리얼 선택", func() -> void:
		menu.hide()
		_close_step())
	back.name = "BackButton"
	for button: Node in box.get_children():
		if button is Button:
			(button as Button).custom_minimum_size = Vector2(420.0, 64.0)
			(button as Button).add_theme_font_size_override("font_size", 26)
	UI.add_button_icon(menu_audio_button, "gear", 28)
	UI.add_button_icon(back, "back", 28)
	var hints: Control = UI.key_hints([[["Esc"], "계속하기"]])
	hints.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(hints)
	menu.hide()
	audio_settings = AUDIO_SETTINGS.instantiate() as Control
	add_child(audio_settings)
	audio_settings.connect("closed", func() -> void:
		menu.show()
		menu_audio_button.grab_focus())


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
	var buttons: Array = menu.find_children("*", "Button", true, false)
	_keyboard_menu(buttons).grab_focus() # ↑ ↓ Enter (user request 2026-10-18).


func _close_menu() -> void:
	get_node("/root/GameAudio").play_sound(&"ui_back")
	menu.hide()


func _make_card(index: int) -> PanelContainer:
	var step: Dictionary = STEPS.STEPS[index]
	var card: PanelContainer = PanelContainer.new()
	card.size = CARD_SIZE
	card.pivot_offset = CARD_SIZE * 0.5
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE # The strip handles the mouse.
	var content: VBoxContainer = VBoxContainer.new()
	content.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_theme_constant_override("separation", 6)
	content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(content)
	var number: Label = Label.new()
	# 기본 1~10 = function families, 응용 1~2 = shifting and the x range (UX-3).
	number.text = "시작하기" if index == 0 else ("기본 %d" % index if index <= 10 else "응용 %d" % (index - 10))
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	number.add_theme_font_size_override("font_size", 20)
	number.add_theme_color_override("font_color", UI.TITLE)
	content.add_child(number)
	var name_label: Label = Label.new()
	name_label.text = String(step["title"])
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.add_theme_font_size_override("font_size", 40)
	content.add_child(name_label)
	var form: Label = Label.new()
	form.text = String(step["form"])
	form.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	form.add_theme_font_size_override("font_size", 24)
	form.add_theme_color_override("font_color", UI.TEXT_SUB)
	content.add_child(form)
	var preview: Control = Control.new()
	preview.name = "Preview"
	preview.custom_minimum_size = Vector2(320, 172)
	preview.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	preview.mouse_filter = Control.MOUSE_FILTER_IGNORE
	preview.clip_contents = true
	preview.draw.connect(_draw_preview.bind(preview, String(step["id"])))
	content.add_child(preview)
	var chip: PanelContainer = PanelContainer.new()
	chip.name = "StateChip"
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	content.add_child(chip)
	var chip_row: HBoxContainer = HBoxContainer.new()
	chip_row.add_theme_constant_override("separation", 6)
	chip_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(chip_row)
	var check: TextureRect = UI.icon_rect("check", 24)
	check.name = "CheckIcon"
	chip_row.add_child(check)
	var state: Label = Label.new()
	state.name = "State"
	state.text = ("클리어" if PROGRESS.cleared_steps().has(String(step["id"])) else "시작 전") if bool(step["ready"]) else "준비 중"
	state.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	state.add_theme_font_size_override("font_size", 20)
	chip_row.add_child(state)
	var cleared: bool = state.text == "클리어"
	check.visible = cleared
	var chip_fill: Color = UI.MINT if cleared else (UI.SURFACE_2 if bool(step["ready"]) else UI.DISABLED)
	chip.add_theme_stylebox_override("panel", UI.padded(UI.flat(chip_fill, UI.NAVY, 3, 3, 16), 14, 2))
	cards.append(card)
	return card


## Small picture of the step's family on each card (drawing only).
func _draw_preview(preview: Control, id: String) -> void:
	var rect: Rect2 = Rect2(Vector2.ZERO, preview.size)
	preview.draw_rect(rect, UI.IVORY)
	var cell: float = rect.size.x / 12.0
	for column: int in range(1, 12):
		preview.draw_line(Vector2(column * cell, 0), Vector2(column * cell, rect.size.y), UI.GRID, 1.0)
	for row: int in range(1, int(rect.size.y / cell) + 1):
		preview.draw_line(Vector2(0, row * cell), Vector2(rect.size.x, row * cell), UI.GRID, 1.0)
	var origin: Vector2 = Vector2(cell * 2.0, rect.size.y * 0.62)
	if id in ["sqrt", "log", "exp"]:
		origin.y = rect.size.y - cell * 1.5
	if id in ["quadratic", "abs", "sin", "cos", "tan", "domain"]:
		origin.x = rect.size.x * 0.5
	var axis: Color = Color("8c928f")
	preview.draw_line(Vector2(origin.x, 0), Vector2(origin.x, rect.size.y), axis, 2.0)
	preview.draw_line(Vector2(0, origin.y), Vector2(rect.size.x, origin.y), axis, 2.0)
	var points: PackedVector2Array = PackedVector2Array()
	for sample: int in range(121):
		var px: float = rect.size.x * sample / 120.0
		var y: float = _preview_value(id, (px - origin.x) / cell)
		var py: float = origin.y - y * cell
		if is_nan(y) or py < -cell or py > rect.size.y + cell:
			if points.size() > 1:
				preview.draw_polyline(points, UI.CORAL, 4.0, true)
			points = PackedVector2Array()
			continue
		points.append(Vector2(px, py))
	if points.size() > 1:
		preview.draw_polyline(points, UI.CORAL, 4.0, true)
	preview.draw_rect(rect, UI.GRID, false, 3.0)


func _preview_value(id: String, x: float) -> float:
	match id:
		"free": return 0.25 * x + sin(x) * 0.8 - 0.4
		"constant": return 1.0
		"linear": return 0.5 * x
		"quadratic": return 0.3 * x * x - 1.5
		"abs": return absf(x) - 1.5
		"sqrt": return 1.4 * sqrt(x) if x >= 0.0 else NAN
		"exp": return 0.25 * exp(0.5 * x)
		"log": return 1.4 * log(x) if x > 0.0 else NAN
		"sin": return 1.5 * sin(x)
		"cos": return 1.5 * cos(x)
		"tan": return 0.6 * tan(x * 0.7) if absf(cos(x * 0.7)) > 0.08 else NAN
		"shift": return 0.3 * (x - 5.0) * (x - 5.0) - 1.0
		"domain": return 0.5 * x + 0.5 if absf(x) <= 3.0 else NAN
	return 0.0


## Position dots under the cards: the chosen step is the big mint one.
func _draw_dots() -> void:
	var gap: float = 26.0
	var first: float = dots.size.x * 0.5 - gap * (cards.size() - 1) * 0.5
	for index: int in range(cards.size()):
		var at: Vector2 = Vector2(first + gap * index, dots.size.y * 0.5)
		var radius: float = 9.0 if index == selected else 6.0
		dots.draw_circle(at, radius, UI.MINT if index == selected else UI.SURFACE_2)
		dots.draw_circle(at, radius, UI.NAVY, false, 2.5, true)


func _button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(140, 56)
	button.focus_mode = Control.FOCUS_NONE # Mouse or the listed keys.
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _refresh() -> void:
	var step: Dictionary = STEPS.STEPS[selected]
	for index: int in range(cards.size()):
		var chosen: bool = index == selected
		var fill: Color = Color.WHITE if chosen else (UI.SURFACE if bool(STEPS.STEPS[index]["ready"]) else UI.DISABLED)
		var style: StyleBoxFlat = UI.padded(UI.flat(fill, UI.YELLOW if chosen else UI.NAVY, 5 if chosen else 3, 10 if chosen else 7, 13), 24, 18)
		cards[index].add_theme_stylebox_override("panel", style)
	start_button.disabled = not bool(step["ready"])
	notice.text = "카드를 고르고 시작을 누르세요." if bool(step["ready"]) else "이 단계는 준비 중이에요."
	notice.visible = not bool(step["ready"]) # Every step is open now; the line is kept for a step in progress.
	if dots != null:
		dots.queue_redraw()


func _select(index: int) -> void:
	index = clampi(index, 0, cards.size() - 1)
	if index != selected:
		selected = index
		get_node("/root/GameAudio").play_sound(&"ui_move")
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
	get_node("/root/GameAudio").play_sound(&"ui_back")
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
		cards[index].position = Vector2(x - CARD_SIZE.x * 0.5, 12)
		cards[index].scale = Vector2.ONE * lerpf(1.0, 0.74, distance)


## Menu buttons answer ↑ ↓ (← → in a row) and Enter (user request 2026-10-18:
## every menu works from the keyboard). Only the shown buttons are linked.
static func _keyboard_menu(buttons: Array, row: bool = false) -> Button:
	var shown: Array = buttons.filter(func(button: Button) -> bool: return button != null and button.visible and not button.disabled)
	for index: int in range(shown.size()):
		var button: Button = shown[index]
		button.focus_mode = Control.FOCUS_ALL
		var before: NodePath = button.get_path_to(shown[posmod(index - 1, shown.size())])
		var after: NodePath = button.get_path_to(shown[(index + 1) % shown.size()])
		if row:
			button.focus_neighbor_left = before
			button.focus_neighbor_right = after
		else:
			button.focus_neighbor_top = before
			button.focus_neighbor_bottom = after
		button.focus_previous = before
		button.focus_next = after
	return shown[0] if not shown.is_empty() else null
