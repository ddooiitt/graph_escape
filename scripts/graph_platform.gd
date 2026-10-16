class_name GraphPlatform
extends Node2D


# ==========================================
# 그래프 정보
# ==========================================

@export var graph_name: String = "Graph A"

@export var formula: String = "x"

# Stage graph range; optional per-graph Domain can narrow it.
@export var x_min: float = 0.0
@export var x_max: float = 18.0
@export var domain_enabled: bool = false
@export var domain_min: float = 0.0
@export var domain_max: float = 18.0

@export var pixels_per_unit: float = 50.0
@export var sample_step: float = 0.1

@export var graph_color: Color = Color(
	0.2,
	0.6,
	1.0
)

@export var line_width: float = 6.0

# tan, 1/x 같은 함수가
# 무한대로 튀면서 선이 이어지는 것 방지
@export var max_segment_jump_pixels: float = 300.0

@export var max_abs_y_units: float = 50.0
# Optional vertical window (Adventure grids): points outside are neither drawn
# nor solid. Defaults keep the SP puzzle behaviour unchanged.
var clip_y_min: float = -INF
var clip_y_max: float = INF


@onready var graph_line: Line2D = $Line2D

@onready var collision_body: StaticBody2D = (
	$StaticBody2D
)

@onready var graph_label: Label = $Label


var formula_engine: MathFormula = MathFormula.new()

var confirmed: bool = false
# Multiplayer puzzle (MPZ-0): the physics layer this Graph stands on while active
# (each player's own Graphs use their own layer), and a display alpha for the
# partner's Graphs. Defaults keep every other mode unchanged.
var active_layer: int = 1
var display_alpha: float = 1.0

var collision_active: bool = false

var last_formula_error: String = ""

var extra_lines: Array[Line2D] = []


func _ready() -> void:
	graph_label.z_index = 2

	if not formula_engine.compile(formula):
		formula = "x"

		formula_engine.compile(formula)

	build_graph()

	update_graph_state()


# ==========================================
# 수식 변경
# ==========================================

func try_set_formula(
	new_formula: String
) -> bool:

	var candidate: MathFormula = MathFormula.new()

	if not candidate.compile(new_formula):
		last_formula_error = candidate.last_error
		return false

	formula_engine = candidate

	formula = new_formula.strip_edges()

	last_formula_error = ""

	if is_node_ready():
		build_graph()

	return true


func get_formula_error() -> String:
	return last_formula_error


func set_domain(enabled: bool, minimum: float, maximum: float) -> bool:
	if enabled:
		if not is_finite(minimum) or not is_finite(maximum) or minimum >= maximum:
			return false
		if minimum < x_min or maximum > x_max:
			return false
	domain_enabled = enabled
	domain_min = minimum
	domain_max = maximum
	if is_node_ready():
		build_graph()
	return true


func get_effective_x_min() -> float:
	return domain_min if domain_enabled else x_min


func get_effective_x_max() -> float:
	return domain_max if domain_enabled else x_max


# ==========================================
# x → y
# ==========================================

func calculate_y(x: float) -> float:
	return formula_engine.evaluate(x)


# ==========================================
# 수학 좌표 → 화면 좌표
# ==========================================

func math_to_local(
	x: float,
	y: float
) -> Vector2:

	return Vector2(
		x * pixels_per_unit,
		-y * pixels_per_unit
	)


# ==========================================
# 그래프 다시 생성
# ==========================================

func build_graph() -> void:
	clear_graph()

	var sample_min: float = get_effective_x_min()
	var sample_max: float = get_effective_x_max()
	var graph_range: float = sample_max - sample_min

	if graph_range <= 0.0:
		return

	var step_count: int = int(
		ceil(
			graph_range
			/ sample_step
		)
	)

	var segment_points: Array[Vector2] = []

	var all_valid_points: Array[Vector2] = []

	var previous_point: Vector2 = Vector2.ZERO

	var has_previous: bool = false


	for i in range(step_count + 1):
		var x: float = (
			sample_min
			+ float(i) * sample_step
		)

		if x > sample_max:
			x = sample_max


		var y: float = calculate_y(x)


		# 계산 불가능한 지점
		if (
			not is_finite(y)
			or absf(y) > max_abs_y_units
			or y < clip_y_min
			or y > clip_y_max
		):
			_draw_visual_segment(
				segment_points
			)

			segment_points.clear()

			has_previous = false

			continue


		var point: Vector2 = math_to_local(
			x,
			y
		)


		# 급격하게 튀는 부분은 연결하지 않음
		if (
			has_previous
			and absf(
				point.y
				- previous_point.y
			)
			> max_segment_jump_pixels
		):
			_draw_visual_segment(
				segment_points
			)

			segment_points.clear()

			has_previous = false


		segment_points.append(point)

		all_valid_points.append(point)


		if has_previous:
			create_collision_segment(
				previous_point,
				point
			)


		previous_point = point

		has_previous = true


	_draw_visual_segment(
		segment_points
	)


	update_label(
		all_valid_points
	)

	update_graph_state()


# ==========================================
# 화면 선 생성
# ==========================================

func _draw_visual_segment(
	points: Array[Vector2]
) -> void:

	if points.size() < 2:
		return


	var line: Line2D


	if not graph_line.visible:
		line = graph_line
		line.visible = true

	else:
		line = Line2D.new()

		add_child(line)

		extra_lines.append(line)


	line.width = line_width

	line.antialiased = true


	for point in points:
		line.add_point(point)


# ==========================================
# 충돌 생성
# ==========================================

func create_collision_segment(
	point_a: Vector2,
	point_b: Vector2
) -> void:

	var segment: SegmentShape2D = (
		SegmentShape2D.new()
	)

	segment.a = point_a
	segment.b = point_b


	var collision: CollisionShape2D = (
		CollisionShape2D.new()
	)

	collision.shape = segment

	collision_body.add_child(
		collision
	)


# ==========================================
# 이름 / 색 변경
# ==========================================

func set_identity(
	new_name: String,
	new_color: Color
) -> void:

	graph_name = new_name

	graph_color = new_color


	if is_node_ready():
		update_label_from_current_formula()

		update_graph_state()


# ==========================================
# Label
# ==========================================

func update_label(
	points: Array[Vector2]
) -> void:

	if points.is_empty():
		graph_label.hide()
		return


	graph_label.show()


	graph_label.text = (
		graph_name
		+ " | y = "
		+ formula
	)
	if domain_enabled:
		graph_label.text += " | x ∈ [%s, %s]" % [_number_text(domain_min), _number_text(domain_max)]


	var middle_index: int = (
		points.size() / 2
	)


	graph_label.position = (
		points[middle_index]
		+ Vector2(
			10.0,
			-35.0
		)
	)


func update_label_from_current_formula() -> void:
	graph_label.text = graph_name + " | y = " + formula
	if domain_enabled:
		graph_label.text += " | x ∈ [%s, %s]" % [_number_text(domain_min), _number_text(domain_max)]


func _number_text(value: float) -> String:
	var text: String = "%.4f" % value
	while text.ends_with("0"):
		text = text.left(-1)
	return text.trim_suffix(".")


# ==========================================
# Preview 상태
# ==========================================

func set_preview_mode() -> void:
	confirmed = false
	_set_collision_active(false)


# ==========================================
# 확정
# ==========================================

func confirm_graph() -> void:
	confirmed = true
	_set_collision_active(false)


# ==========================================
# 게임 시작 / 편집 복귀
# ==========================================

func activate_collision() -> void:
	if not confirmed:
		return

	_set_collision_active(true)


func deactivate_collision() -> void:
	_set_collision_active(false)


func _set_collision_active(active: bool) -> void:
	collision_active = active
	update_graph_state()

# ==========================================
# 그래프 상태 적용
# ==========================================

func update_graph_state() -> void:
	if not is_node_ready():
		return


	var display_color: Color = graph_color
	display_color.a *= display_alpha


	# Preview
	if not confirmed:
		display_color.a = 0.35


	graph_line.default_color = display_color


	for line in extra_lines:
		line.default_color = display_color


	graph_label.modulate = display_color


	# 실제 충돌
	if collision_active:
		collision_body.collision_layer = active_layer
		collision_body.collision_mask = 1

	else:
		collision_body.collision_layer = 0
		collision_body.collision_mask = 0


# ==========================================
# 제거
# ==========================================

func clear_graph() -> void:
	if not is_node_ready():
		return


	graph_line.clear_points()

	graph_line.visible = false


	for line in extra_lines:
		if is_instance_valid(line):
			remove_child(line)

			line.queue_free()


	extra_lines.clear()


	for child in collision_body.get_children():
		collision_body.remove_child(child)

		child.queue_free()
