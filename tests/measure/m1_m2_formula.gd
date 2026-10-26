extends SceneTree
## T5-M1/M2 thesis measurement (2026-10-27). Game code is not changed.
## M1: MathFormula.evaluate vs a reference written directly in GDScript float math
##     (64-bit) on x = -10..10 step 0.25 (81 points). NaN on both sides = match.
## M2: malformed input -> compile() result and last_error; undefined points -> NaN,
##     and GraphPlatform.build_graph leaves no collision segment there.
## godot_test.ps1 -Test tests/measure/m1_m2_formula.gd -Full

const GRAPH_SCENE: PackedScene = preload("res://scenes/graph_platform.tscn")
const X_LOW: float = -10.0
const X_HIGH: float = 10.0
const X_STEP: float = 0.25
const E: float = 2.718281828459045


func _init() -> void:
	_run.call_deferred()


## [category, source, reference]
func _cases() -> Array:
	return [
		["우선순위·결합", "-x^2", func(x: float) -> float: return -(x * x)],
		["우선순위·결합", "2^3^2", func(_x: float) -> float: return 512.0],
		["우선순위·결합", "-2^2", func(_x: float) -> float: return -4.0],
		["우선순위·결합", "2^-x", func(x: float) -> float: return pow(2.0, -x)],
		["우선순위·결합", "x-3-2", func(x: float) -> float: return x - 5.0],
		["우선순위·결합", "x/2/4", func(x: float) -> float: return x / 8.0],
		["우선순위·결합", "2+3*x^2", func(x: float) -> float: return 2.0 + 3.0 * x * x],
		["우선순위·결합", "x^2^0.5", func(x: float) -> float: return pow(x, pow(2.0, 0.5))],
		["우선순위·결합", "(2+x)*3-x/4", func(x: float) -> float: return (2.0 + x) * 3.0 - x / 4.0],
		["우선순위·결합", "x%3", func(x: float) -> float: return fmod(x, 3.0)],
		["생략 곱셈", "3x", func(x: float) -> float: return 3.0 * x],
		["생략 곱셈", "2sin(x)", func(x: float) -> float: return 2.0 * sin(x)],
		["생략 곱셈", "(x+1)(x-1)", func(x: float) -> float: return (x + 1.0) * (x - 1.0)],
		["생략 곱셈", "2(x+1)", func(x: float) -> float: return 2.0 * (x + 1.0)],
		["생략 곱셈", "x(x-2)", func(x: float) -> float: return x * (x - 2.0)],
		["생략 곱셈", "3x^2", func(x: float) -> float: return 3.0 * x * x],
		["생략 곱셈", "-2x^2+x", func(x: float) -> float: return -2.0 * x * x + x],
		["생략 곱셈", "0.5x+2", func(x: float) -> float: return 0.5 * x + 2.0],
		["생략 곱셈", "sin(x)cos(x)", func(x: float) -> float: return sin(x) * cos(x)],
		["생략 곱셈", "4(x-1)^2", func(x: float) -> float: return 4.0 * (x - 1.0) * (x - 1.0)],
		["함수", "sin(x)+cos(2x)", func(x: float) -> float: return sin(x) + cos(2.0 * x)],
		["함수", "tan(0.5x)", func(x: float) -> float: return tan(0.5 * x)],
		["함수", "sqrt(x+10)", func(x: float) -> float: return sqrt(x + 10.0) if x + 10.0 >= 0.0 else NAN],
		["함수", "abs(x-3)-2", func(x: float) -> float: return absf(x - 3.0) - 2.0],
		["함수", "exp(-x^2/8)", func(x: float) -> float: return exp(-(x * x) / 8.0)],
		["함수", "log(x+11)", func(x: float) -> float: return log(x + 11.0)],
		["함수", "3.8exp(-(x-10)^2/12)", func(x: float) -> float: return 3.8 * exp(-((x - 10.0) * (x - 10.0)) / 12.0)],
		["함수", "1.5sin(0.5x)", func(x: float) -> float: return 1.5 * sin(0.5 * x)],
		["함수", "sqrt(abs(x))sin(x)", func(x: float) -> float: return sqrt(absf(x)) * sin(x)],
		["함수", "1/(x^2+1)", func(x: float) -> float: return 1.0 / (x * x + 1.0)],
		["상수", "pi", func(_x: float) -> float: return PI],
		["상수", "e^x/100", func(x: float) -> float: return pow(E, x) / 100.0],
		["상수", "2pi", func(_x: float) -> float: return 2.0 * PI],
		["상수", "e(x+1)", func(x: float) -> float: return E * (x + 1.0)],
		["상수", "x/e+pi^2", func(x: float) -> float: return x / E + PI * PI],
	]


func _m1() -> void:
	print("## M1 수식 정확도: x = %.1f..%.1f, 간격 %.2f" % [X_LOW, X_HIGH, X_STEP])
	var by_category: Dictionary = {}
	for case: Array in _cases():
		var parser: MathFormula = MathFormula.new()
		var compiled: bool = parser.compile(String(case[1]))
		var reference: Callable = case[2]
		var points: int = 0
		var matched: int = 0
		var nan_points: int = 0
		var max_error: float = 0.0
		var x: float = X_LOW
		while x <= X_HIGH + 0.0001:
			points += 1
			var got: float = parser.evaluate(x) if compiled else NAN
			var want: float = float(reference.call(x))
			if not is_finite(want) and not is_finite(got):
				matched += 1
				nan_points += 1
			elif is_finite(want) and is_finite(got):
				var error: float = absf(got - want)
				max_error = maxf(max_error, error)
				if error <= 1e-9 * maxf(1.0, absf(want)):
					matched += 1
			x += X_STEP
		print("M1 | %s | %s | compiled=%s | points=%d | match=%d | nan=%d | max_abs_error=%s" % [case[0], case[1], compiled, points, matched, nan_points, String.num_scientific(max_error)])
		var row: Array = by_category.get(case[0], [0, 0, 0, 0.0])
		row[0] += 1
		row[1] += points
		row[2] += matched
		row[3] = maxf(float(row[3]), max_error)
		by_category[case[0]] = row
	for category: String in by_category:
		var row: Array = by_category[category]
		print("M1 SUMMARY | %s | formulas=%d | points=%d | match=%d | max_abs_error=%s" % [category, row[0], row[1], row[2], String.num_scientific(float(row[3]))])


func _m2_reject() -> void:
	print("## M2 거부 / 받아들임")
	var inputs: Array[String] = ["", "   ", "()", "(x+1", "x+1)", "((x)", "x**2", "x+", "*x", "x^",
		"1..2", ".", "foo(x)", "sinx", "2pix", "x#2", "x,2", "sin()", "sin", "y=", "3x=2",
		# Accepted forms worth recording.
		"y=x", "+x", "--x", "x 2", "2 3", "X^2", "2×x−1"]
	for source: String in inputs:
		var parser: MathFormula = MathFormula.new()
		var ok: bool = parser.compile(source)
		var value: String = ("f(2)=%s" % parser.evaluate(2.0)) if ok else ""
		print("M2 | \"%s\" | accepted=%s | error=\"%s\" | %s" % [source, ok, parser.last_error, value])


func _m2_undefined() -> void:
	print("## M2 정의되지 않는 점")
	var points: Array = [["1/x", 0.0], ["1/x", 0.000001], ["1/x", 0.0001], ["sqrt(x)", -1.0], ["log(x)", 0.0], ["log(x)", -1.0],
		["x^0.5", -1.0], ["tan(x)", PI * 0.5], ["(-8)^(1/3)", 0.0], ["x%0", 1.0]]
	for point: Array in points:
		var parser: MathFormula = MathFormula.new()
		var ok: bool = parser.compile(String(point[0]))
		var y: float = parser.evaluate(float(point[1]))
		print("M2 NAN | %s | x=%s | compiled=%s | y=%s | is_nan=%s" % [point[0], point[1], ok, y, is_nan(y)])


## Terrain over x -2..2 (step 0.1, as in play): no collision segment may touch the
## undefined part (x <= 0 for sqrt/log, a span across 0 for 1/x).
func _m2_terrain() -> void:
	print("## M2 지형: x = -2..2, 표본 간격 0.1")
	for formula: String in ["1/x", "sqrt(x)", "log(x)", "tan(x*pi/2)"]:
		var graph: GraphPlatform = GRAPH_SCENE.instantiate() as GraphPlatform
		graph.x_min = -2.0
		graph.x_max = 2.0
		root.add_child(graph)
		graph.try_set_formula(formula)
		var body: StaticBody2D = graph.get_node("StaticBody2D") as StaticBody2D
		var segments: int = 0
		var bad: int = 0
		var lowest_x: float = INF
		for child: Node in body.get_children():
			if child.is_queued_for_deletion():
				continue
			var segment: SegmentShape2D = (child as CollisionShape2D).shape as SegmentShape2D
			segments += 1
			var a: float = segment.a.x / graph.pixels_per_unit
			var b: float = segment.b.x / graph.pixels_per_unit
			lowest_x = minf(lowest_x, minf(a, b))
			var crosses_zero: bool = minf(a, b) < -0.0001 and maxf(a, b) > 0.0001
			var touches_undefined: bool = (formula != "1/x" and formula != "tan(x*pi/2)" and minf(a, b) < (0.0 if formula == "sqrt(x)" else 0.0001)) or (formula == "1/x" and (crosses_zero or is_zero_approx(a) or is_zero_approx(b)))
			if formula == "tan(x*pi/2)":
				touches_undefined = (minf(a, b) < -1.0001 and maxf(a, b) > -0.9999) or (minf(a, b) < 0.9999 and maxf(a, b) > 1.0001)
			if touches_undefined:
				bad += 1
		print("M2 TERRAIN | %s | segments=%d | segments_on_undefined=%d | lowest_x=%.2f" % [formula, segments, bad, lowest_x])
		graph.queue_free()
		await process_frame


func _run() -> void:
	print("M COMMIT ", OS.get_environment("M_COMMIT"), " godot=", Engine.get_version_info()["string"])
	_m1()
	_m2_reject()
	_m2_undefined()
	await _m2_terrain()
	print("M1 M2 DONE")
	quit(0)
