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
@export var pixels_per_unit: float = 50.0
@export var spawn_position: Vector2 = Vector2(80.0, 545.0)
@export var fall_death_y: float = 680.0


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
