extends RefCounted

const X_MIN: float = 0.0
const X_MAX: float = 28.0 # MP6 test grid, not a gameplay map boundary specification.
# Co-op Stages share the same cross ownership ranges; each Stage is its own Scene.
const STAGE_COUNT: int = 2
const ITEM_KINDS: Array[String] = ["differentiate", "integrate", "gravity"]
const GRAVITY_DIRECTIONS: Array[Vector2] = [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]

static func stage_path(stage: int) -> String:
	return "res://scenes/coop_stage_%d.tscn" % stage

static func valid_stage(stage: int) -> bool:
	return stage >= 1 and stage <= STAGE_COUNT

## Stable Item target ID: owner slot + per-owner Graph index (one Graph each now).
static func graph_id(owner: int, index: int = 0) -> String:
	return "%d:%d" % [owner, index]

static func graph_owner(id: String) -> int:
	var parts: PackedStringArray = id.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or parts[1] != "0":
		return 0
	var owner: int = parts[0].to_int()
	return owner if owner in [1, 2] else 0

## Shared derivative/integral transform. The Host result is authoritative; the
## Client uses the same function only for its local preview text and buttons.
static func item_result(item: String, base_formula: String, owner: int, constant: float) -> Dictionary:
	var formula: String = ""
	var error: String = ""
	if item == "differentiate":
		var derivative: MathDerivative = MathDerivative.new()
		formula = derivative.differentiate(base_formula)
		error = derivative.last_error
	elif item == "integrate":
		if not is_finite(constant):
			return {"formula": "", "error": "C는 유한한 숫자여야 합니다."}
		var integration: MathIntegration = MathIntegration.new()
		formula = integration.integrate(base_formula)
		error = integration.last_error
		if not formula.is_empty() and not is_zero_approx(constant):
			formula = "(%s)+(%s)" % [formula, format_constant(constant)]
	else:
		return {"formula": "", "error": "지원하지 않는 Item"}
	if formula.is_empty():
		return {"formula": "", "error": "지원하지 않는 수식" if error.is_empty() else error}
	var check: String = validate(formula, true, minimum(owner), maximum(owner))
	if not check.is_empty():
		return {"formula": "", "error": check}
	return {"formula": formula, "error": ""}

static func format_constant(value: float) -> String:
	var text: String = "%.6f" % value
	while text.ends_with("0"):
		text = text.left(-1)
	text = text.trim_suffix(".")
	return "0" if text == "-0" else text

static func minimum(slot: int) -> float:
	return 14.0 if slot == 1 else 0.0

static func maximum(slot: int) -> float:
	return 28.0 if slot == 1 else 14.0

static func initial(slot: int) -> Dictionary:
	return {"owner": slot, "formula": "", "domain": true, "min": minimum(slot), "max": maximum(slot), "revision": 0, "valid": false, "ready": false}

static func validate_stage1(slot: int, formula: String, domain: bool, lower: float, upper: float) -> String:
	if slot not in [1, 2] or not domain or lower != minimum(slot) or upper != maximum(slot):
		return "Stage 1 X RANGE는 담당 영역에 고정됩니다."
	return validate(formula, domain, lower, upper)

static func validate(formula: String, domain: bool, minimum: float, maximum: float) -> String:
	if formula.strip_edges().is_empty() or formula.length() > 4096:
		return "수식은 1~4096자입니다."
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(formula):
		return parser.last_error
	var graph: GraphPlatform = GraphPlatform.new()
	graph.x_min = X_MIN
	graph.x_max = X_MAX
	var valid: bool = graph.set_domain(domain, minimum, maximum)
	graph.free()
	return "" if valid else "Domain은 Stage 범위 안에서 min < max여야 합니다."

static func valid_state(state: Dictionary, slot: int) -> bool:
	if not state.get("owner") is int and not state.get("owner") is float:
		return false
	if state.get("owner") != slot or not state.get("revision") is float and not state.get("revision") is int:
		return false
	if float(state["revision"]) != floorf(float(state["revision"])) or int(state["revision"]) < 0:
		return false
	for flag: String in ["domain", "valid", "ready"]:
		if not state.get(flag) is bool:
			return false
	if not state.get("formula") is String or not state.get("min") is float and not state.get("min") is int or not state.get("max") is float and not state.get("max") is int:
		return false
	if not is_finite(float(state["min"])) or not is_finite(float(state["max"])):
		return false
	if not state["domain"] or state["min"] != minimum(slot) or state["max"] != maximum(slot):
		return false
	if not state["valid"]:
		return not state["ready"] and state["formula"].is_empty() and state["revision"] == 0
	return state["revision"] > 0 and validate_stage1(slot, state["formula"], state["domain"], float(state["min"]), float(state["max"])).is_empty()
