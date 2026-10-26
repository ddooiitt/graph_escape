extends RefCounted
## T6-I2 (user 2026-10-27): tidy the text the Derivative / Integration Items
## produce, e.g. "(0.001)*((2)*((x)-(1)))" → "0.002(x-1)". Parses with
## MathFormula's RPN, folds number-only parts, gathers one number coefficient per
## product, drops ×1 / +0 / −(−a), prints only the brackets precedence needs and
## writes a coefficient straight before x, "(" or a function, the way a player
## types. No expanding, cancelling or like-term collecting.
## Safety: the tidy text must give the same value (and NaN at the same places) at
## 241 points x = -30..30 (every Graph x range in the game fits: widest -15..28),
## otherwise the original text is returned unchanged.

const CHECK_LOW: float = -30.0
const CHECK_STEP: float = 0.25
const CHECK_POINTS: int = 241
const ADD: int = 1
const MUL: int = 2
const NEG: int = 3
const POW: int = 4
const ATOM: int = 5


static func simplify(source: String) -> String:
	var parser: MathFormula = MathFormula.new()
	if source.is_empty() or not parser.compile(source):
		return source
	var tree: Variant = _build(parser.rpn)
	if tree == null:
		return source
	var tidy: String = _print(_simplify(tree))
	return tidy if tidy != source and _same(source, tidy) else source


# ---------------------------------------------------------------- tree

static func _num(value: float) -> Dictionary:
	return {"k": "num", "v": value}


static func _op(operator: String, left: Dictionary, right: Dictionary) -> Dictionary:
	return {"k": "op", "op": operator, "a": left, "b": right}


static func _build(rpn: Array) -> Variant:
	var stack: Array[Dictionary] = []
	for token: MathFormula.FormulaToken in rpn:
		match token.kind:
			MathFormula.TOKEN_NUMBER:
				stack.append(_num(token.number))
			MathFormula.TOKEN_VARIABLE:
				stack.append({"k": "x"})
			MathFormula.TOKEN_CONSTANT:
				stack.append({"k": "name", "name": token.text})
			MathFormula.TOKEN_FUNCTION:
				if stack.is_empty():
					return null
				stack.append({"k": "fn", "name": token.text, "a": stack.pop_back()})
			MathFormula.TOKEN_OPERATOR:
				if token.text == "u+":
					continue
				if token.text == "u-":
					if stack.is_empty():
						return null
					stack.append({"k": "neg", "a": stack.pop_back()})
					continue
				if stack.size() < 2:
					return null
				var right: Dictionary = stack.pop_back()
				var left: Dictionary = stack.pop_back()
				stack.append(_op(token.text, left, right))
	return stack[0] if stack.size() == 1 else null


static func _is_num(node: Dictionary, value: float = NAN) -> bool:
	return node["k"] == "num" and (is_nan(value) or float(node["v"]) == value)


# ---------------------------------------------------------------- rules

static func _simplify(node: Dictionary) -> Dictionary:
	match node["k"]:
		"neg":
			var inner: Dictionary = _simplify(node["a"])
			if _is_num(inner):
				return _num(-float(inner["v"]))
			if inner["k"] == "neg":
				return inner["a"]
			if inner["k"] == "op" and inner["op"] in ["*", "/"]:
				return _times([_num(-1.0), inner])
			return {"k": "neg", "a": inner}
		"fn":
			return {"k": "fn", "name": node["name"], "a": _simplify(node["a"])}
		"op":
			var left: Dictionary = _simplify(node["a"])
			var right: Dictionary = _simplify(node["b"])
			var operator: String = node["op"]
			if _is_num(left) and _is_num(right):
				var value: float = MathFormula.new()._calculate_operator(operator, float(left["v"]), float(right["v"]))
				if is_finite(value):
					return _num(value)
			match operator:
				"+", "-":
					return _sum(operator, left, right)
				"*":
					return _times([left, right])
				"/":
					if _is_num(right, 1.0):
						return left
					if _is_num(right) and not is_zero_approx(float(right["v"])):
						return _times([left, _op("/", _num(1.0), right)])
					return _op("/", left, right)
				"^":
					if _is_num(right, 1.0):
						return left
					return _op("^", left, right)
			return _op(operator, left, right)
	return node


## One product from simplified parts: number factors, signs and "/ number"
## become one coefficient; when that coefficient would be a long decimal
## (e.g. 0.001/3) the division by the number stays: "0.001(x-1)^3/3".
static func _times(parts: Array) -> Dictionary:
	var coefficient: Array[float] = [1.0]
	var divisor: Array[float] = [1.0]
	var factors: Array[Dictionary] = []
	for part: Dictionary in parts:
		_collect(part, coefficient, divisor, factors)
	# x and its powers first: "0.25x*exp(…)", not "0.25exp(…)x".
	var leading: Array[Dictionary] = []
	var others: Array[Dictionary] = []
	var below: Array[Dictionary] = [] # Non-number divisors: "0.1/cos(0.1x)^2".
	var queue: Array[Dictionary] = factors.duplicate()
	while not queue.is_empty():
		var factor: Dictionary = queue.pop_front()
		if factor["k"] == "op" and factor["op"] == "/":
			below.append(factor["b"]) # Number divisors were taken by _collect already.
			var above: Array[Dictionary] = []
			_collect(factor["a"], coefficient, divisor, above)
			queue.append_array(above)
		elif factor["k"] == "x" or (factor["k"] == "op" and factor["op"] == "^" and factor["a"]["k"] == "x"):
			leading.append(factor)
		else:
			others.append(factor)
	factors = leading.duplicate()
	factors.append_array(others)
	if divisor[0] < 0.0: # "(3-x)^3/(-3)" → "-(3-x)^3/3"
		coefficient[0] = -coefficient[0]
		divisor[0] = -divisor[0]
	var top: Dictionary
	if divisor[0] == 1.0 or _short(coefficient[0] / divisor[0]):
		top = _product(coefficient[0] / divisor[0], factors)
	else:
		top = _op("/", _product(coefficient[0], factors), _num(divisor[0]))
	if below.is_empty():
		return top
	return _op("/", top, _product(1.0, below))


## Gathers a product's number factors (and signs) into coefficient[0] and the
## numbers it is divided by into divisor[0].
static func _collect(node: Dictionary, coefficient: Array[float], divisor: Array[float], factors: Array[Dictionary]) -> void:
	if _is_num(node):
		coefficient[0] *= float(node["v"])
	elif node["k"] == "neg":
		coefficient[0] = -coefficient[0]
		_collect(node["a"], coefficient, divisor, factors)
	elif node["k"] == "op" and node["op"] == "*":
		_collect(node["a"], coefficient, divisor, factors)
		_collect(node["b"], coefficient, divisor, factors)
	elif node["k"] == "op" and node["op"] == "/" and _is_num(node["b"]) and not is_zero_approx(float(node["b"]["v"])):
		divisor[0] *= float(node["b"]["v"])
		_collect(node["a"], coefficient, divisor, factors)
	else:
		factors.append(node)


static func _product(coefficient: float, factors: Array[Dictionary]) -> Dictionary:
	if coefficient == 0.0:
		return _num(0.0)
	if factors.is_empty():
		return _num(coefficient)
	# The coefficient leads a left-to-right chain: ((c·f1)·f2)·f3.
	var plain: bool = coefficient == 1.0 or coefficient == -1.0
	var result: Dictionary = factors[0] if plain else _op("*", _num(coefficient), factors[0])
	for index: int in range(1, factors.size()):
		result = _op("*", result, factors[index])
	return {"k": "neg", "a": result} if coefficient == -1.0 else result


static func _sum(operator: String, left: Dictionary, right: Dictionary) -> Dictionary:
	if _is_num(right, 0.0):
		return left
	if _is_num(left, 0.0):
		return right if operator == "+" else _simplify({"k": "neg", "a": right})
	# a + (−b) → a − b, a − (−b) → a + b (also a negative number or coefficient).
	var flipped: Variant = _negated(right)
	if flipped != null:
		return _op("-" if operator == "+" else "+", left, flipped)
	return _op(operator, left, right)


static func _negated(node: Dictionary) -> Variant:
	if _is_num(node) and float(node["v"]) < 0.0:
		return _num(-float(node["v"]))
	if node["k"] == "neg":
		return node["a"]
	if node["k"] == "op" and node["op"] in ["*", "/"]:
		var coefficient: Array[float] = [1.0]
		var divisor: Array[float] = [1.0]
		var factors: Array[Dictionary] = []
		_collect(node, coefficient, divisor, factors)
		if coefficient[0] < 0.0:
			return _times([_num(-1.0), node])
	return null


# ---------------------------------------------------------------- printing

static func _precedence(node: Dictionary) -> int:
	match node["k"]:
		"num":
			return NEG if float(node["v"]) < 0.0 else ATOM
		"neg":
			return NEG
		"op":
			match node["op"]:
				"+", "-":
					return ADD
				"*", "/", "%":
					return MUL
				"^":
					return POW
	return ATOM


static func _wrap(node: Dictionary, needed: int) -> String:
	var text: String = _print(node)
	return "(%s)" % text if _precedence(node) < needed else text


static func _print(node: Dictionary) -> String:
	match node["k"]:
		"num":
			return _number(float(node["v"]))
		"x":
			return "x"
		"name":
			return String(node["name"])
		"fn":
			return "%s(%s)" % [node["name"], _print(node["a"])]
		"neg":
			# −(a·b) and −(a/b) read the same without brackets; sums need them.
			return "-" + _wrap(node["a"], MUL)
	var left: Dictionary = node["a"]
	var right: Dictionary = node["b"]
	match node["op"]:
		"+":
			return "%s+%s" % [_print(left), _wrap(right, MUL if _precedence(right) == NEG else ADD)]
		"-":
			return "%s-%s" % [_print(left), _wrap(right, MUL)]
		"*":
			var left_text: String = _wrap(left, MUL)
			var right_text: String = _wrap(right, NEG)
			var last: Dictionary = left # The factor printed just before the right one.
			while last["k"] == "op" and last["op"] == "*":
				last = last["b"]
			# "0.002(x-1)", "0.25x^2", "2sin(x)cos(x)", "(x+1)(x-1)": a number or a
			# closing bracket straight before x, a bracket or a function name, as a
			# player writes it. Never after a letter ("xsin" would be one name) or
			# after an exponent ("x^2(x+1)" reads like one power).
			var opens: bool = not right_text.is_empty() and (right_text[0] == "(" or (right_text.unicode_at(0) >= 97 and right_text.unicode_at(0) <= 122))
			if opens and (_is_num(left) or (left_text.ends_with(")") and not (last["k"] == "op" and last["op"] in ["/", "%", "^"]))):
				return left_text + right_text
			return "%s*%s" % [left_text, right_text]
		"/", "%":
			return "%s%s%s" % [_wrap(left, MUL), node["op"], _wrap(right, POW)]
		"^":
			return "%s^%s" % [_wrap(left, ATOM), _wrap(right, POW)]
	return "0"


## Shortest plain decimal (no exponent) that reads back as the same number.
static func _number(value: float) -> String:
	for decimals: int in range(0, 18):
		var text: String = String.num(value, decimals)
		if not text.contains("e") and absf(text.to_float() - value) <= 1e-12 * maxf(1.0, absf(value)):
			return "0" if text == "-0" else text
	var fixed: String = "%.20f" % value
	while fixed.ends_with("0"):
		fixed = fixed.left(-1)
	return fixed.trim_suffix(".")


static func _short(value: float) -> bool:
	var text: String = _number(value)
	return is_finite(value) and not text.contains("e") and text.length() <= 8


# ---------------------------------------------------------------- safety

static func _same(source: String, tidy: String) -> bool:
	var before: MathFormula = MathFormula.new()
	var after: MathFormula = MathFormula.new()
	if not before.compile(source) or not after.compile(tidy):
		return false
	for index: int in range(CHECK_POINTS):
		var x: float = CHECK_LOW + CHECK_STEP * float(index)
		var a: float = before.evaluate(x)
		var b: float = after.evaluate(x)
		if is_nan(a) != is_nan(b):
			return false
		if not is_nan(a) and absf(a - b) > 1e-9 * maxf(1.0, absf(a)):
			return false
	return true
