extends SceneTree
## T6-I3 (user 2026-10-27): Derivative / Integration Item results.
## Equivalence by numbers, not by text: d/dx of the source (central difference)
## must match the derivative result, and d/dx of the integral result must match
## the source, at x = -10..10 (step 0.25) wherever both sides are defined and the
## source is smooth there. Also: the simplifier keeps every value (NaN at the same
## places within x = -30..30), writes the player's style for the reported case, and the documented
## exclusions are still refused. `--print` lists every result.

const SIMPLIFY: GDScript = preload("res://scripts/math_simplify.gd")
const STEP: float = 0.25
const H: float = 0.0001

var failures: Array[String] = []
var printing: bool = false


func _init() -> void:
	_run.call_deferred()


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)


func _slope(parser: MathFormula, x: float) -> float:
	var a: float = parser.evaluate(x - H)
	var b: float = parser.evaluate(x + H)
	var c: float = parser.evaluate(x)
	if is_nan(a) or is_nan(b) or is_nan(c):
		return NAN
	# Skip kinks / poles: the two one-sided slopes must agree.
	var left: float = (c - a) / H
	var right: float = (b - c) / H
	if absf(left - right) > 0.01 * maxf(1.0, absf(left)) + 0.01:
		return NAN
	return (b - a) / (2.0 * H)


## Compares d/dx(f) with g; returns how many points were compared.
func _matches(f: MathFormula, g: MathFormula, label: String) -> int:
	var compared: int = 0
	var x: float = -10.0
	while x <= 10.0001:
		var want: float = _slope(f, x)
		var got: float = g.evaluate(x)
		if not is_nan(want) and not is_nan(got) and absf(want) < 1e6:
			compared += 1
			if absf(want - got) > 0.001 * maxf(1.0, absf(want)):
				_check(false, "%s at x=%.2f: want %.6f got %.6f" % [label, x, want, got])
				return compared
		x += STEP
	return compared


func _derivative(source: String) -> void:
	var result: String = MathDerivative.new().differentiate(source)
	var f: MathFormula = MathFormula.new()
	var g: MathFormula = MathFormula.new()
	_check(not result.is_empty() and f.compile(source) and g.compile(result), "d/dx %s gives a formula (%s)" % [source, result])
	if not result.is_empty():
		var compared: int = _matches(f, g, "d/dx " + source + " = " + result)
		_check(compared >= 20, "d/dx %s compared at %d points" % [source, compared])
		if printing:
			print("D | %s | %s | points=%d" % [source, result, compared])


func _integral(source: String) -> void:
	var result: String = MathIntegration.new().integrate(source)
	var f: MathFormula = MathFormula.new()
	var g: MathFormula = MathFormula.new()
	_check(not result.is_empty() and f.compile(source) and g.compile(result), "∫ %s gives a formula (%s)" % [source, result])
	if not result.is_empty():
		var compared: int = _matches(g, f, "∫ " + source + " = " + result)
		_check(compared >= 20, "∫ %s compared at %d points" % [source, compared])
		if printing:
			print("I | %s | %s | points=%d" % [source, result, compared])


func _run() -> void:
	printing = "--print" in OS.get_cmdline_user_args()
	# Derivatives: old scope + T6-I1 (abs, fractional / negative powers).
	for source: String in ["0.001(x-1)^2", "3x^2-2x+1", "sin(2x)", "cos(x)^2", "exp(-x^2/8)", "x*sin(x)",
		"sqrt(x+11)", "log(x+11)", "tan(0.1x)", "2(x+1)(x-3)", "(0.5x+1)^3", "-x^2+4",
		"abs(x)", "abs(x-2)+abs(x+3)", "abs(sin(x))", "x^0.5", "(x+11)^1.5", "x^-2", "(2x+1)^-1",
		"4(x-1)^2/3", "1.5sin(0.5x)+2", "x^3/3-x"]:
		_derivative(source)
	# Integrals: old scope + T6-I1 ((ax+b)^n, sqrt(ax+b)).
	for source: String in ["0.001(x-1)^2", "3x^2-2x+1", "sin(2x)", "cos(0.5x+1)", "exp(-0.2x)", "0.5",
		"(x-1)^2", "(2x+1)^3", "(0.5x-3)^4", "(x+11)^0.5", "(x+11)^-2", "(3-x)^2", "4(x+2)^2-1",
		"sqrt(x+11)", "sqrt(2x+21)", "2sqrt(0.5x+6)", "x^-2", "x^0.5", "1.5sin(0.5x)", "0.04x^2-1.05"]:
		_integral(source)
	# The reported case reads like a player's formula.
	_check(MathDerivative.new().differentiate("0.001(x-1)^2") == "0.002(x-1)", "d/dx 0.001(x-1)^2 = 0.002(x-1) (%s)" % MathDerivative.new().differentiate("0.001(x-1)^2"))
	_check(MathIntegration.new().integrate("0.001(x-1)^2") == "0.001(x-1)^3/3", "∫ 0.001(x-1)^2 = 0.001(x-1)^3/3 (%s)" % MathIntegration.new().integrate("0.001(x-1)^2"))
	# Simplifier on its own: player style, and never a different function.
	var tidy: Dictionary = {
		"(0.001)*((2)*((x)-(1)))": "0.002(x-1)", "(1)*(x)+(0)": "x", "-(-(x))": "x", "((2)*(x))*(3)": "6x",
		"(0.25)*((x)^(2))": "0.25x^2", "((2)*(sin(x)))*(cos(x))": "2sin(x)cos(x)", "(x)-(-(3))": "x+3",
		"(x)+(-(2)*(x))": "x-2x", "((x)^(3))/(3)": "x^3/3", "(2)^(3)+x": "8+x",
		"((0.5)*((x)^(-0.5)))*(sin(x))": "0.5x^(-0.5)*sin(x)", # Review R5: never "…^(-0.5)sin(x)".
	}
	for source: String in tidy:
		_check(SIMPLIFY.simplify(source) == tidy[source], "simplify %s = %s (%s)" % [source, tidy[source], SIMPLIFY.simplify(source)])
	for source: String in ["1/x", "sqrt(x)-sqrt(x)", "log(x)*0+1", "x^0", "(x-1)^2/(x-1)", "0.0*(1/(x+20))", "0*sqrt(x-12)+1"]:
		var result: String = SIMPLIFY.simplify(source)
		var before: MathFormula = MathFormula.new()
		var after: MathFormula = MathFormula.new()
		before.compile(source)
		after.compile(result)
		var same: bool = true
		var x: float = -30.0
		while x <= 30.0001:
			same = same and is_nan(before.evaluate(x)) == is_nan(after.evaluate(x))
			x += STEP
		_check(same, "simplify keeps NaN places: %s → %s" % [source, result])
	# Still out of scope (T6 exclusions).
	for source: String in ["x/(x+1)", "x^x", "2^x"]:
		_check(MathDerivative.new().differentiate(source).is_empty(), "d/dx %s stays unsupported" % source)
	for source: String in ["x*x", "log(x+11)", "abs(x)", "tan(x)", "(x^2+1)^2", "sqrt(x^2+1)", "(x-1)^-1", "(0.00001x+1)^-0.5"]:
		_check(MathIntegration.new().integrate(source).is_empty(), "∫ %s stays unsupported" % source)
	if failures.is_empty():
		print("MATH ITEM VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
