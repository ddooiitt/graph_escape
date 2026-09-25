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
					stack.append(Term.new(
						"-(%s)" % argument.expression,
						"-(%s)" % argument.integral,
						argument.is_constant,
						-argument.constant_value,
						false
					))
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
	var output: String = stack[0].integral
	var check: MathFormula = MathFormula.new()
	if not check.compile(output):
		return _fail("적분 결과를 해석할 수 없습니다: " + check.last_error)
	return output


func _constant_term(text: String, value: float) -> Term:
	return Term.new(text, _product(text, "x"), true, value)


func _operator(operator: String, left: Term, right: Term) -> Term:
	var expression: String = "(%s)%s(%s)" % [left.expression, operator, right.expression]
	match operator:
		"+":
			return Term.new(expression, "(%s)+(%s)" % [left.integral, right.integral])
		"-":
			return Term.new(expression, "(%s)-(%s)" % [left.integral, right.integral])
		"*":
			if left.is_constant and right.is_constant:
				var value: float = left.constant_value * right.constant_value
				return _constant_term(_number(value), value)
			if left.is_constant:
				return Term.new(expression, _product(left.expression, right.integral))
			if right.is_constant:
				return Term.new(expression, _product(right.expression, left.integral))
		"/":
			if not right.is_constant or is_zero_approx(right.constant_value):
				return _unsupported_term()
			if left.is_constant:
				var value: float = left.constant_value / right.constant_value
				return _constant_term(_number(value), value)
			return Term.new(expression, "(%s)/(%s)" % [left.integral, right.expression])
		"^":
			if not left.is_x or not right.is_constant:
				return _unsupported_term()
			var power: float = right.constant_value
			if not is_finite(power) or is_equal_approx(power, -1.0) or power < -64.0 or power > 64.0:
				return _unsupported_term()
			var next_power: float = power + 1.0
			var numerator: String = "x" if is_equal_approx(next_power, 1.0) else "x^%s" % _number(next_power)
			return Term.new(expression, "(%s)/(%s)" % [numerator, _number(next_power)])
	return _unsupported_term()


func _function(function_name: String, argument: Term) -> Term:
	if not argument.is_x:
		return _unsupported_term()
	match function_name:
		"sin":
			return Term.new("sin(x)", "-cos(x)")
		"cos":
			return Term.new("cos(x)", "sin(x)")
		"exp":
			return Term.new("exp(x)", "exp(x)")
	return _unsupported_term()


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
	var text: String = "%.12f" % value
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
