class_name MathIntegration
extends RefCounted

# Deliberately small symbolic integrator for the Integration Item.
# It reuses MathFormula's lexer/RPN and rejects expressions outside the documented scope.
class Term:
	var expression: String
	var integral: String
	var is_constant: bool
	var constant_value: float
	var is_x: bool
	var is_affine: bool
	var affine_a: float = 0.0
	var affine_b: float = 0.0

	func _init(
		text: String,
		anti_derivative: String,
		constant: bool = false,
		number: float = 0.0,
		variable_x: bool = false
	) -> void:
		expression = text
		integral = anti_derivative
		is_constant = constant
		constant_value = number
		is_x = variable_x
		is_affine = constant or variable_x
		affine_a = 1.0 if variable_x else 0.0
		affine_b = number if constant else 0.0


const SIMPLIFY: GDScript = preload("res://scripts/math_simplify.gd")

var last_error: String = ""


func integrate(source: String) -> String:
	last_error = ""
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(source):
		return _fail(parser.last_error)
	if parser.rpn.size() > 256:
		return _unsupported()

	var stack: Array[Term] = []
	for token: MathFormula.FormulaToken in parser.rpn:
		match token.kind:
			MathFormula.TOKEN_NUMBER:
				stack.append(_constant_term(token.text, token.number))
			MathFormula.TOKEN_CONSTANT:
				var value: float = PI if token.text == "pi" else exp(1.0)
				stack.append(_constant_term(token.text, value))
			MathFormula.TOKEN_VARIABLE:
				stack.append(Term.new("x", "(x^2)/2", false, 0.0, true))
			MathFormula.TOKEN_FUNCTION:
				if stack.is_empty():
					return _unsupported()
				var argument: Term = stack.pop_back()
				var function_term: Term = _function(token.text, argument)
				if function_term == null:
					return ""
				stack.append(function_term)
			MathFormula.TOKEN_OPERATOR:
				if token.text == "u+":
					continue
				if token.text == "u-":
					if stack.is_empty():
						return _unsupported()
					var argument: Term = stack.pop_back()
					var negative: Term = Term.new(
						"-(%s)" % argument.expression,
						"-(%s)" % argument.integral,
						argument.is_constant,
						-argument.constant_value,
						false
					)
					stack.append(_affine(negative, argument.is_affine, -argument.affine_a, -argument.affine_b))
					continue
				if stack.size() < 2:
					return _unsupported()
				var right: Term = stack.pop_back()
				var left: Term = stack.pop_back()
				var result: Term = _operator(token.text, left, right)
				if result == null:
					return ""
				stack.append(result)

		if not last_error.is_empty():
			return ""
		if not stack.is_empty() and stack.back().integral.length() > 4096:
			return _unsupported()

	if stack.size() != 1:
		return _unsupported()
	var output: String = SIMPLIFY.simplify(stack[0].integral) # T6-I2: player-style text.
	var check: MathFormula = MathFormula.new()
	if not check.compile(output):
		return _fail("적분 결과를 해석할 수 없습니다: " + check.last_error)
	return output


func _constant_term(text: String, value: float) -> Term:
	return Term.new(text, _product(text, "x"), true, value)


func _operator(operator: String, left: Term, right: Term) -> Term:
	var expression: String = "(%s)%s(%s)" % [left.expression, operator, right.expression]
	if left.is_constant and right.is_constant and operator in ["+", "-", "*", "/", "^"]:
		var engine: MathFormula = MathFormula.new()
		var value: float = engine._calculate_operator(operator, left.constant_value, right.constant_value)
		if not is_finite(value): return _unsupported_term()
		return _constant_term(_number(value), value)
	match operator:
		"+":
			return _affine(Term.new(expression, "(%s)+(%s)" % [left.integral, right.integral]), left.is_affine and right.is_affine, left.affine_a + right.affine_a, left.affine_b + right.affine_b)
		"-":
			return _affine(Term.new(expression, "(%s)-(%s)" % [left.integral, right.integral]), left.is_affine and right.is_affine, left.affine_a - right.affine_a, left.affine_b - right.affine_b)
		"*":
			if left.is_constant and right.is_constant:
				var value: float = left.constant_value * right.constant_value
				return _constant_term(_number(value), value)
			if left.is_constant:
				return _affine(Term.new(expression, _product(left.expression, right.integral)), right.is_affine, left.constant_value * right.affine_a, left.constant_value * right.affine_b)
			if right.is_constant:
				return _affine(Term.new(expression, _product(right.expression, left.integral)), left.is_affine, right.constant_value * left.affine_a, right.constant_value * left.affine_b)
		"/":
			if not right.is_constant or is_zero_approx(right.constant_value):
				return _unsupported_term()
			if left.is_constant:
				var value: float = left.constant_value / right.constant_value
				return _constant_term(_number(value), value)
			return _affine(Term.new(expression, "(%s)/(%s)" % [left.integral, right.expression]), left.is_affine, left.affine_a / right.constant_value, left.affine_b / right.constant_value)
		"^":
			# T6-I1 (user 2026-10-27): any linear base ax+b (a ≠ 0), not only x:
			# ∫(ax+b)^n = (ax+b)^(n+1) / (a(n+1)), n ≠ −1.
			if not left.is_affine or is_zero_approx(left.affine_a) or not right.is_constant:
				return _unsupported_term()
			var power: float = right.constant_value
			if not is_finite(power) or is_equal_approx(power, -1.0) or power < -64.0 or power > 64.0:
				return _unsupported_term()
			if power == 0.0: return _constant_term("1", 1.0)
			if power == 1.0: return left
			var next_power: float = power + 1.0
			if is_zero_approx(left.affine_a * next_power):
				return _unsupported_term() # MathFormula reads that divisor as 0: NaN everywhere.
			if left.is_x:
				var numerator: String = "x" if next_power == 1.0 else "x^%s" % _number(next_power)
				return Term.new(expression, "(%s)/(%s)" % [numerator, _number(next_power)])
			return Term.new(expression, "((%s)^(%s))/(%s)" % [left.expression, _number(next_power), _number(left.affine_a * next_power)])
	return _unsupported_term()


func _function(function_name: String, argument: Term) -> Term:
	# Match MathFormula's division safety threshold; never emit an unusable denominator.
	if not argument.is_affine or is_zero_approx(argument.affine_a) or function_name not in ["sin", "cos", "exp", "sqrt"]:
		return _unsupported_term()
	var inner: String = argument.expression
	var expression: String = "%s(%s)" % [function_name, inner]
	var integral: String = ""
	match function_name:
		"sin":
			integral = "-cos(%s)" % inner
		"cos":
			integral = "sin(%s)" % inner
		"exp":
			integral = expression
		"sqrt":
			# T6-I1: ∫sqrt(ax+b) = (ax+b)^1.5 / (1.5a); NaN below 0 like sqrt.
			integral = "((%s)^1.5)/1.5" % inner
	if argument.affine_a != 1.0:
		integral = "(%s)/(%s)" % [integral, _number(argument.affine_a)]
	return Term.new(expression, integral)


func _affine(term: Term, enabled: bool, a: float, b: float) -> Term:
	term.is_affine = enabled and is_finite(a) and is_finite(b)
	term.affine_a = a
	term.affine_b = b
	return term


func _product(left: String, right: String) -> String:
	if left == "0" or right == "0":
		return "0"
	if left == "1":
		return right
	if right == "1":
		return left
	return "(%s)*(%s)" % [left, right]


func _number(value: float) -> String:
	if not is_finite(value):
		_fail("적분 계수가 계산 가능한 범위를 넘었습니다.")
		return "0"
	var text: String = "%.32f" % value
	if value != 0.0 and absf((text.to_float() - value) / value) > 0.000000000001:
		_fail("적분 계수가 너무 작아 정확히 표현할 수 없습니다.")
		return "0"
	while text.ends_with("0"):
		text = text.left(-1)
	text = text.trim_suffix(".")
	return "0" if text == "-0" else text


func _unsupported_term() -> Term:
	_unsupported()
	return null


func _unsupported() -> String:
	return _fail("현재 적분 아이템이 지원하지 않는 수식입니다.")


func _fail(message: String) -> String:
	last_error = message
	return ""
