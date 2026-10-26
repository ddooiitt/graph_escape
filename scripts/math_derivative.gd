class_name MathDerivative
extends RefCounted

# Reuses MathFormula's RPN. No second lexer or numeric finite differences.
class Term:
	var expression: String
	var derivative: String
	var is_constant: bool
	var value: float

	func _init(text: String, slope: String, constant: bool = false, number: float = 0.0) -> void:
		expression = text
		derivative = slope
		is_constant = constant
		value = number

const SIMPLIFY: GDScript = preload("res://scripts/math_simplify.gd")

var last_error: String = ""


func differentiate(source: String) -> String:
	last_error = ""
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(source):
		last_error = parser.last_error
		return ""
	if parser.rpn.size() > 256:
		return _fail("미분할 수식이 너무 깁니다. 수식을 간단하게 정리하세요.")
	var stack: Array[Term] = []
	for token: MathFormula.FormulaToken in parser.rpn:
		match token.kind:
			MathFormula.TOKEN_NUMBER:
				stack.append(Term.new(token.text, "0", true, token.number))
			MathFormula.TOKEN_CONSTANT:
				var value: float = PI if token.text == "pi" else exp(1.0)
				stack.append(Term.new(token.text, "0", true, value))
			MathFormula.TOKEN_VARIABLE:
				stack.append(Term.new("x", "1"))
			MathFormula.TOKEN_FUNCTION:
				var argument: Term = stack.pop_back()
				var function_result: Term = _function(token.text, argument)
				if function_result == null:
					return ""
				stack.append(function_result)
			MathFormula.TOKEN_OPERATOR:
				if token.text == "u+":
					continue
				if token.text == "u-":
					var argument: Term = stack.pop_back()
					stack.append(Term.new(_negative(argument.expression), _negative(argument.derivative), argument.is_constant, -argument.value))
					continue
				var right: Term = stack.pop_back()
				var left: Term = stack.pop_back()
				var result: Term = _operator(token.text, left, right)
				if result == null:
					return ""
				stack.append(result)
		if not last_error.is_empty():
			return ""
		if not stack.is_empty() and stack.back().derivative.length() > 4096:
			return _fail("미분 결과가 너무 깁니다. 수식을 간단하게 정리하세요.")
	var output: String = SIMPLIFY.simplify(stack[0].derivative) # T6-I2: player-style text.
	var check: MathFormula = MathFormula.new()
	if not check.compile(output):
		return _fail("미분 결과를 해석할 수 없습니다: " + check.last_error)
	return output


func _operator(operator: String, left: Term, right: Term) -> Term:
	if operator == "%":
		_fail("나머지(%)를 포함한 식은 아직 미분할 수 없습니다.")
		return null
	if operator == "/" and (not right.is_constant or right.value == 0.0):
		_fail("나눗셈 미분은 0이 아닌 상수로 나누는 식만 지원합니다.")
		return null
	if left.is_constant and right.is_constant:
		var engine: MathFormula = MathFormula.new()
		var value: float = engine._calculate_operator(operator, left.value, right.value)
		if not is_finite(value):
			_fail("계산할 수 없는 상수가 포함되어 있습니다.")
			return null
		return Term.new(_number(value), "0", true, value)
	var expression: String = "(%s)%s(%s)" % [left.expression, operator, right.expression]
	var slope: String = ""
	match operator:
		"+":
			slope = _sum(left.derivative, right.derivative)
		"-":
			slope = _sum(left.derivative, _negative(right.derivative))
		"*":
			slope = _sum(_product(left.derivative, right.expression), _product(left.expression, right.derivative))
		"/":
			slope = "0" if left.derivative == "0" else "(%s)/(%s)" % [left.derivative, right.expression]
		"^":
			# T6-I1 (user 2026-10-27): any constant exponent from -64 to 64, not only
			# whole numbers; a negative base with a fractional power stays NaN as before.
			if not right.is_constant or not is_finite(right.value) or right.value < -64.0 or right.value > 64.0:
				_fail("거듭제곱 미분은 -64~64의 상수 지수만 지원합니다. e^x는 exp(x)를 사용하세요.")
				return null
			if right.value == 0.0:
				return Term.new("1", "0", true, 1.0)
			if right.value == 1.0:
				return left
			var power: String = left.expression if right.value == 2.0 else "(%s)^(%s)" % [left.expression, _number(right.value - 1.0)]
			slope = _product(_product(_number(right.value), power), left.derivative)
		_:
			_fail("지원하지 않는 미분 연산자: " + operator)
			return null
	return Term.new(expression, slope)


func _function(function_name: String, argument: Term) -> Term:
	if function_name not in ["sin", "cos", "exp", "tan", "log", "sqrt", "abs"]:
		_fail("%s 함수의 미분은 아직 지원하지 않습니다." % function_name)
		return null
	var expression: String = "%s(%s)" % [function_name, argument.expression]
	if argument.is_constant:
		var engine: MathFormula = MathFormula.new()
		var value: float = engine._calculate_function(function_name, argument.value)
		if not is_finite(value):
			_fail("함수의 상수 값을 계산할 수 없습니다.")
			return null
		return Term.new(expression, "0", true, value)
	var outer_slope: String = ""
	match function_name:
		"sin":
			outer_slope = "cos(%s)" % argument.expression
		"cos":
			outer_slope = "-sin(%s)" % argument.expression
		"exp":
			outer_slope = expression
		"tan":
			outer_slope = "1/(cos(%s)^2)" % argument.expression
		"log":
			outer_slope = "1/(%s)" % argument.expression
		"sqrt":
			outer_slope = "1/(2*sqrt(%s))" % argument.expression
		"abs":
			# T6-I1: |f|' = f/|f| * f' (undefined where f = 0, like the corner itself).
			outer_slope = "(%s)/abs(%s)" % [argument.expression, argument.expression]
	return Term.new(expression, _product(outer_slope, argument.derivative))


func _sum(left: String, right: String) -> String:
	if left == "0":
		return right
	if right == "0":
		return left
	if left.is_valid_float() and right.is_valid_float():
		return _number(left.to_float() + right.to_float())
	return "(%s)+(%s)" % [left, right]


func _product(left: String, right: String) -> String:
	if left == "0" or right == "0":
		return "0"
	if left == "1":
		return right
	if right == "1":
		return left
	if left.is_valid_float() and right.is_valid_float():
		return _number(left.to_float() * right.to_float())
	return "(%s)*(%s)" % [left, right]


func _negative(value: String) -> String:
	if value == "0":
		return "0"
	if value.is_valid_float():
		return _number(-value.to_float())
	return "-(%s)" % value


func _number(value: float) -> String:
	# MathFormula deliberately accepts ordinary decimals, not scientific notation.
	if not is_finite(value):
		_fail("미분 계수가 계산 가능한 범위를 넘었습니다.")
		return "0"
	var text: String = "%.32f" % value
	if value != 0.0 and absf((text.to_float() - value) / value) > 0.000000000001:
		_fail("미분 계수가 너무 작아 정확히 표현할 수 없습니다.")
		return "0"
	while text.ends_with("0"):
		text = text.left(-1)
	text = text.trim_suffix(".")
	return "0" if text == "-0" else text


func _fail(message: String) -> String:
	last_error = message
	return ""
