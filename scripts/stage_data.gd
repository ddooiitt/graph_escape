class_name StageData
extends Resource

@export var stage_title: String = "Stage"
@export_multiline var hint: String = ""
## Further hint steps after `hint` (B9d): how to build it, then an example.
@export var hint_steps: PackedStringArray = PackedStringArray()
## Example Graphs of the last hint step as "formula|x min|x max" (empty min/max = whole range).
## The hint window draws one with a button (B9e); the last hint_steps entry is the note under them.
@export var hint_graphs: PackedStringArray = PackedStringArray()
@export_range(1, 26) var max_graph_count: int = 3
@export_range(1, 26) var recommended_graph_count: int = 1
@export var allowed_functions: PackedStringArray = PackedStringArray()
@export var allowed_operators: PackedStringArray = PackedStringArray(["+", "-", "*", "/"])
@export var allowed_items: PackedStringArray = PackedStringArray()
# Legacy stage guidance; graph Domain is available in every stage.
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
## Puzzle hint 3 path circles (user request 2026-10-11): (x, y, example Graph
## index). Empty = picked from hint_graphs automatically.
@export var hint_path_points: PackedVector3Array = PackedVector3Array()

@export_group("Tutorial")
## Tutorial practice step (T2, 2026-10-11): math points every Graph route must
## pass (±PASS_TOLERANCE in y) before PLAY. Empty = an ordinary puzzle Stage.
@export var pass_points: PackedVector2Array = PackedVector2Array()
## Step id in tutorial_steps.gd (progress key).
@export var tutorial_id: String = ""
## Only these functions may be typed (an empty list = none at all).
@export var only_functions: PackedStringArray = PackedStringArray()
@export var allow_x: bool = true
@export var lesson_title: String = ""
## Concept text drawn on the map background in EDIT and PLAY.
@export_multiline var lesson: String = ""
## Math position of the lesson text's top-left corner.
@export var lesson_position: Vector2 = Vector2(4.0, 8.6) # Right of the key guide.

const PASS_TOLERANCE: float = 0.25
const BASE_FUNCTIONS: Array[String] = ["sin", "cos", "tan", "sqrt", "abs", "exp", "log"]


func is_tutorial() -> bool:
	return not pass_points.is_empty()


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
	return _tutorial_restriction(source) if is_tutorial() else ""


## Tutorial steps keep to their own function family (user decision 2026-10-11).
func _tutorial_restriction(source: String) -> String:
	var words: RegEx = RegEx.create_from_string("[a-z]+")
	for found: RegExMatch in words.search_all(source.to_lower()):
		var word: String = found.get_string()
		if word == "x" and not allow_x:
			return "이 단계는 x 없이 숫자만 써요 (y = 상수)."
		if word in BASE_FUNCTIONS and word not in only_functions:
			if only_functions.is_empty():
				return "이 단계는 함수(%s) 없이 x와 숫자로만 써요." % word
			return "이 단계에서는 %s만 쓸 수 있어요." % ", ".join(only_functions)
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
