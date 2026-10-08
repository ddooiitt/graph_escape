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
# Stages with playable content in this build (B4: Stage 1, B5: Stage 2).
const CONTENT_STAGES: Array[int] = [1, 2]
# Below this y a body has fallen into the void under a Graph region (U12).
const FALL_DEATH_Y: float = 730.0
# Shown world bottom: a little below the zone so a body standing on a Graph
# just above FALL_DEATH_Y stays in view (camera, grid and background).
const VIEW_BOTTOM: float = 760.0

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

## Stage 1 zones (B4). Each has real solid rects, one edit point whose Graph
## region starts at its (0,0) origin (U12), a void or spike trap under the
## region, one shared start (U04) and a door; only x-3 has the exit (U02).
## Units: 50px. Each Graph's y=0 is the height of its own pencil, which sits
## right beside the region's origin (user decision 2026-10-08). The Graph's
## vertical range is the whole play space (zone top to the fall line); an
## edit point gets "y_min"/"y_max" only where a limit is intended (user
## decision 2026-10-08).
##   1-1: 20-unit void; the far ledge is 3 units up (e.g. y=0.15x, y=x/5).
##   1-2: spikes and a 4-unit pillar rising from them, so two edit points:
##        start → pillar top (e.g. y=0.3x) and, from a pencil on the pillar
##        (y=0 = pillar top), pillar → far floor at y=-4 (e.g. y=-0.3x).
##   1-3: 36-unit spikes, a ceiling 6 units up over x=16~20, a ledge 6 units
##        up (e.g. y=x/6, y=x/4); steep lines such as y=x/3 hit the ceiling.
static func zone_layout(zone_id: String) -> Dictionary:
	match zone_id:
		"1-1":
			return {"spawn": Vector2(200, 560), "wall": 40.0,
				"solids": [Rect2(0, 640, 900, 60), Rect2(1900, 490, 900, 210)],
				"traps": [], "voids": [Rect2(900, 640, 1000, 60)],
				"door": {"position": Vector2(2700, 490), "final": false},
				"edit_points": [{"id": "1-1/edit/0", "position": Vector2(830, 640), "origin": Vector2(900, 640), "x_max": 20.0}]}
		"1-2":
			return {"spawn": Vector2(200, 560), "wall": 40.0,
				"solids": [Rect2(0, 640, 700, 60), Rect2(1350, 440, 100, 260), Rect2(2100, 640, 700, 60)],
				"traps": [Rect2(700, 660, 650, 40), Rect2(1450, 660, 650, 40)],
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [{"id": "1-2/edit/0", "position": Vector2(640, 640), "origin": Vector2(700, 640), "x_max": 13.0},
					{"id": "1-2/edit/1", "position": Vector2(1415, 440), "origin": Vector2(1450, 440), "x_max": 13.0}]}
		"1-3":
			return {"spawn": Vector2(200, 560), "wall": 40.0,
				"solids": [Rect2(0, 640, 500, 60), Rect2(1300, 0, 200, 340), Rect2(2300, 340, 500, 360)],
				"traps": [Rect2(500, 660, 1800, 40)],
				"door": {"position": Vector2(2650, 340), "final": true},
				"edit_points": [{"id": "1-3/edit/0", "position": Vector2(440, 640), "origin": Vector2(500, 640), "x_max": 36.0}]}
		# Stage 2 (B5): the same kinds of puzzles plus arrow launchers (U30).
		# Launcher: "angle" = flight direction (math degrees, right 0°, up 90°), or
		# "aim" = an edit point id: fly at the editor standing on that pencil;
		# fires every "period" Host ticks from tick "offset" at "speed" px/s.
		# An arrow coming from the left is defended with Q, from the right with
		# U, from above with R (U21); the lower half cannot be defended.
		"2-1":
			return {"spawn": Vector2(200, 560), "wall": 40.0,
				"solids": [Rect2(0, 640, 900, 60), Rect2(1900, 540, 900, 160)],
				"traps": [], "voids": [Rect2(900, 640, 1000, 60)],
				"door": {"position": Vector2(2700, 540), "final": false},
				"edit_points": [{"id": "2-1/edit/0", "position": Vector2(830, 640), "origin": Vector2(900, 640), "x_max": 20.0}],
				# No arrow ever crosses the start area (user 2026-10-08). The pencil
				# is shot at (partner shields with T/Y); a ceiling launcher drops
				# arrows on the Graph path over the void (R).
				"launchers": [{"position": Vector2(1600, 8), "aim": "2-1/edit/0", "period": 200, "offset": 260, "speed": 350.0},
					{"position": Vector2(1400, 8), "angle": -90.0, "period": 200, "offset": 330, "speed": 350.0}]}
		"2-2":
			return {"spawn": Vector2(200, 560), "wall": 40.0,
				"solids": [Rect2(0, 640, 700, 60), Rect2(1350, 440, 100, 260), Rect2(2100, 640, 700, 60)],
				"traps": [Rect2(700, 660, 650, 40), Rect2(1450, 660, 650, 40)],
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [{"id": "2-2/edit/0", "position": Vector2(640, 640), "origin": Vector2(700, 640), "x_max": 13.0},
					{"id": "2-2/edit/1", "position": Vector2(1415, 440), "origin": Vector2(1450, 440), "x_max": 13.0}],
				# Pencil A from the upper right (T); the editor on the pillar from
				# the right wall (U). Nothing crosses the start area.
				"launchers": [{"position": Vector2(1100, 8), "aim": "2-2/edit/0", "period": 170, "offset": 180, "speed": 400.0},
					{"position": Vector2(2792, 415), "angle": 180.0, "period": 190, "offset": 240, "speed": 400.0}]}
		"2-3":
			return {"spawn": Vector2(200, 560), "wall": 40.0,
				"solids": [Rect2(0, 640, 500, 60), Rect2(1300, 0, 200, 340), Rect2(2300, 340, 500, 360)],
				"traps": [Rect2(500, 660, 1800, 40)],
				"door": {"position": Vector2(2650, 340), "final": true},
				"edit_points": [{"id": "2-3/edit/0", "position": Vector2(440, 640), "origin": Vector2(500, 640), "x_max": 36.0}],
				# Down the slope from the upper left, far above the start (W); the
				# exit ledge from the right wall (U).
				"launchers": [{"position": Vector2(8, 110), "angle": -30.0, "period": 160, "offset": 200, "speed": 380.0},
					{"position": Vector2(2792, 315), "angle": 180.0, "period": 180, "offset": 260, "speed": 400.0}]}
	return {}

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
