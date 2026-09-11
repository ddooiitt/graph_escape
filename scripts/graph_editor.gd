extends CanvasLayer


const GRAPH_SCENE: PackedScene = preload(
	"res://scenes/graph_platform.tscn"
)

const ATTEMPT_RESET_GROUP: StringName = &"attempt_resettable"

@export var stage_scenes: Array[PackedScene] = []
@export_range(0, 4) var initial_stage_index: int = 0

var current_stage: EscapeStage
var current_stage_index: int = -1
var total_coins: int = 0
var stage_cleared: bool = false
var transition_pending: bool = false
var attempt_serial: int = 0
var attempt_time: float = 0.0
var inventory: Dictionary = {}
var item_use_pending: bool = false
var last_score: Dictionary = {}

var add_button: Button
var stage_selector: OptionButton
var stage_title_label: Label
var stage_hint_label: Label
var stage_rules_label: Label
var coin_hud_label: Label
var inventory_box: HBoxContainer
var item_message: Label
var item_panel: PanelContainer
var item_targets: VBoxContainer
var clear_overlay: ColorRect
var clear_details: Label
var next_button: Button

@onready var stage_container: Node2D = get_node("../StageContainer")

const ITEM_NAMES: Dictionary = {&"differentiate": "미분 d/dx"}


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

var editing_is_new: bool = false

var original_formula: String = ""

var attempt_start_formulas: Array[String] = []

var formula_valid: bool = false

var suppress_formula_signal: bool = false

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

var graph_list: VBoxContainer

var status_label: Label

var start_button: Button


var editor_panel: PanelContainer

var editor_title: Label

var formula_input: LineEdit

var formula_error: Label

var save_button: Button


var help_panel: PanelContainer

var mini_hud: PanelContainer


@onready var graphs_root: Node = get_node(
	"../Graphs"
)

@onready var player: Node = get_node(
	"../Player"
)


func _ready() -> void:
	layer = 20

	create_bottom_ui()

	create_editor_ui()

	create_help_ui()

	create_mini_hud()
	create_stage_hud()
	create_item_ui()
	create_clear_ui()
	player.connect("coin_count_changed", _on_coin_count_changed)
	load_stage(initial_stage_index)


# ==========================================
# H 도움말
# ==========================================

func _unhandled_input(
	event: InputEvent
) -> void:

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


	if key_event.keycode != KEY_H:
		return


	# 수식 입력 중 H를 입력하는 것은 막지 않음
	if (
		editor_panel.visible
		and formula_input.has_focus()
	):
		return


	toggle_help()


# ==========================================
# 하단 그래프 UI
# ==========================================

func create_bottom_ui() -> void:
	bottom_panel = PanelContainer.new()

	bottom_panel.set_anchors_preset(
	Control.PRESET_TOP_LEFT
	)

	bottom_panel.offset_left = 20.0
	bottom_panel.offset_right = 500.0
	bottom_panel.offset_top = 125.0
	bottom_panel.offset_bottom = 315.0

	bottom_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(0.80)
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

	margin.add_child(main_box)


	# ======================================
	# 상단
	# ======================================

	var header: HBoxContainer = (
		HBoxContainer.new()
	)

	main_box.add_child(header)


	var title: Label = Label.new()

	title.text = "그래프"

	title.add_theme_font_size_override(
		"font_size",
		20
	)

	title.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	header.add_child(title)


	var help_button: Button = Button.new()

	help_button.text = "H : 수식 도움말"

	help_button.pressed.connect(
		toggle_help
	)

	header.add_child(help_button)


	start_button = Button.new()

	start_button.text = "게임 시작"

	start_button.pressed.connect(
		_on_start_pressed
	)

	header.add_child(start_button)


	# ======================================
	# 그래프 목록
	# ======================================

	var scroll: ScrollContainer = (
		ScrollContainer.new()
	)

	scroll.custom_minimum_size = Vector2(
		0.0,
		65.0
	)

	scroll.size_flags_vertical = (
		Control.SIZE_EXPAND_FILL
	)

	main_box.add_child(scroll)


	graph_list = VBoxContainer.new()

	graph_list.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	scroll.add_child(graph_list)


	# ======================================
	# 추가 버튼
	# ======================================

	add_button = Button.new()

	add_button.text = "+ 그래프 추가"

	add_button.pressed.connect(
		_on_add_pressed
	)

	main_box.add_child(add_button)


	status_label = Label.new()

	status_label.text = ""

	main_box.add_child(status_label)


# ==========================================
# 그래프 목록 다시 만들기
# ==========================================

func refresh_graph_list() -> void:
	_update_stage_hud()
	for child in graph_list.get_children():
		graph_list.remove_child(child)

		child.queue_free()


	if graphs.is_empty():
		var empty_label: Label = Label.new()

		empty_label.text = (
			"아직 생성된 그래프가 없습니다."
		)

		graph_list.add_child(empty_label)

		return


	for i in range(graphs.size()):
		var graph: GraphPlatform = graphs[i]


		var row: HBoxContainer = (
			HBoxContainer.new()
		)

		graph_list.add_child(row)


		var graph_label: Label = Label.new()

		graph_label.text = (
			graph.graph_name
			+ "    y = "
			+ graph.formula
		)

		graph_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		graph_label.tooltip_text = graph.formula

		graph_label.modulate = (
			graph.graph_color
		)

		graph_label.size_flags_horizontal = (
			Control.SIZE_EXPAND_FILL
		)

		row.add_child(graph_label)


		var edit_button: Button = Button.new()

		edit_button.text = "수정"
		edit_button.disabled = game_started

		edit_button.pressed.connect(
			_on_edit_pressed.bind(i)
		)

		row.add_child(edit_button)


		var delete_button: Button = Button.new()

		delete_button.text = "삭제"
		delete_button.disabled = game_started

		delete_button.pressed.connect(
			_on_delete_pressed.bind(i)
		)

		row.add_child(delete_button)


# ==========================================
# 수식 Editor
# ==========================================

func create_editor_ui() -> void:
	editor_panel = PanelContainer.new()

	editor_panel.set_anchors_preset(
		Control.PRESET_TOP_RIGHT
	)

	editor_panel.offset_left = -570.0
	editor_panel.offset_right = -20.0

	editor_panel.offset_top = 125.0
	editor_panel.offset_bottom = 365.0

	editor_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(0.88)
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

	margin.add_child(box)


	editor_title = Label.new()

	editor_title.text = "Graph A"

	editor_title.add_theme_font_size_override(
		"font_size",
		22
	)

	box.add_child(editor_title)


	var expression_row: HBoxContainer = (
		HBoxContainer.new()
	)

	box.add_child(expression_row)


	var y_label: Label = Label.new()

	y_label.text = "y ="

	y_label.add_theme_font_size_override(
		"font_size",
		22
	)

	expression_row.add_child(y_label)


	formula_input = LineEdit.new()
	formula_input.max_length = 4096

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


	formula_error = Label.new()

	formula_error.text = ""
	formula_error.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	formula_error.custom_minimum_size.x = 470.0

	box.add_child(formula_error)


	var example: Label = Label.new()

	example.text = (
		"예: x^2 + 3x + 2   |   sin(x)   |   "
		+ "5e^(-((x-5)^2)/2)"
	)

	box.add_child(example)


	var buttons: HBoxContainer = (
		HBoxContainer.new()
	)

	box.add_child(buttons)


	var spacer: Control = Control.new()

	spacer.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	buttons.add_child(spacer)


	var cancel_button: Button = Button.new()

	cancel_button.text = "취소"

	cancel_button.pressed.connect(
		_on_cancel_pressed
	)

	buttons.add_child(cancel_button)


	save_button = Button.new()

	save_button.text = "확정"

	save_button.pressed.connect(
		_on_save_pressed
	)

	buttons.add_child(save_button)


	editor_panel.hide()


# ==========================================
# 도움말
# ==========================================

func create_help_ui() -> void:
	help_panel = PanelContainer.new()


	help_panel.anchor_left = 1.0
	help_panel.anchor_right = 1.0

	help_panel.anchor_top = 0.0
	help_panel.anchor_bottom = 0.0


	help_panel.offset_left = -430.0
	help_panel.offset_right = -20.0

	help_panel.offset_top = 135.0
	help_panel.offset_bottom = 630.0


	help_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(0.72)
	)

	add_child(help_panel)


	var margin: MarginContainer = (
		MarginContainer.new()
	)

	margin.add_theme_constant_override(
		"margin_left",
		18
	)

	margin.add_theme_constant_override(
		"margin_right",
		18
	)

	margin.add_theme_constant_override(
		"margin_top",
		16
	)

	margin.add_theme_constant_override(
		"margin_bottom",
		16
	)

	help_panel.add_child(margin)


	var box: VBoxContainer = (
		VBoxContainer.new()
	)

	margin.add_child(box)


	var title: Label = Label.new()

	title.text = "수식 도움말"

	title.add_theme_font_size_override(
		"font_size",
		22
	)

	box.add_child(title)


	var help_text: Label = Label.new()

	help_text.text = (
		"+  더하기   -  빼기   *  곱하기\n"
		+ "/  나누기   %  나머지   ^  거듭제곱\n\n"
		+ "곱셈 생략: 3x, 2(x+1), 3sin(x)\n"
		+ "sin(x), cos(x), tan(x)\n"
		+ "sqrt(x) 제곱근 / abs(x) 절댓값\n"
		+ "exp(x) 지수 / log(x) 자연로그\n"
		+ "pi = π / e = 자연상수\n\n"
		+ "예: x^2+3x+2, (x-3)^2, e^(-x^2)\n"
		+ "현재 허용 범위는 상단에서 확인하세요.\n\n"
		+ "보라색 d/dx: 획득 후 아래 보유함에서 사용\n"
		+ "미분: 상수, x, 다항식, sin/cos/exp\n"
		+ "곱/합성함수, 상수로 나누기도 지원\n"
		+ "미지원 식: 아이템 유지 + 오류 안내\n\n"
		+ "R: 그래프 유지, EDIT 복귀\n"
		+ "사망: 그래프 유지, PLAY에서 재출발"
	)

	box.add_child(help_text)


	var close_button: Button = Button.new()

	close_button.text = "H : 닫기"

	close_button.pressed.connect(
		toggle_help
	)

	box.add_child(close_button)


	help_panel.hide()


# ==========================================
# 플레이 중 작은 HUD
# ==========================================

func create_mini_hud() -> void:
	mini_hud = PanelContainer.new()
	mini_hud.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	mini_hud.offset_left = -500.0
	mini_hud.offset_right = -20.0
	mini_hud.offset_top = 125.0
	mini_hud.offset_bottom = 215.0
	mini_hud.add_theme_stylebox_override("panel", make_panel_style(0.72))
	add_child(mini_hud)
	var box: VBoxContainer = VBoxContainer.new()
	mini_hud.add_child(box)
	var label: Label = Label.new()
	label.text = "A/D 이동 · Space 점프 · R 편집 · H 도움말"
	box.add_child(label)
	inventory_box = HBoxContainer.new()
	box.add_child(inventory_box)
	item_message = Label.new()
	item_message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(item_message)
	mini_hud.hide()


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


	graph.position = graph_origin
	graph.x_min = current_stage.data.graph_x_min
	graph.x_max = current_stage.data.graph_x_max
	graph.pixels_per_unit = current_stage.data.pixels_per_unit
	graph.formula = "0"


	graph.set_identity(
		get_graph_name(index),
		get_graph_color(index)
	)


	graphs_root.add_child(graph)


	graph.set_preview_mode()


	editing_graph = graph

	editing_is_new = true

	original_formula = ""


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


	editing_graph = graph

	editing_is_new = false

	original_formula = graph.formula


	graph.set_preview_mode()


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

	editor_title.text = title_text


	suppress_formula_signal = true

	formula_input.text = graph.formula

	suppress_formula_signal = false


	formula_valid = true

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


	formula_input.grab_focus()

	formula_input.select_all()
	_on_formula_text_changed(formula_input.text)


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

	save_button.disabled = not success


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


	editing_graph.confirm_graph()


	if editing_is_new:
		graphs.append(
			editing_graph
		)


	var saved_name: String = (
		editing_graph.graph_name
	)


	editing_graph = null

	editing_is_new = false

	original_formula = ""


	editor_panel.hide()


	refresh_graph_metadata()

	refresh_graph_list()


	status_label.text = (
		saved_name
		+ " 저장 완료"
	)


# ==========================================
# 취소
# ==========================================

func _on_cancel_pressed() -> void:
	if editing_graph == null:
		editor_panel.hide()
		return


	if editing_is_new:
		editing_graph.queue_free()

	else:
		editing_graph.try_set_formula(
			original_formula
		)

		editing_graph.confirm_graph()


	editing_graph = null

	editing_is_new = false

	original_formula = ""


	editor_panel.hide()


	refresh_graph_list()


# ==========================================
# 이름 / 색 재정렬
# ==========================================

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


	return "Graph " + letters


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
		return
	_save_attempt_start_formulas()
	reset_attempt_state()
	stage_cleared = false
	game_started = true
	_set_graph_collisions_enabled(true)
	_set_player_gameplay_enabled(true)
	current_stage.set_gameplay_enabled(true)
	_show_play_ui()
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
	item_use_pending = false
	item_panel.hide()
	item_message.text = ""
	last_score.clear()
	_reset_player_attempt_state()
	_reset_attempt_objects()
	_refresh_inventory()
	_update_stage_hud()


func return_to_edit_mode() -> void:
	if not game_started or transition_pending:
		return
	transition_pending = true
	_set_player_gameplay_enabled(false)
	current_stage.set_gameplay_enabled(false)
	_finish_return_to_edit.call_deferred()


func _finish_return_to_edit() -> void:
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
	print("RETURN TO EDIT MODE")


func respawn_player() -> void:
	if not is_play_active():
		return
	# Block all remaining contacts in this physics frame before deferring mutation.
	transition_pending = true
	_set_player_gameplay_enabled(false)
	current_stage.set_gameplay_enabled(false)
	_finish_respawn.call_deferred()


func _finish_respawn() -> void:
	_restore_attempt_start_formulas()
	reset_attempt_state()
	_set_graph_collisions_enabled(true)
	# Let Area2D overlap caches flush at the old position before re-enabling pickups.
	await get_tree().physics_frame
	await get_tree().physics_frame
	transition_pending = false
	_set_player_gameplay_enabled(true)
	current_stage.set_gameplay_enabled(true)
	print("PLAYER RESPAWN")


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
	help_panel.hide()
	editor_panel.hide()
	mini_hud.hide()
	bottom_panel.show()


func _show_play_ui() -> void:
	help_panel.hide()
	bottom_panel.hide()
	mini_hud.show()

	var focus_owner: Control = get_viewport().gui_get_focus_owner()

	if focus_owner != null:
		focus_owner.release_focus()


# ==========================================
# 도움말 ON/OFF
# ==========================================

func toggle_help() -> void:
	help_panel.visible = (
		not help_panel.visible
	)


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
		0.04,
		0.05,
		0.07,
		alpha
	)


	style.corner_radius_top_left = 8
	style.corner_radius_top_right = 8
	style.corner_radius_bottom_left = 8
	style.corner_radius_bottom_right = 8


	return style


# ==========================================
# Stage lifecycle (no Autoload / extra Manager)
# ==========================================

func load_stage(index: int) -> void:
	if game_started or transition_pending or index < 0 or index >= stage_scenes.size():
		return
	if editing_graph != null:
		_on_cancel_pressed()
	_set_player_gameplay_enabled(false)
	for graph: GraphPlatform in graphs:
		graphs_root.remove_child(graph)
		graph.queue_free()
	graphs.clear()
	attempt_start_formulas.clear()
	if current_stage != null:
		stage_container.remove_child(current_stage)
		current_stage.queue_free()
	current_stage = stage_scenes[index].instantiate() as EscapeStage
	if current_stage == null or current_stage.data == null:
		push_error("Stage scene requires stage.gd and StageData.")
		return
	current_stage_index = index
	stage_container.add_child(current_stage)
	graph_origin = current_stage.data.graph_origin
	player.set("start_global_position", current_stage.to_global(current_stage.data.spawn_position))
	player.set("fall_death_y", current_stage.data.fall_death_y)
	total_coins = current_stage.get_coin_total()
	stage_cleared = false
	clear_overlay.hide()
	current_stage.set_gameplay_enabled(false)
	reset_attempt_state()
	_show_edit_ui()
	refresh_graph_list()
	status_label.text = "그래프를 만들고 [게임 시작]을 누르세요."


func is_play_active() -> bool:
	return game_started and not stage_cleared and not transition_pending


func _process(delta: float) -> void:
	if is_play_active():
		attempt_time += delta


func clear_stage() -> void:
	if not is_play_active():
		return
	stage_cleared = true
	_set_player_gameplay_enabled(false)
	current_stage.set_gameplay_enabled(false)
	item_panel.hide()
	help_panel.hide()
	_finish_clear.call_deferred()


func _finish_clear() -> void:
	if not stage_cleared or transition_pending:
		return
	last_score = current_stage.data.calculate_score(int(player.get("coin_count")), total_coins, graphs.size())
	clear_details.text = (
		"%s\n\nCoin  %d / %d\nGraph  %d개  (권장 %d개)\n\nScore  %d / 100\n코인 %d / 70   +   그래프 효율 %d / 30\n\n이번 시도  %.1f초"
		% [current_stage.data.stage_title, int(player.get("coin_count")), total_coins,
			graphs.size(), current_stage.data.recommended_graph_count, int(last_score["total"]),
			int(last_score["coin_score"]), int(last_score["graph_score"]), attempt_time]
	)
	next_button.disabled = current_stage_index + 1 >= stage_scenes.size()
	next_button.text = "모든 스테이지 완료" if next_button.disabled else "다음 스테이지"
	clear_overlay.show()
	_update_stage_hud()


func _on_retry_pressed() -> void:
	# Retrying returns to EDIT with the current graphs, just like R.
	return_to_edit_mode()


func _on_next_pressed() -> void:
	if not stage_cleared or transition_pending:
		return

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
	var panel: PanelContainer = PanelContainer.new()
	panel.name = "StageHUD"
	panel.set_anchors_preset(Control.PRESET_TOP_WIDE)
	panel.offset_left = 16.0
	panel.offset_right = -16.0
	panel.offset_top = 12.0
	panel.add_theme_stylebox_override("panel", make_panel_style(0.92))
	add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	panel.add_child(box)
	var row: HBoxContainer = HBoxContainer.new()
	box.add_child(row)
	stage_selector = OptionButton.new()
	for index: int in range(stage_scenes.size()):
		stage_selector.add_item("Stage %d" % (index + 1))
	stage_selector.item_selected.connect(_on_stage_selected)
	row.add_child(stage_selector)
	stage_title_label = Label.new()
	stage_title_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stage_title_label.add_theme_font_size_override("font_size", 21)
	row.add_child(stage_title_label)
	coin_hud_label = Label.new()
	coin_hud_label.add_theme_font_size_override("font_size", 21)
	coin_hud_label.modulate = Color(1.0, 0.85, 0.35)
	row.add_child(coin_hud_label)
	stage_hint_label = Label.new()
	stage_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(stage_hint_label)
	stage_rules_label = Label.new()
	stage_rules_label.modulate = Color(0.67, 0.77, 0.91)
	stage_rules_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(stage_rules_label)


func _update_stage_hud() -> void:
	if current_stage == null or stage_title_label == null:
		return
	var data: StageData = current_stage.data
	var mode_text: String = "CLEAR" if stage_cleared else ("PLAY" if game_started else "EDIT")
	stage_title_label.text = "%s   [%s]" % [data.stage_title, mode_text]
	stage_hint_label.text = data.hint
	var functions_text: String = "없음" if data.allowed_functions.is_empty() else ", ".join(data.allowed_functions)
	stage_rules_label.text = "Graph %d / %d개 · 권장 %d개  |  연산자 %s  |  함수 %s" % [
		graphs.size(), data.max_graph_count, data.recommended_graph_count,
		" ".join(data.allowed_operators), functions_text]
	coin_hud_label.text = "Coin %d / %d" % [int(player.get("coin_count")), total_coins]
	stage_selector.disabled = game_started or transition_pending
	stage_selector.select(current_stage_index)
	add_button.disabled = game_started or graphs.size() >= data.max_graph_count
	start_button.disabled = game_started


func _on_coin_count_changed(current: int) -> void:
	if coin_hud_label != null:
		coin_hud_label.text = "Coin %d / %d" % [current, total_coins]


# ==========================================
# Math item inventory / graph selection
# ==========================================

func collect_math_item(item_id: StringName) -> bool:
	if not is_play_active() or not ITEM_NAMES.has(item_id):
		return false
	if not current_stage.data.allowed_items.has(String(item_id)):
		return false
	inventory[item_id] = int(inventory.get(item_id, 0)) + 1
	_refresh_inventory()
	item_message.text = "%s 획득! 보유함에서 [사용]을 누른 뒤 그래프를 선택하세요." % String(ITEM_NAMES[item_id])
	return true


func _refresh_inventory() -> void:
	for child: Node in inventory_box.get_children():
		inventory_box.remove_child(child)
		child.queue_free()
	var label: Label = Label.new()
	label.text = "보유 아이템: "
	inventory_box.add_child(label)
	var has_items: bool = false
	for key: Variant in inventory:
		var item_id: StringName = StringName(key)
		var count: int = int(inventory[item_id])
		if count <= 0:
			continue
		has_items = true
		var button: Button = Button.new()
		button.text = "%s × %d  [사용]" % [String(ITEM_NAMES[item_id]), count]
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(_open_item_targets.bind(item_id))
		inventory_box.add_child(button)
	if not has_items:
		label.text += "없음"


func create_item_ui() -> void:
	item_panel = PanelContainer.new()
	item_panel.name = "ItemTargets"
	item_panel.set_anchors_preset(Control.PRESET_CENTER)
	item_panel.offset_left = -270.0
	item_panel.offset_right = 270.0
	item_panel.offset_top = -210.0
	item_panel.add_theme_stylebox_override("panel", make_panel_style(0.97))
	add_child(item_panel)
	var box: VBoxContainer = VBoxContainer.new()
	item_panel.add_child(box)
	var title: Label = Label.new()
	title.text = "아이템을 적용할 그래프 선택"
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	var note: Label = Label.new()
	note.text = "선택 중에도 플레이는 계속됩니다. 실패 시 아이템이 유지됩니다."
	note.add_theme_font_size_override("font_size", 14)
	box.add_child(note)
	item_targets = VBoxContainer.new()
	box.add_child(item_targets)
	var cancel: Button = Button.new()
	cancel.text = "취소"
	cancel.pressed.connect(item_panel.hide)
	box.add_child(cancel)
	item_panel.hide()


func _open_item_targets(item_id: StringName) -> void:
	if not is_play_active() or int(inventory.get(item_id, 0)) <= 0:
		return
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
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(use_math_item.bind(item_id, index))
		item_targets.add_child(button)
	item_panel.show()


func use_math_item(item_id: StringName, graph_index: int) -> void:
	if not is_play_active() or item_use_pending or int(inventory.get(item_id, 0)) <= 0:
		return
	if graph_index < 0 or graph_index >= graphs.size():
		return
	var derivative: MathDerivative = MathDerivative.new()
	var formula: String = ""
	match item_id:
		&"differentiate":
			formula = derivative.differentiate(graphs[graph_index].formula)
		_:
			item_message.text = "아직 구현되지 않은 아이템입니다."
			return
	if formula.is_empty():
		item_message.text = "사용 실패: " + derivative.last_error
		item_panel.hide()
		return
	var restriction_error: String = current_stage.data.validate_formula(formula)
	if not restriction_error.is_empty():
		item_message.text = "사용 실패: " + restriction_error
		item_panel.hide()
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
	inventory[item_id] = int(inventory[item_id]) - 1
	item_use_pending = false
	item_panel.hide()
	refresh_graph_list()
	_refresh_inventory()
	item_message.text = "%s 적용 완료: y = %s" % [graph.graph_name, formula]


# ==========================================
# Clear UI
# ==========================================

func create_clear_ui() -> void:
	clear_overlay = ColorRect.new()
	clear_overlay.name = "StageClear"
	clear_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	clear_overlay.color = Color(0.0, 0.0, 0.0, 0.68)
	clear_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(clear_overlay)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	clear_overlay.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(530.0, 390.0)
	panel.add_theme_stylebox_override("panel", make_panel_style(0.98))
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	panel.add_child(box)
	var title: Label = Label.new()
	title.text = "STAGE CLEAR"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	title.modulate = Color(0.4, 1.0, 0.65)
	box.add_child(title)
	clear_details = Label.new()
	clear_details.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	clear_details.add_theme_font_size_override("font_size", 20)
	box.add_child(clear_details)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	var retry: Button = Button.new()
	retry.text = "재도전 (그래프 유지)"
	retry.pressed.connect(_on_retry_pressed)
	row.add_child(retry)
	next_button = Button.new()
	next_button.text = "다음 스테이지"
	next_button.pressed.connect(_on_next_pressed)
	row.add_child(next_button)
	clear_overlay.hide()
