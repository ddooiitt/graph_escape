class_name StageData
extends Resource

@export var stage_title: String = "Stage"
@export_multiline var hint: String = ""
@export_range(1, 26) var max_graph_count: int = 3
@export_range(1, 26) var recommended_graph_count: int = 1
@export var allowed_functions: PackedStringArray = PackedStringArray()
@export var allowed_operators: PackedStringArray = PackedStringArray(["+", "-", "*", "/"])
@export var allowed_items: PackedStringArray = PackedStringArray()
# Future unlock metadata. Domain editing is intentionally not exposed yet.
@export var domain_unlocked: bool = false
@export var graph_origin: Vector2 = Vector2(120.0, 560.0)
@export var graph_x_min: float = 0.0
@export var graph_x_max: float = 20.0
@export var graph_y_min: float = -1.0
@export var graph_y_max: float = 9.0
@export var pixels_per_unit: float = 50.0
@export var spawn_position: Vector2 = Vector2(80.0, 545.0)
@export var spawn_uses_math_coordinates: bool = false
@export var spawn_math_position: Vector2 = Vector2.ZERO
@export var fall_death_y: float = 680.0
@export var play_bounds: Rect2 = Rect2(-120.0, -220.0, 1840.0, 900.0)
@export var bounds_use_graph_range: bool = false
@export_range(0.0, 20.0) var death_margin_units: float = 3.0
@export var default_gravity_direction: Vector2 = Vector2.DOWN


func math_to_stage_position(math_position: Vector2) -> Vector2:
	return graph_origin + Vector2(
		math_position.x * pixels_per_unit,
		-math_position.y * pixels_per_unit
	)


func stage_to_math_position(stage_position: Vector2) -> Vector2:
	if pixels_per_unit <= 0.0:
		return Vector2.ZERO
	var relative: Vector2 = stage_position - graph_origin
	return Vector2(relative.x / pixels_per_unit, -relative.y / pixels_per_unit)


func get_spawn_position() -> Vector2:
	return math_to_stage_position(spawn_math_position) if spawn_uses_math_coordinates else spawn_position


func get_grid_bounds() -> Rect2:
	var top_left: Vector2 = math_to_stage_position(Vector2(graph_x_min, graph_y_max))
	var bottom_right: Vector2 = math_to_stage_position(Vector2(graph_x_max, graph_y_min))
	return Rect2(top_left, bottom_right - top_left)


func get_play_bounds() -> Rect2:
	return get_grid_bounds() if bounds_use_graph_range else play_bounds


func validate_formula(source: String) -> String:
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(source):
		return parser.last_error
	# Inspect compiled tokens, including implicit multiplication and unary signs.
	for item: MathFormula.FormulaToken in parser.rpn:
		if item.kind == MathFormula.TOKEN_FUNCTION and not allowed_functions.has(item.text):
			return "이 스테이지에서는 %s 함수를 사용할 수 없습니다." % item.text
		if item.kind == MathFormula.TOKEN_OPERATOR:
			var operator: String = item.text.trim_prefix("u")
			if not allowed_operators.has(operator):
				return "이 스테이지에서는 %s 연산자를 사용할 수 없습니다." % operator
	return ""


func validate_transformed_formula(source: String) -> String:
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(source):
		return parser.last_error
	return ""


func calculate_score(collected: int, total_coins: int, graph_count: int) -> Dictionary:
	var coin_ratio: float = 1.0
	if total_coins > 0:
		coin_ratio = clampf(float(collected) / float(total_coins), 0.0, 1.0)
	var efficiency: float = 0.0
	if graph_count > 0:
		efficiency = minf(1.0, float(maxi(1, recommended_graph_count)) / float(graph_count))
	var coin_score: int = roundi(70.0 * coin_ratio)
	var graph_score: int = roundi(30.0 * efficiency)
	return {"coin_score": coin_score, "graph_score": graph_score,
		"total": clampi(coin_score + graph_score, 0, 100)}
