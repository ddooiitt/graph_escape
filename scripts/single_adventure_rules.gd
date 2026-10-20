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
## "cannon_targets" and "portals"; SA5 "clone_devices"; SA6 "fixed_wires"
## [{id, origin, x_max, formula}] (a map wire, live from the start; see
## single_adventure_stage.gd); R2 "tangents", "area_lifts" and
## "extremum_switches" (2026-10-20, see the stage script). Every Graph's
## y=0 is the height of its own pencil (origin = left end of its region).

const PIXELS_PER_UNIT: float = 50.0
const ZONE_SIZE: Vector2 = Vector2(2800, 700)
const VIEW_HEIGHT: float = 700.0 # The base zoom shows this many px of height.
const FALL_MARGIN: float = 30.0 # Below the zone bottom + this = fall death.
const MAX_ZOOM: float = 2.0 # Mouse wheel: zoom in only, back down to the base view.
const DEV_STAGE: String = "dev"

const WORLDS: Array[Dictionary] = [
	{"id": 1, "title": "월드 1", "stages": ["1-1", "1-2", "1-3", "1-4", "1-5", "1-6"]},
	{"id": 2, "title": "월드 2", "stages": []},
]


## "(월드1) 1 - 1" for stage "1-1" (user decision 2026-10-14: numbers only).
static func stage_title(stage_id: String) -> String:
	if stage_id == DEV_STAGE:
		return "개발자 스테이지"
	var parts: PackedStringArray = stage_id.split("-")
	return "(월드%s) %s - %s" % [parts[0], parts[0], parts[1]] if parts.size() == 2 else stage_id


static func zone_count(stage_id: String) -> int:
	return zones(stage_id).size()


## Zone layouts of a Stage, in play order.
static func zones(stage_id: String) -> Array[Dictionary]:
	match stage_id:
		# World 1 (SA6, docs/single_adventure_world1.md): one new thing per stage.
		# 1-1 Graph bridges (difficulty 3, docs/adventure_difficulty_plan.md):
		# spike pits under every bridge, a jump onto a higher step, a ceiling
		# over the climb (a too-steep slope hits it) and a second bridge in each
		# zone; the last zone adds a gentle third slope.
		"1-1":
			return [
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 900, 60), Rect2(1200, 640, 550, 60), Rect2(1870, 600, 930, 100)],
					"voids": [Rect2(900, 640, 300, 60), Rect2(1750, 640, 120, 60)],
					"traps": [Rect2(900, 660, 300, 40), Rect2(1750, 660, 120, 40)],
					"door": {"position": Vector2(2700, 600), "final": false},
					"edit_points": [{"id": "1-1/a", "kind": "normal", "position": Vector2(830, 640), "origin": Vector2(900, 640), "x_max": 6.0}],
					"flags": [Vector2(1500, 640)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 1000, 60), Rect2(1400, 540, 600, 160), Rect2(2300, 540, 500, 160), Rect2(1000, 380, 400, 30)],
					"voids": [Rect2(1000, 640, 400, 60), Rect2(2000, 540, 300, 160)],
					"traps": [Rect2(1000, 660, 400, 40), Rect2(2000, 660, 300, 40)],
					"door": {"position": Vector2(2700, 540), "final": false},
					"edit_points": [{"id": "1-1/b", "kind": "normal", "position": Vector2(930, 640), "origin": Vector2(1000, 640), "x_max": 8.0},
						{"id": "1-1/b2", "kind": "normal", "position": Vector2(1930, 540), "origin": Vector2(2000, 540), "x_max": 6.0}],
					"flags": [Vector2(800, 640), Vector2(1700, 540)]},
				{"spawn": Vector2(200, 360),
					"solids": [Rect2(0, 440, 600, 260), Rect2(900, 540, 400, 160), Rect2(1600, 390, 500, 310), Rect2(2500, 340, 300, 360), Rect2(2150, 250, 300, 30)], # R2: a ceiling over the last slope.
					"voids": [Rect2(2100, 390, 400, 310)],
					"traps": [Rect2(600, 660, 300, 40), Rect2(1300, 660, 300, 40), Rect2(2100, 660, 400, 40)],
					"door": {"position": Vector2(2700, 340), "final": true},
					"edit_points": [{"id": "1-1/c", "kind": "normal", "position": Vector2(530, 440), "origin": Vector2(600, 440), "x_max": 6.0},
						{"id": "1-1/d", "kind": "normal", "position": Vector2(1230, 540), "origin": Vector2(1300, 540), "x_max": 6.0},
						{"id": "1-1/e", "kind": "normal", "position": Vector2(2030, 390), "origin": Vector2(2100, 390), "x_max": 8.0}],
					"flags": [Vector2(1000, 540), Vector2(1900, 390)]},
			]
		# 1-2 Devices and objects (difficulty 4): the box carried over a drawn
		# bridge across a spike pit onto its plate, the ball rolled down a drawn
		# slope, then a second bridge; arrows while drawing, a lever that stops
		# one launcher and a second one only R (block) gets past.
		"1-2":
			return [
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 1150, 60), Rect2(1350, 640, 1450, 60)],
					"voids": [Rect2(1150, 640, 200, 60)],
					"traps": [Rect2(1150, 660, 200, 40)],
					"door": {"position": Vector2(2700, 640), "final": false},
					"edit_points": [{"id": "1-2/z", "kind": "normal", "position": Vector2(850, 640), "origin": Vector2(1150, 640), "x_max": 4.0}],
					"levers": [{"id": "l1", "position": Vector2(500, 640)}],
					"gates": [{"rect": Rect2(700, 440, 40, 200), "needs": ["l1"]}, {"rect": Rect2(1700, 440, 40, 200), "needs": ["p1"]}],
					"boxes": [Vector2(1000, 620)],
					"plates": [{"id": "p1", "position": Vector2(1450, 640)}],
					"flags": [Vector2(900, 640)]},
				{"spawn": Vector2(200, 310),
					"solids": [Rect2(0, 390, 900, 310), Rect2(1650, 665, 170, 35), Rect2(1820, 590, 480, 110), Rect2(2500, 590, 300, 110)], # The plate fills a 25 px dip: the light ball stays on it (2026-10-18).
					"voids": [Rect2(900, 640, 750, 60), Rect2(2300, 590, 200, 110)],
					"traps": [Rect2(2300, 660, 200, 40)],
					"door": {"position": Vector2(2700, 590), "final": false},
					"edit_points": [{"id": "1-2/a", "kind": "normal", "position": Vector2(830, 390), "origin": Vector2(900, 390), "x_max": 15.0},
						{"id": "1-2/c", "kind": "normal", "position": Vector2(2250, 590), "origin": Vector2(2300, 590), "x_max": 4.0}],
					"balls": [Vector2(500, 372)],
					"plates": [{"id": "p2", "position": Vector2(1735, 665), "width": 170.0}],
					"gates": [{"rect": Rect2(2200, 390, 40, 200), "needs": ["p2"]}],
					"flags": [Vector2(2100, 590)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 800, 60), Rect2(780, 590, 20, 50), Rect2(1300, 640, 1500, 60)],
					"voids": [Rect2(800, 640, 500, 60)], "traps": [Rect2(800, 660, 500, 40)],
					"door": {"position": Vector2(2700, 640), "final": true},
					"edit_points": [{"id": "1-2/b", "kind": "normal", "position": Vector2(700, 640), "origin": Vector2(800, 640), "x_max": 10.0}],
					"levers": [{"id": "l3", "position": Vector2(1500, 640)}],
					"launchers": [{"position": Vector2(2790, 615), "angle": 180.0, "period": 120, "offset": 30, "speed": 360.0, "off_when": ["l3"]},
						{"position": Vector2(2790, 600), "angle": 180.0, "period": 150, "offset": 75, "speed": 340.0}],
					"flags": [Vector2(1400, 640)]},
			]
		# 1-3 Edit point kinds (difficulty 4): crumbling and spike bridges over
		# spike pits with arrows from the right, the box carried up the 6-unit
		# cliff on the auto-move Graph onto a plate, then a spike bridge with one
		# long stretch to jump (R2: the range bridge is out, user decision
		# 2026-10-20) and two crumbling bridges (the last one up to the exit).
		"1-3":
			return [
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 500, 60), Rect2(900, 640, 300, 60), Rect2(1600, 640, 1200, 60)],
					"voids": [Rect2(500, 640, 400, 60), Rect2(1200, 640, 400, 60)],
					"traps": [Rect2(500, 660, 400, 40), Rect2(1200, 660, 400, 40)],
					"door": {"position": Vector2(2700, 640), "final": false},
					"edit_points": [{"id": "1-3/a", "kind": "crumble", "position": Vector2(440, 640), "origin": Vector2(500, 640), "x_max": 8.0},
						{"id": "1-3/b", "kind": "spike", "position": Vector2(1140, 640), "origin": Vector2(1200, 640), "x_max": 8.0, "spikes": [Vector2(2, 3), Vector2(7, 8)]}],
					"launchers": [{"position": Vector2(2790, 615), "angle": 180.0, "period": 140, "offset": 60, "speed": 340.0}],
					"flags": [Vector2(1000, 640)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 900, 60), Rect2(900, 340, 1900, 360)], "traps": [],
					"door": {"position": Vector2(2700, 340), "final": false},
					"edit_points": [{"id": "1-3/c", "kind": "auto", "position": Vector2(630, 640), "origin": Vector2(700, 640), "x_max": 5.0}],
					"boxes": [Vector2(400, 620)],
					"plates": [{"id": "pa", "position": Vector2(1500, 340)}],
					"gates": [{"rect": Rect2(1800, 140, 40, 200), "needs": ["pa"]}],
					"flags": [Vector2(1200, 340)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 600, 60), Rect2(925, 640, 375, 60), Rect2(1700, 640, 400, 60), Rect2(2400, 590, 400, 110)],
					"voids": [Rect2(600, 640, 325, 60), Rect2(1300, 640, 400, 60), Rect2(2100, 640, 300, 60)],
					"traps": [Rect2(600, 660, 325, 40), Rect2(1300, 660, 400, 40), Rect2(2100, 660, 300, 40)],
					"door": {"position": Vector2(2700, 590), "final": true},
					"edit_points": [{"id": "1-3/d", "kind": "spike", "position": Vector2(540, 640), "origin": Vector2(600, 640), "x_max": 7.0, "spikes": [Vector2(2, 4.5)]},
						{"id": "1-3/e", "kind": "crumble", "position": Vector2(1240, 640), "origin": Vector2(1300, 640), "x_max": 8.0},
						{"id": "1-3/f", "kind": "crumble", "position": Vector2(2030, 640), "origin": Vector2(2100, 640), "x_max": 6.0}],
					"flags": [Vector2(1050, 640), Vector2(1900, 640)]},
			]
		# 1-4 Graph roles (difficulty 5): a wire through two terminals, then a
		# crumbling bridge and a spike gap up a step; three towers chained, a lever gate and the
		# box onto a plate over a drawn bridge; the wind lifts player and box to
		# the high plate, then the ball set down on a live floor wire cuts it.
		"1-4":
			return [
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 1800, 60), Rect2(2100, 640, 200, 60), Rect2(2420, 600, 380, 100)],
					"voids": [Rect2(1800, 640, 300, 60), Rect2(2300, 640, 120, 60)], "traps": [Rect2(1800, 660, 300, 40), Rect2(2300, 660, 120, 40)],
					"door": {"position": Vector2(2700, 600), "final": false},
					"edit_points": [{"id": "1-4/a", "kind": "normal", "position": Vector2(580, 640), "origin": Vector2(650, 640), "x_max": 10.0},
						{"id": "1-4/g", "kind": "crumble", "position": Vector2(1730, 640), "origin": Vector2(1800, 640), "x_max": 6.0}],
					"towers": [{"id": "t1", "position": Vector2(700, 640), "terminal": Vector2(700, 540), "source": true},
						{"id": "t2", "position": Vector2(1100, 640), "terminal": Vector2(1100, 440)}],
					"gates": [{"rect": Rect2(1500, 0, 40, 640), "needs": ["t2"]}], # Full height: no jumping over from a simple Graph (Codex review SA6).
					"flags": [Vector2(1650, 640)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 2250, 60), Rect2(2400, 640, 400, 60)],
					"voids": [Rect2(2250, 640, 150, 60)], "traps": [Rect2(2250, 660, 150, 40)],
					"door": {"position": Vector2(2700, 640), "final": false},
					"edit_points": [{"id": "1-4/b", "kind": "normal", "position": Vector2(380, 640), "origin": Vector2(450, 640), "x_max": 6.0},
						{"id": "1-4/c", "kind": "normal", "position": Vector2(590, 640), "origin": Vector2(650, 640), "x_max": 10.0},
						{"id": "1-4/h", "kind": "normal", "position": Vector2(2080, 640), "origin": Vector2(2250, 640), "x_max": 3.0}],
					"towers": [{"id": "t1", "position": Vector2(500, 640), "terminal": Vector2(500, 540), "source": true},
						{"id": "t2", "position": Vector2(700, 640), "terminal": Vector2(700, 440)},
						{"id": "t3", "position": Vector2(1100, 640), "terminal": Vector2(1100, 540)}],
					"levers": [{"id": "l2", "position": Vector2(1700, 640)}],
					"boxes": [Vector2(2150, 620)],
					"plates": [{"id": "pb", "position": Vector2(2500, 640)}],
					"gates": [{"rect": Rect2(1400, 0, 40, 640), "needs": ["t3"]}, {"rect": Rect2(2000, 440, 40, 200), "needs": ["l2"]},
						{"rect": Rect2(2600, 440, 40, 200), "needs": ["pb"]}],
					"flags": [Vector2(1600, 640)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 1500, 60), Rect2(1500, 340, 1120, 360), Rect2(2620, 300, 180, 400)], "traps": [],
					"door": {"position": Vector2(2700, 300), "final": true},
					"edit_points": [{"id": "1-4/d", "kind": "normal", "position": Vector2(1180, 640), "origin": Vector2(1250, 640), "x_max": 6.0}],
					"boxes": [Vector2(700, 620)],
					"balls": [Vector2(2180, 322)],
					"plates": [{"id": "pw", "position": Vector2(1850, 340)}],
					"gates": [{"rect": Rect2(2100, 140, 40, 200), "needs": ["pw"]}],
					"towers": [{"id": "tw", "position": Vector2(2280, 340), "terminal": Vector2(2280, 325), "source": true}],
					"fixed_wires": [{"id": "1-4/wire", "origin": Vector2(2280, 325), "x_max": 6.6, "formula": "0"}],
					"flags": [Vector2(1650, 340)]},
			]
		# 1-5 Devices (difficulty 5; spike pits, a spike gap up a step at the end
		# of zones 1-2). R2 (2026-10-20): zone 1 the dial moves the valley of
		# (x − a)²/32 − 0.5 onto the extremum switch (a = 4) where the box is left
		# to hold the gate, then the repair bridge; zone 2 gravity over a tall
		# wall and an A/B bridge; zone 3 the tangent bridge (stand at x0 = 3 …
		# 3.75 on 1.5 − 3(x − 4)²/32, ends 37°: further left hits the spiked
		# strip, further right meets the ledge's face too low) and the area lift
		# (T1-F, user 2026-10-20: target area 7 — under 0.5x only [1.5, 5.5] with
		# half-unit handles — stops the lift at the door's sill and opens the
		# door in the wall on the ledge; a wrong area rises by itself, [0, 6] = 9
		# units into the spikes above, a small one falls short).
		"1-5":
			return [
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 600, 60), Rect2(1000, 640, 300, 60), Rect2(1700, 640, 500, 60), Rect2(2320, 600, 480, 100)],
					"voids": [Rect2(600, 640, 400, 60), Rect2(1300, 640, 400, 60), Rect2(2200, 640, 120, 60)],
					"traps": [Rect2(600, 680, 400, 20), Rect2(1300, 680, 400, 20), Rect2(2200, 660, 120, 40)], # The dial valley and the repaired 0.5sin(x) dip 25 px: their pits' spikes sit lower.
					"door": {"position": Vector2(2700, 600), "final": false},
					"edit_points": [],
					"boxes": [Vector2(100, 620)], # Behind the start: not pushed along the way.
					"dials": [{"id": "d1", "position": Vector2(450, 640), "origin": Vector2(600, 640), "x_max": 8.0,
						"template": "(x-{a})^2/32-0.5", "value": 0.0, "min": -2.0, "max": 8.0}],
					"extremum_switches": [{"id": "e1", "dial": "d1", "x": 4.0}],
					"gates": [{"rect": Rect2(1060, 0, 40, 640), "needs": ["e1"]}],
					"repairs": [{"id": "r1", "position": Vector2(1150, 640), "origin": Vector2(1300, 640), "x_max": 8.0,
						"a": 0.5, "h": 0.0, "k": -2.0, "f": "tan", "broken": "k"}],
					"flags": [Vector2(1030, 640)],
					"object_spawns": [Vector2(500, 618)]}, # A lost box comes back on the start floor, clear of the gate and the flag (review R2-3).
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 1500, 60), Rect2(0, 0, 1500, 60), Rect2(1000, 160, 40, 480), Rect2(1900, 640, 400, 60), Rect2(2420, 600, 380, 100)],
					"voids": [Rect2(1500, 640, 400, 60), Rect2(2300, 640, 120, 60)],
					"traps": [Rect2(1500, 660, 400, 40), Rect2(2300, 660, 120, 40)],
					"door": {"position": Vector2(2700, 600), "final": false},
					"edit_points": [],
					"gravity_devices": [{"position": Vector2(600, 640)}, {"position": Vector2(1250, 60), "up": true}],
					"levers": [{"id": "ab", "position": Vector2(1430, 640)}],
					"phase_graphs": [{"origin": Vector2(1500, 640), "x_max": 8.0, "formula": "3", "group": "A", "lever": "ab"},
						{"origin": Vector2(1500, 640), "x_max": 8.0, "formula": "0", "group": "B", "lever": "ab"}],
					"flags": [Vector2(1330, 640)]},
				{"spawn": Vector2(150, 560),
					"solids": [Rect2(0, 640, 700, 60), Rect2(1100, 465, 300, 235), Rect2(1400, 640, 750, 60), Rect2(2150, 290, 650, 410), Rect2(2160, 0, 48, 194)], # The last: the wall over the area door.
					"voids": [Rect2(700, 640, 400, 60)],
					"traps": [Rect2(700, 660, 400, 40), Rect2(850, 380, 250, 20), Rect2(2040, 180, 120, 20)],
					"door": {"position": Vector2(2700, 290), "final": true},
					"edit_points": [],
					"tangents": [{"id": "t1", "origin": Vector2(300, 640), "x_max": 8.0, "formula": "1.5-3*(x-4)^2/32", "shown": "1.5 − 3(x − 4)²/32", "reach": 16.0}],
					"area_lifts": [{"id": "a1", "origin": Vector2(1550, 640), "x_max": 6.0, "formula": "0.5x", "shown": "0.5x", "range": Vector2(0, 1),
						"handles": [Vector2(1440, 640), Vector2(1520, 640)], "lift": Rect2(2050, 640, 100, 20),
						"target": 7.0, "door": Rect2(2160, 194, 48, 96)}],
					"flags": [Vector2(240, 640), Vector2(1250, 465)]}, # Flag 1 on the floor before the hill (review R2-3).
			]
		# 1-6 All together (difficulty 6: two cannon targets at different angles,
		# then (R2) a tangent bridge from the small hill up to the raised far side
		# under spikes — x0 = 1.75 … 2.5 on 1 − (x − 2.5)²/6.25 —, arrows on the high ledge while the box goes onto its plate): the cannon opens a gate, a box sent through the
		# linked door to a high plate, then (hard on purpose, user decision
		# 2026-10-14) the clone's head and plate, and a live wire the wind path
		# crosses: float the box up first; it drops onto the shelf inside the
		# wire (or off the high ledge's wall) and cuts it, then ride the same
		# wind. Wind 0.5x ~ 0.8x works; the wire starts at the path's start.
		"1-6":
			return [
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 1700, 60), Rect2(1950, 540, 850, 160)],
					"voids": [Rect2(1700, 640, 250, 60)], "traps": [Rect2(1700, 660, 250, 40), Rect2(1800, 420, 150, 20)],
					"door": {"position": Vector2(2700, 540), "final": false},
					"edit_points": [],
					"tangents": [{"id": "t6", "origin": Vector2(1450, 640), "x_max": 5.0, "formula": "1-(x-2.5)^2/6.25", "shown": "1 − (x − 2.5)²/6.25", "reach": 10.0}],
					"cannons": [{"id": "c1", "position": Vector2(400, 640)}],
					"cannon_targets": [{"id": "tc", "position": Vector2(800, 250)}, {"id": "tc2", "position": Vector2(545, 200)}],
					"gates": [{"rect": Rect2(1200, 440, 40, 200), "needs": ["tc"]}, {"rect": Rect2(1400, 440, 40, 200), "needs": ["tc2"]}],
					"flags": [Vector2(1400, 640)]},
				{"spawn": Vector2(200, 560),
					"solids": [Rect2(0, 640, 2100, 60), Rect2(2100, 340, 700, 360)], "traps": [],
					"door": {"position": Vector2(2730, 340), "final": false},
					"edit_points": [],
					"portals": [{"id": "A", "position": Vector2(1700, 640), "pair": "B", "dir": Vector2.RIGHT},
						{"id": "B", "position": Vector2(2250, 340), "pair": "A", "dir": Vector2.RIGHT}],
					"boxes": [Vector2(1400, 620)],
					"plates": [{"id": "pp", "position": Vector2(2450, 340)}],
					"launchers": [{"position": Vector2(2580, 325), "angle": 180.0, "period": 110, "offset": 20, "speed": 300.0}], # Arrows along the ledge (R, or the box held as a shield).
					"gates": [{"rect": Rect2(2600, 140, 40, 200), "needs": ["pp"]}],
					"flags": [Vector2(1200, 640)]},
				{"spawn": Vector2(150, 560),
					"solids": [Rect2(0, 640, 1000, 60), Rect2(1000, 520, 1800, 180), Rect2(1990, 330, 160, 20), Rect2(2150, 235, 650, 465)], "traps": [],
					"door": {"position": Vector2(2720, 235), "final": true},
					"edit_points": [{"id": "1-6/b", "kind": "normal", "position": Vector2(1540, 520), "origin": Vector2(1600, 520), "x_max": 8.0}],
					"clone_devices": [{"button": Vector2(250, 640), "machine": Vector2(420, 640)}],
					"plates": [{"id": "pc", "position": Vector2(750, 640)}],
					"gates": [{"rect": Rect2(1250, 320, 40, 200), "needs": ["pc"]}],
					"towers": [{"id": "ts", "position": Vector2(1600, 520), "terminal": Vector2(1600, 310), "source": true}],
					"fixed_wires": [{"id": "1-6/wire", "origin": Vector2(1600, 310), "x_max": 11.0, "formula": "0"}],
					"boxes": [Vector2(1480, 500)],
					"flags": [Vector2(1400, 520)]},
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
				# R2 devices (2026-10-20): the dial moves the valley of
				# 0.03125(x − a)² − 0.5 onto the extremum switch (a = 4; the box rests
				# there and holds the gate), the tangent at the hill's top is the
				# level bridge to the ledge, the area of 0.5 + 0.25x over [0, 4] = 4
				# lifts 4 units (onto the far ledge).
				{"spawn": Vector2(100, 560),
					"solids": [Rect2(0, 640, 300, 60), Rect2(700, 640, 700, 60), Rect2(1700, 540, 200, 160), Rect2(1900, 640, 500, 60), Rect2(2400, 440, 400, 260)],
					"voids": [Rect2(300, 640, 400, 60), Rect2(1400, 640, 300, 60)],
					"traps": [Rect2(300, 680, 400, 20), Rect2(1400, 660, 300, 40)],
					"door": {"position": Vector2(2700, 440), "final": false},
					"edit_points": [],
					"boxes": [Vector2(220, 620)],
					"dials": [{"id": "dx", "position": Vector2(120, 640), "origin": Vector2(300, 640), "x_max": 8.0,
						"template": "(x-{a})^2/32-0.5", "value": 0.0, "min": -2.0, "max": 8.0}],
					"extremum_switches": [{"id": "e1", "dial": "dx", "x": 4.0}],
					"gates": [{"rect": Rect2(800, 440, 40, 200), "needs": ["e1"]}],
					"tangents": [{"id": "tg", "origin": Vector2(1000, 640), "x_max": 8.0, "formula": "2-0.125*(x-4)^2", "shown": "2 − (x − 4)²/8", "reach": 14.0}],
					"area_lifts": [{"id": "al", "origin": Vector2(2080, 640), "x_max": 4.0, "formula": "0.5+0.25x", "range": Vector2(0, 1),
						"handles": [Vector2(1950, 640), Vector2(2040, 640)], "lift": Rect2(2300, 640, 100, 20), "shown": "0.25x + 0.5"}],
					"flags": [Vector2(950, 640), Vector2(1800, 540)]},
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
