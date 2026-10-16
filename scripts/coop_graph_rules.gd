extends RefCounted
## Multiplayer puzzle rules (MPZ-0, 2026-10-16), shared by Host validation and
## the Client's display. Each player owns up to `max_graphs` Graphs per Stage;
## only its owner stands on a Graph (user decision). A Stage's limits come from
## its scene (`rules()` below), registered identically by both peers.

const STAGE_COUNT: int = 1 # MPZ-0: a temporary Stage 1; MPZ-1/2 bring six.
const ITEM_KINDS: Array[String] = ["differentiate", "integrate", "gravity"]
const GRAVITY_DIRECTIONS: Array[Vector2] = [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]
const MAX_GRAPHS: int = 3 # Per player, the most any Stage allows.
# Physics layer of each player's own Graphs (bodies: terrain 1 + their own).
const GRAPH_LAYERS: Dictionary = {1: 128, 2: 256}

static func stage_path(stage: int) -> String:
	return "res://scenes/coop_stage_%d.tscn" % stage

static func valid_stage(stage: int) -> bool:
	return stage >= 1 and stage <= STAGE_COUNT

## The Stage limits both peers validate against.
static func rules(max_graphs: int, x_min: float, x_max: float) -> Dictionary:
	return {"max_graphs": clampi(max_graphs, 1, MAX_GRAPHS), "x_min": x_min, "x_max": x_max}

## Stable Graph ID: owner slot + index among its owner's Graphs.
static func graph_id(owner: int, index: int) -> String:
	return "%d:%d" % [owner, index]

static func graph_owner(id: String) -> int:
	var parts: PackedStringArray = id.split(":")
	if parts.size() != 2 or not parts[0].is_valid_int() or not parts[1].is_valid_int():
		return 0
	var owner: int = parts[0].to_int()
	var index: int = parts[1].to_int()
	return owner if owner in [1, 2] and index >= 0 and index < MAX_GRAPHS else 0

static func graph_index(id: String) -> int:
	return id.get_slice(":", 1).to_int() if graph_owner(id) != 0 else -1

## Shared derivative/integral transform of one Graph (its Domain stays). The Host
## result is authoritative; the Client uses it only for its own preview text.
static func item_result(item: String, base: Dictionary, constant: float, limits: Dictionary) -> Dictionary:
	var formula: String = ""
	var error: String = ""
	var base_formula: String = String(base.get("formula", ""))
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
		return {"formula": "", "error": "지원하지 않는 아이템"}
	if formula.is_empty():
		return {"formula": "", "error": "지원하지 않는 수식" if error.is_empty() else error}
	var entry: Dictionary = base.duplicate()
	entry["formula"] = formula
	var check: String = validate_graph(entry, limits)
	if not check.is_empty():
		return {"formula": "", "error": check}
	return {"formula": formula, "error": ""}

static func format_constant(value: float) -> String:
	var text: String = "%.6f" % value
	while text.ends_with("0"):
		text = text.left(-1)
	text = text.trim_suffix(".")
	return "0" if text == "-0" else text

static func initial(slot: int) -> Dictionary:
	return {"owner": slot, "graphs": [], "revision": 0, "ready": false}

## One Graph entry {formula, domain, min, max}: "" when valid, else the reason.
static func validate_graph(entry: Variant, limits: Dictionary) -> String:
	if not entry is Dictionary or not entry.get("formula") is String or not entry.get("domain") is bool:
		return "그래프 정보가 올바르지 않습니다."
	for field: String in ["min", "max"]:
		if not entry.get(field) is float and not entry.get(field) is int or not is_finite(float(entry[field])):
			return "x 범위는 숫자여야 합니다."
	var formula: String = String(entry["formula"]).strip_edges()
	if formula.is_empty() or formula.length() > 4096:
		return "수식은 1~4096자입니다."
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(formula):
		return parser.last_error
	if entry["domain"]:
		var low: float = float(entry["min"])
		var high: float = float(entry["max"])
		if low >= high or low < float(limits.get("x_min", 0.0)) or high > float(limits.get("x_max", 0.0)):
			return "x 범위는 %s ~ %s 안에서 최소 < 최대여야 합니다." % [limits.get("x_min"), limits.get("x_max")]
	return ""

static func clean_graph(entry: Dictionary) -> Dictionary:
	return {"formula": String(entry["formula"]).strip_edges(), "domain": bool(entry["domain"]), "min": float(entry["min"]), "max": float(entry["max"])}

static func valid_state(state: Variant, slot: int, limits: Dictionary) -> bool:
	if not state is Dictionary or not (state.get("owner") is int or state.get("owner") is float) or int(state["owner"]) != slot:
		return false
	if not state.get("revision") is float and not state.get("revision") is int or float(state["revision"]) != floorf(float(state["revision"])) or int(state["revision"]) < 0:
		return false
	if not state.get("ready") is bool or not state.get("graphs") is Array or (state["graphs"] as Array).size() > int(limits.get("max_graphs", 0)):
		return false
	for entry: Variant in state["graphs"]:
		if not validate_graph(entry, limits).is_empty():
			return false
	# Ready needs at least one Graph.
	return not state["ready"] or not (state["graphs"] as Array).is_empty()
