extends CanvasLayer


const GRAPH_SCENE: PackedScene = preload(
	"res://scenes/graph_platform.tscn"
)

const ATTEMPT_RESET_GROUP: StringName = &"attempt_resettable"
const STAGE_SELECT_SCENE_PATH: String = "res://scenes/stage_select.tscn"
const TUTORIAL_PROGRESS: GDScript = preload("res://scripts/tutorial_progress.gd")
const PASS_MARKERS: GDScript = preload("res://scripts/tutorial_pass_points.gd")
const ART: GDScript = preload("res://scripts/adventure_art.gd") # R4-12D death picture.
## Where "스테이지 선택" leads: the puzzle Stage Select, or the tutorial cards
## when the tutorial launches its practice steps here (T2, 2026-10-11).
var stage_select_scene_path: String = STAGE_SELECT_SCENE_PATH
@onready var kb: Node = get_node("/root/KeyBindings") # Key settings (user request 2026-10-17).
var pass_markers: Node2D # Tutorial: pass point rings on the Stage.
var pass_states: Array[bool] = []
var bar_edit_button: Button # Edit / delete the selected Graph from the add row (2026-10-11).
var bar_delete_button: Button
var pause_select_button: Button
const STAGE_PROGRESS: GDScript = preload("res://scripts/stage_progress.gd")
const MATH_INTEGRATION: GDScript = preload("res://scripts/math_integration.gd")
const UI_THEME: Theme = preload("res://ui_theme.tres")
const PROTOTYPE_UI_THEME: Theme = preload("res://themes/prototype_ui_theme.tres")
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17.
const STAGE_13_UI: GDScript = preload("res://scripts/stage_13_ui.gd")
const ENTITY_VISUAL: GDScript = preload("res://scripts/stage_13_entity_visual.gd")
const SELECTION_OUTLINE: GDScript = preload("res://scripts/graph_selection_outline.gd")
var selection_outline: Node2D
var stage_13_ui: RefCounted = STAGE_13_UI.new()
const MAP_HOST_LEFT: float = 0.0
const MAP_HOST_TOP: float = 110.0
const MAP_HOST_RIGHT: float = 1560.0
const EDIT_MAP_BOTTOM: float = 680.0
const PLAY_MAP_BOTTOM: float = 944.0

@export var stage_scenes: Array[PackedScene] = []
@export_range(0, 13) var initial_stage_index: int = 0

var current_stage: EscapeStage
var current_stage_index: int = -1
var total_coins: int = 0
var stage_cleared: bool = false
var transition_pending: bool = false
var attempt_serial: int = 0
var attempt_time: float = 0.0
var inventory: Dictionary = {}
var inventory_order: Array[StringName] = []
var item_use_pending: bool = false
var last_score: Dictionary = {}
var pending_integration_graph_index: int = -1
var pending_integration_base: String = ""
var pending_integration_original: String = ""
var pending_integration_serial: int = -1
var transform_preview: Node2D
var calculus_item: StringName = &""
var calculus_graph_index: int = -1
var calculus_result: String = ""
var calculus_preview_label: Label
var calculus_apply_button: Button
var calculus_actions: HBoxContainer

var add_button: Button
var stage_selector: OptionButton
var stage_title_label: Label
var stage_hint_label: Label
var stage_rules_label: Label
var top_stage_label: Label
var coin_hud_label: Label
var inventory_box: HBoxContainer
var item_message: Label
var item_panel: PanelContainer
var item_targets: VBoxContainer
var integration_panel: PanelContainer
var integration_constant_input: LineEdit
var integration_preview_label: Label
var integration_apply_button: Button
var gravity_panel: PanelContainer
var gravity_current_label: Label
var gravity_map_overlay: Control
var context_normal_box: VBoxContainer
var context_mode_label: Label
var context_graph_label: Label
var context_status_label: Label
var context_edit_button: Button
var context_delete_button: Button
var context_move_left_button: Button
var context_move_right_button: Button
var selected_graph_index: int = -1
var help_mode: bool = false
var clear_overlay: ColorRect
var clear_title: Label
var clear_stars: Label
var clear_star_icons: HBoxContainer # Pixel stars (UI redesign 2026-10-17).
var clear_goal: Label
var hint_box: VBoxContainer
var star_goal_label: Label
var hint_label: Label
var hint_button: Button
var hint_level: int = 0 # Hint steps shown for this Stage (B9d); kept on retry / R.
var hint_stage_index: int = -1
var hint_window: PanelContainer # Large-text hint window over the map (B9e).
var hint_window_title: Label
var hint_tabs: HBoxContainer
var hint_body: VBoxContainer
var hint_next_button: Button
var hint_view_step: int = 0 # 1-based step shown in the hint window.
var clear_details: Label
var clear_retry_button: Button
var clear_stage_select_button: Button
var next_button: Button
var pause_overlay: ColorRect
var pass_warning_label: Label # Tutorial: red "pass every point" line above 실행 P.
var pass_warning_armed: bool = false
var hint_path_markers: Node2D # Puzzle hint 3: path circles on the Stage (EDIT only).
var hint_path_math: PackedVector2Array = PackedVector2Array()
var pause_resume_button: Button
var pause_buttons: Array[Button] = []
var pause_audio_button: Button
var audio_settings: Control

@onready var stage_container: Node2D = get_node("../StageContainer")
@onready var map_host: ColorRect = get_node("../MapHost")

# Formula keypad, two rows of 14. No caret keys (user decision 2026-10-10): ")" steps
# over an auto-closed ")" instead, and the keypad also types into the x range boxes.
const FORMULA_KEYS: Array[Array] = [
	["1", "1"], ["2", "2"], ["3", "3"], ["4", "4"], ["5", "5"], ["6", "6"], ["7", "7"], ["8", "8"], ["9", "9"], ["0", "0"], ["x", "x"], [".", "."], ["+", "+"], ["-", "-"],
	["*", "*"], ["/", "/"], ["^", "^"], ["(", "("], [")", ")"], ["sin", "sin()"], ["cos", "cos()"], ["tan", "tan()"], ["sqrt", "sqrt()"], ["abs", "abs()"], ["exp", "exp()"], ["log", "log()"], ["⌫", "back"], ["C", "clear"],
]
const DOMAIN_KEY_TOKENS: Array[String] = ["0", "1", "2", "3", "4", "5", "6", "7", "8", "9", ".", "-", "back", "clear"]
var formula_keypad: GridContainer
var formula_help: PanelContainer # Always shown beside the formula editor (B9g).
static var key_guide_open: bool = true # H toggles; kept for the session (user decision 2026-10-10).
var keypad_target: LineEdit # Formula line, or the x range box last clicked.
var key_guide: PanelContainer
var key_guide_label: Label
const WINDOW_TEXT: Color = Color("21384f") # Adventure Navy for window text and edges.
const GRAPH_PREFIX: String = "그래프 " # Puzzle-mode graph names (shared GraphPlatform keeps its default).
const SLOT_KEYS: Array[String] = ["1", "2", "3", "4"] # Item slots; keys from KeyBindings (1 2 3 4 since 2026-10-18).
const ITEM_NAMES: Dictionary = {
	&"differentiate": "미분 d/dx",
	&"integrate": "적분 ∫",
	&"gravity": "중력 전환",
}
# Korean names next to the symbol icons: d/dx and ∫ alone confuse new players (B9e).
const ITEM_SHORT_NAMES: Dictionary = {
	&"differentiate": "미분",
	&"integrate": "적분",
	&"gravity": "중력",
}
const ITEM_EFFECTS: Dictionary = {
	&"differentiate": "기울기 그래프로 바뀝니다   예: y = x^2  →  y = 2x",
	&"integrate": "넓이 그래프로 바뀝니다 (높이 C는 직접)   예: y = 2x  →  y = x^2 + C",
	&"gravity": "중력 방향을 ↑ ↓ ← → 중에서 고릅니다",
}


# ==========================================
# 그래프의 게임 좌표 기준점
# ==========================================

@export var graph_origin: Vector2 = Vector2(
	120.0,
	520.0
)


# ==========================================
# 그래프
# ==========================================

var graphs: Array[GraphPlatform] = []

var editing_graph: GraphPlatform = null
var editing_source_graph: GraphPlatform = null

var editing_is_new: bool = false

var attempt_start_formulas: Array[String] = []

var formula_valid: bool = false
var domain_valid: bool = true

var suppress_formula_signal: bool = false
var suppress_domain_signal: bool = false

var game_started: bool = false


# ==========================================
# 색
# ==========================================

var graph_colors: Array[Color] = [
	Color(0.25, 0.60, 1.00),
	Color(0.20, 0.90, 0.45),
	Color(1.00, 0.35, 0.60),
	Color(1.00, 0.75, 0.20),
	Color(0.70, 0.40, 1.00),
	Color(0.15, 0.85, 0.90)
]


# ==========================================
# UI
# ==========================================

var bottom_panel: PanelContainer

var graph_list: HBoxContainer

var status_label: Label

var start_button: Button


var editor_panel: PanelContainer

var editor_title: Label

var formula_input: LineEdit

var formula_error: Label

var save_button: Button
var editor_cancel_button: Button
var domain_row: HBoxContainer
var domain_toggle: CheckBox
var domain_min_input: LineEdit
var domain_to_label: Label
var domain_max_input: LineEdit
var domain_error: Label


var help_panel: PanelContainer

var mini_hud: PanelContainer


@onready var graphs_root: Node = get_node(
	"../Graphs"
)

@onready var player: Node = get_node(
	"../Player"
)


func _ready() -> void:
	kb.use_mode("puzzle") # Music starts in load_stage (tutorial practice or puzzle).
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	get_tree().node_added.connect(_make_mouse_only)

	create_bottom_ui()

	create_editor_ui()

	create_mini_hud()

	create_help_ui()
	create_stage_hud()
	create_item_ui()
	create_integration_ui()
	create_gravity_ui()
	create_key_guide()
	create_formula_help()
	create_hint_window()
	create_clear_ui()
	create_pause_ui()
	audio_settings = preload("res://scenes/audio_settings.tscn").instantiate() as Control
	audio_settings.theme = PROTOTYPE_UI_THEME
	add_child(audio_settings)
	audio_settings.connect("closed", func() -> void: pause_overlay.show())
	player.connect("coin_count_changed", _on_coin_count_changed)
	load_stage(initial_stage_index)
	for button: Node in find_children("*", "BaseButton", true, false):
		_make_mouse_only(button)
	formula_input.text_submitted.connect(func(_text: String) -> void: _on_save_pressed())


## Puzzle mode: buttons are clicked with the mouse; keys are only ESC, Enter,
## H and P (user decision 2026-10-09). The shared audio settings screen keeps
## its own keyboard navigation.
func _make_mouse_only(node: Node) -> void:
	if node is BaseButton and is_ancestor_of(node) and (audio_settings == null or not audio_settings.is_ancestor_of(node)):
		(node as BaseButton).focus_mode = Control.FOCUS_NONE


# ==========================================
# H 도움말
# ==========================================

func _unhandled_input(
	event: InputEvent
) -> void:
	if audio_settings != null and audio_settings.visible:
		get_viewport().set_input_as_handled()
		return

	if clear_overlay != null and clear_overlay.visible:
		return
	if event is not InputEventKey:
		return


	var key_event: InputEventKey = (
		event as InputEventKey
	)


	if (
		not key_event.pressed
		or key_event.echo
	):
		return

	if gravity_panel != null and gravity_panel.visible:
		if key_event.keycode == KEY_ESCAPE:
			_cancel_gravity_selection()
			get_viewport().set_input_as_handled()
			return
		var selected_direction: Vector2 = _gravity_direction_for_key(key_event)
		if not selected_direction.is_zero_approx():
			_apply_gravity_selection(selected_direction)
			get_viewport().set_input_as_handled()
		return

	var inventory_slot: int = _inventory_slot_for_key(key_event)
	if inventory_slot >= 0 and is_play_active() and not get_tree().paused:
		_use_inventory_slot(inventory_slot)
		get_viewport().set_input_as_handled()
		return


	if key_event.keycode == KEY_ESCAPE:
		if editor_panel.visible:
			_on_cancel_pressed()
		elif hint_window.visible:
			_close_hint_window()
		elif help_mode:
			_set_help_mode(false)
		else:
			_toggle_pause()
		get_viewport().set_input_as_handled()
		return

	var focus_owner: Control = get_viewport().gui_get_focus_owner()
	if focus_owner is LineEdit or focus_owner is TextEdit:
		return
	if not game_started and not get_tree().paused and not editor_panel.visible and not clear_overlay.visible and not item_use_pending and calculus_item.is_empty():
		if kb.matches(key_event, "start"):
			_on_start_pressed() # The one letter shortcut left (user decision 2026-10-09).
			get_viewport().set_input_as_handled()
			return
		# G add · E edit · D delete, like Adventure — only here: EDIT with the
		# formula window closed and no text field focused (user request 2026-10-11).
		if kb.matches(key_event, "add") or kb.matches(key_event, "edit") or kb.matches(key_event, "delete"):
			if kb.matches(key_event, "add"):
				_on_add_pressed()
			elif kb.matches(key_event, "edit"):
				_edit_selected_graph()
			else:
				_delete_selected_graph()
			get_viewport().set_input_as_handled()
			return
		# Arrow keys pick the previous/next Graph in the list (user request 2026-10-19).
		if key_event.keycode in [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN] and not graphs.is_empty():
			var step: int = -1 if key_event.keycode in [KEY_LEFT, KEY_UP] else 1
			_select_graph(0 if selected_graph_index < 0 else posmod(selected_graph_index + step, graphs.size()))
			get_viewport().set_input_as_handled()
			return

	if not kb.matches(key_event, "help") or get_tree().paused:
		return


	toggle_help()


func _input(event: InputEvent) -> void:
	if audio_settings != null and audio_settings.visible:
		audio_settings.call("handle_modal_input", event)
		return
	# Clear window: ← → pick a button and Enter presses it (2026-10-18); with no
	# button focused, Enter takes next Stage (or retry after the last).
	if clear_overlay != null and clear_overlay.visible:
		var clear_focus: Control = get_viewport().gui_get_focus_owner()
		if clear_focus != null and clear_overlay.is_ancestor_of(clear_focus):
			return # A focused button takes Enter itself; ← → move between them.
		if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).keycode in [KEY_ENTER, KEY_KP_ENTER]:
			get_viewport().set_input_as_handled()
			_accept_clear()
		return
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	var key: InputEventKey = event as InputEventKey
	if current_stage_index >= 12 and gravity_panel != null and gravity_panel.visible:
		if key.keycode == KEY_ESCAPE:
			_cancel_gravity_selection()
		else:
			var direction: Vector2 = _gravity_direction_for_key(key)
			if not direction.is_zero_approx(): _apply_gravity_selection(direction)
		get_viewport().set_input_as_handled()
		return
	if editor_panel != null and editor_panel.visible and kb.matches(key, "help") and not (get_viewport().gui_get_focus_owner() is LineEdit and kb.types_formula(key)): # A help key set to a formula letter types it (review 2026-10-17); H still toggles.
		toggle_help()
		get_viewport().set_input_as_handled()
		return
	if calculus_item.is_empty():
		return
	if key.keycode == KEY_ESCAPE:
		if integration_panel.visible:
			_cancel_integration_preview()
		else:
			_cancel_calculus_workspace()
	elif integration_panel.visible:
		if key.keycode not in [KEY_ENTER, KEY_KP_ENTER]: return
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused is Button and focused != integration_apply_button: return
		if not integration_apply_button.disabled: _apply_integration_preview()
	elif key.keycode in [KEY_LEFT, KEY_UP, KEY_RIGHT, KEY_DOWN]:
		var step: int = -1 if key.keycode in [KEY_LEFT, KEY_UP] else 1
		_focus_calculus_graph(posmod(calculus_graph_index + step, graphs.size()))
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		var focused: Control = get_viewport().gui_get_focus_owner()
		if focused is Button and not item_targets.is_ancestor_of(focused): return
		_apply_calculus_workspace()
	else:
		return
	get_viewport().set_input_as_handled()


# ==========================================
# 하단 그래프 UI
# ==========================================

func create_bottom_ui() -> void:
	bottom_panel = PanelContainer.new()
	bottom_panel.name = "GraphEditorBar"
	bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 16.0
	bottom_panel.offset_right = -16.0
	bottom_panel.offset_top = -280.0
	bottom_panel.offset_bottom = -16.0
	bottom_panel.theme = UI_THEME

	bottom_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(0.94)
	)

	add_child(bottom_panel)


	var margin: MarginContainer = (
		MarginContainer.new()
	)

	margin.add_theme_constant_override(
		"margin_left",
		16
	)

	margin.add_theme_constant_override(
		"margin_right",
		16
	)

	margin.add_theme_constant_override(
		"margin_top",
		12
	)

	margin.add_theme_constant_override(
		"margin_bottom",
		12
	)

	bottom_panel.add_child(margin)


	var main_box: VBoxContainer = (
		VBoxContainer.new()
	)
	main_box.add_theme_constant_override("separation", 8)

	margin.add_child(main_box)


	# ======================================
	# 상단
	# ======================================

	var header: HBoxContainer = (
		HBoxContainer.new()
	)

	main_box.add_child(header)


	var title: Label = Label.new()

	title.text = "그래프 편집"

	title.add_theme_font_size_override(
		"font_size",
		18
	)
	title.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))

	title.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	header.add_child(title)


	# Edit / delete beside "+ 그래프 추가" (user request 2026-10-11): one click
	# away from the add row, for the selected Graph. Keys G / E / D do the same.
	bar_edit_button = Button.new()
	bar_edit_button.name = "BarEditButton"
	bar_edit_button.text = "수정  E"
	bar_edit_button.custom_minimum_size = Vector2(96.0, 38.0)
	bar_edit_button.pressed.connect(_edit_selected_graph)
	header.add_child(bar_edit_button)
	bar_delete_button = Button.new()
	bar_delete_button.name = "BarDeleteButton"
	bar_delete_button.text = "삭제  D"
	bar_delete_button.custom_minimum_size = Vector2(96.0, 38.0)
	bar_delete_button.pressed.connect(_delete_selected_graph)
	header.add_child(bar_delete_button)

	start_button = Button.new()

	kb.bind_text(start_button, "실행  {start}")
	start_button.custom_minimum_size = Vector2(150.0, 42.0)
	style_primary_button(start_button)

	start_button.pressed.connect(
		_on_start_pressed
	)

	header.add_child(start_button)
	pass_warning_label = Label.new()
	pass_warning_label.name = "PassWarning"
	pass_warning_label.anchor_left = 1.0
	pass_warning_label.anchor_right = 1.0
	pass_warning_label.offset_top = -36.0
	pass_warning_label.offset_bottom = -6.0
	pass_warning_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN # Right edge on the button's.
	pass_warning_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	pass_warning_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pass_warning_label.add_theme_font_size_override("font_size", 22)
	pass_warning_label.add_theme_color_override("font_color", Color("d23c3c"))
	pass_warning_label.add_theme_color_override("font_outline_color", Color("fff3df"))
	pass_warning_label.add_theme_constant_override("outline_size", 6)
	pass_warning_label.hide()
	start_button.add_child(pass_warning_label)


	# ======================================
	# 그래프 목록
	# ======================================

	graph_list = HBoxContainer.new()
	graph_list.custom_minimum_size.y = 82.0
	graph_list.add_theme_constant_override("separation", 8)

	graph_list.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	main_box.add_child(graph_list)


	# ======================================
	# 추가 버튼
	# ======================================

	add_button = Button.new()

	kb.bind_text(add_button, "+  그래프 추가  {add}")
	add_button.custom_minimum_size = Vector2(0.0, 40.0)

	add_button.pressed.connect(
		_on_add_pressed
	)

	main_box.add_child(add_button)


	status_label = Label.new()

	status_label.text = ""
	status_label.add_theme_font_size_override("font_size", 14)
	status_label.add_theme_color_override("font_color", Color(0.48, 0.61, 0.67))

	main_box.add_child(status_label)


# ==========================================
# 그래프 목록 다시 만들기
# ==========================================

func refresh_graph_list() -> void:
	_update_stage_hud()
	for child in graph_list.get_children():
		graph_list.remove_child(child)

		child.queue_free()


	selected_graph_index = -1 if graphs.is_empty() else clampi(selected_graph_index, 0, graphs.size() - 1)
	for i in range(graphs.size()):
		var graph: GraphPlatform = graphs[i]
		var graph_button: Button = Button.new()
		graph_button.text = "%s\ny = %s" % [graph.graph_name, graph.formula]
		if graph.domain_enabled:
			graph_button.text += "\nx ∈ [%s, %s]" % [
				_format_numeric_constant(graph.domain_min),
				_format_numeric_constant(graph.domain_max),
			]
		graph_button.custom_minimum_size = Vector2(250.0, 78.0)
		graph_button.toggle_mode = true
		graph_button.clip_text = true
		graph_button.tooltip_text = graph.formula
		graph_button.modulate = graph.graph_color
		graph_button.disabled = game_started
		graph_button.button_pressed = i == selected_graph_index
		graph_button.pressed.connect(_select_graph.bind(i))
		graph_list.add_child(graph_button)
	# Graph slots (B9b): the Stage's free places show as empty cards; a click
	# adds the next Graph. Hidden in PLAY.
	if not game_started and current_stage != null:
		for i in range(graphs.size(), current_stage.data.max_graph_count):
			var slot: Button = Button.new()
			slot.name = "EmptySlot%d" % i
			slot.text = "%s
+ 빈 칸" % get_graph_name(i).trim_prefix(GRAPH_PREFIX)
			slot.custom_minimum_size = Vector2(150.0, 78.0)
			slot.tooltip_text = "눌러서 그래프 추가"
			slot.modulate = Color(1, 1, 1, 0.6)
			slot.disabled = editor_panel != null and editor_panel.visible
			slot.pressed.connect(_on_add_pressed)
			graph_list.add_child(slot)
	_update_context_panel()


func _select_graph(index: int) -> void:
	if game_started or index < 0 or index >= graphs.size():
		return
	selected_graph_index = index
	refresh_graph_list()


func _edit_selected_graph() -> void:
	if selected_graph_index >= 0:
		_on_edit_pressed(selected_graph_index)
	else:
		status_label.text = "현재 선택된 그래프가 없습니다. 그래프를 먼저 선택하세요."
		_update_context_panel()


func _delete_selected_graph() -> void:
	if selected_graph_index >= 0:
		_on_delete_pressed(selected_graph_index)


## Context arrows pick the previous / next Graph; the order, names and colors stay
## (swapping them confused which Graph was selected, user feedback 2026-10-10).
func _move_selected_graph(direction: int) -> void:
	if game_started or selected_graph_index < 0 or editor_panel.visible:
		return
	var target_index: int = selected_graph_index + direction
	if target_index < 0 or target_index >= graphs.size():
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	selected_graph_index = target_index
	refresh_graph_list()


func _update_context_panel() -> void:
	if context_normal_box == null or current_stage == null:
		return
	if game_started:
		var current_coins: int = int(player.get("coin_count"))
		var score: Dictionary = current_stage.data.calculate_score(current_coins, total_coins, graphs.size())
		var gravity: Vector2 = player.call("get_gravity_direction") as Vector2
		context_mode_label.text = "스테이지 %d" % (current_stage_index + 1)
		stage_title_label.text = current_stage.data.stage_title
		# Status only (user request 2026-10-10): keys live in the key guide.
		stage_hint_label.text = ""
		stage_rules_label.text = "코인       %d / %d\n\n그래프     %d / %d\n\n점수       %d" % [
			current_coins, total_coins,
			graphs.size(), current_stage.data.max_graph_count,
			int(score.get("total", 0)),
		]
		if current_stage.data.allowed_items.has("gravity"):
			stage_rules_label.text += "\n\n중력       %s" % _gravity_direction_symbol(gravity)
		if current_stage.data.is_tutorial(): # Practice: no coins or score (T2).
			stage_rules_label.text = "통과 점    %d / %d\n\n그래프     %d" % [_passed_count(), current_stage.data.pass_points.size(), graphs.size()]
		context_graph_label.text = _get_active_graphs_text()
		context_status_label.text = ""
		context_edit_button.hide()
		context_delete_button.hide()
		context_move_left_button.hide()
		context_move_right_button.hide()
	else:
		context_mode_label.text = "편집 · 그래프 관리"
		stage_title_label.text = current_stage.data.stage_title
		stage_hint_label.text = current_stage.data.hint
		var functions_text: String = "없음" if current_stage.data.allowed_functions.is_empty() else ", ".join(current_stage.data.allowed_functions)
		stage_rules_label.text = "그래프 %d / %d · 추천 연산 %s\n추천 함수 %s" % [
			graphs.size(), current_stage.data.max_graph_count,
			" ".join(current_stage.data.allowed_operators), functions_text,
		]
		if selected_graph_index >= 0 and selected_graph_index < graphs.size():
			var graph: GraphPlatform = graphs[selected_graph_index]
			var domain_text: String = "스테이지 전체"
			if graph.domain_enabled:
				domain_text = "%s ~ %s" % [
					_format_numeric_constant(graph.domain_min),
					_format_numeric_constant(graph.domain_max),
				]
			context_graph_label.text = "%s\n\ny = %s\n\n정의역\n%s" % [
				graph.graph_name, graph.formula, domain_text,
			]
		else:
			context_graph_label.text = "그래프를 고르세요"
		context_status_label.text = ""
		context_edit_button.visible = selected_graph_index >= 0
		context_delete_button.visible = selected_graph_index >= 0
		# Fixed "< 수정 삭제 >" row; an arrow with nothing on its side is greyed out.
		for arrow: Button in [context_move_left_button, context_move_right_button]:
			arrow.visible = selected_graph_index >= 0
		context_move_left_button.disabled = selected_graph_index <= 0
		context_move_right_button.disabled = selected_graph_index + 1 >= graphs.size()
	_update_bar_buttons()
	_update_hint_box()
	_update_key_guide()
	_update_selection_outline()
	_sync_formula_help()
	if bool(stage_13_ui.get("active")):
		stage_13_ui.call("update", self)


## Add-row edit / delete: only with a selected Graph and the formula window closed.
func _update_bar_buttons() -> void:
	if bar_edit_button == null:
		return
	var no_target: bool = game_started or selected_graph_index < 0 or editor_panel.visible
	bar_edit_button.disabled = no_target
	bar_delete_button.disabled = no_target


## EDIT: a moving dashed border around the selected Graph; nothing in PLAY or
## while a Graph is being added / edited (user request 2026-10-10).
func _update_selection_outline() -> void:
	var target: GraphPlatform = null
	var editing: bool = editor_panel != null and editor_panel.visible
	if not game_started and not editing and selected_graph_index >= 0 and selected_graph_index < graphs.size():
		target = graphs[selected_graph_index]
	if target == null:
		# Never keep a detached node: it would outlive the scene (Codex review B9g).
		if is_instance_valid(selection_outline):
			if selection_outline.get_parent() != null:
				selection_outline.get_parent().remove_child(selection_outline)
			selection_outline.queue_free()
		selection_outline = null
		return
	if not is_instance_valid(selection_outline): # Freed with its Graph, or never made.
		selection_outline = SELECTION_OUTLINE.new() as Node2D
		selection_outline.name = "SelectionOutline"
	if selection_outline.get_parent() == target:
		return
	if selection_outline.get_parent() != null:
		selection_outline.get_parent().remove_child(selection_outline)
	selection_outline.set("offset_pixels", target.line_width * 0.5 + 6.0)
	target.add_child(selection_outline)


func _get_active_graphs_text() -> String:
	var lines: PackedStringArray = PackedStringArray(["사용 중인 그래프"])
	if graphs.is_empty():
		lines.append("없음")
		return "\n".join(lines)
	for graph: GraphPlatform in graphs:
		var formula_text: String = graph.formula
		if formula_text.length() > 28:
			formula_text = formula_text.left(27) + "…"
		lines.append("%s  y = %s" % [graph.graph_name.trim_prefix(GRAPH_PREFIX), formula_text])
	return "\n".join(lines)


func _gravity_direction_symbol(direction: Vector2) -> String:
	if direction.is_equal_approx(Vector2.UP):
		return "↑  위"
	if direction.is_equal_approx(Vector2.LEFT):
		return "←  왼쪽"
	if direction.is_equal_approx(Vector2.RIGHT):
		return "→  오른쪽"
	return "↓  아래"


# ==========================================
# 수식 Editor
# ==========================================

func create_editor_ui() -> void:
	editor_panel = PanelContainer.new()
	editor_panel.name = "FormulaEditorBar"
	editor_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	editor_panel.offset_left = 16.0
	editor_panel.offset_right = -16.0
	editor_panel.offset_top = -300.0
	editor_panel.offset_bottom = -16.0
	editor_panel.theme = UI_THEME

	editor_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(0.98)
	)

	add_child(editor_panel)


	var margin: MarginContainer = (
		MarginContainer.new()
	)

	margin.add_theme_constant_override(
		"margin_left",
		20
	)

	margin.add_theme_constant_override(
		"margin_right",
		20
	)

	margin.add_theme_constant_override(
		"margin_top",
		18
	)

	margin.add_theme_constant_override(
		"margin_bottom",
		18
	)

	editor_panel.add_child(margin)


	var box: VBoxContainer = (
		VBoxContainer.new()
	)
	box.add_theme_constant_override("separation", 6)

	margin.add_child(box)


	editor_title = Label.new()

	editor_title.text = GRAPH_PREFIX + "A"

	editor_title.add_theme_font_size_override(
		"font_size",
		20
	)
	editor_title.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))

	var expression_row: HBoxContainer = (
		HBoxContainer.new()
	)
	expression_row.add_theme_constant_override("separation", 8)

	box.add_child(expression_row)
	expression_row.add_child(editor_title) # Title leads the formula line (compact, B9b).


	var y_label: Label = Label.new()

	y_label.text = "y ="

	y_label.add_theme_font_size_override(
		"font_size",
		22
	)
	y_label.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))

	expression_row.add_child(y_label)


	formula_input = LineEdit.new()
	formula_input.max_length = 4096
	formula_input.custom_minimum_size.y = 46.0

	formula_input.placeholder_text = (
		"x^2 + 3x + 2"
	)

	formula_input.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	formula_input.text_changed.connect(
		_on_formula_text_changed
	)

	expression_row.add_child(
		formula_input
	)

	domain_row = HBoxContainer.new()
	domain_row.add_theme_constant_override("separation", 8)
	box.add_child(domain_row)
	domain_toggle = CheckBox.new()
	domain_toggle.text = "x 범위"
	domain_toggle.toggled.connect(_on_domain_toggled)
	domain_row.add_child(domain_toggle)
	domain_min_input = LineEdit.new()
	domain_min_input.placeholder_text = "최소"
	domain_min_input.custom_minimum_size = Vector2(110.0, 40.0)
	domain_min_input.text_changed.connect(_on_domain_value_changed)
	domain_row.add_child(domain_min_input)
	domain_to_label = Label.new()
	domain_to_label.text = "~"
	domain_row.add_child(domain_to_label)
	domain_max_input = LineEdit.new()
	domain_max_input.placeholder_text = "최대"
	domain_max_input.custom_minimum_size = Vector2(110.0, 40.0)
	domain_max_input.text_changed.connect(_on_domain_value_changed)
	domain_row.add_child(domain_max_input)
	keypad_target = formula_input
	for line: LineEdit in [formula_input, domain_min_input, domain_max_input]:
		line.focus_entered.connect(func() -> void: keypad_target = line)
	domain_error = Label.new()
	domain_error.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	domain_error.add_theme_font_size_override("font_size", 14)
	domain_error.add_theme_color_override("font_color", Color(0.48, 0.61, 0.67))
	domain_row.add_child(domain_error)
	domain_row.hide()


	formula_error = Label.new()

	formula_error.text = ""
	formula_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	formula_error.custom_minimum_size.y = 18.0

	box.add_child(formula_error)


	# Mouse keypad like the Adventure edit window (user decision 2026-10-09):
	# buttons never take focus, so typing keeps going to the formula line.
	formula_keypad = GridContainer.new()
	formula_keypad.columns = 14
	formula_keypad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formula_keypad.add_theme_constant_override("h_separation", 5)
	formula_keypad.add_theme_constant_override("v_separation", 5)
	box.add_child(formula_keypad)
	for entry: Array in FORMULA_KEYS:
		var key_button: Button = Button.new()
		key_button.text = entry[0]
		key_button.custom_minimum_size = Vector2(48, 32)
		key_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key_button.add_theme_font_size_override("font_size", 17)
		key_button.focus_mode = Control.FOCUS_NONE
		key_button.pressed.connect(_insert_formula_token.bind(String(entry[1])))
		formula_keypad.add_child(key_button)
	var example: Label = Label.new()
	example.text = "키보드나 아래 버튼으로 입력 · x 범위 칸을 누르면 버튼이 그 칸에 입력 · Enter 확정 · ESC 취소"
	example.add_theme_font_size_override("font_size", 14)
	example.add_theme_color_override("font_color", Color(0.48, 0.61, 0.67))
	example.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	example.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	domain_row.add_child(example) # Shares the x-range line (keeps the window low).

	# Confirm / cancel sit at the end of the formula line (Adventure layout).
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	expression_row.add_child(buttons)


	var cancel_button: Button = Button.new()
	editor_cancel_button = cancel_button

	cancel_button.text = "취소"
	cancel_button.custom_minimum_size = Vector2(110.0, 40.0)

	cancel_button.pressed.connect(
		_on_cancel_pressed
	)

	buttons.add_child(cancel_button)


	save_button = Button.new()

	save_button.text = "확정"
	save_button.custom_minimum_size = Vector2(130.0, 40.0)
	style_primary_button(save_button)

	save_button.pressed.connect(
		_on_save_pressed
	)

	buttons.add_child(save_button)


	editor_panel.hide()


# ==========================================
# 도움말
# ==========================================

## Formula help (B9g): its own box in the free bottom-right corner, shown the
## whole time the formula editor is open, with what each function means.
const FORMULA_HELP_ROWS: Array[Array] = [
	["+ - * / ^", "사칙연산 · 거듭제곱"],
	["2x · 3(x+1)", "곱셈 * 생략 가능"],
	["sin(x)", "사인 · 물결 (주기 2π)"],
	["cos(x)", "코사인 · 물결"],
	["tan(x)", "탄젠트 · 끊기는 곡선"],
	["sqrt(x)", "제곱근 √x (x ≥ 0)"],
	["abs(x)", "절댓값 |x| · V자"],
	["exp(x)", "e 지수함수 eˣ"],
	["log(x)", "자연로그 ln x (x > 0)"],
	["pi · e", "상수 3.14… · 2.71…"],
]


func create_formula_help() -> void:
	formula_help = PanelContainer.new()
	formula_help.name = "FormulaHelp"
	formula_help.theme = PROTOTYPE_UI_THEME
	var style: StyleBoxFlat = make_window_style(WINDOW_TEXT, 1)
	style.content_margin_left = 16.0
	style.content_margin_right = 16.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 14.0
	formula_help.add_theme_stylebox_override("panel", style)
	formula_help.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	formula_help.offset_left = -336.0
	formula_help.offset_right = -16.0
	formula_help.grow_vertical = Control.GROW_DIRECTION_BEGIN # Grows up from the bottom edge.
	formula_help.offset_top = -16.0
	formula_help.offset_bottom = -16.0
	formula_help.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(formula_help)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	formula_help.add_child(box)
	var title: Label = Label.new()
	title.text = "수식 도움말"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", WINDOW_TEXT)
	box.add_child(title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	box.add_child(grid)
	for row: Array in FORMULA_HELP_ROWS:
		for index: int in range(2):
			var cell: Label = Label.new()
			cell.text = String(row[index])
			cell.add_theme_font_size_override("font_size", 15)
			cell.add_theme_color_override("font_color", WINDOW_TEXT if index == 0 else Color(0.27, 0.36, 0.44))
			grid.add_child(cell)
	formula_help.hide()


func _sync_formula_help() -> void:
	if formula_help != null:
		formula_help.visible = editor_panel.visible and not game_started


## Translucent key guide on the map's top-left, like Adventure (B9b).
func create_key_guide() -> void:
	key_guide = PanelContainer.new()
	key_guide.name = "KeyGuide"
	key_guide.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	key_guide.offset_left = 16
	key_guide.offset_top = 64
	key_guide.modulate.a = 0.72
	key_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1, 0.97, 0.9, 0.85)
	style.border_color = Color("21384f")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	key_guide.add_theme_stylebox_override("panel", style)
	key_guide_label = Label.new()
	key_guide_label.add_theme_font_size_override("font_size", 19)
	key_guide_label.add_theme_color_override("font_color", Color("21384f"))
	key_guide.add_child(key_guide_label)
	add_child(key_guide)


## Every puzzle key lives here (single-player only, not the Adventure keys).
## H closes it to a one-line tag and opens it again.
func _update_key_guide() -> void:
	if key_guide_label == null or current_stage == null:
		return
	key_guide.modulate.a = 0.72 if key_guide_open else 0.6
	if not key_guide_open:
		key_guide_label.text = kb.fmt("{help}  키 설명")
		return
	var lines: PackedStringArray = PackedStringArray()
	if game_started:
		lines.append_array([kb.fmt("{left} {right}  이동"), kb.fmt("↑ / {jump}  점프 (누르고 있으면 계속)")])
		if not current_stage.data.allowed_items.is_empty():
			lines.append(kb.fmt("{item1} {item2} {item3} {item4}  아이템"))
		if current_stage.data.allowed_items.has("gravity"):
			lines.append("중력 아이템  ↑ ↓ ← →로 방향")
		lines.append(kb.fmt("{restart}  편집으로"))
	else:
		lines.append_array([kb.fmt("{add}  그래프 추가 · {edit}  수정 · {delete}  삭제"), kb.fmt("← →  그래프 고르기 · {start}  실행"), "Enter  수식 확정 · ESC  창 닫기"])
	lines.append(kb.fmt("ESC  메뉴 · {help}  키 설명 닫기"))
	key_guide_label.text = "\n".join(lines)


## Keypad token into the formula line or the x range box last clicked:
## text at the caret ("()" puts the caret inside, ")" steps over a ")"), ⌫ or C.
func _insert_formula_token(token: String) -> void:
	var target: LineEdit = keypad_target if keypad_target != null and keypad_target.is_visible_in_tree() else formula_input
	if target != formula_input and token not in DOMAIN_KEY_TOKENS:
		return # x range boxes take numbers only.
	var text: String = target.text
	var caret: int = target.caret_column
	if target.has_selection(): # Add/Edit open with the formula selected (Codex review).
		var from: int = target.get_selection_from_column()
		var to: int = target.get_selection_to_column()
		target.deselect()
		text = text.left(from) + text.substr(to) # Typing or ⌫ replaces the selection.
		caret = from
		if token == "back":
			token = "" # The selection itself was the deletion.
	if token.is_empty():
		pass
	elif token == "clear":
		text = ""
		caret = 0
	elif token == "back":
		if caret > 0:
			text = text.left(caret - 1) + text.substr(caret)
			caret -= 1
	elif token == ")" and text.substr(caret, 1) == ")":
		caret += 1 # Leave an auto-closed function without caret keys.
	else:
		var inner: bool = token.ends_with("()")
		var insert: String = token.trim_suffix(")") if inner else token
		text = text.left(caret) + insert + (")" if inner else "") + text.substr(caret)
		caret += insert.length()
	target.text = text
	target.caret_column = caret
	if target == formula_input:
		_on_formula_text_changed(text) # Same live preview as typing.
	else:
		_validate_and_preview_domain()
	if not target.has_focus():
		target.grab_focus()


func create_help_ui() -> void:
	help_panel = PanelContainer.new()
	help_panel.name = "HelpContext"
	help_panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	help_panel.theme = UI_THEME
	help_panel.add_theme_stylebox_override("panel", make_panel_style(0.98))
	mini_hud.get_node("ContextRoot").add_child(help_panel)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 18)
	margin.add_theme_constant_override("margin_right", 18)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_bottom", 16)
	help_panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var title: Label = Label.new()
	title.text = "도움말"
	title.add_theme_font_size_override("font_size", 21)
	title.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))
	box.add_child(title)
	var help_text: Label = Label.new()
	help_text.add_theme_font_size_override("font_size", 14)
	help_text.add_theme_color_override("font_color", Color(0.76, 0.84, 0.87))
	help_text.text = (
		"수식\n"
		+ "+  -  *  /  %  ^\n"
		+ "3x · 2(x+1) · 3sin(x)\n"
		+ "sin cos tan sqrt abs exp log\n"
		+ "constants: pi · e\n\n"
		+ "조작\n"
		+ "이동  {left} {right}\n"
		+ "점프  ↑ / {jump}\n"
		+ "아이템  {item1} {item2} {item3} {item4}\n"
		+ "편집으로  {restart}\n"
		+ "도움말  {help}\n\n"
		+ "아이템\n"
		+ "미분 d/dx  기울기로 (x^2→2x)\n"
		+ "적분 ∫  넓이로 (2x→x^2+C)\n"
		+ "중력  ↑ ↓ ← → 방향 고르기"
	)
	kb.bind_text(help_text, help_text.text)
	box.add_child(help_text)
	var close_button: Button = Button.new()
	kb.bind_text(close_button, "닫기  {help}")
	close_button.custom_minimum_size.y = 42.0
	close_button.pressed.connect(toggle_help)
	box.add_child(close_button)
	help_panel.hide()


# ==========================================
# 플레이 중 작은 HUD
# ==========================================

func create_mini_hud() -> void:
	mini_hud = PanelContainer.new()
	mini_hud.name = "RightContextPanel"
	mini_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mini_hud.offset_left = -330.0
	mini_hud.offset_right = -16.0
	mini_hud.offset_top = 120.0
	mini_hud.offset_bottom = 664.0
	mini_hud.theme = UI_THEME
	mini_hud.add_theme_stylebox_override("panel", make_panel_style(0.94))
	add_child(mini_hud)
	var root_control: Control = Control.new()
	root_control.name = "ContextRoot"
	root_control.set_anchors_preset(Control.PRESET_FULL_RECT)
	mini_hud.add_child(root_control)
	context_normal_box = VBoxContainer.new()
	context_normal_box.set_anchors_preset(Control.PRESET_FULL_RECT)
	context_normal_box.offset_left = 18.0
	context_normal_box.offset_right = -18.0
	context_normal_box.offset_top = 16.0
	context_normal_box.offset_bottom = -16.0
	context_normal_box.add_theme_constant_override("separation", 10)
	root_control.add_child(context_normal_box)
	context_mode_label = Label.new()
	context_mode_label.add_theme_font_size_override("font_size", 18)
	context_mode_label.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))
	context_normal_box.add_child(context_mode_label)
	stage_title_label = Label.new()
	stage_title_label.add_theme_font_size_override("font_size", 18)
	stage_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context_normal_box.add_child(stage_title_label)
	stage_hint_label = Label.new()
	stage_hint_label.add_theme_font_size_override("font_size", 13)
	stage_hint_label.add_theme_color_override("font_color", Color(0.56, 0.68, 0.73))
	stage_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context_normal_box.add_child(stage_hint_label)
	stage_rules_label = Label.new()
	stage_rules_label.add_theme_font_size_override("font_size", 12)
	stage_rules_label.add_theme_color_override("font_color", Color(0.39, 0.56, 0.62))
	stage_rules_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context_normal_box.add_child(stage_rules_label)
	context_graph_label = Label.new()
	context_graph_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	context_graph_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	context_graph_label.clip_text = true
	context_graph_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	context_graph_label.add_theme_font_size_override("font_size", 16)
	context_normal_box.add_child(context_graph_label)
	context_status_label = Label.new()
	context_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	context_status_label.add_theme_font_size_override("font_size", 16)
	context_normal_box.add_child(context_status_label)
	var move_row: HBoxContainer = HBoxContainer.new()
	context_normal_box.add_child(move_row)
	context_move_left_button = Button.new()
	context_move_left_button.text = "←"
	context_move_left_button.pressed.connect(_move_selected_graph.bind(-1))
	move_row.add_child(context_move_left_button)
	context_move_right_button = Button.new()
	context_move_right_button.text = "→"
	context_move_right_button.pressed.connect(_move_selected_graph.bind(1))
	context_edit_button = Button.new()
	context_edit_button.text = "수정"
	context_edit_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	context_edit_button.pressed.connect(_edit_selected_graph)
	move_row.add_child(context_edit_button)
	context_delete_button = Button.new()
	context_delete_button.text = "삭제"
	context_delete_button.pressed.connect(_delete_selected_graph)
	move_row.add_child(context_delete_button)
	move_row.add_child(context_move_right_button) # "< 수정 삭제 >" (user request 2026-10-10).
	hint_box = VBoxContainer.new()
	hint_box.add_theme_constant_override("separation", 6)
	context_normal_box.add_child(hint_box)
	star_goal_label = Label.new()
	star_goal_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_box.add_child(star_goal_label)
	hint_label = Label.new()
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint_box.add_child(hint_label)
	# Light-bulb icon button, no text (user decision 2026-10-09).
	hint_button = Button.new()
	hint_button.custom_minimum_size = Vector2(52.0, 44.0)
	hint_button.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	hint_button.pressed.connect(_show_next_hint)
	hint_box.add_child(hint_button)
	var bulb: Control = Control.new()
	bulb.name = "BulbIcon"
	bulb.set_anchors_preset(Control.PRESET_FULL_RECT)
	bulb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bulb.draw.connect(_draw_bulb.bind(bulb))
	hint_button.add_child(bulb)
	var help_button: Button = Button.new()
	kb.bind_text(help_button, "도움말  {help}")
	help_button.pressed.connect(toggle_help)
	help_button.visible = false # H toggles the key guide (B9g); kept as the box's last child for the skin.
	context_normal_box.add_child(help_button)
	mini_hud.show()


## Light bulb drawn in place (no bulb texture in the UI pack).
func _draw_bulb(canvas: Control) -> void:
	var center: Vector2 = canvas.size * 0.5 + Vector2(0.0, -4.0)
	canvas.draw_circle(center, 9.0, Color("f2c14e"))
	canvas.draw_arc(center, 9.0, 0.0, TAU, 32, WINDOW_TEXT, 2.0, true)
	canvas.draw_line(center + Vector2(-3.0, 2.0), center + Vector2(0.0, -2.0), WINDOW_TEXT, 1.5, true)
	canvas.draw_line(center + Vector2(0.0, -2.0), center + Vector2(3.0, 2.0), WINDOW_TEXT, 1.5, true)
	canvas.draw_rect(Rect2(center + Vector2(-5.0, 9.0), Vector2(10.0, 4.0)), WINDOW_TEXT)
	canvas.draw_rect(Rect2(center + Vector2(-3.0, 14.0), Vector2(6.0, 2.0)), WINDOW_TEXT)
	for angle: float in [-PI * 0.5, -PI * 0.2, -PI * 0.8, 0.0, PI]:
		var direction: Vector2 = Vector2.from_angle(angle)
		canvas.draw_line(center + direction * 12.0, center + direction * 15.0, Color("e2725b"), 2.0, true)


## Star goals of this Stage (B9d).
func _star_goal_text() -> String:
	return "★ 클리어 · ★★ 코인 모두 · ★★★ 그래프 %d개 이하" % maxi(1, current_stage.data.recommended_graph_count)


## The last hint is the example answer (opening it is what counts: typing the
## shown answer by hand would dodge a button-only rule). Puzzle Stages put the
## path circles just before it (user request 2026-10-11): path = at most ★★,
## answer = at most ★. Hints 1–2 stay free.
func _answer_hint_open() -> bool:
	var steps: int = _hint_steps().size()
	return steps >= 3 and hint_level >= steps


func _has_path_hint() -> bool:
	return current_stage != null and not current_stage.data.is_tutorial() and not current_stage.data.hint_graphs.is_empty()


func _path_hint_open() -> bool:
	return _has_path_hint() and hint_level >= _hint_steps().size() - 1


func _hint_star_cap() -> int:
	if _answer_hint_open():
		return 1 if _has_path_hint() else 2
	return 2 if _path_hint_open() else 3


func _clear_stars() -> int:
	var stars: int = STAGE_PROGRESS.stars_for(true, int(player.get("coin_count")), total_coins, int(last_score.get("total", 0)))
	return mini(stars, _hint_star_cap())


func _hint_steps() -> PackedStringArray:
	var steps: PackedStringArray = PackedStringArray()
	if not current_stage.data.hint.is_empty():
		steps.append(current_stage.data.hint)
	steps.append_array(current_stage.data.hint_steps)
	if _has_path_hint() and not steps.is_empty():
		var text: String = "그래프가 지나갈 길을 맵에 원으로 표시했습니다. 그래프가 원을 지나면 초록색으로 바뀝니다. 원을 지나지 않아도 실행할 수 있습니다."
		if current_stage.data.hint_graphs.size() > 1:
			text += "\n원 안의 글자는 그 길을 만드는 그래프(그래프 A, B …)이고 색도 그 그래프와 같습니다."
		steps.insert(steps.size() - 1, text)
	return steps


## Hint 3 circles: the Stage's hint_path_points, or four points spread over each
## example Graph's x range (user decision 2026-10-12: automatic, hand-placed only
## where that reads badly). Returns (x, y, example index).
func _hint_path_entries() -> PackedVector3Array:
	var data: StageData = current_stage.data
	if not data.hint_path_points.is_empty():
		return data.hint_path_points
	var entries: PackedVector3Array = PackedVector3Array()
	for index: int in range(data.hint_graphs.size()):
		var example: Dictionary = _parse_hint_graph(data.hint_graphs[index])
		var formula: MathFormula = MathFormula.new()
		if not formula.compile(String(example["formula"])):
			continue
		# Spread over the part that shows on the grid (a line may leave it).
		var low: float = float(example["min"])
		var high: float = float(example["max"])
		var shown: PackedFloat32Array = PackedFloat32Array()
		for step: int in range(201):
			var x: float = lerpf(low, high, step / 200.0)
			var y: float = formula.evaluate(x)
			if is_finite(y) and y >= data.graph_y_min and y <= data.graph_y_max:
				shown.append(x)
		if shown.is_empty():
			continue
		for t: float in [0.12, 0.37, 0.63, 0.88]:
			var x: float = shown[roundi(t * (shown.size() - 1))]
			entries.append(Vector3(x, formula.evaluate(x), index))
	return entries


## (Re)builds the path circles when hint 3 is open; they stay on this Stage.
func _refresh_hint_path() -> void:
	if hint_path_markers != null and is_instance_valid(hint_path_markers):
		hint_path_markers.queue_free()
	hint_path_markers = null
	hint_path_math.clear()
	if current_stage == null or not _path_hint_open():
		return
	var data: StageData = current_stage.data
	var labelled: bool = data.hint_graphs.size() > 1 # Letters only when there are several Graphs.
	var stage_points: PackedVector2Array = PackedVector2Array()
	var letters: PackedStringArray = PackedStringArray()
	var colors: Array[Color] = []
	for entry: Vector3 in _hint_path_entries():
		hint_path_math.append(Vector2(entry.x, entry.y))
		stage_points.append(data.math_to_stage_position(Vector2(entry.x, entry.y)))
		letters.append(get_graph_name(int(entry.z)).trim_prefix(GRAPH_PREFIX) if labelled else "") # "A", not "그래프 A".
		colors.append(get_graph_color(int(entry.z)))
	hint_path_markers = PASS_MARKERS.new() as Node2D
	hint_path_markers.name = "HintPath"
	hint_path_markers.z_index = 5
	hint_path_markers.set("points", stage_points)
	hint_path_markers.set("labels", letters)
	hint_path_markers.set("colors", colors)
	hint_path_markers.visible = not game_started
	current_stage.add_child(hint_path_markers)
	hint_path_markers.call("set_states", _points_passed(hint_path_math))


## Bulb button: opens the hint window (the first click also opens step 1).
## Hints never change stars (user decision 2026-10-09).
func _show_next_hint() -> void:
	if current_stage == null or game_started:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	hint_level = clampi(maxi(hint_level, 1), 0, _hint_steps().size())
	_open_hint_window(hint_level)


## EDIT only: star goals, how many hint steps are open, and the bulb button.
func _update_hint_box() -> void:
	hint_box.visible = not game_started
	if game_started:
		if hint_window != null:
			hint_window.hide()
		return
	var steps: PackedStringArray = _hint_steps()
	star_goal_label.text = "별점 목표\n" + _star_goal_text().replace(" · ", "\n")
	star_goal_label.visible = not current_stage.data.is_tutorial()
	if _hint_star_cap() < 3:
		star_goal_label.text += "\n힌트 %d 사용 · 최대 %s" % [_hint_steps().size() - (0 if _answer_hint_open() else 1), "★".repeat(_hint_star_cap())]
	hint_label.text = "힌트 %d / %d 열림" % [mini(hint_level, steps.size()), steps.size()]
	hint_label.visible = hint_level > 0
	hint_button.visible = not steps.is_empty()
	hint_button.tooltip_text = "힌트 창 열기"
	for label: Label in [star_goal_label, hint_label]:
		label.add_theme_font_size_override("font_size", 20) # 20 is the smallest text (UI redesign).
		label.add_theme_color_override("font_color", WINDOW_TEXT)


## Hint window (B9e): large text over the map, one step at a time, and the
## example Graphs of the last step as buttons that draw them right away.
func create_hint_window() -> void:
	hint_window = PanelContainer.new()
	hint_window.name = "HintWindow"
	hint_window.theme = window_theme() # Same window look as Clear / Pause.
	hint_window.add_theme_stylebox_override("panel", make_window_style(WINDOW_TEXT, 2))
	hint_window.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	hint_window.custom_minimum_size = Vector2(860.0, 0.0)
	add_child(hint_window)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	hint_window.add_child(box)
	var header: HBoxContainer = HBoxContainer.new()
	header.add_theme_constant_override("separation", 10)
	box.add_child(header)
	header.add_child(UI.icon_rect("bulb", 40))
	hint_window_title = Label.new()
	hint_window_title.add_theme_font_size_override("font_size", 36)
	hint_window_title.add_theme_color_override("font_color", WINDOW_TEXT)
	hint_window_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(hint_window_title)
	hint_tabs = HBoxContainer.new()
	hint_tabs.add_theme_constant_override("separation", 6)
	header.add_child(hint_tabs)
	var close: Button = _window_button(header, "닫기", _close_hint_window)
	close.custom_minimum_size = Vector2(96.0, 44.0)
	hint_body = VBoxContainer.new()
	hint_body.add_theme_constant_override("separation", 12)
	box.add_child(hint_body)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(actions)
	hint_next_button = _window_button(actions, "다음 힌트", _open_next_hint_step, true)
	hint_next_button.theme_type_variation = &"YellowButton"
	hint_window.hide()


func _open_next_hint_step() -> void:
	if current_stage == null or game_started:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	hint_level = mini(hint_level + 1, _hint_steps().size())
	if hint_path_markers == null:
		_refresh_hint_path()
	_open_hint_window(hint_level)


func _close_hint_window() -> void:
	if hint_window.visible:
		get_node("/root/GameAudio").play_sound(&"ui_back")
	hint_window.hide()


func _open_hint_window(step: int) -> void:
	var steps: PackedStringArray = _hint_steps()
	if steps.is_empty() or game_started:
		return
	hint_view_step = clampi(step, 1, mini(hint_level, steps.size()))
	hint_window_title.text = "힌트 %d" % hint_view_step
	for child: Node in hint_tabs.get_children():
		hint_tabs.remove_child(child)
		child.queue_free()
	if hint_level > 1: # Opened steps stay one click away.
		for index: int in range(1, hint_level + 1):
			var tab: Button = _window_button(hint_tabs, str(index), _open_hint_window.bind(index), index == hint_view_step)
			tab.custom_minimum_size = Vector2(48.0, 44.0)
	for child: Node in hint_body.get_children():
		hint_body.remove_child(child)
		child.queue_free()
	var text: String = steps[hint_view_step - 1]
	var examples: PackedStringArray = current_stage.data.hint_graphs
	if hint_view_step == steps.size() and not examples.is_empty():
		for index: int in range(examples.size()):
			_add_hint_graph_row(index, examples[index])
		var tip: Label = _hint_text_label("버튼을 누르면 그 칸에 그래프가 바로 그려집니다.", 17)
		tip.add_theme_color_override("font_color", Color(0.39, 0.5, 0.56))
		hint_body.add_child(tip)
	if not text.is_empty():
		hint_body.add_child(_hint_text_label(text, 22))
	hint_next_button.visible = hint_level < steps.size() and hint_view_step == hint_level
	var answer_next: bool = steps.size() >= 3 and hint_level == steps.size() - 1 and not current_stage.data.is_tutorial()
	var path_next: bool = _has_path_hint() and hint_level == steps.size() - 2
	var cap_text: String = "★" if _has_path_hint() else "★★"
	hint_next_button.text = "예시 답 보기 (최대 %s)" % cap_text if answer_next else ("경로 보기 (최대 ★★)" if path_next else "다음 힌트")
	if (answer_next or path_next) and hint_next_button.visible:
		var warning: Label = _hint_text_label(
			"다음 힌트는 예시 답입니다. 열면 이 스테이지는 최대 %s까지만 받습니다." % cap_text if answer_next
			else "다음 힌트는 그래프가 지나갈 길입니다. 열면 이 스테이지는 최대 ★★까지만 받습니다.", 18)
		warning.add_theme_color_override("font_color", Color("b8433a"))
		hint_body.add_child(warning)
	hint_window.reset_size()
	hint_window.show()
	_place_hint_window()
	_update_context_panel()


## Centered on the map, near its top.
func _place_hint_window() -> void:
	var map_rect: Rect2 = map_host.get_global_rect()
	var window_size: Vector2 = hint_window.get_combined_minimum_size()
	hint_window.size = window_size
	hint_window.position = Vector2(
		maxf(16.0, map_rect.get_center().x - window_size.x * 0.5),
		map_rect.position.y + 18.0
	)


func _hint_text_label(text: String, font_size: int) -> Label:
	var label: Label = Label.new()
	label.text = text
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 780.0
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", WINDOW_TEXT)
	return label


## One example: [그래프 A] button, then "y = …" and "x: [min, max]".
func _add_hint_graph_row(index: int, entry: String) -> void:
	var example: Dictionary = _parse_hint_graph(entry)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 18)
	hint_body.add_child(row)
	var button: Button = _window_button(row, get_graph_name(index), _apply_hint_graph.bind(index), true)
	button.name = "HintGraph%d" % index
	button.custom_minimum_size = Vector2(150.0, 64.0)
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var lines: VBoxContainer = VBoxContainer.new()
	lines.add_theme_constant_override("separation", 2)
	row.add_child(lines)
	var formula: Label = _hint_text_label("y = " + String(example["formula"]), 24)
	formula.custom_minimum_size.x = 600.0
	lines.add_child(formula)
	var domain: Label = _hint_text_label("x: [%s, %s]" % [
		_format_numeric_constant(float(example["min"])), _format_numeric_constant(float(example["max"])),
	], 20)
	domain.custom_minimum_size.x = 600.0
	domain.add_theme_color_override("font_color", Color(0.39, 0.5, 0.56))
	lines.add_child(domain)


## "formula|min|max"; an empty min/max means the Stage's whole x range.
func _parse_hint_graph(entry: String) -> Dictionary:
	var parts: PackedStringArray = entry.split("|")
	var data: StageData = current_stage.data
	var has_domain: bool = parts.size() >= 3 and not parts[1].strip_edges().is_empty() and not parts[2].strip_edges().is_empty()
	return {
		"formula": parts[0].strip_edges(),
		"domain": has_domain,
		"min": parts[1].to_float() if has_domain else data.graph_x_min,
		"max": parts[2].to_float() if has_domain else data.graph_x_max,
	}


## Draws example `index` in that Graph slot through the normal Add/Edit + Confirm path.
## Missing earlier slots are filled with their own examples first.
func _apply_hint_graph(index: int) -> void:
	if current_stage == null or game_started:
		return
	var examples: PackedStringArray = current_stage.data.hint_graphs
	if index < 0 or index >= examples.size():
		return
	if editor_panel.visible:
		_on_cancel_pressed()
	for slot: int in range(mini(graphs.size(), index), index + 1):
		var example: Dictionary = _parse_hint_graph(examples[slot])
		if slot < graphs.size():
			_on_edit_pressed(slot)
		else:
			_on_add_pressed()
		if editing_graph == null: # Graph limit reached.
			return
		formula_input.text = String(example["formula"])
		domain_toggle.button_pressed = bool(example["domain"])
		domain_min_input.text = _format_numeric_constant(float(example["min"]))
		domain_max_input.text = _format_numeric_constant(float(example["max"]))
		_on_formula_text_changed(formula_input.text)
		_validate_and_preview_domain()
		_on_save_pressed()
		if editing_graph != null: # Not accepted; leave the editor open to show why.
			return
	selected_graph_index = index
	refresh_graph_list()


# ==========================================
# + 그래프 추가
# ==========================================

func _on_add_pressed() -> void:
	if current_stage == null:
		return
	if graphs.size() >= current_stage.data.max_graph_count:
		status_label.text = "최대 %d개까지 생성할 수 있습니다." % current_stage.data.max_graph_count
		return
	if game_started:
		return

	if editor_panel.visible:
		status_label.text = (
			"현재 편집을 먼저 끝내세요."
		)

		return


	var graph: GraphPlatform = (
		GRAPH_SCENE.instantiate()
		as GraphPlatform
	)


	if graph == null:
		push_error(
			"GraphPlatform 생성 실패"
		)

		return


	var index: int = graphs.size()
	# The preview Graph is not in graphs until Apply; keep the committed selection.


	graph.position = graph_origin
	graph.x_min = current_stage.data.graph_x_min
	graph.x_max = current_stage.data.graph_x_max
	graph.domain_min = graph.x_min
	graph.domain_max = graph.x_max
	graph.domain_enabled = false
	graph.pixels_per_unit = current_stage.data.pixels_per_unit
	if current_stage.data.is_tutorial(): # Practice keeps curves on the grid (log/tan tails, T3).
		graph.clip_y_min = current_stage.data.graph_y_min
		graph.clip_y_max = current_stage.data.graph_y_max
	graph.formula = "0"


	graph.set_identity(
		get_graph_name(index),
		get_graph_color(index)
	)


	graphs_root.add_child(graph)


	graph.set_preview_mode()


	editing_graph = graph

	editing_is_new = true

	open_editor(
		graph,
		"그래프 추가"
	)


# ==========================================
# 수정
# ==========================================

func _on_edit_pressed(
	index: int
) -> void:

	if game_started or editor_panel.visible:
		return

	if (
		index < 0
		or index >= graphs.size()
	):
		return


	var graph: GraphPlatform = graphs[index]
	selected_graph_index = index


	editing_is_new = false

	var preview: GraphPlatform = GRAPH_SCENE.instantiate() as GraphPlatform
	preview.position = graph.position
	preview.x_min = graph.x_min
	preview.x_max = graph.x_max
	preview.domain_enabled = graph.domain_enabled
	preview.domain_min = graph.domain_min
	preview.domain_max = graph.domain_max
	preview.pixels_per_unit = graph.pixels_per_unit
	preview.sample_step = graph.sample_step
	preview.line_width = graph.line_width
	preview.max_segment_jump_pixels = graph.max_segment_jump_pixels
	preview.max_abs_y_units = graph.max_abs_y_units
	preview.clip_y_min = graph.clip_y_min
	preview.clip_y_max = graph.clip_y_max
	preview.formula = graph.formula
	preview.graph_name = graph.graph_name
	preview.graph_color = graph.graph_color
	graphs_root.add_child(preview)
	preview.set_preview_mode()
	graph.hide()
	editing_source_graph = graph
	editing_graph = preview


	open_editor(
		graph,
		graph.graph_name + " 수정"
	)


# ==========================================
# 삭제
# ==========================================

func _on_delete_pressed(
	index: int
) -> void:

	if game_started or editor_panel.visible:
		return

	if (
		index < 0
		or index >= graphs.size()
	):
		return


	var graph: GraphPlatform = graphs[index]


	graphs.remove_at(index)
	get_node("/root/GameAudio").play_sound(&"ui")
	if graphs.is_empty():
		selected_graph_index = -1
	else:
		selected_graph_index = mini(index, graphs.size() - 1)


	graph.queue_free()


	# C가 있었다면 B가 되는 식으로
	# 이름/색 전체 재정렬
	refresh_graph_metadata()

	refresh_graph_list()


	status_label.text = (
		"그래프를 삭제했습니다."
	)


# ==========================================
# Editor 열기
# ==========================================

func open_editor(
	graph: GraphPlatform,
	title_text: String
) -> void:
	_set_help_mode(false) # Formula help now sits in its own box (FormulaHelp).
	get_node("/root/GameAudio").play_sound(&"ui")
	bottom_panel.hide()

	editor_title.text = title_text


	suppress_formula_signal = true

	formula_input.text = graph.formula

	suppress_formula_signal = false
	suppress_domain_signal = true
	domain_row.show()
	domain_toggle.button_pressed = graph.domain_enabled
	domain_min_input.text = _format_numeric_constant(graph.domain_min)
	domain_max_input.text = _format_numeric_constant(graph.domain_max)
	_set_domain_inputs_visible(graph.domain_enabled)
	domain_error.text = "스테이지 범위 안에서 최소 < 최대"
	suppress_domain_signal = false


	formula_valid = true
	domain_valid = true

	formula_error.text = (
		"실시간 미리보기 중"
	)

	formula_error.modulate = Color(
		0.5,
		1.0,
		0.6
	)


	save_button.disabled = false


	editor_panel.show()


	keypad_target = formula_input
	_update_selection_outline()
	_sync_formula_help()
	_update_bar_buttons()
	formula_input.grab_focus()

	formula_input.select_all()
	_on_formula_text_changed(formula_input.text)
	_validate_and_preview_domain()


func _on_domain_toggled(enabled: bool) -> void:
	_set_domain_inputs_visible(enabled)
	_validate_and_preview_domain()


func _set_domain_inputs_visible(enabled: bool) -> void:
	domain_min_input.visible = enabled
	domain_to_label.visible = enabled
	domain_max_input.visible = enabled
	domain_min_input.editable = enabled
	domain_max_input.editable = enabled


func _on_domain_value_changed(_new_text: String) -> void:
	_validate_and_preview_domain()


func _validate_and_preview_domain() -> bool:
	if suppress_domain_signal or editing_graph == null:
		return true
	if not domain_toggle.button_pressed:
		domain_valid = editing_graph.set_domain(false, editing_graph.x_min, editing_graph.x_max)
		domain_error.text = "그래프 전체 범위를 사용합니다."
		domain_error.add_theme_color_override("font_color", Color(0.48, 0.61, 0.67))
		save_button.disabled = not formula_valid or not domain_valid
		return domain_valid
	var minimum_text: String = domain_min_input.text.strip_edges()
	var maximum_text: String = domain_max_input.text.strip_edges()
	if not minimum_text.is_valid_float() or not maximum_text.is_valid_float():
		domain_valid = false
		domain_error.text = "x 범위에는 숫자만 입력하세요."
		domain_error.add_theme_color_override("font_color", Color("#b8433a"))
		save_button.disabled = true
		return false
	var minimum: float = minimum_text.to_float()
	var maximum: float = maximum_text.to_float()
	domain_valid = editing_graph.set_domain(true, minimum, maximum)
	if not domain_valid:
		domain_error.text = "x 범위는 스테이지 안에서 최소 < 최대여야 합니다."
		domain_error.add_theme_color_override("font_color", Color("#b8433a"))
		save_button.disabled = true
		return false
	domain_error.text = "그래프가 놓이는 범위: x ∈ [%s, %s]" % [minimum_text, maximum_text]
	domain_error.add_theme_color_override("font_color", Color("#2f7d4a")) # Readable OK green on cream.
	save_button.disabled = not formula_valid
	return true


# ==========================================
# 입력 변경 → 실시간 Preview
# ==========================================

func _on_formula_text_changed(
	new_text: String
) -> void:

	if suppress_formula_signal:
		return


	if editing_graph == null:
		return


	var restriction_error: String = current_stage.data.validate_formula(new_text)
	if not restriction_error.is_empty():
		formula_valid = false
		save_button.disabled = true
		formula_error.text = "오류: " + restriction_error
		formula_error.modulate = Color(1.0, 0.4, 0.4)
		return

	var success: bool = (
		editing_graph.try_set_formula(
			new_text
		)
	)


	formula_valid = success

	save_button.disabled = not success or not domain_valid


	if success:
		formula_error.text = (
			"수식 정상 - 미리보기 반영됨"
		)

		formula_error.modulate = Color(
			0.5,
			1.0,
			0.6
		)

	else:
		formula_error.text = (
			"오류: "
			+ editing_graph.get_formula_error()
		)

		formula_error.modulate = Color(
			1.0,
			0.4,
			0.4
		)


# ==========================================
# 확정
# ==========================================

func _on_save_pressed() -> void:
	if game_started or editing_graph == null:
		return
	if not _validate_and_preview_domain():
		return


	var restriction_error: String = current_stage.data.validate_formula(formula_input.text)
	if not restriction_error.is_empty():
		formula_valid = false
		save_button.disabled = true
		formula_error.text = "오류: " + restriction_error
		return

	var success: bool = (
		editing_graph.try_set_formula(
			formula_input.text
		)
	)


	if not success:
		formula_valid = false

		save_button.disabled = true

		formula_error.text = (
			"오류: "
			+ editing_graph.get_formula_error()
		)

		return


	if editing_source_graph != null:
		if not editing_source_graph.try_set_formula(editing_graph.formula):
			formula_error.text = "오류: " + editing_source_graph.get_formula_error()
			return
		if not editing_source_graph.set_domain(
			editing_graph.domain_enabled, editing_graph.domain_min, editing_graph.domain_max
		):
			domain_error.text = "x 범위를 저장할 수 없습니다."
			return
		editing_source_graph.confirm_graph()
		editing_source_graph.show()
		editing_graph.queue_free()
		editing_graph = editing_source_graph
	else:
		editing_graph.confirm_graph()


	if editing_is_new:
		graphs.append(
			editing_graph
		)
		selected_graph_index = graphs.size() - 1


	var saved_name: String = (
		editing_graph.graph_name
	)


	editing_graph = null
	editing_source_graph = null

	editing_is_new = false

	editor_panel.hide()
	bottom_panel.show()
	_set_help_mode(false)


	refresh_graph_metadata()

	refresh_graph_list()
	pass_warning_armed = true # Tutorial: a confirmed Graph that misses points shows the red line.


	status_label.text = (
		saved_name
		+ " 저장 완료"
	)
	get_node("/root/GameAudio").play_sound(&"ui")
	get_viewport().gui_release_focus() # Keys (P, H) work again after typing.


# ==========================================
# 취소
# ==========================================

func _on_cancel_pressed() -> void:
	if editor_panel.visible:
		get_node("/root/GameAudio").play_sound(&"ui_back")
	_set_help_mode(false)
	if editing_graph == null:
		editor_panel.hide()
		bottom_panel.show()
		get_viewport().gui_release_focus() # Keys (P, H) work again after typing.
		_update_selection_outline()
		_sync_formula_help()
		return


	if editing_is_new:
		editing_graph.queue_free()

	else:
		editing_source_graph.show()
		editing_graph.queue_free()


	editing_graph = null
	editing_source_graph = null

	editing_is_new = false

	editor_panel.hide()
	bottom_panel.show()


	refresh_graph_list()


# ==========================================
# 이름 / 색 재정렬
# ==========================================
	get_viewport().gui_release_focus() # Keys (P, H) work again after typing.

func refresh_graph_metadata() -> void:
	for i in range(graphs.size()):
		var graph: GraphPlatform = graphs[i]

		graph.set_identity(
			get_graph_name(i),
			get_graph_color(i)
		)


func get_graph_name(
	index: int
) -> String:

	var number: int = index + 1

	var letters: String = ""


	while number > 0:
		number -= 1

		var remainder: int = (
			number % 26
		)

		letters = (
			String.chr(
				65 + remainder
			)
			+ letters
		)

		number = int(
			number / 26
		)


	return GRAPH_PREFIX + letters


func get_graph_color(
	index: int
) -> Color:

	var color_index: int = (
		index
		% graph_colors.size()
	)

	return graph_colors[
		color_index
	]


# ==========================================
# 게임 시작
# ==========================================

func _on_start_pressed() -> void:
	if game_started or transition_pending or not _can_start_game():
		_update_context_panel()
		return
	_save_attempt_start_formulas()
	get_node("/root/GameAudio").play_sound(&"ui")
	reset_attempt_state()
	stage_cleared = false
	game_started = true
	_show_play_ui()
	_set_graph_collisions_enabled(true)
	_set_player_gameplay_enabled(true)
	current_stage.set_gameplay_enabled(true)
	_update_stage_hud()
	print("GAME START: ", current_stage.data.stage_title)


func _can_start_game() -> bool:
	if current_stage == null:
		return false
	if editor_panel.visible:
		status_label.text = (
			"현재 그래프 편집을 먼저 끝내세요."
		)
		return false

	if graphs.is_empty():
		status_label.text = (
			"그래프를 하나 이상 추가하세요."
		)
		return false

	if current_stage.data.is_tutorial():
		_update_pass_points()
		if _passed_count() < current_stage.data.pass_points.size():
			status_label.text = "" # The red line above 실행 says it (user request 2026-10-11).
			pass_warning_armed = true
			_update_pass_warning()
			return false

	return true


# ==========================================
# 플레이 상태 초기화 / 전환
# ==========================================
func _save_attempt_start_formulas() -> void:
	attempt_start_formulas.clear()

	for graph: GraphPlatform in graphs:
		attempt_start_formulas.append(graph.formula)


func _restore_attempt_start_formulas() -> void:
	if attempt_start_formulas.size() != graphs.size():
		return

	for index: int in range(graphs.size()):
		var graph: GraphPlatform = graphs[index]
		var saved_formula: String = attempt_start_formulas[index]

		if graph.formula == saved_formula:
			continue

		graph.try_set_formula(saved_formula)


func reset_attempt_state() -> void:
	attempt_serial += 1
	attempt_time = 0.0
	inventory.clear()
	inventory_order.clear()
	item_use_pending = false
	_clear_transform_preview()
	calculus_item = &""
	calculus_graph_index = -1
	item_panel.hide()
	if integration_panel != null:
		integration_panel.hide()
	if gravity_panel != null:
		gravity_panel.hide()
	if get_tree().paused:
		get_tree().paused = false
	pending_integration_graph_index = -1
	pending_integration_base = ""
	pending_integration_original = ""
	pending_integration_serial = -1
	item_message.text = ""
	last_score.clear()
	if current_stage != null and player.has_method("set_gravity_direction"):
		player.call("set_gravity_direction", current_stage.data.default_gravity_direction)
	_reset_player_attempt_state()
	_reset_attempt_objects()
	_refresh_inventory()
	_update_stage_hud()


func return_to_edit_mode() -> void:
	if not game_started or transition_pending:
		return
	get_node("/root/GameAudio").stop_world_sounds()
	transition_pending = true
	_set_player_gameplay_enabled(false)
	current_stage.set_gameplay_enabled(false)
	_finish_return_to_edit.call_deferred()


func _finish_return_to_edit() -> void:
	var from_clear: bool = clear_overlay.visible
	_restore_attempt_start_formulas()
	reset_attempt_state()
	_set_graph_collisions_enabled(false)
	game_started = false
	stage_cleared = false
	transition_pending = false
	clear_overlay.hide()
	_show_edit_ui()
	refresh_graph_list()
	status_label.text = "그래프를 수정한 뒤 다시 게임을 시작하세요."
	if from_clear:
		get_viewport().gui_release_focus() # Keys (P, H) work again after typing.
	print("RETURN TO EDIT MODE")


func respawn_player() -> void:
	if not is_play_active():
		return
	get_node("/root/GameAudio").play_sound(&"death")
	# R4-12D: the cube breaks on spikes where it died (32 px body = 2x art).
	if player is Node2D:
		ART.death_burst(player.get_parent(), (player as Node2D).position, "spike", 1, 2.0)
	# Block all remaining contacts in this physics frame before deferring mutation.
	transition_pending = true
	_set_player_gameplay_enabled(false)
	current_stage.set_gameplay_enabled(false)
	_finish_respawn.call_deferred()


func _finish_respawn() -> void:
	_restore_attempt_start_formulas()
	reset_attempt_state()
	_show_play_ui()
	_set_graph_collisions_enabled(true)
	# Let Area2D overlap caches flush at the old position before re-enabling pickups.
	await get_tree().physics_frame
	await get_tree().physics_frame
	transition_pending = false
	_set_player_gameplay_enabled(true)
	current_stage.set_gameplay_enabled(true)
	print("PLAYER RESPAWN")
	get_node("/root/GameAudio").play_sound(&"respawn")


func _reset_player_attempt_state() -> void:
	if player.has_method("reset_to_start_position"):
		player.call("reset_to_start_position")

	if player.has_method("reset_coin_count"):
		player.call("reset_coin_count")


func _reset_attempt_objects() -> void:
	var reset_nodes: Array[Node] = (
		get_tree().get_nodes_in_group(
			ATTEMPT_RESET_GROUP
		)
	)

	for node: Node in reset_nodes:
		if current_stage != null and current_stage.is_ancestor_of(node) and node.has_method("reset_for_attempt"):
			node.call("reset_for_attempt")


func _set_graph_collisions_enabled(enabled: bool) -> void:
	for graph: GraphPlatform in graphs:
		if enabled:
			graph.activate_collision()
		else:
			graph.deactivate_collision()


func _set_player_gameplay_enabled(enabled: bool) -> void:
	if player.has_method("set_gameplay_enabled"):
		player.call(
			"set_gameplay_enabled",
			enabled
		)


func _show_edit_ui() -> void:
	item_panel.hide()
	_set_help_mode(false)
	editor_panel.hide()
	mini_hud.show()
	bottom_panel.show()
	_set_map_layout(false)
	_update_context_panel()


func _show_play_ui() -> void:
	_set_help_mode(false)
	bottom_panel.hide()
	mini_hud.show()
	_set_map_layout(true)
	_update_context_panel()

	var focus_owner: Control = get_viewport().gui_get_focus_owner()

	if focus_owner != null:
		focus_owner.release_focus()


func _set_map_layout(play_layout: bool) -> void:
	var map_bottom: float = PLAY_MAP_BOTTOM if play_layout else EDIT_MAP_BOTTOM
	map_host.position = Vector2(MAP_HOST_LEFT, MAP_HOST_TOP)
	map_host.size = Vector2(MAP_HOST_RIGHT - MAP_HOST_LEFT, map_bottom - MAP_HOST_TOP)
	mini_hud.offset_bottom = map_bottom


# ==========================================
# 도움말 ON/OFF
# ==========================================

## H opens / closes the key guide on the map's top-left (user decision
## 2026-10-10). The choice stays for the session; formula help has its own box.
func toggle_help() -> void:
	if get_tree().paused:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	key_guide_open = not key_guide_open
	_update_key_guide()


func _set_help_mode(enabled: bool) -> void:
	help_mode = enabled
	if help_panel == null or context_normal_box == null:
		return
	help_panel.visible = enabled
	context_normal_box.visible = not enabled


# ==========================================
# 반투명 UI 스타일
# ==========================================

func make_panel_style(
	alpha: float
) -> StyleBoxFlat:

	var style: StyleBoxFlat = (
		StyleBoxFlat.new()
	)


	style.bg_color = Color(
		0.025,
		0.059,
		0.082,
		alpha
	)

	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.18, 0.55, 0.59, minf(alpha, 0.62))
	style.content_margin_left = 12.0
	style.content_margin_top = 9.0
	style.content_margin_right = 12.0
	style.content_margin_bottom = 9.0
	style.corner_radius_top_left = 10
	style.corner_radius_top_right = 10
	style.corner_radius_bottom_left = 10
	style.corner_radius_bottom_right = 10


	return style


func make_action_style(
	background: Color,
	border: Color,
	pressed: bool = false
) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = background
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = border
	style.corner_radius_top_left = 9
	style.corner_radius_top_right = 9
	style.corner_radius_bottom_left = 9
	style.corner_radius_bottom_right = 9
	style.content_margin_left = 20.0
	style.content_margin_right = 20.0
	style.content_margin_top = 11.0 if pressed else 10.0
	style.content_margin_bottom = 9.0 if pressed else 10.0
	return style


func style_primary_button(button: Button) -> void:
	button.add_theme_color_override("font_color", Color(0.025, 0.106, 0.122))
	button.add_theme_color_override("font_hover_color", Color(0.018, 0.09, 0.106))
	button.add_theme_color_override("font_pressed_color", Color(0.93, 1.0, 1.0))
	button.add_theme_color_override("font_disabled_color", Color(0.28, 0.39, 0.41))
	button.add_theme_stylebox_override(
		"normal",
		make_action_style(Color(0.18, 0.85, 0.83), Color(0.43, 1.0, 0.97, 0.85))
	)
	button.add_theme_stylebox_override(
		"hover",
		make_action_style(Color(0.27, 0.94, 0.91), Color(0.68, 1.0, 0.98))
	)
	button.add_theme_stylebox_override(
		"pressed",
		make_action_style(Color(0.11, 0.65, 0.65), Color(0.18, 0.85, 0.83), true)
	)


## Window frame (UI redesign 2026-10-17): surface panel, navy edge with the
## thick bottom; thin `width` 1 frames stay flat (inner boxes).
func make_window_style(_border: Color, width: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = UI.flat(UI.SURFACE if width > 1 else UI.SURFACE_2, UI.NAVY, 3 if width > 1 else 0, 8 if width > 1 else 0, 13 if width > 1 else 8)
	style.content_margin_left = 32.0
	style.content_margin_right = 32.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 26.0
	return style


static var _window_theme_cache: Theme


## Prototype variations (StageTile etc.) with the redesign buttons on top.
func window_theme() -> Theme:
	if _window_theme_cache == null:
		_window_theme_cache = PROTOTYPE_UI_THEME.duplicate(true) as Theme
		_window_theme_cache.merge_with(UI.theme())
	return _window_theme_cache


## Breaks each line at spaces so it fits `width` (a single over-long word stays whole).
func _wrap_at_spaces(text: String, font: Font, font_size: int, width: float) -> String:
	var out: PackedStringArray = PackedStringArray()
	for paragraph: String in text.split("\n"):
		var line: String = ""
		for word: String in paragraph.split(" "):
			var candidate: String = word if line.is_empty() else line + " " + word
			if not line.is_empty() and font.get_string_size(candidate, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > width:
				out.append(line)
				line = word
			else:
				line = candidate
		out.append(line)
	return "\n".join(out)


## Mouse-only window button; the main action is the Coral primary (Adventure style, B9c).
func _window_button(parent: Node, text: String, action: Callable, primary: bool = false) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150.0, 58.0)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	if primary:
		button.theme_type_variation = &"CoralButton"
	button.pressed.connect(action)
	parent.add_child(button)
	return button


# ==========================================
# Stage lifecycle (no Autoload / extra Manager)
# ==========================================

func load_stage(index: int) -> void:
	if game_started or transition_pending or index < 0 or index >= stage_scenes.size():
		return
	get_node("/root/GameAudio").stop_world_sounds()
	if editing_graph != null:
		_on_cancel_pressed()
	_set_player_gameplay_enabled(false)
	for graph: GraphPlatform in graphs:
		graphs_root.remove_child(graph)
		graph.queue_free()
	graphs.clear()
	selected_graph_index = -1
	attempt_start_formulas.clear()
	if current_stage != null:
		stage_container.remove_child(current_stage)
		current_stage.queue_free()
	current_stage = stage_scenes[index].instantiate() as EscapeStage
	if current_stage == null or current_stage.data == null:
		push_error("Stage scene requires stage.gd and StageData.")
		return
	current_stage_index = index
	get_node("/root/GameAudio").request_music(&"tutorial" if current_stage.data.is_tutorial() else &"gameplay")
	if current_stage.data.is_tutorial():
		TUTORIAL_PROGRESS.remember_step(index + 1) # Card 0 is the free graph.
	else:
		STAGE_PROGRESS.remember_played_stage(index) # Stage select opens on it.
	if index != hint_stage_index: # Opened hints stay for this Stage (retry / restart).
		hint_level = 0
		hint_stage_index = index
	hint_window.hide()
	if gravity_map_overlay != null: gravity_map_overlay.hide()
	stage_container.add_child(current_stage)
	_build_tutorial_overlays()
	_refresh_hint_path() # Opened hint 3 stays for this Stage (retry / restart).
	if pause_select_button != null: # Tutorial practice returns to its own cards (2026-10-11).
		pause_select_button.text = "튜토리얼 선택" if current_stage.data.is_tutorial() else "스테이지 선택"
	graph_origin = current_stage.data.graph_origin
	player.set("start_global_position", current_stage.to_global(current_stage.data.get_spawn_position()))
	player.set("fall_death_y", current_stage.data.fall_death_y)
	player.set("play_bounds", current_stage.data.get_play_bounds())
	player.set("death_margin_pixels", maxf(0.0, current_stage.data.death_margin_units) * current_stage.data.pixels_per_unit)
	if player.has_method("set_gravity_direction"):
		player.call("set_gravity_direction", current_stage.data.default_gravity_direction)
	total_coins = current_stage.get_coin_total()
	stage_cleared = false
	clear_overlay.hide()
	current_stage.set_gameplay_enabled(false)
	reset_attempt_state()
	_show_edit_ui()
	refresh_graph_list()
	status_label.text = "그래프를 만들고 [실행]을 누르세요."
	stage_13_ui.call("configure", self, true)
	_update_stage_hud()


func is_play_active() -> bool:
	return game_started and not stage_cleared and not transition_pending


func _process(delta: float) -> void:
	if not get_tree().paused and is_play_active():
		attempt_time += delta
	if current_stage != null and current_stage.data.is_tutorial() and not game_started:
		_update_pass_points()
	if hint_path_markers != null and is_instance_valid(hint_path_markers):
		hint_path_markers.visible = not game_started # Puzzle: EDIT only (user request 2026-10-11).
		if not game_started:
			hint_path_markers.call("set_states", _points_passed(hint_path_math))


## Tutorial practice step (T2): pass point rings and the concept text, both on
## the Stage so they stay in place in EDIT and PLAY. Nothing for puzzle Stages.
func _build_tutorial_overlays() -> void:
	pass_markers = null
	pass_states.clear()
	pass_warning_armed = false
	pass_warning_label.hide()
	var data: StageData = current_stage.data
	if not data.is_tutorial():
		return
	pass_markers = PASS_MARKERS.new() as Node2D
	pass_markers.name = "PassPoints"
	pass_markers.z_index = 5
	var marker_points: PackedVector2Array = PackedVector2Array() # Packed arrays are copies: set once.
	for point: Vector2 in data.pass_points:
		marker_points.append(data.math_to_stage_position(point))
	pass_markers.set("points", marker_points)
	current_stage.add_child(pass_markers)
	if not data.lesson.is_empty():
		var lesson: Label = Label.new()
		lesson.name = "Lesson"
		lesson.position = data.math_to_stage_position(data.lesson_position)
		lesson.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lesson.add_theme_font_size_override("font_size", 22)
		# One line runs wide across the grid; a too-long line breaks only at
		# spaces (user request 2026-10-11: Korean must not split mid-word).
		var width: float = maxf(400.0, data.get_grid_bounds().end.x - lesson.position.x - 10.0)
		var text: String = (data.lesson_title + "\n" if not data.lesson_title.is_empty() else "") + data.lesson
		lesson.add_theme_color_override("font_color", Color(0.13, 0.22, 0.31, 0.55))
		lesson.z_index = -1 # Behind the World, like a chalkboard note.
		current_stage.add_child(lesson) # In the tree first, so the measured font is the shown one.
		lesson.text = _wrap_at_spaces(text, lesson.get_theme_font("font"), 22, width)
	_update_pass_points()


## A point is passed when any shown Graph (or the one being typed) goes within
## ±PASS_TOLERANCE of it at that x (user decision 2026-10-11: ±0.25 units).
func _update_pass_points() -> void:
	if pass_markers == null:
		return
	pass_states = _points_passed(current_stage.data.pass_points)
	pass_markers.call("set_states", pass_states)
	_update_pass_warning()


## For each math point: does a shown Graph (or the one being typed) pass it?
func _points_passed(points: PackedVector2Array) -> Array[bool]:
	var candidates: Array[GraphPlatform] = []
	for graph: GraphPlatform in graphs:
		if graph.visible:
			candidates.append(graph)
	if editing_graph != null and is_instance_valid(editing_graph) and formula_valid:
		candidates.append(editing_graph)
	var states: Array[bool] = []
	for point: Vector2 in points:
		var hit: bool = false
		for graph: GraphPlatform in candidates:
			if point.x < graph.get_effective_x_min() - 0.001 or point.x > graph.get_effective_x_max() + 0.001:
				continue
			var y: float = graph.calculate_y(point.x)
			if is_finite(y) and absf(y - point.y) <= StageData.PASS_TOLERANCE + 0.0001:
				hit = true
				break
		states.append(hit)
	return states


func _passed_count() -> int:
	return pass_states.count(true)


## Red line above 실행 P (user request 2026-10-11): after a confirm or a blocked
## P, while some pass point is still missed in EDIT. Hidden once all are passed.
func _update_pass_warning() -> void:
	var total: int = current_stage.data.pass_points.size() if current_stage != null else 0
	var show: bool = pass_warning_armed and total > 0 and not game_started and _passed_count() < total
	pass_warning_label.visible = show
	if show:
		pass_warning_label.add_theme_color_override("font_color", Color("d23c3c")) # The skin pass greys every Label.
		pass_warning_label.text ="통과 점을 모두 지나야 실행할 수 있어요  (%d / %d)" % [_passed_count(), total]


func clear_stage() -> void:
	if not is_play_active():
		return
	var collected_coins: int = int(player.get("coin_count"))
	last_score = current_stage.data.calculate_score(collected_coins, total_coins, graphs.size())
	if current_stage.data.is_tutorial(): # Own record; puzzle progress untouched.
		TUTORIAL_PROGRESS.mark_cleared(current_stage.data.tutorial_id)
	var progress_save_error: Error = OK if current_stage.data.is_tutorial() else STAGE_PROGRESS.record_clear(
		current_stage_index,
		collected_coins,
		total_coins,
		int(last_score.get("total", 0)),
		_clear_stars()
	)
	if progress_save_error != OK:
		push_warning("Stage progress could not be saved: %s" % error_string(progress_save_error))
	stage_cleared = true
	get_node("/root/GameAudio").play_sound(&"clear")
	_set_player_gameplay_enabled(false)
	current_stage.set_gameplay_enabled(false)
	item_panel.hide()
	_set_help_mode(false)
	_finish_clear.call_deferred()


func _finish_clear() -> void:
	if not stage_cleared or transition_pending:
		return
	clear_title.text = "스테이지 %d 클리어" % (current_stage_index + 1)
	clear_stars.text = STAGE_PROGRESS.star_text(_clear_stars())
	_show_clear_star_icons(_clear_stars())
	clear_goal.text = _star_goal_text()
	if _hint_star_cap() < 3:
		clear_goal.text += "\n힌트 %d(%s)을 열어 이번 스테이지는 최대 %s" % [
			_hint_steps().size() - (0 if _answer_hint_open() else 1),
			"예시 답" if _answer_hint_open() else "경로", "★".repeat(_hint_star_cap())]
	clear_details.text = (
		"코인  %d / %d\n사용한 그래프  %d\n점수  %d"
		% [
			int(player.get("coin_count")),
			total_coins,
			graphs.size(),
			int(last_score.get("total", 0)),
		]
	)
	var tutorial: bool = current_stage.data.is_tutorial()
	next_button.text = "다음 연습" if tutorial else "다음 스테이지"
	clear_stage_select_button.text = "튜토리얼 선택" if tutorial else "스테이지 선택"
	if tutorial: # No coins, score or stars in practice.
		clear_title.text = "%s 클리어" % current_stage.data.lesson_title
		clear_stars.text = ""
		_show_clear_star_icons(-1)
		clear_goal.text = "통과 점 %d개를 모두 지나 탈출구에 도착했습니다." % current_stage.data.pass_points.size()
		clear_details.text = "사용한 그래프  %d" % graphs.size()
	next_button.disabled = current_stage_index + 1 >= stage_scenes.size()
	next_button.visible = not next_button.disabled
	# After the last Stage, retry is the main action (Enter).
	clear_retry_button.theme_type_variation = &"" if next_button.visible else &"CoralButton"
	clear_overlay.show()
	_keyboard_menu([clear_retry_button, next_button, clear_stage_select_button], true)
	(next_button if next_button.visible else clear_retry_button).grab_focus() # ← → Enter (2026-10-18).
	_update_stage_hud()


func _on_retry_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	# Retrying returns to EDIT with the current graphs, just like R.
	return_to_edit_mode()


func _on_stage_select_pressed() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	get_node("/root/GameAudio").stop_world_sounds()
	get_tree().paused = false
	get_tree().change_scene_to_file(stage_select_scene_path)


func _on_next_pressed() -> void:
	if not stage_cleared or transition_pending:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	get_node("/root/GameAudio").stop_world_sounds()

	var next_stage_index: int = current_stage_index + 1

	if next_stage_index >= stage_scenes.size():
		return

	transition_pending = true
	next_button.disabled = true

	_set_player_gameplay_enabled(false)
	current_stage.set_gameplay_enabled(false)

	clear_overlay.hide()

	_finish_next_stage.bind(
		next_stage_index
	).call_deferred()


func _finish_next_stage(
	next_stage_index: int
) -> void:
	game_started = false
	stage_cleared = false
	transition_pending = false

	load_stage(next_stage_index)
	get_viewport().gui_release_focus() # Keys (P, H) work again after typing.

	print(
		"STAGE CHANGE: Stage %d"
		% (next_stage_index + 1)
	)


func _on_stage_selected(index: int) -> void:
	load_stage(index)


# ==========================================
# Stage / Coin HUD
# ==========================================

func create_stage_hud() -> void:
	var hud: PanelContainer = PanelContainer.new()
	hud.name = "TopInventoryBar"
	hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud.offset_left = 16.0
	hud.offset_right = -16.0
	hud.offset_top = 14.0
	hud.offset_bottom = 104.0
	hud.theme = UI_THEME
	hud.add_theme_stylebox_override("panel", make_panel_style(0.94))
	add_child(hud)
	var margin: MarginContainer = MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 16)
	margin.add_theme_constant_override("margin_right", 16)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	hud.add_child(margin)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	margin.add_child(row)
	top_stage_label = Label.new()
	top_stage_label.text = "스테이지"
	top_stage_label.custom_minimum_size.x = 150.0
	top_stage_label.add_theme_font_size_override("font_size", 17)
	top_stage_label.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))
	row.add_child(top_stage_label)
	inventory_box = HBoxContainer.new()
	inventory_box.custom_minimum_size.x = 1080.0
	inventory_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inventory_box.add_theme_constant_override("separation", 8)
	row.add_child(inventory_box)
	item_message = Label.new()
	item_message.custom_minimum_size.x = 260.0
	item_message.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	item_message.add_theme_font_size_override("font_size", 13)
	item_message.add_theme_color_override("font_color", Color(0.56, 0.68, 0.73))
	row.add_child(item_message)
	stage_selector = OptionButton.new()
	for index: int in range(stage_scenes.size()):
		stage_selector.add_item("Stage %d" % (index + 1))
	stage_selector.item_selected.connect(_on_stage_selected)
	stage_selector.hide()
	row.add_child(stage_selector)
	coin_hud_label = Label.new()
	coin_hud_label.custom_minimum_size.x = 230.0
	coin_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	coin_hud_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	coin_hud_label.add_theme_font_size_override("font_size", 18)
	coin_hud_label.add_theme_color_override("font_color", Color(1.0, 0.79, 0.25))
	row.add_child(coin_hud_label)


func _update_stage_hud() -> void:
	if current_stage == null or stage_title_label == null:
		return
	var data: StageData = current_stage.data
	var current_coins: int = int(player.get("coin_count"))
	var current_score: Dictionary = data.calculate_score(current_coins, total_coins, graphs.size())
	top_stage_label.text = ("연습 %d" if data.is_tutorial() else "스테이지 %d") % (current_stage_index + 1)
	coin_hud_label.text = "코인  %d / %d    점수  %d" % [
		current_coins, total_coins, int(current_score.get("total", 0)),
	]
	stage_selector.disabled = game_started or transition_pending
	stage_selector.select(current_stage_index)
	add_button.disabled = game_started or graphs.size() >= data.max_graph_count
	start_button.disabled = game_started
	_update_context_panel()


func _on_coin_count_changed(current: int) -> void:
	if coin_hud_label != null:
		var current_score: Dictionary = current_stage.data.calculate_score(current, total_coins, graphs.size()) if current_stage != null else {}
		coin_hud_label.text = "코인  %d / %d    점수  %d" % [
			current, total_coins, int(current_score.get("total", 0)),
		]
	_update_context_panel()


# ==========================================
# Math item inventory / graph selection
# ==========================================

func collect_math_item(item_id: StringName) -> bool:
	if not is_play_active() or not ITEM_NAMES.has(item_id):
		return false
	if not current_stage.data.allowed_items.has(String(item_id)):
		return false
	_register_inventory_item(item_id)
	_refresh_inventory()
	item_message.text = kb.fmt("%s 획득 · {item1} {item2} {item3} {item4} 또는 클릭으로 사용") % String(ITEM_NAMES[item_id])
	return true


func _register_inventory_item(item_id: StringName) -> void:
	if int(inventory.get(item_id, 0)) <= 0:
		inventory_order.append(item_id)
	inventory[item_id] = int(inventory.get(item_id, 0)) + 1


func _consume_inventory_item(item_id: StringName) -> bool:
	var count: int = int(inventory.get(item_id, 0))
	if count <= 0:
		return false
	count -= 1
	inventory[item_id] = count
	if count == 0:
		inventory_order.erase(item_id)
	_refresh_inventory()
	return true


func _inventory_slot_for_key(event: InputEventKey) -> int:
	return kb.group_index(event, "item", SLOT_KEYS.size())


func _use_inventory_slot(slot_index: int) -> void:
	if get_tree().paused:
		return
	if slot_index < 0 or slot_index >= inventory_order.size():
		return
	var item_id: StringName = inventory_order[slot_index]
	if item_id == &"gravity":
		_open_gravity_selector()
	else:
		_open_item_targets(item_id)


func _refresh_inventory() -> void:
	for child: Node in inventory_box.get_children():
		inventory_box.remove_child(child)
		child.queue_free()
	if inventory_order.is_empty():
		_update_context_panel()
		return
	for slot_index: int in range(inventory_order.size()):
		var item_id: StringName = inventory_order[slot_index]
		var count: int = int(inventory[item_id])
		if count <= 0:
			continue
		var button: Button = Button.new()
		button.text = "%s · %s" % [kb.name_of("item%d" % (slot_index + 1)) if slot_index < SLOT_KEYS.size() else str(slot_index + 1), String(ITEM_SHORT_NAMES[item_id])]
		button.set_meta("item_id", item_id)
		if count > 1:
			button.text += " ×%d" % count
		button.custom_minimum_size = Vector2(112.0, 48.0)
		button.tooltip_text = "%s · %s" % [String(ITEM_NAMES[item_id]), String(ITEM_EFFECTS[item_id])]
		button.focus_mode = Control.FOCUS_NONE # Mouse only (puzzle mode).
		button.pressed.connect(_use_inventory_slot.bind(slot_index))
		inventory_box.add_child(button)
	_update_context_panel()


func create_item_ui() -> void:
	item_panel = PanelContainer.new()
	item_panel.name = "ItemTargets"
	item_panel.set_anchors_preset(Control.PRESET_CENTER)
	item_panel.offset_left = -270.0
	item_panel.offset_right = 270.0
	item_panel.offset_top = -210.0
	item_panel.offset_bottom = 210.0
	item_panel.theme = UI_THEME
	item_panel.add_theme_stylebox_override("panel", make_panel_style(0.97))
	add_child(item_panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	item_panel.add_child(box)
	var title: Label = Label.new()
	title.text = "아이템을 적용할 그래프 선택"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))
	box.add_child(title)
	var note: Label = Label.new()
	note.text = "선택 중에도 플레이는 계속됩니다. 실패 시 아이템이 유지됩니다."
	note.add_theme_font_size_override("font_size", 14)
	note.add_theme_color_override("font_color", Color(0.48, 0.61, 0.67))
	box.add_child(note)
	item_targets = VBoxContainer.new()
	item_targets.add_theme_constant_override("separation", 8)
	box.add_child(item_targets)
	var cancel: Button = Button.new()
	cancel.text = "취소"
	cancel.custom_minimum_size.y = 42.0
	cancel.pressed.connect(_cancel_calculus_workspace)
	box.add_child(cancel)
	item_panel.hide()


func create_integration_ui() -> void:
	integration_panel = PanelContainer.new()
	integration_panel.name = "IntegrationConstant"
	integration_panel.set_anchors_preset(Control.PRESET_CENTER)
	integration_panel.offset_left = -300.0
	integration_panel.offset_right = 300.0
	integration_panel.offset_top = -180.0
	integration_panel.offset_bottom = 180.0
	integration_panel.theme = UI_THEME
	integration_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	integration_panel.add_theme_stylebox_override("panel", make_panel_style(0.98))
	add_child(integration_panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	integration_panel.add_child(box)

	var title: Label = Label.new()
	title.text = "적분 상수"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))
	box.add_child(title)

	var note: Label = Label.new()
	note.text = "C에 숫자 상수를 입력하세요. 예: -3, 0, 2, 4.5"
	note.add_theme_color_override("font_color", Color(0.56, 0.68, 0.73))
	box.add_child(note)

	var input_row: HBoxContainer = HBoxContainer.new()
	box.add_child(input_row)
	var c_label: Label = Label.new()
	c_label.text = "C ="
	c_label.add_theme_font_size_override("font_size", 20)
	input_row.add_child(c_label)
	integration_constant_input = LineEdit.new()
	integration_constant_input.placeholder_text = "0"
	integration_constant_input.custom_minimum_size = Vector2(180.0, 44.0)
	integration_constant_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	integration_constant_input.text_changed.connect(_update_integration_preview)
	input_row.add_child(integration_constant_input)

	integration_preview_label = Label.new()
	integration_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	integration_preview_label.custom_minimum_size.y = 76.0
	box.add_child(integration_preview_label)

	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(buttons)
	var cancel_button: Button = Button.new()
	cancel_button.text = "취소"
	cancel_button.custom_minimum_size = Vector2(120.0, 44.0)
	cancel_button.pressed.connect(_cancel_integration_preview)
	buttons.add_child(cancel_button)
	integration_apply_button = Button.new()
	integration_apply_button.text = "적용"
	integration_apply_button.custom_minimum_size = Vector2(140.0, 44.0)
	style_primary_button(integration_apply_button)
	integration_apply_button.pressed.connect(_apply_integration_preview)
	buttons.add_child(integration_apply_button)
	integration_panel.hide()


func _open_integration_constant(graph_index: int, base_formula: String) -> void:
	if graph_index < 0 or graph_index >= graphs.size():
		return
	item_use_pending = true
	pending_integration_graph_index = graph_index
	pending_integration_base = base_formula
	pending_integration_original = graphs[graph_index].formula
	pending_integration_serial = attempt_serial
	item_panel.hide()
	integration_panel.show()
	var title: Label = integration_panel.get_child(0).get_child(0) as Label
	title.text = "        적분 상수"
	_set_item_title_icon(title, &"integrate")
	_place_item_workspace(integration_panel)
	integration_panel.offset_top = -224.0
	(integration_panel.get_child(0).get_child(1) as Control).hide()
	integration_preview_label.custom_minimum_size.y = 44.0
	stage_13_ui.call("style_item_workspace", self)
	integration_constant_input.text = "0"
	_update_integration_preview(integration_constant_input.text)
	integration_constant_input.grab_focus()
	integration_constant_input.select_all()
	get_node("/root/GameAudio").stop_world_sounds()
	get_tree().paused = true


func _update_integration_preview(value_text: String) -> void:
	if pending_integration_graph_index < 0 or pending_integration_graph_index >= graphs.size():
		return
	var constant_text: String = value_text.strip_edges()
	if constant_text.is_empty() or not constant_text.is_valid_float():
		_clear_transform_preview()
		integration_preview_label.text = "C는 숫자 상수만 사용할 수 있습니다."
		integration_preview_label.add_theme_color_override("font_color", Color("#b8433a"))
		integration_apply_button.disabled = true
		return
	var constant_value: float = constant_text.to_float()
	if not is_finite(constant_value):
		_clear_transform_preview()
		integration_preview_label.text = "C는 유한한 숫자여야 합니다."
		integration_preview_label.add_theme_color_override("font_color", Color("#b8433a"))
		integration_apply_button.disabled = true
		return
	var formula: String = _compose_integration_formula(pending_integration_base, constant_value)
	var restriction_error: String = current_stage.data.validate_transformed_formula(formula)
	if not restriction_error.is_empty():
		integration_preview_label.text = "사용 불가: " + restriction_error
		integration_preview_label.add_theme_color_override("font_color", Color("#b8433a"))
		integration_apply_button.disabled = true
		return
	_show_transform_preview(pending_integration_graph_index, formula)
	integration_preview_label.text = "%s\n→ %s" % [pending_integration_original, formula]
	integration_preview_label.add_theme_color_override("font_color", Color("#247b72"))
	integration_apply_button.disabled = false


func _compose_integration_formula(base_formula: String, constant_value: float) -> String:
	if is_zero_approx(constant_value):
		return base_formula
	return "(%s)+(%s)" % [base_formula, _format_numeric_constant(constant_value)]


func _format_numeric_constant(value: float) -> String:
	var text: String = "%.12f" % value
	while text.ends_with("0"):
		text = text.left(-1)
	text = text.trim_suffix(".")
	return "0" if text == "-0" else text


func _apply_integration_preview() -> void:
	if integration_apply_button.disabled:
		return
	if pending_integration_serial != attempt_serial:
		_cancel_integration_preview()
		return
	var graph_index: int = pending_integration_graph_index
	if graph_index < 0 or graph_index >= graphs.size():
		_cancel_integration_preview()
		return
	var graph: GraphPlatform = graphs[graph_index]
	var formula: String = _compose_integration_formula(pending_integration_base, integration_constant_input.text.to_float())
	if not graph.try_set_formula(formula):
		return
	graph.confirm_graph()
	graph.activate_collision()
	_consume_inventory_item(&"integrate")
	get_node("/root/GameAudio").play_sound(&"integral")
	_clear_integration_pending()
	get_tree().paused = false
	refresh_graph_list()
	item_message.text = "%s 적분 적용 완료: y = %s" % [graph.graph_name, graph.formula]


func _cancel_integration_preview() -> void:
	get_node("/root/GameAudio").play_sound(&"ui_back")
	_clear_integration_pending()
	get_tree().paused = false


func _clear_integration_pending() -> void:
	_clear_transform_preview()
	calculus_item = &""
	integration_panel.hide()
	item_use_pending = false
	pending_integration_graph_index = -1
	pending_integration_base = ""
	pending_integration_original = ""
	pending_integration_serial = -1


func create_gravity_ui() -> void:
	gravity_panel = PanelContainer.new()
	gravity_panel.name = "GravityDirectionSelector"
	gravity_panel.set_anchors_preset(Control.PRESET_CENTER)
	gravity_panel.offset_left = -260.0
	gravity_panel.offset_right = 260.0
	gravity_panel.offset_top = -220.0
	gravity_panel.offset_bottom = 220.0
	gravity_panel.theme = UI_THEME
	gravity_panel.process_mode = Node.PROCESS_MODE_ALWAYS
	gravity_panel.add_theme_stylebox_override("panel", make_panel_style(0.98))
	add_child(gravity_panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	gravity_panel.add_child(box)
	var title: Label = Label.new()
	title.text = "중력 방향"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", Color(0.18, 0.85, 0.83))
	box.add_child(title)
	gravity_current_label = Label.new()
	gravity_current_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gravity_current_label.add_theme_font_size_override("font_size", 16)
	box.add_child(gravity_current_label)

	var grid_center: CenterContainer = CenterContainer.new()
	grid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(grid_center)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 12)
	grid_center.add_child(grid)
	var directions: Array[Dictionary] = [
		{"text": "", "direction": Vector2.ZERO},
		{"text": "↑", "direction": Vector2.UP},
		{"text": "", "direction": Vector2.ZERO},
		{"text": "←", "direction": Vector2.LEFT},
		{"text": "●", "direction": Vector2.ZERO},
		{"text": "→", "direction": Vector2.RIGHT},
		{"text": "", "direction": Vector2.ZERO},
		{"text": "↓", "direction": Vector2.DOWN},
		{"text": "", "direction": Vector2.ZERO},
	]
	for entry: Dictionary in directions:
		var direction: Vector2 = entry["direction"] as Vector2
		if direction.is_zero_approx():
			var spacer: Label = Label.new()
			spacer.text = String(entry["text"])
			spacer.custom_minimum_size = Vector2(120.0, 58.0)
			spacer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			spacer.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			grid.add_child(spacer)
			continue
		var direction_button: Button = Button.new()
		direction_button.text = String(entry["text"])
		direction_button.custom_minimum_size = Vector2(120.0, 58.0)
		direction_button.pressed.connect(_apply_gravity_selection.bind(direction))
		grid.add_child(direction_button)

	var note: Label = Label.new()
	note.text = "방향키로 고르면 아이템 1개를 소비합니다 · 취소 ESC"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_color_override("font_color", Color(0.56, 0.68, 0.73))
	box.add_child(note)
	var cancel_button: Button = Button.new()
	cancel_button.text = "취소"
	cancel_button.custom_minimum_size = Vector2(180.0, 44.0)
	cancel_button.pressed.connect(_cancel_gravity_selection)
	box.add_child(cancel_button)
	gravity_panel.hide()


func _open_gravity_selector() -> void:
	if not is_play_active() or int(inventory.get(&"gravity", 0)) <= 0:
		return
	item_panel.hide()
	_clear_transform_preview()
	_set_help_mode(false)
	gravity_current_label.text = "현재: " + _gravity_direction_symbol(player.call("get_gravity_direction") as Vector2)
	gravity_panel.show()
	if current_stage_index >= 12:
		_show_gravity_map_overlay()
	get_node("/root/GameAudio").stop_world_sounds()
	get_tree().paused = true


func _show_gravity_map_overlay() -> void:
	var original_box: Control = gravity_panel.get_child(0) as Control
	original_box.hide()
	if gravity_map_overlay == null:
		gravity_map_overlay = Control.new()
		gravity_map_overlay.name = "MapDirectionOverlay"
		gravity_map_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
		gravity_panel.add_child(gravity_map_overlay)
		var directions: Array[Dictionary] = [
			{"text": "↑", "at": Vector2(0.5, 0.15)},
			{"text": "←", "at": Vector2(0.15, 0.5)},
			{"text": "방향키로 중력 선택\n취소  ESC", "at": Vector2(0.5, 0.5)},
			{"text": "→", "at": Vector2(0.85, 0.5)},
			{"text": "↓", "at": Vector2(0.5, 0.85)},
		]
		for direction: Dictionary in directions:
			var label: Label = Label.new()
			label.text = String(direction["text"])
			var at: Vector2 = direction["at"] as Vector2
			label.anchor_left = at.x
			label.anchor_right = at.x
			label.anchor_top = at.y
			label.anchor_bottom = at.y
			var wide: bool = label.text.length() > 1
			label.offset_left = -110 if wide else -36
			label.offset_right = 110 if wide else 36
			label.offset_top = -40 if wide else -36
			label.offset_bottom = 40 if wide else 36
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size", 18 if wide else 40)
			label.add_theme_color_override("font_color", WINDOW_TEXT)
			var chip: StyleBoxFlat = make_window_style(WINDOW_TEXT, 2)
			chip.set_content_margin_all(4.0)
			label.add_theme_stylebox_override("normal", chip)
			gravity_map_overlay.add_child(label)
	gravity_map_overlay.show()
	gravity_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	# Screen position of the map, including the PLAY display offset of the World canvas.
	gravity_panel.position = map_host.get_global_transform_with_canvas().origin
	gravity_panel.size = map_host.size
	var dim: StyleBoxFlat = StyleBoxFlat.new()
	dim.bg_color = Color(0.043, 0.078, 0.125, 0.58)
	gravity_panel.add_theme_stylebox_override("panel", dim)


func _gravity_direction_for_key(event: InputEventKey) -> Vector2:
	var keys: PackedInt32Array = PackedInt32Array([event.keycode, event.physical_keycode])
	if keys.has(KEY_UP): return Vector2.UP
	if keys.has(KEY_DOWN): return Vector2.DOWN
	if keys.has(KEY_LEFT): return Vector2.LEFT
	if keys.has(KEY_RIGHT): return Vector2.RIGHT
	return Vector2.ZERO


func _apply_gravity_selection(direction: Vector2) -> void:
	if not gravity_panel.visible or int(inventory.get(&"gravity", 0)) <= 0:
		return
	player.call("set_gravity_direction", direction)
	_consume_inventory_item(&"gravity")
	get_node("/root/GameAudio").play_sound(&"gravity")
	gravity_panel.hide()
	get_tree().paused = false
	item_message.text = "중력을 %s 방향으로 변경했습니다." % _gravity_direction_name(direction)
	_update_context_panel()


func _cancel_gravity_selection() -> void:
	get_node("/root/GameAudio").play_sound(&"ui_back")
	gravity_panel.hide()
	get_tree().paused = false


func _gravity_direction_name(direction: Vector2) -> String:
	if direction.is_equal_approx(Vector2.UP):
		return "위"
	if direction.is_equal_approx(Vector2.LEFT):
		return "왼쪽"
	if direction.is_equal_approx(Vector2.RIGHT):
		return "오른쪽"
	return "아래"


func _open_item_targets(item_id: StringName) -> void:
	if not is_play_active() or int(inventory.get(item_id, 0)) <= 0:
		return
	_set_help_mode(false)
	_prepare_calculus_workspace(item_id)
	for child: Node in item_targets.get_children():
		item_targets.remove_child(child)
		child.queue_free()
	for index: int in range(graphs.size()):
		var graph: GraphPlatform = graphs[index]
		var button: Button = Button.new()
		button.text = "%s  |  y = %s" % [graph.graph_name, graph.formula]
		button.clip_text = true
		button.tooltip_text = graph.formula
		button.modulate = graph.graph_color
		button.focus_mode = Control.FOCUS_NONE # Mouse only (puzzle mode).
		button.toggle_mode = true
		button.modulate = Color.WHITE
		button.add_theme_color_override("font_color", graph.graph_color)
		button.custom_minimum_size.y = 32.0
		button.pressed.connect(_focus_calculus_graph.bind(index))
		button.mouse_entered.connect(_focus_calculus_graph.bind(index))
		button.focus_entered.connect(_focus_calculus_graph.bind(index))
		item_targets.add_child(button)
	item_panel.show()
	if not graphs.is_empty():
		_focus_calculus_graph(0)
		get_node("/root/GameAudio").stop_world_sounds()
		get_tree().paused = true


func _place_item_workspace(panel: Control) -> void:
	panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	panel.offset_left = 16.0
	panel.offset_right = -352.0
	panel.offset_top = -288.0
	panel.offset_bottom = -16.0


func _prepare_calculus_workspace(item_id: StringName) -> void:
	calculus_item = item_id
	calculus_graph_index = -1
	_place_item_workspace(item_panel)
	item_panel.offset_top = -float(184 + graphs.size() * 40) # +32: effect line (B9e).
	var box: VBoxContainer = item_panel.get_child(0) as VBoxContainer
	box.add_theme_constant_override("separation", 6)
	var title: Label = box.get_child(0) as Label
	title.text = "        " + String(ITEM_NAMES[item_id])
	_set_item_title_icon(title, item_id)
	var effect: Label = box.get_child(1) as Label # What the item does, with a tiny example (B9e).
	effect.text = String(ITEM_EFFECTS[item_id])
	effect.add_theme_font_size_override("font_size", 17)
	effect.add_theme_color_override("font_color", WINDOW_TEXT)
	effect.show()
	(box.get_child(3) as Control).hide()
	if calculus_preview_label == null:
		calculus_preview_label = Label.new()
		calculus_preview_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(calculus_preview_label)
		calculus_actions = HBoxContainer.new()
		calculus_actions.alignment = BoxContainer.ALIGNMENT_END
		box.add_child(calculus_actions)
		var cancel: Button = Button.new()
		cancel.text = "취소"
		cancel.pressed.connect(_cancel_calculus_workspace)
		calculus_actions.add_child(cancel)
		calculus_apply_button = Button.new()
		calculus_apply_button.text = "적용"
		calculus_apply_button.pressed.connect(_apply_calculus_workspace)
		calculus_actions.add_child(calculus_apply_button)
	calculus_preview_label.show()
	calculus_actions.show()
	calculus_apply_button.add_theme_font_size_override("font_size", 18)
	calculus_apply_button.custom_minimum_size = Vector2(120, 36)
	style_primary_button(calculus_apply_button)
	calculus_preview_label.add_theme_color_override("font_color", Color("#21384f"))
	calculus_preview_label.add_theme_font_size_override("font_size", 18)
	stage_13_ui.call("style_item_workspace", self)


func _set_item_title_icon(title: Label, item_id: StringName) -> void:
	var icon: TextureRect = title.get_node_or_null("ItemIcon") as TextureRect
	if icon == null:
		icon = TextureRect.new()
		icon.name = "ItemIcon"
		icon.position = Vector2(4, 2)
		icon.size = Vector2(24, 24)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		title.add_child(icon)
	icon.texture = ENTITY_VISUAL.item_icon(item_id)
	icon.modulate = Color.WHITE # The pixel badge carries its own colours (UI redesign 2026-10-17).
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _focus_calculus_graph(index: int) -> void:
	if calculus_item.is_empty() or index < 0 or index >= graphs.size(): return
	calculus_graph_index = index
	var graph: GraphPlatform = graphs[index]
	if calculus_item == &"differentiate":
		calculus_result = MathDerivative.new().differentiate(graph.formula)
	else:
		calculus_result = MathIntegration.new().integrate(graph.formula)
	calculus_apply_button.disabled = calculus_result.is_empty()
	calculus_preview_label.text = "%s   %s\n→ %s" % [graph.graph_name, graph.formula, "적용할 수 없음" if calculus_result.is_empty() else calculus_result + (" + C" if calculus_item == &"integrate" else "")]
	for child: Node in item_targets.get_children():
		var target: Button = child as Button
		var chosen: bool = child.get_index() == index
		target.button_pressed = chosen
		target.theme_type_variation = &"SelectedStage" if chosen else &"StageTile"
		for state: StringName in [&"normal", &"hover", &"pressed", &"hover_pressed"]:
			var style: StyleBoxFlat = make_window_style(Color("e2725b") if chosen else WINDOW_TEXT, 3 if chosen else 1)
			style.content_margin_top = 4.0
			style.content_margin_bottom = 4.0
			target.add_theme_stylebox_override(state, style)
	_show_transform_preview(index, calculus_result)


func _apply_calculus_workspace() -> void:
	if calculus_apply_button.disabled: return
	use_math_item(calculus_item, calculus_graph_index)


func _cancel_calculus_workspace() -> void:
	var was_active: bool = not calculus_item.is_empty()
	item_panel.hide()
	_clear_transform_preview()
	calculus_item = &""
	calculus_graph_index = -1
	if was_active: get_tree().paused = false


func _clear_transform_preview() -> void:
	if is_instance_valid(transform_preview):
		transform_preview.get_parent().remove_child(transform_preview)
		transform_preview.queue_free()
	transform_preview = null


func _show_transform_preview(index: int, formula: String) -> void:
	_clear_transform_preview()
	if formula.is_empty() or index < 0 or index >= graphs.size(): return
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(formula): return
	var graph: GraphPlatform = graphs[index]
	transform_preview = Node2D.new()
	transform_preview.name = "TransformPreview"
	transform_preview.position = graph.position
	graphs_root.add_child(transform_preview)
	var points: PackedVector2Array = PackedVector2Array()
	var sample_min: float = graph.get_effective_x_min()
	var sample_max: float = graph.get_effective_x_max()
	var steps: int = ceili((sample_max - sample_min) / graph.sample_step)
	for sample: int in range(steps + 1):
		var x: float = minf(sample_max, sample_min + sample * graph.sample_step)
		var y: float = parser.evaluate(x)
		var point: Vector2 = graph.math_to_local(x, y)
		if not is_finite(y) or absf(y) > graph.max_abs_y_units or (not points.is_empty() and absf(point.y - points[-1].y) > graph.max_segment_jump_pixels):
			_add_preview_line(points, graph)
			points.clear()
			if not is_finite(y) or absf(y) > graph.max_abs_y_units: continue
		points.append(point)
	_add_preview_line(points, graph)


func _add_preview_line(points: PackedVector2Array, graph: GraphPlatform) -> void:
	if points.size() < 2: return
	var line: Line2D = Line2D.new()
	line.points = points
	line.width = graph.line_width
	line.default_color = Color(graph.graph_color, 0.4)
	transform_preview.add_child(line)


func use_math_item(item_id: StringName, graph_index: int) -> void:
	if not is_play_active() or item_use_pending or int(inventory.get(item_id, 0)) <= 0:
		return
	if graph_index < 0 or graph_index >= graphs.size():
		return
	var formula: String = ""
	var transform_error: String = ""
	match item_id:
		&"differentiate":
			var derivative: MathDerivative = MathDerivative.new()
			formula = derivative.differentiate(graphs[graph_index].formula)
			transform_error = derivative.last_error
		&"integrate":
			var integration: RefCounted = MATH_INTEGRATION.new()
			formula = integration.integrate(graphs[graph_index].formula)
			transform_error = integration.last_error
		_:
			item_message.text = "아직 구현되지 않은 아이템입니다."
			return
	if formula.is_empty():
		item_message.text = "사용 실패: " + transform_error
		item_panel.hide()
		return
	var restriction_error: String = current_stage.data.validate_transformed_formula(formula)
	if not restriction_error.is_empty():
		item_message.text = "사용 실패: " + restriction_error
		item_panel.hide()
		return
	if item_id == &"integrate":
		_open_integration_constant(graph_index, formula)
		return
	item_use_pending = true
	# Do not rebuild StaticBody2D shapes while a physics query is being flushed.
	_commit_math_item.call_deferred(item_id, graph_index, formula, attempt_serial)


func _commit_math_item(item_id: StringName, graph_index: int, formula: String, serial: int) -> void:
	if serial != attempt_serial or not is_play_active():
		item_use_pending = false
		return
	if graph_index < 0 or graph_index >= graphs.size() or int(inventory.get(item_id, 0)) <= 0:
		item_use_pending = false
		return
	var graph: GraphPlatform = graphs[graph_index]
	if not graph.try_set_formula(formula):
		item_message.text = "사용 실패: " + graph.get_formula_error()
		item_use_pending = false
		return
	graph.activate_collision()
	_consume_inventory_item(item_id)
	get_node("/root/GameAudio").play_sound({&"differentiate": &"derivative", &"integrate": &"integral"}.get(item_id, &"item_apply"))
	item_use_pending = false
	_cancel_calculus_workspace()
	refresh_graph_list()
	item_message.text = "%s 적용 완료: y = %s" % [graph.graph_name, formula]


# ==========================================
# Clear UI
# ==========================================

func create_clear_ui() -> void:
	clear_overlay = ColorRect.new()
	clear_overlay.name = "StageClear"
	clear_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	clear_overlay.color = UI.DIM # Navy dim over the Gameplay screen (UI redesign).
	clear_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	clear_overlay.theme = window_theme()
	add_child(clear_overlay)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	clear_overlay.add_child(center)
	# Adventure Clear look (B9c): cream note with the Coral edge, Navy text.
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(640.0, 0.0)
	panel.add_theme_stylebox_override("panel", make_window_style(WINDOW_TEXT, 3))
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	clear_title = Label.new()
	clear_title.text = "스테이지 클리어"
	clear_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_title.add_theme_font_size_override("font_size", 44)
	clear_title.add_theme_color_override("font_color", UI.TITLE)
	box.add_child(clear_title)
	clear_stars = Label.new()
	clear_stars.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_stars.add_theme_font_size_override("font_size", 48)
	clear_stars.add_theme_color_override("font_color", Color("e2725b"))
	box.add_child(clear_stars)
	clear_stars.hide() # Text kept for the record; the pixel stars below show it.
	clear_star_icons = HBoxContainer.new()
	clear_star_icons.name = "ClearStarIcons"
	clear_star_icons.alignment = BoxContainer.ALIGNMENT_CENTER
	clear_star_icons.add_theme_constant_override("separation", 14)
	box.add_child(clear_star_icons)
	clear_goal = Label.new()
	clear_goal.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_goal.add_theme_font_size_override("font_size", 20)
	clear_goal.add_theme_color_override("font_color", UI.TEXT_SUB)
	box.add_child(clear_goal)
	var stats_panel: PanelContainer = PanelContainer.new()
	stats_panel.add_theme_stylebox_override("panel", make_window_style(WINDOW_TEXT, 1))
	box.add_child(stats_panel)
	clear_details = Label.new()
	clear_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_details.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	clear_details.add_theme_font_size_override("font_size", 24)
	clear_details.add_theme_color_override("font_color", WINDOW_TEXT)
	clear_details.add_theme_constant_override("line_spacing", 6)
	stats_panel.add_child(clear_details)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	clear_retry_button = _window_button(row, "다시 하기", _on_retry_pressed)
	next_button = _window_button(row, "다음 스테이지", _on_next_pressed, true)
	clear_stage_select_button = _window_button(row, "스테이지 선택", _on_stage_select_pressed)
	clear_overlay.hide()


## Pixel stars on the Clear window (-1 = none, tutorial practice).
func _show_clear_star_icons(earned: int) -> void:
	for child: Node in clear_star_icons.get_children():
		clear_star_icons.remove_child(child)
		child.queue_free()
	clear_star_icons.visible = earned >= 0
	for index: int in range(3 if earned >= 0 else 0):
		clear_star_icons.add_child(UI.icon_rect("star" if index < earned else "star_empty", 80 if index == 1 else 64))


## Enter on the Clear window: the next Stage, or a retry after the last one.
func _accept_clear() -> void:
	if next_button.visible and not next_button.disabled:
		_on_next_pressed()
	else:
		_on_retry_pressed()


# ==========================================
# Pause / current stage exit
# ==========================================

func create_pause_ui() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.name = "PauseMenu"
	pause_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.color = UI.DIM # Navy dim over the Gameplay screen (UI redesign).
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	pause_overlay.theme = window_theme()
	pause_overlay.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(pause_overlay)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	pause_overlay.add_child(center)

	# Adventure menu look (B9c): cream window, Navy edge and text.
	var panel: PanelContainer = PanelContainer.new()
	panel.add_theme_stylebox_override("panel", make_window_style(WINDOW_TEXT, 2))
	center.add_child(panel)

	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)

	var title_row: HBoxContainer = HBoxContainer.new()
	title_row.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_theme_constant_override("separation", 12)
	box.add_child(title_row)
	title_row.add_child(UI.icon_rect("pause", 36))
	var title: Label = Label.new()
	title.text = "일시정지"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", WINDOW_TEXT)
	title_row.add_child(title)

	pause_resume_button = _window_button(box, "계속하기", _close_pause, true)
	_window_button(box, "처음부터", _restart_current_stage_from_pause)
	pause_audio_button = _window_button(box, "설정", _open_audio_settings)
	pause_audio_button.name = "AudioSettingsButton"
	pause_select_button = _window_button(box, "스테이지 선택", _leave_for_stage_select)
	pause_resume_button.theme_type_variation = &"MintButton"
	for button: Node in box.get_children():
		if button is Button:
			(button as Button).custom_minimum_size = Vector2(420.0, 64.0)
			(button as Button).add_theme_font_size_override("font_size", 26)
	box.add_child(UI.key_hints([[["Esc"], "계속하기"]]))
	(box.get_child(box.get_child_count() - 1) as Control).size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	pause_buttons.assign(box.get_children().filter(func(node: Node) -> bool: return node is Button))
	pause_overlay.hide()


func _toggle_pause() -> void:
	if audio_settings != null and audio_settings.visible:
		audio_settings.call("close_panel")
		return
	if pause_overlay == null or transition_pending or clear_overlay.visible:
		return
	if integration_panel.visible:
		_cancel_integration_preview()
		return
	if gravity_panel.visible:
		_cancel_gravity_selection()
		return
	if get_tree().paused:
		_close_pause()
	else:
		pause_overlay.show()
		_keyboard_menu(pause_buttons).grab_focus() # ↑ ↓ Enter (2026-10-18).
		get_node("/root/GameAudio").stop_world_sounds()
		get_tree().paused = true


func _close_pause() -> void:
	get_node("/root/GameAudio").play_sound(&"ui_back")
	get_tree().paused = false
	pause_overlay.hide()


func _restart_current_stage_from_pause() -> void:
	_close_pause()
	if current_stage == null:
		return
	_set_player_gameplay_enabled(false)
	current_stage.set_gameplay_enabled(false)
	game_started = false
	stage_cleared = false
	transition_pending = false
	load_stage(current_stage_index)


func _leave_for_stage_select() -> void:
	_close_pause()
	get_tree().change_scene_to_file(stage_select_scene_path)


func _open_audio_settings() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	pause_overlay.hide()
	audio_settings.call("open_panel", pause_audio_button, true)


func _exit_tree() -> void:
	if get_node_or_null("/root/GameAudio") != null:
		get_node("/root/GameAudio").stop_world_sounds()
	# The PLAY World offset lives on the shared root viewport; never leak it to other scenes.
	if get_viewport() != null:
		get_viewport().canvas_transform = Transform2D.IDENTITY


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
