extends RefCounted

const X_MIN: float = 0.0
const X_MAX: float = 28.0 # MP6 test grid, not a gameplay map boundary specification.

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
