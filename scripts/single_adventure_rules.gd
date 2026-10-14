extends RefCounted
## Single Adventure data (SA0, 2026-10-13 user decisions, docs/single_adventure_plan.md).
## Its own file: the multiplayer Adventure rules are never touched. Same units
## and layout keys as the multiplayer zones (adventure_rules.gd), plus flags.
##   World > Stage (any count) > zone (a room, door to the next) > flags.
## A zone layout: "size" (px, default 2800×700), "spawn", "solids", "traps",
## "voids", "door" {position, final}, "edit_points" [{id, kind, position,
## origin, x_max, y_min?, y_max?}] and "flags" [floor points]. SA1 adds
## "levers", "plates", "gates", "launchers", "boxes"/"balls" (a center, or
## {at, until}: a lost object comes back only before flag index "until") and
## "object_spawns" (per flag, where a lost object comes back). SA2 edit point
## kinds: "normal", "crumble", "auto", "spike" (+ "spikes" [Vector2(from, to)]
## in Graph x units) and "range" (+ "formula", "range" Vector2(low, high),
## "handles" [left end device, right end device]; no pencil). SA3 adds
## "towers" [{id, position, terminal, source?}] (gate "needs" may name a tower:
## open while it is powered). SA4a adds "dials", "repairs" and
## "phase_graphs"; SA4b "gravity_devices" and "calculus"; SA4c "cannons",
## "cannon_targets" and "portals"; SA5 "clone_devices" (see
## single_adventure_stage.gd). Every Graph's
## y=0 is the height of its own pencil (origin = left end of its region).

const PIXELS_PER_UNIT: float = 50.0
const ZONE_SIZE: Vector2 = Vector2(2800, 700)
const VIEW_HEIGHT: float = 700.0 # The base zoom shows this many px of height.
const FALL_MARGIN: float = 30.0 # Below the zone bottom + this = fall death.
const MAX_ZOOM: float = 2.0 # Mouse wheel: zoom in only, back down to the base view.
const DEV_STAGE: String = "dev"

const WORLDS: Array[Dictionary] = [
	{"id": 1, "title": "월드 1", "stages": ["1-1"]},
	{"id": 2, "title": "월드 2", "stages": []},
]


static func stage_title(stage_id: String) -> String:
	return "개발자 스테이지" if stage_id == DEV_STAGE else stage_id


static func zone_count(stage_id: String) -> int:
	return zones(stage_id).size()


## Zone layouts of a Stage, in play order.
static func zones(stage_id: String) -> Array[Dictionary]:
	match stage_id:
		# Temporary first stage (SA0 skeleton): a gap to bridge, then a spike pit.
		"1-1":
			return [
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 900, 60), Rect2(1900, 490, 900, 210)],
					"voids": [Rect2(900, 640, 1000, 60)], "traps": [],
					"door": {"position": Vector2(2700, 490), "final": false},
					"edit_points": [{"id": "1-1/a", "kind": "normal", "position": Vector2(830, 640), "origin": Vector2(900, 640), "x_max": 20.0}],
					"flags": [Vector2(2000, 490)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 500, 60), Rect2(2300, 340, 500, 360)],
					"traps": [Rect2(500, 660, 1800, 40)],
					"door": {"position": Vector2(2650, 340), "final": true},
					"edit_points": [{"id": "1-1/b", "kind": "normal", "position": Vector2(440, 640), "origin": Vector2(500, 640), "x_max": 36.0}],
					"flags": [Vector2(2400, 340)]},
			]
		# Developer stage: every mechanic lands here first (SA1~SA5 add zones).
		"dev":
			return [
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 700, 60), Rect2(1350, 440, 100, 260), Rect2(2100, 640, 700, 60)],
					"traps": [Rect2(700, 660, 650, 40), Rect2(1450, 660, 650, 40)],
					"door": {"position": Vector2(2700, 640), "final": false},
					"edit_points": [{"id": "dev/a", "kind": "normal", "position": Vector2(640, 640), "origin": Vector2(700, 640), "x_max": 13.0},
						{"id": "dev/b", "kind": "normal", "position": Vector2(1415, 440), "origin": Vector2(1450, 440), "x_max": 13.0}],
					"flags": [Vector2(1400, 440), Vector2(2200, 640)]},
				# SA1 interaction test: lever → gate, a box carried onto a plate
				# stops the arrows from the ceiling, a ball pushed onto a plate opens
				# the second gate, arrows from the right wall to block with R.
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 2800, 60)], "traps": [],
					"door": {"position": Vector2(2700, 640), "final": false},
					"edit_points": [],
					"flags": [Vector2(1000, 640), Vector2(2050, 640)],
					"levers": [{"id": "l1", "position": Vector2(420, 640)}],
					"gates": [{"rect": Rect2(560, 440, 40, 200), "needs": ["l1"]}, {"rect": Rect2(1760, 440, 40, 200), "needs": ["p2"]}],
					"boxes": [{"at": Vector2(760, 620), "until": 1}], # Needed before flag 2 (index 1).
					"plates": [{"id": "p1", "position": Vector2(1100, 640)}, {"id": "p2", "position": Vector2(1650, 640)}],
					"balls": [{"at": Vector2(1350, 622), "until": 1}],
					"launchers": [{"position": Vector2(1100, 40), "angle": -90.0, "period": 90, "offset": 60, "speed": 380.0, "off_when": ["p1"]},
						{"position": Vector2(2790, 625), "angle": 180.0, "period": 150, "offset": 90, "speed": 360.0}]},
				# SA2 edit point kinds: a crumbling bridge, a spike bridge (jump
				# the spikes), an auto-move Graph up to a ledge 6 units higher
				# and a fixed Graph whose ends move with the two handles.
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 500, 60), Rect2(900, 640, 200, 60), Rect2(1500, 640, 150, 60), Rect2(2100, 340, 250, 360), Rect2(2650, 340, 150, 360)],
					"voids": [Rect2(500, 640, 400, 60), Rect2(1100, 640, 400, 60), Rect2(1650, 640, 450, 60), Rect2(2350, 640, 300, 60)],
					"traps": [],
					"door": {"position": Vector2(2730, 340), "final": false},
					"edit_points": [{"id": "dev/crumble", "kind": "crumble", "position": Vector2(440, 640), "origin": Vector2(500, 640), "x_max": 8.0},
						{"id": "dev/spike", "kind": "spike", "position": Vector2(1040, 640), "origin": Vector2(1100, 640), "x_max": 8.0, "spikes": [Vector2(2, 3), Vector2(5, 6)]},
						{"id": "dev/auto", "kind": "auto", "position": Vector2(1600, 640), "origin": Vector2(1650, 640), "x_max": 9.0},
						{"id": "dev/range", "kind": "range", "origin": Vector2(2350, 340), "x_max": 6.0,
							"formula": "0.4sin(x)", "range": Vector2(0, 2), "handles": [Vector2(2185, 340), Vector2(2255, 340)]}],
					"flags": [Vector2(950, 640), Vector2(1530, 640), Vector2(2120, 340)]},
				# SA3 Graph roles: an electric wire from the power tower through the
				# receiving tower's terminal opens the gate (a box on the wire cuts
				# it), then a wind path up to the ledge.
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 2400, 60), Rect2(2400, 340, 400, 360)], "traps": [],
					"door": {"position": Vector2(2720, 340), "final": false},
					"edit_points": [{"id": "dev/wire", "kind": "normal", "position": Vector2(600, 640), "origin": Vector2(650, 640), "x_max": 14.0},
						{"id": "dev/wind", "kind": "normal", "position": Vector2(1700, 640), "origin": Vector2(1750, 640), "x_max": 12.0}],
					"towers": [{"id": "t1", "position": Vector2(700, 640), "terminal": Vector2(700, 540), "source": true},
						{"id": "t2", "position": Vector2(1200, 640), "terminal": Vector2(1200, 490)}],
					"gates": [{"rect": Rect2(1480, 440, 40, 200), "needs": ["t2"]}],
					"boxes": [Vector2(900, 620)],
					"flags": [Vector2(1600, 640), Vector2(2450, 340)]},
				# SA4a devices: a dial flattens a sine bridge (a = 0), the repair
				# device turns a broken tan(x)−2 into a walkable sine (k back to 0),
				# the A/B lever swaps a useless high shelf (A) for a bridge (B).
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 600, 60), Rect2(1000, 640, 300, 60), Rect2(1700, 640, 300, 60), Rect2(2400, 640, 400, 60)],
					"voids": [Rect2(600, 640, 400, 60), Rect2(1300, 640, 400, 60), Rect2(2000, 640, 400, 60)], "traps": [],
					"door": {"position": Vector2(2700, 640), "final": false},
					"edit_points": [],
					"dials": [{"id": "d1", "position": Vector2(450, 640), "origin": Vector2(600, 640), "x_max": 8.0,
						"template": "{a}*sin(x)", "value": 2.0, "min": -3.0, "max": 3.0}],
					"repairs": [{"id": "r1", "position": Vector2(1150, 640), "origin": Vector2(1300, 640), "x_max": 8.0,
						"a": 0.5, "h": 0.0, "k": -2.0, "f": "tan", "broken": "k"}],
					"levers": [{"id": "ab", "position": Vector2(1900, 640)}],
					"phase_graphs": [{"origin": Vector2(2000, 640), "x_max": 8.0, "formula": "3", "group": "A", "lever": "ab"},
						{"origin": Vector2(2000, 640), "x_max": 8.0, "formula": "0", "group": "B", "lever": "ab"}],
					"flags": [Vector2(1050, 640), Vector2(1750, 640)]},
				# SA4b devices: gravity up to walk the ceiling over a tall wall and
				# down again (a ceiling device), a derivative bridge (x²/8 twice →
				# 0.25) and an integral ramp (0.2 twice → up to the high ledge).
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 1600, 60), Rect2(0, 0, 1600, 60), Rect2(1000, 160, 40, 480), Rect2(2000, 640, 100, 60), Rect2(2400, 390, 400, 310)],
					"voids": [Rect2(1600, 640, 400, 60), Rect2(2100, 640, 300, 60)], "traps": [],
					"door": {"position": Vector2(2700, 390), "final": false},
					"edit_points": [],
					"gravity_devices": [{"position": Vector2(600, 640)}, {"position": Vector2(1300, 60), "up": true}],
					"calculus": [{"id": "dv", "kind": "derivative", "position": Vector2(1500, 640), "origin": Vector2(1600, 640), "x_max": 8.0, "formula": "x^2/8"},
						{"id": "iv", "kind": "integral", "position": Vector2(2070, 640), "origin": Vector2(2100, 640), "x_max": 6.0, "formula": "0.2"}],
					"flags": [Vector2(1400, 640), Vector2(2030, 640)]},
				# SA4c: aim the cannon (y = x at about 42°) at the target to open the
				# gate, then a linked door up to the high ledge (and back).
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 2100, 60), Rect2(2100, 340, 700, 360)], "traps": [],
					"door": {"position": Vector2(2720, 340), "final": false},
					"edit_points": [],
					"cannons": [{"id": "c1", "position": Vector2(400, 640)}],
					"cannon_targets": [{"id": "tc", "position": Vector2(800, 250)}],
					"gates": [{"rect": Rect2(1200, 440, 40, 200), "needs": ["tc"]}],
					"portals": [{"id": "A", "position": Vector2(1700, 640), "pair": "B", "dir": Vector2.RIGHT},
						{"id": "B", "position": Vector2(2250, 340), "pair": "A", "dir": Vector2.RIGHT}],
					"boxes": [Vector2(1500, 620)],
					"flags": [Vector2(1000, 640), Vector2(1400, 640)]},
				# SA5 clone: F at the wall button pops a clone out of the machine; leave it on the plate to
				# hold the gate open (C switches bodies), stand on its head to
				# reach the ledge (120 px: too high for one jump).
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 2800, 60), Rect2(1700, 520, 1100, 180)], "traps": [],
					"door": {"position": Vector2(2700, 520), "final": false},
					"edit_points": [],
					"clone_devices": [{"button": Vector2(330, 640), "machine": Vector2(470, 640)}],
					"plates": [{"id": "pc", "position": Vector2(900, 640)}],
					"gates": [{"rect": Rect2(1200, 440, 40, 200), "needs": ["pc"]}],
					"boxes": [Vector2(600, 620)],
					"flags": [Vector2(650, 640), Vector2(1500, 640)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 900, 60), Rect2(1900, 490, 900, 210)],
					"voids": [Rect2(900, 640, 1000, 60)], "traps": [],
					"door": {"position": Vector2(2700, 490), "final": true},
					"edit_points": [{"id": "dev/c", "kind": "normal", "position": Vector2(830, 640), "origin": Vector2(900, 640), "x_max": 20.0}],
					"flags": [Vector2(2000, 490)]},
			]
	return []


## Stages of a world in order; the developer stage is not part of any world.
static func world_stages(world_id: int) -> PackedStringArray:
	for world: Dictionary in WORLDS:
		if int(world["id"]) == world_id:
			return PackedStringArray(world["stages"])
	return PackedStringArray()


## A stage opens when the one before it in its world is cleared (the first is
## always open). Developer mode opens everything.
static func is_open(stage_id: String, cleared: PackedStringArray, dev: bool) -> bool:
	if dev:
		return true
	for world: Dictionary in WORLDS:
		var stages: Array = world["stages"]
		var index: int = stages.find(stage_id)
		if index >= 0:
			return index == 0 or cleared.has(String(stages[index - 1]))
	return false
