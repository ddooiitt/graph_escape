extends CanvasLayer


const GRAPH_SCENE: PackedScene = preload(
	"res://scenes/graph_platform.tscn"
)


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

	refresh_graph_list()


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
		Control.PRESET_BOTTOM_WIDE
	)

	bottom_panel.offset_top = -220.0
	bottom_panel.offset_bottom = 0.0

	bottom_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(0.88)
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
		110.0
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

	var add_button: Button = Button.new()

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

		graph_label.modulate = (
			graph.graph_color
		)

		graph_label.size_flags_horizontal = (
			Control.SIZE_EXPAND_FILL
		)

		row.add_child(graph_label)


		var edit_button: Button = Button.new()

		edit_button.text = "수정"

		edit_button.pressed.connect(
			_on_edit_pressed.bind(i)
		)

		row.add_child(edit_button)


		var delete_button: Button = Button.new()

		delete_button.text = "삭제"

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
		Control.PRESET_CENTER
	)

	editor_panel.offset_left = -280.0
	editor_panel.offset_right = 280.0

	editor_panel.offset_top = -150.0
	editor_panel.offset_bottom = 150.0

	editor_panel.add_theme_stylebox_override(
		"panel",
		make_panel_style(0.96)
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

	help_panel.offset_top = 20.0
	help_panel.offset_bottom = 500.0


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
		"기본 연산\n"
		+ "+    더하기\n"
		+ "-    빼기\n"
		+ "*    곱하기\n"
		+ "/    나누기\n"
		+ "%    나머지\n"
		+ "^    거듭제곱\n\n"
		+ "곱하기 생략 가능\n"
		+ "3x = 3*x\n"
		+ "2(x+1) = 2*(x+1)\n"
		+ "3sin(x) = 3*sin(x)\n\n"
		+ "함수\n"
		+ "sin(x)     사인\n"
		+ "cos(x)     코사인\n"
		+ "tan(x)     탄젠트\n"
		+ "sqrt(x)    제곱근\n"
		+ "abs(x)     절댓값\n"
		+ "exp(x)     e의 x제곱\n"
		+ "log(x)     자연로그\n\n"
		+ "상수\n"
		+ "pi         원주율 π\n"
		+ "e          자연상수 e\n\n"
		+ "예시\n"
		+ "x^2 + 3x + 2\n"
		+ "(x-3)^2\n"
		+ "sin(x)\n"
		+ "e^(-x^2)\n"
		+ "5e^(-((x-5)^2)/2)"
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

	mini_hud.set_anchors_preset(
		Control.PRESET_BOTTOM_LEFT
	)

	mini_hud.offset_left = 20.0
	mini_hud.offset_right = 500.0

	mini_hud.offset_top = -55.0
	mini_hud.offset_bottom = -15.0


	mini_hud.add_theme_stylebox_override(
		"panel",
		make_panel_style(0.70)
	)


	add_child(mini_hud)


	var label: Label = Label.new()

	label.text = (
		"A/D : 이동    "
		+ "Space : 점프    "
		+ "R : 편집으로    "
		+ "H : 도움말"
	)

	mini_hud.add_child(label)

	mini_hud.hide()


# ==========================================
# + 그래프 추가
# ==========================================

func _on_add_pressed() -> void:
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

	if game_started:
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

	if game_started:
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
	if editing_graph == null:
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
	print("START BUTTON PRESSED")

	if editor_panel.visible:
		print("START FAIL: editor_panel.visible")
		status_label.text = (
			"현재 그래프 편집을 먼저 끝내세요."
		)
		return

	if graphs.is_empty():
		print("START FAIL: graphs.is_empty()")
		status_label.text = (
			"그래프를 하나 이상 추가하세요."
		)
		return

	print("START CHECK OK")

	for graph in graphs:
		graph.activate_collision()

	if player.has_method(
		"set_gameplay_enabled"
	):
		player.call(
			"set_gameplay_enabled",
			true
		)

	game_started = true

	bottom_panel.hide()
	mini_hud.show()

	print("GAME START")
		
# ==========================================
# 플레이 → 그래프 편집 상태 복귀
# ==========================================
func reset_attempt_state() -> void:

	# Player 위치 초기화
	if player.has_method("reset_to_start_position"):
		player.call("reset_to_start_position")


	# Coin 개수 초기화
	if player.has_method("reset_coin_count"):
		player.call("reset_coin_count")


	# Coin / 아이템 / 장애물 등의 상태 초기화
	var reset_nodes: Array[Node] = (
		get_tree().get_nodes_in_group(
			"attempt_resettable"
		)
	)

	for node: Node in reset_nodes:

		if node.has_method("reset_for_attempt"):
			node.call("reset_for_attempt")

func return_to_edit_mode() -> void:
	if not game_started:
		return
	
	reset_attempt_state()
	
	# 그래프는 그대로 유지하고 Collision만 OFF
	for graph: GraphPlatform in graphs:
		graph.deactivate_collision()

	# 플레이어 이동 정지
	if player.has_method("set_gameplay_enabled"):
		player.call(
			"set_gameplay_enabled",
			false
		)


	# PLAY → EDIT
	game_started = false

	# 혹시 수식 Editor가 열려 있었다면 닫기
	editor_panel.hide()

	# 플레이 UI 닫기
	mini_hud.hide()

	# 그래프 편집 UI 다시 열기
	bottom_panel.show()

	refresh_graph_list()

	status_label.text = (
		"그래프를 수정한 뒤 다시 게임을 시작하세요."
	)

	print("RETURN TO EDIT MODE")

func respawn_player() -> void:
	if not game_started:
		return

	reset_attempt_state()

	if player.has_method("set_gameplay_enabled"):
		player.call(
			"set_gameplay_enabled",
			true
		)

	print("PLAYER RESPAWN")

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
