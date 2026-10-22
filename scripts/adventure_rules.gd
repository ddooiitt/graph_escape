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
## D2 (2026-10-18): World 1 zones run twice as long. The part from x 2800 on
## (section B, `_section_b`) joins the original zone (section A) behind a flag
## both players must touch. Tests that only cover section A set this.
static var section_a_only: bool = false


static func set_section_a_only(on: bool) -> void:
	section_a_only = on
const SECTION_B_SIZE: Vector2 = Vector2(5600, 700)


static func zone_layout(zone_id: String) -> Dictionary:
	var base: Dictionary = _zone_base(zone_id)
	var extra: Dictionary = {} if section_a_only else _section_b(zone_id)
	if base.is_empty() or extra.is_empty():
		return base
	var joined: Dictionary = base.duplicate(true)
	joined["size"] = SECTION_B_SIZE
	joined["door"] = extra["door"]
	joined["flags"] = extra["flags"]
	if extra.has("bomb_launchers"):
		# D4 (user 2026-10-18): keys 1·2·3 name the launchers, so section B takes
		# over the ids it uses (9-2: 1 and 3 move there, section A keeps 2).
		var taken: Array = []
		for pad: Dictionary in extra["bomb_launchers"]:
			taken.append(int(pad["id"]))
		var kept: Array = []
		for pad: Dictionary in joined.get("bomb_launchers", []):
			if int(pad["id"]) not in taken:
				kept.append(pad)
		joined["bomb_launchers"] = kept
	for key: String in ["solids", "traps", "voids", "edit_points", "launchers", "spears", "towers", "plates", "levers", "gates", "fixed_wires", "dials", "repairs", "phase_graphs",
			"portals", "boxes", "balls", "bombs", "bomb_launchers", "bomb_targets", "clone_devices"]:
		if extra.has(key):
			var list: Array = (joined.get(key, []) as Array).duplicate(true)
			list.append_array(extra[key])
			joined[key] = list
	return joined


## Section B of a World 1 zone (difficulty pass D2, docs/adventure_difficulty_plan.md):
## stage 1 → 4, stage 2 → 6, 3-1 → 7 (user decision 2026-10-18). Same units as
## the zones: 50 px, each Graph's y = 0 at its pencil's region origin.
static func _section_b(zone_id: String) -> Dictionary:
	match zone_id:
		# Two spike pits split by a pillar, one pencil each (both draw); a step
		# 120 px up: one climbs on the other's head and draws the ramp down.
		"1-1":
			return {"flags": [Vector2(2650, 490)], "door": {"position": Vector2(5500, 370), "final": false},
				"solids": [Rect2(2800, 490, 150, 210), Rect2(3250, 440, 100, 260), Rect2(3750, 490, 750, 210), Rect2(4500, 370, 1100, 330)],
				"voids": [Rect2(2950, 490, 300, 210), Rect2(3350, 490, 400, 210)],
				"traps": [Rect2(2950, 660, 300, 40), Rect2(3350, 660, 400, 40), Rect2(3450, 380, 200, 20)], # R2: spikes over the second pit.
				"edit_points": [{"id": "1-1/edit/1", "position": Vector2(2900, 490), "origin": Vector2(2950, 490), "x_max": 6.0},
					{"id": "1-1/edit/2", "position": Vector2(3290, 440), "origin": Vector2(3350, 440), "x_max": 8.0},
					{"id": "1-1/edit/3", "position": Vector2(4560, 370), "origin": Vector2(4200, 490), "x_max": 6.0}]}
		# A slope under a ceiling slab (too steep hits it), a long way down, then
		# a narrow landing and a jump onto the door step.
		"1-2":
			return {"flags": [Vector2(2600, 640)], "door": {"position": Vector2(5500, 600), "final": false},
				"solids": [Rect2(2800, 640, 100, 60), Rect2(2900, 470, 500, 30), Rect2(3400, 540, 300, 160), Rect2(4300, 640, 80, 60), Rect2(4540, 600, 1060, 100)],
				"voids": [Rect2(2900, 640, 500, 60), Rect2(3700, 540, 600, 160), Rect2(4380, 640, 160, 60)],
				"traps": [Rect2(2900, 660, 500, 40), Rect2(3700, 660, 600, 40), Rect2(4380, 660, 160, 40)],
				"edit_points": [{"id": "1-2/edit/2", "position": Vector2(2850, 640), "origin": Vector2(2900, 640), "x_max": 10.0},
					{"id": "1-2/edit/3", "position": Vector2(3650, 540), "origin": Vector2(3700, 540), "x_max": 12.0}]}
		# Two-step bridge: the second pencil stands on a small floating ledge
		# the first bridge reaches; spikes hang over the second bridge.
		"1-3":
			return {"flags": [Vector2(2650, 340)], "door": {"position": Vector2(5500, 390), "final": true},
				"solids": [Rect2(2800, 340, 100, 360), Rect2(3400, 290, 100, 20), Rect2(4000, 390, 1600, 310)],
				"voids": [Rect2(2900, 340, 1100, 360)],
				"traps": [Rect2(2900, 660, 1100, 40), Rect2(3500, 180, 500, 20)],
				"edit_points": [{"id": "1-3/edit/1", "position": Vector2(2850, 340), "origin": Vector2(2900, 340), "x_max": 10.0},
					{"id": "1-3/edit/2", "position": Vector2(3450, 290), "origin": Vector2(3500, 290), "x_max": 10.0}]}
		# A 19-unit bridge under falling arrows and a shot at the editor, then
		# a second bridge under another column (block from above).
		"2-1":
			return {"flags": [Vector2(2650, 540)], "door": {"position": Vector2(5500, 540), "final": false},
				"solids": [Rect2(2800, 540, 150, 160), Rect2(3900, 540, 700, 160), Rect2(4900, 540, 700, 160)],
				"voids": [Rect2(2950, 540, 950, 160), Rect2(4600, 540, 300, 160)],
				"traps": [Rect2(2950, 660, 950, 40), Rect2(4600, 660, 300, 40)],
				"edit_points": [{"id": "2-1/edit/1", "position": Vector2(2900, 540), "origin": Vector2(2950, 540), "x_max": 19.0},
					{"id": "2-1/edit/2", "position": Vector2(4550, 540), "origin": Vector2(4600, 540), "x_max": 6.0}],
				"launchers": [{"position": Vector2(3500, 8), "aim": "2-1/edit/1", "period": 180, "offset": 120, "speed": 360.0},
					{"position": Vector2(3300, 8), "angle": -90.0, "period": 150, "offset": 40, "speed": 360.0},
					{"position": Vector2(3650, 8), "angle": -90.0, "period": 150, "offset": 115, "speed": 360.0},
					{"position": Vector2(4750, 8), "angle": -90.0, "period": 140, "offset": 70, "speed": 380.0}]}
		# Three pencils up two pillars (4 then 6 units) and down to the far floor;
		# the editor on pillar 1 is shot at, arrows sweep the top of pillar 2.
		"2-2":
			return {"flags": [Vector2(2600, 640)], "door": {"position": Vector2(5500, 640), "final": false},
				"solids": [Rect2(2800, 640, 100, 60), Rect2(3400, 440, 100, 260), Rect2(4000, 340, 100, 360), Rect2(4700, 640, 900, 60)],
				"traps": [Rect2(2900, 660, 500, 40), Rect2(3500, 660, 500, 40), Rect2(4100, 660, 600, 40), Rect2(3650, 230, 250, 20), Rect2(4400, 380, 250, 20)], # R2: spikes over two bridges (an arched one hits them).
				"edit_points": [{"id": "2-2/edit/2", "position": Vector2(2850, 640), "origin": Vector2(2900, 640), "x_max": 10.0},
					{"id": "2-2/edit/3", "position": Vector2(3460, 440), "origin": Vector2(3500, 440), "x_max": 10.0},
					{"id": "2-2/edit/4", "position": Vector2(4060, 340), "origin": Vector2(4100, 340), "x_max": 12.0}],
				# T3-F1 (user 2026-10-22): the ceiling launcher left of the spiked
				# bridge (it was right over it; its arrows grazed the ledge's corner).
				"launchers": [{"position": Vector2(3560, 8), "aim": "2-2/edit/3", "period": 170, "offset": 150, "speed": 400.0},
					{"position": Vector2(5592, 315), "angle": 180.0, "period": 190, "offset": 90, "speed": 400.0}]}
		# A long climb to a high ledge, then two jumps over a narrow platform,
		# arrows from the right at ledge height and from above.
		"2-3":
			return {"flags": [Vector2(2650, 340)], "door": {"position": Vector2(5500, 240), "final": true},
				"solids": [Rect2(2800, 340, 100, 360), Rect2(3700, 240, 500, 460), Rect2(4360, 240, 80, 460), Rect2(4600, 240, 1000, 460)],
				"voids": [Rect2(2900, 340, 800, 360), Rect2(4200, 240, 160, 460), Rect2(4440, 240, 160, 460)],
				"traps": [Rect2(2900, 660, 800, 40), Rect2(4200, 660, 160, 40), Rect2(4440, 660, 160, 40)],
				"edit_points": [{"id": "2-3/edit/1", "position": Vector2(2850, 340), "origin": Vector2(2900, 340), "x_max": 16.0}],
				"launchers": [{"position": Vector2(5592, 215), "angle": 180.0, "period": 160, "offset": 60, "speed": 400.0},
					{"position": Vector2(4400, 8), "angle": -90.0, "period": 130, "offset": 30, "speed": 380.0}]}
		# A second spear field under a lower spiked ceiling, a pillar in the
		# middle for the second pencil, arrows from the right above head height.
		"3-1":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 640), "final": false},
				"solids": [Rect2(2800, 640, 100, 60), Rect2(2900, 0, 1800, 450), Rect2(3700, 590, 100, 110), Rect2(4700, 640, 900, 60)],
				"traps": [Rect2(2900, 660, 800, 40), Rect2(3800, 660, 900, 40), Rect2(2900, 450, 1800, 20)],
				"edit_points": [{"id": "3-1/edit/1", "position": Vector2(2850, 640), "origin": Vector2(2900, 640), "x_max": 16.0, "y_max": 3.0},
					{"id": "3-1/edit/2", "position": Vector2(3760, 590), "origin": Vector2(3800, 590), "x_max": 18.0, "y_max": 2.0}],
				"spears": [{"x": 3110.0, "count": 3, "height": 2.0, "phase": 0},
					{"x": 3450.0, "count": 3, "height": 2.4, "phase": 120},
					{"x": 4110.0, "count": 3, "height": 1.6, "phase": 60},
					{"x": 4450.0, "count": 3, "height": 2.2, "phase": 180}],
				"launchers": [{"position": Vector2(5592, 595), "angle": 180.0, "period": 200, "offset": 100, "speed": 360.0}]}
		# --- World 2 (stage 4 → 4, 5 → 7, 6-1 → 8; 6-2, 6-3 as they are) ---
		# A wire through terminals at two heights (y = 0.3x + 2), a plate pair
		# gate (hold it for each other), a spike pit bridge (simple role again).
		"4-1":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 640), "final": false},
				"solids": [Rect2(2800, 640, 1700, 60), Rect2(4800, 640, 800, 60)],
				"voids": [Rect2(4500, 640, 300, 60)], "traps": [Rect2(4500, 660, 300, 40)],
				"edit_points": [{"id": "4-1/edit/2", "position": Vector2(2900, 640), "origin": Vector2(2950, 640), "x_max": 12.0},
					{"id": "4-1/edit/3", "position": Vector2(4450, 640), "origin": Vector2(4500, 640), "x_max": 6.0}],
				"towers": [{"id": "s2", "position": Vector2(2950, 640), "terminal": Vector2(2950, 540), "source": true},
					{"id": "r2", "position": Vector2(3450, 640), "terminal": Vector2(3450, 390)}],
				"plates": [{"id": "qa", "position": Vector2(3900, 640)}, {"id": "qb", "position": Vector2(4300, 640)}],
				"gates": [{"rect": Rect2(3700, 0, 40, 640), "needs": ["r2"]}, {"rect": Rect2(4100, 0, 40, 640), "any": ["qa", "qb"]}]}
		# R2 (2026-10-20): two wires instead of three (y = x/3 + 2, then a long
		# one through terminals 4 and 5 units up, y = x/16 + 4: its editor is
		# shot at, the partner shields), then a spike Graph over a pit (hop the spikes).
		"4-2":
			return {"flags": [Vector2(2600, 640)], "door": {"position": Vector2(5500, 640), "final": false},
				"solids": [Rect2(2800, 640, 1800, 60), Rect2(4900, 640, 700, 60)],
				"voids": [Rect2(4600, 640, 300, 60)], "traps": [Rect2(4600, 660, 300, 40)],
				"edit_points": [{"id": "4-2/edit/2", "position": Vector2(2900, 640), "origin": Vector2(2950, 640), "x_max": 6.0},
					{"id": "4-2/edit/3", "position": Vector2(3200, 640), "origin": Vector2(3250, 640), "x_max": 16.0},
					{"id": "4-2/edit/4", "kind": "spike", "position": Vector2(4550, 640), "origin": Vector2(4600, 640), "x_max": 6.0, "spikes": [Vector2(2, 3)]}],
				"towers": [{"id": "u1", "position": Vector2(2950, 640), "terminal": Vector2(2950, 540), "source": true},
					{"id": "u2", "position": Vector2(3250, 640), "terminal": Vector2(3250, 440)},
					{"id": "u4", "position": Vector2(4050, 640), "terminal": Vector2(4050, 390)}],
				"gates": [{"rect": Rect2(4300, 0, 40, 640), "needs": ["u4"]}],
				"launchers": [{"position": Vector2(3400, 8), "aim": "4-2/edit/3", "period": 180, "offset": 100, "speed": 380.0}]}
		# A longer live floor wire under a low ceiling (a plate at each end cuts
		# it while pressed), then a lever-fed source and a last wire (0.3x + 2).
		"4-3":
			return {"flags": [Vector2(2780, 640)], "door": {"position": Vector2(5500, 640), "final": true},
				"solids": [Rect2(2800, 640, 2800, 60), Rect2(3000, 0, 900, 580)],
				"edit_points": [{"id": "4-3/edit/1", "position": Vector2(4340, 640), "origin": Vector2(4400, 640), "x_max": 12.0}],
				"plates": [{"id": "pc", "position": Vector2(2900, 640)}, {"id": "pd", "position": Vector2(4000, 640)}],
				"levers": [{"id": "l6", "position": Vector2(4250, 640)}],
				"towers": [{"id": "ts2", "position": Vector2(3100, 640), "terminal": Vector2(3100, 625), "source": true, "off_when": ["pc", "pd"]},
					{"id": "t7", "position": Vector2(4400, 640), "terminal": Vector2(4400, 540), "source": true, "on_when": ["l6"]},
					{"id": "t8", "position": Vector2(4900, 640), "terminal": Vector2(4900, 390)}],
				"fixed_wires": [{"id": "4-3/wire2", "origin": Vector2(3100, 640), "x_max": 16.0, "formula": "0.3"}],
				"gates": [{"rect": Rect2(5150, 0, 40, 640), "needs": ["t8"]}]}
		# Two plate gates, a spike pit between them (the one not on a plate
		# draws the bridge), then (R2 2026-10-20, no third plate gate) a dial
		# bridge a·x/6 up to the raised far side (a = 1 or 1.5; a spiked strip
		# over its end stops a = 2 and steeper, below 1 meets the far side's face
		# right under the strip: a jump there hits it), arrows from above over the pits.
		"5-1":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 590), "final": false},
				"solids": [Rect2(2800, 640, 600, 60), Rect2(3700, 640, 550, 60), Rect2(4550, 590, 1050, 110)],
				"voids": [Rect2(3400, 640, 300, 60), Rect2(4250, 640, 300, 60)],
				"traps": [Rect2(3400, 660, 300, 40), Rect2(4250, 660, 300, 40), Rect2(4450, 500, 100, 20)],
				"edit_points": [{"id": "5-1/edit/0", "position": Vector2(3350, 640), "origin": Vector2(3400, 640), "x_max": 6.0}],
				"dials": [{"id": "d51", "position": Vector2(4150, 640), "origin": Vector2(4250, 640), "x_max": 6.0,
					"template": "{a}*x/6", "value": -1.0, "min": -2.0, "max": 3.0}],
				"plates": [{"id": "p3a", "position": Vector2(2950, 640)}, {"id": "p3b", "position": Vector2(3250, 640)},
					{"id": "p4a", "position": Vector2(3800, 640)}, {"id": "p4b", "position": Vector2(4050, 640)}],
				"gates": [{"rect": Rect2(3100, 0, 40, 640), "any": ["p3a", "p3b"]}, {"rect": Rect2(3950, 0, 40, 640), "any": ["p4a", "p4b"]}],
				"launchers": [{"position": Vector2(3550, 8), "angle": -90.0, "period": 150, "offset": 50, "speed": 380.0},
					{"position": Vector2(4400, 8), "angle": -90.0, "period": 150, "offset": 125, "speed": 380.0}]}
		# A dial ramp set to an exact value (a = 0.5: 0.125x, one unit up)
		# under a ceiling slab, a repair (tan → sin, a → 0), arrows at both.
		"5-2":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 590), "final": false},
				"solids": [Rect2(2800, 640, 200, 60), Rect2(3000, 470, 400, 30), Rect2(3400, 590, 400, 110), Rect2(4200, 590, 1400, 110)],
				"voids": [Rect2(3000, 640, 400, 60), Rect2(3800, 590, 400, 110)],
				"traps": [Rect2(3000, 660, 400, 40), Rect2(3800, 660, 400, 40)],
				"edit_points": [],
				"dials": [{"id": "d2", "position": Vector2(2900, 640), "origin": Vector2(3000, 640), "x_max": 8.0,
					"template": "{a}*x/4", "value": 2.0, "min": -2.0, "max": 2.0}],
				"repairs": [{"id": "r2", "position": Vector2(3700, 590), "origin": Vector2(3800, 590), "x_max": 8.0,
					"a": 1.0, "h": 0.0, "k": 0.0, "f": "tan", "broken": "a"}],
				"launchers": [{"position": Vector2(5592, 565), "angle": 180.0, "period": 170, "offset": 80, "speed": 380.0},
					{"position": Vector2(3200, 8), "angle": -120.0, "period": 170, "offset": 160, "speed": 380.0}]}
		# Two A/B pairs: one climbs ramp A1 to the ledge lever before the other
		# switches to bridge B1; the ledge lever then turns pair 2 into a bridge.
		"5-3":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 640), "final": true},
				"solids": [Rect2(2800, 640, 150, 60), Rect2(3250, 490, 200, 20), Rect2(4950, 640, 650, 60)],
				"voids": [Rect2(2950, 640, 2000, 60)], "traps": [Rect2(2950, 660, 2000, 40)],
				"edit_points": [],
				"levers": [{"id": "ab2", "position": Vector2(2900, 640)}, {"id": "ab3", "position": Vector2(3350, 490)}],
				"phase_graphs": [{"origin": Vector2(2950, 640), "x_max": 6.0, "formula": "x/2", "group": "A", "lever": "ab2"},
					{"origin": Vector2(2950, 640), "x_max": 20.0, "formula": "0", "group": "B", "lever": "ab2"},
					{"origin": Vector2(3950, 640), "x_max": 20.0, "formula": "-x", "group": "A", "lever": "ab3"},
					{"origin": Vector2(3950, 640), "x_max": 20.0, "formula": "0", "group": "B", "lever": "ab3"}]}
		# Everything: a wire whose editor is shot at, a dial bridge under
		# arrows, a plate pair gate and a spike Graph, in the dark.
		"6-1":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 640), "final": false},
				"solids": [Rect2(2800, 640, 1150, 60), Rect2(4350, 640, 600, 60), Rect2(5350, 640, 250, 60)],
				"voids": [Rect2(3950, 640, 400, 60), Rect2(4950, 640, 400, 60)],
				"traps": [Rect2(3950, 660, 400, 40), Rect2(4950, 660, 400, 40)],
				"edit_points": [{"id": "6-1/edit/2", "position": Vector2(2900, 640), "origin": Vector2(2950, 640), "x_max": 12.0},
					{"id": "6-1/edit/3", "kind": "spike", "position": Vector2(4900, 640), "origin": Vector2(4950, 640), "x_max": 8.0, "spikes": [Vector2(2, 3), Vector2(6, 7)]}],
				"towers": [{"id": "s3", "position": Vector2(2950, 640), "terminal": Vector2(2950, 540), "source": true},
					{"id": "r3", "position": Vector2(3450, 640), "terminal": Vector2(3450, 390)}],
				"dials": [{"id": "d3", "position": Vector2(3850, 640), "origin": Vector2(3950, 640), "x_max": 8.0,
					"template": "{a}*sin(x)", "value": 2.0, "min": -3.0, "max": 3.0}],
				"plates": [{"id": "qc", "position": Vector2(4500, 640)}, {"id": "qd", "position": Vector2(4800, 640)}],
				"gates": [{"rect": Rect2(3700, 0, 40, 640), "needs": ["r3"]}, {"rect": Rect2(4650, 0, 40, 640), "any": ["qc", "qd"]}],
				"launchers": [{"position": Vector2(3200, 8), "aim": "6-1/edit/2", "period": 190, "offset": 120, "speed": 360.0},
					{"position": Vector2(4150, 8), "angle": -90.0, "period": 140, "offset": 60, "speed": 380.0}]}
		# --- World 3 (D4, user decision 2026-10-18: stage 7 → 4, 8 → 8, 9 → 9;
		# 9-3 as it is). World 3 elements plus those of Worlds 1 and 2.
		# Door D leads up to a floating ledge over a spike pit: only from there
		# can the pit be bridged (its pencil is up there), then a plate gate
		# held for each other and a lever behind it. A spiked wall right of the
		# ledge (user 2026-10-18): no jumping from it past the pit, only the bridge.
		"7-1":
			return {"flags": [Vector2(2650, 540)], "door": {"position": Vector2(5500, 540), "final": false},
				"solids": [Rect2(2800, 540, 500, 160), Rect2(3780, 330, 240, 20), Rect2(4020, 0, 40, 350), Rect2(4100, 540, 1500, 160)],
				"voids": [Rect2(3300, 540, 800, 160)], "traps": [Rect2(3300, 660, 800, 40), Rect2(4005, 0, 15, 290)],
				"edit_points": [{"id": "7-1/edit/1", "position": Vector2(3970, 330), "origin": Vector2(3300, 540), "x_max": 16.0}],
				"portals": [{"id": "D", "position": Vector2(3100, 540), "pair": "D2", "dir": Vector2.RIGHT},
					{"id": "D2", "position": Vector2(3830, 330), "pair": "D", "dir": Vector2.RIGHT}],
				"plates": [{"id": "p2", "position": Vector2(4400, 540)}],
				"levers": [{"id": "l2", "position": Vector2(4950, 540)}],
				"gates": [{"rect": Rect2(4700, 0, 40, 540), "any": ["p2", "l2"]}]}
		# Two winds: the first under a spiked ceiling (too steep a path hits it)
		# up onto a pillar, whose lever opens the gate before the second wind's
		# pencil; arrows fall over the second pit.
		"7-2":
			return {"flags": [Vector2(2650, 300)], "door": {"position": Vector2(5500, 150), "final": false},
				"solids": [Rect2(2800, 300, 300, 400), Rect2(3200, 0, 400, 100), Rect2(3700, 200, 350, 500), Rect2(4800, 150, 800, 550)],
				"voids": [Rect2(3100, 300, 600, 400), Rect2(4050, 200, 750, 500)],
				"traps": [Rect2(3100, 660, 600, 40), Rect2(4050, 660, 750, 40), Rect2(3200, 100, 400, 20)],
				"edit_points": [{"id": "7-2/edit/1", "position": Vector2(3050, 300), "origin": Vector2(3100, 300), "x_max": 14.0},
					{"id": "7-2/edit/2", "position": Vector2(4010, 200), "origin": Vector2(4050, 200), "x_max": 16.0}],
				"levers": [{"id": "l2", "position": Vector2(3780, 200)}],
				"gates": [{"rect": Rect2(3920, 0, 30, 200), "needs": ["l2"]}],
				"launchers": [{"position": Vector2(4400, 8), "angle": -90.0, "period": 150, "offset": 60, "speed": 380.0}]}
		# An auto-move slope up a ledge 7.6 units high, a wire on top through two
		# terminals (y = 0.2x + 2) opens the gate below, then a wall with a door.
		"7-3":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 640), "final": true},
				"solids": [Rect2(2800, 640, 300, 60), Rect2(3350, 260, 650, 440), Rect2(4000, 640, 1600, 60), Rect2(4700, 0, 100, 640)],
				"voids": [Rect2(3100, 640, 250, 60)], "traps": [Rect2(3100, 660, 250, 40)],
				"edit_points": [{"id": "7-3/edit/1", "kind": "auto", "position": Vector2(3040, 640), "origin": Vector2(3100, 640), "x_max": 5.0},
					{"id": "7-3/edit/2", "position": Vector2(3460, 260), "origin": Vector2(3400, 260), "x_max": 10.0}],
				"towers": [{"id": "s7", "position": Vector2(3400, 260), "terminal": Vector2(3400, 160), "source": true},
					{"id": "r7", "position": Vector2(3900, 260), "terminal": Vector2(3900, 60)}],
				"gates": [{"rect": Rect2(4300, 0, 40, 640), "needs": ["r7"]}],
				"portals": [{"id": "E", "position": Vector2(4600, 640), "pair": "E2", "dir": Vector2.RIGHT},
					{"id": "E2", "position": Vector2(4900, 640), "pair": "E", "dir": Vector2.RIGHT}]}
		# Two boxes: one stays on the plate (gate), the other held overhead is
		# the step onto the ledge (the one up draws the ramp, 0.64x); then a
		# wind over a spike pit carries the box across onto the far plate.
		"8-1":
			return {"flags": [Vector2(2650, 480)], "door": {"position": Vector2(5500, 190), "final": false},
				"solids": [Rect2(2800, 480, 800, 220), Rect2(3600, 320, 800, 380), Rect2(5000, 190, 600, 510)],
				"voids": [Rect2(4400, 320, 600, 380)], "traps": [Rect2(4400, 660, 600, 40)],
				"edit_points": [{"id": "8-1/edit/1", "position": Vector2(3660, 320), "origin": Vector2(3350, 480), "x_max": 5.0},
					{"id": "8-1/edit/2", "position": Vector2(4350, 320), "origin": Vector2(4400, 320), "x_max": 14.0}],
				"boxes": [Vector2(2900, 460), Vector2(3050, 460)],
				"plates": [{"id": "p2", "position": Vector2(3000, 480)}, {"id": "p3", "position": Vector2(5150, 190)}],
				"gates": [{"rect": Rect2(3200, 0, 40, 480), "any": ["p2"]}, {"rect": Rect2(5300, 0, 40, 190), "any": ["p3"]}],
				"launchers": [{"position": Vector2(4700, 8), "angle": -90.0, "period": 160, "offset": 40, "speed": 380.0}]}
		# One ball on a live floor wire under a low roof (set it down, both
		# cross), then (R2 2026-10-20, not the same wire twice) a wind from the
		# floor up to a ledge 3 units high under a spiked roof (e.g. y = x/2;
		# Ctrl+R), arrows from the right over the ledge.
		"8-2":
			return {"flags": [Vector2(2650, 600)], "door": {"position": Vector2(5500, 450), "final": false},
				"solids": [Rect2(2800, 600, 1500, 100), Rect2(3050, 0, 700, 520), Rect2(4600, 450, 1000, 250)],
				"voids": [Rect2(4300, 600, 300, 100)], "traps": [Rect2(4300, 660, 300, 40), Rect2(4300, 280, 300, 20)],
				"balls": [Vector2(2900, 582)],
				"edit_points": [{"id": "8-2/edit/1", "position": Vector2(4250, 600), "origin": Vector2(4300, 600), "x_max": 8.0}],
				"towers": [{"id": "ts2", "position": Vector2(3100, 600), "terminal": Vector2(3100, 585), "source": true}],
				"fixed_wires": [{"id": "8-2/wire2", "origin": Vector2(3080, 600), "x_max": 12.0, "formula": "0.3"}],
				"launchers": [{"position": Vector2(5592, 435), "angle": 180.0, "period": 200, "offset": 100, "speed": 360.0}]}
		# Its own clone machine (your clone moves here): clones on two plates
		# under falling arrows open the gate, a wall with a door, a lever.
		"8-3":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 640), "final": true},
				"solids": [Rect2(2800, 640, 2800, 60), Rect2(4400, 0, 80, 640)],
				"traps": [Rect2(4000, 625, 60, 15)],
				"clone_devices": [{"button": Vector2(2900, 640), "machine": Vector2(3020, 640)}],
				"plates": [{"id": "p3", "position": Vector2(3350, 640)}, {"id": "p4", "position": Vector2(3600, 640)}],
				"levers": [{"id": "l3", "position": Vector2(4700, 640)}],
				"portals": [{"id": "F", "position": Vector2(4300, 640), "pair": "F2", "dir": Vector2.RIGHT},
					{"id": "F2", "position": Vector2(4560, 640), "pair": "F", "dir": Vector2.RIGHT}],
				"gates": [{"rect": Rect2(3850, 0, 40, 640), "needs": ["p3", "p4"]}, {"rect": Rect2(4900, 0, 40, 640), "needs": ["l3"]}],
				"launchers": [{"position": Vector2(3475, 8), "angle": -90.0, "period": 150, "offset": 30, "speed": 380.0}]}
		# Three plates: two clones and a box. Arrows fall on the middle plate
		# (a clone hit is a joint death; the box stops them), then a bridge
		# over a spike pit under more arrows.
		"9-1":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 640), "final": false},
				"solids": [Rect2(2800, 640, 1150, 60), Rect2(4550, 640, 1050, 60)],
				"voids": [Rect2(3950, 640, 600, 60)], "traps": [Rect2(3950, 660, 600, 40)],
				"edit_points": [{"id": "9-1/edit/1", "position": Vector2(3920, 640), "origin": Vector2(3950, 640), "x_max": 12.0}],
				"clone_devices": [{"button": Vector2(2900, 640), "machine": Vector2(3020, 640)}],
				"boxes": [Vector2(3150, 620)],
				"plates": [{"id": "p3", "position": Vector2(3350, 640)}, {"id": "p4", "position": Vector2(3550, 640)}, {"id": "p5", "position": Vector2(3750, 640)}],
				"gates": [{"rect": Rect2(3850, 0, 40, 640), "needs": ["p3", "p4", "p5"]}],
				"launchers": [{"position": Vector2(3550, 8), "angle": -90.0, "period": 140, "offset": 20, "speed": 380.0},
					{"position": Vector2(4250, 8), "angle": -90.0, "period": 150, "offset": 90, "speed": 380.0}]}
		# Bombs through door H and up an auto-move slope to launchers 1 and 3
		# (moved here; section A keeps 2). Target t2 is open, t3 sits behind a
		# shield the lever below lifts; both open the last gate.
		"9-2":
			return {"flags": [Vector2(2650, 640)], "door": {"position": Vector2(5500, 640), "final": false},
				"solids": [Rect2(2800, 640, 1200, 60), Rect2(3400, 0, 80, 640), Rect2(4200, 340, 600, 360), Rect2(4800, 640, 800, 60)],
				"voids": [Rect2(4000, 640, 200, 60)], "traps": [Rect2(4000, 660, 200, 40)],
				"edit_points": [{"id": "9-2/edit/1", "kind": "auto", "position": Vector2(3940, 640), "origin": Vector2(4000, 640), "x_max": 4.0}],
				"bombs": [Vector2(2900, 620), Vector2(2960, 620)],
				"portals": [{"id": "H", "position": Vector2(3300, 640), "pair": "H2", "dir": Vector2.RIGHT},
					{"id": "H2", "position": Vector2(3550, 640), "pair": "H", "dir": Vector2.RIGHT}],
				"bomb_launchers": [{"id": 1, "position": Vector2(4350, 340), "dir": Vector2(1, -1)},
					{"id": 3, "position": Vector2(4700, 340), "dir": Vector2(1, -0.3)}],
				"bomb_targets": [{"id": "t2", "position": Vector2(4560, 110), "radius": 40.0}, {"id": "t3", "position": Vector2(5200, 160), "radius": 40.0}],
				"levers": [{"id": "l5", "position": Vector2(3800, 640)}],
				"gates": [{"rect": Rect2(5000, 0, 30, 300), "needs": ["l5"]}, {"rect": Rect2(5300, 0, 40, 640), "needs": ["t2", "t3"]}],
				"launchers": [{"position": Vector2(4500, 8), "angle": -90.0, "period": 160, "offset": 80, "speed": 380.0}]}
	return {}


static func _zone_base(zone_id: String) -> Dictionary:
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
		# spot (F at the cannon, button window) and lever (Shift+←/→) are on the catwalk,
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
				# User 2026-10-18: the power tower is faulty: the first wire breaks
				# once it is drawn, mended with F ×8 under the power tower (the
				# 6-3 repair, learned before the boss).
				"edit_points": [{"id": "6-2/edit/0", "position": Vector2(220, 640), "origin": Vector2(50, 640), "x_max": 8.0, "restore_at": Vector2(100, 640), "practice_break": true},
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
		# 9-3 the gatekeeper (W3-4b, one fixed screen like 3-3). Rework (user
		# 2026-10-18): three launchers fixed on the walls at y = 5 (left), 8
		# (right), 11 (left) units above the floor fire level and fall under
		# gravity; their dotted arcs light up while the boss is on them. Bombs
		# T1-G (user 2026-10-20): each launcher has its own bomb ("auto") and
		# loads itself; keys 1·2·3 fire, each 5 s ("reload" ticks) after its
		# last shot. One bomb on the floor to carry and throw at the gatekeeper
		# (the numbered doors are gone). A drawn Graph is a
		# reflector: a bomb bounces off it once by its slope (players can stand
		# on it). Steps and roofs to climb on and hide under (the homing arrows
		# stop on terrain). Every bomb is back home after it goes off.
		"9-3":
			return {"size": Vector2(1240, 700), "fixed": true, "spawn": Vector2(300, 625), "wall": 40.0,
				"solids": [Rect2(0, 640, 1240, 60),
					Rect2(40, 390, 70, 14), Rect2(1130, 240, 70, 14), Rect2(40, 90, 70, 14), # Launcher brackets.
					Rect2(250, 550, 110, 14), Rect2(640, 550, 110, 14), Rect2(900, 550, 110, 14), # Low roofs (cover; a bomb held overhead fits under).
					Rect2(420, 470, 110, 14), Rect2(760, 470, 110, 14), Rect2(560, 375, 120, 14)], # Steps up.
				"traps": [],
				"door": {"position": Vector2(1190, 640), "final": true},
				"edit_points": [{"id": "9-3/edit/0", "position": Vector2(330, 640), "origin": Vector2(380, 640), "x_max": 12.0}],
				"boss": "gatekeeper",
				"bombs": [Vector2(480, 620)],
				"bomb_launchers": [{"id": 1, "position": Vector2(80, 390), "dir": Vector2(1, 0), "fixed": true, "arc": true, "auto": true, "reload": 300},
					{"id": 2, "position": Vector2(1160, 240), "dir": Vector2(-1, 0), "fixed": true, "arc": true, "auto": true, "reload": 300},
					{"id": 3, "position": Vector2(80, 90), "dir": Vector2(1, 0), "fixed": true, "arc": true, "auto": true, "reload": 300}]}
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
