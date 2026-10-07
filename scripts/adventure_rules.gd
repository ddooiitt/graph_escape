extends RefCounted
## Multiplayer Adventure data model: World > Stage > checkpoint zone.
## Pure data/static helpers shared by both peers; no network or scene state.

# Every zone (1-1 … x-3) shares one fixed World size (user decision 2026-10-07:
# twice the width of Co-op Stage 1's 1400×500). 50px per unit → 56×14 units.
const ZONE_SIZE: Vector2 = Vector2(2800, 700)
const PIXELS_PER_UNIT: float = 50.0
const ZONES_PER_STAGE: int = 3
const STAGES_PER_WORLD: int = 3
const STAGE_COUNT: int = 3 # World 1 only (beta scope).
const SCENE_PATH: String = "res://scenes/adventure_stage.tscn"
# Stages with playable content in this build. B1 has only the placeholder 1-1.
const CONTENT_STAGES: Array[int] = [1]

static func valid_stage(stage: int) -> bool:
	return stage >= 1 and stage <= STAGE_COUNT

static func world_of(stage: int) -> int:
	return floori(float(stage - 1) / STAGES_PER_WORLD) + 1

## A boss waits on every stage that is a multiple of three.
static func is_boss_stage(stage: int) -> bool:
	return valid_stage(stage) and stage % STAGES_PER_WORLD == 0

## Checkpoint zone IDs, e.g. Stage 1 → ["1-1", "1-2", "1-3"].
static func zone_ids(stage: int) -> Array[String]:
	var ids: Array[String] = []
	if valid_stage(stage):
		for zone: int in range(1, ZONES_PER_STAGE + 1):
			ids.append("%d-%d" % [stage, zone])
	return ids

static func has_content(stage: int) -> bool:
	return stage in CONTENT_STAGES

## Placeholder zone layout (B1/B2): a flat floor across the whole zone with
## side walls, one shared start (U04: 1-1 same spot) and one edit point whose
## Graph region starts at its own (0,0) origin (U12) on the floor.
static func zone_layout(zone_id: String) -> Dictionary:
	if zone_id != "1-1":
		return {}
	return {"floor_top": 640.0, "spawn": Vector2(200, 560), "wall": 40.0,
		"edit_points": [{"id": "1-1/edit/0", "position": Vector2(400, 640), "origin": Vector2(900, 640), "x_max": 20.0, "y_max": 12.0}]}

const MAX_FORMULA_LENGTH: int = 120

## One Graph per edit point (U13): a formula the existing parser fully compiles.
static func validate_formula(formula: String) -> String:
	var text: String = formula.strip_edges()
	if text.is_empty() or text.length() > MAX_FORMULA_LENGTH:
		return "함수식이 완전하지 않습니다."
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(text):
		return "함수식이 완전하지 않습니다."
	return ""
