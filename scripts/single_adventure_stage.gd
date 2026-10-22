extends Control
## Single Adventure play screen (SA0 skeleton, 2026-10-13, docs/single_adventure_plan.md).
## No Host and no network: one local player steps in this node's physics
## callback. Terrain, doors, edit points, the grid and the camera follow the
## multiplayer Adventure screen (adventure_stage.gd), copied here so the
## multiplayer code is never touched (user decision: avoid regressions).
## Flags are checkpoints inside a zone; a death or Backspace (confirmed in a
## window) returns to the last flag and keeps every confirmed Graph.

const OBJECT_RULES: GDScript = preload("res://scripts/object_rules.gd") # Shared numbers (2026-10-18).
const RULES: GDScript = preload("res://scripts/single_adventure_rules.gd")
const PROGRESS: GDScript = preload("res://scripts/single_adventure_progress.gd")
const PLAYER: PackedScene = preload("res://scenes/coop_player.tscn")
const GRAPH: PackedScene = preload("res://scenes/graph_platform.tscn")
const EDIT_WINDOW: GDScript = preload("res://scripts/adventure_edit_window.gd")
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S11).
const ART: GDScript = preload("res://scripts/adventure_art.gd") # World pictures (UI-5).
const SELECT_SCENE_PATH: String = "res://scenes/single_adventure_select.tscn"
const NAVY: Color = Color("21384f")
const CORAL: Color = Color("e2725b")
const GRAPH_COLOR: Color = Color("3b5b7a")
const WORLD_COLOR: Color = Color("efe6d6")
const GROUND_COLOR: Color = Color("c9b79c")
const OUTSIDE_COLOR: Color = Color("a9a091")
const FLAG_OFF: Color = Color("9aa0a6")
const FLAG_ON: Color = Color("2f9e5b")
const STEP_HEIGHT: float = 5.0 # Walk-up ledge, same as the multiplayer Adventure.
const SPAWN_LIFT: float = 40.0 # A flag respawn drops the body from just above the floor.
const CLEAR_SECONDS: float = 1.6
# SA1 interaction (2026-10-13 user decisions): F, levers, plates, gates, boxes
# and balls (held overhead, balls since 2026-10-18), arrows stopped by terrain, Graphs and
# objects, defense Q W E R whenever the edit window is closed.
const DEFENSE: GDScript = preload("res://scripts/adventure_defense.gd")
# Boxes and balls are rigid bodies on OBJECT_LAYER: they hit terrain, Graphs,
# each other and the player body, but the player never collides with the rigid
# bodies themselves, so nothing can press the player into the floor (user video
# 2026-10-13). A box is solid to the player through a kinematic copy of it
# (TOP_LAYER) that follows the box and stops 4px short of its bottom: the
# player stands on it and is stopped by its sides (no slipping under a box
# against a wall), and a box resting on the head never overlaps the body.
# A ball has no copy: it cannot be ridden and walking into it rolls it.
const OBJECT_LAYER: int = 16
const TOP_LAYER: int = 8
const ARROW_MASK: int = 1 | OBJECT_LAYER
const LAUNCHER_SIZE: Vector2 = Vector2(40, 28) # T1-E: the solid launcher block.
# SA3 electric Graphs are wires on their own layer, found by queries only:
# the player, boxes and balls all pass through (user feedback 2026-10-14).
const WIRE_LAYER: int = 32
const OBJECT_MASK: int = 1 | OBJECT_LAYER | 2
const ARROW_LENGTH: float = 30.0
const BOX_SIZE: float = OBJECT_RULES.BOX_SIZE
const BALL_RADIUS: float = OBJECT_RULES.BALL_RADIUS
const CARRY_LIFT: float = OBJECT_RULES.CARRY_LIFT
const REACH_X: float = OBJECT_RULES.REACH_X
const REACH_Y: float = OBJECT_RULES.REACH_Y
const PLATE_HEIGHT: float = 8.0
const BOX_PUSH_SPEED: float = OBJECT_RULES.BOX_PUSH_SPEED
# Ball = the multi-adventure ball (docs/rules/physics.md, 2026-10-18): light,
# bouncy, held overhead like a box, thrown, kicked ahead by a walk.
const BALL_DAMP: float = OBJECT_RULES.BALL_DAMP
const BALL_MASS: float = OBJECT_RULES.BALL_MASS
const BALL_BOUNCE: float = OBJECT_RULES.BALL_BOUNCE
const BALL_KICK_SPEED: float = OBJECT_RULES.BALL_KICK_SPEED
const BALL_THROW_SPEED: Vector2 = OBJECT_RULES.BALL_THROW_SPEED
const THROW_SPEED: Vector2 = OBJECT_RULES.THROW_SPEED
const THROW_TICKS: int = OBJECT_RULES.THROW_TICKS
const BALL_PUSH_FACTOR: float = OBJECT_RULES.BALL_PUSH_FACTOR
const CARRY_EASY_SLOPE: float = OBJECT_RULES.CARRY_EASY_SLOPE
const CARRY_STEEP_FACTOR: float = OBJECT_RULES.CARRY_STEEP_FACTOR
const WEDGE_TICKS: int = 3 # Body stuck inside terrain / a Graph / a gate this long = death.
const LEVER_COLOR_ON: Color = Color("2f9e5b")
const LEVER_COLOR_OFF: Color = Color("b8473a")
# SA2 edit point kinds (2026-10-13 user decisions): the map fixes the kind and
# the icon shape shows it (colour only helps). These kinds draw simple Graphs.
const KIND_NAMES: Dictionary[String, String] = {"normal": "일반", "crumble": "부서지는", "auto": "자동이동", "spike": "가시", "range": "범위"}
const KIND_COLORS: Dictionary[String, Color] = {"normal": Color("3b5b7a"), "crumble": Color("a8774f"), "auto": Color("247b72"), "spike": Color("b8473a"), "range": Color("8e6bd6")}
const CRUMBLE_SHAKE_TICKS: int = 60 # A stepped-on cell shakes 1 s, then falls.
const CRUMBLE_GONE_DROP: float = 600.0 # A falling cell hides after dropping this far.
const RIDE_SPEED: float = OBJECT_RULES.RIDE_SPEED
const RIDE_HOP: Vector2 = OBJECT_RULES.RIDE_HOP
const RIDE_JUMP_SPEED: float = OBJECT_RULES.RIDE_JUMP_SPEED
const RIDE_JUMP_MAX_UP: float = OBJECT_RULES.RIDE_JUMP_MAX_UP
const RIDE_REBOARD_TICKS: int = OBJECT_RULES.RIDE_REBOARD_TICKS
const WALK_SPEED: float = 250.0 # The player's MOVE_SPEED: axis 1 = this many px/s.
const FLIGHT_CONTROL: float = 0.4 # ← → share while flying off an auto-move Graph.
const SPIKE_HALF_FOOT: float = 10.0 # Feet span (px each side of the center) that counts on spikes: already 5 px inside the 15 px body edge (T1-A).
const RANGE_STEP: float = 0.5
const RANGE_REPEAT_DELAY: int = 18 # A held arrow repeats after 0.3 s ...
const RANGE_REPEAT_EVERY: int = 6 # ... every 0.1 s.
# SA3 Graph roles (2026-10-14 user decisions): Ctrl+Q/W/E/R pick the role of
# the next Graph (normal edit points only), shown over the head and as chips
# over the edit window. Electric = a wire between towers (the player passes
# through, a live wire kills, an object on it cuts it), fuse = shape only (no
# collision), wind = a path the body floats along.
const ROLE_KEYS: Dictionary[Key, String] = {KEY_Q: "simple", KEY_W: "electric", KEY_E: "fuse", KEY_R: "wind"}
const ROLE_NAMES: Dictionary[String, String] = {"simple": "단순", "electric": "전기", "fuse": "도화선", "wind": "바람"}
const ROLE_COLORS: Dictionary[String, Color] = {"simple": Color("3b5b7a"), "electric": Color("e0a81c"), "fuse": Color("8a5a2b"), "wind": Color("6fb7d8")}
const WIRE_OFF: Color = Color("a89c74")
const TERMINAL_REACH: float = 0.25 # A wire passing this close (Graph units) to a terminal connects it.
const WIND_SPEED: float = OBJECT_RULES.WIND_SPEED
const WIND_REACH: float = OBJECT_RULES.WIND_REACH
const WIND_LIFT: Vector2 = OBJECT_RULES.WIND_LIFT
const SPARK_SECONDS: float = 0.06 # Live wires crackle: new sparks this often.
const EDIT_MAX_ZOOM: float = 4.0 # Wheel zoom over the whole-zone edit view.
# SA4a devices (2026-10-14 user decisions): a coefficient dial and a function
# repair device change a map Graph while F is held (dotted preview, applied on
# release); an A/B lever swaps two sets of Graphs (solid = walkable, dotted =
# passed through; a Graph turning solid waits until nothing is inside it).
const GHOST_LAYER: int = 64 # Dotted A/B Graphs: found by queries, solid to nothing.
const REPAIR_FUNCS: Array[String] = ["sin", "cos", "tan", "sqrt", "abs", "exp", "log", "x", "x2", "x3"]
const REPAIR_NAMES: Dictionary[String, String] = {"sqrt": "√", "x2": "x²", "x3": "x³"}
const CARD_REPEAT_EVERY: int = 6 # A held arrow riffles the function cards every 0.1 s.
# SA4b devices (2026-10-14 user decisions): gravity (F + arrow: four
# directions, the player, boxes and balls all follow), derivative and integral
# devices on a map Graph (F held: preview of one more step, F + ↓: back to the
# map's Graph, release applies; any number of times). An integral keeps the
# Graph's left end height (C = f(0) − F(0)) so the entrance never jumps.
const GRAVITY_KEYS: Dictionary[Key, Vector2] = {KEY_UP: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_LEFT: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT}
# SA4c (2026-10-14 user decisions): a cannon like the multiplayer one (G at its
# pencil = function buttons, Shift + ← → on its lever = angle, F on the lever =
# fire; the shot follows the blue path, terrain and Graphs stop it, a target it
# hits stays on) and linked doors (F in front of one = out of its pair, facing
# the pair's way, keeping the speed but at least a walk; boxes and balls pass
# by touching).
const ADV_RULES: GDScript = preload("res://scripts/adventure_rules.gd") # Read-only: the multiplayer cannon list.
const CANNON_BLUE: Color = Color("5aa0ff")
const SHOT_SPEED: float = 700.0
const TARGET_RADIUS: float = 22.0
const PORTAL_MIN_SPEED: float = OBJECT_RULES.PORTAL_MIN_SPEED
const PORTAL_COOLDOWN_TICKS: int = 20
# SA5 clone (2026-10-14 user decisions): F at a wall button makes one clone,
# popping out of its clone machine (you keep your body); C switches which body you control (a held
# box is put down first). The resting body keeps physics, is solid (stand on
# its head) and presses plates; any body dying sends you to the flag and the
# clone is gone (press the button again). Flags and doors react to the body you
# control only.
const CLONE_TINT: Color = OBJECT_RULES.CLONE_TINT
const CLONE_POP_UP: float = OBJECT_RULES.CLONE_POP_UP

var stage_id: String = ""
var zone_index: int = 0
var zone: Dictionary = {}
var zone_size: Vector2 = RULES.ZONE_SIZE
var spawn_position: Vector2 = Vector2.ZERO
var view: SubViewportContainer
var world: Node2D
var camera: Camera2D
var player: CharacterBody2D
var zoom_factor: float = 1.0
var _overview: bool = false
var trap_areas: Array[Area2D] = []
var door_area: Area2D
var door_final: bool = false
var flags: Array[Area2D] = []
var flag_marks: Array[Polygon2D] = []
var active_flag: int = -1 # -1 = the zone start.
var edit_points: Dictionary[String, Area2D] = {}
var edit_hints: Dictionary[String, Label] = {}
var edit_graphs: Dictionary[String, GraphPlatform] = {}
var edit_previews: Dictionary[String, GraphPlatform] = {}
var edit_grids: Dictionary[String, Node2D] = {}
var editing_point: String = ""
var deaths: int = 0
var levers: Dictionary[String, Dictionary] = {} # id -> {area, handle, on}
var plates: Dictionary[String, Dictionary] = {} # id -> {area, top, on}
var gates: Array[Dictionary] = [] # {shape, visual, needs, open}
var launchers: Array[Dictionary] = [] # {position, direction, period, offset, speed, node, off_when}
var arrows: Array[Dictionary] = [] # {position, previous, direction, speed, node}
var boxes: Array[RigidBody2D] = []
var balls: Array[RigidBody2D] = []
var object_tops: Dictionary[RigidBody2D, AnimatableBody2D] = {}
# Lost objects (user decision 2026-10-13): {home, until, parked}. "until" = the
# flag index from which the object is no longer needed (-1 = always needed).
var object_info: Dictionary[RigidBody2D, Dictionary] = {}
var carried: RigidBody2D # Box held overhead while F is held.
var thrown: Dictionary[RigidBody2D, int] = {} # Box -> ticks left free of the push speed limit.
var facing: float = 1.0
var tick: int = 0
var _quiet_until: int = 0 # msec: no device cues while a zone is built or restored.
var arrow_blocks: int = 0
var defend_mask: int = 0
var _defend_order: Array[int] = []
var shield: Node2D
var interact_hint: Label
var wedge_hint: Label # Next to a stuck body: Backspace goes back to the flag.
var _snapshot: Dictionary = {}
var _wedged_ticks: int = 0
# Carrying uphill: the slowdown where the jump started holds in the air until
# landing (sideways only; gravity and the jump are untouched), so hopping up a
# steep slope is no faster than walking (user feedback 2026-10-14).
var _air_carry_factor: float = 1.0
var _carry_cos: float = 1.0 # Walking moves along the slope; in the air the same sideways speed needs this.
var _air_uphill: float = 0.0 # Uphill direction at take-off (-1 / +1, 0 = flat).
# SA2 edit point kinds
var point_kinds: Dictionary[String, String] = {}
var crumble_cells: Dictionary[String, Array] = {} # id -> [{graph, home, state, ticks, fall}]
var spike_spans: Dictionary[String, Array] = {} # id -> [Vector2(from, to)] in Graph x units
var spike_marks: Dictionary[String, Node2D] = {}
var ride: Dictionary = {} # Auto-move: {id, u (Graph x), direction}
var _reboard_ticks: int = 0
# Sideways speed kept after leaving an auto-move Graph until landing: the player
# step sets its horizontal speed from the axis, so the flight is fed as axis.
var _flight_vx: float = 0.0
var _hop_landing: bool = false # The end hop lands with a squash ("탁" arrival, user feedback).
var _left_graph: StaticBody2D # The Graph just left: passed through until boarding is allowed again.
var ranges: Dictionary[String, Dictionary] = {} # id -> {graph, low, high, x_max, bars}
var range_handles: Array[Dictionary] = [] # {area, id, end (0 = left end, 1 = right end)}
var adjusting: Dictionary = {} # Held range handle: {id, end, held (ticks the arrow is held)}
# SA3 roles
var current_role: String = "simple" # Applies to the next new Graph (kept across zones).
var edit_role: String = "simple" # Role of the Graph in the open edit window.
var graph_roles: Dictionary[String, String] = {} # Confirmed Graph id -> role.
var towers: Dictionary[String, Dictionary] = {} # id -> {terminal, source, powered, ring}
var wires: Dictionary[String, Dictionary] = {} # Electric Graph id -> {towers, cut, powered}
var wind_marks: Dictionary[String, Array] = {} # Wind Graph id -> flowing chevrons
var _wind_clock: float = 0.0
var role_icon: Node2D
var role_chips: PanelContainer
var wire_sparks: Dictionary[String, Node2D] = {}
var _spark_clock: float = 0.0
var wind_bodies: Dictionary[RigidBody2D, bool] = {} # Boxes and balls floating in a wind.
var edit_zoom: float = 1.0 # Wheel zoom while editing (1 = the whole zone).
# SA4a
var dials: Dictionary[String, Dictionary] = {} # id -> {area, graph, preview, template, value, min, max, step, label, pending}
var repairs: Dictionary[String, Dictionary] = {} # id -> {area, graph, preview, a, h, k, f, broken, label, pending}
var phases: Array[Dictionary] = [] # A/B Graphs: {graph, group, lever, solid}
var _dash_texture: Texture2D
# SA4b
var gravity_dir: Vector2 = Vector2.DOWN
var gravity_devices: Array[Dictionary] = [] # {area, arrows: Array[Polygon2D]}
var calculus: Dictionary[String, Dictionary] = {} # id -> {kind, area, graph, preview, base, formula, label, formula_label, pending}
var tangents: Dictionary[String, Dictionary] = {} # R2: id -> {curve, bridge, preview, formula, reach, x0, label}
var lifts: Dictionary[String, Dictionary] = {} # R2: range id -> {body, sensor, rest, per_unit, shade, label, whole, area}
var extremums: Dictionary[String, Dictionary] = {} # R2: id -> {dial, point, x, mark, plate, tag, on, flat}
# SA4c
var cannons: Dictionary[String, Dictionary] = {} # id -> {spot, lever, barrel, pivot, path, label, fn, angle}
var targets: Dictionary[String, Dictionary] = {} # id -> {position, ring, on}
var shots: Array[Dictionary] = [] # {points, travelled, node}
var portals: Dictionary[String, Dictionary] = {} # id -> {area, pair, dir}
var portal_cooldown: Dictionary[Node2D, int] = {}
var cannon_window: PanelContainer
var _cannon_preview: Line2D # T3-F7: dotted path of the focused function.
var cannon_editing: String = ""
# SA5
var clone: CharacterBody2D # The body you are not controlling (null = no clone).
var _clone_passing: bool = false # Just made inside you: no collision until apart.
var clone_devices: Array[Dictionary] = [] # {button (Area2D), machine (floor point), booth}
var cleared: bool = false
var _respawn_generation: int = 0
var _death_pending: bool = false
# HUD
var zone_label: Label
var flag_label: Label
var title_label: Label
var key_guide: PanelContainer
var _guide_since: int = 0 # R3-3: msec the zone started (the guide folds a few seconds later).
var edit_banner: Label
var edit_window: PanelContainer
var menu: PanelContainer
var menu_resume: Button
var settings_panel: Control # Settings from the play menu (user request 2026-10-17); the menu stays open under it.
var menu_dev: CheckButton
var menu_jump: VBoxContainer
var back_dialog: ColorRect
var back_confirm: Button
var clear_panel: PanelContainer
var dev_badge: Label
var _title_tween: Tween
@onready var kb: Node = get_node("/root/KeyBindings") # Key settings (user request 2026-10-17).


func _ready() -> void:
	kb.use_mode("single_adventure")
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_id = PROGRESS.last_stage if not PROGRESS.last_stage.is_empty() else RULES.world_stages(1)[0]
	var outside: ColorRect = ColorRect.new()
	outside.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outside.color = OUTSIDE_COLOR
	outside.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(outside)
	view = SubViewportContainer.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	var viewport: SubViewport = SubViewport.new()
	viewport.transparent_bg = true
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	view.add_child(viewport)
	world = Node2D.new()
	world.name = "World"
	viewport.add_child(world)
	camera = Camera2D.new()
	viewport.add_child(camera)
	_build_hud()
	_build_edit_ui()
	_build_cannon_window()
	_build_menu()
	_build_back_dialog()
	_build_clear_panel()
	resized.connect(_fit_camera)
	var audio: Node = get_node("/root/GameAudio")
	audio.request_music(audio.adventure_track(maxi(1, int(stage_id.get_slice("-", 0))), false)) # "dev" plays World 1.
	load_zone(0)


# ==========================================
# Zone building (terrain is real StaticBody2D, never coordinate checks)
# ==========================================

func load_zone(index: int) -> void:
	var layouts: Array[Dictionary] = RULES.zones(stage_id)
	if layouts.is_empty():
		return
	zone_index = clampi(index, 0, layouts.size() - 1)
	zone = layouts[zone_index]
	_quiet_until = Time.get_ticks_msec() + 400
	_guide_since = Time.get_ticks_msec()
	_close_edit()
	cannon_editing = ""
	for child: Node in world.get_children():
		world.remove_child(child)
		child.queue_free()
	player = null
	trap_areas.clear()
	flags.clear()
	flag_marks.clear()
	edit_points.clear()
	edit_hints.clear()
	edit_graphs.clear()
	edit_previews.clear()
	edit_grids.clear()
	levers.clear()
	plates.clear()
	gates.clear()
	launchers.clear()
	arrows.clear()
	boxes.clear()
	balls.clear()
	object_tops.clear()
	object_info.clear()
	carried = null
	thrown.clear()
	point_kinds.clear()
	crumble_cells.clear()
	spike_spans.clear()
	spike_marks.clear()
	ride.clear()
	_reboard_ticks = 0
	_left_graph = null # Freed with the old player and world.
	_flight_vx = 0.0
	_hop_landing = false
	_wind_locked = false
	ranges.clear()
	range_handles.clear()
	adjusting.clear()
	graph_roles.clear()
	towers.clear()
	wires.clear()
	wind_marks.clear()
	wire_sparks.clear()
	wind_bodies.clear()
	dials.clear()
	repairs.clear()
	phases.clear()
	gravity_devices.clear()
	calculus.clear()
	tangents.clear()
	lifts.clear()
	extremums.clear()
	cannons.clear()
	targets.clear()
	shots.clear()
	portals.clear()
	portal_cooldown.clear()
	clone = null # Freed with the world.
	_clone_passing = false
	clone_devices.clear()
	gravity_dir = Vector2.DOWN
	tick = 0
	active_flag = -1
	_death_pending = false
	zone_size = zone.get("size", RULES.ZONE_SIZE)
	spawn_position = zone["spawn"]
	var background: ColorRect = ColorRect.new()
	background.size = Vector2(zone_size.x, zone_size.y + 60.0)
	background.color = WORLD_COLOR
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(background)
	for rect: Rect2 in zone.get("voids", []):
		_add_void(rect)
	var count: int = 0
	for rect: Rect2 in zone["solids"]:
		if rect.end.y >= zone_size.y:
			rect.size.y += 60.0 # Ground reaches the shown bottom.
		_add_solid("Ground%d" % count, rect, GROUND_COLOR)
		count += 1
	_add_solid("LeftWall", Rect2(-40, -zone_size.y, 40, zone_size.y * 2.0), Color(0, 0, 0, 0))
	_add_solid("RightWall", Rect2(zone_size.x, -zone_size.y, 40, zone_size.y * 2.0), Color(0, 0, 0, 0))
	for rect: Rect2 in zone.get("traps", []):
		_add_trap(rect)
	_add_door(zone["door"])
	for point: Dictionary in zone.get("edit_points", []):
		if point.get("kind", "normal") == "range":
			_add_range_point(point)
		else:
			_add_edit_point(point)
	for at: Vector2 in zone.get("flags", []):
		_add_flag(at)
	_build_devices()
	for data: Dictionary in zone.get("towers", []):
		_add_tower(data)
	for data: Dictionary in zone.get("fixed_wires", []):
		_add_fixed_wire(data)
	for data: Dictionary in zone.get("dials", []):
		_add_dial(data)
	for data: Dictionary in zone.get("repairs", []):
		_add_repair(data)
	for data: Dictionary in zone.get("phase_graphs", []):
		_add_phase(data)
	for data: Dictionary in zone.get("gravity_devices", []):
		_add_gravity_device(data)
	for data: Dictionary in zone.get("calculus", []):
		_add_calculus(data)
	for data: Dictionary in zone.get("tangents", []):
		_add_tangent(data)
	for data: Dictionary in zone.get("area_lifts", []):
		_add_area_lift(data)
	for data: Dictionary in zone.get("extremum_switches", []):
		_add_extremum(data)
	for data: Dictionary in zone.get("cannon_targets", []):
		_add_target(data)
	for data: Dictionary in zone.get("cannons", []):
		_add_cannon(data)
	for data: Dictionary in zone.get("portals", []):
		_add_portal(data)
	for data: Dictionary in zone.get("clone_devices", []):
		_add_clone_device(data)
	_spawn_player(spawn_position)
	role_icon = _new_role_icon()
	shield = _new_shield()
	interact_hint = _world_hint()
	wedge_hint = _world_hint()
	wedge_hint.text = "끼었어요 · Backspace  깃발로"
	wedge_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	wedge_hint.add_theme_color_override("font_color", CORAL)
	_take_snapshot()
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = roundi(zone_size.x)
	camera.limit_bottom = roundi(zone_size.y + 60.0)
	_fit_camera()
	camera.position = _camera_target()
	camera.reset_smoothing()
	_refresh_hud()
	_rebuild_jump_menu()
	_show_title("%s · 구역 %d" % [RULES.stage_title(stage_id), zone_index + 1])


func _add_solid(node_name: String, rect: Rect2, color: Color) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	body.name = node_name
	body.position = rect.get_center()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	var visual: ColorRect = ColorRect.new()
	visual.position = -rect.size * 0.5
	visual.size = rect.size
	visual.color = color
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(visual)
	if color.a > 0.0 and not color.is_equal_approx(OUTSIDE_COLOR):
		# R4 sample (user decision 2026-10-20): World 1 ground in grass-and-soil
		# tiles; other worlds keep the plain look until the user picks.
		ART.dress_solid(body, rect.size, color, "w1" if stage_id.begins_with("1-") else "") # Not on the hidden boundary walls.
	world.add_child(body)


func _add_void(rect: Rect2) -> void:
	var pit: ColorRect = ColorRect.new()
	pit.position = rect.position
	pit.size = rect.size + Vector2(0, 60)
	pit.color = WORLD_COLOR
	pit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(pit)


## Spike strip: a real Area on the player layer; no body to stand on.
func _add_trap(rect: Rect2) -> void:
	var area: Area2D = Area2D.new()
	area.name = "Trap%d" % trap_areas.size()
	area.position = rect.get_center()
	area.collision_layer = 0
	area.collision_mask = 2 | OBJECT_LAYER # Spikes also take a box or a ball (lost object).
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = DEFENSE.graced(rect.size) # T1-A: hits 5 px inside the drawn strip.
	shape.shape = box
	area.add_child(shape)
	# R2 (review R2-3): a strip hanging in the air points down and has no pit
	# base under it, as in the multiplayer Adventure.
	var hanging: bool = rect.end.y < 600.0 # Pit strips sit at the bottom (660+).
	var base: ColorRect = ColorRect.new()
	base.visible = not hanging
	base.position = Vector2(-rect.size.x * 0.5, 0)
	base.size = Vector2(rect.size.x, zone_size.y + 60.0 - rect.get_center().y)
	base.color = Color("5a3a35")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(base)
	if rect.size.x >= rect.size.y: # R4-12B: the pixel strip; a tall strip keeps the polygon teeth.
		var clump: int = ART.clump_world(rect, zone["solids"], 1)
		area.add_child(ART.spike_strip(rect.size, hanging, 0)) # T2-D5: no clump; the half block below replaces it.
		if hanging and clump > 0:
			var ledge: StaticBody2D = ART.spike_ledge(rect, clump) # T2-D5: solid half-block ground above a floating strip (world 1).
			ledge.name = "SpikeLedge%d" % trap_areas.size()
			world.add_child(ledge)
	else:
		var spikes: Polygon2D = Polygon2D.new()
		var points: PackedVector2Array = PackedVector2Array()
		var left: float = -rect.size.x * 0.5
		var count: int = maxi(1, roundi(rect.size.x / 20.0))
		var step: float = rect.size.x / count
		points.append(Vector2(left, 0))
		for spike: int in range(count):
			points.append(Vector2(left + step * (spike + 0.5), -rect.size.y * 0.5))
			points.append(Vector2(left + step * (spike + 1), 0))
		spikes.polygon = points
		if hanging:
			spikes.position.y = -rect.size.y * 0.5
			spikes.scale.y = -2.0 # Tips point down from the strip's top edge.
		spikes.color = Color("b8473a")
		ART.outline_teeth(spikes)
		area.add_child(spikes)
	world.add_child(area)
	trap_areas.append(area)


func _add_door(door: Dictionary) -> void:
	door_final = door["final"]
	door_area = Area2D.new()
	door_area.name = "Exit" if door_final else "Door"
	door_area.position = (door["position"] as Vector2) + Vector2(0, -45)
	door_area.collision_layer = 0
	door_area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(60, 90)
	shape.shape = box
	door_area.add_child(shape)
	# Pixel door (UI-5): the exit is the shared door, a zone door the single one.
	door_area.add_child(ART.sprite("door_shared" if door_final else "door_single", 64, Vector2(0, -2)))
	var label: Label = Label.new()
	label.text = "탈출구" if door_final else "문"
	label.position = Vector2(-60, -84)
	label.size = Vector2(120, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", NAVY)
	door_area.add_child(label)
	world.add_child(door_area)


## Checkpoint flag on a floor point: touching it makes it the respawn spot.
func _add_flag(at: Vector2) -> void:
	var area: Area2D = Area2D.new()
	area.name = "Flag%d" % flags.size()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(40, 90)
	shape.shape = box
	shape.position = Vector2(0, -45)
	area.add_child(shape)
	var pole: ColorRect = ColorRect.new()
	pole.position = Vector2(-3, -80)
	pole.size = Vector2(6, 80)
	pole.color = NAVY
	pole.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(pole)
	var cloth: Polygon2D = Polygon2D.new()
	cloth.polygon = PackedVector2Array([Vector2(3, -80), Vector2(42, -66), Vector2(3, -52)])
	cloth.color = FLAG_OFF
	area.add_child(cloth)
	pole.hide() # Pixel flag (UI-5); the cloth stays hidden for the state code.
	cloth.hide()
	var art: Sprite2D = ART.sprite("flag", 64, Vector2(6, -32))
	art.modulate = Color(0.6, 0.62, 0.66)
	area.add_child(art)
	cloth.set_meta("art", art)
	world.add_child(area)
	flags.append(area)
	flag_marks.append(cloth)


## Edit point icon by kind (SA2): every kind is a pencil (it is still a place
## to draw), changed by kind: cracked = crumbling, with » = auto-move, with
## small spikes = spikes (user feedback 2026-10-13). Range Graphs have none.
func _kind_icon(kind: String) -> Node2D:
	var icon: Node2D = Node2D.new()
	icon.name = "Icon"
	var pencil: Node2D = Node2D.new()
	pencil.name = "Pencil"
	pencil.rotation = 0.5
	icon.add_child(pencil)
	if kind == "spike":
		for side: float in [-1.0, 1.0]:
			for y: float in [-16.0, -5.0, 6.0]:
				var spike: Polygon2D = Polygon2D.new()
				spike.polygon = PackedVector2Array([Vector2(side * 6, y - 4), Vector2(side * 12, y), Vector2(side * 6, y + 4)])
				spike.color = KIND_COLORS["spike"]
				pencil.add_child(spike)
	var body: Polygon2D = Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, 16), Vector2(0, 28), Vector2(-6, 16)])
	body.color = Color("f2b84b")
	pencil.add_child(body)
	var tip: Polygon2D = Polygon2D.new()
	tip.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, -18), Vector2(-6, -18)])
	tip.color = CORAL
	pencil.add_child(tip)
	match kind:
		"crumble":
			_icon_line(pencil, [Vector2(-6, -6), Vector2(-1, -1), Vector2(-4, 4), Vector2(2, 9), Vector2(6, 6)], 2.5, NAVY)
		"auto":
			_icon_line(icon, [Vector2(14, -4), Vector2(21, 3), Vector2(14, 10)], 4.0, KIND_COLORS["auto"])
			_icon_line(icon, [Vector2(23, -4), Vector2(30, 3), Vector2(23, 10)], 4.0, KIND_COLORS["auto"])
	return icon


func _icon_line(parent: Node, points: Array[Vector2], width: float, color: Color) -> void:
	var line: Line2D = Line2D.new()
	line.points = PackedVector2Array(points)
	line.width = width
	line.default_color = color
	line.joint_mode = Line2D.LINE_JOINT_ROUND
	parent.add_child(line)


## Edit point on the floor (one Graph per edit point, decision #28). The kind
## comes from the map (SA2): normal, crumble, auto or spike ("range" has no
## pencil, see _add_range_point).
func _add_edit_point(point: Dictionary) -> void:
	var id: String = point["id"]
	var kind: String = point.get("kind", "normal")
	point_kinds[id] = kind
	var area: Area2D = Area2D.new()
	area.name = "EditPoint"
	area.position = (point["position"] as Vector2) + Vector2(0, -30)
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(90, 60)
	shape.shape = box
	area.add_child(shape)
	area.add_child(_kind_icon(kind))
	var hint: Label = Label.new()
	hint.z_index = 20 # Edit-point hint in front of the players (2026-10-18).
	hint.add_theme_color_override("font_outline_color", Color("fdf3e1"))
	hint.add_theme_constant_override("outline_size", 6)
	kb.bind_text(hint, "{edit}  편집") # Written like the F hints (user decision 2026-10-14).
	hint.position = Vector2(-160, -90)
	hint.size = Vector2(320, 30)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20) # UI list 5: no text under 20.
	hint.add_theme_color_override("font_color", NAVY)
	hint.modulate.a = 0.75
	hint.hide()
	area.add_child(hint)
	world.add_child(area)
	edit_points[id] = area
	edit_hints[id] = hint
	var origin: Vector2 = point["origin"]
	var color: Color = KIND_COLORS.get(kind, GRAPH_COLOR)
	edit_graphs[id] = _new_graph(origin, float(point["x_max"]), color)
	edit_previews[id] = _new_graph(origin, float(point["x_max"]), Color(color, 0.45))
	var y_min: float = _grid_y_min(point)
	var y_max: float = _grid_y_max(point)
	edit_grids[id] = _new_grid(origin, float(point["x_max"]), y_min, y_max)
	for graph: GraphPlatform in [edit_graphs[id], edit_previews[id]]:
		graph.clip_y_min = y_min # Nothing drawn or solid outside the grid.
		graph.clip_y_max = y_max
	if kind == "crumble":
		crumble_cells[id] = []
	elif kind == "spike":
		# The map fixes the spike stretches; the grid shows them while editing.
		spike_spans[id] = Array(point.get("spikes", []))
		for span: Vector2 in spike_spans[id]:
			var mark: Line2D = Line2D.new()
			mark.points = PackedVector2Array([Vector2(span.x, 0) * RULES.PIXELS_PER_UNIT, Vector2(span.y, 0) * RULES.PIXELS_PER_UNIT])
			mark.width = 10.0
			mark.default_color = Color(KIND_COLORS["spike"], 0.7)
			edit_grids[id].add_child(mark)


func _grid_y_min(point: Dictionary) -> float:
	var origin: Vector2 = point["origin"]
	return float(point.get("y_min", -floorf((zone_size.y + RULES.FALL_MARGIN + 15.0 - origin.y) / RULES.PIXELS_PER_UNIT)))


func _grid_y_max(point: Dictionary) -> float:
	return float(point.get("y_max", floorf((point["origin"] as Vector2).y / RULES.PIXELS_PER_UNIT)))


func _new_graph(origin: Vector2, x_max: float, color: Color) -> GraphPlatform:
	var graph: GraphPlatform = GRAPH.instantiate() as GraphPlatform
	graph.position = origin
	graph.x_min = 0.0
	graph.x_max = x_max
	graph.pixels_per_unit = RULES.PIXELS_PER_UNIT
	graph.graph_color = color
	world.add_child(graph)
	graph.deactivate_collision()
	graph.graph_label.hide()
	graph.hide()
	return graph


func _new_grid(origin: Vector2, x_max: float, y_min: float, y_max: float) -> Node2D:
	var grid: Node2D = Node2D.new()
	grid.position = origin
	var unit: float = RULES.PIXELS_PER_UNIT
	for x: int in range(0, int(x_max) + 1):
		_grid_line(grid, Vector2(x * unit, -y_min * unit), Vector2(x * unit, -y_max * unit), x == 0)
	for y: int in range(int(y_min), int(y_max) + 1):
		_grid_line(grid, Vector2(0, -y * unit), Vector2(x_max * unit, -y * unit), y == 0)
	for x: int in range(0, int(x_max) + 1, 5):
		_grid_number(grid, str(x), Vector2(x * unit - 20, 6))
	for y: int in range(int(y_min), int(y_max) + 1):
		if y != 0 and y % 5 == 0:
			_grid_number(grid, str(y), Vector2(-48, -y * unit - 16))
	grid.hide()
	world.add_child(grid)
	return grid


func _grid_line(grid: Node2D, from: Vector2, to: Vector2, axis: bool) -> void:
	var line: Line2D = Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 4.0 if axis else 1.5
	line.default_color = Color("8c928f") if axis else Color("ddd6c8")
	grid.add_child(line)


func _grid_number(grid: Node2D, text: String, at: Vector2) -> void:
	var label: Label = Label.new()
	label.text = text
	label.position = at
	label.size = Vector2(40, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_color", Color("4d5654"))
	grid.add_child(label)


func _spawn_player(at: Vector2) -> void:
	player = _new_body(at, "Player")


## A player body; the clone is a second one. Layer 2 (the other body) joins
## both masks only while a clone exists (_body_masks): with it in the mask from
## the start coop_player would stop moving floors other than layer 1 carrying
## the body (standing on a pushed box).
func _new_body(at: Vector2, body_name: String) -> CharacterBody2D:
	var body: CharacterBody2D = PLAYER.instantiate() as CharacterBody2D
	body.name = body_name
	body.set("slot", 1)
	body.set("authoritative", true)
	body.set("player_mask", 1 | TOP_LAYER) # Terrain, Graphs and the tops of boxes.
	body.set("step_height", STEP_HEIGHT)
	body.set("play_bounds", Rect2(Vector2.ZERO, zone_size))
	body.platform_floor_layers = 0xFFFFFFFF & ~2 # Standing on the other body never carries (as multiplayer U23); box tops still do.
	body.position = at
	world.add_child(body)
	(body.get("_label") as Label).hide() # No name tag.
	body.call("apply_shared_gravity", gravity_dir)
	return body


# ==========================================
# Play step
# ==========================================

func _physics_process(delta: float) -> void:
	if player == null or cleared:
		return
	if _death_pending:
		_death_pending = false
		_respawn_at_flag()
		return
	var axis: float = Input.get_axis("adv_left", "adv_right")
	var jump: bool = Input.is_action_just_pressed("adv_jump")
	var held: bool = Input.is_action_pressed("adv_jump")
	if menu.visible or back_dialog.visible or not editing_point.is_empty():
		axis = 0.0 # The editor stands still; the world keeps moving (decision S1).
		jump = false
		held = false
	player.set("edit_frozen", not editing_point.is_empty())
	if _turn_cannons(delta, axis):
		axis = 0.0 # Shift + ← → on a cannon lever turns it, the player stays.
	if not adjusting.is_empty():
		axis = 0.0 # F + ← → move a range handle, not the player.
		jump = false
		held = false
	var steering: bool = axis != 0.0 # An arrow held: the wind barely matters (user feedback 2026-10-14).
	if _flight_vx != 0.0:
		axis = _flight_vx / WALK_SPEED + axis * FLIGHT_CONTROL
	if axis != 0.0:
		facing = signf(axis)
		axis *= _push_factor(axis) * _carry_slope_factor(axis) * _uphill_push_factor(axis)
	_sync_tops()
	if ride.is_empty():
		var before: Vector2 = player.velocity
		player.call("simulate", delta, axis, jump, held)
		if _flight_vx != 0.0 and (player.is_on_floor() or player.is_on_wall()):
			_flight_vx = 0.0 # Landed or hit a wall: walking again.
		if _hop_landing and player.is_on_floor():
			_hop_landing = false
			_squash()
		if _wind_locked and player.is_on_floor():
			_wind_locked = false # Landed: winds catch again (Codex review: every tick, arrows held or not).
		if editing_point.is_empty():
			_try_board(before)
			if not steering:
				_try_wind()
	elif bool(ride.get("wind", false)) and steering:
		_end_ride(Vector2.ZERO) # Let go of the wind: walking and falling as usual.
		_wind_locked = true # Codex review: no catch again before landing (as a jump).
		player.call("simulate", delta, axis, jump, held)
	else:
		player.call("resume_collision")
		_step_ride(delta, jump, steering)
	if _reboard_ticks > 0:
		_reboard_ticks -= 1
		if _reboard_ticks == 0:
			_release_left_graph()
	_step_clone(delta)
	tick += 1
	_step_interaction(axis, jump)
	_push_boxes(axis)
	_limit_boxes()
	_step_lost_objects()
	_step_wind_objects()
	_step_portal_objects()
	_step_shots(delta)
	_step_phases()
	_step_power()
	_step_lifts(delta)
	_step_extremums()
	_step_switches()
	_step_crumbles(delta)
	_step_arrows()
	if _death_pending:
		return # An arrow hit this tick.
	if player.call("collision_pending"):
		return # Just reset: stale overlaps of the old spot.
	if ride.is_empty() and editing_point.is_empty() and _on_spikes():
		_die("spike")
		return
	if _touches_live_wire():
		_die("shock")
		return
	if _clone_died():
		_die("clone")
		return
	wedge_hint.visible = _is_wedged() # Stuck: no death, Backspace goes back to the flag (user feedback 2026-10-14).
	if wedge_hint.visible:
		wedge_hint.position = player.position + Vector2(24, -14)
	for index: int in range(flags.size()):
		if index != active_flag and flags[index].overlaps_body(player):
			_activate_flag(index)
	if _fell_out(player.position.y, 0.0):
		_die("fall")
		return
	for trap: Area2D in trap_areas:
		if trap.overlaps_body(player):
			_die("trap")
			return
	if door_area.overlaps_body(player):
		_enter_door()


## Out of the zone on the side gravity pulls toward (user feedback 2026-10-14):
## with gravity down a body may go up over an open ceiling and come back down;
## with gravity up the bottom is open the same way; sideways both still count.
func _fell_out(y: float, extra: float) -> bool:
	var below: bool = y > zone_size.y + RULES.FALL_MARGIN + extra
	var above: bool = y < -RULES.FALL_MARGIN - 30.0 - extra
	if gravity_dir == Vector2.DOWN:
		return below
	if gravity_dir == Vector2.UP:
		return above
	return below or above


func _activate_flag(index: int) -> void:
	active_flag = index
	_take_snapshot() # Objects and levers come back to this moment (decision #22).
	for flag: int in range(flag_marks.size()):
		flag_marks[flag].color = FLAG_ON if flag == index else FLAG_OFF
		if flag_marks[flag].has_meta("art"):
			(flag_marks[flag].get_meta("art") as CanvasItem).modulate = Color.WHITE if flag == index else Color(0.6, 0.62, 0.66)
	get_node("/root/GameAudio").play_sound(&"flag")
	_refresh_hud()


## Death: the next physics tick returns to the last flag (the zone start before
## any flag). Unconfirmed formulas are dropped; confirmed Graphs stay.
func _die(_reason: String) -> void:
	if _death_pending:
		return
	deaths += 1
	_death_pending = true
	get_node("/root/GameAudio").play_sound(&"death")
	# R4-12D: a shocked or broken cube where it died (none for a fall off the
	# map); a clone's death shows at the clone (review R4-12D R1).
	var dead: CharacterBody2D = clone if _reason == "clone" and clone != null else player
	if _reason != "fall" and dead != null:
		ART.death_burst(dead.get_parent(), dead.position, "shock" if _reason == "shock" else "spike", 1, 34.0 / 16.0)
	_close_edit()


func _respawn_at_flag() -> void:
	var at: Vector2 = spawn_position if active_flag < 0 else (flags[active_flag].position + Vector2(0, -SPAWN_LIFT))
	_quiet_until = Time.get_ticks_msec() + 400 # Levers and gates go back with the flag.
	get_node("/root/GameAudio").play_sound(&"respawn") # Waits for the death sound to end.
	_respawn_generation += 1
	_wedged_ticks = 0
	if wedge_hint != null:
		wedge_hint.hide()
	ride.clear()
	_reboard_ticks = 0
	_flight_vx = 0.0
	_hop_landing = false
	_wind_locked = false
	_release_left_graph()
	_cancel_device()
	adjusting.clear()
	_remove_clone()
	_restore_snapshot()
	player.call("reset_for_respawn", at, _respawn_generation, 0)
	camera.position = _camera_target()
	camera.reset_smoothing()


func _enter_door() -> void:
	if door_final:
		_clear_stage()
	else:
		get_node("/root/GameAudio").play_sound(&"zone")
		load_zone.call_deferred(zone_index + 1)
		set_physics_process(false)
		(func() -> void: set_physics_process(true)).call_deferred()


func _clear_stage() -> void:
	if cleared:
		return
	cleared = true
	_close_edit()
	if stage_id != RULES.DEV_STAGE:
		var error: Error = PROGRESS.mark_cleared(stage_id)
		if error != OK:
			push_warning("Single Adventure progress could not be saved: %s" % error_string(error))
	get_node("/root/GameAudio").play_sound(&"clear")
	(clear_panel.get_node("Box/Title") as Label).text = "%s 클리어" % RULES.stage_title(stage_id)
	clear_panel.show()
	get_tree().create_timer(CLEAR_SECONDS).timeout.connect(func() -> void:
		if is_inside_tree():
			leave_to_select())


func leave_to_select() -> void:
	PROGRESS.remember(0, stage_id)
	get_tree().change_scene_to_file(SELECT_SCENE_PATH)


# ==========================================
# Editing (one Graph per edit point, keyboard + mouse keypad window)
# ==========================================

func _standing_point() -> String:
	if player == null:
		return ""
	for id: String in edit_points:
		if edit_points[id].overlaps_body(player):
			return id
	return ""


## Device sound, quiet while a zone is built or a flag restores it.
func _cue(event: StringName) -> void:
	if Time.get_ticks_msec() >= _quiet_until:
		get_node("/root/GameAudio").play_sound(event)


func open_edit(id: String) -> void:
	if not edit_points.has(id) or not editing_point.is_empty():
		return
	get_node("/root/GameAudio").play_sound(&"edit_open")
	editing_point = id
	_cancel_device() # A held device preview never outlives the edit (Codex review SA4a).
	ride.clear() # Editing stops the body (auto-move included).
	_flight_vx = 0.0
	_hop_landing = false
	adjusting.clear()
	var graph: GraphPlatform = edit_graphs[id]
	# A drawn Graph opens with its own role, a new one with the chosen role.
	edit_role = graph_roles.get(id, current_role) if graph.confirmed else current_role
	if point_kinds.get(id, "normal") != "normal":
		edit_role = "simple" # The other kinds draw simple Graphs only.
	_refresh_chips()
	edit_window.call("open", graph.formula if graph.confirmed else "")
	edit_grids[id].show()
	edit_banner.text = "편집 중 · %s 그래프 · Enter 확정 · ESC 취소 · 세상은 계속 움직입니다" % KIND_NAMES.get(point_kinds.get(id, "normal"), "일반")
	edit_banner.show()
	role_chips.show()
	key_guide.hide()
	_set_overview(true)


func _close_edit() -> void:
	if editing_point.is_empty():
		return
	if edit_grids.has(editing_point):
		edit_grids[editing_point].hide()
		edit_previews[editing_point].hide()
	editing_point = ""
	cannon_editing = ""
	if cannon_window != null:
		cannon_window.hide()
	if _cannon_preview != null and is_instance_valid(_cannon_preview):
		_cannon_preview.hide() # T3-F7: the preview goes with the window.
	if edit_window != null:
		edit_window.call("close")
	edit_banner.hide()
	role_chips.hide()
	key_guide.show()
	_set_overview(false)


func _on_draft(formula: String) -> void:
	if editing_point.is_empty():
		return
	var preview: GraphPlatform = edit_previews[editing_point]
	_tint_preview()
	if formula.is_empty() or not preview.try_set_formula(formula):
		preview.hide()
		return
	preview.build_graph()
	preview.set_preview_mode()
	preview.graph_label.hide()
	preview.show()


func confirm_edit(formula: String) -> void:
	if editing_point.is_empty():
		return
	var graph: GraphPlatform = edit_graphs[editing_point]
	if graph.try_set_formula(formula):
		graph.confirm_graph()
		graph.graph_label.hide()
		var kind: String = point_kinds.get(editing_point, "normal")
		if kind == "crumble":
			graph.hide() # Holds the formula; the 1-unit cells are the terrain.
			_build_crumble(editing_point)
		else:
			graph.activate_collision()
			graph.show()
		if kind == "spike":
			_build_spikes(editing_point)
		if kind == "normal":
			graph_roles[editing_point] = edit_role
			_apply_role(editing_point)
		get_node("/root/GameAudio").play_sound(&"edit_confirm")
	_close_edit()


func _build_edit_ui() -> void:
	edit_banner = Label.new()
	edit_banner.text = "편집 중 · Enter 확정 · ESC 취소 · 세상은 계속 움직입니다"
	edit_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	edit_banner.offset_top = 21
	edit_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	edit_banner.add_theme_font_size_override("font_size", 20)
	edit_banner.add_theme_color_override("font_color", UI.NAVY)
	var banner_style: StyleBoxFlat = UI.padded(UI.flat(UI.CORAL, UI.NAVY, 3, 3, 22), 20, 6)
	banner_style.content_margin_left = 58 # Room for the pencil.
	edit_banner.add_theme_stylebox_override("normal", banner_style)
	var pencil: TextureRect = UI.icon_rect("pencil", 32)
	edit_banner.add_child(pencil)
	pencil.position = Vector2(18, 6)
	edit_banner.hide()
	add_child(edit_banner)
	edit_window = EDIT_WINDOW.new() as PanelContainer
	edit_window.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	edit_window.offset_left = 48
	edit_window.offset_right = -48
	edit_window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	edit_window.offset_bottom = -16
	add_child(edit_window)
	role_chips = PanelContainer.new()
	role_chips.name = "RoleChips"
	role_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	role_chips.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.SURFACE, UI.NAVY, 3, 5, 12), 12, 8))
	var chip_row: HBoxContainer = HBoxContainer.new()
	chip_row.name = "Row"
	chip_row.add_theme_constant_override("separation", 8)
	role_chips.add_child(chip_row)
	role_chips.hide()
	add_child(role_chips)
	edit_window.connect("draft_changed", _on_draft)
	edit_window.connect("confirm_requested", confirm_edit)
	edit_window.connect("cancel_requested", func() -> void:
		get_node("/root/GameAudio").play_sound(&"ui_back")
		_close_edit())


# ==========================================
# Camera: follows the player at a fixed zoom; the wheel zooms in (never out
# past the base view). While editing, the whole zone is shown.
# ==========================================

func _camera_target() -> Vector2:
	if player == null:
		return spawn_position
	return player.position + Vector2(0, -60)


func _fit_camera() -> void:
	if camera == null or size.y <= 0.0:
		return
	if _overview:
		edit_zoom = 1.0 # A resize shows the whole zone again.
		_apply_overview()
		return
	camera.zoom = Vector2.ONE * maxf(size.y / RULES.VIEW_HEIGHT, 0.25) * zoom_factor


func set_zoom_factor(value: float) -> void:
	zoom_factor = clampf(value, 1.0, RULES.MAX_ZOOM)
	_fit_camera()


func _set_overview(enabled: bool) -> void:
	edit_zoom = 1.0 # Every edit starts at the whole zone; closing returns to the play zoom.
	if _overview == enabled:
		return
	_overview = enabled
	camera.position_smoothing_enabled = not enabled
	if enabled:
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
		_apply_overview()
	else:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = roundi(zone_size.x)
		camera.limit_bottom = roundi(zone_size.y + 60.0)
		_fit_camera()
		camera.position = _camera_target()
		camera.reset_smoothing()


## The whole zone in the area left free by the HUD and the edit window.
func _apply_overview() -> void:
	var top: float = 84.0
	var bottom: float = size.y - 12.0
	if edit_window.visible:
		bottom = size.y - edit_window.get_combined_minimum_size().y - 28.0 - role_chips.get_combined_minimum_size().y - 8.0
	var area: Rect2 = Rect2(12.0, top, size.x - 24.0, maxf(bottom - top, 80.0))
	var shown: Vector2 = Vector2(zone_size.x, zone_size.y + 60.0)
	var zoom: float = minf(area.size.x / shown.x, area.size.y / shown.y)
	camera.zoom = Vector2.ONE * zoom
	camera.position = shown * 0.5 - (area.get_center() - size * 0.5) / zoom
	camera.reset_smoothing()
	camera.force_update_scroll()


## Wheel over the edit view (user feedback 2026-10-14: Graphs are small on a
## big screen): zooms about the cursor, back out to the whole zone at most.
func zoom_edit_view(value: float, at: Vector2) -> void:
	value = clampf(value, 1.0, EDIT_MAX_ZOOM)
	if is_equal_approx(value, edit_zoom):
		return
	var spot: Vector2 = camera.position + (at - size * 0.5) / camera.zoom.x
	edit_zoom = value
	if is_equal_approx(value, 1.0):
		_apply_overview()
		return
	_apply_overview() # The whole-zone zoom is the base.
	var base: float = camera.zoom.x
	camera.zoom = Vector2.ONE * base * value
	camera.position = spot - (at - size * 0.5) / camera.zoom.x
	camera.reset_smoothing()
	camera.force_update_scroll()


func _process(delta: float) -> void:
	ART.show_guide(key_guide, ART.guide_folded(_guide_since), kb.name_of("guide"))
	ART.fade_guide(key_guide, [player, clone], delta) # UX-4: no guide over the body.
	if player != null and not _overview:
		camera.position = _camera_target()
	if role_chips.visible:
		role_chips.position = Vector2(edit_window.position.x, edit_window.position.y - role_chips.size.y - 8.0)
	_wind_clock += delta
	_flow_wind()
	_spark_clock += delta
	if _spark_clock >= SPARK_SECONDS:
		_spark_clock = 0.0
		_crackle()
	var standing: String = _standing_point()
	for id: String in edit_hints:
		edit_hints[id].visible = id == standing and editing_point.is_empty()
	_update_world_ui()


# ==========================================
# Input
# ==========================================

func _input(event: InputEvent) -> void:
	if settings_panel != null and settings_panel.visible:
		settings_panel.call("handle_modal_input", event) # The settings window owns the keys (2026-10-17).
		return
	if event is InputEventKey and event.pressed and not event.echo and editing_point.is_empty() and kb.matches(event, "guide"):
		get_viewport().set_input_as_handled()
		ART.toggle_guide(_guide_since) # R3-3: open or fold the key guide.
		return
	if cannon_window != null and cannon_window.visible:
		if event is InputEventKey and event.pressed and (event as InputEventKey).keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			get_node("/root/GameAudio").play_sound(&"ui_back")
			_close_edit() # The cannon window: ESC cancels, the buttons take ← → Enter.
		return
	if edit_window.visible and event is InputEventMouseButton and event.pressed:
		var wheel: MouseButton = (event as InputEventMouseButton).button_index
		var at: Vector2 = (event as InputEventMouseButton).position
		if wheel in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN] and not edit_window.get_global_rect().has_point(at) and not role_chips.get_global_rect().has_point(at):
			get_viewport().set_input_as_handled()
			zoom_edit_view(edit_zoom * (1.15 if wheel == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15), at)
			return
	if event is InputEventKey and event.pressed and not event.echo and (event as InputEventKey).ctrl_pressed and not cleared and not menu.visible and not back_dialog.visible:
		var code: Key = (event as InputEventKey).physical_keycode
		if not ROLE_KEYS.has(code):
			code = (event as InputEventKey).keycode
		if ROLE_KEYS.has(code):
			get_viewport().set_input_as_handled() # Never typed into the formula.
			choose_role(ROLE_KEYS[code])
			return
	if edit_window.visible or cleared:
		return # The edit window owns typing, Enter and ESC.
	if event is InputEventMouseButton and event.pressed and not menu.visible and not back_dialog.visible:
		var button: MouseButton = (event as InputEventMouseButton).button_index
		if button in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			set_zoom_factor(zoom_factor + (0.1 if button == MOUSE_BUTTON_WHEEL_UP else -0.1))
			get_viewport().set_input_as_handled()
		return
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	var key: InputEventKey = event as InputEventKey
	if back_dialog.visible:
		get_viewport().set_input_as_handled()
		if key.keycode == KEY_BACKSPACE:
			confirm_back()
		elif key.keycode == KEY_ESCAPE:
			close_back_dialog()
		return
	if key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if menu.visible:
			get_node("/root/GameAudio").play_sound(&"ui_back")
			_close_menu()
		else:
			_open_menu()
		return
	if menu.visible:
		return
	if key.keycode == KEY_BACKSPACE:
		get_viewport().set_input_as_handled()
		open_back_dialog()
	elif kb.matches(key, "clone") and not key.ctrl_pressed and clone != null:
		get_viewport().set_input_as_handled()
		swap_bodies()
	elif event.is_action_pressed("adv_edit"):
		var id: String = _standing_point()
		if not id.is_empty():
			get_viewport().set_input_as_handled()
			open_edit(id)
			return


# ==========================================
# HUD, menu, Backspace window, Clear
# ==========================================

## Navy chip (UI redesign 2026-10-17, S11a): white text on navy, a coloured
## edge for the meaning (flag green, developer purple).
func _note_style(border: Color) -> StyleBoxFlat:
	return UI.padded(UI.flat(UI.NAVY, border, 3, 3, 20), 16, 4)


func _build_hud() -> void:
	# Top-left chips (S11a): stage · zone, then flags, then the developer badge.
	var chips: HBoxContainer = HBoxContainer.new()
	chips.name = "HudChips"
	chips.position = Vector2(21, 21)
	chips.add_theme_constant_override("separation", 12)
	chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(chips)
	zone_label = Label.new()
	zone_label.add_theme_font_size_override("font_size", 22)
	zone_label.add_theme_color_override("font_color", Color.WHITE)
	zone_label.add_theme_stylebox_override("normal", _note_style(UI.NAVY))
	chips.add_child(zone_label)
	flag_label = Label.new()
	flag_label.add_theme_font_size_override("font_size", 22)
	flag_label.add_theme_color_override("font_color", Color.WHITE)
	var flag_style: StyleBoxFlat = _note_style(UI.NAVY)
	flag_style.content_margin_left = 54 # Room for the pixel flag.
	flag_label.add_theme_stylebox_override("normal", flag_style)
	var flag_icon: TextureRect = UI.icon_rect("flag", 32)
	flag_label.add_child(flag_icon)
	flag_icon.position = Vector2(14, 1)
	chips.add_child(flag_label)
	dev_badge = Label.new()
	dev_badge.text = "개발자 모드"
	dev_badge.add_theme_font_size_override("font_size", 20)
	dev_badge.add_theme_color_override("font_color", UI.NAVY)
	dev_badge.add_theme_stylebox_override("normal", UI.padded(UI.flat(Color("e6dcf7"), Color("8e6bd6"), 3, 3, 20), 16, 4))
	chips.add_child(dev_badge)
	var pause: Button = UI.icon_button("pause", Vector2(64, 60))
	pause.name = "PauseButton"
	pause.tooltip_text = "메뉴 (Esc)"
	pause.pressed.connect(func() -> void:
		if not menu.visible and not back_dialog.visible and not cleared and editing_point.is_empty():
			_open_menu())
	add_child(pause)
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pause.offset_right = -21
	pause.offset_top = 21
	title_label = Label.new()
	title_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	title_label.offset_top = -120
	title_label.offset_bottom = -120
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 64)
	title_label.add_theme_color_override("font_color", UI.NAVY)
	title_label.add_theme_color_override("font_outline_color", UI.BG)
	title_label.add_theme_constant_override("outline_size", 12)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.modulate.a = 0.0
	add_child(title_label)
	key_guide = PanelContainer.new()
	key_guide.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	key_guide.offset_left = 21
	key_guide.offset_top = 92
	key_guide.modulate.a = 0.82
	key_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_guide.add_theme_stylebox_override("panel", UI.padded(UI.flat(Color(UI.SURFACE, 0.92), UI.NAVY, 3, 5, 12), 16, 10))
	var text: Label = Label.new()
	text.name = "Text" # Lines for this zone only: _refresh_key_guide (UX 2026-10-17).
	text.add_theme_font_size_override("font_size", 20)
	text.add_theme_color_override("font_color", UI.NAVY)
	key_guide.add_child(text)
	add_child(key_guide)


## Key guide with only the keys this zone uses (UX 2026-10-17): moving,
## jumping and the menu always; every device line only where that device is.
func _refresh_key_guide() -> void:
	if key_guide == null:
		return
	var has_normal_point: bool = false
	for id: String in edit_points:
		has_normal_point = has_normal_point or point_kinds.get(id, "normal") == "normal"
	var lines: PackedStringArray = PackedStringArray(["{left} {right}  이동", "↑ / {jump}  점프"])
	if not edit_points.is_empty():
		lines.append("{edit}  편집점")
	if has_normal_point:
		lines.append("Ctrl + Q W E R  그래프 역할")
	if not levers.is_empty() or not boxes.is_empty() or not balls.is_empty():
		lines.append("{interact}  잡기 · 레버 (누르는 동안 들기)")
	var adjusters: PackedStringArray = PackedStringArray() # Only the devices this zone has (UI list 7).
	if not range_handles.is_empty():
		adjusters.append("손잡이")
	if not dials.is_empty():
		adjusters.append("다이얼")
	if not repairs.is_empty():
		adjusters.append("수리 (↑ ↓)")
	if not adjusters.is_empty():
		lines.append("{interact} + {left} {right}  %s" % " · ".join(adjusters))
	if not calculus.is_empty(): # Its own keys: F once more, F + ↓ back to the start.
		lines.append("{interact}  미분 · 적분 한 번 더 · {interact} + ↓  처음 식")
	if not tangents.is_empty():
		lines.append("곡선 위 {interact}  접선 다리 · {interact} + ↓  지우기")
	if not lifts.is_empty():
		lines.append("손잡이로 구간 → 넓이만큼 승강기")
	if not gravity_devices.is_empty():
		lines.append("{interact} + 방향키  중력")
	if not cannons.is_empty(): # F fires on the lever, F at the cannon picks the function (T2-D4).
		lines.append("{interact}  대포 발사 · {aim} + {left} {right}  각도")
		lines.append("대포 앞 {interact}  대포 함수")
	if not clone_devices.is_empty():
		lines.append("{interact}  분신 만들기 · {clone}  몸 바꾸기")
	if not portals.is_empty():
		lines.append("{interact}  연결 문 들어가기")
	if not launchers.is_empty():
		lines.append("{defend1} {defend2} {defend3} {defend4}  방어")
	if not flags.is_empty():
		lines.append("Backspace  깃발로")
	lines.append("ESC  메뉴 · 휠  확대")
	lines.append("{guide}  키 안내 접기")
	kb.bind_text(key_guide.get_child(0) as Label, "\n".join(lines))


func _refresh_hud() -> void:
	_refresh_key_guide()
	zone_label.text = "%s · 구역 %d / %d" % [RULES.stage_title(stage_id), zone_index + 1, RULES.zone_count(stage_id)]
	flag_label.text = "깃발 %d / %d" % [active_flag + 1, flags.size()]
	flag_label.visible = not flags.is_empty()
	dev_badge.visible = PROGRESS.dev_mode


func _show_title(text: String) -> void:
	title_label.text = text
	title_label.modulate.a = 1.0
	if _title_tween != null:
		_title_tween.kill()
	_title_tween = create_tween()
	_title_tween.tween_interval(1.0)
	_title_tween.tween_property(title_label, "modulate:a", 0.0, 0.8)


func _menu_button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(420, 64)
	button.add_theme_font_size_override("font_size", 26)
	button.focus_mode = Control.FOCUS_NONE # Mouse or the listed keys.
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build_menu() -> void:
	menu = PanelContainer.new()
	menu.name = "Menu"
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(menu)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	menu.add_child(box)
	box.add_child(UI.window_title("메뉴", "pause")) # Pause look (S8b): mint 계속하기 first.
	menu_resume = _menu_button(box, "계속하기", _close_menu)
	menu_resume.theme_type_variation = &"MintButton"
	var back: Button = _menu_button(box, "체크포인트로", func() -> void:
		_close_menu()
		open_back_dialog())
	var settings: Button = _menu_button(box, "설정", func() -> void:
		settings_panel.call("open_panel", menu_resume, true))
	var leave: Button = _menu_button(box, "스테이지 선택으로", func() -> void:
		_close_menu()
		leave_to_select())
	UI.add_button_icon(back, "flag", 28)
	UI.add_button_icon(settings, "gear", 28)
	UI.add_button_icon(leave, "back", 28)
	settings_panel = preload("res://scenes/audio_settings.tscn").instantiate() as Control
	add_child(settings_panel)
	menu_dev = CheckButton.new()
	menu_dev.text = "개발자 모드"
	menu_dev.add_theme_font_size_override("font_size", 20)
	UI.flat_check(menu_dev)
	menu_dev.toggled.connect(func(on: bool) -> void:
		PROGRESS.set_dev_mode(on)
		_refresh_hud()
		menu_jump.visible = on)
	box.add_child(menu_dev)
	menu_jump = VBoxContainer.new()
	box.add_child(menu_jump)
	# Developer: collision outlines shown at once (every shape redraws), and a
	# separate zone restart (user feedback 2026-10-14).
	var outlines: CheckButton = CheckButton.new()
	outlines.name = "CollisionOutlines"
	outlines.text = "충돌 경계 보기"
	outlines.focus_mode = Control.FOCUS_NONE
	outlines.toggled.connect(func(on: bool) -> void:
		get_tree().debug_collisions_hint = on
		for shape: Node in world.find_children("*", "CollisionShape2D", true, false):
			(shape as CollisionShape2D).queue_redraw())
	menu_jump.add_child(outlines)
	var restart: Button = Button.new()
	restart.name = "RestartZone"
	restart.text = "구역 다시 시작"
	restart.focus_mode = Control.FOCUS_NONE
	restart.pressed.connect(func() -> void:
		_close_menu()
		load_zone(zone_index))
	menu_jump.add_child(restart)
	# Keyboard too (Codex review SA0): ↑ ↓ cycle the four items, Enter picks.
	var order: Array[Control] = [menu_resume, back, settings, leave, menu_dev]
	for index: int in range(order.size()):
		var item: Control = order[index]
		item.focus_mode = Control.FOCUS_ALL
		item.focus_neighbor_bottom = item.get_path_to(order[(index + 1) % order.size()])
		item.focus_neighbor_top = item.get_path_to(order[(index + order.size() - 1) % order.size()])
		item.focus_neighbor_left = NodePath(".")
		item.focus_neighbor_right = NodePath(".")
	menu.hide()


## A titled row of jump buttons (zones and flags apart, user feedback 2026-10-14).
func _jump_row(text: String) -> GridContainer:
	var title: Label = Label.new()
	title.text = text
	title.add_theme_font_size_override("font_size", 20)
	title.add_theme_color_override("font_color", UI.TITLE)
	menu_jump.add_child(title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	menu_jump.add_child(grid)
	return grid


## Developer mode: jump to any zone of this stage or any flag of this zone.
func _rebuild_jump_menu() -> void:
	for child: Node in menu_jump.get_children():
		if child.name == "CollisionOutlines":
			(child as CheckButton).set_pressed_no_signal(get_tree().debug_collisions_hint)
			continue # Kept: only the jump buttons depend on the zone.
		if child.name == "RestartZone":
			continue
		menu_jump.remove_child(child)
		child.queue_free()
	var grid: GridContainer = _jump_row("개발자 · 구역 이동")
	for index: int in range(RULES.zone_count(stage_id)):
		var jump: Button = Button.new()
		jump.text = "구역 %d" % (index + 1)
		jump.focus_mode = Control.FOCUS_NONE
		jump.pressed.connect(func() -> void:
			_close_menu()
			load_zone(index))
		grid.add_child(jump)
	if not flags.is_empty():
		grid = _jump_row("개발자 · 깃발 이동")
	for index: int in range(flags.size()):
		var jump: Button = Button.new()
		jump.text = "깃발 %d" % (index + 1)
		jump.focus_mode = Control.FOCUS_NONE
		jump.pressed.connect(func() -> void:
			_close_menu()
			_activate_flag(index)
			_respawn_at_flag())
		grid.add_child(jump)
	menu_jump.visible = PROGRESS.dev_mode


func _open_menu() -> void:
	get_node("/root/GameAudio").play_sound(&"ui")
	menu_dev.set_pressed_no_signal(PROGRESS.dev_mode)
	menu_jump.visible = PROGRESS.dev_mode
	menu.show()
	menu_resume.grab_focus()


func _close_menu() -> void:
	menu.hide()
	if settings_panel != null and settings_panel.visible:
		settings_panel.call("close_panel") # Closed by the game (downed, phase): the menu keys stop with it.
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()


## Backspace window (decision S4b): Backspace again = go back, ESC = cancel,
## both buttons work with the mouse too.
func _build_back_dialog() -> void:
	back_dialog = ColorRect.new()
	back_dialog.name = "BackDialog"
	back_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_dialog.color = UI.DIM
	back_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back_dialog)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_dialog.add_child(center)
	var panel: PanelContainer = PanelContainer.new() # Theme window look (S2a).
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	panel.add_child(box)
	box.add_child(UI.window_title("마지막 깃발로 돌아갈까요?", "flag", UI.FONT_PANEL_TITLE + 4))
	var note: Label = Label.new()
	note.text = "그린 그래프는 그대로 남아요."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.theme_type_variation = &"SubLabel"
	box.add_child(note)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	back_confirm = _menu_button(row, "돌아가기  Backspace", confirm_back)
	back_confirm.custom_minimum_size = Vector2(300, 64)
	back_confirm.theme_type_variation = &"CoralButton"
	var cancel: Button = _menu_button(row, "취소  ESC", close_back_dialog)
	cancel.custom_minimum_size = Vector2(220, 64)
	back_dialog.hide()


func open_back_dialog() -> void:
	if cleared:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	back_dialog.show()


func close_back_dialog() -> void:
	if back_dialog.visible:
		get_node("/root/GameAudio").play_sound(&"ui_back")
	back_dialog.hide()


func confirm_back() -> void:
	back_dialog.hide()
	_close_edit()
	_respawn_at_flag()


func _build_clear_panel() -> void:
	clear_panel = PanelContainer.new()
	clear_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	clear_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	clear_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	clear_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clear_panel.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.SURFACE, UI.NAVY, 3, 8, 13), 48, 28))
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 10)
	clear_panel.add_child(box)
	var mark: TextureRect = UI.icon_rect("flag", 64)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(mark)
	var title: Label = Label.new()
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 44)
	title.add_theme_color_override("font_color", UI.TITLE)
	box.add_child(title)
	var note: Label = Label.new()
	note.text = "잠시 후 스테이지 선택으로 돌아가요"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.theme_type_variation = &"SubLabel"
	box.add_child(note)
	clear_panel.hide()
	add_child(clear_panel)


# ==========================================
# SA1: devices, F interaction, arrows and defense
# Layout keys: "levers" [{id, position}], "plates" [{id, position, width?}],
# "gates" [{rect, needs}], "launchers" [{position, angle | aim, period,
# offset, speed, off_when?}], "boxes" [center], "balls" [center]. A gate opens
# and a launcher stops while every switch in its list is on.
# ==========================================

func _build_devices() -> void:
	for data: Dictionary in zone.get("levers", []):
		_add_lever(data)
	for data: Dictionary in zone.get("plates", []):
		_add_plate(data)
	for data: Dictionary in zone.get("gates", []):
		_add_gate(data)
	for data: Dictionary in zone.get("launchers", []):
		_add_launcher(data)
	for entry: Variant in zone.get("boxes", []):
		boxes.append(_add_tracked_object(entry, false))
	for entry: Variant in zone.get("balls", []):
		balls.append(_add_tracked_object(entry, true))


## Entry = a center, or {at, until}: needed only before flag "until".
func _add_tracked_object(entry: Variant, ball: bool) -> RigidBody2D:
	var at: Vector2 = entry if entry is Vector2 else (entry as Dictionary)["at"]
	var body: RigidBody2D = _add_object(at, ball)
	object_info[body] = {"home": at, "until": int(entry.get("until", -1)) if entry is Dictionary else -1, "parked": false}
	return body


## Up/down lever on the floor: F toggles it while the player stands at it.
func _add_lever(data: Dictionary) -> void:
	var area: Area2D = Area2D.new()
	area.name = "Lever_" + String(data["id"])
	area.position = data["position"]
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(60, 60)
	shape.shape = box
	shape.position = Vector2(0, -30)
	area.add_child(shape)
	var base: ColorRect = ColorRect.new()
	base.position = Vector2(-16, -14)
	base.size = Vector2(32, 14)
	base.color = Color("3c4650")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(base)
	var handle: Line2D = Line2D.new()
	handle.points = PackedVector2Array([Vector2(0, -12), Vector2(0, -44)])
	handle.width = 6.0
	handle.rotation = -0.5
	handle.default_color = LEVER_COLOR_OFF
	area.add_child(handle)
	# Pixel lever (UI-5); the old base and handle stay hidden for the state code.
	base.hide()
	handle.hide()
	var art_on: Sprite2D = ART.sprite("lever_on", 48, Vector2(0, -24))
	var art_off: Sprite2D = ART.sprite("lever_off", 48, Vector2(0, -24))
	art_on.hide()
	area.add_child(art_on)
	area.add_child(art_off)
	world.add_child(area)
	levers[String(data["id"])] = {"area": area, "handle": handle, "on": false, "art_on": art_on, "art_off": art_off}


func _set_lever(id: String, on: bool) -> void:
	var lever: Dictionary = levers[id]
	lever["on"] = on
	var handle: Line2D = lever["handle"]
	handle.rotation = 0.5 if on else -0.5
	handle.default_color = LEVER_COLOR_ON if on else LEVER_COLOR_OFF
	if lever.has("art_on"):
		ART.set_lever(lever["art_on"], lever["art_off"], on)


## Pressure plate: on while the player, a box or a ball rests on it.
func _add_plate(data: Dictionary) -> void:
	var width: float = float(data.get("width", 80.0))
	var area: Area2D = Area2D.new()
	area.name = "Plate_" + String(data["id"])
	area.position = data["position"]
	area.collision_layer = 0
	area.collision_mask = 2 | OBJECT_LAYER
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(width - 8.0, 16)
	shape.shape = box
	shape.position = Vector2(0, -10)
	area.add_child(shape)
	var top: ColorRect = ColorRect.new()
	top.position = Vector2(-width * 0.5, -PLATE_HEIGHT)
	top.size = Vector2(width, PLATE_HEIGHT)
	top.color = Color("edc76b")
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(top)
	top.self_modulate.a = 0.0 # Pixel plate tile (UI-6), tinted green while pressed.
	top.add_child(ART.patch("plate_tile", Rect2(Vector2(0, -4), Vector2(width, 16)), 4))
	world.add_child(area)
	plates[String(data["id"])] = {"area": area, "top": top, "on": false}


## Gate: a real solid block while closed; open = no collision, faint outline.
func _add_gate(data: Dictionary) -> void:
	var rect: Rect2 = data["rect"]
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "Gate%d" % gates.size()
	body.position = rect.get_center()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	var visual: ColorRect = ColorRect.new()
	visual.position = -rect.size * 0.5
	visual.size = rect.size
	visual.color = Color("fff8ec") # Striped barrier (UI-5).
	visual.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(visual)
	# Striped barrier tile at any size (UI-6); the fade on `visual` reaches it.
	visual.self_modulate.a = 0.0
	visual.add_child(ART.patch("gate_tile", Rect2(Vector2.ZERO, rect.size), 3))
	world.add_child(body)
	gates.append({"shape": shape, "visual": visual, "needs": PackedStringArray(data["needs"]), "open": false})


func _add_launcher(data: Dictionary) -> void:
	var at: Vector2 = data["position"]
	var direction: Vector2 = Vector2.from_angle(-deg_to_rad(float(data.get("angle", 0.0))))
	if data.has("aim"):
		for point: Dictionary in zone.get("edit_points", []):
			if point["id"] == data["aim"]:
				direction = ((point["position"] as Vector2) + Vector2(0, -DEFENSE.BODY_HALF) - at).normalized()
	var node: Node2D = Node2D.new()
	node.position = at
	node.rotation = direction.angle()
	var body: Polygon2D = Polygon2D.new()
	body.polygon = PackedVector2Array([Vector2(-14, -12), Vector2(10, -12), Vector2(18, 0), Vector2(10, 12), Vector2(-14, 12)])
	body.color = NAVY
	body.hide() # Pixel launcher below (UI-5).
	node.add_child(body)
	node.add_child(ART.sprite("launcher", 40, Vector2(2, 0)))
	var solid: StaticBody2D = _launcher_solid(node)
	world.add_child(node)
	launchers.append({"position": at, "direction": direction, "period": int(data["period"]), "offset": int(data["offset"]),
		"speed": float(data["speed"]), "node": node, "off_when": PackedStringArray(data.get("off_when", [])), "rids": [solid.get_rid()]})


## T1-E (user 2026-10-20): a launcher is a solid block (stand on it, bump
## into it), turned with its picture; its own arrows pass out of it.
func _launcher_solid(node: Node2D) -> StaticBody2D:
	var solid: StaticBody2D = StaticBody2D.new()
	solid.name = "Solid"
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = LAUNCHER_SIZE
	shape.shape = box
	shape.position = Vector2(2, 0) # Under the picture.
	solid.add_child(shape)
	node.add_child(solid)
	return solid


## Box or ball (both held overhead): real rigid bodies on their own
## layer, solid to the player, terrain, Graphs and each other.
func _add_object(at: Vector2, ball: bool) -> RigidBody2D:
	var body: RigidBody2D = RigidBody2D.new()
	body.name = ("Ball%d" % balls.size()) if ball else ("Box%d" % boxes.size())
	body.position = at
	body.collision_layer = OBJECT_LAYER
	body.collision_mask = OBJECT_MASK
	body.lock_rotation = not ball
	body.z_index = 1 # In front of doors and devices (user feedback 2026-10-14).
	body.linear_damp = BALL_DAMP if ball else 0.0
	body.can_sleep = false
	body.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
	var material: PhysicsMaterial = PhysicsMaterial.new()
	material.friction = 0.5 if ball else 1.0
	material.bounce = BALL_BOUNCE if ball else 0.05
	if ball:
		body.mass = BALL_MASS
	body.physics_material_override = material
	var shape: CollisionShape2D = CollisionShape2D.new()
	if ball:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = BALL_RADIUS
		shape.shape = circle
		var disc: Polygon2D = Polygon2D.new()
		var points: PackedVector2Array = PackedVector2Array()
		for step: int in range(24):
			points.append(Vector2.from_angle(TAU * step / 24.0) * BALL_RADIUS)
		disc.polygon = points
		disc.color = Color("f0963c")
		disc.hide() # Pixel ball below (UI-5).
		body.add_child(disc)
		body.add_child(ART.sprite("ball", BALL_RADIUS * 2.0 + 4.0))
		var stripe: Line2D = Line2D.new()
		stripe.points = PackedVector2Array([Vector2(-BALL_RADIUS + 4, 0), Vector2(BALL_RADIUS - 4, 0)])
		stripe.width = 3.0
		stripe.default_color = NAVY
		stripe.hide() # The pixel ball's shine shows the roll.
		body.add_child(stripe)
	else:
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2(BOX_SIZE, BOX_SIZE)
		shape.shape = square
		var crate: ColorRect = ColorRect.new()
		crate.position = Vector2(-BOX_SIZE * 0.5, -BOX_SIZE * 0.5)
		crate.size = Vector2(BOX_SIZE, BOX_SIZE)
		crate.color = Color("c4965f")
		crate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crate.hide() # Pixel crate below (UI-5).
		body.add_child(crate)
		body.add_child(ART.sprite("box", BOX_SIZE))
	body.add_child(shape)
	world.add_child(body)
	if ball:
		return body
	var top: AnimatableBody2D = AnimatableBody2D.new()
	top.name = body.name + "Solid"
	top.collision_layer = TOP_LAYER
	top.collision_mask = 0
	top.sync_to_physics = false # Moved by _sync_tops() every physics step.
	var top_shape: CollisionShape2D = CollisionShape2D.new()
	var solid: RectangleShape2D = RectangleShape2D.new()
	solid.size = Vector2(BOX_SIZE - 2.0, BOX_SIZE - 4.0)
	top_shape.shape = solid
	top_shape.position = Vector2(0, -2.0) # Top flush with the box, bottom 4px up.
	top.add_child(top_shape)
	world.add_child(top)
	object_tops[body] = top
	_sync_top(body)
	return body


func _sync_top(body: RigidBody2D) -> void:
	if not object_tops.has(body):
		return
	var top: AnimatableBody2D = object_tops[body]
	top.global_position = body.global_position
	(top.get_child(0) as CollisionShape2D).disabled = body == carried or _is_parked(body)


## A lost object that is no longer needed (hidden; Codex review SA1): no solid
## copy, never grabbed, pushed or speed-limited until a flag restore.
func _is_parked(body: RigidBody2D) -> bool:
	return bool(object_info.get(body, {}).get("parked", false))


func _sync_tops() -> void:
	for body: RigidBody2D in object_tops:
		_sync_top(body)


## Text-only, semi-transparent like "G 편집" (user feedback 2026-10-14): what F does here.
func _world_hint() -> Label:
	var label: Label = Label.new()
	label.text = "F"
	label.size = Vector2(320, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20) # UI list 5: no text under 20.
	label.add_theme_color_override("font_color", NAVY)
	label.modulate.a = 0.75
	label.z_index = 20 # In front of the players and objects (user report 2026-10-18).
	label.add_theme_color_override("font_outline_color", Color("fdf3e1"))
	label.add_theme_constant_override("outline_size", 6)
	label.hide()
	world.add_child(label)
	return label


# ------------------------------------------ F interaction

## F tap: a lever at hand toggles. F held: a box or a ball goes overhead.
## Releasing F puts it down in front, or throws it with ← → held (a box in the
## air only, a ball anywhere; multi rule since 2026-10-18).
func _step_interaction(axis: float, jump: bool) -> void:
	var busy: bool = menu.visible or back_dialog.visible or not editing_point.is_empty()
	var held: bool = Input.is_action_pressed("adv_interact") and not busy
	var pressed: bool = Input.is_action_just_pressed("adv_interact") and not busy
	if not adjusting.is_empty():
		if busy:
			_cancel_device() # A menu or the Backspace window drops a held preview (Codex review SA4a).
			adjusting.clear()
		elif held:
			match String(adjusting.get("kind", "range")):
				"dial":
					_step_dial()
				"repair":
					_step_repair()
				"gravity":
					_step_gravity_pick()
				"calculus":
					_step_calculus()
				"tangent":
					_step_tangent()
				_:
					_step_adjust()
		else:
			_release_device()
		return
	if carried != null:
		if held or busy: # A menu or window never counts as letting go (Codex review SA4c).
			_place_body(carried, player.position - gravity_dir * CARRY_LIFT, player.velocity)
		elif carried in balls:
			_let_go_ball(Input.get_axis("adv_left", "adv_right"))
		else:
			var aim: float = Input.get_axis("adv_left", "adv_right")
			if not player.is_on_floor() and aim != 0.0:
				_throw_box(signf(aim)) # Jump with the box, let go of F with ← or → (user feedback 2026-10-14).
			else:
				_drop_box()
	if pressed and carried == null:
		for device: Dictionary in clone_devices:
			if (device["button"] as Area2D).overlaps_body(player):
				_make_clone(device)
				return
		for id: String in portals:
			if (portals[id]["area"] as Area2D).overlaps_body(player):
				_enter_portal(id, player)
				return
		for id: String in cannons:
			# Review T2-D4: where the spot and the lever meet, F fires only once a function is set.
			if (cannons[id]["lever"] as Area2D).overlaps_body(player) and (not String(cannons[id]["fn"]).is_empty() or not (cannons[id]["spot"] as Area2D).overlaps_body(player)):
				_fire(id)
				return
		for id: String in cannons:
			if (cannons[id]["spot"] as Area2D).overlaps_body(player):
				open_cannon(id) # T2-D4: F at the cannon itself picks its function.
				return
		for index: int in range(gravity_devices.size()):
			if (gravity_devices[index]["area"] as Area2D).overlaps_body(player):
				adjusting = {"kind": "gravity", "index": index, "pick": Vector2.ZERO}
				_show_gravity_arrows(index)
				get_node("/root/GameAudio").play_sound(&"ui")
				return
		for id: String in calculus:
			if (calculus[id]["area"] as Area2D).overlaps_body(player):
				adjusting = {"kind": "calculus", "id": id}
				_preview_calculus(id, _calculus_step(id))
				get_node("/root/GameAudio").play_sound(&"ui")
				return
		for kind: String in ["dial", "repair"]:
			var devices: Dictionary = dials if kind == "dial" else repairs
			for id: String in devices:
				if (devices[id]["area"] as Area2D).overlaps_body(player):
					adjusting = {"kind": kind, "id": id, "held": 0, "held_v": 0}
					devices[id]["pending"] = _device_state(kind, id)
					_preview_device(kind, id)
					get_node("/root/GameAudio").play_sound(&"ui")
					return
		for handle: Dictionary in range_handles:
			if (handle["area"] as Area2D).overlaps_body(player):
				adjusting = {"kind": "range", "id": handle["id"], "end": handle["end"], "held": 0}
				get_node("/root/GameAudio").play_sound(&"ui")
				return
		for id: String in levers:
			if (levers[id]["area"] as Area2D).overlaps_body(player):
				_set_lever(id, not bool(levers[id]["on"]))
				get_node("/root/GameAudio").play_sound(&"lever")
				return
		for id: String in tangents: # After levers, before boxes: the same order as the hint (review R2-2).
			var x0: float = _tangent_spot(id)
			if is_finite(x0):
				adjusting = {"kind": "tangent", "id": id, "x0": x0, "clear": false}
				_preview_tangent(id)
				get_node("/root/GameAudio").play_sound(&"ui")
				return
		var box: RigidBody2D = _reachable(boxes)
		if box != null:
			carried = box
			box.freeze = true
			box.collision_layer = 0 # Overhead: no collision until it is put down.
			box.collision_mask = 0
			_sync_top(box)
			return
		var ball: RigidBody2D = _reachable(balls)
		if ball != null:
			carried = ball # Overhead like a box (multi rule, 2026-10-18).
			ball.freeze = true
			ball.collision_layer = 0
			ball.collision_mask = 0


## Walking into a box on the floor pushes it at BOX_PUSH_SPEED (the box's solid
## copy stops the player itself; user feedback 2026-10-13: boxes move, but
## heavier than a ball).
func _push_boxes(axis: float) -> void:
	if axis == 0.0 or not player.is_on_floor() or not editing_point.is_empty():
		return
	var box: RigidBody2D = _box_ahead(axis)
	if box != null:
		box.linear_velocity.x = signf(axis) * BOX_PUSH_SPEED * _uphill_push_factor(axis)
	if carried != null or Input.is_action_pressed("adv_interact") or _push_factor(axis) < BALL_PUSH_FACTOR:
		return # Holding something, reaching for the ball with F, or a box right ahead of it: no kick.
	for ball: RigidBody2D in balls:
		if _is_parked(ball):
			continue
		var offset: Vector2 = ball.position - player.position
		if signf(offset.x) == signf(axis) and absf(offset.x) <= 15.0 + BALL_RADIUS + 3.0 and absf(offset.y + 3.0) < 14.0 and ball.linear_velocity.x * signf(axis) < BALL_KICK_SPEED:
			ball.linear_velocity.x = signf(axis) * BALL_KICK_SPEED # Kicked ahead (multi rule, 2026-10-18).


## The box right in front of the walking player (higher up when on a slope).
func _box_ahead(axis: float) -> RigidBody2D:
	var normal: Vector2 = player.get_floor_normal()
	var rise: float = absf(normal.x / normal.y) if absf(normal.y) > 0.001 else 0.0
	for box: RigidBody2D in boxes:
		if box == carried or _is_parked(box):
			continue
		var offset: Vector2 = box.position - player.position
		if signf(offset.x) == signf(axis) and absf(offset.x) <= 15.0 + BOX_SIZE * 0.5 + 3.0 and absf(offset.y + 5.0) < 12.0 + absf(offset.x) * rise:
			return box
	return null


## Pushing a box uphill slows the player and the box like carrying does
## (user feedback 2026-10-14); the walk would otherwise shove it at full speed.
func _uphill_push_factor(axis: float) -> float:
	if axis == 0.0 or carried != null or not player.is_on_floor():
		return 1.0
	var normal: Vector2 = player.get_floor_normal()
	if normal.x * axis >= 0.0 or absf(normal.y) < 0.001 or _box_ahead(axis) == null:
		return 1.0
	return _box_slope_factor(absf(normal.x / normal.y))


## Walking straight into a ball that is not held: the player slows to 75 %;
## with a box right in front of that ball, to the box push speed, so a ball
## squeezed between never hands the walk speed on to the box (user feedback).
func _push_factor(axis: float) -> float:
	if not player.is_on_floor():
		return 1.0
	for ball: RigidBody2D in balls:
		if ball == carried or _is_parked(ball):
			continue
		var offset: Vector2 = ball.position - player.position
		if signf(offset.x) == signf(axis) and absf(offset.x) <= 15.0 + BALL_RADIUS + 3.0 and absf(offset.y + 3.0) < 14.0:
			for box: RigidBody2D in boxes:
				var ahead: Vector2 = box.position - ball.position
				if box != carried and not _is_parked(box) and signf(ahead.x) == signf(axis) and absf(ahead.x) <= BALL_RADIUS + BOX_SIZE * 0.5 + 3.0 and absf(ahead.y + 3.0) < 16.0:
					return BOX_PUSH_SPEED / 250.0
			return BALL_PUSH_FACTOR
	return 1.0


## Walking uphill with a box overhead: slower and slower from a slope of 0.1 to
## CARRY_STEEP_FACTOR at slope 1.0 (still climbable, just hard).
## In the air the take-off slope still counts (only toward its uphill side).
func _carry_slope_factor(axis: float) -> float:
	if carried == null or carried in balls or _flight_vx != 0.0: # A light ball never slows a climb.
		_air_carry_factor = 1.0
		_air_uphill = 0.0
		return 1.0
	if player.is_on_floor():
		var normal: Vector2 = player.get_floor_normal()
		_air_uphill = -signf(normal.x) if absf(normal.y) > 0.001 else 0.0
		var slope: float = absf(normal.x / normal.y) if absf(normal.y) > 0.001 else 0.0
		_air_carry_factor = _box_slope_factor(slope)
		_carry_cos = absf(normal.y)
		return _air_carry_factor if _air_uphill != 0.0 and signf(axis) == _air_uphill else 1.0
	if _air_carry_factor >= 1.0 or _air_uphill == 0.0 or signf(axis) != _air_uphill:
		return 1.0
	return _air_carry_factor * _carry_cos


func _box_slope_factor(slope: float) -> float:
	return lerpf(1.0, CARRY_STEEP_FACTOR, clampf((slope - CARRY_EASY_SLOPE) / (1.0 - CARRY_EASY_SLOPE), 0.0, 1.0))


## A box never slides faster than BOX_PUSH_SPEED sideways, whatever pushes it
## (a ball pushed into it, another object): boxes feel heavy (user feedback).
func _limit_boxes() -> void:
	for box: RigidBody2D in thrown.keys():
		thrown[box] = thrown[box] - 1
		if thrown[box] <= 0 or box == carried:
			thrown.erase(box)
	for box: RigidBody2D in boxes:
		if box != carried and not _is_parked(box) and not wind_bodies.has(box) and not thrown.has(box) and absf(box.linear_velocity.x) > BOX_PUSH_SPEED:
			box.linear_velocity.x = signf(box.linear_velocity.x) * BOX_PUSH_SPEED


## The body stuck inside terrain, a Graph or a closing gate (layer 1) for a few
## ticks shows the Backspace hint beside it (user feedback 2026-10-14: no
## longer a death); objects squeezing it are fine.
func _is_wedged() -> bool:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var core: RectangleShape2D = RectangleShape2D.new()
	core.size = Vector2(20, 20) # Inner core of the 30×30 body: a resting contact never counts.
	query.shape = core
	query.transform = Transform2D(0.0, player.position)
	query.collision_mask = 1
	if not ride.is_empty():
		query.exclude = [edit_graphs[String(ride["id"])].collision_body.get_rid()] # The ridden Graph is under the feet.
	var stuck: bool = not world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()
	_wedged_ticks = _wedged_ticks + 1 if stuck else 0
	return _wedged_ticks >= WEDGE_TICKS


## A box or ball that fell out of the zone or onto spikes comes back while it is
## still needed: to its first place before any flag, else to the last flag's
## object spot (layout "object_spawns", else beside the flag), never on the
## player. Not needed any more (past its "until" flag): it stays gone.
func _step_lost_objects() -> void:
	for body: RigidBody2D in boxes + balls:
		var info: Dictionary = object_info.get(body, {})
		if info.is_empty() or bool(info["parked"]) or body == carried:
			continue
		var lost: bool = _fell_out(body.position.y, 40.0)
		for trap: Area2D in trap_areas:
			lost = lost or trap.overlaps_body(body)
		if not lost:
			continue
		var until: int = int(info["until"])
		if until >= 0 and active_flag >= until:
			_park(body, true)
		else:
			_place_body(body, _object_spawn(body), Vector2.ZERO)
			_sync_top(body)


func _object_spawn(body: RigidBody2D) -> Vector2:
	if active_flag < 0:
		return object_info[body]["home"]
	var lift: float = BALL_RADIUS if body in balls else BOX_SIZE * 0.5
	var spawns: Array = zone.get("object_spawns", [])
	var flag_at: Vector2 = flags[active_flag].position
	var spot: Vector2 = (spawns[active_flag] as Vector2) if active_flag < spawns.size() else flag_at + Vector2(70.0, -lift - 2.0)
	if spot.distance_to(player.position) < 50.0:
		spot.x = flag_at.x - (spot.x - flag_at.x) # Mirror to the other side of the flag.
	return spot


## Parked = gone from play (hidden, no collision); a flag restore brings it back.
func _park(body: RigidBody2D, parked: bool) -> void:
	object_info[body]["parked"] = parked
	body.visible = parked == false
	body.freeze = parked
	body.collision_layer = 0 if parked else OBJECT_LAYER
	body.collision_mask = 0 if parked else OBJECT_MASK
	if object_tops.has(body):
		(object_tops[body].get_child(0) as CollisionShape2D).disabled = parked


func _reachable(bodies: Array[RigidBody2D]) -> RigidBody2D:
	var best: RigidBody2D = null
	var best_distance: float = INF
	for body: RigidBody2D in bodies:
		if _is_parked(body):
			continue
		var offset: Vector2 = body.position - player.position
		if absf(offset.x) <= REACH_X and absf(offset.y) <= REACH_Y and offset.length() < best_distance:
			best = body
			best_distance = offset.length()
	return best


## In front at floor height when there is room, otherwise straight down from overhead.
## A held ball: F up puts it down in front (else behind, else where it is), or
## throws it the arrow's way, on the floor too (multi rule, 2026-10-18).
func _let_go_ball(aim: float) -> void:
	var ball: RigidBody2D = carried
	carried = null
	ball.collision_layer = OBJECT_LAYER
	ball.collision_mask = OBJECT_MASK
	if aim != 0.0:
		_place_body(ball, ball.position, Vector2(signf(aim) * BALL_THROW_SPEED.x, BALL_THROW_SPEED.y) + player.velocity * 0.5)
		ball.freeze = false
		get_node("/root/GameAudio").play_sound(&"jump")
		return
	var spot: Vector2 = ball.position
	for side: float in [facing, -facing]:
		var at: Vector2 = player.position + Vector2(side * (15.0 + BALL_RADIUS + 4.0), 15.0 - BALL_RADIUS - 1.0)
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = BALL_RADIUS - 1.0
		query.shape = circle
		query.transform = Transform2D(0.0, at)
		query.collision_mask = 1 | OBJECT_LAYER | 2
		query.exclude = [ball.get_rid()]
		if world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			spot = at
			break
	_place_body(ball, spot, Vector2(player.velocity.x * 0.5, 0.0))
	ball.freeze = false


func _drop_box() -> void:
	var box: RigidBody2D = carried
	carried = null
	# Front first, then behind; with both blocked it drops from overhead.
	var spot: Vector2 = box.position
	for side: float in [facing, -facing]:
		var at: Vector2 = player.position + Vector2(side * (15.0 + BOX_SIZE * 0.5 + 4.0), -5.0)
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2(BOX_SIZE - 2.0, BOX_SIZE - 2.0)
		query.shape = square
		query.transform = Transform2D(0.0, at)
		query.collision_mask = 1 | OBJECT_LAYER | 2
		if world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			spot = at
			break
	box.collision_layer = OBJECT_LAYER
	box.collision_mask = OBJECT_MASK
	_place_body(box, spot, Vector2.ZERO)
	box.freeze = false
	_sync_top(box)


## Thrown from overhead the way the arrow points, plus some of the jump's speed.
func _throw_box(direction: float) -> void:
	var box: RigidBody2D = carried
	carried = null
	box.collision_layer = OBJECT_LAYER
	box.collision_mask = OBJECT_MASK
	_place_body(box, box.position, Vector2(direction * THROW_SPEED.x, THROW_SPEED.y) + player.velocity * 0.5)
	box.freeze = false
	_sync_top(box)
	thrown[box] = THROW_TICKS
	get_node("/root/GameAudio").play_sound(&"jump")


func _place_body(body: RigidBody2D, at: Vector2, velocity: Vector2) -> void:
	body.global_position = at
	PhysicsServer2D.body_set_state(body.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, at))
	body.linear_velocity = velocity
	body.angular_velocity = 0.0


# ------------------------------------------ switches, gates, launchers

func _step_switches() -> void:
	for id: String in plates:
		var plate: Dictionary = plates[id]
		var on: bool = false
		for body: Node2D in (plate["area"] as Area2D).get_overlapping_bodies():
			on = on or body is CharacterBody2D or body is RigidBody2D # Either body (SA5).
		if on != bool(plate["on"]):
			plate["on"] = on
			_cue(&"plate_press" if on else &"plate_release")
			(plate["top"] as ColorRect).position.y = -PLATE_HEIGHT * (0.4 if on else 1.0)
			(plate["top"] as ColorRect).color = Color("2f9e5b") if on else Color("edc76b")
			((plate["top"] as ColorRect).get_child(0) as CanvasItem).modulate = Color("8fe0a8") if on else Color.WHITE
	for gate: Dictionary in gates:
		var open: bool = _all_on(gate["needs"])
		if open != bool(gate["open"]):
			gate["open"] = open
			_cue(&"door_open" if open else &"door_close")
			if not open:
				_push_out_of_gate(gate)
			(gate["shape"] as CollisionShape2D).set_deferred("disabled", open)
			(gate["visual"] as ColorRect).modulate.a = 0.18 if open else 1.0


## A gate closing pushes a clone, box or ball inside out to the nearer side
## (user decision 2026-10-18, same in multi). The player keeps its wedge rule.
func _push_out_of_gate(gate: Dictionary) -> void:
	var shape: CollisionShape2D = gate["shape"]
	var size: Vector2 = (shape.shape as RectangleShape2D).size
	var rect: Rect2 = Rect2((shape.get_parent() as Node2D).position - size * 0.5, size) # World space, like the bodies.
	if clone != null and rect.intersects(Rect2(clone.position - Vector2(15, 15), Vector2(30, 30))):
		clone.position.x = _gate_side(rect, clone.position.x, 15.0)
	for body: RigidBody2D in boxes + balls:
		var half: float = BALL_RADIUS if body in balls else BOX_SIZE * 0.5
		if body != carried and not _is_parked(body) and rect.intersects(Rect2(body.position - Vector2.ONE * half, Vector2.ONE * half * 2.0)):
			_place_body(body, Vector2(_gate_side(rect, body.position.x, half), body.position.y), Vector2.ZERO)
			_sync_top(body)


static func _gate_side(rect: Rect2, x: float, half: float) -> float:
	return rect.position.x - half - 1.0 if x < rect.get_center().x else rect.end.x + half + 1.0


func _all_on(ids: PackedStringArray) -> bool:
	if ids.is_empty():
		return false
	for id: String in ids:
		var on: bool = bool(levers[id]["on"]) if levers.has(id) else (bool(plates[id]["on"]) if plates.has(id) else (bool(targets[id]["on"]) if targets.has(id) else (bool(extremums[id]["on"]) if extremums.has(id) else bool(towers.get(id, {}).get("powered", false)))))
		if not on:
			return false
	return true


## Straight arrows on a fixed timetable (warning flash for half a second).
## Terrain, Graphs and boxes/balls stop them; a held defense arc stops them;
## touching the body kills (developer mode: a white flash instead).
func _step_arrows() -> void:
	for launcher: Dictionary in launchers:
		var silent: bool = _all_on(launcher["off_when"])
		var since: int = tick - int(launcher["offset"])
		var until: int = posmod(-since, int(launcher["period"])) if since >= -30 else 999
		(launcher["node"] as Node2D).modulate = Color(0.55, 0.55, 0.6) if silent else (Color(1.6, 0.6, 0.5) if until <= 30 else Color.WHITE)
		if not silent and since >= 0 and since % int(launcher["period"]) == 0:
			_spawn_arrow(launcher)
			if absf((launcher["position"] as Vector2).x - camera.position.x) < 700.0:
				_cue(&"launcher") # Far launchers stay quiet.
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	var bounds: Rect2 = Rect2(-60, -60, zone_size.x + 120, zone_size.y + 180)
	defend_mask = _local_defend()
	for index: int in range(arrows.size() - 1, -1, -1):
		var arrow: Dictionary = arrows[index]
		var previous: Vector2 = arrow["position"]
		var next: Vector2 = previous + (arrow["direction"] as Vector2) * float(arrow["speed"]) / float(Engine.physics_ticks_per_second)
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(previous, next, ARROW_MASK)
		query.hit_from_inside = true # A box or ball moved over the arrow still stops it (Codex review SA1).
		var skip: Array[RID] = []
		skip.assign(arrow.get("exclude", []))
		query.exclude = skip # Not its own launcher (T1-E).
		if not bounds.has_point(next) or not space.intersect_ray(query).is_empty():
			_remove_arrow(index)
			continue
		arrow["position"] = next
		(arrow["node"] as Node2D).position = next
		if carried != null and Rect2(carried.position - Vector2.ONE * BOX_SIZE * 0.5, Vector2.ONE * BOX_SIZE).grow(2.0).has_point(next):
			_remove_arrow(index) # A box held overhead has no collision but still shields (user video).
			_cue(&"shield_block")
			continue
		if DEFENSE.blocks(defend_mask, player.position, previous, next):
			_remove_arrow(index)
			arrow_blocks += 1
			_cue(&"shield_block")
			continue
		var struck: CharacterBody2D = player if DEFENSE.hits_body(player.position, next) else (clone if clone != null and DEFENSE.hits_body(clone.position, next) else null)
		if struck != null: # The defense arc guards the body you control only.
			_remove_arrow(index)
			if PROGRESS.dev_mode:
				struck.modulate = Color(3, 3, 3)
				struck.create_tween().tween_property(struck, "modulate", Color.WHITE, 0.25)
			else:
				_die("arrow")


func _spawn_arrow(launcher: Dictionary) -> void:
	var node: Node2D = Node2D.new()
	node.position = launcher["position"]
	node.rotation = (launcher["direction"] as Vector2).angle()
	var shaft: Line2D = Line2D.new()
	shaft.points = PackedVector2Array([Vector2(-ARROW_LENGTH, 0), Vector2(0, 0)])
	shaft.width = 4.0
	shaft.default_color = Color("5a3a35")
	node.add_child(shaft)
	var head: Polygon2D = Polygon2D.new()
	head.polygon = PackedVector2Array([Vector2(6, 0), Vector2(-4, -6), Vector2(-4, 6)])
	head.color = Color("b8473a")
	node.add_child(head)
	shaft.hide() # Pixel arrow (UI-6), tip at the node origin.
	head.hide()
	node.add_child(ART.sprite("arrow", ARROW_LENGTH + 12.0, Vector2(-ARROW_LENGTH * 0.5 + 2.0, 0)))
	world.add_child(node)
	arrows.append({"position": launcher["position"], "direction": launcher["direction"], "speed": launcher["speed"], "node": node, "exclude": launcher.get("rids", [])})


func _remove_arrow(index: int) -> void:
	(arrows[index]["node"] as Node2D).queue_free()
	arrows.remove_at(index)


func _clear_arrows() -> void:
	for index: int in range(arrows.size() - 1, -1, -1):
		_remove_arrow(index)


## Q W E R: one direction at a time, whenever the edit window and menus are closed.
func _local_defend() -> int:
	if menu.visible or back_dialog.visible or not editing_point.is_empty() or Input.is_key_pressed(KEY_CTRL):
		_defend_order.clear() # Ctrl+Q/W/E/R pick a role, never a defense.
		return 0
	var pressed: Array[bool] = []
	for key: Key in kb.group_codes("defend", DEFENSE.KEYS.size()):
		pressed.append(Input.is_physical_key_pressed(key) or Input.is_key_pressed(key))
	DEFENSE.update_order(_defend_order, pressed)
	return DEFENSE.mask_from_order(_defend_order)


func _new_shield() -> Node2D:
	var node: Node2D = Node2D.new()
	node.name = "Shield"
	for index: int in range(DEFENSE.KEYS.size()):
		var arc: Line2D = Line2D.new()
		var center: float = DEFENSE.sector_center(index)
		for step: int in range(9):
			var angle: float = deg_to_rad(center - DEFENSE.SECTOR_WIDTH * 0.5 + step * DEFENSE.SECTOR_WIDTH / 8.0)
			arc.add_point(Vector2(cos(angle), -sin(angle)) * DEFENSE.SHIELD_RADIUS)
		arc.width = 6.0
		ART.style_arc(arc) # Navy-rimmed mint band (UI-6).
		arc.visible = false
		arc.name = "Arc%d" % index
		node.add_child(arc)
	world.add_child(node)
	return node


func _update_world_ui() -> void:
	if player == null:
		return
	if role_icon != null:
		role_icon.position = player.position + Vector2(0, -42)
	if shield != null:
		shield.position = player.position
		for index: int in range(DEFENSE.KEYS.size()):
			(shield.get_node("Arc%d" % index) as Line2D).visible = (defend_mask >> index) & 1 == 1
	if interact_hint == null:
		return
	var target: Node2D = null
	if carried == null and editing_point.is_empty():
		var text: String = ""
		for handle: Dictionary in range_handles:
			if (handle["area"] as Area2D).overlaps_body(player):
				target = handle["area"]
				text = "{interact} + {left} {right}  끝 옮기기"
		for id: String in dials:
			if (dials[id]["area"] as Area2D).overlaps_body(player):
				target = dials[id]["area"]
				text = "{interact} + {left} {right}  계수"
		for id: String in repairs:
			if (repairs[id]["area"] as Area2D).overlaps_body(player):
				target = repairs[id]["area"]
				text = "{interact} + {left} {right}  함수 · {interact} + ↑ ↓  %s" % repairs[id]["broken"]
		for device: Dictionary in gravity_devices:
			if (device["area"] as Area2D).overlaps_body(player):
				target = device["area"]
				text = "{interact} + 방향키  중력"
		for id: String in portals:
			if (portals[id]["area"] as Area2D).overlaps_body(player):
				target = portals[id]["area"]
				text = "{interact}  연결 문"
		for device: Dictionary in clone_devices:
			if (device["button"] as Area2D).overlaps_body(player):
				target = device["button"]
				text = "{interact}  분신 만들기" if clone == null else "분신이 이미 있음 · {clone}로 바꾸기"
		for id: String in cannons:
			if (cannons[id]["lever"] as Area2D).overlaps_body(player) and (not String(cannons[id]["fn"]).is_empty() or not (cannons[id]["spot"] as Area2D).overlaps_body(player)):
				target = cannons[id]["lever"]
				text = "{interact}  발사 · {aim} + {left} {right}  각도" if not String(cannons[id]["fn"]).is_empty() else "대포 앞에서 {interact}로 함수부터"
			elif (cannons[id]["spot"] as Area2D).overlaps_body(player):
				target = cannons[id]["spot"]
				text = "{interact}  대포 함수"
		for id: String in calculus:
			if (calculus[id]["area"] as Area2D).overlaps_body(player):
				target = calculus[id]["area"]
				text = "{interact}  %s · {interact} + ↓  초기화" % ("미분" if String(calculus[id]["kind"]) == "derivative" else "적분")
		for id: String in levers:
			if (levers[id]["area"] as Area2D).overlaps_body(player):
				target = levers[id]["area"]
				text = "{interact}  레버"
		if target == null:
			for id: String in tangents:
				if is_finite(_tangent_spot(id)):
					target = player
					text = "{interact}  여기서 접선 다리" if not is_finite(float(tangents[id]["x0"])) else "{interact}  여기서 접선 다리 · {interact} + ↓  지우기"
		if target == null:
			target = _reachable(boxes)
			text = "{interact}  들기"
		if target == null:
			target = _reachable(balls)
			text = "{interact}  들기"
		interact_hint.text = kb.fmt(text)
	interact_hint.visible = target != null
	if target != null:
		var lift: float = -60.0 if target is not Area2D else (-112.0 if target.name.begins_with("RangeHandle") else (-136.0 if target.name.begins_with("Device") else -90.0))
		if target.scale.y < 0.0:
			lift = 70.0 # A device hanging from the ceiling: the hint goes below it.
		interact_hint.position = target.position + Vector2(-interact_hint.size.x * 0.5, lift) # Above a device's own text.
		ART.keep_in_view(interact_hint, camera) # UI list 9: never cut at the screen edge.


# ------------------------------------------ checkpoint state (decision #22)

func _take_snapshot() -> void:
	var places: Array[Vector2] = []
	for body: RigidBody2D in boxes + balls:
		places.append(body.position if body != carried else player.position - gravity_dir * CARRY_LIFT) # Over the head for any gravity (Codex review SA4b).
	var lever_states: Dictionary[String, bool] = {}
	for id: String in levers:
		lever_states[id] = bool(levers[id]["on"])
	var parked: Array[bool] = []
	for body: RigidBody2D in boxes + balls:
		parked.append(bool(object_info.get(body, {}).get("parked", false)))
	var spans: Dictionary[String, Vector2] = {}
	for id: String in ranges:
		spans[id] = Vector2(float(ranges[id]["low"]), float(ranges[id]["high"]))
	var device_states: Dictionary = {}
	for id: String in dials:
		device_states["dial:" + id] = _device_state("dial", id)
	for id: String in repairs:
		device_states["repair:" + id] = _device_state("repair", id)
	var formulas: Dictionary = {}
	for id: String in calculus:
		formulas[id] = calculus[id]["formula"]
	var touch_points: Dictionary = {}
	for id: String in tangents:
		touch_points[id] = tangents[id]["x0"]
	var aims: Dictionary = {}
	for id: String in cannons:
		aims[id] = {"fn": cannons[id]["fn"], "angle": cannons[id]["angle"]}
	var hits: Dictionary = {}
	for id: String in targets:
		hits[id] = targets[id]["on"]
	_snapshot = {"places": places, "levers": lever_states, "parked": parked, "ranges": spans, "devices": device_states,
		"gravity": gravity_dir, "calculus": formulas, "cannons": aims, "targets": hits, "tangents": touch_points}


func _restore_snapshot() -> void:
	if carried != null:
		carried.collision_layer = OBJECT_LAYER
		carried.collision_mask = OBJECT_MASK
		carried.freeze = false
		carried = null
	_clear_arrows()
	wind_bodies.clear()
	thrown.clear() # R5-1: a box thrown before the flag is placed back still, not mid-throw.
	set_gravity(_snapshot.get("gravity", Vector2.DOWN), true) # Also resets every object's gravity.
	var places: Array = _snapshot.get("places", [])
	var bodies: Array[RigidBody2D] = boxes + balls
	var parked: Array = _snapshot.get("parked", [])
	for index: int in range(mini(places.size(), bodies.size())):
		if object_info.has(bodies[index]):
			_park(bodies[index], index < parked.size() and bool(parked[index]))
		_place_body(bodies[index], places[index], Vector2.ZERO)
	_sync_tops()
	var lever_states: Dictionary = _snapshot.get("levers", {})
	for id: String in lever_states:
		if levers.has(id):
			_set_lever(id, bool(lever_states[id]))
	var spans: Dictionary = _snapshot.get("ranges", {})
	_quiet_area = true # No door sound on a respawn (T1-F review).
	for id: String in spans:
		if ranges.has(id):
			_set_range(id, (spans[id] as Vector2).x, (spans[id] as Vector2).y)
	_quiet_area = false
	_restore_crumbles() # Back at a flag, every crumbled cell is whole again.
	_clear_shots()
	var aims: Dictionary = _snapshot.get("cannons", {})
	for id: String in aims:
		if cannons.has(id):
			cannons[id]["fn"] = aims[id]["fn"]
			cannons[id]["angle"] = aims[id]["angle"]
			_show_cannon(id)
	var hits: Dictionary = _snapshot.get("targets", {})
	for id: String in hits:
		if targets.has(id):
			_set_target(id, bool(hits[id]))
	var formulas: Dictionary = _snapshot.get("calculus", {})
	for id: String in formulas:
		if calculus.has(id):
			_apply_calculus(id, formulas[id])
	var touch_points: Dictionary = _snapshot.get("tangents", {})
	for id: String in touch_points:
		if tangents.has(id):
			_set_tangent(id, float(touch_points[id]))
	for id: String in lifts: # Back down at once (nothing stands on it after a respawn).
		var lift_body: AnimatableBody2D = lifts[id]["body"]
		lift_body.position.y = float(lifts[id]["rest"])
	var device_states: Dictionary = _snapshot.get("devices", {})
	for key: String in device_states:
		var parts: PackedStringArray = key.split(":", true, 1)
		if (parts[0] == "dial" and dials.has(parts[1])) or (parts[0] == "repair" and repairs.has(parts[1])):
			_apply_device(parts[0], parts[1], device_states[key])


# ==========================================
# SA2: edit point kinds (crumble, auto-move, spike, range)
# Layout: edit point "kind" = "crumble" | "auto" | "spike" (+ "spikes"
# [Vector2(from, to)] in Graph x units) | "range" (+ "formula", "range"
# Vector2(low, high), "handles" [left end device, right end device]).
# ==========================================

## Graph point (local to the Graph node) at Graph x; INF where it is not drawn.
func _graph_local(graph: GraphPlatform, u: float) -> Vector2:
	if u < graph.get_effective_x_min() - 0.001 or u > graph.get_effective_x_max() + 0.001:
		return Vector2.INF
	var y: float = graph.calculate_y(u)
	if not is_finite(y) or absf(y) > graph.max_abs_y_units or y < graph.clip_y_min or y > graph.clip_y_max:
		return Vector2.INF
	return graph.math_to_local(u, y)


## Pixels moved per Graph x unit toward +x (not normalized); INF where undefined.
func _graph_slope(graph: GraphPlatform, u: float) -> Vector2:
	var h: float = 0.01
	var a: float = graph.calculate_y(u - h)
	var b: float = graph.calculate_y(u + h)
	if not is_finite(a) or not is_finite(b):
		return Vector2.INF
	return (graph.math_to_local(u + h, b) - graph.math_to_local(u - h, a)) / (2.0 * h)


## Upward normal of a direction along a Graph toward +x.
func _up_of(along: Vector2) -> Vector2:
	return Vector2(along.y, -along.x)


# ------------------------------------------ crumbling Graph

## The confirmed formula as 1-unit cells: each is its own Graph so one cell can
## shake and fall alone (real segment collision, never coordinate checks).
func _build_crumble(id: String) -> void:
	for cell: Dictionary in crumble_cells[id]:
		(cell["graph"] as GraphPlatform).queue_free()
	crumble_cells[id] = []
	var main: GraphPlatform = edit_graphs[id]
	for index: int in range(ceili(main.x_max - 0.001)):
		var color: Color = KIND_COLORS["crumble"]
		var cell: GraphPlatform = _new_graph(main.position, main.x_max, color.lightened(0.2) if index % 2 == 1 else color)
		cell.name = "Crumble%d" % index
		cell.clip_y_min = main.clip_y_min
		cell.clip_y_max = main.clip_y_max
		cell.try_set_formula(main.formula)
		cell.set_domain(true, float(index), minf(index + 1.0, main.x_max))
		cell.confirm_graph()
		cell.graph_label.hide()
		var entry: Dictionary = {"graph": cell, "home": main.position, "state": "solid", "ticks": 0, "fall": 0.0}
		crumble_cells[id].append(entry)
		_set_cell(entry, "solid")


func _set_cell(cell: Dictionary, state: String) -> void:
	var graph: GraphPlatform = cell["graph"]
	cell["state"] = state
	cell["ticks"] = CRUMBLE_SHAKE_TICKS if state == "shake" else 0
	cell["fall"] = 0.0
	_shake_offset(graph, 0.0)
	match state:
		"solid":
			graph.position = cell["home"]
			graph.modulate.a = 1.0
			graph.show()
			graph.activate_collision()
		"fall":
			graph.deactivate_collision()
		"gone":
			graph.hide()


## Lines only: the collision stays put while a cell shakes.
func _shake_offset(graph: GraphPlatform, offset: float) -> void:
	graph.graph_line.position.x = offset
	for line: Line2D in graph.extra_lines:
		line.position.x = offset


func _restore_crumbles() -> void:
	for id: String in crumble_cells:
		for cell: Dictionary in crumble_cells[id]:
			_set_cell(cell, "solid")


## A cell under the player, a box or a ball shakes for 1 s, then falls (user
## decision 2026-10-13: the player and objects both break it).
func _step_crumbles(delta: float) -> void:
	if crumble_cells.is_empty():
		return
	var under: Array[Object] = _support_colliders(player.position, 15.0, 15.0)
	for body: RigidBody2D in boxes + balls:
		if body == carried or _is_parked(body):
			continue
		var half: float = BALL_RADIUS if body in balls else BOX_SIZE * 0.5
		under.append_array(_support_colliders(body.position, 6.0 if body in balls else half, half))
	for id: String in crumble_cells:
		for cell: Dictionary in crumble_cells[id]:
			var graph: GraphPlatform = cell["graph"]
			match String(cell["state"]):
				"solid":
					if under.has(graph.collision_body):
						_set_cell(cell, "shake")
				"shake":
					cell["ticks"] = int(cell["ticks"]) - 1
					_shake_offset(graph, sin(float(cell["ticks"]) * 1.9) * 3.0)
					if int(cell["ticks"]) <= 0:
						_set_cell(cell, "fall")
				"fall":
					cell["fall"] = float(cell["fall"]) + 980.0 * delta
					graph.position.y += float(cell["fall"]) * delta
					var drop: float = graph.position.y - (cell["home"] as Vector2).y
					graph.modulate.a = clampf(1.0 - drop / CRUMBLE_GONE_DROP, 0.0, 1.0)
					if drop > CRUMBLE_GONE_DROP:
						_set_cell(cell, "gone")


## Layer-1 bodies right under a body's bottom (what it stands on).
func _support_colliders(center: Vector2, half_width: float, half_height: float) -> Array[Object]:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var strip: RectangleShape2D = RectangleShape2D.new()
	var sideways: bool = absf(gravity_dir.x) > 0.5 # Feet toward the gravity (SA4b).
	strip.size = Vector2(6.0, maxf(half_width * 2.0 - 4.0, 4.0)) if sideways else Vector2(maxf(half_width * 2.0 - 4.0, 4.0), 6.0)
	query.shape = strip
	query.transform = Transform2D(0.0, center + gravity_dir * ((half_width if sideways else half_height) + 1.0))
	query.collision_mask = 1
	var found: Array[Object] = []
	for hit: Dictionary in world.get_world_2d().direct_space_state.intersect_shape(query, 8):
		found.append(hit["collider"])
	return found


# ------------------------------------------ spike Graph

## Small spikes along the confirmed Graph on the map's stretches, safe gaps between.
func _build_spikes(id: String) -> void:
	if spike_marks.has(id):
		spike_marks[id].queue_free()
	var graph: GraphPlatform = edit_graphs[id]
	var marks: Node2D = Node2D.new()
	marks.name = "Spikes"
	marks.position = graph.position
	for span: Vector2 in spike_spans[id]:
		var u: float = span.x + 0.1
		while u < span.y:
			var at: Vector2 = _graph_local(graph, u)
			var slope: Vector2 = _graph_slope(graph, u)
			if at.is_finite() and slope.is_finite() and slope.length() > 0.001:
				var along: Vector2 = slope.normalized()
				var up: Vector2 = _up_of(along)
				var spike: Polygon2D = Polygon2D.new()
				spike.polygon = PackedVector2Array([at - along * 5.0 + up * 2.0, at + up * 11.0, at + along * 5.0 + up * 2.0])
				spike.color = KIND_COLORS["spike"]
				marks.add_child(spike)
			u += 0.2
	world.add_child(marks)
	spike_marks[id] = marks


## The body touches a spike Graph with its feet over a spike stretch. Contacts
## come from the slide (a side or a landing) and from right under the feet:
## walking along a flat Graph reports no slide contact (user video 2026-10-13).
func _on_spikes(body: CharacterBody2D = null) -> bool:
	if spike_spans.is_empty():
		return false
	if body == null:
		body = player # The resting clone is checked too (Codex review SA5).
	var touched: Array[Object] = _support_colliders(body.position, 15.0, 15.0)
	for index: int in range(body.get_slide_collision_count()):
		touched.append(body.get_slide_collision(index).get_collider())
	for id: String in spike_spans:
		var graph: GraphPlatform = edit_graphs[id]
		if not graph.visible or not touched.has(graph.collision_body):
			continue
		var from: float = (body.position.x - SPIKE_HALF_FOOT - graph.position.x) / RULES.PIXELS_PER_UNIT
		var to: float = (body.position.x + SPIKE_HALF_FOOT - graph.position.x) / RULES.PIXELS_PER_UNIT
		for span: Vector2 in spike_spans[id]:
			if to > span.x and from < span.y:
				return true
	return false


# ------------------------------------------ auto-move Graph

## Touching an auto-move Graph from above boards it, moving the way the body
## was going (user decision 2026-10-13); any spot on it boards again.
func _try_board(before: Vector2) -> void:
	if _reboard_ticks > 0 or not ride.is_empty():
		return
	# From above only (a 70° slope still counts): slide contacts plus the feet
	# check, as walking along a flat Graph reports no slide contact.
	var touched: Array[Object] = _support_colliders(player.position, 15.0, 15.0)
	for index: int in range(player.get_slide_collision_count()):
		var contact: KinematicCollision2D = player.get_slide_collision(index)
		if contact.get_normal().y < -0.1:
			touched.append(contact.get_collider())
	for id: String in point_kinds:
		if point_kinds[id] != "auto":
			continue
		var graph: GraphPlatform = edit_graphs[id]
		if not graph.visible or not touched.has(graph.collision_body):
			continue
		var u: float = clampf((player.position.x - graph.position.x) / RULES.PIXELS_PER_UNIT, graph.get_effective_x_min(), graph.get_effective_x_max())
		var slope: Vector2 = _graph_slope(graph, u)
		if not slope.is_finite() or slope.length() < 0.001:
			continue
		var direction: float = signf(before.x) if absf(before.x) > 1.0 else facing
		ride = {"id": id, "u": u, "direction": direction}
		return


## Riding (user decision 2026-10-13): the same speed along the Graph on any
## slope, so steep climbs work. A jump leaves along the Graph's normal with the
## ride speed (higher with it, capped); an end (or the line leaving the grid)
## lets go with a small hop forward that lands with a squash, not a launch.
func _step_ride(delta: float, jump: bool, steering: bool = false) -> void:
	if bool(ride.get("wind", false)):
		# User 2026-10-18: an arrow or a jump lets go of the wind at once and the
		# body just falls (no jump), holding a box or ball too (F is not a move);
		# no wind takes it again before it lands (same rule as the multi adventure).
		if steering or jump:
			_end_ride(Vector2.ZERO)
			_wind_locked = true
			return
		_step_wind(delta)
		return
	var graph: GraphPlatform = edit_graphs[String(ride["id"])]
	var u: float = ride["u"]
	var direction: float = ride["direction"]
	var slope: Vector2 = _graph_slope(graph, u)
	if not graph.visible or not slope.is_finite() or slope.length() < 0.001:
		_end_ride(player.velocity)
		return
	var along: Vector2 = slope.normalized()
	if jump:
		var leap: Vector2 = along * RIDE_SPEED * direction + _up_of(along) * RIDE_JUMP_SPEED
		leap.y = maxf(leap.y, -RIDE_JUMP_MAX_UP)
		_end_ride(leap)
		get_node("/root/GameAudio").play_sound(&"jump")
		return
	var low: float = graph.get_effective_x_min()
	var high: float = graph.get_effective_x_max()
	var next: float = clampf(u + direction * RIDE_SPEED * delta / slope.length(), low, high)
	var at: Vector2 = _graph_local(graph, next)
	if not at.is_finite():
		_hop_off(direction) # The drawn line stops (outside the grid).
		return
	slope = _graph_slope(graph, next)
	if slope.is_finite() and slope.length() > 0.001:
		along = slope.normalized()
	var up: Vector2 = _up_of(along)
	# The 30×30 body rests on the line: its support distance along the normal.
	var spot: Vector2 = graph.position + at + up * (15.0 * (absf(up.x) + absf(up.y)) + 0.5)
	if _ride_wall(spot, graph):
		player.velocity = Vector2.ZERO # A wall ahead: wait until a jump (user report 2026-10-18).
		return
	player.position = spot
	player.velocity = along * RIDE_SPEED * direction
	ride["u"] = next
	if (direction > 0.0 and next >= high) or (direction < 0.0 and next <= low):
		_hop_off(direction)


## A ride's next spot inside a wall, gate or another Graph (never the ridden one).
func _ride_wall(spot: Vector2, graph: GraphPlatform) -> bool:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var square: RectangleShape2D = RectangleShape2D.new()
	square.size = Vector2.ONE * 8.0 # The body's center: grazing a corner (a wind path over a cliff edge) is fine, going through is not.
	query.shape = square
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = 1
	query.exclude = [player.get_rid(), graph.collision_body.get_rid()]
	return not world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


func _release_left_graph() -> void:
	if is_instance_valid(_left_graph) and player != null:
		player.remove_collision_exception_with(_left_graph)
	_left_graph = null


func _hop_off(direction: float) -> void:
	_end_ride(Vector2(RIDE_HOP.x * direction, RIDE_HOP.y))
	_hop_landing = true


## Short squash of the body picture on the hop landing (the body itself keeps its size).
func _squash() -> void:
	var visual: Node2D = player.get("visual")
	visual.scale = Vector2(1.25, 0.75)
	visual.create_tween().tween_property(visual, "scale", Vector2.ONE, 0.18)


## While riding the player step does not run, so its floor contact and jump
## timers are stale from before boarding: clear them, or the next step jumps
## again from "the floor" (a double-height super jump, user video 2026-10-13).
func _end_ride(velocity: Vector2) -> void:
	_release_left_graph()
	_left_graph = edit_graphs[String(ride["id"])].collision_body
	player.add_collision_exception_with(_left_graph) # Leaving never snags on its own end.
	ride.clear()
	_hop_landing = false
	player.set("snapshot_grounded", false)
	player.set("_restored_contact", true) # The next step reads "not grounded" (coop_player.gd).
	player.set("sp_coyote_left", 0.0)
	player.set("sp_jump_buffer_left", 0.0)
	player.velocity = velocity
	_flight_vx = velocity.x
	_reboard_ticks = RIDE_REBOARD_TICKS


# ------------------------------------------ range Graph

## A Graph drawn by the map (fixed shape, no pencil): the two handle devices
## move its left / right end with F + ← → (0.5 per press, repeating when held).
func _add_range_point(point: Dictionary) -> void:
	var id: String = point["id"]
	point_kinds[id] = "range" # No pencil icon: the handles are the way to change it.
	var x_max: float = float(point["x_max"])
	var graph: GraphPlatform = _new_graph(point["origin"], x_max, KIND_COLORS["range"])
	graph.name = "Range"
	graph.clip_y_min = _grid_y_min(point)
	graph.clip_y_max = _grid_y_max(point)
	if not graph.try_set_formula(String(point.get("formula", "0"))):
		push_warning("Range Graph %s: the formula does not parse" % id)
	graph.confirm_graph()
	graph.activate_collision()
	graph.show()
	var bars: Array[Line2D] = []
	for end: int in range(2):
		var bar: Line2D = Line2D.new()
		bar.width = 6.0
		bar.default_color = NAVY
		world.add_child(bar)
		bars.append(bar)
	ranges[id] = {"graph": graph, "low": 0.0, "high": x_max, "x_max": x_max, "bars": bars}
	var span: Vector2 = point.get("range", Vector2(0, x_max))
	_set_range(id, span.x, span.y)
	_place_formula(_formula_label(), graph, "y = " + String(point.get("formula", "0")))
	var handles: Array = point.get("handles", [])
	for end: int in range(mini(handles.size(), 2)):
		_add_range_handle(id, end, handles[end])


## Applies the ends (at least 1 unit apart, inside 0 … x_max) and moves the end bars.
func _set_range(id: String, low: float, high: float) -> void:
	var data: Dictionary = ranges[id]
	high = clampf(high, 1.0, float(data["x_max"]))
	low = clampf(low, 0.0, high - 1.0)
	data["low"] = low
	data["high"] = high
	var graph: GraphPlatform = data["graph"]
	graph.set_domain(true, low, high)
	graph.graph_label.hide()
	var bars: Array[Line2D] = data["bars"]
	for end: int in range(2):
		var at: Vector2 = _graph_local(graph, low if end == 0 else high)
		bars[end].visible = at.is_finite()
		if at.is_finite():
			bars[end].points = PackedVector2Array([graph.position + at + Vector2(0, -18), graph.position + at + Vector2(0, 18)])
	if data.has("lift"):
		_refresh_area(id)


func _add_range_handle(id: String, end: int, at: Vector2) -> void:
	var area: Area2D = Area2D.new()
	area.name = "RangeHandle%d" % end
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(60, 60)
	shape.shape = box
	shape.position = Vector2(0, -30)
	area.add_child(shape)
	_icon_line(area, [Vector2(0, 0), Vector2(0, -38)], 6.0, NAVY)
	_icon_line(area, [Vector2(-12, -44), Vector2(12, -44)], 12.0, KIND_COLORS["range"])
	var label: Label = Label.new()
	label.text = "왼쪽 끝" if end == 0 else "오른쪽 끝"
	label.position = Vector2(-60, -78)
	label.size = Vector2(120, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", NAVY)
	area.add_child(label)
	world.add_child(area)
	range_handles.append({"area": area, "id": id, "end": end})


## F held at a handle: ← → move that end, once per press, repeating when held.
func _step_adjust() -> void:
	var step: float = Input.get_axis("adv_left", "adv_right")
	if step == 0.0:
		adjusting["held"] = 0
		return
	var held: int = adjusting["held"]
	adjusting["held"] = held + 1
	if held != 0 and (held < RANGE_REPEAT_DELAY or (held - RANGE_REPEAT_DELAY) % RANGE_REPEAT_EVERY != 0):
		return
	var id: String = adjusting["id"]
	var data: Dictionary = ranges[id]
	var low: float = data["low"]
	var high: float = data["high"]
	if int(adjusting["end"]) == 0:
		low = clampf(low + signf(step) * RANGE_STEP, 0.0, high - 1.0)
	else:
		high = clampf(high + signf(step) * RANGE_STEP, low + 1.0, float(data["x_max"]))
	_set_range(id, low, high)
	get_node("/root/GameAudio").play_sound(&"ui")


# ==========================================
# SA3: Graph roles (Ctrl+Q simple · W electric · E fuse · R wind)
# Layout: "towers" [{id, position (floor), terminal (world point), source?}];
# a gate or launcher list may name a tower id (on while the tower is powered).
# ==========================================

## Ctrl+Q/W/E/R: the role of the next Graph; with the edit window open on a
## normal edit point, also the role of the Graph being edited.
func choose_role(role: String) -> void:
	current_role = role
	if not editing_point.is_empty() and point_kinds.get(editing_point, "normal") == "normal":
		edit_role = role
	_refresh_role_icon()
	_refresh_chips()
	_tint_preview()
	get_node("/root/GameAudio").play_sound(&"ui")


func _new_role_icon() -> Node2D:
	var icon: Node2D = Node2D.new()
	icon.name = "RoleIcon"
	world.add_child(icon)
	role_icon = icon
	_refresh_role_icon()
	return icon


## Colour disc with a small mark per role: line, zigzag, dashes, waves.
func _refresh_role_icon() -> void:
	if role_icon == null:
		return
	for child: Node in role_icon.get_children():
		child.queue_free()
	var disc: Polygon2D = Polygon2D.new()
	var ring: PackedVector2Array = PackedVector2Array()
	for step: int in range(16):
		ring.append(Vector2.from_angle(TAU * step / 16.0) * 10.0)
	disc.polygon = ring
	disc.color = ROLE_COLORS[current_role]
	role_icon.add_child(disc)
	var white: Color = Color("fff3df")
	match current_role:
		"electric":
			_icon_line(role_icon, [Vector2(-5, -5), Vector2(1, -1), Vector2(-2, 1), Vector2(5, 5)], 2.0, white)
		"fuse":
			_icon_line(role_icon, [Vector2(-6, 2), Vector2(-3, 0)], 2.0, white)
			_icon_line(role_icon, [Vector2(-1, -1), Vector2(2, -3)], 2.0, white)
			_icon_line(role_icon, [Vector2(4, -4), Vector2(6, -6)], 2.0, white)
		"wind":
			_icon_line(role_icon, [Vector2(-6, -3), Vector2(-2, -5), Vector2(2, -3), Vector2(6, -5)], 2.0, white)
			_icon_line(role_icon, [Vector2(-6, 3), Vector2(-2, 1), Vector2(2, 3), Vector2(6, 1)], 2.0, white)
		_:
			_icon_line(role_icon, [Vector2(-6, 0), Vector2(6, 0)], 2.0, white)


## Chips over the edit window: the four roles with their keys, the one in use
## filled. Other edit point kinds draw simple Graphs only.
func _refresh_chips() -> void:
	var row: HBoxContainer = role_chips.get_node("Row")
	for child: Node in row.get_children():
		row.remove_child(child)
		child.queue_free()
	var kind: String = point_kinds.get(editing_point, "normal")
	if kind != "normal":
		row.add_child(_chip("%s 그래프 · 역할은 단순 고정" % KIND_NAMES.get(kind, ""), KIND_COLORS.get(kind, NAVY), true))
		return
	# The role this Graph gets, big: it stays from the last choice, so a bridge
	# after a wire would come out a wire unnoticed (UI list 14).
	var banner: Label = _chip("지금: %s 그래프" % ROLE_NAMES.get(edit_role, ""), ROLE_COLORS.get(edit_role, NAVY), true)
	banner.add_theme_font_size_override("font_size", 26)
	row.add_child(banner)
	for code: Key in ROLE_KEYS:
		var role: String = ROLE_KEYS[code]
		row.add_child(_chip("Ctrl+%s  %s" % [OS.get_keycode_string(code), ROLE_NAMES[role]], ROLE_COLORS[role], role == edit_role))


func _chip(text: String, color: Color, selected: bool) -> Label:
	var chip: Label = Label.new()
	chip.text = text
	chip.add_theme_font_size_override("font_size", 20)
	chip.add_theme_color_override("font_color", Color.WHITE if selected else UI.NAVY)
	var style: StyleBoxFlat = UI.flat(color if selected else UI.SURFACE, UI.NAVY if selected else color, 3, 3, 16)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 2
	style.content_margin_bottom = 3
	chip.add_theme_stylebox_override("normal", style)
	return chip


func _tint_preview() -> void:
	if editing_point.is_empty() or point_kinds.get(editing_point, "normal") != "normal":
		return
	var preview: GraphPlatform = edit_previews[editing_point]
	preview.graph_color = Color(ROLE_COLORS[edit_role], 0.45)
	preview.update_graph_state()


## Look and collision of a confirmed normal Graph by its role.
func _apply_role(id: String) -> void:
	var graph: GraphPlatform = edit_graphs[id]
	var role: String = graph_roles.get(id, "simple")
	graph.graph_color = ROLE_COLORS[role]
	graph.line_width = 6.0
	wires.erase(id)
	if wind_marks.has(id):
		for mark: Node2D in wind_marks[id]:
			mark.queue_free()
		wind_marks.erase(id)
	if role == "simple":
		graph.activate_collision()
		_rebuild_lines(graph)
		return
	graph.deactivate_collision() # Fuse and wind: nothing to stand on.
	match role:
		"electric":
			graph.collision_body.collision_layer = WIRE_LAYER # Found by queries only (all bodies pass).
			graph.collision_body.collision_mask = 0
			graph.line_width = 5.0
			graph.graph_color = WIRE_OFF # Dead until the next power step lights it.
		"fuse":
			graph.line_width = 4.0
			graph.graph_color = Color(ROLE_COLORS["fuse"], 0.85)
		"wind":
			graph.line_width = 3.0
			graph.graph_color = Color(ROLE_COLORS["wind"], 0.55)
			var marks: Array[Node2D] = []
			for index: int in range(6):
				var mark: Node2D = Node2D.new()
				_icon_line(mark, [Vector2(-6, -6), Vector2(2, 0), Vector2(-6, 6)], 3.0, ROLE_COLORS["wind"])
				world.add_child(mark)
				marks.append(mark)
			wind_marks[id] = marks
	_rebuild_lines(graph)
	if role == "electric":
		wires[id] = _new_wire(graph) # After the rebuild: its pieces follow the final segments.


## Line2D width is set when the lines are built: rebuild for a new width.
func _rebuild_lines(graph: GraphPlatform) -> void:
	var layer: int = graph.collision_body.collision_layer
	var mask: int = graph.collision_body.collision_mask
	graph.build_graph()
	graph.graph_label.hide()
	graph.collision_body.collision_layer = layer
	graph.collision_body.collision_mask = mask


# ------------------------------------------ towers and wires

## Tower on the floor with a terminal ring the wire must pass (±0.25 unit).
func _add_tower(data: Dictionary) -> void:
	var at: Vector2 = data["position"]
	var terminal: Vector2 = data["terminal"]
	var source: bool = bool(data.get("source", false))
	var node: Node2D = Node2D.new()
	node.name = "Tower_" + String(data["id"])
	ART.tower(node, at, terminal) # Pixel tower of this height (UI-6).
	var ring: Line2D = Line2D.new()
	for step: int in range(17):
		ring.add_point(terminal + Vector2.from_angle(TAU * step / 16.0) * TERMINAL_REACH * RULES.PIXELS_PER_UNIT)
	ring.width = 3.0
	node.add_child(ring)
	var label: Label = Label.new()
	label.text = "전원" if source else "받는 탑"
	label.position = terminal + Vector2(-50, -46)
	label.size = Vector2(100, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", NAVY)
	node.add_child(label)
	world.add_child(node)
	towers[String(data["id"])] = {"terminal": terminal, "source": source, "powered": source, "ring": ring}
	_show_tower(String(data["id"]))


## SA6: a wire drawn by the map (no pencil), live from the start. It is a
## confirmed electric Graph like a player's, so power, shocks and cuts by a
## box or ball work the same.
func _add_fixed_wire(data: Dictionary) -> void:
	var id: String = data["id"]
	var graph: GraphPlatform = _new_graph(data["origin"], float(data["x_max"]), ROLE_COLORS["electric"])
	edit_graphs[id] = graph
	graph.try_set_formula(String(data["formula"]))
	graph.confirm_graph()
	graph.graph_label.hide()
	graph.show()
	graph_roles[id] = "electric"
	_apply_role(id)


func _show_tower(id: String) -> void:
	(towers[id]["ring"] as Line2D).default_color = ROLE_COLORS["electric"] if bool(towers[id]["powered"]) else WIRE_OFF
	ART.set_powered((towers[id]["ring"] as Node).get_parent(), bool(towers[id]["powered"])) # Sparking cap (UI-7).


## A wire is split into unbroken pieces (Codex review SA3): a piece is a run of
## the Graph's own collision segments joined end to end, so a Graph torn apart
## (an asymptote, the grid edge) is several wires. Each piece conducts, is cut
## and kills on its own. A terminal is on a piece when the piece passes within
## TERMINAL_REACH of it (nearest distance, not only straight below or above).
## {pieces: [towers per piece], shape_piece: piece of each collision shape,
## live: [bool per piece], powered: any piece live}.
func _new_wire(graph: GraphPlatform) -> Dictionary:
	var reach: float = TERMINAL_REACH * RULES.PIXELS_PER_UNIT + 0.01
	var piece_of: Dictionary[String, int] = {}
	var best: Dictionary[String, float] = {}
	var shape_piece: PackedInt32Array = PackedInt32Array()
	var piece: int = -1
	var last_end: Vector2 = Vector2.INF
	for segment: SegmentShape2D in _wire_segments(graph):
		if not segment.a.is_equal_approx(last_end):
			piece += 1 # Not joined to the previous segment: a new piece.
		last_end = segment.b
		shape_piece.append(piece)
		for id: String in towers:
			var terminal: Vector2 = (towers[id]["terminal"] as Vector2) - graph.position
			var gap: float = Geometry2D.get_closest_point_to_segment(terminal, segment.a, segment.b).distance_to(terminal)
			if gap <= reach and gap < float(best.get(id, INF)):
				best[id] = gap
				piece_of[id] = piece
	var pieces: Array[PackedStringArray] = []
	var live: Array[bool] = []
	for index: int in range(piece + 1):
		var group: PackedStringArray = PackedStringArray()
		for id: String in piece_of:
			if piece_of[id] == index:
				group.append(id)
		pieces.append(group)
		live.append(false)
	return {"pieces": pieces, "shape_piece": shape_piece, "live": live, "powered": false}


## The Graph's collision segments in build order (shape index order).
func _wire_segments(graph: GraphPlatform) -> Array[SegmentShape2D]:
	var segments: Array[SegmentShape2D] = []
	for child: Node in graph.collision_body.get_children():
		if child is CollisionShape2D and (child as CollisionShape2D).shape is SegmentShape2D:
			segments.append((child as CollisionShape2D).shape as SegmentShape2D)
	return segments


## Current flows from the source towers through every uncut wire piece; a box
## or ball inside a piece (held overhead too, Codex review SA3) cuts that piece.
## Receiving towers light up and open their gates.
func _step_power() -> void:
	if towers.is_empty():
		return
	var cut: Dictionary[String, Dictionary] = {} # Wire id -> {piece: true}
	for body: RigidBody2D in boxes + balls:
		if _is_parked(body):
			continue
		for hit: Dictionary in _wire_hits(body.position, BALL_RADIUS + 3.0 if body in balls else BOX_SIZE * 0.5 + 3.0, body in balls):
			var hit_piece: Vector2i = _hit_piece(hit)
			if hit_piece.y >= 0:
				var wire_id: String = wires.keys()[hit_piece.x]
				if not cut.has(wire_id):
					cut[wire_id] = {}
				cut[wire_id][hit_piece.y] = true
	var powered: Dictionary[String, bool] = {}
	for id: String in towers:
		if bool(towers[id]["source"]):
			powered[id] = true
	var spread: bool = true
	while spread:
		spread = false
		for id: String in wires:
			var pieces: Array[PackedStringArray] = wires[id]["pieces"]
			for index: int in range(pieces.size()):
				if cut.get(id, {}).has(index):
					continue
				var live: bool = false
				for tower: String in pieces[index]:
					live = live or powered.has(tower)
				if live:
					for tower: String in pieces[index]:
						if not powered.has(tower):
							powered[tower] = true
							spread = true
	for id: String in wires:
		var pieces: Array[PackedStringArray] = wires[id]["pieces"]
		var live: Array[bool] = []
		for index: int in range(pieces.size()):
			var on: bool = false
			if not cut.get(id, {}).has(index):
				for tower: String in pieces[index]:
					on = on or powered.has(tower)
			live.append(on)
		if live != wires[id]["live"]:
			wires[id]["live"] = live
			wires[id]["powered"] = live.has(true)
			_show_wire(id)
	for id: String in towers:
		if powered.has(id) != bool(towers[id]["powered"]):
			towers[id]["powered"] = powered.has(id)
			_cue(&"power_on" if powered.has(id) else &"power_off")
			_show_tower(id)


## Lit pieces glow, dead ones are dull. The Graph draws one line per unbroken
## run in the same order as the pieces, so line i is piece i.
func _show_wire(id: String) -> void:
	var graph: GraphPlatform = edit_graphs[id]
	var live: Array[bool] = wires[id]["live"]
	var lines: Array[Line2D] = [graph.graph_line]
	lines.append_array(graph.extra_lines)
	for index: int in range(lines.size()):
		var on: bool = index < live.size() and live[index]
		lines[index].default_color = ROLE_COLORS["electric"] if on else WIRE_OFF
		lines[index].width = 7.0 if on else 5.0


## Wire shapes overlapping a box square or a ball circle (or the player body) at a spot.
func _wire_hits(center: Vector2, half: float, round_shape: bool) -> Array[Dictionary]:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	if round_shape:
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = half
		query.shape = circle
	else:
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2.ONE * half * 2.0
		query.shape = square
	query.transform = Transform2D(0.0, center)
	query.collision_mask = WIRE_LAYER
	return world.get_world_2d().direct_space_state.intersect_shape(query, 32)


## (wire index, piece) of a wire shape hit, piece -1 when it is no wire.
func _hit_piece(hit: Dictionary) -> Vector2i:
	var ids: Array = wires.keys()
	for index: int in range(ids.size()):
		if edit_graphs[ids[index]].collision_body == hit["collider"]:
			var shape_piece: PackedInt32Array = wires[ids[index]]["shape_piece"]
			var shape: int = int(hit["shape"])
			return Vector2i(index, shape_piece[shape] if shape < shape_piece.size() else -1)
	return Vector2i(-1, -1)


## The body touching a live wire piece is a shock death (dead pieces are passed).
func _touches_live_wire() -> bool:
	if wires.is_empty():
		return false
	var ids: Array = wires.keys()
	for hit: Dictionary in _wire_hits(player.position, 15.0, false):
		var hit_piece: Vector2i = _hit_piece(hit)
		if hit_piece.y >= 0:
			var live: Array[bool] = wires[ids[hit_piece.x]]["live"]
			if hit_piece.y < live.size() and live[hit_piece.y]:
				return true
	return false


# ------------------------------------------ wind

## The body near a wind path is caught and floats along just above it.
var _wind_locked: bool = false # Left a wind by input: no catch before the floor.


func _try_wind() -> void:
	if _reboard_ticks > 0 or not ride.is_empty() or _wind_locked:
		return
	var hit: Dictionary = _wind_spot(player.position, WIND_LIFT)
	if not hit.is_empty():
		ride = {"id": hit["id"], "u": hit["u"], "direction": 1.0, "wind": true}


## The nearest float spot (path point + lift) of any wind path within
## WIND_REACH of a center, before the far end: {id, u, spot, along}, or empty.
func _wind_spot(center: Vector2, lift: Vector2) -> Dictionary:
	var found: Dictionary = {}
	var best: float = WIND_REACH
	for id: String in graph_roles:
		if graph_roles[id] != "wind" or not edit_graphs[id].visible:
			continue
		var graph: GraphPlatform = edit_graphs[id]
		var high: float = graph.get_effective_x_max() - 0.02
		var near: float = (center.x - graph.position.x) / RULES.PIXELS_PER_UNIT
		var u: float = maxf(near - 1.0, graph.get_effective_x_min())
		while u <= minf(near + 1.0, high):
			var at: Vector2 = _graph_local(graph, u)
			if at.is_finite():
				var spot: Vector2 = graph.position + at + lift
				var gap: float = spot.distance_to(center)
				var slope: Vector2 = _graph_slope(graph, u)
				if gap <= best and slope.is_finite() and slope.length() > 0.001:
					best = gap
					found = {"id": id, "u": u, "spot": spot, "along": slope.normalized()}
			u += 0.05
	return found


## Wind carries boxes and balls too (user feedback 2026-10-14): one near a
## wind path floats along it without gravity; past the far end it falls again.
func _step_wind_objects() -> void:
	for body: RigidBody2D in boxes + balls:
		if body != carried and not _is_parked(body) and not wind_marks.is_empty():
			var lift: float = (BALL_RADIUS if body in balls else BOX_SIZE * 0.5) + 3.0
			var hit: Dictionary = _wind_spot(body.position, Vector2(0, -lift))
			if not hit.is_empty():
				body.gravity_scale = 0.0
				body.constant_force = Vector2.ZERO
				body.linear_velocity = (hit["along"] as Vector2) * WIND_SPEED + ((hit["spot"] as Vector2) - body.position) * 8.0
				wind_bodies[body] = true
				continue
		if wind_bodies.has(body):
			wind_bodies.erase(body)
			_apply_object_gravity(body)


## Floating along the wind path from the pencil end to the far end, no gravity.
## The far end pushes the body on along the path (a jump or an arrow lets go in
## _step_ride before this is called).
func _step_wind(delta: float) -> void:
	var graph: GraphPlatform = edit_graphs[String(ride["id"])]
	var u: float = ride["u"]
	var slope: Vector2 = _graph_slope(graph, u)
	if not graph.visible or not slope.is_finite() or slope.length() < 0.001:
		_end_ride(player.velocity)
		return
	var along: Vector2 = slope.normalized()
	var high: float = graph.get_effective_x_max()
	var next: float = minf(u + WIND_SPEED * delta / slope.length(), high)
	var at: Vector2 = _graph_local(graph, next)
	if not at.is_finite() or next >= high:
		_end_ride(along * WIND_SPEED)
		return
	if _ride_wall(graph.position + at + WIND_LIFT, graph):
		player.velocity = Vector2.ZERO # A wall ahead: wait until a jump (user report 2026-10-18).
		return
	player.position = graph.position + at + WIND_LIFT
	player.velocity = along * WIND_SPEED
	ride["u"] = next


## Chevrons drift along each wind path so its way is visible.
func _flow_wind() -> void:
	for id: String in wind_marks:
		var graph: GraphPlatform = edit_graphs[id]
		var low: float = graph.get_effective_x_min()
		var span: float = graph.get_effective_x_max() - low
		var marks: Array = wind_marks[id]
		for index: int in range(marks.size()):
			var mark: Node2D = marks[index]
			var u: float = low + fposmod(_wind_clock * 3.0 + span * index / marks.size(), span)
			var at: Vector2 = _graph_local(graph, u)
			var slope: Vector2 = _graph_slope(graph, u)
			mark.visible = graph.visible and at.is_finite() and slope.is_finite()
			if mark.visible:
				mark.position = graph.position + at
				mark.rotation = slope.angle()


## Live wires crackle: short zigzag sparks jump to new spots along them.
func _crackle() -> void:
	for id: String in wire_sparks:
		if not wires.has(id):
			wire_sparks[id].visible = false # No longer a wire.
	for id: String in wires:
		if not wire_sparks.has(id):
			var holder: Node2D = Node2D.new()
			holder.name = "Sparks"
			world.add_child(holder)
			wire_sparks[id] = holder
		var node: Node2D = wire_sparks[id]
		for child: Node in node.get_children():
			child.queue_free()
		var graph: GraphPlatform = edit_graphs[id]
		node.visible = bool(wires[id]["powered"]) and graph.visible
		if not node.visible:
			continue
		node.position = graph.position
		var live_segments: Array[SegmentShape2D] = []
		var segments: Array[SegmentShape2D] = _wire_segments(graph)
		var shape_piece: PackedInt32Array = wires[id]["shape_piece"]
		var live: Array[bool] = wires[id]["live"]
		for index: int in range(mini(segments.size(), shape_piece.size())):
			if live[shape_piece[index]]:
				live_segments.append(segments[index])
		for spark: int in range(4):
			var segment: SegmentShape2D = live_segments.pick_random()
			var along: Vector2 = (segment.b - segment.a).normalized()
			var up: Vector2 = _up_of(along)
			var at: Vector2 = segment.a.lerp(segment.b, randf())
			var points: Array[Vector2] = []
			for step: int in range(5):
				points.append(at + along * (step * 5.0 - 10.0) + up * randf_range(-7.0, 7.0))
			_icon_line(node, points, 2.0, Color("fff6b0"))


# ==========================================
# SA4a: coefficient dial, function repair, A/B lever
# Layout: "dials" [{id, position, origin, x_max, template ("{a}" = the
# coefficient), value, min, max, step?}], "repairs" [{id, position, origin,
# x_max, a, h, k, f, broken ("a" | "h" | "k")}] for a·f(x−h)+k, and
# "phase_graphs" [{origin, x_max, formula, group "A" | "B", lever}]: group A is
# solid while the lever is off, group B while it is on.
# ==========================================

## A Graph drawn by the map (solid) with a faint preview twin.
func _map_graph(origin: Vector2, x_max: float, formula: String, color: Color) -> GraphPlatform:
	var graph: GraphPlatform = _new_graph(origin, x_max, color)
	graph.clip_y_min = _grid_y_min({"origin": origin})
	graph.clip_y_max = _grid_y_max({"origin": origin})
	if not graph.try_set_formula(formula):
		push_warning("Map Graph formula does not parse: " + formula)
	graph.confirm_graph()
	graph.activate_collision()
	graph.graph_label.hide()
	graph.show()
	return graph


func _map_preview(origin: Vector2, x_max: float, color: Color) -> GraphPlatform:
	var preview: GraphPlatform = _new_graph(origin, x_max, Color(color, 0.6))
	preview.clip_y_min = _grid_y_min({"origin": origin})
	preview.clip_y_max = _grid_y_max({"origin": origin})
	return preview


## Device on the floor (a post with a panel) with a value label above it.
func _device_area(name: String, at: Vector2, color: Color) -> Area2D:
	var area: Area2D = Area2D.new()
	area.name = "Device" + name
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(60, 60)
	shape.shape = box
	shape.position = Vector2(0, -30)
	area.add_child(shape)
	_icon_line(area, [Vector2(0, 0), Vector2(0, -30)], 6.0, NAVY)
	var face: Polygon2D = Polygon2D.new()
	var ring: PackedVector2Array = PackedVector2Array()
	for step: int in range(16):
		ring.append(Vector2(0, -42) + Vector2.from_angle(TAU * step / 16.0) * 13.0)
	face.polygon = ring
	face.color = color
	ART.outline_teeth(face, true) # Navy rim (UI-5).
	area.add_child(face)
	var picture: String = "dial" if area.name.contains("Dial") else ("repair" if area.name.contains("Repair") else "")
	if not picture.is_empty(): # Pixel device (UI-6) over the face.
		face.hide()
		area.add_child(ART.sprite(picture, 48, Vector2(0, -37.5)))
	var label: RichTextLabel = _rich_label(16)
	label.name = "Value"
	label.position = Vector2(-150, -108)
	label.size = Vector2(300, 50)
	area.add_child(label)
	world.add_child(area)
	return area


func _rich_label(font_size: int) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_color_override("default_color", NAVY)
	return label


## The formula over a map Graph (user feedback 2026-10-14): above its highest
## point near the left end, the changeable part coloured.
func _formula_label() -> RichTextLabel:
	var label: RichTextLabel = _rich_label(18)
	label.size = Vector2(320, 30)
	world.add_child(label)
	return label


func _place_formula(label: RichTextLabel, graph: GraphPlatform, bbcode: String) -> void:
	label.text = bbcode
	var top: float = INF
	var low: float = graph.get_effective_x_min()
	var u: float = low
	while u <= minf(low + 2.0, graph.get_effective_x_max()):
		var at: Vector2 = _graph_local(graph, u)
		if at.is_finite():
			top = minf(top, at.y)
		u += 0.1
	if not is_finite(top):
		top = 0.0
	label.position = graph.position + Vector2(low * RULES.PIXELS_PER_UNIT, top - 40.0)


func _add_dial(data: Dictionary) -> void:
	var id: String = data["id"]
	var origin: Vector2 = data["origin"]
	var x_max: float = float(data["x_max"])
	var color: Color = Color("c77d2e")
	var area: Area2D = _device_area("Dial_" + id, data["position"], color)
	_icon_line(area, [Vector2(0, -42), Vector2(8, -50)], 3.0, Color("fff3df")) # The pointer.
	dials[id] = {"area": area, "formula_label": _formula_label(), "graph": _map_graph(origin, x_max, "0", color), "preview": _map_preview(origin, x_max, color), "card": _device_card(area, color), "x_max": x_max,
		"template": String(data["template"]), "value": float(data.get("value", 1.0)), "min": float(data.get("min", -3.0)),
		"max": float(data.get("max", 3.0)), "step": float(data.get("step", RANGE_STEP)), "label": area.get_node("Value"), "pending": {}}
	_apply_device("dial", id, {"value": float(data.get("value", 1.0))})


func _add_repair(data: Dictionary) -> void:
	var id: String = data["id"]
	var origin: Vector2 = data["origin"]
	var x_max: float = float(data["x_max"])
	var color: Color = Color("4f8a8b")
	var area: Area2D = _device_area("Repair_" + id, data["position"], color)
	_icon_line(area, [Vector2(-6, -46), Vector2(6, -38)], 3.0, Color("fff3df")) # A wrench mark.
	repairs[id] = {"area": area, "formula_label": _formula_label(), "graph": _map_graph(origin, x_max, "0", color), "preview": _map_preview(origin, x_max, color), "card": _device_card(area, color), "x_max": x_max,
		"broken": String(data.get("broken", "k")), "label": area.get_node("Value"), "pending": {}}
	_apply_device("repair", id, {"a": float(data.get("a", 1.0)), "h": float(data.get("h", 0.0)), "k": float(data.get("k", 0.0)), "f": String(data.get("f", "sin"))})


func _device_state(kind: String, id: String) -> Dictionary:
	var device: Dictionary = dials[id] if kind == "dial" else repairs[id]
	if kind == "dial":
		return {"value": device["value"]}
	return {"a": device["a"], "h": device["h"], "k": device["k"], "f": device["f"]}


func _device_formula(kind: String, id: String, state: Dictionary) -> String:
	if kind == "dial":
		return String(dials[id]["template"]).replace("{a}", "(%s)" % _number(float(state["value"])))
	var inner: String = "(x-(%s))" % _number(float(state["h"]))
	var body: String = inner
	match String(state["f"]):
		"x2":
			body = inner + "^2"
		"x3":
			body = inner + "^3"
		"x":
			body = inner
		_:
			body = String(state["f"]) + inner
	return "(%s)*%s+(%s)" % [_number(float(state["a"])), body, _number(float(state["k"]))]


func _number(value: float) -> String:
	return str(snappedf(value, 0.01))


## A number as people write it: 2, -1.5 (no trailing .0).
func _shown(value: float) -> String:
	var rounded: float = snappedf(value, 0.01)
	return str(int(rounded)) if is_equal_approx(rounded, roundf(rounded)) else str(rounded)


const FUNC_COLOR: String = "#2a8f8f" # The function a repair device changes.
const COEF_COLOR: String = "#d2691e" # A coefficient a dial or repair device changes.


func _paint(text: String, color: String) -> String:
	return "[color=%s]%s[/color]" % [color, text]


## The formula as read: dial "2·sin(x)" (coefficient coloured), repair
## "0.5·sin(x−1)+[k]" (function and broken coefficient coloured).
func _pretty_formula(kind: String, id: String, state: Dictionary) -> String:
	if kind == "dial":
		return String(dials[id]["template"]).replace("{a}", _paint(_shown(float(state["value"])), COEF_COLOR)).replace("*", "·")
	var broken: String = repairs[id]["broken"]
	var parts: Dictionary = {}
	for key: String in ["a", "h", "k"]:
		parts[key] = _shown(float(state[key]))
		if key == broken:
			parts[key] = _paint(parts[key], COEF_COLOR)
	var f: String = state["f"]
	var inner: String = "x" if (broken != "h" and is_zero_approx(float(state["h"]))) else "x−(%s)" % parts["h"]
	var body: String = "(%s)" % inner
	match f:
		"x":
			body = _paint("(%s)" % inner, FUNC_COLOR)
		"x2":
			body = "(%s)%s" % [inner, _paint("²", FUNC_COLOR)]
		"x3":
			body = "(%s)%s" % [inner, _paint("³", FUNC_COLOR)]
		_:
			body = _paint(REPAIR_NAMES.get(f, f), FUNC_COLOR) + "(%s)" % inner
	var text: String = "%s·%s" % [parts["a"], body]
	if broken == "k" or not is_zero_approx(float(state["k"])):
		text += " + %s" % parts["k"]
	return text


## Device text: dial "a = 2"; repair the function cards (current one coloured)
## and the broken coefficient. Held: the cards around the current one show.
func _device_text(kind: String, id: String, state: Dictionary, held: bool) -> String:
	if kind == "dial":
		return "[center]a = %s[/center]" % _paint(_shown(float(state["value"])), COEF_COLOR)
	var f: String = state["f"]
	var name: String = _paint(REPAIR_NAMES.get(f, f), FUNC_COLOR)
	var index: int = REPAIR_FUNCS.find(f)
	var before: String = REPAIR_FUNCS[posmod(index - 1, REPAIR_FUNCS.size())]
	var after: String = REPAIR_FUNCS[posmod(index + 1, REPAIR_FUNCS.size())]
	var cards: String = "%s ‹ %s › %s" % [REPAIR_NAMES.get(before, before), name, REPAIR_NAMES.get(after, after)] if held else name
	var broken: String = repairs[id]["broken"]
	return "[center]%s\n%s = %s[/center]" % [cards, broken, _paint(_shown(float(state[broken])), COEF_COLOR)]


## Makes a state the device's real Graph (solid) and its shown value.
func _apply_device(kind: String, id: String, state: Dictionary) -> void:
	var device: Dictionary = dials[id] if kind == "dial" else repairs[id]
	for key: String in state:
		device[key] = state[key]
	var graph: GraphPlatform = device["graph"]
	graph.try_set_formula(_device_formula(kind, id, state))
	graph.graph_label.hide()
	(device["preview"] as GraphPlatform).hide()
	device["pending"] = {}
	(device["label"] as RichTextLabel).text = _device_text(kind, id, state, false)
	_place_formula(device["formula_label"], graph, _pretty_formula(kind, id, state))
	_show_device_card(kind, id, state)


func _preview_device(kind: String, id: String) -> void:
	var device: Dictionary = dials[id] if kind == "dial" else repairs[id]
	var pending: Dictionary = device["pending"]
	var preview: GraphPlatform = device["preview"]
	if preview.try_set_formula(_device_formula(kind, id, pending)):
		preview.build_graph()
		preview.set_preview_mode()
		preview.graph_label.hide()
		_dash(preview, true)
		var lines: Array[Line2D] = [preview.graph_line]
		lines.append_array(preview.extra_lines)
		for line: Line2D in lines:
			line.default_color = Color((device["graph"] as GraphPlatform).graph_color, 0.9) # Preview mode alone is too faint.
		preview.show()
		_place_formula(device["formula_label"], preview, _pretty_formula(kind, id, pending)) # The formula follows the preview.
	(device["label"] as RichTextLabel).text = _device_text(kind, id, pending, true)
	_show_device_card(kind, id, pending)


# UI list 1 (R3-6, user decision 2026-10-20): over a dial or repair device, the
# function in big letters and a small graph of it; while the device is held
# both show the previewed function (the map keeps its dotted preview too).
const CARD_SIZE: Vector2 = Vector2(320, 150)
const CARD_PLOT: Rect2 = Rect2(14, 50, 292, 86) # Inside the card: the small graph.
const CARD_Y_RANGE: float = 4.0 # The small graph shows y from −4 to 4.


func _device_card(area: Area2D, color: Color) -> Dictionary:
	var card: Node2D = Node2D.new()
	card.name = "FunctionCard"
	card.position = Vector2(-CARD_SIZE.x * 0.5, -150.0 - CARD_SIZE.y)
	card.z_index = 0 # Behind boxes and balls (z 1) and the player (added later) — review R3-6.
	var back: Panel = Panel.new()
	back.size = CARD_SIZE
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", UI.flat(Color(UI.SURFACE, 0.94), NAVY, 3, 5, 10))
	card.add_child(back)
	var formula: RichTextLabel = _rich_label(24)
	formula.position = Vector2(8, 8)
	formula.size = Vector2(CARD_SIZE.x - 16, 36)
	card.add_child(formula)
	var axis: Line2D = Line2D.new()
	axis.width = 2.0
	axis.default_color = Color(NAVY, 0.35)
	axis.points = PackedVector2Array([CARD_PLOT.position + Vector2(0, CARD_PLOT.size.y * 0.5), CARD_PLOT.position + Vector2(CARD_PLOT.size.x, CARD_PLOT.size.y * 0.5)])
	card.add_child(axis)
	var curve: Node2D = Node2D.new() # One Line2D per unbroken piece (rebuilt on change).
	curve.set_meta("color", color)
	card.add_child(curve)
	area.add_child(card)
	return {"node": card, "formula": formula, "curve": curve}


## Big formula and a small graph over [0, x_max] (y clipped to ±CARD_Y_RANGE).
func _show_device_card(kind: String, id: String, state: Dictionary) -> void:
	var device: Dictionary = dials[id] if kind == "dial" else repairs[id]
	if not device.has("card"):
		return
	var card: Dictionary = device["card"]
	(card["formula"] as RichTextLabel).text = "[center]y = %s[/center]" % _pretty_formula(kind, id, state)
	var curve: Node2D = card["curve"]
	for old: Node in curve.get_children():
		curve.remove_child(old)
		old.queue_free()
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(_device_formula(kind, id, state)):
		return
	# Pieces break where the function leaves the shown range or jumps (tan),
	# as the map Graph does (review R3-6: no vertical joining lines).
	var x_max: float = float(device["x_max"])
	var piece: PackedVector2Array = PackedVector2Array()
	var last_y: float = NAN
	for step: int in range(121):
		var u: float = x_max * step / 120.0
		var y: float = parser.evaluate(u)
		var inside: bool = is_finite(y) and absf(y) <= CARD_Y_RANGE
		if not inside or (is_finite(last_y) and absf(y - last_y) > CARD_Y_RANGE):
			_add_card_piece(curve, piece)
			piece = PackedVector2Array()
		if inside:
			piece.append(CARD_PLOT.position + Vector2(CARD_PLOT.size.x * step / 120.0, CARD_PLOT.size.y * 0.5 * (1.0 - y / CARD_Y_RANGE)))
		last_y = y
	_add_card_piece(curve, piece)


func _add_card_piece(curve: Node2D, points: PackedVector2Array) -> void:
	if points.size() < 2:
		return
	var line: Line2D = Line2D.new()
	line.width = 3.0
	line.default_color = curve.get_meta("color")
	line.points = points
	curve.add_child(line)


## True on the first tick of a press and then every `every` ticks after `delay`.
func _repeat_step(held: int, delay: int, every: int) -> bool:
	return held == 0 or (held >= delay and (held - delay) % every == 0)


func _step_dial() -> void:
	var step: float = Input.get_axis("adv_left", "adv_right")
	if step == 0.0:
		adjusting["held"] = 0
		return
	var held: int = adjusting["held"]
	adjusting["held"] = held + 1
	if not _repeat_step(held, RANGE_REPEAT_DELAY, RANGE_REPEAT_EVERY):
		return
	var id: String = adjusting["id"]
	var dial: Dictionary = dials[id]
	var pending: Dictionary = dial["pending"]
	pending["value"] = clampf(float(pending["value"]) + signf(step) * float(dial["step"]), float(dial["min"]), float(dial["max"]))
	_preview_device("dial", id)
	get_node("/root/GameAudio").play_sound(&"ui")


## ← → turn the function cards (held: riffling), ↑ ↓ fix the broken coefficient by 0.5.
func _step_repair() -> void:
	var id: String = adjusting["id"]
	var pending: Dictionary = repairs[id]["pending"]
	var changed: bool = false
	var turn: float = Input.get_axis("adv_left", "adv_right")
	if turn == 0.0:
		adjusting["held"] = 0
	else:
		var held: int = adjusting["held"]
		adjusting["held"] = held + 1
		if _repeat_step(held, RANGE_REPEAT_DELAY, CARD_REPEAT_EVERY):
			var index: int = REPAIR_FUNCS.find(String(pending["f"]))
			pending["f"] = REPAIR_FUNCS[posmod(index + int(signf(turn)), REPAIR_FUNCS.size())]
			changed = true
	var lift: float = (1.0 if Input.is_physical_key_pressed(KEY_UP) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_DOWN) else 0.0)
	if lift == 0.0:
		adjusting["held_v"] = 0
	else:
		var held_v: int = adjusting["held_v"]
		adjusting["held_v"] = held_v + 1
		if _repeat_step(held_v, RANGE_REPEAT_DELAY, RANGE_REPEAT_EVERY):
			var key: String = repairs[id]["broken"]
			pending[key] = float(pending[key]) + lift * RANGE_STEP
			changed = true
	if changed:
		_preview_device("repair", id)
		get_node("/root/GameAudio").play_sound(&"ui")


## F released: a dial, repair or calculus device applies its preview, a
## gravity device its picked direction; a range handle just lets go.
func _release_device() -> void:
	var kind: String = adjusting.get("kind", "range")
	if kind == "gravity":
		var pick: Vector2 = adjusting["pick"]
		_hide_gravity_arrows()
		if pick != Vector2.ZERO and pick != gravity_dir:
			set_gravity(pick)
	elif kind == "calculus":
		var id: String = adjusting["id"]
		var pending: String = calculus[id]["pending"]
		if not pending.is_empty():
			_apply_calculus(id, pending)
			get_node("/root/GameAudio").play_sound(StringName(calculus[id]["kind"])) # derivative / integral
		else:
			_show_calculus(id)
	elif kind == "tangent":
		var id: String = adjusting["id"]
		if bool(adjusting.get("clear", false)):
			_set_tangent(id, NAN)
			get_node("/root/GameAudio").play_sound(&"ui")
		elif (tangents[id]["preview"] as GraphPlatform).visible: # No tangent there (the curve's far end): the old bridge stays (review R2-2).
			_set_tangent(id, float(adjusting["x0"]))
			get_node("/root/GameAudio").play_sound(&"derivative")
		else:
			_show_tangent(id)
	if kind == "dial" or kind == "repair":
		var id: String = adjusting["id"]
		var device: Dictionary = dials[id] if kind == "dial" else repairs[id]
		if not (device["pending"] as Dictionary).is_empty():
			_apply_device(kind, id, device["pending"])
			get_node("/root/GameAudio").play_sound(&"repair")
	adjusting.clear()


## Death or Backspace while holding a device: the preview is dropped.
func _cancel_device() -> void:
	var kind: String = adjusting.get("kind", "range")
	if kind == "gravity":
		_hide_gravity_arrows()
	elif kind == "calculus":
		_show_calculus(String(adjusting["id"]))
	elif kind == "tangent":
		(tangents[String(adjusting["id"])]["preview"] as GraphPlatform).hide()
		_show_tangent(String(adjusting["id"]))
	if kind == "dial" or kind == "repair":
		var id: String = adjusting["id"]
		var device: Dictionary = dials[id] if kind == "dial" else repairs[id]
		(device["preview"] as GraphPlatform).hide()
		device["pending"] = {}
		_apply_device(kind, id, _device_state(kind, id)) # Text and formula back to the real Graph.


## Dotted line look (Line2D texture tiled along the line).
func _dash_tex() -> void:
	if _dash_texture == null:
		var image: Image = Image.create(16, 4, false, Image.FORMAT_RGBA8)
		image.fill(Color(1, 1, 1, 0))
		image.fill_rect(Rect2i(0, 0, 9, 4), Color.WHITE)
		_dash_texture = ImageTexture.create_from_image(image)


func _dash(graph: GraphPlatform, dotted: bool) -> void:
	_dash_tex()
	var lines: Array[Line2D] = [graph.graph_line]
	lines.append_array(graph.extra_lines)
	for line: Line2D in lines:
		line.texture = _dash_texture if dotted else null
		line.texture_mode = Line2D.LINE_TEXTURE_TILE if dotted else Line2D.LINE_TEXTURE_NONE
		line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED if dotted else CanvasItem.TEXTURE_REPEAT_PARENT_NODE


# ------------------------------------------ A/B lever

func _add_phase(data: Dictionary) -> void:
	var group: String = data.get("group", "A")
	var graph: GraphPlatform = _map_graph(data["origin"], float(data["x_max"]), String(data["formula"]), Color("5b6bbf") if group == "A" else Color("bf5b8a"))
	var entry: Dictionary = {"graph": graph, "group": group, "lever": String(data["lever"]), "solid": true}
	_place_formula(_formula_label(), graph, "%s: y = %s" % [group, String(data["formula"])])
	phases.append(entry)
	_set_phase(entry, _phase_wanted(entry))


func _phase_wanted(entry: Dictionary) -> bool:
	var on: bool = bool(levers.get(String(entry["lever"]), {}).get("on", false))
	return on == (String(entry["group"]) == "B")


## Solid = walkable (layer 1); dotted = on GHOST_LAYER, passed by every body.
func _set_phase(entry: Dictionary, solid: bool) -> void:
	entry["solid"] = solid
	var graph: GraphPlatform = entry["graph"]
	graph.collision_body.collision_layer = 1 if solid else GHOST_LAYER
	graph.collision_body.collision_mask = 1 if solid else 0
	graph.modulate.a = 1.0 if solid else 0.55
	_dash(graph, not solid)


## A Graph switched on stays dotted while the player, a box or a ball is inside
## it, and turns solid once they are out (no wedge deaths from the lever).
func _step_phases() -> void:
	for entry: Dictionary in phases:
		var want: bool = _phase_wanted(entry)
		if want == bool(entry["solid"]):
			continue
		if not want:
			_set_phase(entry, false)
		elif not _phase_blocked(entry["graph"]):
			_set_phase(entry, true)


func _phase_blocked(graph: GraphPlatform) -> bool:
	var bodies: Array[Dictionary] = [{"at": player.position, "half": 15.0, "round": false}]
	for body: RigidBody2D in boxes + balls:
		if body != carried and not _is_parked(body):
			bodies.append({"at": body.position, "half": BALL_RADIUS if body in balls else BOX_SIZE * 0.5, "round": body in balls})
	for body: Dictionary in bodies:
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		if bool(body["round"]):
			var circle: CircleShape2D = CircleShape2D.new()
			circle.radius = float(body["half"])
			query.shape = circle
		else:
			var square: RectangleShape2D = RectangleShape2D.new()
			square.size = Vector2.ONE * float(body["half"]) * 2.0
			query.shape = square
		query.transform = Transform2D(0.0, body["at"])
		query.collision_mask = GHOST_LAYER
		for hit: Dictionary in world.get_world_2d().direct_space_state.intersect_shape(query, 8):
			if hit["collider"] == graph.collision_body:
				return true
	return false


# ==========================================
# SA4b: gravity, derivative and integral devices
# Layout: "gravity_devices" [{position, up? (hangs from the ceiling)}],
# "calculus" [{id, kind "derivative" | "integral", position, origin, x_max,
# formula}] (a map Graph joined to its device by a line).
# ==========================================

func _add_gravity_device(data: Dictionary) -> void:
	var area: Area2D = _device_area("Gravity%d" % gravity_devices.size(), data["position"], Color("6b5bbf"))
	_icon_line(area, [Vector2(0, -50), Vector2(0, -34)], 3.0, Color("fff3df"))
	_icon_line(area, [Vector2(-5, -40), Vector2(0, -34), Vector2(5, -40)], 3.0, Color("fff3df"))
	var label: RichTextLabel = area.get_node("Value")
	label.text = "[center]중력[/center]"
	if bool(data.get("up", false)):
		area.scale = Vector2(1, -1) # Hangs from the ceiling.
		label.scale = Vector2(1, -1) # Text stays upright.
	var arrows: Array[Polygon2D] = []
	for direction: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		var arrow: Polygon2D = Polygon2D.new()
		var tip: Vector2 = Vector2(0, -42) + direction * 34.0
		var side: Vector2 = direction.orthogonal() * 8.0
		arrow.polygon = PackedVector2Array([tip, tip - direction * 12.0 + side, tip - direction * 12.0 - side])
		arrow.set_meta("direction", direction)
		arrow.hide()
		area.add_child(arrow)
		arrows.append(arrow)
	gravity_devices.append({"area": area, "arrows": arrows})


## Arrows around the held device: the current gravity green, a picked one yellow.
func _show_gravity_arrows(index: int) -> void:
	for arrow: Polygon2D in gravity_devices[index]["arrows"]:
		var direction: Vector2 = arrow.get_meta("direction")
		if (gravity_devices[index]["area"] as Area2D).scale.y < 0.0:
			direction.y = -direction.y # Drawn flipped with the ceiling device.
		var picked: bool = not adjusting.is_empty() and direction == adjusting.get("pick", Vector2.ZERO)
		arrow.color = Color("f2b84b") if picked else (Color("2f9e5b") if direction == gravity_dir else Color(NAVY, 0.5))
		arrow.show()


func _hide_gravity_arrows() -> void:
	for device: Dictionary in gravity_devices:
		for arrow: Polygon2D in device["arrows"]:
			arrow.hide()


## F held: an arrow key picks the direction (applied on release).
func _step_gravity_pick() -> void:
	for key: Key in GRAVITY_KEYS:
		if Input.is_physical_key_pressed(key) and adjusting["pick"] != GRAVITY_KEYS[key]:
			adjusting["pick"] = GRAVITY_KEYS[key]
			_show_gravity_arrows(int(adjusting["index"]))
			get_node("/root/GameAudio").play_sound(&"ui")


## Gravity for the player, boxes and balls (snapshot restores pass quiet = true).
func set_gravity(direction: Vector2, quiet: bool = false) -> void:
	gravity_dir = direction
	for body: CharacterBody2D in [player, clone]: # The resting clone too (Codex review SA5).
		if body != null:
			body.call("apply_shared_gravity", direction)
	for body: RigidBody2D in boxes + balls:
		_apply_object_gravity(body)
	if not quiet:
		get_node("/root/GameAudio").play_sound(&"gravity")


func _apply_object_gravity(body: RigidBody2D) -> void:
	if wind_bodies.has(body):
		return # The wind holds it (no gravity until it leaves).
	var down: bool = gravity_dir == Vector2.DOWN
	body.gravity_scale = 1.0 if down else 0.0
	body.constant_force = Vector2.ZERO if down else gravity_dir * float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0)) * body.mass


# ------------------------------------------ derivative / integral

func _add_calculus(data: Dictionary) -> void:
	var id: String = data["id"]
	var kind: String = data["kind"]
	var origin: Vector2 = data["origin"]
	var x_max: float = float(data["x_max"])
	var color: Color = Color("8a4fbf") if kind == "derivative" else Color("3f7fbf")
	var area: Area2D = _device_area("Calculus_" + id, data["position"], color)
	var mark: Label = Label.new()
	mark.text = "d/dx" if kind == "derivative" else "∫"
	mark.position = Vector2(-20, -54)
	mark.size = Vector2(40, 24)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	mark.add_theme_font_size_override("font_size", 13 if kind == "derivative" else 18)
	mark.add_theme_color_override("font_color", Color("fff3df"))
	area.add_child(mark)
	var graph: GraphPlatform = _map_graph(origin, x_max, String(data["formula"]), color)
	# The joining line from the device to the Graph's left end.
	var start: Vector2 = _graph_local(graph, 0.0)
	var link: Line2D = Line2D.new()
	link.points = PackedVector2Array([(data["position"] as Vector2) + Vector2(0, -42), origin + (start if start.is_finite() else Vector2.ZERO)])
	link.width = 3.0
	link.default_color = Color(color, 0.5)
	world.add_child(link)
	calculus[id] = {"kind": kind, "area": area, "graph": graph, "preview": _map_preview(origin, x_max, color), "base": String(data["formula"]),
		"formula": String(data["formula"]), "label": area.get_node("Value"), "formula_label": _formula_label(), "pending": ""}
	_show_calculus(id)


## One more derivative or integral of the current formula; "" when it cannot be done.
func _calculus_step(id: String) -> String:
	var device: Dictionary = calculus[id]
	var current: String = device["formula"]
	if String(device["kind"]) == "derivative":
		var derivative: MathDerivative = MathDerivative.new()
		return derivative.differentiate(current)
	var integration: MathIntegration = MathIntegration.new()
	var anti: String = integration.integrate(current)
	if anti.is_empty():
		return ""
	# Keep the left end height: C = f(0) − F(0) (the entrance never jumps).
	var start: float = _evaluate(current, 0.0)
	var anti_start: float = _evaluate(anti, 0.0)
	if not is_finite(start) or not is_finite(anti_start):
		return anti
	var shift: float = start - anti_start
	return anti if is_zero_approx(shift) else "(%s)+(%s)" % [anti, _exact(shift)] # Not rounded: the entrance stays exact (Codex review SA4b).


## A constant written into a formula with full precision (no trailing zeros).
func _exact(value: float) -> String:
	var text: String = "%.12f" % value
	while text.ends_with("0"):
		text = text.left(-1)
	text = text.trim_suffix(".")
	return "0" if text == "-0" else text


func _evaluate(formula: String, x: float) -> float:
	var parser: MathFormula = MathFormula.new()
	return parser.evaluate(x) if parser.compile(formula) else NAN


func _preview_calculus(id: String, formula: String) -> void:
	var device: Dictionary = calculus[id]
	device["pending"] = formula
	var preview: GraphPlatform = device["preview"]
	if formula.is_empty() or not preview.try_set_formula(formula):
		preview.hide()
		(device["label"] as RichTextLabel).text = "[center]%s\n할 수 없는 식[/center]" % _calculus_name(id)
		return
	preview.build_graph()
	preview.set_preview_mode()
	preview.graph_label.hide()
	_dash(preview, true)
	var lines: Array[Line2D] = [preview.graph_line]
	lines.append_array(preview.extra_lines)
	for line: Line2D in lines:
		line.default_color = Color((device["graph"] as GraphPlatform).graph_color, 0.9)
	preview.show()
	_place_formula(device["formula_label"], preview, "y = " + _paint(_readable(formula), COEF_COLOR))
	(device["label"] as RichTextLabel).text = "[center]%s%s[/center]" % [_calculus_name(id), "  (초기화)" if formula == String(device["base"]) else ""]


## F + ↓ while held: preview the map's own Graph (reset).
func _step_calculus() -> void:
	var id: String = adjusting["id"]
	var base: String = calculus[id]["base"]
	if Input.is_physical_key_pressed(KEY_DOWN) and String(calculus[id]["pending"]) != base:
		_preview_calculus(id, base)
		get_node("/root/GameAudio").play_sound(&"ui")


func _apply_calculus(id: String, formula: String) -> void:
	var device: Dictionary = calculus[id]
	var graph: GraphPlatform = device["graph"]
	if graph.try_set_formula(formula):
		device["formula"] = formula
	graph.graph_label.hide()
	_show_calculus(id)


func _show_calculus(id: String) -> void:
	var device: Dictionary = calculus[id]
	device["pending"] = ""
	(device["preview"] as GraphPlatform).hide()
	_place_formula(device["formula_label"], device["graph"], "y = " + _readable(String(device["formula"])))
	(device["label"] as RichTextLabel).text = "[center]%s[/center]" % _calculus_name(id)


func _calculus_name(id: String) -> String:
	return "미분" if String(calculus[id]["kind"]) == "derivative" else "적분"


## A formula as people write it, for display only (the Graph keeps the exact
## one): a polynomial up to x⁵ reads "0.1x² + 0.2x + 0.2"; anything else just
## loses the brackets around single numbers and x, "*" becoming "·".
func _readable(formula: String) -> String:
	var parser: MathFormula = MathFormula.new()
	if not parser.compile(formula):
		return formula
	# Only plain arithmetic of numbers and x can be a polynomial (Codex review
	# SA4b: samples alone mistook cos(20πx) for 1).
	var arithmetic: RegEx = RegEx.create_from_string("^[0-9x+*/^(). -]+$")
	var coefficients: Array[float] = []
	if arithmetic.search(formula) != null:
		coefficients = _polynomial_fit(parser)
	if not coefficients.is_empty():
		var terms: PackedStringArray = PackedStringArray()
		for power: int in range(coefficients.size() - 1, -1, -1):
			var c: float = snappedf(coefficients[power], 0.001)
			if is_zero_approx(c):
				continue
			var number: String = _shown(absf(c))
			var body: String = number if power == 0 else ("" if is_equal_approx(absf(c), 1.0) else number) + "x" + ["", "", "²", "³", "⁴", "⁵"][power]
			terms.append(("- " if c < 0.0 else "+ ") + body)
		if terms.is_empty():
			return "0"
		var text: String = " ".join(terms)
		return ("-" + text.substr(2)) if text.begins_with("- ") else text.substr(2)
	var plain: String = formula
	var simple: RegEx = RegEx.create_from_string("[(](-?[0-9.]+|x)[)]")
	var before: String = ""
	while before != plain:
		before = plain
		plain = simple.sub(plain, "$1", true)
	return plain.replace("*", "·").replace("+-", "- ").replace("+", " + ")


## Coefficients (power order) when the formula is a polynomial of degree ≤ 5,
## found exactly from six samples and checked at others; empty otherwise.
func _polynomial_fit(parser: MathFormula) -> Array[float]:
	var size: int = 6
	var rows: Array[Array] = []
	for index: int in range(size):
		var x: float = float(index) - 2.5
		var y: float = parser.evaluate(x)
		if not is_finite(y):
			return []
		var row: Array = []
		for power: int in range(size):
			row.append(pow(x, power))
		row.append(y)
		rows.append(row)
	for column: int in range(size): # Gauss–Jordan elimination.
		var pivot: int = column
		for row: int in range(column + 1, size):
			if absf(float(rows[row][column])) > absf(float(rows[pivot][column])):
				pivot = row
		var swap: Array = rows[column]
		rows[column] = rows[pivot]
		rows[pivot] = swap
		var lead: float = rows[column][column]
		for k: int in range(size + 1):
			rows[column][k] = float(rows[column][k]) / lead
		for row: int in range(size):
			if row != column:
				var factor: float = rows[row][column]
				for k: int in range(size + 1):
					rows[row][k] = float(rows[row][k]) - factor * float(rows[column][k])
	var coefficients: Array[float] = []
	for power: int in range(size):
		coefficients.append(float(rows[power][size]))
	for check: int in range(20):
		var x: float = -6.13 + check * 0.71
		var expected: float = parser.evaluate(x)
		var got: float = 0.0
		for power: int in range(size):
			got += coefficients[power] * pow(x, power)
		if not is_finite(expected) or absf(got - expected) > 0.0001 * maxf(1.0, absf(expected)):
			return []
	return coefficients


# ==========================================
# R2 devices (2026-10-20, user decision on docs/device_review.md): the tangent
# bridge replaces the derivative device, the area lift the integral device and
# the range bridge, the extremum switch is new.
# Layout: "tangents" [{id, origin, x_max, formula, reach (Graph x where the
# bridge ends, default x_max)}]: a solid map curve; F held while standing on
# it previews the tangent at that point, released it becomes a solid bridge
# from there to "reach" (F + ↓ takes it away). "area_lifts" [{id, origin,
# x_max, formula, range, handles, lift (Rect2 at rest), per_unit (px one unit
# of area lifts)}]: the curve is a picture, the two range handles pick
# [low, high] and the lift rises by ∫ f dx over it while something stands on
# it; with "target" (an area) and "door" (Rect2) the area is matched
# against the target (±AREA_MATCH): a match opens the door and stops the lift
# at the target's height (T1-F). "extremum_switches" [{id, dial | point (edit point id), x}]: a plate on
# that Graph at x, on only while the Graph is flat there (f′ = 0: a top or a
# bottom) and something stands on it; gates may need its id.
# ==========================================

const TANGENT_COLOR: Color = Color("8a4fbf")
const TANGENT_SNAP: float = 0.25 # Where you stand, in quarter units (readable numbers).
const AREA_COLOR: Color = Color("3f7fbf")
const LIFT_SPEED: float = 140.0 # px/s
const AREA_MATCH: float = 0.1 # T1-F: |area − target| within this opens the area door.
var _quiet_area: bool = false # Set while a flag restore puts the ranges back.
const FLAT_SLOPE: float = 0.01 # |f′| below this is a top or a bottom (a dial step away is not: review R2-2).


func _add_tangent(data: Dictionary) -> void:
	var id: String = data["id"]
	var origin: Vector2 = data["origin"]
	var x_max: float = float(data["x_max"])
	var reach: float = maxf(float(data.get("reach", x_max)), x_max)
	var curve: GraphPlatform = _map_graph(origin, x_max, String(data["formula"]), TANGENT_COLOR)
	var bridge: GraphPlatform = _new_graph(origin, reach, Color("b06fd6"))
	bridge.clip_y_min = _grid_y_min({"origin": origin})
	bridge.clip_y_max = _grid_y_max({"origin": origin})
	tangents[id] = {"curve": curve, "bridge": bridge, "preview": _map_preview(origin, reach, TANGENT_COLOR), "formula": String(data["formula"]),
		"shown": String(data.get("shown", _readable(String(data["formula"])))), "reach": reach, "x0": NAN, "label": _formula_label()}
	_show_tangent(id)


## A wide label above the highest point of the whole Graph (R2 devices: the
## player stands on these curves, so the text goes clear of them).
func _place_over(label: RichTextLabel, graph: GraphPlatform, bbcode: String, gap: float) -> void:
	label.text = bbcode
	label.size = Vector2(560, 30)
	var top: float = INF
	var u: float = graph.get_effective_x_min()
	while u <= graph.get_effective_x_max():
		var at: Vector2 = _graph_local(graph, u)
		if at.is_finite():
			top = minf(top, at.y)
		u += 0.1
	label.position = graph.position + Vector2(graph.get_effective_x_min() * RULES.PIXELS_PER_UNIT, (top if is_finite(top) else 0.0) - gap)


func _slope_at(graph: GraphPlatform, u: float) -> float:
	var h: float = 0.001
	return (graph.calculate_y(u + h) - graph.calculate_y(u - h)) / (2.0 * h)


## The tangent line of the curve at Graph x0 (exact numbers); "" where undefined.
func _tangent_formula(id: String, x0: float) -> String:
	var curve: GraphPlatform = tangents[id]["curve"]
	var y0: float = curve.calculate_y(x0)
	var m: float = _slope_at(curve, x0)
	if not is_finite(y0) or not is_finite(m):
		return ""
	return "(%s)*(x-(%s))+(%s)" % [_exact(m), _exact(x0), _exact(y0)]


## Graph x (snapped) under the player standing on that curve, NAN otherwise.
func _tangent_spot(id: String) -> float:
	var curve: GraphPlatform = tangents[id]["curve"]
	if player == null or gravity_dir != Vector2.DOWN or not player.is_on_floor():
		return NAN
	var u: float = (player.position.x - curve.position.x) / RULES.PIXELS_PER_UNIT
	if u < curve.get_effective_x_min() or u > curve.get_effective_x_max():
		return NAN
	var at: Vector2 = _graph_local(curve, u)
	if not at.is_finite() or absf(curve.position.y + at.y - (player.position.y + 15.0)) > 30.0: # Feet on the curve (a slope lifts the center a little).
		return NAN
	var on_curve: bool = false
	for index: int in range(player.get_slide_collision_count()): # The curve under the feet, not a bridge over it (review R2-2).
		on_curve = on_curve or player.get_slide_collision(index).get_collider() == curve.collision_body
	if not on_curve:
		return NAN
	return clampf(snappedf(u, TANGENT_SNAP), curve.get_effective_x_min(), curve.get_effective_x_max())


## The curve's formula, and where the bridge was made from.
func _show_tangent(id: String) -> void:
	var device: Dictionary = tangents[id]
	var text: String = "접선 다리 · y = " + String(device["shown"])
	var x0: float = device["x0"]
	if is_finite(x0):
		text += "  ·  x₀ = %s, 기울기 %s" % [_paint(_shown(x0), COEF_COLOR), _paint(_shown(_slope_at(device["curve"], x0)), COEF_COLOR)]
	_place_over(device["label"], device["curve"], text, 110.0)


func _preview_tangent(id: String) -> void:
	var device: Dictionary = tangents[id]
	var preview: GraphPlatform = device["preview"]
	var x0: float = adjusting["x0"]
	var label: RichTextLabel = device["label"]
	if bool(adjusting.get("clear", false)):
		preview.hide()
		_place_over(label, device["curve"], "접선 다리 · [color=%s]지우기[/color]" % COEF_COLOR, 110.0)
		return
	var formula: String = _tangent_formula(id, x0)
	if formula.is_empty() or x0 >= float(device["reach"]) - 0.01 or not preview.try_set_formula(formula) or not preview.set_domain(true, x0, float(device["reach"])):
		preview.hide()
		return
	preview.build_graph()
	preview.set_preview_mode()
	preview.graph_label.hide()
	_dash(preview, true)
	var lines: Array[Line2D] = [preview.graph_line]
	lines.append_array(preview.extra_lines)
	for line: Line2D in lines:
		line.default_color = Color(TANGENT_COLOR, 0.9)
	preview.show()
	_place_over(label, device["curve"], "접선  x₀ = %s · 기울기 %s" % [_paint(_shown(x0), COEF_COLOR), _paint(_shown(_slope_at(device["curve"], x0)), COEF_COLOR)], 110.0)


## F + ↓ while held: release takes the bridge away instead.
func _step_tangent() -> void:
	if Input.is_physical_key_pressed(KEY_DOWN) and not bool(adjusting.get("clear", false)):
		adjusting["clear"] = true
		_preview_tangent(String(adjusting["id"]))
		get_node("/root/GameAudio").play_sound(&"ui")


## The bridge from Graph x0 on (NAN = no bridge).
func _set_tangent(id: String, x0: float) -> void:
	var device: Dictionary = tangents[id]
	var bridge: GraphPlatform = device["bridge"]
	device["x0"] = NAN
	bridge.deactivate_collision()
	bridge.hide()
	if is_finite(x0) and x0 < float(device["reach"]) - 0.01:
		var formula: String = _tangent_formula(id, x0)
		if not formula.is_empty() and bridge.try_set_formula(formula) and bridge.set_domain(true, x0, float(device["reach"])):
			bridge.confirm_graph()
			bridge.activate_collision()
			bridge.graph_label.hide()
			bridge.show()
			device["x0"] = x0
	(device["preview"] as GraphPlatform).hide()
	_show_tangent(id)


func _add_area_lift(data: Dictionary) -> void:
	var id: String = data["id"]
	var origin: Vector2 = data["origin"]
	var x_max: float = float(data["x_max"])
	var formula: String = String(data["formula"])
	var whole: GraphPlatform = _new_graph(origin, x_max, Color(AREA_COLOR, 0.35)) # The whole curve, faint.
	var graph: GraphPlatform = _new_graph(origin, x_max, AREA_COLOR) # The chosen part (a picture: no collision).
	for curve: GraphPlatform in [whole, graph]:
		curve.clip_y_min = _grid_y_min({"origin": origin})
		curve.clip_y_max = _grid_y_max({"origin": origin})
		if not curve.try_set_formula(formula):
			push_warning("Area lift %s: the formula does not parse" % id)
		if curve == graph:
			curve.confirm_graph() # Full colour (an unconfirmed Graph is drawn faint); collision stays off (review R2-2).
		curve.graph_label.hide()
		curve.show()
	var axis: Line2D = Line2D.new()
	axis.points = PackedVector2Array([origin, origin + Vector2(x_max * RULES.PIXELS_PER_UNIT, 0)])
	axis.width = 2.0
	axis.default_color = Color(NAVY, 0.5)
	world.add_child(axis)
	var shade: Polygon2D = Polygon2D.new()
	shade.color = Color(AREA_COLOR, 0.28)
	world.add_child(shade)
	var bars: Array[Line2D] = []
	for end: int in range(2):
		var bar: Line2D = Line2D.new()
		bar.width = 6.0
		bar.default_color = NAVY
		world.add_child(bar)
		bars.append(bar)
	var rect: Rect2 = data["lift"]
	var body: AnimatableBody2D = AnimatableBody2D.new()
	body.name = "AreaLift_" + id
	body.position = rect.get_center()
	body.sync_to_physics = true
	body.collision_mask = 0
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	var face: ColorRect = ColorRect.new()
	face.position = -rect.size * 0.5
	face.size = rect.size
	face.color = AREA_COLOR
	face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	face.self_modulate.a = 0.0 # T3-F6: pixel lift picture (33 x 7, about 3x) instead of the plain bar.
	body.add_child(face)
	body.add_child(ART.sprite("area_lift", rect.size.x))
	var sensor: Area2D = Area2D.new()
	sensor.collision_layer = 0
	sensor.collision_mask = 2 | OBJECT_LAYER
	var top: CollisionShape2D = CollisionShape2D.new()
	var strip: RectangleShape2D = RectangleShape2D.new()
	strip.size = Vector2(rect.size.x - 8.0, 16.0)
	top.shape = strip
	top.position = Vector2(0, -rect.size.y * 0.5 - 8.0)
	sensor.add_child(top)
	body.add_child(sensor)
	var tag: RichTextLabel = _rich_label(15)
	tag.position = Vector2(-120, rect.size.y * 0.5 + 4.0)
	tag.size = Vector2(240, 26)
	tag.text = "[center]넓이 승강기[/center]"
	body.add_child(tag)
	world.add_child(body)
	ranges[id] = {"graph": graph, "low": 0.0, "high": x_max, "x_max": x_max, "bars": bars, "lift": true}
	lifts[id] = {"body": body, "sensor": sensor, "rest": rect.get_center().y, "per_unit": float(data.get("per_unit", RULES.PIXELS_PER_UNIT)),
		"shade": shade, "label": _formula_label(), "whole": whole, "area": 0.0, "shown": String(data.get("shown", _readable(formula))),
		"target": float(data.get("target", NAN)), "matched": false, "door": _add_area_door(data.get("door", Rect2()))}
	var span: Vector2 = data.get("range", Vector2(0, x_max))
	_set_range(id, span.x, span.y)
	var handles: Array = data.get("handles", [])
	for end: int in range(mini(handles.size(), 2)):
		_add_range_handle(id, end, handles[end])


## T1-F (user 2026-10-20): the door an area lift with a "target" opens: a steel
## door with a padlock (new pixel art) that blocks until the area matches.
func _add_area_door(rect: Rect2) -> Dictionary:
	if rect.size == Vector2.ZERO:
		return {}
	var body: StaticBody2D = StaticBody2D.new()
	body.name = "AreaDoor"
	body.position = rect.get_center()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	body.add_child(shape)
	var locked: Sprite2D = ART.sprite("area_door_locked", rect.size.x)
	var open: Sprite2D = ART.sprite("area_door_open", rect.size.x)
	open.hide()
	body.add_child(locked)
	body.add_child(open)
	world.add_child(body)
	return {"shape": shape, "locked": locked, "open": open}


## ∫ f dx over [low, high] (Simpson, 64 steps); NAN where f is undefined.
func _area_under(graph: GraphPlatform, low: float, high: float) -> float:
	var steps: int = 64
	var h: float = (high - low) / steps
	var total: float = 0.0
	for index: int in range(steps + 1):
		var y: float = graph.calculate_y(low + h * index)
		if not is_finite(y):
			return NAN
		total += y * (1.0 if index == 0 or index == steps else (4.0 if index % 2 == 1 else 2.0))
	return total * h / 3.0


## The shaded area and its number follow the handles.
func _refresh_area(id: String) -> void:
	var data: Dictionary = ranges[id]
	var lift: Dictionary = lifts[id]
	var graph: GraphPlatform = data["graph"]
	var low: float = data["low"]
	var high: float = data["high"]
	var area: float = _area_under(graph, low, high)
	lift["area"] = area if is_finite(area) else 0.0
	var points: PackedVector2Array = PackedVector2Array([graph.position + graph.math_to_local(low, 0.0)])
	var u: float = low
	while u <= high + 0.001:
		var at: Vector2 = _graph_local(graph, minf(u, high))
		if at.is_finite():
			points.append(graph.position + at)
		u += 0.1
	points.append(graph.position + graph.math_to_local(high, 0.0))
	(lift["shade"] as Polygon2D).polygon = points
	var rise: float = maxf(float(lift["area"]), 0.0) * float(lift["per_unit"]) / RULES.PIXELS_PER_UNIT
	var target: float = lift["target"]
	if is_nan(target):
		_place_over(lift["label"], lift["whole"], "y = %s  ·  넓이 %s → 승강기 %s칸" % [String(lift["shown"]), _paint(_shown(float(lift["area"])), COEF_COLOR), _shown(rise)], 60.0)
		return
	# T1-F: the target is on screen; only a match (±AREA_MATCH) opens the door.
	var matched: bool = absf(float(lift["area"]) - target) <= AREA_MATCH
	if matched and not bool(lift["matched"]) and is_inside_tree() and not _quiet_area:
		get_node("/root/GameAudio").play_sound(&"door_open")
	lift["matched"] = matched
	var door: Dictionary = lift["door"]
	if not door.is_empty():
		(door["shape"] as CollisionShape2D).set_deferred("disabled", matched)
		(door["locked"] as Sprite2D).visible = not matched
		(door["open"] as Sprite2D).visible = matched
	_place_over(lift["label"], lift["whole"], "y = %s  ·  넓이 %s  /  목표 넓이 %s  ·  %s" % [String(lift["shown"]), _paint(_shown(float(lift["area"])), COEF_COLOR), _shown(target),
		"[color=#247b72]문 열림[/color]" if matched else "문 잠김"], 60.0)


## A lift rises by the area while a body stands on it, and comes back down.
func _step_lifts(delta: float) -> void:
	for id: String in lifts:
		var lift: Dictionary = lifts[id]
		var on: bool = false
		for body: Node2D in (lift["sensor"] as Area2D).get_overlapping_bodies():
			on = on or body is CharacterBody2D or body is RigidBody2D
		var area: float = float(lift["target"]) if bool(lift["matched"]) else maxf(float(lift["area"]), 0.0) # A match stops right at the sill (T1-F).
		var target: float = float(lift["rest"]) - (area * float(lift["per_unit"]) if on else 0.0)
		var body: AnimatableBody2D = lift["body"]
		body.position.y = move_toward(body.position.y, target, LIFT_SPEED * delta)


func _add_extremum(data: Dictionary) -> void:
	var id: String = data["id"]
	var mark: Node2D = Node2D.new()
	mark.name = "Extremum_" + id
	var plate: Polygon2D = Polygon2D.new()
	plate.polygon = PackedVector2Array([Vector2(-24, -9), Vector2(24, -9), Vector2(24, 0), Vector2(-24, 0)])
	ART.outline_teeth(plate, true)
	mark.add_child(plate)
	var tag: Label = Label.new()
	tag.position = Vector2(-90, -74) # Above a box resting on it.
	tag.size = Vector2(180, 24)
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_font_size_override("font_size", 15)
	tag.add_theme_color_override("font_color", NAVY)
	mark.add_child(tag)
	world.add_child(mark)
	extremums[id] = {"dial": String(data.get("dial", "")), "point": String(data.get("point", "")), "x": float(data["x"]), "mark": mark, "plate": plate,
		"tag": tag, "on": false, "flat": false}
	_step_extremums()


func _extremum_graph(id: String) -> GraphPlatform:
	var entry: Dictionary = extremums[id]
	if dials.has(String(entry["dial"])):
		return dials[String(entry["dial"])]["graph"]
	var graph: GraphPlatform = edit_graphs.get(String(entry["point"]))
	return graph if graph != null and graph.visible and graph.confirmed else null


## Follows its Graph: flat there = armed (yellow), stood on as well = on (green).
func _step_extremums() -> void:
	for id: String in extremums:
		var entry: Dictionary = extremums[id]
		var graph: GraphPlatform = _extremum_graph(id)
		var x: float = entry["x"]
		var at: Vector2 = _graph_local(graph, x) if graph != null else Vector2.INF
		var mark: Node2D = entry["mark"]
		mark.visible = at.is_finite()
		var flat: bool = false
		var on: bool = false
		if at.is_finite():
			var slope: float = _slope_at(graph, x)
			flat = is_finite(slope) and absf(slope) < FLAT_SLOPE
			mark.position = graph.position + at
			mark.rotation = -atan(slope) if is_finite(slope) else 0.0
			(entry["tag"] as Label).rotation = -mark.rotation # The words stay level.
			var bodies: Array[Node2D] = []
			if player != null:
				bodies.append(player)
			if clone != null:
				bodies.append(clone)
			for body: RigidBody2D in boxes + balls:
				if body != carried:
					bodies.append(body)
			for body: Node2D in bodies:
				var half: float = 15.0 if body is CharacterBody2D else (BALL_RADIUS if body in balls else BOX_SIZE * 0.5)
				var above: float = mark.position.y - body.position.y
				on = on or (flat and absf(body.position.x - mark.position.x) < 26.0 and above > 0.0 and above < half + 14.0)
		(entry["plate"] as Polygon2D).color = Color("2f9e5b") if on else (Color("edc76b") if flat else Color("9aa0a6"))
		(entry["tag"] as Label).text = "극값 스위치" if flat else "극값 스위치 · 꼭대기·골짜기에서만"
		entry["flat"] = flat
		if on != bool(entry["on"]):
			entry["on"] = on
			_cue(&"plate_press" if on else &"plate_release")


# ==========================================
# SA4c: cannon and linked doors
# Layout: "cannons" [{id, position (floor)}], "cannon_targets" [{id, position}]
# (a gate may need a target id: open once it is hit), "portals" [{id, position
# (floor), pair, dir (exit direction)}].
# ==========================================

func _add_cannon(data: Dictionary) -> void:
	var id: String = data["id"]
	var base: Vector2 = data["position"]
	var spot: Area2D = _small_area(base + Vector2(0, -30)) # T2-D4: F here (at the cannon, no pencil) picks the function.
	var lever: Area2D = _small_area(base + Vector2(70, -30))
	_icon_line(lever, [Vector2(-16, 30), Vector2(16, 30)], 6.0, NAVY)
	var stick: Node2D = Node2D.new()
	stick.name = "Stick"
	stick.position = Vector2(0, 26)
	_icon_line(stick, [Vector2.ZERO, Vector2(0, -40)], 3.0, NAVY)
	var knob: Polygon2D = Polygon2D.new()
	var ring: PackedVector2Array = PackedVector2Array()
	for step: int in range(16):
		ring.append(Vector2(0, -44) + Vector2.from_angle(TAU * step / 16.0) * 7.0)
	knob.polygon = ring
	knob.color = CORAL
	stick.add_child(knob)
	lever.add_child(stick)
	var pivot: Vector2 = base + Vector2(0, -30)
	var stand: Polygon2D = Polygon2D.new()
	stand.polygon = PackedVector2Array([Vector2(-22, 0), Vector2(22, 0), Vector2(10, -30), Vector2(-10, -30)])
	stand.position = base
	stand.color = Color("c4895a") # Wood stand (UI-5).
	stand.self_modulate.a = 0.0 # Pixel stand (UI-6).
	stand.add_child(ART.sprite("cannon_stand", 48, Vector2(0, -18)))
	world.add_child(stand)
	var barrel: Node2D = Node2D.new()
	barrel.position = pivot
	var tube: Polygon2D = Polygon2D.new()
	tube.polygon = PackedVector2Array([Vector2(-4, -10), Vector2(42, -7), Vector2(42, 7), Vector2(-4, 10)])
	tube.self_modulate.a = 0.0 # Pixel barrel below (UI-6), turning with the barrel node.
	tube.add_child(ART.sprite("cannon_barrel", 48, Vector2(20, 0)))
	tube.color = Color("21384f")
	barrel.add_child(tube)
	world.add_child(barrel)
	var path: Line2D = Line2D.new()
	path.width = 4.0
	path.default_color = Color(CANNON_BLUE, 0.5)
	world.add_child(path)
	var label: Label = Label.new()
	label.position = base + Vector2(-90, -96)
	label.size = Vector2(180, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", NAVY)
	world.add_child(label)
	cannons[id] = {"spot": spot, "lever": lever, "barrel": barrel, "pivot": pivot, "path": path, "label": label,
		"fn": String(data.get("fn", "")), "angle": float(data.get("angle", 0.0))}
	_show_cannon(id)


func _small_area(at: Vector2) -> Area2D:
	var area: Area2D = Area2D.new()
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(56, 60)
	shape.shape = box
	area.add_child(shape)
	world.add_child(area)
	return area


## Barrel, lever tilt, label and the blue path (cut by terrain and Graphs).
func _show_cannon(id: String) -> void:
	var cannon: Dictionary = cannons[id]
	var angle: float = cannon["angle"]
	(cannon["barrel"] as Node2D).rotation = -deg_to_rad(angle)
	((cannon["lever"] as Area2D).get_node("Stick") as Node2D).rotation = -deg_to_rad(angle - 90.0)
	var text: String = "대포"
	for entry: Array in ADV_RULES.CANNON_FUNCTIONS:
		if entry[1] == cannon["fn"]:
			text += " · y = %s" % entry[0]
	(cannon["label"] as Label).text = text
	(cannon["path"] as Line2D).points = _cannon_path(id)


## y = f(x), x ≥ 0 from the muzzle, turned to the cannon angle, 600 px long at
## most, ending where it meets terrain or a Graph (layer 1) or leaves the zone.
func _cannon_path(id: String, fn: String = "") -> PackedVector2Array:
	var cannon: Dictionary = cannons[id]
	var points: PackedVector2Array = PackedVector2Array()
	var formula: MathFormula = MathFormula.new()
	if fn.is_empty():
		fn = cannon["fn"] # T3-F7: a preview passes the focused function instead.
	if fn.is_empty() or not formula.compile(fn):
		return points
	var turn: float = -deg_to_rad(float(cannon["angle"]))
	var muzzle: Vector2 = (cannon["pivot"] as Vector2) + Vector2.from_angle(turn) * 46.0
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	var bounds: Rect2 = Rect2(Vector2.ZERO, zone_size)
	var length: float = 0.0
	var previous: Vector2 = Vector2.ZERO
	var x: float = 0.0
	points.append(muzzle)
	while x < 60.0 and length < ADV_RULES.CANNON_RANGE_PX:
		x += 0.05
		var y: float = formula.evaluate(x)
		if not is_finite(y):
			break
		var local: Vector2 = Vector2(x, -y) * RULES.PIXELS_PER_UNIT
		length += local.distance_to(previous)
		previous = local
		var point: Vector2 = muzzle + local.rotated(turn)
		if not bounds.has_point(point):
			break
		var hit: Dictionary = space.intersect_ray(PhysicsRayQueryParameters2D.create(points[points.size() - 1], point, 1))
		if not hit.is_empty():
			points.append(hit["position"])
			break
		points.append(point)
	return points


## Shift + ← → while standing on a cannon lever: Shift + → turns clockwise.
func _turn_cannons(delta: float, axis: float) -> bool:
	if cannons.is_empty() or not kb.held("aim") or not editing_point.is_empty():
		return false
	for id: String in cannons:
		if (cannons[id]["lever"] as Area2D).overlaps_body(player) and not String(cannons[id]["fn"]).is_empty():
			if axis != 0.0:
				cannons[id]["angle"] = fposmod(float(cannons[id]["angle"]) - signf(axis) * ADV_RULES.CANNON_TURN_SPEED * delta, 360.0)
				_show_cannon(id)
			return true
	return false


func _fire(id: String) -> void:
	_show_cannon(id) # The path as it is now (a Graph or gate may have appeared since).
	var points: PackedVector2Array = (cannons[id]["path"] as Line2D).points
	if points.size() < 2:
		return
	var node: Polygon2D = Polygon2D.new()
	var ring: PackedVector2Array = PackedVector2Array()
	for step: int in range(12):
		ring.append(Vector2.from_angle(TAU * step / 12.0) * 8.0)
	node.polygon = ring
	node.color = Color("2e3a4a")
	node.position = points[0]
	world.add_child(node)
	shots.append({"points": points, "travelled": 0.0, "node": node})
	get_node("/root/GameAudio").play_sound(&"cannon")


## A shot runs along its path; within TARGET_RADIUS of a target it lights it.
func _step_shots(delta: float) -> void:
	for index: int in range(shots.size() - 1, -1, -1):
		var shot: Dictionary = shots[index]
		var before: Vector2 = (shot["node"] as Node2D).position
		shot["travelled"] = float(shot["travelled"]) + SHOT_SPEED * delta
		var at: Vector2 = _along(shot["points"], float(shot["travelled"]))
		var done: bool = float(shot["travelled"]) >= _length(shot["points"])
		# Anything solid that appears in flight stops the shot (Codex review SA4c).
		var hit: Dictionary = world.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(before, at, 1))
		if not hit.is_empty():
			at = hit["position"]
			done = true
		(shot["node"] as Node2D).position = at
		for id: String in targets:
			if not bool(targets[id]["on"]) and _shot_reaches(before, at, targets[id]["position"]):
				_set_target(id, true)
				get_node("/root/GameAudio").play_sound(&"ready")
				done = true
		if done:
			(shot["node"] as Node2D).queue_free()
			shots.remove_at(index)


## The shot's step passes within TARGET_RADIUS of the target and the target's
## center is not behind anything solid seen from where the step began (Codex
## review SA4c: a shot stopped by a wall just in front never lights it).
func _shot_reaches(from: Vector2, to: Vector2, target: Vector2) -> bool:
	if Geometry2D.get_closest_point_to_segment(target, from, to).distance_to(target) > TARGET_RADIUS:
		return false
	return world.get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, target, 1)).is_empty()


func _clear_shots() -> void:
	for shot: Dictionary in shots:
		(shot["node"] as Node2D).queue_free()
	shots.clear()


func _length(points: PackedVector2Array) -> float:
	var total: float = 0.0
	for index: int in range(1, points.size()):
		total += points[index - 1].distance_to(points[index])
	return total


func _along(points: PackedVector2Array, distance: float) -> Vector2:
	for index: int in range(1, points.size()):
		var step: float = points[index - 1].distance_to(points[index])
		if distance <= step:
			return points[index - 1].lerp(points[index], distance / maxf(step, 0.001))
		distance -= step
	return points[points.size() - 1]


func _add_target(data: Dictionary) -> void:
	var at: Vector2 = data["position"]
	var ring: Node2D = Node2D.new()
	ring.position = at
	for radius: float in [TARGET_RADIUS, TARGET_RADIUS * 0.55]:
		var disc: Polygon2D = Polygon2D.new()
		var points: PackedVector2Array = PackedVector2Array()
		for step: int in range(20):
			points.append(Vector2.from_angle(TAU * step / 20.0) * radius)
		disc.polygon = points
		ART.outline_teeth(disc, true) # Navy rim (UI-6).
		ring.add_child(disc)
	world.add_child(ring)
	targets[String(data["id"])] = {"position": at, "ring": ring, "on": false}
	_set_target(String(data["id"]), false)


func _set_target(id: String, on: bool) -> void:
	targets[id]["on"] = on
	var ring: Node2D = targets[id]["ring"]
	(ring.get_child(0) as Polygon2D).color = Color("2f9e5b") if on else Color("b8473a")
	(ring.get_child(1) as Polygon2D).color = Color("fff3df")


# ------------------------------------------ cannon function window

func _build_cannon_window() -> void:
	cannon_window = PanelContainer.new()
	cannon_window.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	cannon_window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cannon_window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cannon_window.offset_bottom = -16
	var margin: MarginContainer = MarginContainer.new() # The theme panel pads it (UI redesign 2026-10-17).
	cannon_window.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	margin.add_child(box)
	var head: HBoxContainer = HBoxContainer.new()
	head.add_theme_constant_override("separation", 12)
	box.add_child(head)
	head.add_child(UI.icon_rect("pencil", 32))
	var title: Label = Label.new()
	title.text = "대포 함수 · 누르면 바로 확정 (← → Enter, ESC 취소)"
	title.add_theme_font_size_override("font_size", 24)
	head.add_child(title)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	for entry: Array in ADV_RULES.CANNON_FUNCTIONS:
		var button: Button = Button.new()
		button.text = "y = " + String(entry[0])
		button.custom_minimum_size = Vector2(120, 60)
		button.add_theme_font_size_override("font_size", 22)
		var formula: String = entry[1]
		button.pressed.connect(func() -> void: choose_cannon_function(formula))
		button.focus_entered.connect(_preview_cannon.bind(formula))
		button.mouse_entered.connect(button.grab_focus) # The pointed one is the one Enter confirms (and previews).
		row.add_child(button)
	cannon_window.hide()
	add_child(cannon_window)


func open_cannon(id: String) -> void:
	if not editing_point.is_empty():
		return
	_cancel_device()
	adjusting.clear()
	ride.clear()
	editing_point = "cannon/" + id # Freezes the editor like a pencil (no grid).
	cannon_editing = id
	cannon_window.show()
	key_guide.hide()
	var row: Node = cannon_window.find_child("Row", true, false)
	var focus: int = 0 # The cannon's current function, else the first one.
	for index: int in range(ADV_RULES.CANNON_FUNCTIONS.size()):
		if ADV_RULES.CANNON_FUNCTIONS[index][1] == cannons[id]["fn"]:
			focus = index
	(row.get_child(focus) as Button).grab_focus()
	_preview_cannon(ADV_RULES.CANNON_FUNCTIONS[focus][1]) # Also when that button kept its focus.


## T3-F7 (user 2026-10-22): the picked function's path as a dotted line from
## the cannon at its current angle, cut like the real one.
func _preview_cannon(formula: String) -> void:
	if cannon_editing.is_empty():
		return
	if _cannon_preview == null or not is_instance_valid(_cannon_preview):
		_dash_tex()
		_cannon_preview = Line2D.new()
		_cannon_preview.width = 4.0
		_cannon_preview.default_color = Color(CANNON_BLUE, 0.85)
		_cannon_preview.texture = _dash_texture
		_cannon_preview.texture_mode = Line2D.LINE_TEXTURE_TILE
		_cannon_preview.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		world.add_child(_cannon_preview)
	_cannon_preview.points = _cannon_path(cannon_editing, formula)
	_cannon_preview.visible = _cannon_preview.points.size() > 1


func choose_cannon_function(formula: String) -> void:
	if cannon_editing.is_empty():
		return
	cannons[cannon_editing]["fn"] = formula
	_show_cannon(cannon_editing)
	get_node("/root/GameAudio").play_sound(&"ui")
	_close_edit()


# ------------------------------------------ linked doors

func _add_portal(data: Dictionary) -> void:
	var id: String = data["id"]
	var area: Area2D = Area2D.new()
	area.name = "Portal_" + id
	area.position = (data["position"] as Vector2) + Vector2(0, -45)
	area.collision_layer = 0
	area.collision_mask = 2 | OBJECT_LAYER
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(60, 90)
	shape.shape = box
	area.add_child(shape)
	var frame: ColorRect = ColorRect.new()
	frame.position = Vector2(-34, -49)
	frame.size = Vector2(68, 94)
	frame.color = NAVY
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(frame)
	var panel: ColorRect = ColorRect.new()
	panel.position = Vector2(-28, -43)
	panel.size = Vector2(56, 88)
	panel.color = Color("8e6bd6")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(panel)
	frame.hide() # Pixel linked door (UI-5); the arrow stays on top.
	panel.hide()
	area.add_child(ART.sprite("door_portal", 64, Vector2(0, -2)))
	var dir: Vector2 = (data.get("dir", Vector2.RIGHT) as Vector2).normalized()
	var arrow: Polygon2D = Polygon2D.new() # Which way one comes out of this door.
	arrow.polygon = PackedVector2Array([dir * 18.0, dir.orthogonal() * 9.0 - dir * 6.0, -dir.orthogonal() * 9.0 - dir * 6.0])
	arrow.color = Color("fff3df")
	area.add_child(arrow)
	var label: Label = Label.new()
	label.text = "연결 문 " + id
	label.position = Vector2(-60, -82)
	label.size = Vector2(120, 26)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", NAVY)
	area.add_child(label)
	world.add_child(area)
	portals[id] = {"area": area, "pair": String(data["pair"]), "dir": dir}


## Out of the pair door, facing its way, at least walking speed; a few steps
## further out when the spot in front is blocked, not at all when all are.
func _enter_portal(id: String, body: Node2D) -> bool:
	var exit: Dictionary = portals[String(portals[id]["pair"])]
	var dir: Vector2 = exit["dir"]
	var half: float = 15.0 if body == player else (BALL_RADIUS if body in balls else BOX_SIZE * 0.5)
	var center: Vector2 = (exit["area"] as Area2D).position
	var reach: float = (30.0 if absf(dir.x) > 0.5 else 45.0) + half + 4.0
	if absf(dir.x) > 0.5:
		center.y += 45.0 - half - 0.5 # Out on the floor in front of the door, not at mid-door.
	var spot: Vector2 = Vector2.INF
	for extra: float in [0.0, 20.0, 40.0]:
		var test: Vector2 = center + dir * (reach + extra)
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2.ONE * (half * 2.0 - 2.0)
		query.shape = square
		query.transform = Transform2D(0.0, test)
		query.collision_mask = 1 # Terrain only: a box or ball there is moved on below.
		if world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			spot = test
			break
	if not spot.is_finite() or not _clear_exit(spot, half, dir, body):
		return false # The way out is blocked: stay.
	var velocity: Vector2 = (body as CharacterBody2D).velocity if body == player else (body as RigidBody2D).linear_velocity
	var speed: float = maxf(velocity.length(), PORTAL_MIN_SPEED)
	portal_cooldown[body] = PORTAL_COOLDOWN_TICKS
	if body == player:
		ride.clear()
		player.position = spot
		player.velocity = dir * speed
		_flight_vx = player.velocity.x # Kept until landing (the walk would overwrite it).
		player.set("snapshot_grounded", false)
		player.set("_restored_contact", true)
	else:
		_place_body(body as RigidBody2D, spot, dir * speed)
		_sync_top(body as RigidBody2D)
	get_node("/root/GameAudio").play_sound(&"teleport")
	return true


## A box or ball resting where the body comes out (one sent through first,
## user report 2026-10-14) is moved further out the door's way; false when it
## cannot be, so the door then refuses instead of overlapping them.
func _clear_exit(spot: Vector2, half: float, dir: Vector2, coming: Node2D) -> bool:
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	for body: RigidBody2D in boxes + balls:
		if body == coming or body == carried or _is_parked(body):
			continue
		var other: float = BALL_RADIUS if body in balls else BOX_SIZE * 0.5
		var gap: Vector2 = (body.position - spot).abs()
		if gap.x >= half + other or gap.y >= half + other:
			continue # Not in the way.
		var moved: Vector2 = spot + dir * (half + other + 6.0)
		if absf(dir.x) > 0.5:
			moved.y = body.position.y # Slide it along the floor.
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2.ONE * (other * 2.0 - 2.0)
		query.shape = square
		query.transform = Transform2D(0.0, moved)
		query.collision_mask = 1 | OBJECT_LAYER
		query.exclude = [body.get_rid()]
		if not space.intersect_shape(query, 1).is_empty():
			return false
		_place_body(body, moved, Vector2.ZERO)
		_sync_top(body)
	return true


## Boxes and balls go through a linked door by touching it (the player uses
## F, so not while holding something: user decision 2026-10-14).
func _step_portal_objects() -> void:
	# R5-3: rebuilt instead of erased, so a body freed while cooling down (a
	# removed clone) drops out without a typed-key lookup on a freed object.
	var kept: Dictionary[Node2D, int] = {}
	for key: Variant in portal_cooldown.keys():
		if is_instance_valid(key) and int(portal_cooldown[key]) > 1:
			kept[key as Node2D] = int(portal_cooldown[key]) - 1
	portal_cooldown = kept
	if portals.is_empty():
		return
	for body: RigidBody2D in boxes + balls:
		if body == carried or _is_parked(body) or portal_cooldown.has(body):
			continue
		for id: String in portals:
			if (portals[id]["area"] as Area2D).overlaps_body(body):
				_enter_portal(id, body)
				break


# ==========================================
# SA5: clone
# Layout: "clone_devices" [{button (floor point under a wall button),
# machine (floor point of the clone machine)}].
# ==========================================

func _add_clone_device(data: Dictionary) -> void:
	var button: Area2D = Area2D.new()
	button.name = "CloneButton%d" % clone_devices.size()
	button.position = data["button"]
	button.collision_layer = 0
	button.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(60, 60)
	shape.shape = box
	shape.position = Vector2(0, -30)
	button.add_child(shape)
	_icon_line(button, [Vector2(0, 0), Vector2(0, -32)], 6.0, Color("3c4650")) # A post when no wall is behind it.
	var plate: ColorRect = ColorRect.new() # The wall plate with a round button.
	plate.position = Vector2(-14, -66)
	plate.size = Vector2(28, 36)
	plate.color = Color("3c4650")
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(plate)
	var knob: Polygon2D = Polygon2D.new()
	var ring: PackedVector2Array = PackedVector2Array()
	for step: int in range(16):
		ring.append(Vector2(0, -48) + Vector2.from_angle(TAU * step / 16.0) * 8.0)
	knob.polygon = ring
	knob.color = CORAL
	button.add_child(knob)
	plate.hide() # Pixel button (UI-6); the post line stays under its post.
	knob.hide()
	button.add_child(ART.sprite("clone_button", 48, Vector2(0, -36)))
	world.add_child(button)
	var machine: Vector2 = data["machine"]
	var booth: Node2D = Node2D.new() # The clone machine: an open booth.
	booth.position = machine
	for rect: Rect2 in [Rect2(-30, -76, 8, 76), Rect2(22, -76, 8, 76), Rect2(-34, -84, 68, 10)]:
		var part: ColorRect = ColorRect.new()
		part.position = rect.position
		part.size = rect.size
		part.color = NAVY
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.hide() # Pixel booth below (UI-6).
		booth.add_child(part)
	var shimmer: AnimatedSprite2D = ART.animated("clone_booth", 3, 56, 5.0) # Shimmering booth (UI-7).
	shimmer.position = Vector2(0, -42)
	booth.add_child(shimmer)
	var glow: ColorRect = ColorRect.new()
	glow.name = "Glow"
	glow.position = Vector2(-17.5, -70) # Inside the pixel booth.
	glow.size = Vector2(35, 70)
	glow.color = Color(CLONE_TINT, 0.35)
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	booth.add_child(glow)
	var label: Label = Label.new()
	label.text = "분신 장치"
	label.position = Vector2(-60, -112)
	label.size = Vector2(120, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", NAVY)
	booth.add_child(label)
	world.add_child(booth)
	clone_devices.append({"button": button, "machine": machine, "booth": booth})


## F at the button: the clone pops out of the machine with a hop (one clone).
func _make_clone(device: Dictionary) -> void:
	if clone != null:
		return
	var at: Vector2 = (device["machine"] as Vector2) + Vector2(0, -16)
	clone = _new_body(at, "Clone")
	_tint(clone, true)
	clone.velocity = Vector2(0, -CLONE_POP_UP)
	if absf(at.x - player.position.x) < 31.0 and absf(at.y - player.position.y) < 31.0:
		_clone_passing = true # You stood in the machine: pass through until apart.
		clone.add_collision_exception_with(player)
		player.add_collision_exception_with(clone)
	_sync_body_masks.call_deferred() # After coop_player's own deferred mask from _ready.
	# A stacked pair works like two multiplayer players (user video 2026-10-14):
	# the body underneath walks or jumps out from under the one on its head
	# instead of being stuck under it (its speed piling up and flinging later).
	player.set("stack_partner", clone)
	clone.set("stack_partner", player)
	var visual: Node2D = clone.get("visual")
	visual.scale = Vector2(0.6, 1.4) # Popping out.
	visual.create_tween().tween_property(visual, "scale", Vector2.ONE, 0.25)
	var glow: ColorRect = (device["booth"] as Node2D).get_node("Glow")
	glow.modulate = Color(2.5, 2.5, 2.5)
	glow.create_tween().tween_property(glow, "modulate", Color.WHITE, 0.4)
	get_node("/root/GameAudio").play_sound(&"clone_spawn")


## The resting body keeps physics (it just has no input).
func _step_clone(delta: float) -> void:
	if clone == null:
		return
	clone.set("edit_frozen", false)
	clone.call("simulate", delta, 0.0, false, false)
	if _clone_passing and (absf(clone.position.x - player.position.x) >= 31.0 or absf(clone.position.y - player.position.y) >= 31.0):
		_clone_passing = false # Apart now: solid to each other.
		clone.remove_collision_exception_with(player)
		player.remove_collision_exception_with(clone)


func _tint(body: CharacterBody2D, resting: bool) -> void:
	(body.get("visual") as CanvasItem).modulate = CLONE_TINT if resting else Color.WHITE


## C: control the other body. A held box is put down and a held ball let go
## first; a held device preview is dropped (user decision 2026-10-14).
func swap_bodies() -> void:
	if clone == null or not editing_point.is_empty() or menu.visible or back_dialog.visible or cleared:
		return
	if carried in balls:
		_let_go_ball(0.0) # A held ball is set down like a box (2026-10-18).
	elif carried != null:
		_drop_box()
	_cancel_device()
	adjusting.clear()
	ride.clear()
	_flight_vx = 0.0
	_hop_landing = false
	_release_left_graph()
	player.set("edit_frozen", false)
	var resting: CharacterBody2D = player
	player = clone
	clone = resting
	_tint(player, false)
	_tint(clone, true)
	camera.position = _camera_target()
	camera.reset_smoothing()
	get_node("/root/GameAudio").play_sound(&"teleport")


func _remove_clone() -> void:
	if clone != null:
		_cue(&"clone_pop")
		clone.queue_free()
	clone = null
	_clone_passing = false
	if player != null:
		player.set("stack_partner", null)
		_tint(player, false)
		_body_masks(false)


## Deferred from _make_clone: decided when it runs, so a flag return in the
## same frame (clone already gone) leaves the single body's mask alone (Codex
## review SA5).
func _sync_body_masks() -> void:
	_body_masks(clone != null)


## Bodies stand on each other only while there are two (see _new_body).
func _body_masks(two: bool) -> void:
	var mask: int = 1 | TOP_LAYER | (2 if two else 0)
	for body: CharacterBody2D in [player, clone]:
		if body != null:
			body.set("player_mask", mask)
			body.collision_mask = mask


## The resting body falls out, lands on spikes or touches a live wire.
func _clone_died() -> bool:
	if clone == null or clone.call("collision_pending"):
		return false
	if _fell_out(clone.position.y, 0.0):
		return true
	for trap: Area2D in trap_areas:
		if trap.overlaps_body(clone):
			return true
	if _on_spikes(clone):
		return true
	var ids: Array = wires.keys()
	for hit: Dictionary in _wire_hits(clone.position, 15.0, false):
		var hit_piece: Vector2i = _hit_piece(hit)
		if hit_piece.y >= 0:
			var live: Array[bool] = wires[ids[hit_piece.x]]["live"]
			if hit_piece.y < live.size() and live[hit_piece.y]:
				return true
	return false
