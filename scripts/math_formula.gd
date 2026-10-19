class_name MathFormula
extends RefCounted


# ==========================================
# 토큰 종류
# ==========================================

const TOKEN_NUMBER: int = 0
const TOKEN_VARIABLE: int = 1
const TOKEN_CONSTANT: int = 2
const TOKEN_FUNCTION: int = 3
const TOKEN_OPERATOR: int = 4
const TOKEN_LPAREN: int = 5
const TOKEN_RPAREN: int = 6


class FormulaToken:
	var kind: int
	var text: String
	var number: float

	func _init(
		p_kind: int,
		p_text: String = "",
		p_number: float = 0.0
	) -> void:
		kind = p_kind
		text = p_text
		number = p_number


var rpn: Array = []

var last_error: String = ""

var source_formula: String = ""

# Tutorial free graph only (2026-10-11): extra functions. Puzzle / Adventure keep
# the base set, so their formulas and validation never change.
const EXTENDED_FUNCTIONS: Array[String] = ["ln", "log10", "asin", "acos", "atan", "floor", "ceil", "round", "sign", "cbrt", "sec", "csc", "cot"]
var allow_extended: bool = false


# ==========================================
# 수식 컴파일
# ==========================================

func compile(formula: String) -> bool:
	last_error = ""
	rpn.clear()

	var source: String = formula.strip_edges()

	if source.is_empty():
		last_error = "수식을 입력하세요."
		return false

	source = source.replace("×", "*")
	source = source.replace("÷", "/")
	source = source.replace("−", "-")
	source = source.replace("π", "pi")

	source = source.to_lower()

	# 실수로 y = 까지 입력해도 허용
	if source.begins_with("y="):
		source = source.substr(2)

	elif source.begins_with("y ="):
		source = source.substr(3)

	source = source.strip_edges()

	var tokens: Array = _tokenize(source)

	if tokens.is_empty():
		if last_error.is_empty():
			last_error = "수식을 해석할 수 없습니다."

		return false

	tokens = _insert_implicit_multiplication(tokens)

	var output: Array = _to_rpn(tokens)

	if output.is_empty():
		if last_error.is_empty():
			last_error = "수식이 완성되지 않았습니다." # R5-1: "()" alone gave an empty message.
		return false

	if not _validate_rpn(output):
		return false

	rpn = output
	source_formula = formula.strip_edges()

	return true


# ==========================================
# 특정 x에서 y 계산
# ==========================================

func evaluate(x_value: float) -> float:
	if rpn.is_empty():
		return NAN

	var stack: Array[float] = []

	for item in rpn:
		var token: FormulaToken = item as FormulaToken

		match token.kind:
			TOKEN_NUMBER:
				stack.append(token.number)

			TOKEN_VARIABLE:
				stack.append(x_value)

			TOKEN_CONSTANT:
				if token.text == "pi":
					stack.append(PI)

				elif token.text == "e":
					stack.append(exp(1.0))

				else:
					return NAN

			TOKEN_OPERATOR:
				if token.text == "u-":
					if stack.is_empty():
						return NAN

					var unary_value: float = stack.pop_back()
					stack.append(-unary_value)
					continue

				if token.text == "u+":
					if stack.is_empty():
						return NAN

					continue

				if stack.size() < 2:
					return NAN

				var b: float = stack.pop_back()
				var a: float = stack.pop_back()

				var result: float = _calculate_operator(
					token.text,
					a,
					b
				)

				if not is_finite(result):
					return NAN

				stack.append(result)

			TOKEN_FUNCTION:
				if stack.is_empty():
					return NAN

				var argument: float = stack.pop_back()

				var function_result: float = _calculate_function(
					token.text,
					argument
				)

				if not is_finite(function_result):
					return NAN

				stack.append(function_result)

	if stack.size() != 1:
		return NAN

	var final_result: float = stack[0]

	if not is_finite(final_result):
		return NAN

	return final_result


# ==========================================
# 문자열 → 토큰
# ==========================================

func _tokenize(source: String) -> Array:
	var result: Array = []

	var i: int = 0

	while i < source.length():
		var ch: String = source.substr(i, 1)

		# 공백
		if ch == " " or ch == "\t":
			i += 1
			continue


		# ==================================
		# 숫자
		# ==================================

		if _is_digit(ch) or ch == ".":
			var start: int = i
			var dot_count: int = 0

			while i < source.length():
				var number_ch: String = source.substr(i, 1)

				if _is_digit(number_ch):
					i += 1
					continue

				if number_ch == ".":
					dot_count += 1

					if dot_count > 1:
						last_error = "숫자에 소수점이 두 개 이상 있습니다."
						return []

					i += 1
					continue

				break

			var number_text: String = source.substr(
				start,
				i - start
			)

			if number_text == ".":
				last_error = "잘못된 숫자입니다."
				return []

			var number_value: float = float(number_text)

			result.append(
				FormulaToken.new(
					TOKEN_NUMBER,
					number_text,
					number_value
				)
			)

			continue


		# ==================================
		# 문자
		# ==================================

		if _is_letter(ch):
			var start: int = i

			while i < source.length():
				var letter_ch: String = source.substr(i, 1)

				if not _is_letter(letter_ch):
					break

				i += 1

			var identifier: String = source.substr(
				start,
				i - start
			)
			# "log10" is the one name with digits (extended set only); spaces or
			# tabs may sit before its "(" like any other function (Codex review T1).
			if allow_extended and identifier == "log" and source.substr(i, 2) == "10":
				var after: int = i + 2
				while source.substr(after, 1) in [" ", "\t"]:
					after += 1
				if source.substr(after, 1) == "(":
					identifier = "log10"
					i += 2

			if identifier == "x":
				result.append(
					FormulaToken.new(
						TOKEN_VARIABLE,
						"x"
					)
				)

			elif identifier == "pi" or identifier == "e":
				result.append(
					FormulaToken.new(
						TOKEN_CONSTANT,
						identifier
					)
				)

			elif _is_function(identifier):
				result.append(
					FormulaToken.new(
						TOKEN_FUNCTION,
						identifier
					)
				)

			else:
				last_error = (
					"알 수 없는 문자 또는 함수: "
					+ identifier
				)

				return []

			continue


		# ==================================
		# 연산자
		# ==================================

		if (
			ch == "+"
			or ch == "-"
			or ch == "*"
			or ch == "/"
			or ch == "%"
			or ch == "^"
		):
			result.append(
				FormulaToken.new(
					TOKEN_OPERATOR,
					ch
				)
			)

			i += 1
			continue


		# ==================================
		# 괄호
		# ==================================

		if ch == "(":
			result.append(
				FormulaToken.new(
					TOKEN_LPAREN,
					ch
				)
			)

			i += 1
			continue

		if ch == ")":
			result.append(
				FormulaToken.new(
					TOKEN_RPAREN,
					ch
				)
			)

			i += 1
			continue


		last_error = (
			"사용할 수 없는 문자: "
			+ ch
		)

		return []

	return result


# ==========================================
# 3x → 3*x
# 2sin(x) → 2*sin(x)
# (x+1)(x-1) → (x+1)*(x-1)
# ==========================================

func _insert_implicit_multiplication(
	tokens: Array
) -> Array:

	if tokens.size() <= 1:
		return tokens

	var result: Array = []

	for i in range(tokens.size()):
		var current: FormulaToken = (
			tokens[i] as FormulaToken
		)

		if not result.is_empty():
			var previous: FormulaToken = (
				result[result.size() - 1]
				as FormulaToken
			)

			if _needs_multiplication(
				previous,
				current
			):
				result.append(
					FormulaToken.new(
						TOKEN_OPERATOR,
						"*"
					)
				)

		result.append(current)

	return result


func _needs_multiplication(
	left: FormulaToken,
	right: FormulaToken
) -> bool:

	var left_is_value: bool = (
		left.kind == TOKEN_NUMBER
		or left.kind == TOKEN_VARIABLE
		or left.kind == TOKEN_CONSTANT
		or left.kind == TOKEN_RPAREN
	)

	var right_starts_value: bool = (
		right.kind == TOKEN_NUMBER
		or right.kind == TOKEN_VARIABLE
		or right.kind == TOKEN_CONSTANT
		or right.kind == TOKEN_FUNCTION
		or right.kind == TOKEN_LPAREN
	)

	return left_is_value and right_starts_value


# ==========================================
# 중위식 → RPN
# ==========================================

func _to_rpn(tokens: Array) -> Array:
	var output: Array = []

	var operators: Array = []

	var expect_operand: bool = true


	for item in tokens:
		var token: FormulaToken = item as FormulaToken


		if (
			token.kind == TOKEN_NUMBER
			or token.kind == TOKEN_VARIABLE
			or token.kind == TOKEN_CONSTANT
		):
			output.append(token)

			expect_operand = false
			continue


		if token.kind == TOKEN_FUNCTION:
			operators.append(token)

			expect_operand = true
			continue


		if token.kind == TOKEN_LPAREN:
			operators.append(token)

			expect_operand = true
			continue


		if token.kind == TOKEN_RPAREN:
			var found_left_parenthesis: bool = false

			while not operators.is_empty():
				var top: FormulaToken = (
					operators.pop_back()
					as FormulaToken
				)

				if top.kind == TOKEN_LPAREN:
					found_left_parenthesis = true
					break

				output.append(top)

			if not found_left_parenthesis:
				last_error = "괄호가 맞지 않습니다."
				return []

			if not operators.is_empty():
				var possible_function: FormulaToken = (
					operators[operators.size() - 1]
					as FormulaToken
				)

				if possible_function.kind == TOKEN_FUNCTION:
					output.append(
						operators.pop_back()
					)

			expect_operand = false
			continue


		if token.kind == TOKEN_OPERATOR:

			# ==============================
			# 단항 + / -
			# ==============================

			if expect_operand:
				if token.text == "-":
					operators.append(
						FormulaToken.new(
							TOKEN_OPERATOR,
							"u-"
						)
					)

					continue

				if token.text == "+":
					operators.append(
						FormulaToken.new(
							TOKEN_OPERATOR,
							"u+"
						)
					)

					continue

				last_error = (
					"연산자 위치가 올바르지 않습니다: "
					+ token.text
				)

				return []


			# ==============================
			# 일반 연산자
			# ==============================

			while not operators.is_empty():
				var top_operator: FormulaToken = (
					operators[operators.size() - 1]
					as FormulaToken
				)

				if top_operator.kind != TOKEN_OPERATOR:
					break

				var current_precedence: int = (
					_get_precedence(token.text)
				)

				var top_precedence: int = (
					_get_precedence(
						top_operator.text
					)
				)

				var right_associative: bool = (
					_is_right_associative(
						token.text
					)
				)

				var should_pop: bool = false

				if right_associative:
					should_pop = (
						top_precedence
						> current_precedence
					)

				else:
					should_pop = (
						top_precedence
						>= current_precedence
					)

				if not should_pop:
					break

				output.append(
					operators.pop_back()
				)

			operators.append(token)

			expect_operand = true
			continue


	while not operators.is_empty():
		var remaining: FormulaToken = (
			operators.pop_back()
			as FormulaToken
		)

		if (
			remaining.kind == TOKEN_LPAREN
			or remaining.kind == TOKEN_RPAREN
		):
			last_error = "괄호가 맞지 않습니다."
			return []

		output.append(remaining)

	return output


# ==========================================
# RPN 구조 검사
# ==========================================

func _validate_rpn(tokens: Array) -> bool:
	var value_count: int = 0

	for item in tokens:
		var token: FormulaToken = item as FormulaToken

		if (
			token.kind == TOKEN_NUMBER
			or token.kind == TOKEN_VARIABLE
			or token.kind == TOKEN_CONSTANT
		):
			value_count += 1
			continue

		if token.kind == TOKEN_FUNCTION:
			if value_count < 1:
				last_error = "함수의 값이 없습니다."
				return false

			continue

		if token.kind == TOKEN_OPERATOR:
			if (
				token.text == "u-"
				or token.text == "u+"
			):
				if value_count < 1:
					last_error = "수식이 완성되지 않았습니다."
					return false

				continue

			if value_count < 2:
				last_error = "수식이 완성되지 않았습니다."
				return false

			value_count -= 1

	if value_count != 1:
		last_error = "수식 구조가 올바르지 않습니다."
		return false

	return true


# ==========================================
# 연산
# ==========================================

func _calculate_operator(
	operator: String,
	a: float,
	b: float
) -> float:

	match operator:
		"+":
			return a + b

		"-":
			return a - b

		"*":
			return a * b

		"/":
			if is_zero_approx(b):
				return NAN

			return a / b

		"%":
			if is_zero_approx(b):
				return NAN

			return fmod(a, b)

		"^":
			return float(
				pow(a, b)
			)

	return NAN


# ==========================================
# 함수
# ==========================================

func _calculate_function(
	function_name: String,
	value: float
) -> float:

	match function_name:
		"sin":
			return sin(value)

		"cos":
			return cos(value)

		"tan":
			return tan(value)

		"sqrt":
			if value < 0.0:
				return NAN

			return sqrt(value)

		"abs":
			return absf(value)

		"exp":
			return exp(value)

		"log":
			if value <= 0.0:
				return NAN

			return log(value)

	if allow_extended:
		match function_name:
			"ln":
				return log(value) if value > 0.0 else NAN
			"log10":
				return log(value) / log(10.0) if value > 0.0 else NAN
			"asin":
				return asin(value) if absf(value) <= 1.0 else NAN
			"acos":
				return acos(value) if absf(value) <= 1.0 else NAN
			"atan":
				return atan(value)
			"floor":
				return floorf(value)
			"ceil":
				return ceilf(value)
			"round":
				return roundf(value)
			"sign":
				return signf(value)
			"cbrt":
				return signf(value) * pow(absf(value), 1.0 / 3.0)
			"sec":
				return 1.0 / cos(value)
			"csc":
				return 1.0 / sin(value)
			"cot":
				return cos(value) / sin(value)

	return NAN


# ==========================================
# 연산자 우선순위
# ==========================================

func _get_precedence(operator: String) -> int:
	match operator:
		"^":
			return 4

		"u-", "u+":
			return 3

		"*", "/", "%":
			return 2

		"+", "-":
			return 1

	return 0


func _is_right_associative(
	operator: String
) -> bool:
	return (
		operator == "^"
		or operator == "u-"
		or operator == "u+"
	)


# ==========================================
# 문자 검사
# ==========================================

func _is_digit(ch: String) -> bool:
	if ch.is_empty():
		return false

	var code: int = ch.unicode_at(0)

	return code >= 48 and code <= 57


func _is_letter(ch: String) -> bool:
	if ch.is_empty():
		return false

	var code: int = ch.unicode_at(0)

	return code >= 97 and code <= 122


func _is_function(name: String) -> bool:
	if allow_extended and name in EXTENDED_FUNCTIONS:
		return true
	return (
		name == "sin"
		or name == "cos"
		or name == "tan"
		or name == "sqrt"
		or name == "abs"
		or name == "exp"
		or name == "log"
	)
