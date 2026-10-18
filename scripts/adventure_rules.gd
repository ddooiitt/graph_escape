extends RefCounted
## Multiplayer Adventure data model: World > Stage > checkpoint zone.
## Pure data/static helpers shared by both peers; no network or scene state.

# Every zone (1-1 … x-3) shares one fixed World size (user decision 2026-10-07:
# twice the width of Co-op Stage 1's 1400×500). 50px per unit → 56×14 units.
const ZONE_SIZE: Vector2 = Vector2(2800, 700)
const PIXELS_PER_UNIT: float = 50.0
const ZONES_PER_STAGE: int = 3
const STAGES_PER_WORLD: int = 3
const STAGE_COUNT: int = 9 # World 1 (1-3), World 2 (4-6), World 3 (7-9, W3 batches).
const WORLD_COUNT: int = 3
const SCENE_PATH: String = "res://scenes/adventure_stage.tscn"
# Stages with playable content in this build (B4: Stage 1, B5: Stage 2,
# B6: Stage 3 with the 3-3 boss fight; W2-1: Stage 4 circuits; W2-2:
# Stage 5 machines; W2-3a: 6-1 and 6-2, the boss 6-3 comes in W2-3b;
# W3-0: 7-1; W3-1: 7-2 wind and 7-3 auto-move).
const CONTENT_STAGES: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8, 9] # W3-4b: 9-3 the gatekeeper.
# Stages still built with fewer zones than ZONES_PER_STAGE (W3-0: 7-1 alone).
const BUILT_ZONES: Dictionary[int, int] = {}
# Cannon functions (U33, button = instant confirm, no tan): label → formula.
# Each starts at the muzzle: cos is shifted to cos(x)-1, log to log(1+x).
const CANNON_FUNCTIONS: Array[Array] = [["x", "x"], ["x²", "x^2"], ["x³", "x^3"], ["sin", "sin(x)"], ["cos", "cos(x)-1"], ["√x", "sqrt(x)"], ["log", "log(1+x)"]]
const CANNON_RANGE_PX: float = 600.0 # Laser/path length along the curve.
const CANNON_TURN_SPEED: float = 90.0 # Degrees per second (U32).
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

## Stages of a world, e.g. World 3 → [7, 8, 9].
static func world_stages(world: int) -> Array[int]:
	var stages: Array[int] = []
	if world >= 1 and world <= WORLD_COUNT:
		for stage: int in range((world - 1) * STAGES_PER_WORLD + 1, world * STAGES_PER_WORLD + 1):
			stages.append(stage)
	return stages

## Zones a Stage has in this build: the last one holds the exit.
static func zone_count(stage: int) -> int:
	return BUILT_ZONES.get(stage, ZONES_PER_STAGE)

## Checkpoint zone IDs, e.g. Stage 1 → ["1-1", "1-2", "1-3"].
static func zone_ids(stage: int) -> Array[String]:
	var ids: Array[String] = []
	if valid_stage(stage):
		for zone: int in range(1, zone_count(stage) + 1):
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
		# Stage 3 (B6a). 3-1: the road to the castle. Spears thrust up from the
		# spike pit every 5 s (staggered groups, different heights); a spiked
		# ceiling caps how high a Graph can go, so the tallest spears always
		# need timing while a wave-shaped Graph skips the lower ones.
		"3-1":
			return {"dark": true, "spawn": Vector2(200, 560), "wall": 40.0,
				"solids": [Rect2(0, 640, 500, 60), Rect2(2300, 640, 500, 60), Rect2(500, 0, 1800, 400)],
				"traps": [Rect2(500, 660, 1800, 40), Rect2(500, 400, 1800, 20)],
				"door": {"position": Vector2(2700, 640), "final": false},
				# Intended limit: the spiked ceiling (y_max 4).
				"edit_points": [{"id": "3-1/edit/0", "position": Vector2(440, 640), "origin": Vector2(500, 640), "x_max": 36.0, "y_max": 4.0}],
				# Spear x = a pit spike center (500 + 20k + 10): a retracted spear
				# looks exactly like the spike it replaces (no overlap).
				"spears": [{"x": 810.0, "count": 3, "height": 2.0, "phase": 0},
					{"x": 1210.0, "count": 3, "height": 4.2, "phase": 100},
					{"x": 1610.0, "count": 3, "height": 1.2, "phase": 200},
					{"x": 1950.0, "count": 3, "height": 3.0, "phase": 50}]}
		# 3-2: inside the castle, one fixed screen (U31). The three cannons hang
		# under a high catwalk and aim down (user decision 2026-10-09); their
		# edit icon (E, button window) and lever (Shift+←/→) are on the catwalk,
		# reached by five zigzag steps on the left (80px rises, jump ≈ 103px).
		# "position" = the catwalk top above the cannon.
		"3-2":
			# A big window looks out on the boss yard below the catwalk: the
			# paths are designed against the boss outside.
			return {"dark": true, "size": Vector2(1240, 700), "fixed": true, "spawn": Vector2(80, 560), "wall": 40.0,
				"window": Rect2(270, 250, 840, 340),
				"solids": [Rect2(0, 640, 1240, 60), Rect2(130, 560, 100, 16), Rect2(20, 480, 80, 16), Rect2(130, 400, 100, 16), Rect2(20, 320, 80, 16), Rect2(130, 240, 100, 16), Rect2(260, 160, 980, 16)],
				"traps": [],
				"door": {"position": Vector2(1190, 640), "final": false},
				"edit_points": [],
				"cannons": [{"id": 1, "position": Vector2(420, 160)}, {"id": 2, "position": Vector2(720, 160)}, {"id": 3, "position": Vector2(1020, 160)}]}
		# 3-3: the boss yard before the castle (B6b). The castle muzzles sit
		# where the 3-2 cannons hung; keys 1·2·3 fire down the 3-2 paths.
		# The exit opens when the boss falls.
		"3-3":
			return {"dark": true, "size": Vector2(1240, 700), "fixed": true, "spawn": Vector2(80, 560), "wall": 40.0,
				"solids": [Rect2(0, 640, 1240, 60)], "traps": [],
				"door": {"position": Vector2(1190, 640), "final": true},
				"edit_points": [], "boss": true}
		# World 2 (docs/multi_adventure_world2.md). Spawns stand on the floor
		# (y 625, user feedback 2026-10-15: no drop at the start). Devices: "levers" [{id,
		# position}] (F, Host-checked), "plates" [{id, position}] (on while a body
		# stands on it), "gates" [{rect, needs (all on), any (one on)}] where a
		# switch is a lever, plate or receiving tower id. W2-1 circuits: "towers"
		# [{id, position, terminal, source?, off_when? (any switch on = no
		# power), on_when? (all on needed)}], "fixed_wires" [{id, origin, x_max,
		# formula}] (map wires, live when fed), edit point "kind": "spike" with
		# "spikes" [Vector2(from, to)] in Graph x. A wire = a Graph confirmed with
		# Ctrl+W: it must pass a terminal ring (±0.25 unit) to carry power; a
		# live wire kills on touch, players pass a dead one.
		# Stage 4 "회로" (W2-1):
		#   4-1: a wire through two terminals opens the gate (e.g. y = x/4 + 1.75),
		#        then a spike Graph bridge (spikes at 2~3 and 7~8: hop them).
		#   4-2: three towers with two edit points, one each (e.g. y = x/2 + 1.5
		#        and y = -x/4 + 4.25).
		#   4-3: a live map wire under a low ceiling blocks the corridor; a plate
		#        at either end cuts its power while pressed (hold it for the other);
		#        then the exit circuit's lever and a wire (e.g. y = x/4 + 2).
		"4-1":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 1500, 60), Rect2(1900, 640, 900, 60)],
				"traps": [], "voids": [Rect2(1500, 640, 400, 60)],
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [{"id": "4-1/edit/0", "position": Vector2(380, 640), "origin": Vector2(450, 640), "x_max": 10.0},
					{"id": "4-1/edit/1", "kind": "spike", "position": Vector2(1430, 640), "origin": Vector2(1500, 640), "x_max": 8.0, "spikes": [Vector2(2, 3), Vector2(7, 8)]}],
				"towers": [{"id": "t1", "position": Vector2(500, 640), "terminal": Vector2(500, 540), "source": true},
					{"id": "t2", "position": Vector2(900, 640), "terminal": Vector2(900, 440)}],
				"gates": [{"rect": Rect2(1200, 0, 40, 640), "needs": ["t2"]}]}
		"4-2":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 2800, 60)], "traps": [],
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [{"id": "4-2/edit/0", "position": Vector2(380, 640), "origin": Vector2(450, 640), "x_max": 6.0},
					{"id": "4-2/edit/1", "position": Vector2(590, 640), "origin": Vector2(650, 640), "x_max": 10.0}],
				"towers": [{"id": "t1", "position": Vector2(500, 640), "terminal": Vector2(500, 540), "source": true},
					{"id": "t2", "position": Vector2(700, 640), "terminal": Vector2(700, 440)},
					{"id": "t3", "position": Vector2(1100, 640), "terminal": Vector2(1100, 540)}],
				"gates": [{"rect": Rect2(1400, 0, 40, 640), "needs": ["t3"]}]}
		"4-3":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 2800, 60), Rect2(1000, 0, 800, 580)], "traps": [],
				"door": {"position": Vector2(2750, 640), "final": true},
				"edit_points": [{"id": "4-3/edit/0", "position": Vector2(2100, 640), "origin": Vector2(2200, 640), "x_max": 9.0}],
				"plates": [{"id": "pa", "position": Vector2(850, 640)}, {"id": "pb", "position": Vector2(1900, 640)}],
				"levers": [{"id": "l5", "position": Vector2(2010, 640)}],
				"towers": [{"id": "ts", "position": Vector2(1100, 640), "terminal": Vector2(1100, 625), "source": true, "off_when": ["pa", "pb"]},
					{"id": "t5", "position": Vector2(2200, 640), "terminal": Vector2(2200, 540), "source": true, "on_when": ["l5"]},
					{"id": "t6", "position": Vector2(2600, 640), "terminal": Vector2(2600, 440)}],
				"fixed_wires": [{"id": "4-3/wire", "origin": Vector2(1100, 640), "x_max": 12.0, "formula": "0.3"}],
				"gates": [{"rect": Rect2(2660, 0, 40, 640), "needs": ["t6"]}]}
		# Stage 5 "장치 공장" (W2-2). Dials: "dials" [{id, position, origin,
		# x_max, template ("{a}" = the coefficient), value, min, max, step?}];
		# repairs: "repairs" [{id, position, origin, x_max, a, h, k, f, broken}]
		# (F held: ← → function cards, ↑ ↓ the broken coefficient, 0.5 steps);
		# "phase_graphs" [{origin, x_max, formula, group A/B, lever}]: A solid
		# while the lever is off, B while it is on.
		#   5-1: two gates, each with a plate on either side: one holds a gate
		#        open for the other, who then holds it from the far side.
		#   5-2: a dial bridge (a·sin(x), a = 2 → 0) and a repair bridge
		#        (0.5·tan(x) − 2 → sin, k = 0); arrows fly at whoever turns a
		#        device: the partner shields (Q W E R).
		#   5-3: the A/B lever: A = a ramp up to a ledge with the exit lever
		#        (over the pit), B = the bridge to the exit. Switching to B
		#        while someone is on A drops them: agree on the moment.
		"5-1":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 2800, 60)], "traps": [],
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [],
				"plates": [{"id": "pa", "position": Vector2(900, 640)}, {"id": "pb", "position": Vector2(1300, 640)},
					{"id": "pc", "position": Vector2(1800, 640)}, {"id": "pd", "position": Vector2(2200, 640)}],
				"gates": [{"rect": Rect2(1100, 0, 40, 640), "any": ["pa", "pb"]}, {"rect": Rect2(2000, 0, 40, 640), "any": ["pc", "pd"]}]}
		"5-2":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 600, 60), Rect2(1000, 640, 300, 60), Rect2(1700, 640, 1100, 60)],
				"traps": [], "voids": [Rect2(600, 640, 400, 60), Rect2(1300, 640, 400, 60)],
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [],
				"dials": [{"id": "d1", "position": Vector2(450, 640), "origin": Vector2(600, 640), "x_max": 8.0,
					"template": "{a}*sin(x)", "value": 2.0, "min": -3.0, "max": 3.0}],
				"repairs": [{"id": "r1", "position": Vector2(1150, 640), "origin": Vector2(1300, 640), "x_max": 8.0,
					"a": 0.5, "h": 0.0, "k": -2.0, "f": "tan", "broken": "k"}],
				# From the upper right down at the two devices (W / E shields).
				"launchers": [{"position": Vector2(800, 8), "angle": -120.0, "period": 170, "offset": 200, "speed": 380.0},
					{"position": Vector2(1500, 8), "angle": -120.0, "period": 170, "offset": 285, "speed": 380.0}]}
		"5-3":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 800, 60), Rect2(1200, 440, 200, 20), Rect2(1700, 640, 1100, 60)],
				"traps": [], "voids": [Rect2(800, 640, 900, 60)],
				"door": {"position": Vector2(2700, 640), "final": true},
				"edit_points": [],
				"levers": [{"id": "ab", "position": Vector2(700, 640)}, {"id": "lh", "position": Vector2(1330, 440)}],
				"phase_graphs": [{"origin": Vector2(800, 640), "x_max": 8.0, "formula": "x/2", "group": "A", "lever": "ab"},
					{"origin": Vector2(800, 640), "x_max": 18.0, "formula": "0", "group": "B", "lever": "ab"}],
				"gates": [{"rect": Rect2(2200, 0, 40, 640), "needs": ["lh"]}]}
		# Stage 6 "발전소" (W2-3a). 6-1: the road — a wire whose pencil is shot at
		# (the partner shields), a plate pair, a spike Graph bridge. 6-2: the
		# boss yard as one fixed screen (like 3-2): a chain circuit, power →
		# attack tower 1 → 2 → 3 with three edit points (e.g. y = x/2 + 1.5,
		# y = −x/2 + 5.5, y = x/2 + 1.5); "door_needs" opens the door only with
		# all three towers lit. W2-3b brings the boss into the same yard (6-3)
		# with this circuit (6-3 below).
		"6-1":
			return {"dark": true, "spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 2000, 60), Rect2(2400, 640, 400, 60)],
				"traps": [], "voids": [Rect2(2000, 640, 400, 60)],
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [{"id": "6-1/edit/0", "position": Vector2(380, 640), "origin": Vector2(450, 640), "x_max": 10.0},
					{"id": "6-1/edit/1", "kind": "spike", "position": Vector2(1930, 640), "origin": Vector2(2000, 640), "x_max": 8.0, "spikes": [Vector2(2, 3), Vector2(7, 8)]}],
				"towers": [{"id": "t1", "position": Vector2(500, 640), "terminal": Vector2(500, 540), "source": true},
					{"id": "t2", "position": Vector2(900, 640), "terminal": Vector2(900, 440)}],
				"plates": [{"id": "pa", "position": Vector2(1300, 640)}, {"id": "pb", "position": Vector2(1700, 640)}],
				"gates": [{"rect": Rect2(1100, 0, 40, 640), "needs": ["t2"]}, {"rect": Rect2(1500, 0, 40, 640), "any": ["pa", "pb"]}],
				# The wire's editor is shot at from the upper right (the partner shields with E).
				"launchers": [{"position": Vector2(1000, 8), "aim": "6-1/edit/0", "period": 190, "offset": 240, "speed": 360.0}]}
		"6-2":
			return {"dark": true, "size": Vector2(1240, 700), "fixed": true, "spawn": Vector2(80, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 1240, 60)], "traps": [],
				"door": {"position": Vector2(1190, 640), "final": false},
				"door_needs": ["a1", "a2", "a3"], "door_note": "공격 탑 3개에 모두 전기가 들어가야 열립니다", "circuit": true,
				"edit_points": [{"id": "6-2/edit/0", "position": Vector2(220, 640), "origin": Vector2(50, 640), "x_max": 8.0},
					{"id": "6-2/edit/1", "position": Vector2(520, 640), "origin": Vector2(350, 640), "x_max": 8.0},
					{"id": "6-2/edit/2", "position": Vector2(820, 640), "origin": Vector2(650, 640), "x_max": 8.0}],
				"towers": [{"id": "ts", "position": Vector2(100, 640), "terminal": Vector2(100, 540), "source": true},
					{"id": "a1", "position": Vector2(400, 640), "terminal": Vector2(400, 390), "label": "공격 탑 1"},
					{"id": "a2", "position": Vector2(700, 640), "terminal": Vector2(700, 540), "label": "공격 탑 2"},
					{"id": "a3", "position": Vector2(1000, 640), "terminal": Vector2(1000, 390), "label": "공격 탑 3"}]}
		# 6-3 (W2-3b): the same yard with the 6-2 circuit ("circuit": the Graphs
		# come along by edit point index) and the generator boss.
		"6-3":
			return {"dark": true, "size": Vector2(1240, 700), "fixed": true, "spawn": Vector2(80, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 1240, 60)], "traps": [],
				"door": {"position": Vector2(1190, 640), "final": true},
				"boss": "generator", "circuit": true,
				# No editing here: a broken wire is repaired with F ×8 under the
				# tower it starts from ("restore_at": power → 1 at the power,
				# 1 → 2 at tower 1, 2 → 3 at tower 2; user feedback 2026-10-16).
				"edit_points": [{"id": "6-3/edit/0", "position": Vector2(220, 640), "origin": Vector2(50, 640), "x_max": 8.0, "restore_at": Vector2(100, 640)},
					{"id": "6-3/edit/1", "position": Vector2(520, 640), "origin": Vector2(350, 640), "x_max": 8.0, "restore_at": Vector2(400, 640)},
					{"id": "6-3/edit/2", "position": Vector2(820, 640), "origin": Vector2(650, 640), "x_max": 8.0, "restore_at": Vector2(700, 640)}],
				"towers": [{"id": "ts", "position": Vector2(100, 640), "terminal": Vector2(100, 540), "source": true},
					{"id": "a1", "position": Vector2(400, 640), "terminal": Vector2(400, 390), "label": "공격 탑 1"},
					{"id": "a2", "position": Vector2(700, 640), "terminal": Vector2(700, 540), "label": "공격 탑 2"},
					{"id": "a3", "position": Vector2(1000, 640), "terminal": Vector2(1000, 390), "label": "공격 탑 3"}]}
		# World 3 (docs/multi_adventure_world3.md). "portals" [{id, position (the
		# floor under the door), pair, dir (the way out)}]: F inside a door puts
		# the body out of its pair door (W3-0, same rule as the single player).
		# 7-1 "연결 문 익히기": a wall splits the start from the rest. Door A
		# leads to a ledge over the spike pit with a plate, door B to the floor
		# before the pit. One holds the plate (the gate opens) while the other
		# draws a bridge (2 units up, e.g. y = x/7) and passes the gate, then
		# turns the lever behind it (the gate stays open); the plate holder comes
		# back through A and goes through B (e.g. both at the exit together).
		"7-1":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 800, 60), Rect2(800, 0, 100, 700), Rect2(900, 640, 600, 60), Rect2(1600, 280, 400, 30), Rect2(2200, 540, 600, 160)],
				"traps": [Rect2(1500, 660, 700, 40)],
				"door": {"position": Vector2(2700, 540), "final": false},
				"edit_points": [{"id": "7-1/edit/0", "position": Vector2(1440, 640), "origin": Vector2(1500, 640), "x_max": 14.0}],
				"portals": [{"id": "A", "position": Vector2(450, 640), "pair": "A2", "dir": Vector2.RIGHT},
					{"id": "B", "position": Vector2(650, 640), "pair": "B2", "dir": Vector2.RIGHT},
					{"id": "A2", "position": Vector2(1640, 280), "pair": "A", "dir": Vector2.RIGHT},
					{"id": "B2", "position": Vector2(960, 640), "pair": "B", "dir": Vector2.RIGHT}],
				"plates": [{"id": "p1", "position": Vector2(1900, 280)}],
				"levers": [{"id": "l1", "position": Vector2(2550, 540)}],
				"gates": [{"rect": Rect2(2350, 0, 40, 540), "any": ["p1", "l1"]}]}
		# W3-1 rides (as in the single player): the wind role (Ctrl+R, World 3)
		# floats a body along the path from its pencil end, an edit point "kind":
		# "auto" carries a body standing on it at 400 px/s up any slope.
		# 7-2 "바람으로 실어 나르기": a spike pit before a high ledge (6.8 units up).
		# One stands on the plate at the start (the gate up there opens) while
		# the other draws a wind path from the pit edge (e.g. y = 0.45x) and
		# floats up, passes the gate and turns the lever behind it (it stays
		# open); then the plate holder floats up the same path.
		"7-2":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 1000, 60), Rect2(1800, 300, 1000, 400)],
				"traps": [Rect2(1000, 660, 800, 40)],
				"door": {"position": Vector2(2700, 300), "final": false},
				"edit_points": [{"id": "7-2/edit/0", "position": Vector2(930, 640), "origin": Vector2(1000, 640), "x_max": 16.0}],
				"plates": [{"id": "p1", "position": Vector2(500, 640)}],
				"levers": [{"id": "l1", "position": Vector2(2450, 300)}],
				"gates": [{"rect": Rect2(2250, 0, 40, 300), "any": ["p1", "l1"]}]}
		# 7-3 "자동이동 경사 + 연결 문": a ledge 5.6 units up behind a slope too steep
		# to walk (e.g. y = 1.5x on the auto-move point, ~56°, ending 6 units up);
		# the ride hops off onto it (an end level with the ledge top would hop
		# into its side). Door C there (behind a gate held open by the start plate, or
		# by the lever past the wall) leads past the wall to the exit.
		"7-3":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 800, 60), Rect2(1000, 360, 500, 340), Rect2(1500, 0, 100, 700), Rect2(1600, 640, 1200, 60)],
				"traps": [Rect2(800, 660, 200, 40)],
				"door": {"position": Vector2(2700, 640), "final": true},
				"edit_points": [{"id": "7-3/edit/0", "kind": "auto", "position": Vector2(740, 640), "origin": Vector2(800, 640), "x_max": 4.0}],
				"portals": [{"id": "C", "position": Vector2(1420, 360), "pair": "C2", "dir": Vector2.LEFT},
					{"id": "C2", "position": Vector2(1700, 640), "pair": "C", "dir": Vector2.RIGHT}],
				"plates": [{"id": "p1", "position": Vector2(400, 640)}],
				"levers": [{"id": "l1", "position": Vector2(2100, 640)}],
				"gates": [{"rect": Rect2(1300, 0, 30, 360), "any": ["p1", "l1"]}]}
		# W3-2a boxes: "boxes" [center] (40×40, Host rigid bodies, F held = overhead,
		# standable even while held). 8-1 "상자로 판 누르기·발판": a box left on the
		# plate keeps the gate open; past it a ledge 160px up is out of a jump even
		# from a box on the floor, but not from a box held overhead by the partner
		# (stand on it and jump). From up there, a pencil draws the ramp below for
		# the holder (e.g. y = 0.64x, 32°).
		"8-1":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 1800, 60), Rect2(1800, 480, 1000, 220)],
				"traps": [],
				"door": {"position": Vector2(2700, 480), "final": false},
				"edit_points": [{"id": "8-1/edit/0", "position": Vector2(1880, 480), "origin": Vector2(1550, 640), "x_max": 5.0}],
				"boxes": [Vector2(500, 620), Vector2(1400, 620)],
				"plates": [{"id": "p1", "position": Vector2(900, 640)}],
				"gates": [{"rect": Rect2(1100, 0, 40, 640), "any": ["p1"]}]}
		# W3-2b balls: "balls" [center] (radius 18, Host rigid bodies, F held =
		# overhead like a box since 2026-10-17). A box or ball inside a wire piece cuts it.
		# 8-2 "공 굴려 전선 끊기": a live map wire just above the floor all along
		# the corridor (touching it is a joint death). Set the ball down on it,
		# throw or kick it there (held overhead it cuts nothing): the whole wire
		# stays dead while both cross.
		"8-2":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 1900, 60), Rect2(1900, 600, 900, 100)], # Step 40 high: a kicked ball bounces back, never rolls over (2026-10-17).
				"traps": [],
				"door": {"position": Vector2(2700, 600), "final": false},
				"edit_points": [],
				"balls": [Vector2(700, 622)],
				"towers": [{"id": "ts", "position": Vector2(1320, 640), "terminal": Vector2(1320, 625), "source": true}],
				"fixed_wires": [{"id": "8-2/wire", "origin": Vector2(1300, 640), "x_max": 12.0, "formula": "0.3"}]}
		# W3-3 clones: "clone_devices" [{button, machine}] (floor points): F at the
		# button makes your one clone in that machine, C trades places with it.
		# 8-3 "각자 분신을 남겨 판 두 개 + 문": the gate far right needs both plates
		# at once, so without clones both players would stand on them. Each makes
		# a clone, takes it (C) onto a plate, comes back (C) and walks to the exit.
		"8-3":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 2800, 60)], "traps": [],
				"door": {"position": Vector2(2700, 640), "final": true},
				"edit_points": [],
				"clone_devices": [{"button": Vector2(300, 640), "machine": Vector2(420, 640)}], # One machine for both (user note 2026-10-17).
				"plates": [{"id": "p1", "position": Vector2(1100, 640)}, {"id": "p2", "position": Vector2(1350, 640)}],
				"gates": [{"rect": Rect2(1800, 0, 40, 640), "needs": ["p1", "p2"]}]}
		# Stage 9 (W3-4a): two zones going over World 3 before the boss.
		# 9-1 "분신과 문": one clone machine for both (user note 2026-10-17), a
		# spike strip by it (a clone walked onto it is a joint death), a wall with
		# door A as the only way on, and two plates that hold the gate open. Each
		# takes a clone through A onto a plate, comes back (C) and goes through A.
		"9-1":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 2800, 60), Rect2(1100, 0, 60, 640)], # One floor under the wall too (user report 2026-10-18).
				"traps": [Rect2(860, 625, 60, 15)], # Spikes standing on the floor.
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [],
				"clone_devices": [{"button": Vector2(300, 640), "machine": Vector2(450, 640)}],
				"portals": [{"id": "A", "position": Vector2(700, 640), "pair": "A2", "dir": Vector2.RIGHT},
					{"id": "A2", "position": Vector2(1300, 640), "pair": "A", "dir": Vector2.RIGHT}],
				"plates": [{"id": "p1", "position": Vector2(1600, 640)}, {"id": "p2", "position": Vector2(1800, 640)}],
				"gates": [{"rect": Rect2(2200, 0, 40, 640), "needs": ["p1", "p2"]}]}
		# W3-4a bombs: "bombs" [home] (carried like a box), "bomb_launchers" [{id
		# 1..3, position (floor), dir}] (a bomb put down inside loads it; key =
		# id fires it straight that way, each launcher its own reload), "bomb_targets" [{id,
		# position, radius}] (a bomb hit breaks it; gates can need target ids).
		# 9-2 "폭탄 연습": carry the bomb into launcher 2 and fire (key 2) at the
		# target: the gate opens. Launchers 1 and 3 point elsewhere.
		"9-2":
			return {"spawn": Vector2(200, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 2800, 60)], "traps": [],
				"door": {"position": Vector2(2700, 640), "final": false},
				"edit_points": [],
				"bombs": [Vector2(320, 620)],
				"bomb_launchers": [{"id": 1, "position": Vector2(700, 640), "dir": Vector2(1, -1)},
					{"id": 2, "position": Vector2(1000, 640), "dir": Vector2(0.5, -1)},
					{"id": 3, "position": Vector2(1300, 640), "dir": Vector2(-1, -1)}],
				"bomb_targets": [{"id": "t1", "position": Vector2(1190, 230), "radius": 40.0}],
				"gates": [{"rect": Rect2(2200, 0, 40, 640), "needs": ["t1"]}]}
		# 9-3 the gatekeeper (W3-4b, one fixed screen like 3-3): bombs and door S
		# on the floor; S leads to one of three launcher ledges (doors L1·L2·L3,
		# always back to S) and the boss keeps changing which. Carry a bomb
		# through S, put it down (it lands in that ledge's launcher), fire with
		# the key when the boss crosses the barrel's line. Its homing arrows stop
		# on terrain: the three roofs over the floor are cover. The exit opens
		# when it falls.
		"9-3":
			return {"size": Vector2(1240, 700), "fixed": true, "spawn": Vector2(300, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 1240, 60), Rect2(40, 300, 200, 20), Rect2(520, 220, 200, 20), Rect2(1000, 300, 200, 20),
					Rect2(250, 560, 110, 14), Rect2(640, 560, 110, 14), Rect2(900, 560, 110, 14)],
				"traps": [],
				"door": {"position": Vector2(1190, 640), "final": true},
				"edit_points": [], "boss": "gatekeeper",
				"bombs": [Vector2(120, 620), Vector2(180, 620)],
				"portals": [{"id": "S", "position": Vector2(450, 640), "pair": "L1", "dir": Vector2.RIGHT},
					{"id": "L1", "position": Vector2(110, 300), "pair": "S", "dir": Vector2.RIGHT},
					{"id": "L2", "position": Vector2(550, 220), "pair": "S", "dir": Vector2.RIGHT},
					{"id": "L3", "position": Vector2(1030, 300), "pair": "S", "dir": Vector2.RIGHT}],
				# Launchers 1 and 3 sit at the arena edge of their ledges, first aimed
				# across at the boss's height; any of them turns almost all the way
				# round (Shift + ← →, user feedback 2026-10-17).
				"bomb_launchers": [{"id": 1, "position": Vector2(205, 300), "dir": Vector2(1, -0.35)},
					{"id": 2, "position": Vector2(650, 220), "dir": Vector2(0, -1)},
					{"id": 3, "position": Vector2(1120, 300), "dir": Vector2(-1, -0.35)}]}
	return {}


## Cannon edit point id (uses the edit-point lock protocol).
static func cannon_point(zone_id: String, cannon: int) -> String:
	return "%s/cannon/%d" % [zone_id, cannon]


static func cannon_formulas() -> Array[String]:
	var formulas: Array[String] = []
	for entry: Array in CANNON_FUNCTIONS:
		formulas.append(entry[1])
	return formulas

const MAX_FORMULA_LENGTH: int = 120
# W2-2 repair device: function cards (as single-player) and the broken
# coefficient's limit (steps of 0.5).
const REPAIR_FUNCS: Array[String] = ["sin", "cos", "tan", "sqrt", "abs", "exp", "log", "x", "x2", "x3"]
const REPAIR_LIMIT: float = 10.0

## One Graph per edit point (U13): a formula the existing parser fully compiles.
static func validate_formula(formula: String) -> String:
	var text: String = formula.strip_edges()
	if text.is_empty() or text.length() > MAX_FORMULA_LENGTH:
		return "함수식이 완전하지 않습니다."
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(text):
		return "함수식이 완전하지 않습니다."
	return ""
