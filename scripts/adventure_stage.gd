extends Control
## Multiplayer Adventure checkpoint zone (B4: Stage 1 = 1-1 ~ 1-3), entered
## straight into PLAY without an EDIT phase. Real terrain, one edit point, a
## void or spike trap under the Graph region and a door (exit in x-3).
## Movement reuses the Co-op Host-authority / prediction / interpolation loop.
## The Host alone decides deaths (fall / trap Area) and door entries.

const OBJECT_RULES: GDScript = preload("res://scripts/object_rules.gd") # Shared numbers (2026-10-18).
const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const PLAYER: PackedScene = preload("res://scenes/coop_player.tscn")
const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S17).
const ART: GDScript = preload("res://scripts/adventure_art.gd") # World pictures (UI-5).
const GRAPH: PackedScene = preload("res://scenes/graph_platform.tscn")
const EDIT_WINDOW: GDScript = preload("res://scripts/adventure_edit_window.gd")
const GRAPH_COLOR: Color = Color("3b5b7a")
const SPAWN_GAP: float = 40.0 # Same start spot, side by side (no overlap).
const PUSH_SPEED: float = 150.0 # A side push moves the other at 60% walk speed.
# W2-0 devices (docs/multi_adventure_world2.md): levers, plates, gates.
const LEVER_OFF: Color = Color("8a6238")
const LEVER_ON: Color = Color("2f9e5b")
const PLATE_OFF: Color = Color("edc76b")
const PLATE_ON: Color = Color("f2a33a")
const PLATE_HEIGHT: float = 8.0
const CONTACT_SLACK: float = 30.0 # Host lever/device contact margin for Client latency.
const EDIT_VIEW_MARGIN: float = 5.0 * RULES.PIXELS_PER_UNIT # T4-E5: shown on each side of an edited grid.
var levers: Dictionary[String, Dictionary] = {} # id -> {area, handle}
var plates: Dictionary[String, Dictionary] = {} # id -> {area, top}
var gates: Array[Dictionary] = [] # {rect, shape, visual, needs, any}
var lever_hint: Label
# W3-0 linked doors: id -> {center, pair, dir}. A door is a 60×90 box on the
# floor point given in the layout; judged by position (not an Area), so the
# Host, the prediction and its replay see the same.
const PORTAL_SIZE: Vector2 = Vector2(60, 90)
const PORTAL_MIN_SPEED: float = OBJECT_RULES.PORTAL_MIN_SPEED
const BODY_HALF: float = 15.0
var portals: Dictionary[String, Dictionary] = {}
var _door_request: bool = false # Our F inside a door, sent with the next input.
# W2-1 circuits: roles, towers, wires, spike Graphs.
const WIRE_LAYER: int = 32 # Electric Graphs: found by queries only, solid to nothing.
const ROLE_COLORS: Dictionary[String, Color] = {"simple": Color("3b5b7a"), "electric": Color("e0a81c"), "wind": Color("6fb7d8")}
const WIRE_OFF: Color = Color("a89c74")
const TERMINAL_REACH: float = 0.25 # A wire this close (units) to a terminal connects it.
const GRAPH_WIDTH: float = 6.0
const SPIKE_COLOR: Color = Color("b8473a")
const SPIKE_HALF_FOOT: float = 10.0 # 5 px inside the 15 px body edge: the T1-A grace already.
var towers: Dictionary[String, Dictionary] = {} # id -> {terminal, source, powered, ring, off_when, on_when}
var wires: Dictionary[String, Dictionary] = {} # Graph id -> {pieces, shape_piece, live}
var fixed_wires: Dictionary[String, GraphPlatform] = {} # Map wires (no pencil).
var point_kinds: Dictionary[String, String] = {} # Edit point id -> "normal" / "spike"
var spike_spans: Dictionary[String, Array] = {} # Spike point -> [Vector2(from, to)] in Graph x
var spike_marks: Dictionary[String, Node2D] = {}
var _shown_graphs: Dictionary[String, String] = {} # Point -> "role|formula" on screen
var edit_role: String = "simple" # Chosen in our own edit window (Ctrl+Q / Ctrl+W).
var role_chips: HBoxContainer
# W2-2 machine devices: dials, repairs, A/B Graphs.
const GHOST_LAYER: int = 64 # Dotted A/B Graphs: found by queries only.
const DIAL_COLOR: Color = Color("c77d2e")
const REPAIR_COLOR: Color = Color("4f8a8b")
const FUNC_COLOR: String = "#2a8f8f" # The function a repair device changes.
const COEF_COLOR: String = "#d2691e" # A coefficient a dial or repair device changes.
const REPAIR_NAMES: Dictionary[String, String] = {"sqrt": "√", "x2": "x²", "x3": "x³"}
const DEVICE_STEP: float = 0.5
const HOLD_REPEAT_DELAY: int = 18 # A held arrow repeats after 0.3 s ...
const HOLD_REPEAT_EVERY: int = 6 # ... every 0.1 s.
var dials: Dictionary[String, Dictionary] = {}
var repairs: Dictionary[String, Dictionary] = {}
var phases: Array[Dictionary] = [] # {graph, group, lever}
var _hold: Dictionary = {} # Our own F hold: {id, state, held, held_v, deaths}
var _dash_texture: ImageTexture
# W2-3b generator boss.
var boss_kind: String = "" # "castle" (3-3) or "generator" (6-3)
var shield_ring: Line2D
var orb_node: Node2D
var orb_shadow: Line2D
var _orb_hidden: String = "" # The orb attack this view saw a shield stop.
var restore_spots: Dictionary[String, Vector2] = {} # 6-3: broken wire -> floor point under its tower
var restore_hints: Dictionary[String, Label] = {}
var key_guide: PanelContainer
var _guide_since: int = 0 # R3-3: msec the zone started (the guide folds a few seconds later).
@export var zone_id: String = "1-1"
# Edit points (B2): pencil Area, hint, confirmed Graph, partner preview, grid.
var edit_points: Dictionary[String, Area2D] = {}
var edit_hints: Dictionary[String, Label] = {}
var edit_graphs: Dictionary[String, GraphPlatform] = {}
var edit_previews: Dictionary[String, GraphPlatform] = {}
var edit_grids: Dictionary[String, Node2D] = {}
## T4-E3: each edit grid's x range (world px, left and right edge).
var edit_spans: Dictionary[String, Vector2] = {}
var _focus_point: String = "" # The graph point the edit view frames (T4-E5); empty = whole zone.
var edit_window: PanelContainer
var edit_banner: Label
var _overview: bool = false
var transport: Node
var owner_slot: int = 0
var world: Node2D
var camera: Camera2D
var view: SubViewportContainer
var players: Dictionary[int, CharacterBody2D] = {}
var spawn_position: Vector2 = Vector2.ZERO
# D2 (2026-10-18): mid-zone flags. Both bodies must touch one; a joint death
# then restarts both there, the drawn Graphs kept and boxes, balls and levers
# put back as they were when it was reached.
var flag_points: Array[Vector2] = []
var flag_arts: Array[Sprite2D] = []
var _flag_touched: Dictionary = {} # flag index -> {slot: true}
var _flag_snapshot: Dictionary = {} # Host: objects and levers when the last flag lit.
var _shown_flag: int = -2
var display_names: Dictionary[int, String] = {}
var name_labels: Dictionary[int, Label] = {}
var zone_label: Label
var menu: PanelContainer
var menu_resume: Button
var settings_panel: Control # Settings from the play menu (user request 2026-10-17); the menu stays open under it.
var menu_leave: Button
# B4: door / traps (real Areas the Host checks), presentation labels.
var door_area: Area2D
var door_final: bool = false
var trap_areas: Array[Area2D] = []
var title_label: Label
var status_label: Label
var clear_panel: PanelContainer
var _title_tween: Tween
var dev_badge: Label
var menu_dev: CheckButton
var _seen_deaths: int = 0
var _quiet_until: int = -1 # msec: no device cues before the spawn (-1) or just after it.
var _heard: Dictionary = {} # Last device states the cues compared against.
var _death_pending: bool = false
var _death_reason: String = ""
var _pending_respawns: Dictionary[int, Dictionary] = {}
const ENTRY_SECONDS: float = 0.5
const OUTSIDE_COLOR: Color = Color("a9a091")
# B6a: zone width per layout, spears (3-1) and cannons (3-2).
var zone_size: Vector2 = RULES.ZONE_SIZE
# Stage 3 is a little darker (user decision 2026-10-09).
var world_color: Color = PALETTE.WORLD
var ground_color: Color = Color("c9b79c")
var margin_fill: ColorRect
var window_boss: Node2D # 3-2 window: the boss drifting outside (presentation).
var _window_center: Vector2 = Vector2.ZERO
var _window_swing: Vector2 = Vector2.ZERO
var fixed_view: bool = false # One fixed screen, no follow camera (U31).
var spears: Array[Dictionary] = [] # {x, height, phase, node}
const SPEAR_PERIOD: int = 300 # About 5 s at 60 ticks/s (user decision 2026-10-09).
const SPEAR_WARN: int = 40 # Peek and shake before the thrust.
const SPEAR_RISE: int = 6
const SPEAR_HOLD: int = 60
const SPEAR_FALL: int = 20
const LAUNCHER_SIZE: Vector2 = Vector2(40, 28) # T1-E: the solid launcher block.
const SPEAR_WIDTH: float = 20.0 # = one pit spike: the head is the same triangle.
const SPEAR_GAP: float = 20.0 # Spears of a group sit side by side, like the spikes.
var _spear_slots: Array[float] = [] # Pit spike centers taken by spears.
var cannons: Dictionary[int, Dictionary] = {} # id -> nodes and pivots
var cannon_edit_areas: Dictionary[String, Area2D] = {} # cannon point id -> its spot (F at the cannon, T2-D4)
var cannon_window: PanelContainer
var back_dialog: PanelContainer # T3-A1: "both back to the last flag?" (Backspace).
var _cannon_preview: Line2D # T3-F7: dotted path of the focused function (local only).
var door_lock_note: Label # 3-2: why the door stays shut.
var door_needs: PackedStringArray = PackedStringArray() # W2-3a: switches (towers…) that must all be on.
var _cannons_dirty: bool = false
const CANNON_BLUE: Color = Color("2f7cff")
# B5: arrows and defense (U21, U30). Arrows follow the shared Host-tick
# timetable on both peers (I11); only the Host decides blocks and hits.
const DEFENSE: GDScript = preload("res://scripts/adventure_defense.gd")
const ARROW_LENGTH: float = 30.0
var launchers: Array[Dictionary] = [] # {position, direction, period, offset, speed, node}
var arrows: Dictionary[int, Dictionary] = {} # id -> {position, direction, speed, node}
var _arrows_gone: Dictionary[int, bool] = {} # Removed ids are never respawned on a resync.
var _arrow_tick: int = 0
var arrow_blocks: int = 0 # Shield blocks seen in this zone (feedback/tests).
var defend_masks: Dictionary[int, int] = {1: 0, 2: 0}
var shields: Dictionary[int, Node2D] = {}
var _defend_order: Array[int] = [] # Held defense keys, oldest first.
const BOSS: GDScript = preload("res://scripts/adventure_boss.gd")
const DOWNED_TINT: Color = Color(0.55, 0.55, 0.6)
var boss: Node2D # 3-3 only (B6b).
var _shake_left: float = 0.0 # S2 screen shake (camera offset only, each screen on its own).
var _shake_total: float = 0.0
var _shake_power: float = 0.0
var boss_paths: Dictionary[int, PackedVector2Array] = {} # 3-2 cannon paths, start → far end
var boss_path_lines: Dictionary[int, Line2D] = {}
var boss_muzzles: Dictionary[int, Node2D] = {}
var boss_wave: Line2D
var boss_hud: HBoxContainer
var boss_hp_cells: Array[ColorRect] = []
var boss_keys: Dictionary[int, Control] = {}
var boss_choice: PanelContainer
var boss_choice_buttons: HBoxContainer
var boss_choice_note: Label
var _shot_lines: Dictionary[String, Line2D] = {}
var _shot_reached: Dictionary[String, int] = {} # Host: next path index to judge
var _boss_tick: int = 0
var _boss_seen_hp: int = BOSS.HP
var _boss_seen_state: String = ""
var _boss_on_path: Dictionary[int, bool] = {}
var _boss_seen_phase2: int = 0
var _boss_seen_hits: Array[int] = [0, 0]
var _boss_attack_key: String = ""
var _show_keys: bool = false # H: the Q~R letters around our player (off by default).
var menu_jump: VBoxContainer # Developer mode: zone jump (Host).
const STEP_HEIGHT: float = 5.0 # Walk-up ledge (0.1 unit), user decision 2026-10-08.
@onready var kb: Node = get_node("/root/KeyBindings") # Key settings (user request 2026-10-17).


func _ready() -> void:
	kb.use_mode("multi_adventure")
	# Presentation reads the bodies' drawn offsets after they settle this frame
	# (their own _process), so attached drawings match (W2-4).
	process_priority = 1
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin_fill = ColorRect.new() # Outside the zone when zoomed out.
	margin_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin_fill.color = OUTSIDE_COLOR # Clearly not play space (user 2026-10-08).
	margin_fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin_fill)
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
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = roundi(RULES.ZONE_SIZE.x)
	camera.limit_bottom = roundi(RULES.VIEW_BOTTOM)
	viewport.add_child(camera)
	_build_zone()
	_build_hud()
	_build_edit_ui()
	_build_cannon_window()
	_build_menu()
	_build_back_dialog()
	resized.connect(_fit_camera)
	_fit_camera()
	var stage: int = int(zone_id.get_slice("-", 0))
	var audio: Node = get_node("/root/GameAudio")
	audio.request_music(audio.adventure_track(RULES.world_of(stage), RULES.is_boss_stage(stage) and zone_id.ends_with("-3")))


## Real StaticBody2D terrain (layer 1, the Player mask), never coordinate checks.
func _build_zone() -> void:
	var layout: Dictionary = RULES.zone_layout(zone_id)
	assert(not layout.is_empty(), "Adventure zone layout must exist")
	zone_size = layout.get("size", RULES.ZONE_SIZE)
	fixed_view = layout.get("fixed", false)
	if layout.get("dark", false):
		world_color = Color("cfc7d4")
		ground_color = Color("9f9384")
		margin_fill.color = Color("8a8294")
	camera.limit_right = roundi(zone_size.x)
	if fixed_view:
		# _apply_overview places a fixed zone below the HUD; limits would pull it up
		# until the first edit lifted them (T4-E5 review).
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
	var wall: float = layout["wall"]
	spawn_position = layout["spawn"]
	flag_points.clear()
	flag_arts.clear()
	_flag_touched.clear()
	_flag_snapshot.clear()
	_shown_flag = -2
	for at: Vector2 in layout.get("flags", []):
		flag_points.append(at)
	var background: ColorRect = ColorRect.new()
	background.size = Vector2(zone_size.x, RULES.VIEW_BOTTOM)
	background.color = world_color
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(background)
	if layout.has("window"):
		_add_window(layout["window"])
	if layout.get("boss", false):
		boss_kind = String(layout["boss"]) if layout["boss"] is String and layout["boss"] in ["generator", "gatekeeper"] else "castle"
		if boss_kind == "castle":
			_add_castle()
	for rect: Rect2 in layout.get("voids", []):
		_add_void(rect)
	var index: int = 0
	for rect: Rect2 in layout["solids"]:
		if rect.end.y >= RULES.ZONE_SIZE.y:
			rect.size.y += RULES.VIEW_BOTTOM - RULES.ZONE_SIZE.y # Ground reaches the shown bottom.
		_add_solid("Ground%d" % index, rect, ground_color)
		index += 1
	# Side walls take the outside color: no dark frame at the zone edges when
	# the whole zone is shown (user report 2026-10-08).
	_add_solid("LeftWall", Rect2(-wall, -RULES.ZONE_SIZE.y, wall, RULES.ZONE_SIZE.y * 2.0), Color(0, 0, 0, 0))
	_add_solid("RightWall", Rect2(zone_size.x, -RULES.ZONE_SIZE.y, wall, RULES.ZONE_SIZE.y * 2.0), Color(0, 0, 0, 0)) # Invisible: no seam lines.
	for group: Dictionary in layout.get("spears", []):
		for slot: int in range(int(group["count"])):
			_spear_slots.append(float(group["x"]) + slot * SPEAR_GAP)
	for group: Dictionary in layout.get("spears", []):
		_add_spears(group) # Behind the pit base: a retracted shaft stays hidden.
	for rect: Rect2 in layout.get("traps", []):
		_add_trap(rect)
	_add_door(layout["door"])
	_build_flags()
	for point: Dictionary in layout.get("edit_points", []):
		_add_edit_point(point)
	for data: Dictionary in layout.get("towers", []):
		_add_tower(data)
	for data: Dictionary in layout.get("fixed_wires", []):
		_add_fixed_wire(data)
	for data: Dictionary in layout.get("levers", []):
		_add_lever(data)
	for data: Dictionary in layout.get("portals", []):
		_add_portal(data)
	_box_homes.assign(layout.get("boxes", [])) # Built in bind_transport: the Host's are rigid bodies.
	_bomb_homes.assign(layout.get("bombs", []))
	for data: Dictionary in layout.get("bomb_launchers", []):
		_add_launcher_pad(data)
	for data: Dictionary in layout.get("bomb_targets", []):
		_add_bomb_target(data)
	for data: Dictionary in layout.get("bomb_doors", []):
		_add_bomb_door(data)
	_ball_homes.assign(layout.get("balls", []))
	for data: Dictionary in layout.get("clone_devices", []):
		_add_clone_device(data)
	for data: Dictionary in layout.get("plates", []):
		_add_plate(data)
	for data: Dictionary in layout.get("gates", []):
		_add_gate(data)
	for data: Dictionary in layout.get("dials", []):
		_add_dial(data)
	for data: Dictionary in layout.get("repairs", []):
		_add_repair(data)
	for data: Dictionary in layout.get("phase_graphs", []):
		_add_phase(data)
	if not levers.is_empty() or not dials.is_empty() or not repairs.is_empty() or not portals.is_empty() or not clone_devices.is_empty() or not (layout.get("boxes", []) as Array).is_empty() or not (layout.get("bombs", []) as Array).is_empty() or not (layout.get("balls", []) as Array).is_empty():
		lever_hint = Label.new() # Text only, like the single-player F hints.
		lever_hint.text = "F  레버"
		lever_hint.size = Vector2(360, 28)
		lever_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lever_hint.add_theme_font_size_override("font_size", 20) # UI list 5: no text under 20.
		lever_hint.add_theme_color_override("font_color", Color("21384f"))
		lever_hint.modulate.a = 0.75
		lever_hint.z_index = 20 # In front of the players and objects (user report 2026-10-18).
		lever_hint.add_theme_color_override("font_outline_color", Color("fdf3e1"))
		lever_hint.add_theme_constant_override("outline_size", 6)
		lever_hint.hide()
		world.add_child(lever_hint)
	for launcher: Dictionary in layout.get("launchers", []):
		_add_launcher(launcher, layout)
	for cannon: Dictionary in layout.get("cannons", []):
		_add_cannon(cannon)
	door_needs = PackedStringArray(layout.get("door_needs", []))
	if not cannons.is_empty() or not door_needs.is_empty():
		door_lock_note = Label.new()
		door_lock_note.text = String(layout.get("door_note", "대포 3대의 경로를 모두 정해야 열립니다"))
		door_lock_note.position = Vector2(-340, -132)
		door_lock_note.size = Vector2(380, 32) # Right edge kept at x = 40 with the plate padding.
		door_lock_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		door_lock_note.add_theme_font_size_override("font_size", 18)
		door_lock_note.add_theme_color_override("font_color", Color("21384f"))
		# Cream plate: Navy text alone vanished on the dark castle (user report 2026-10-11).
		var plate: StyleBoxFlat = StyleBoxFlat.new()
		plate.bg_color = Color(1.0, 0.953, 0.875, 0.94)
		plate.border_color = Color("21384f")
		plate.set_border_width_all(1)
		plate.set_corner_radius_all(6)
		plate.content_margin_left = 10.0
		plate.content_margin_right = 10.0
		plate.content_margin_top = 3.0
		plate.content_margin_bottom = 3.0
		door_lock_note.add_theme_stylebox_override("normal", plate)
		door_lock_note.hide()
		door_area.add_child(door_lock_note)
	if layout.get("boss", false):
		_add_boss()


## 3-1 spears: a row thrusting up from the spike pit like spears, on the
## shared Host-tick timetable (both peers draw the same; the Host judges).
func _add_spears(group: Dictionary) -> void:
	for index: int in range(int(group["count"])):
		var x: float = float(group["x"]) + index * SPEAR_GAP
		var node: Node2D = Node2D.new()
		node.position = Vector2(x, 680.0) # Pit strip center line (spike bases).
		# R4-13C: spear.png is a 16 x 48 set (head 16, shaft 16 tiled, butt 16),
		# drawn SPEAR_WIDTH wide: the head fills the old 20 x 20 triangle.
		var picture: Texture2D = load(ART.DIR + "spear.png") as Texture2D
		var art: float = SPEAR_WIDTH / 16.0
		var shaft: NinePatchRect = NinePatchRect.new() # Tiles the shaft rows (review R1).
		shaft.texture = picture
		shaft.region_rect = Rect2(0, 16, 16, 16)
		shaft.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
		shaft.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		shaft.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shaft.scale = Vector2.ONE * art
		shaft.name = "Shaft"
		node.add_child(shaft)
		var head: Node2D = Node2D.new() # Origin = the head's base, as the old triangle.
		var tip: Sprite2D = Sprite2D.new()
		tip.texture = picture
		tip.region_enabled = true
		tip.region_rect = Rect2(0, 0, 16, 16)
		tip.centered = false
		tip.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		tip.scale = Vector2.ONE * art
		tip.position = Vector2(-SPEAR_WIDTH * 0.5, -SPEAR_WIDTH)
		head.add_child(tip)
		head.name = "Head"
		node.add_child(head)
		world.add_child(node)
		spears.append({"x": x, "height": float(group["height"]), "phase": int(group["phase"]), "node": node, "top": 660.0})


## 0 (down) .. 1 (fully out), with a small shaking peek before the thrust.
func _spear_extension(tick: int, phase: int) -> float:
	var t: int = posmod(tick - phase, SPEAR_PERIOD)
	if t < SPEAR_WARN:
		return 0.12 + 0.05 * sin(t * 1.3)
	t -= SPEAR_WARN
	if t < SPEAR_RISE:
		return float(t) / SPEAR_RISE
	t -= SPEAR_RISE
	if t < SPEAR_HOLD:
		return 1.0
	t -= SPEAR_HOLD
	if t < SPEAR_FALL:
		return 1.0 - float(t) / SPEAR_FALL
	return 0.0


func _step_spears(tick: int) -> void:
	for spear: Dictionary in spears:
		# Retracted, the head is a pit spike (tip at 660); out, the tip reaches
		# Graph y = height above the floor (640) and a shaft follows it.
		var reach: float = 20.0 + float(spear["height"]) * RULES.PIXELS_PER_UNIT
		var extension: float = _spear_extension(tick, int(spear["phase"]))
		var lift: float = reach * extension
		spear["top"] = 660.0 - lift
		spear["out"] = extension > 0.5 # The warning peek never kills.
		var node: Node2D = spear["node"]
		var head: Node2D = node.get_node("Head") as Node2D
		head.position.y = -lift
		head.rotation = sin(tick * 1.7) * 0.06 if extension > 0.0 and extension < 0.3 else 0.0 # Peek shake.
		var shaft: NinePatchRect = node.get_node("Shaft") as NinePatchRect
		shaft.position = Vector2(-SPEAR_WIDTH * 0.5, -lift)
		shaft.size = Vector2(16.0, (lift + 20.0) * 16.0 / SPEAR_WIDTH)


## Host: a spear out of the pit touching a body kills (developer mode does
## not protect from spikes, user decision 2026-10-09).
func _spear_hits(body: CharacterBody2D) -> bool:
	for spear: Dictionary in spears:
		var top: float = spear["top"]
		if spear.get("out", false) and absf(body.position.x - float(spear["x"])) < DEFENSE.BODY_HALF + SPEAR_WIDTH * 0.5 - DEFENSE.HAZARD_GRACE and body.position.y + DEFENSE.BODY_HALF - DEFENSE.HAZARD_GRACE > top: # T1-A grace
			return true
	return false


## 3-2 cannon: its spot (F at the cannon → button window, T2-D4), a lever (thin
## stick + small knob) turned with Shift+←/→ while standing on it, a barrel and
## its always-shown blue path (U32/U33, user decisions 2026-10-09).
func _add_cannon(data: Dictionary) -> void:
	var id: int = data["id"]
	var base: Vector2 = data["position"]
	var point: String = RULES.cannon_point(zone_id, id)
	# T2-D4 (user 2026-10-20): no pencil; F standing at the cannon (over its
	# bracket) opens the function window through the same edit point.
	var edit_area: Area2D = _cannon_area(base + Vector2(0, -30))
	var hint: Label = Label.new()
	hint.z_index = 20 # Edit-point hint in front of the players (2026-10-18).
	hint.add_theme_color_override("font_outline_color", Color("fdf3e1"))
	hint.add_theme_constant_override("outline_size", 6)
	hint.position = Vector2(-90, -78)
	hint.size = Vector2(180, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20) # UI list 5: no text under 20.
	hint.add_theme_color_override("font_color", Color("21384f"))
	hint.modulate.a = 0.75
	hint.hide()
	edit_area.add_child(hint)
	cannon_edit_areas[point] = edit_area
	edit_hints[point] = hint
	var lever_area: Area2D = _cannon_area(base + Vector2(60, -30))
	var lever_hint: Label = Label.new()
	kb.bind_text(lever_hint, "{aim} + {left}{right} 방향 조절")
	lever_hint.position = Vector2(-110, -96)
	lever_hint.size = Vector2(220, 28)
	lever_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lever_hint.add_theme_font_size_override("font_size", 20) # UI list 5: no text under 20.
	lever_hint.add_theme_color_override("font_color", Color("21384f"))
	lever_hint.modulate.a = 0.75
	lever_hint.hide()
	lever_area.add_child(lever_hint)
	# T2-D6: a low dome base (was two stacked plates that read as a step); same 36 x 15 span.
	var mound: Polygon2D = Polygon2D.new()
	var dome: PackedVector2Array = PackedVector2Array()
	for step: int in range(17):
		dome.append(Vector2(0, 30) + Vector2(cos(PI * step / 16.0) * 18.0, -sin(PI * step / 16.0) * 15.0))
	mound.polygon = dome
	mound.color = Color("21384f")
	lever_area.add_child(mound)
	var stick: Node2D = Node2D.new()
	stick.position = Vector2(0, 15)
	var shaft: Line2D = Line2D.new()
	shaft.points = PackedVector2Array([Vector2.ZERO, Vector2(0, -44)])
	shaft.width = 3.0
	shaft.default_color = Color("21384f")
	stick.add_child(shaft)
	var knob: Polygon2D = Polygon2D.new()
	var circle: PackedVector2Array = PackedVector2Array()
	for step: int in range(16):
		circle.append(Vector2.from_angle(TAU * step / 16.0) * 7.0 + Vector2(0, -48))
	knob.polygon = circle
	knob.color = Color("e2725b")
	stick.add_child(knob)
	lever_area.add_child(stick)
	# Hung under the catwalk: a bracket, a round turret and a banded barrel.
	var pivot: Vector2 = hang_pivot(base)
	var bracket: Polygon2D = Polygon2D.new()
	bracket.polygon = PackedVector2Array([Vector2(-22, 16), Vector2(22, 16), Vector2(8, 34), Vector2(-8, 34)])
	bracket.position = base
	bracket.color = Color("5b4636")
	world.add_child(bracket)
	var barrel: Node2D = Node2D.new()
	barrel.position = pivot
	var tube: Polygon2D = Polygon2D.new()
	tube.polygon = PackedVector2Array([Vector2(-4, -10), Vector2(42, -7), Vector2(42, 7), Vector2(-4, 10)])
	tube.self_modulate.a = 0.0 # Pixel barrel below (UI-6), turning with the barrel node.
	tube.add_child(ART.sprite("cannon_barrel", 48, Vector2(20, 0)))
	tube.color = Color("21384f")
	barrel.add_child(tube)
	for band_x: float in [10.0, 26.0]:
		var band: Polygon2D = Polygon2D.new()
		band.polygon = PackedVector2Array([Vector2(band_x, -9.5), Vector2(band_x + 4, -9), Vector2(band_x + 4, 9), Vector2(band_x, 9.5)])
		band.color = Color("c9a227")
		barrel.add_child(band)
	var mouth: Polygon2D = Polygon2D.new()
	mouth.polygon = PackedVector2Array([Vector2(40, -10), Vector2(46, -10), Vector2(46, 10), Vector2(40, 10)])
	mouth.color = Color("1c232d")
	barrel.add_child(mouth)
	world.add_child(barrel)
	world.add_child(_disc(pivot, 15.0, Color("3a4a5c")))
	var end_mark: Line2D = Line2D.new() # Path end = where the 3-3 laser lands.
	for step: int in range(17):
		end_mark.add_point(Vector2.from_angle(TAU * step / 16.0) * 9.0)
	end_mark.width = 3.0
	end_mark.default_color = Color(CANNON_BLUE, 0.8)
	end_mark.hide()
	world.add_child(end_mark)
	var path: Line2D = Line2D.new()
	path.width = 4.0
	path.default_color = Color(CANNON_BLUE, 0.5)
	path.hide()
	world.add_child(path)
	var label: Label = Label.new()
	label.position = base + Vector2(-176, 22) # Left of the hanging cannon (the lever tilts right).
	label.size = Vector2(146, 26)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	label.add_theme_font_size_override("font_size", 17)
	label.add_theme_color_override("font_color", Color("21384f"))
	world.add_child(label)
	cannons[id] = {"point": point, "lever": lever_area, "lever_hint": lever_hint, "stick": stick, "barrel": barrel, "pivot": pivot, "path": path, "label": label, "end_mark": end_mark}


func _disc(at: Vector2, radius: float, color: Color) -> Polygon2D:
	var disc: Polygon2D = Polygon2D.new()
	var circle: PackedVector2Array = PackedVector2Array()
	for step: int in range(20):
		circle.append(Vector2.from_angle(TAU * step / 20.0) * radius)
	disc.polygon = circle
	disc.position = at
	disc.color = color
	return disc


## T2-D4: the open cannon window starts on the cannon's current function
## (else the first), so ← → / Enter work at once.
func _focus_cannon_button(point: String) -> void:
	var row: Node = cannon_window.find_child("Row", true, false)
	var focus: int = 0
	for id: int in cannons:
		if String(cannons[id]["point"]) == point:
			var current: String = str(transport.cannon_settings.get(id, {}).get("fn", ""))
			for index: int in range(RULES.CANNON_FUNCTIONS.size()):
				if RULES.CANNON_FUNCTIONS[index][1] == current:
					focus = index
	(row.get_child(focus) as Button).grab_focus()


func _cannon_area(at: Vector2) -> Area2D:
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


## 3-3: the exit opens when the boss falls. 3-2: the door opens only when all
## three cannons have a path (user decision 2026-10-09).
func _door_open() -> bool:
	if boss != null:
		return transport.boss_state.get("state") == "defeated"
	for id: int in cannons:
		if (cannons[id]["path"] as Line2D).points.size() < 2 or str(transport.cannon_settings.get(id, {}).get("fn", "")).is_empty():
			return false
	for id: String in door_needs:
		if not _switch_on(id, transport.device_state["plates"]):
			return false
	if not door_final and RULES.zone_layout("%s-%d" % [zone_id.get_slice("-", 0), int(zone_id.get_slice("-", 1)) + 1]).is_empty():
		return false # The next zone is still being built (W2-3a: 6-3 boss comes in W2-3b).
	return true


## Host-confirmed function + angle: barrel, lever tilt and the blue path.
func _apply_cannons() -> void:
	if transport == null:
		return
	for id: int in cannons:
		var setting: Dictionary = transport.cannon_settings.get(id, {"fn": "", "angle": 0.0})
		var angle: float = float(setting["angle"])
		var parts: Dictionary = cannons[id]
		(parts["barrel"] as Node2D).rotation = -deg_to_rad(angle)
		(parts["stick"] as Node2D).rotation = -deg_to_rad(angle - 90.0) # Leans the way the cannon points.
		var label_text: String = "대포 %d" % id
		for entry: Array in RULES.CANNON_FUNCTIONS:
			if entry[1] == setting["fn"]:
				label_text += " · y=%s" % entry[0]
		var path: Line2D = parts["path"]
		path.points = cannon_path(setting, cannon_muzzle(id))
		if not str(setting["fn"]).is_empty() and path.points.size() < 2:
			label_text += " · 경로 막힘" # Aimed straight out of the screen.
		(parts["label"] as Label).text = label_text
		path.visible = not str(setting["fn"]).is_empty()
		var end_mark: Line2D = parts["end_mark"]
		end_mark.visible = path.visible and path.points.size() > 1
		if end_mark.visible:
			end_mark.position = path.points[path.points.size() - 1]
	if not cannons.is_empty():
		door_area.modulate = Color.WHITE if _door_open() else Color(0.6, 0.6, 0.65) # Locked look.


func cannon_muzzle(id: int) -> Vector2:
	var angle: float = float(transport.cannon_settings.get(id, {"angle": 0.0})["angle"])
	return muzzle_at(cannons[id]["pivot"], angle)


## Barrel tip: 46px from the pivot along the aim.
static func muzzle_at(pivot: Vector2, angle: float) -> Vector2:
	return pivot + Vector2.from_angle(-deg_to_rad(angle)) * 46.0


## The turret hangs 44px below the catwalk top it is mounted on (3-2 layout).
static func hang_pivot(base: Vector2) -> Vector2:
	return base + Vector2(0, 44)


## The cannon curve y = f(x), x ≥ 0 from the muzzle, rotated to the cannon's
## angle, cut at CANNON_RANGE_PX along the curve (U33) and where it reaches
## the floor or leaves the screen (user decision 2026-10-09).
static func cannon_path(setting: Dictionary, muzzle: Vector2) -> PackedVector2Array:
	var points: PackedVector2Array = PackedVector2Array()
	if str(setting["fn"]).is_empty():
		return points
	var formula: MathFormula = MathFormula.new()
	if not formula.compile(setting["fn"]):
		return points
	var turn: float = -deg_to_rad(float(setting["angle"]))
	var length: float = 0.0
	var previous: Vector2 = Vector2.ZERO
	var x: float = 0.0
	points.append(muzzle)
	while x < 60.0 and length < RULES.CANNON_RANGE_PX:
		x += 0.05
		var y: float = formula.evaluate(x)
		if not is_finite(y):
			break
		var local: Vector2 = Vector2(x, -y) * RULES.PIXELS_PER_UNIT
		length += local.distance_to(previous)
		previous = local
		var point: Vector2 = muzzle + local.rotated(turn)
		if not BOSS.PATH_BOUNDS.has_point(point):
			break
		points.append(point)
	return points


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
	title.text = "대포 함수 · ← → 고르기 · Enter 확정 · ESC 취소 (x ≥ 0, 포구에서 시작)"
	title.add_theme_font_size_override("font_size", 24)
	head.add_child(title)
	var row: HBoxContainer = HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	for entry: Array in RULES.CANNON_FUNCTIONS:
		var button: Button = Button.new()
		button.text = "y = " + String(entry[0])
		button.custom_minimum_size = Vector2(120, 60) # Focusable: ← → pick, Enter confirms (T2-D4, as in single play).
		button.add_theme_font_size_override("font_size", 22)
		var formula: String = entry[1]
		button.pressed.connect(func() -> void: transport.request_adventure_edit("confirm", transport.editing_point(owner_slot), formula))
		button.focus_entered.connect(_preview_cannon.bind(formula))
		button.mouse_entered.connect(button.grab_focus) # The pointed one is the one Enter confirms (and previews).
		row.add_child(button)
	var cancel: Button = Button.new()
	cancel.text = "취소"
	cancel.custom_minimum_size = Vector2(150, 56)
	cancel.size_flags_horizontal = Control.SIZE_SHRINK_END
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(func() -> void: transport.request_adventure_edit("cancel", transport.editing_point(owner_slot)))
	box.add_child(cancel)
	cannon_window.hide()
	add_child(cannon_window)


## T3-F7 (user 2026-10-22): the picked function's path as a dotted line from
## the cannon at its current angle, on our screen only (no packet).
func _preview_cannon(formula: String) -> void:
	if not cannon_window.visible:
		return
	if _cannon_preview == null or not is_instance_valid(_cannon_preview):
		_cannon_preview = Line2D.new()
		_cannon_preview.width = 4.0
		_cannon_preview.default_color = Color(CANNON_BLUE, 0.85)
		_cannon_preview.texture = _dash_tex()
		_cannon_preview.texture_mode = Line2D.LINE_TEXTURE_TILE
		_cannon_preview.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		world.add_child(_cannon_preview)
	var point: String = transport.editing_point(owner_slot)
	_cannon_preview.points = PackedVector2Array()
	for id: int in cannons:
		if String(cannons[id]["point"]) == point:
			var angle: float = float(transport.cannon_settings.get(id, {}).get("angle", 0.0))
			_cannon_preview.points = cannon_path({"fn": formula, "angle": angle}, cannon_muzzle(id))
	_cannon_preview.visible = _cannon_preview.points.size() > 1


## Arrow launcher: fixed direction, or aimed at the editor on a pencil.
func _add_launcher(data: Dictionary, layout: Dictionary) -> void:
	var at: Vector2 = data["position"]
	var ceiling: bool = at.y <= 20.0
	var direction: Vector2 = Vector2.ZERO
	for pass_index: int in range(2 if ceiling else 1):
		direction = Vector2.from_angle(-deg_to_rad(float(data.get("angle", 0.0))))
		if data.has("aim"):
			for point: Dictionary in layout["edit_points"]:
				if point["id"] == data["aim"]:
					direction = ((point["position"] as Vector2) + Vector2(0, -DEFENSE.BODY_HALF) - at).normalized()
		if ceiling and pass_index == 0:
			# T4-E4 (user 2026-10-22): hang the block under the ceiling slab
			# (y 0..20) instead of inside it; arrows leave from there.
			var top: float = INF
			for corner: Vector2 in [Vector2(-18, -14), Vector2(22, -14), Vector2(22, 14), Vector2(-18, 14)]:
				top = minf(top, corner.rotated(direction.angle()).y)
			at.y = 20.0 - top
	var node: Node2D = Node2D.new()
	node.position = at
	node.rotation = direction.angle()
	var box: Polygon2D = Polygon2D.new()
	box.polygon = PackedVector2Array([Vector2(-14, -12), Vector2(10, -12), Vector2(18, 0), Vector2(10, 12), Vector2(-14, 12)])
	box.color = Color("21384f")
	box.hide() # Pixel launcher below (UI-5).
	node.add_child(box)
	node.add_child(ART.sprite("launcher", 40, Vector2(2, 0)))
	# T1-E (user 2026-10-20): a solid block (stand on it, bump into it), and a
	# wall-tile mount so it does not float: a ceiling slab behind one at the top
	# edge, a small ledge under one at a side edge. Its own arrows pass both.
	var solid: StaticBody2D = StaticBody2D.new()
	solid.name = "Solid"
	var shape: CollisionShape2D = CollisionShape2D.new()
	var block: RectangleShape2D = RectangleShape2D.new()
	block.size = LAUNCHER_SIZE
	shape.shape = block
	shape.position = Vector2(2, 0) # Under the picture.
	solid.add_child(shape)
	node.add_child(solid)
	world.add_child(node)
	var rids: Array = [solid.get_rid()]
	var mount: Rect2 = Rect2(at.x - 32.0, 0.0, 64.0, 20.0) if ceiling else Rect2(at.x - 20.0, at.y + LAUNCHER_SIZE.y * 0.5, 40.0, 20.0)
	_add_solid("LauncherMount%d" % launchers.size(), mount, ground_color)
	rids.append((world.get_child(-1) as StaticBody2D).get_rid())
	launchers.append({"position": at, "direction": direction, "period": int(data["period"]), "offset": int(data["offset"]), "speed": float(data["speed"]), "node": node, "aimed": data.has("aim"), "rids": rids})


## Every arrow at this Host tick (both peers, same timetable, I11). A position
## is computed from its launch tick, never accumulated, so a Client clock that
## jumps back or forward never moves an arrow twice (Codex review). Terrain and
## confirmed Graphs (layer 1) stop arrows: a Graph can be used as a shield.
func _step_arrows(tick: int) -> void:
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	var bounds: Rect2 = Rect2(-60, -60, zone_size.x + 120, RULES.VIEW_BOTTOM + 120)
	var live: Dictionary[int, bool] = {}
	for index: int in range(launchers.size()):
		var launcher: Dictionary = launchers[index]
		var period: int = launcher["period"]
		var since: int = tick - int(launcher["offset"])
		# Warning flash in the half second before a shot.
		var until: int = posmod(-since, period) if since >= -30 else 999
		(launcher["node"] as Node2D).modulate = Color(1.6, 0.6, 0.5) if until <= 30 else Color.WHITE
		if since < 0:
			continue
		var lifetime: int = ceili((zone_size.x + 400.0) / float(launcher["speed"]) * Engine.physics_ticks_per_second)
		var fired: int = tick - posmod(since, period)
		while fired >= int(launcher["offset"]) and tick - fired <= lifetime:
			var id: int = index * 1000000 + fired
			if not _arrows_gone.has(id):
				live[id] = true
				if not arrows.has(id):
					_spawn_arrow(id, launcher, fired)
			fired -= period
	for entry: Dictionary in (transport.boss_state.get("arrows", []) if boss != null else []):
		var id: int = entry["id"]
		if tick >= int(entry["tick"]) and not _arrows_gone.has(id):
			live[id] = true
			if not arrows.has(id):
				_spawn_arrow(id, {"position": Vector2(entry["origin"][0], entry["origin"][1]), "direction": Vector2(entry["direction"][0], entry["direction"][1]), "speed": BOSS.ARROW_SPEED}, int(entry["tick"]))
	for id: int in arrows.keys():
		if not live.has(id):
			# Not launched yet at this (rewound) tick: drop it, it may come back.
			(arrows[id]["node"] as Node2D).queue_free()
			arrows.erase(id)
			continue
		var arrow: Dictionary = arrows[id]
		var age: int = tick - int(arrow["fired"])
		var origin: Vector2 = arrow["origin"]
		var travel: Vector2 = (arrow["direction"] as Vector2) * float(arrow["speed"]) / float(Engine.physics_ticks_per_second)
		var previous: Vector2 = origin + travel * maxi(age - 1, 0)
		var next: Vector2 = origin + travel * age
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(previous, next, 1)
		var skip: Array[RID] = []
		skip.assign(arrow.get("exclude", [])) # Not its own launcher and mount (T1-E).
		if arrow.get("aimed", false):
			skip.append_array(_graph_rids()) # Shots at the editor are not stopped by Graphs (user decision 2026-10-09).
		query.exclude = skip
		if not bounds.has_point(next) or (age > 0 and not space.intersect_ray(query).is_empty()):
			_remove_arrow(id)
			continue
		if transport.role == "host" and age > 0 and (not boxes.is_empty() or not balls.is_empty()):
			# Single-player rule (user decision 2026-10-18): boxes and balls, a held
			# box too, stop arrows. Host-judged; the Client drops it on the block message.
			var shield_query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(previous, next, OBJECT_LAYER | TOP_LAYER)
			if not space.intersect_ray(shield_query).is_empty():
				_remove_arrow(id)
				transport.publish_arrow_block(id)
				continue
		arrow["previous"] = previous
		arrow["position"] = next
		(arrow["node"] as Node2D).position = next
		if transport.role == "host":
			_judge_arrow(id)
		else:
			_predict_arrow_end(id)


## Client presentation only (user report 2026-10-11): an arrow that reaches a
## shield or a body here disappears at once instead of flying through while the
## Host's result is on its way. Deaths and block counts stay Host-confirmed; the
## arrow is never brought back (common practice: predict the impact cosmetically,
## keep the hit authoritative).
func _predict_arrow_end(id: int) -> void:
	var arrow: Dictionary = arrows[id]
	for slot: int in [1, 2]:
		if not _active(slot):
			continue
		var center: Vector2 = players[slot].position
		if DEFENSE.blocks(defend_masks[slot], center, arrow["previous"], arrow["position"]) or (_alive(slot) and DEFENSE.hits_body(center, arrow["position"])):
			_remove_arrow(id)
			return


func _spawn_arrow(id: int, launcher: Dictionary, fired: int) -> void:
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
	arrows[id] = {"origin": launcher["position"], "fired": fired, "position": launcher["position"], "previous": launcher["position"], "direction": launcher["direction"], "speed": launcher["speed"], "node": node, "aimed": launcher.get("aimed", false), "exclude": launcher.get("rids", [])}


## Developer-mode hit: a short white flash instead of a death.
func _flash_hit(slot: int) -> void:
	var body: CharacterBody2D = players[slot]
	body.modulate = Color(3, 3, 3)
	body.create_tween().tween_property(body, "modulate", DOWNED_TINT if _downed(slot) else Color.WHITE, 0.25)


func _graph_rids() -> Array[RID]:
	var rids: Array[RID] = []
	for graph: GraphPlatform in edit_graphs.values():
		rids.append(graph.collision_body.get_rid())
	return rids


func _remove_arrow(id: int) -> void:
	if arrows.has(id):
		(arrows[id]["node"] as Node2D).queue_free()
		arrows.erase(id)
	_arrows_gone[id] = true


func _clear_arrows() -> void:
	for id: int in arrows.keys():
		_remove_arrow(id)


## Host: a shield arc (any defender's, so a partner close by is covered too)
## stops the arrow first; otherwise touching a body is a joint death (U04).
func _judge_arrow(id: int) -> void:
	var arrow: Dictionary = arrows[id]
	for slot: int in [1, 2]:
		if _active(slot) and DEFENSE.blocks(defend_masks[slot], players[slot].position, arrow["previous"], arrow["position"]):
			_remove_arrow(id)
			arrow_blocks += 1
			transport.publish_arrow_block(id)
			return
	for slot: int in [1, 2]:
		if _alive(slot) and not players[slot].call("collision_pending") and DEFENSE.hits_body(players[slot].position, arrow["position"]):
			_remove_arrow(id)
			if boss != null:
				_boss_hit_player(slot, "arrow")
				return
			if transport.dev_mode:
				_flash_hit(slot) # Developer mode: hits never kill.
				return
			if not _death_pending:
				_death_pending = true
				_death_reason = "arrow"
			return
	for clone: CharacterBody2D in clones.values():
		if not clone.call("collision_pending") and DEFENSE.hits_body(clone.position, arrow["position"]):
			# Single-player rule (user decision 2026-10-18): a clone hit by an arrow
			# is a joint death like any body.
			_remove_arrow(id)
			transport.publish_arrow_block(id) # The Client drops the arrow too.
			if not transport.dev_mode and not _death_pending:
				_death_pending = true
				_death_reason = "clone"
			return


## Local defense keys (U21): held, at most two, none while editing / in a menu.
## Host: a player on a lever holding Shift+←/→ turns that cannon (Shift+→ =
## clockwise). Angles go out at 20 Hz while turning and once when it stops.
func _turn_cannons(delta: float, turns: Dictionary) -> void:
	var turned: bool = false
	for slot: int in [1, 2]:
		if int(turns[slot]) == 0 or not _active(slot) or transport.is_editing(slot):
			continue
		for id: int in cannons:
			if (cannons[id]["lever"] as Area2D).overlaps_body(players[slot]):
				turned = transport.turn_cannon(id, -int(turns[slot]) * RULES.CANNON_TURN_SPEED * delta) or turned
	if turned:
		_cannons_dirty = true
		if transport.player_tick % 3 == 0:
			transport.commit_cannons()
			_cannons_dirty = false
	elif _cannons_dirty:
		transport.commit_cannons()
		_cannons_dirty = false


func _local_defend() -> int:
	if (launchers.is_empty() and boss == null) or menu.visible or back_dialog.visible or transport.is_editing(owner_slot) or not _alive(owner_slot):
		_defend_order.clear()
		return 0
	var pressed: Array[bool] = []
	for key: Key in kb.group_codes("defend", DEFENSE.KEYS.size()):
		pressed.append(Input.is_physical_key_pressed(key) or Input.is_key_pressed(key))
	DEFENSE.update_order(_defend_order, pressed)
	return DEFENSE.mask_from_order(_defend_order)


## Shield arcs (all four, shown per held key) and, for the own player, the
## faint Q~R guide drawn on the play map (U21).
func _new_shield(slot: int) -> Node2D:
	var node: Node2D = Node2D.new()
	for index: int in range(DEFENSE.KEYS.size()):
		var arc: Line2D = Line2D.new()
		var center: float = DEFENSE.sector_center(index)
		for step: int in range(9): # One arc point every SECTOR_WIDTH / 8 degrees.
			var angle: float = deg_to_rad(center - DEFENSE.SECTOR_WIDTH * 0.5 + step * DEFENSE.SECTOR_WIDTH / 8.0)
			arc.add_point(Vector2(cos(angle), -sin(angle)) * DEFENSE.SHIELD_RADIUS)
		arc.width = 6.0
		ART.style_arc(arc, PALETTE.owner_color(slot)) # Navy-rimmed band in the owner colour (UI-6).
		arc.visible = false
		arc.name = "Arc%d" % index
		node.add_child(arc)
		if slot == owner_slot:
			var label: Label = Label.new()
			kb.bind_text(label, "{defend%d}" % (index + 1))
			var at: Vector2 = Vector2(cos(deg_to_rad(center)), -sin(deg_to_rad(center))) * (DEFENSE.SHIELD_RADIUS + 22.0)
			label.position = at - Vector2(10, 12)
			label.size = Vector2(20, 24)
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			label.add_theme_font_size_override("font_size", 16)
			label.add_theme_color_override("font_color", Color("21384f"))
			label.modulate.a = 0.35
			label.name = "Key%d" % index
			node.add_child(label)
	world.add_child(node)
	return node


func _update_shields() -> void:
	for slot: int in shields:
		var node: Node2D = shields[slot]
		node.visible = _active(slot)
		if not node.visible:
			continue
		var body: CharacterBody2D = players[slot]
		node.position = body.position + (body.get("correction_offset") as Vector2) + (body.get("ride_offset") as Vector2)
		var mask: int = defend_masks[slot]
		for index: int in range(DEFENSE.KEYS.size()):
			var held: bool = (mask >> index) & 1 == 1
			(node.get_node("Arc%d" % index) as Line2D).visible = held
			if slot == owner_slot:
				var letter: Label = node.get_node("Key%d" % index) as Label
				letter.visible = _show_keys
				letter.modulate.a = 0.95 if held else 0.35


## 3-2 backdrop: a castle window onto the boss yard, the boss drifting
## outside. Decoration only (no collision, no gameplay effect).
func _add_window(rect: Rect2) -> void:
	var frame: ColorRect = ColorRect.new()
	frame.position = rect.position - Vector2(14, 14)
	frame.size = rect.size + Vector2(28, 20) # T2-D6: thinner bottom edge, bevelled sill below.
	frame.color = Color("3a3346")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(frame)
	var sill: Polygon2D = Polygon2D.new()
	var bottom: float = rect.end.y + 6.0
	sill.polygon = PackedVector2Array([Vector2(rect.position.x - 14, bottom), Vector2(rect.end.x + 14, bottom), Vector2(rect.end.x + 6, bottom + 8), Vector2(rect.position.x - 6, bottom + 8)])
	sill.color = frame.color
	world.add_child(sill)
	var sky: ColorRect = ColorRect.new()
	sky.position = rect.position
	sky.size = rect.size
	sky.color = Color("2b2440")
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(sky)
	var yard: ColorRect = ColorRect.new()
	yard.position = Vector2(rect.position.x, rect.end.y - 46)
	yard.size = Vector2(rect.size.x, 46)
	yard.color = Color("362d4c") # T2-D6: closer to the night sky so it reads as far away.
	yard.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(yard)
	window_boss = make_boss(24.0)
	_window_center = rect.get_center() + Vector2(rect.size.x * 0.15, -20)
	_window_swing = Vector2(rect.size.x * 0.28, rect.size.y * 0.22)
	window_boss.position = _window_center
	world.add_child(window_boss)
	for bar: Array in [[Vector2(rect.position.x + rect.size.x * 0.5, rect.position.y), Vector2(rect.position.x + rect.size.x * 0.5, rect.end.y)], [Vector2(rect.position.x, rect.position.y + rect.size.y * 0.45), Vector2(rect.end.x, rect.position.y + rect.size.y * 0.45)]]:
		var line: Line2D = Line2D.new()
		line.points = PackedVector2Array(bar)
		line.width = 6.0
		line.default_color = Color("3a3346")
		world.add_child(line)


## The Demon King (user decision 2026-10-09): a dark orb with one big eye whose
## pupil is a coordinate-axis cross, circled by two sine-wave rings that turn
## in opposite directions. Pure Polygon2D/Line2D, no assets; also used by 3-3.
func make_boss(radius: float) -> Node2D:
	var boss: Node2D = Node2D.new()
	for ring_index: int in range(2):
		var ring: Line2D = Line2D.new()
		ring.name = "Ring%d" % ring_index
		for step: int in range(73):
			var angle: float = TAU * step / 72.0
			var wave: float = radius * (1.42 + 0.12 * sin(angle * (6 + ring_index * 2)))
			ring.add_point(Vector2.from_angle(angle) * wave)
		ring.width = maxf(radius * 0.07, 1.5)
		ring.default_color = Color("8a4dff") if ring_index == 0 else Color("4cc9a8")
		ring.hide() # The pixel aura below turns instead (UI-7); kept for _animate_boss.
		boss.add_child(ring)
	# Pixel body: four frames, aura sparks turning (UI-7). Flash, fade and the
	# perspective scale act on `boss`, so they reach the animation too.
	# R4-13D: one 48 px picture per boss (castle 3-3, generator 6-3,
	# gatekeeper); 3.2 r wide keeps the dark core (13.5 of 48 px) as large as
	# the old 32 px body under the eye drawn below.
	var picture: String = {"generator": "boss_generator", "gatekeeper": "boss_gatekeeper"}.get(boss_kind, "boss_castle")
	boss.add_child(ART.animated(picture, 4, radius * 3.2, 6.0))
	var eye: Polygon2D = _disc(Vector2(0, -radius * 0.05), radius * 0.48, Color("f3eee2"))
	eye.name = "Eye" # Glows red before an arrow (3-3).
	boss.add_child(eye)
	var pupil: Node2D = Node2D.new()
	pupil.name = "Pupil"
	pupil.position = Vector2(0, -radius * 0.05)
	for axis: Array in [[Vector2(-radius * 0.4, 0), Vector2(radius * 0.4, 0)], [Vector2(0, -radius * 0.4), Vector2(0, radius * 0.4)]]:
		var line: Line2D = Line2D.new()
		line.points = PackedVector2Array(axis)
		line.width = maxf(radius * 0.06, 1.2)
		line.default_color = Color("21384f")
		pupil.add_child(line)
	pupil.add_child(_disc(Vector2.ZERO, radius * 0.13, Color("e2725b")))
	boss.add_child(pupil)
	return boss


## Rings turn, the pupil glances around (presentation only).
func _animate_boss(boss: Node2D, seconds: float) -> void:
	(boss.get_node("Ring0") as Node2D).rotation = seconds * 0.6
	(boss.get_node("Ring1") as Node2D).rotation = -seconds * 0.45
	(boss.get_node("Pupil") as Node2D).position = Vector2(sin(seconds * 0.9) * 3.0, cos(seconds * 0.7) * 2.0 - 1.2)


## Fall gap under a Graph region (U12): no body; falling below FALL_DEATH_Y dies.
func _add_void(rect: Rect2) -> void:
	var pit: ColorRect = ColorRect.new()
	pit.position = rect.position
	pit.size = rect.size + Vector2(0, 40)
	pit.color = world_color # Same as the background (user 2026-10-08).
	pit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(pit)


## Spike strip: a real Area (mask = Player layer) the Host checks; no body, so
## a player touching it never stands on it.
func _add_trap(rect: Rect2) -> void:
	var area: Area2D = Area2D.new()
	area.name = "Trap%d" % trap_areas.size()
	area.position = rect.get_center()
	area.collision_layer = 0
	area.collision_mask = 2 | 16 # Players; W3-2a boxes are lost there.
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = DEFENSE.graced(rect.size) # T1-A: hits 5 px inside the drawn strip.
	shape.shape = box
	area.add_child(shape)
	# A strip hanging under a ceiling points down and needs no pit base.
	var hanging: bool = rect.end.y < 600.0 # Pit strips sit at the bottom (660+).
	var base: ColorRect = ColorRect.new()
	base.visible = not hanging and rect.position.y >= 650.0 # Only a pit strip gets a pit; spikes on a floor stand on it (user report 2026-10-18).
	base.position = Vector2(-rect.size.x * 0.5, 0)
	base.size = Vector2(rect.size.x, RULES.VIEW_BOTTOM - rect.get_center().y) # Ends at the shown bottom.
	base.color = Color("5a3a35")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(base)
	var speared: bool = false # R4-12B: a strip with spear slots keeps the polygon teeth (a spear's head stands in its slot).
	for slot: float in ([] if hanging else _spear_slots):
		speared = speared or (slot > rect.position.x and slot < rect.end.x)
	if rect.size.x >= rect.size.y and not speared: # The pixel strip; a tall strip keeps the polygon teeth too.
		var clump: int = ART.clump_world(rect, RULES.zone_layout(zone_id).get("solids", []), RULES.world_of(int(zone_id.get_slice("-", 0))))
		area.add_child(ART.spike_strip(rect.size, hanging, 0)) # T2-D5: no clump; the half block below replaces it.
		if hanging and clump > 0:
			var ledge: StaticBody2D = ART.spike_ledge(rect, clump) # T2-D5: solid half-block ground above a floating strip (both peers build it from the layout).
			ledge.name = "SpikeLedge%d" % trap_areas.size()
			var picture: CanvasItem = ledge.get_node_or_null("HalfBlock") as CanvasItem
			if picture != null and not world_color.is_equal_approx(PALETTE.WORLD):
				picture.modulate = world_color # Dimmed in the dark zones, like the ground tiles.
			world.add_child(ledge)
	else:
		var spikes: Polygon2D = Polygon2D.new()
		var points: PackedVector2Array = PackedVector2Array()
		var left: float = -rect.size.x * 0.5
		var count: int = maxi(1, roundi(rect.size.x / 20.0))
		var step: float = rect.size.x / count
		points.append(Vector2(left, 0))
		for spike: int in range(count):
			var center: float = rect.get_center().x + left + step * (spike + 0.5)
			var spear_slot: bool = false
			for slot: float in ([] if hanging else _spear_slots):
				spear_slot = spear_slot or absf(slot - center) < 1.0
			# A spear's own head stands in its slot (drawn by _step_spears).
			points.append(Vector2(left + step * (spike + 0.5), 0.0 if spear_slot else -rect.size.y * 0.5))
			points.append(Vector2(left + step * (spike + 1), 0))
		spikes.polygon = points
		if hanging:
			spikes.position.y = -rect.size.y * 0.5
			spikes.scale.y = -2.0 # Tips point down from the ceiling edge.
		spikes.color = Color("b8473a")
		ART.outline_teeth(spikes)
		area.add_child(spikes)
	world.add_child(area)
	trap_areas.append(area)


## Door to the next zone (x-1, x-2) or the Stage exit (x-3, U02). Both players
## must enter it (U03); the Host checks real overlaps.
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
	# Pixel door (UI-5): both players go through, so the shared door.
	door_area.add_child(ART.sprite("door_shared" if door_final else "door_single", 64, Vector2(0, -2)))
	var label: Label = Label.new()
	label.text = "탈출구" if door_final else "문"
	label.position = Vector2(-60, -84)
	label.size = Vector2(120, 30)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 20)
	label.add_theme_color_override("font_color", Color("21384f"))
	door_area.add_child(label)
	world.add_child(door_area)


## Pencil spot on the floor: a real Area (mask = Player layer) the Host checks.
func _add_edit_point(point: Dictionary) -> void:
	var id: String = point["id"]
	var area: Area2D = Area2D.new()
	area.name = "EditPoint"
	area.position = (point["position"] as Vector2) + Vector2(0, -30)
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(90, 60) # Wide enough for a partner standing beside the editor.
	shape.shape = box
	area.add_child(shape)
	var pencil: Polygon2D = Polygon2D.new()
	pencil.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, 16), Vector2(0, 28), Vector2(-6, 16)])
	pencil.name = "Pencil"
	pencil.color = Color("f2b84b")
	pencil.set_meta("free_color", pencil.color)
	pencil.rotation = 0.5
	area.add_child(pencil)
	var tip: Polygon2D = Polygon2D.new()
	tip.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, -18), Vector2(-6, -18)])
	tip.color = Color("e2725b")
	tip.rotation = 0.5
	area.add_child(tip)
	var hint: Label = Label.new()
	hint.z_index = 20 # Edit-point hint in front of the players (2026-10-18).
	hint.add_theme_color_override("font_outline_color", Color("fdf3e1"))
	hint.add_theme_constant_override("outline_size", 6)
	hint.position = Vector2(-90, -90)
	hint.size = Vector2(180, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 20) # UI list 5: no text under 20.
	hint.add_theme_color_override("font_color", Color("21384f"))
	hint.modulate.a = 0.75
	hint.hide()
	area.add_child(hint)
	world.add_child(area)
	edit_points[id] = area
	edit_hints[id] = hint
	point_kinds[id] = String(point.get("kind", "normal"))
	if point.has("restore_at"):
		area.visible = bool(point.get("practice_break", false)) # 6-3: no pencil; 6-2 keeps it (the wire is drawn there).
		restore_spots[id] = point["restore_at"]
		var restore: Label = Label.new()
		restore.position = (point["restore_at"] as Vector2) + Vector2(-160, -124)
		restore.size = Vector2(320, 28)
		restore.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		restore.add_theme_font_size_override("font_size", 20) # UI list 5: no text under 20.
		restore.add_theme_color_override("font_color", Color("c0392b"))
		restore.hide()
		world.add_child(restore)
		restore_hints[id] = restore
	if point_kinds[id] == "auto":
		for x: float in [8.0, 16.0]: # Two chevrons beside the pencil (as single-player).
			var chevron: Line2D = Line2D.new()
			chevron.points = PackedVector2Array([Vector2(x, -18), Vector2(x + 7, -11), Vector2(x, -4)])
			chevron.width = 4.0
			chevron.default_color = AUTO_COLOR
			area.add_child(chevron)
	if point_kinds[id] == "spike":
		spike_spans[id] = Array(point.get("spikes", []))
		for side: float in [-1.0, 1.0]: # Pencil with small spikes (as single-player).
			for y: float in [-16.0, -5.0, 6.0]:
				var mark: Polygon2D = Polygon2D.new()
				mark.polygon = PackedVector2Array([Vector2(side * 6, y - 4), Vector2(side * 12, y), Vector2(side * 6, y + 4)])
				mark.color = SPIKE_COLOR
				mark.rotation = 0.5
				area.add_child(mark)
	var origin: Vector2 = point["origin"]
	edit_graphs[id] = _new_graph(origin, float(point["x_max"]), GRAPH_COLOR)
	edit_previews[id] = _new_graph(origin, float(point["x_max"]), Color(GRAPH_COLOR, 0.45))
	# Negative y is shown down to the zone bottom so a curve dipping below the
	# axis still has a grid under it (user decision 2026-10-08).
	# Down to the lowest Graph a body can still stand on above FALL_DEATH_Y.
	# Up to the zone top. Both only narrower where the layout says so.
	var y_min: float = float(point.get("y_min", -floorf((RULES.FALL_DEATH_Y + 15.0 - origin.y) / RULES.PIXELS_PER_UNIT)))
	var y_max: float = float(point.get("y_max", floorf(origin.y / RULES.PIXELS_PER_UNIT)))
	edit_grids[id] = _new_grid(origin, float(point["x_max"]), y_min, y_max)
	edit_spans[id] = Vector2(origin.x, origin.x + float(point["x_max"]) * RULES.PIXELS_PER_UNIT)
	for graph: GraphPlatform in [edit_graphs[id], edit_previews[id]]:
		graph.clip_y_min = y_min # Nothing is drawn or solid outside the grid.
		graph.clip_y_max = y_max
	for span: Vector2 in spike_spans.get(id, []):
		var stretch: Line2D = Line2D.new() # The spike stretches shown while editing.
		stretch.points = PackedVector2Array([Vector2(span.x, 0) * RULES.PIXELS_PER_UNIT, Vector2(span.y, 0) * RULES.PIXELS_PER_UNIT])
		stretch.width = 10.0
		stretch.default_color = Color(SPIKE_COLOR, 0.7)
		edit_grids[id].add_child(stretch)


func _new_graph(origin: Vector2, x_max: float, color: Color) -> GraphPlatform:
	var graph: GraphPlatform = GRAPH.instantiate() as GraphPlatform
	graph.position = origin # The point's own (0,0): left end of its region (U12).
	graph.x_min = 0.0
	graph.x_max = x_max
	graph.pixels_per_unit = RULES.PIXELS_PER_UNIT
	graph.graph_color = color
	world.add_child(graph)
	graph.deactivate_collision()
	graph.graph_label.hide()
	graph.hide()
	return graph


## Coordinate grid of a point's region, shown only on the editor's screen.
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


func _build_edit_ui() -> void:
	edit_banner = Label.new()
	edit_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	edit_banner.offset_top = 64
	edit_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	edit_banner.add_theme_font_size_override("font_size", 20)
	edit_banner.add_theme_color_override("font_color", UI.NAVY)
	var style: StyleBoxFlat = UI.padded(UI.flat(UI.CORAL, UI.NAVY, 3, 3, 22), 20, 6)
	style.content_margin_left = 58 # Room for the pencil (S11b look).
	edit_banner.add_theme_stylebox_override("normal", style)
	var pencil: TextureRect = UI.icon_rect("pencil", 32)
	edit_banner.add_child(pencil)
	pencil.position = Vector2(18, 6)
	edit_banner.hide()
	add_child(edit_banner)
	edit_window = EDIT_WINDOW.new() as PanelContainer
	edit_window.set("compact", true) # T4-E5: a lower window leaves more map above it.
	edit_window.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	edit_window.offset_left = 48 # Spans the play width (user 2026-10-08).
	edit_window.offset_right = -48
	edit_window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	edit_window.offset_bottom = -16
	add_child(edit_window)
	edit_window.draft_changed.connect(func(formula: String) -> void: transport.request_adventure_edit("draft", transport.editing_point(owner_slot), formula))
	edit_window.confirm_requested.connect(func(formula: String) -> void:
		var point: String = transport.editing_point(owner_slot)
		transport.request_adventure_edit("confirm", point, formula, edit_role if point_kinds.get(point, "normal") == "normal" and (edit_role != "wind" or _rides_here()) else "simple"))
	role_chips = HBoxContainer.new()
	role_chips.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	role_chips.offset_top = 112
	role_chips.grow_horizontal = Control.GROW_DIRECTION_BOTH
	role_chips.add_theme_constant_override("separation", 8)
	role_chips.mouse_filter = Control.MOUSE_FILTER_IGNORE
	role_chips.hide()
	add_child(role_chips)
	edit_window.cancel_requested.connect(func() -> void: transport.request_adventure_edit("cancel", transport.editing_point(owner_slot)))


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
		# R4-12B (user 2026-10-20): the world's pixel tiles (worlds 1-3), dimmed in the dark zones.
		var world_number: int = RULES.world_of(int(zone_id.get_slice("-", 0)))
		ART.dress_solid(body, rect.size, color, "w%d" % world_number if world_number >= 1 and world_number <= 3 else "") # Not on the hidden boundary walls.
		var tiles: CanvasItem = body.get_node_or_null("Tiles") as CanvasItem
		if tiles != null and not world_color.is_equal_approx(PALETTE.WORLD):
			tiles.modulate = world_color
	world.add_child(body)


func _build_hud() -> void:
	var names: VBoxContainer = VBoxContainer.new()
	names.position = Vector2(21, 21)
	names.add_theme_constant_override("separation", 8)
	add_child(names)
	for slot: int in [1, 2]:
		# Name chips (S17): white, the player colour as a thick edge.
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", UI.NAVY)
		label.add_theme_stylebox_override("normal", UI.padded(UI.flat(Color.WHITE, PALETTE.owner_color(slot), 4, 4, 18), 16, 2))
		names.add_child(label)
		name_labels[slot] = label
	zone_label = Label.new()
	zone_label.text = zone_id
	zone_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	zone_label.offset_top = 21
	zone_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	zone_label.add_theme_font_size_override("font_size", 22)
	zone_label.add_theme_color_override("font_color", Color.WHITE)
	zone_label.add_theme_stylebox_override("normal", UI.padded(UI.flat(UI.NAVY, UI.NAVY, 0, 0, 20), 18, 4))
	add_child(zone_label)
	status_label = Label.new()
	status_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status_label.offset_top = 112
	status_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status_label.add_theme_font_size_override("font_size", 20)
	status_label.add_theme_color_override("font_color", UI.NAVY)
	status_label.add_theme_stylebox_override("normal", _note_style(UI.TITLE))
	status_label.hide()
	add_child(status_label)
	# U05: the zone title appears and fades out at the start (and on a restart).
	title_label = Label.new()
	title_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	title_label.offset_top = -120
	title_label.offset_bottom = -120
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 72)
	title_label.add_theme_color_override("font_color", UI.NAVY)
	title_label.add_theme_color_override("font_outline_color", UI.BG)
	title_label.add_theme_constant_override("outline_size", 12)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.modulate.a = 0.0
	add_child(title_label)
	_build_clear_panel()
	dev_badge = Label.new()
	dev_badge.text = "개발자 모드 · 피격 무적"
	dev_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dev_badge.offset_right = -100 # Left of the pause button.
	dev_badge.offset_top = 21
	dev_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dev_badge.add_theme_font_size_override("font_size", 20)
	dev_badge.add_theme_color_override("font_color", UI.NAVY)
	dev_badge.add_theme_stylebox_override("normal", _note_style(Color("4cc46a")))
	dev_badge.hide()
	add_child(dev_badge)
	_build_key_guide()
	# Pause button (UX 2026-10-17, as the single adventure): opens the local menu
	# under the same conditions as ESC (playing, not editing; downed too, T3-F2).
	var pause: Button = UI.icon_button("pause", Vector2(64, 60))
	pause.name = "PauseButton"
	pause.tooltip_text = "메뉴 (Esc)"
	pause.pressed.connect(func() -> void:
		if transport == null or transport.phase != "play" or menu.visible or back_dialog.visible or edit_window.visible or cannon_window.visible:
			return
		if settings_panel != null and settings_panel.visible:
			return
		menu.show()
		menu_resume.grab_focus())
	add_child(pause)
	pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	pause.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	pause.offset_right = -21
	pause.offset_top = 21
	set_participants("", "")


func _refresh_dev() -> void:
	if transport == null or not is_inside_tree():
		return
	dev_badge.visible = transport.dev_mode
	menu_dev.set_pressed_no_signal(transport.dev_mode)
	menu_dev.disabled = transport.role != "host"
	menu_jump.visible = transport.dev_mode and transport.role == "host"


## Notice chip (UI redesign 2026-10-17): surface fill, a coloured edge for the meaning.
func _note_style(border: Color) -> StyleBoxFlat:
	return UI.padded(UI.flat(UI.SURFACE, border, 3, 5, 12), 18, 6)


## Stage Clear notice; the Host returns both to Stage Select shortly after.
func _build_clear_panel() -> void:
	clear_panel = PanelContainer.new()
	clear_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	clear_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	clear_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	clear_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	clear_panel.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.SURFACE, UI.NAVY, 3, 8, 13), 48, 28))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	clear_panel.add_child(box)
	var mark: TextureRect = UI.icon_rect("flag", 64)
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(mark)
	var title: Label = Label.new()
	var stage: int = int(zone_id.get_slice("-", 0))
	title.text = "모든 스테이지 클리어!" if stage == RULES.STAGE_COUNT else "스테이지 %d 클리어" % stage # The last one says so (UI list 4).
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


func _show_title(text: String) -> void:
	title_label.text = text
	title_label.modulate.a = 1.0
	if _title_tween != null:
		_title_tween.kill()
	_title_tween = create_tween()
	_title_tween.tween_interval(1.0)
	_title_tween.tween_property(title_label, "modulate:a", 0.0, 0.8)


## Translucent key guide frame (U21 adds the defense keys here in B5).
func _build_key_guide() -> void:
	_guide_since = Time.get_ticks_msec()
	key_guide = PanelContainer.new()
	# Top-left under the names: the zone start (bottom-left) stays visible.
	key_guide.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	key_guide.offset_left = 21
	key_guide.offset_top = 112
	key_guide.modulate.a = 0.82
	key_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	key_guide.add_theme_stylebox_override("panel", UI.padded(UI.flat(Color(UI.SURFACE, 0.92), UI.NAVY, 3, 5, 12), 16, 10))
	var text: Label = Label.new()
	text.text = "{left} {right}  이동\n↑ / {jump}  점프\n{edit}  편집점\nESC  메뉴"
	if not levers.is_empty():
		text.text += "\n{interact}  레버"
	if not dials.is_empty() or not repairs.is_empty():
		text.text += "\n{interact} 누른 채 {left} {right} (↑ ↓)  장치 조절"
	if not towers.is_empty() or _rides_here(): # World 3 teaches the wind role too (UI list 6).
		text.text += "\nCtrl + Q 단순 · W 전기%s  그래프 역할(편집 중)" % (" · R 바람" if _rides_here() else "")
	if not launchers.is_empty() or boss != null:
		text.text += "\n{defend1} {defend2} {defend3} {defend4}  방어(한 방향씩)\n{show_keys}  방어 키 표시"
	if boss != null:
		text.text += "\n{fire1} {fire2} {fire3}  공격 탑 전자기파(그 탑에 전기가 오면, 재충전 4초)\n{interact} 연타  끊긴 전선 복구(그 탑 밑에서)\n{interact}  절연 덮개(그 탑 밑, 3초 · 재충전 4초)" if boss_kind == "generator" else ("\n{fire1} {fire2} {fire3}  폭탄 발사대(쏜 뒤 5초면 저절로 장전)\n{interact} 폭탄 들고 점프 중 {left} {right}와 떼기  던져서 문지기에게 맞히기\n그래프  폭탄이 한 번 튕기는 반사판(밟고 설 수도 있음)" if boss_kind == "gatekeeper" else "\n{fire1} {fire2} {fire3}  대포 발사(재장전 4초)")
	if not cannons.is_empty():
		text.text += "\n대포 앞 {interact}  대포 함수\n{aim} + {left} {right}  대포 회전(레버 위)"
	text.text += "\n{guide}  키 안내 접기"
	text.name = "Text" # R3-3: ART.show_guide swaps it for the folded tab.
	kb.bind_text(text, text.text)
	text.add_theme_font_size_override("font_size", 20)
	text.add_theme_color_override("font_color", UI.NAVY)
	key_guide.add_child(text)
	add_child(key_guide)


## Local menu only; the World keeps running for both players (no shared pause).
func _build_menu() -> void:
	menu = PanelContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(menu)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	menu.add_child(box)
	box.add_child(UI.window_title("메뉴", "pause")) # Pause look (S8b); the World keeps running.
	var note: Label = Label.new()
	note.text = "게임은 멈추지 않아요"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.theme_type_variation = &"SubLabel"
	box.add_child(note)
	menu_resume = Button.new()
	menu_resume.text = "계속하기"
	menu_resume.theme_type_variation = &"MintButton"
	menu_resume.custom_minimum_size = Vector2(420, 64)
	menu_resume.pressed.connect(_close_menu)
	box.add_child(menu_resume)
	var settings: Button = Button.new()
	settings.text = "설정"
	settings.custom_minimum_size = Vector2(420, 64)
	settings.pressed.connect(func() -> void: settings_panel.call("open_panel", settings, true))
	box.add_child(settings)
	settings_panel = preload("res://scenes/audio_settings.tscn").instantiate() as Control
	add_child(settings_panel)
	menu_leave = Button.new()
	menu_leave.text = "스테이지 선택으로"
	menu_leave.custom_minimum_size = Vector2(420, 64)
	menu_leave.pressed.connect(func() -> void:
		_close_menu()
		if transport != null:
			transport.request_flow("stage_select")
	)
	box.add_child(menu_leave)
	for button: Button in [menu_resume, settings, menu_leave]:
		button.add_theme_font_size_override("font_size", 26)
	UI.add_button_icon(settings, "gear", 28)
	UI.add_button_icon(menu_leave, "back", 28)
	# Host only; the Client sees the state (user decision 2026-10-09).
	menu_dev = CheckButton.new()
	menu_dev.text = "개발자 모드 (피격 무적)"
	menu_dev.focus_mode = Control.FOCUS_NONE
	menu_dev.add_theme_font_size_override("font_size", 20)
	UI.flat_check(menu_dev)
	menu_dev.toggled.connect(func(on: bool) -> void:
		if transport != null and transport.role == "host":
			transport.set_dev_mode(on))
	box.add_child(menu_dev)
	menu_jump = VBoxContainer.new()
	var jump_title: Label = Label.new()
	jump_title.text = "개발자 · 구역 이동 (3-3·6-3은 앞 구역에서)"
	jump_title.add_theme_font_size_override("font_size", 20)
	jump_title.add_theme_color_override("font_color", UI.TITLE)
	menu_jump.add_child(jump_title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	menu_jump.add_child(grid)
	for stage: int in RULES.CONTENT_STAGES:
		for zone: int in range(1, RULES.zone_count(stage) + 1):
			if zone == RULES.ZONES_PER_STAGE and RULES.is_boss_stage(stage) and stage != 9: # 9-3 opens directly (2026-10-18).
				continue # The boss needs the cannons set in 3-2.
			var jump: Button = Button.new()
			jump.text = "%d-%d" % [stage, zone]
			jump.custom_minimum_size = Vector2(80, 44)
			jump.add_theme_font_size_override("font_size", 20)
			jump.focus_mode = Control.FOCUS_NONE
			jump.pressed.connect(func() -> void:
				_close_menu()
				transport.dev_jump(stage, zone))
			grid.add_child(jump)
	menu_jump.hide()
	box.add_child(menu_jump)
	var order: Array[Button] = [menu_resume, settings, menu_leave]
	for index: int in range(order.size()):
		order[index].focus_neighbor_bottom = order[index].get_path_to(order[(index + 1) % order.size()])
		order[index].focus_neighbor_top = order[index].get_path_to(order[posmod(index - 1, order.size())])
	menu.hide()


## T3-A1: Backspace again (or the button) asks the Host to send both players to
## the last flag; ESC (or 취소) closes it. Mouse buttons only (no key clash).
func _build_back_dialog() -> void:
	back_dialog = PanelContainer.new()
	back_dialog.name = "BackDialog"
	back_dialog.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	back_dialog.grow_horizontal = Control.GROW_DIRECTION_BOTH
	back_dialog.grow_vertical = Control.GROW_DIRECTION_BOTH
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	back_dialog.add_child(box)
	box.add_child(UI.window_title("둘 다 마지막 깃발로 돌아갈까요?", "flag"))
	var note: Label = Label.new()
	note.text = "친구도 함께 돌아가요. 그린 그래프는 그대로 남아요."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.theme_type_variation = &"SubLabel"
	box.add_child(note)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	for entry: Array in [["돌아가기  Backspace", _confirm_back], ["취소  ESC", func() -> void: back_dialog.hide()]]:
		var button: Button = Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(260, 60)
		button.focus_mode = Control.FOCUS_NONE
		button.pressed.connect(entry[1])
		row.add_child(button)
	back_dialog.hide()
	add_child(back_dialog)


func _confirm_back() -> void:
	back_dialog.hide()
	transport.request_adventure_restart()


## Host: a Backspace restart (ours or the Client's) is a joint death at the flag.
func _restart_at_flag() -> void:
	if transport.role == "host" and not transport.adventure_clear and not _death_pending:
		_death_pending = true
		_death_reason = "restart"


func _close_menu() -> void:
	menu.hide()
	if settings_panel != null and settings_panel.visible:
		settings_panel.call("close_panel") # Closed by the game (downed, phase): the menu keys stop with it.
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()


func _fit_camera() -> void:
	if camera == null or size.y <= 0.0:
		return
	# Rendering only: the whole zone height stays visible at any window size.
	camera.zoom = Vector2.ONE * maxf(size.y / RULES.ZONE_SIZE.y, 0.25)
	if _overview or fixed_view:
		_apply_overview() # A fixed zone is always shown whole (U31).


## While this screen's player edits, it shows the zone, or the edited grid
## ±5 units (T4-E5), above the HUD and the edit window (U11); rendering only.
func _set_overview(enabled: bool) -> void:
	if _overview == enabled:
		return
	_overview = enabled
	if enabled:
		camera.position_smoothing_enabled = false
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
		_apply_overview()
	elif fixed_view:
		_fit_camera()
	else:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = roundi(zone_size.x)
		camera.limit_bottom = roundi(RULES.VIEW_BOTTOM)
		_fit_camera()
		if players.has(owner_slot):
			camera.position = _camera_target(owner_slot)
			camera.position_smoothing_enabled = true
		camera.reset_smoothing()


## Fit the zone into the screen area left free by the HUD and, for the
## editor, by the edit window, so no part of the region is hidden. While a
## graph point is edited only its grid ±5 units is fitted (T4-E5), always with
## the full height and never closer than the play camera; a zoom bound by those
## shows more on the sides, kept in the zone.
func _apply_overview() -> void:
	var top: float = 84.0
	var bottom: float = size.y - 12.0
	if edit_window.visible:
		bottom = size.y - edit_window.get_combined_minimum_size().y - 28.0
	elif cannon_window.visible:
		bottom = size.y - cannon_window.get_combined_minimum_size().y - 28.0
	var area: Rect2 = Rect2(12.0, top, size.x - 24.0, maxf(bottom - top, 80.0))
	var left: float = 0.0
	var right: float = zone_size.x
	if not fixed_view and not cannon_window.visible and edit_spans.has(_focus_point):
		var span: Vector2 = edit_spans[_focus_point]
		var width: float = minf(span.y - span.x + 2.0 * EDIT_VIEW_MARGIN, zone_size.x)
		left = clampf((span.x + span.y - width) * 0.5, 0.0, zone_size.x - width)
		right = left + width
	var shown: Rect2 = Rect2(left, 0.0, right - left, RULES.VIEW_BOTTOM)
	var zoom: float = minf(area.size.x / shown.size.x, area.size.y / shown.size.y)
	if right - left < zone_size.x:
		zoom = minf(zoom, maxf(size.y / RULES.ZONE_SIZE.y, 0.25)) # A small grid: no closer than play.
	var center: Vector2 = shown.get_center()
	var half_seen: float = area.size.x * 0.5 / zoom
	if half_seen * 2.0 <= zone_size.x:
		center.x = clampf(center.x, half_seen, zone_size.x - half_seen)
	else:
		center.x = zone_size.x * 0.5
	camera.zoom = Vector2.ONE * zoom
	camera.position = center - (area.get_center() - size * 0.5) / zoom
	camera.reset_smoothing()
	camera.force_update_scroll()


func set_participants(host_name: String, client_name: String) -> void:
	display_names = {1: host_name, 2: client_name}
	for slot: int in name_labels:
		name_labels[slot].text = "P%d %s" % [slot, display_names[slot]]
	for slot: int in players:
		players[slot].call("set_display_name", display_names.get(slot, ""))


func bind_transport(value: Node) -> void:
	transport = value
	owner_slot = transport.local_slot()
	for at: Vector2 in _box_homes:
		_add_box(at)
	for at: Vector2 in _bomb_homes:
		_add_box(at, true)
	for id: int in bomb_launchers: # T1-G: a self-loading launcher's own bomb, never carried.
		if bool(bomb_launchers[id].get("auto", false)):
			_add_box(_launcher_mouth(id), true)
			boxes[boxes.size() - 1]["own"] = id
			if boxes[boxes.size() - 1]["rigid"] != null:
				(boxes[boxes.size() - 1]["rigid"] as RigidBody2D).freeze = true # Held in the mouth from the start (T1-G review).
	if not bomb_launchers.is_empty() and boss == null:
		transport.boss_fire_requested.connect(_try_fire) # W3-4a: keys 1·2·3 fire the launchers.
	for at: Vector2 in _ball_homes:
		_add_ball(at)
	transport.players_changed.connect(_apply_players)
	transport.changed.connect(_refresh_dev)
	_refresh_dev()
	transport.adventure_edit_changed.connect(_apply_edit)
	transport.adventure_zone_changed.connect(_apply_zone)
	transport.adventure_restart_requested.connect(_restart_at_flag)
	transport.respawns_changed.connect(_queue_respawns)
	transport.arrow_blocked.connect(func(id: int) -> void:
		_cue(&"shield_block") # Both peers get this signal.
		if transport.role == "client":
			_remove_arrow(id)
			arrow_blocks += 1)
	var ids: Array[String] = []
	ids.assign(edit_points.keys())
	ids.append_array(cannon_edit_areas.keys())
	transport.adventure_cannons_changed.connect(_apply_cannons)
	_apply_cannons()
	if boss != null:
		transport.adventure_cannons_changed.connect(_apply_boss_paths)
		transport.adventure_boss_changed.connect(_apply_boss)
		transport.boss_fire_requested.connect(_try_fire)
		_apply_boss_paths()
	elif not restore_spots.is_empty():
		transport.adventure_boss_changed.connect(_apply_boss) # 6-2: the practice break on both screens.
		_apply_boss()
	transport.register_edit_points(ids)
	transport.edit_contact = _edit_contact
	var lever_ids: Array[String] = []
	lever_ids.assign(levers.keys())
	var plate_ids: Array[String] = []
	plate_ids.assign(plates.keys())
	var dial_info: Dictionary = {}
	for id: String in dials:
		dial_info[id] = {"value": dials[id]["value"], "min": dials[id]["min"], "max": dials[id]["max"], "step": dials[id]["step"]}
	var repair_info: Dictionary = {}
	for id: String in repairs:
		repair_info[id] = {"f": repairs[id]["f"], "v": repairs[id][repairs[id]["broken"]]}
	transport.adventure_devices_changed.connect(_apply_devices)
	transport.register_devices(lever_ids, plate_ids, gates.size(), dial_info, repair_info, phases.size())
	transport.lever_contact = _lever_contact
	transport.restore_contact = _restore_contact
	transport.device_contact = _device_contact


## Host: the requester's authoritative body really overlaps the pencil Area.
## Mid-air works too: the editor then hangs there like a structure (user
## decision 2026-10-08, see coop_player edit_frozen).
## A body waiting in the door or just reset (stale overlaps of its old spot,
## e.g. a delayed open after a joint respawn) never counts (Codex review).
func _edit_contact(slot: int, point: String) -> bool:
	if not _active(slot) or players[slot].call("collision_pending") or boss_kind == "generator":
		return false # 6-3: no editing.
	if cannon_edit_areas.has(point):
		return cannon_edit_areas[point].overlaps_body(players[slot])
	return edit_points.has(point) and edit_points[point].overlaps_body(players[slot])


## S3 (Roadmap 5 "연필 색 소유", 2026-10-17): a pencil in use takes its
## editor's color (P1 / P2), back to its own color when free. Both screens.
func _tint_pencil(area: Area2D, id: String) -> void:
	var pencil: Polygon2D = area.get_node_or_null("Pencil")
	if pencil == null:
		return
	var editing: bool = transport.phase == "play" and transport.edit_owners.has(id)
	pencil.color = Color(PALETTE.owner_color(int(transport.edit_owners[id]))) if editing else pencil.get_meta("free_color", pencil.color)


## Presents the Host-confirmed edit state: Graphs (real collision), the
## partner preview (no collision), editor-only grid/window, shared zoom-out.
func _apply_edit() -> void:
	if transport == null:
		return
	var editing: bool = transport.phase == "play" and not transport.edit_owners.is_empty()
	var my_point: String = transport.editing_point(owner_slot) if editing else ""
	for id: String in edit_points:
		var graph: GraphPlatform = edit_graphs[id]
		var formula: String = transport.edit_graphs.get(id, "")
		var shown_role: String = transport.edit_roles.get(id, "simple")
		if formula.is_empty():
			graph.deactivate_collision()
			graph.hide()
			wires.erase(id)
			_clear_wind(id)
			_shown_graphs.erase(id)
			if spike_marks.has(id):
				spike_marks[id].queue_free()
				spike_marks.erase(id)
		elif _shown_graphs.get(id, "") != shown_role + "|" + formula or not graph.visible:
			if graph.try_set_formula(formula):
				graph.confirm_graph()
				graph.activate_collision()
				graph.graph_label.hide()
				graph.show()
				_apply_role(id, shown_role)
				_shown_graphs[id] = shown_role + "|" + formula
		var preview: GraphPlatform = edit_previews[id]
		var draft: String = transport.edit_drafts.get(id, "") if editing else ""
		if draft.is_empty() or draft == formula or not preview.try_set_formula(draft):
			preview.hide()
		else:
			preview.graph_color = Color(PALETTE.owner_color(transport.edit_owners.get(id, 1)), 0.5)
			preview.build_graph()
			preview.set_preview_mode()
			preview.graph_label.hide()
			preview.show()
		edit_grids[id].visible = id == my_point
	for id: String in edit_points:
		_tint_pencil(edit_points[id], id)
	for id: String in cannon_edit_areas:
		_tint_pencil(cannon_edit_areas[id], id)
	var cannon_mine: bool = cannon_edit_areas.has(my_point)
	if cannon_mine != cannon_window.visible:
		cannon_window.visible = cannon_mine
		if cannon_mine:
			back_dialog.hide() # T3-A1: an editor window that opens takes over from the question.
		var focused: Control = get_viewport().gui_get_focus_owner()
		if cannon_mine:
			_focus_cannon_button(my_point)
		elif focused != null and cannon_window.is_ancestor_of(focused):
			focused.release_focus()
		if not cannon_mine and _cannon_preview != null and is_instance_valid(_cannon_preview):
			_cannon_preview.hide() # T3-F7: the preview goes with the window.
		if _overview:
			_apply_overview()
	_refresh_power()
	var mine: bool = not my_point.is_empty() and not cannon_mine
	if mine and not edit_window.visible:
		# A drawn Graph opens with its own role; an empty point with our current
		# role, kept across zones (user feedback 2026-10-15).
		edit_role = transport.edit_roles.get(my_point, "simple") if transport.edit_graphs.has(my_point) else transport.local_edit_role
		edit_window.call("open", transport.edit_graphs.get(my_point, ""))
		back_dialog.hide()
		if _overview:
			_apply_overview()
	elif not mine and edit_window.visible:
		edit_window.call("close")
		if _overview:
			_apply_overview()
	edit_banner.visible = editing
	_refresh_chips()
	key_guide.visible = not edit_window.visible and not cannon_window.visible
	if editing:
		var editors: Array[String] = []
		for slot: int in [1, 2]:
			if transport.is_editing(slot) and (slot == owner_slot) == mine:
				editors.append("P%d %s" % [slot, display_names.get(slot, "")])
		edit_banner.text = "%s 편집 중 · %s" % [", ".join(editors), "Enter 확정 · ESC 취소" if mine else "편집하는 동안 지켜 주세요"]
	# T4-E5 (user 2026-10-25, replaces T4-E3's play camera): only an editor's screen
	# changes — its grid ±5 units with the full height above its window (a cannon:
	# the whole zone). The partner keeps playing with the usual camera.
	_focus_point = my_point if mine and edit_spans.has(my_point) else ""
	_set_overview(not my_point.is_empty())
	if _overview:
		_apply_overview()


func present_phase(value: String) -> void:
	if value == "play":
		_spawn_players()
	else:
		_close_menu() # Also closes the settings window (review 2026-10-17).
		_clear_players()
	_apply_edit()


func _spawn_players() -> void:
	if not players.is_empty() or transport == null:
		return
	for slot: int in [1, 2]:
		var player: CharacterBody2D = PLAYER.instantiate() as CharacterBody2D
		player.name = "P%d" % slot
		player.set("slot", slot)
		player.set("authoritative", transport.role == "host")
		player.set("predicted", transport.role == "client" and slot == 2)
		player.set("play_bounds", Rect2(Vector2(0, 0), Vector2(zone_size.x, RULES.ZONE_SIZE.y)))
		# U23: players collide; the Client keeps the remote body solid.
		player.set("player_mask", 3 if boxes.is_empty() else 3 | TOP_LAYER) # W3-2a: box tops are solid to players.
		player.set("remote_solid", transport.role == "client" and slot == 1)
		player.set("step_height", STEP_HEIGHT)
		if not portals.is_empty():
			player.set("door_hook", _portal_warp)
		if _rides_here():
			player.set("ride_rules", self) # W3-1 auto-move and wind.
		player.position = _spawn_of(slot)
		world.add_child(player)
		players[slot] = player
		player.call("set_display_name", display_names.get(slot, ""))
		player.call("apply_shared_gravity", Vector2.DOWN)
	if fixed_view:
		# T4-E6: no limits hold a fixed zone (T4-E5), so place it whole, never on the player.
		camera.position_smoothing_enabled = false
		_apply_overview()
	else:
		camera.position_smoothing_enabled = true
		camera.position_smoothing_speed = 12.0
		camera.position = _camera_target(owner_slot)
		camera.reset_smoothing()
	transport.physics_trace("adventure_spawn", {"zone": zone_id, "position": str(spawn_position)})
	_seen_deaths = transport.adventure_deaths
	_quiet_until = Time.get_ticks_msec() + 400
	if not launchers.is_empty() or boss != null:
		for slot: int in [1, 2]:
			shields[slot] = _new_shield(slot)
	if boss != null and transport.role == "host":
		transport.reset_boss(transport.player_tick + 1) # Fresh fight, 3 s grace.
	_show_title(zone_id)
	if not zone_id.ends_with("-1"):
		get_node("/root/GameAudio").play_sound(&"zone")
		_play_entry() # U03: the next zone starts with both popping out of the wall.
	# Lower/upper stacking rule lives in each body's own step (Host and replay).
	players[1].set("stack_partner", players[2])
	players[2].set("stack_partner", players[1])
	if not transport.player_states.is_empty():
		_apply_players()


## Presentation only. The zoom shows the zone height; the view rests on the
## zone top and follows a body down below the start-floor level (y=640), so
## a player standing low on a Graph stays visible (user decision 2026-10-08).
func _camera_target(slot: int) -> Vector2:
	var body: Vector2 = players[slot].position
	return Vector2(body.x, body.y - (640.0 - RULES.ZONE_SIZE.y * 0.5))


## Presentation only: each visual slides out of the left wall onto its body.
func _play_entry() -> void:
	for player: CharacterBody2D in players.values():
		var from: Vector2 = Vector2(-(player.position.x + 40.0), 0)
		player.set("entry_offset", from)
		player.call("_display_visual")
		var tween: Tween = player.create_tween() # Dies with the body.
		tween.tween_method(func(value: Vector2) -> void:
			player.set("entry_offset", value)
			player.call("_display_visual"), from, Vector2.ZERO, ENTRY_SECONDS).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _spawn_of(slot: int) -> Vector2:
	var start: Vector2 = spawn_position
	if transport != null and transport.adventure_flag >= 0 and transport.adventure_flag < flag_points.size():
		start = flag_points[transport.adventure_flag] + Vector2(0, -15) # Standing at the flag (a floor point).
	return start + Vector2(SPAWN_GAP * (-0.5 if slot == 1 else 0.5), 0)


## Draws the zone's flags once the world is built (both peers).
func _build_flags() -> void:
	for at: Vector2 in flag_points:
		var art: Sprite2D = ART.sprite("flag", 64, at + Vector2(6, -32))
		art.modulate = Color(0.6, 0.62, 0.66)
		art.z_index = 1
		world.add_child(art)
		flag_arts.append(art)
	_show_flags()


## Lit flags (up to the Host's last one) in color, the rest grey.
func _show_flags() -> void:
	var lit: int = transport.adventure_flag if transport != null else -1
	if lit == _shown_flag:
		return
	if lit > _shown_flag and _shown_flag >= -1:
		_cue(&"flag") # Both peers (the Host lights it in _step_flags).
	_shown_flag = lit
	for index: int in range(flag_arts.size()):
		flag_arts[index].modulate = Color.WHITE if index <= lit else Color(0.6, 0.62, 0.66)


## Host, each step: a flag lights once both bodies have touched it.
func _step_flags() -> void:
	if flag_points.is_empty() or transport.role != "host":
		return
	for index: int in range(transport.adventure_flag + 1, flag_points.size()):
		var at: Vector2 = flag_points[index]
		for slot: int in [1, 2]:
			if _alive(slot) and absf(players[slot].position.x - at.x) < 40.0 and absf(players[slot].position.y - (at.y - 30.0)) < 60.0:
				if not _flag_touched.has(index):
					_flag_touched[index] = {}
				_flag_touched[index][slot] = true
		if (_flag_touched.get(index, {}) as Dictionary).size() == 2 and transport.set_adventure_flag(index):
			_flag_snapshot = _object_snapshot()


## Boxes and balls where they rest now, the levers as set (a flag's restore point).
func _object_snapshot() -> Dictionary:
	var box_spots: Array = []
	for index: int in range(boxes.size()):
		var box: Dictionary = boxes[index]
		var resting: bool = box["rigid"] != null and int(box["carrier"]) == 0 and int(box["flying"]) <= 0 and _bomb_loaded_in(index) < 0
		box_spots.append((box["rigid"] as RigidBody2D).position if resting else box["home"]) # D4: bombs too (a flying or loaded one goes home).
	var ball_spots: Array = []
	for ball: Dictionary in balls:
		ball_spots.append((ball["rigid"] as RigidBody2D).position if ball["rigid"] != null and int(ball["holder"]) == 0 else ball["home"])
	return {"boxes": box_spots, "balls": ball_spots, "levers": (transport.device_state.get("levers", {}) as Dictionary).duplicate(true)}


## Host, after a joint death at a lit flag: objects and levers as at the flag.
func _restore_flag_snapshot() -> void:
	if _flag_snapshot.is_empty() or transport.adventure_flag < 0:
		return
	var box_spots: Array = _flag_snapshot.get("boxes", [])
	for index: int in range(mini(boxes.size(), box_spots.size())):
		_place_box(index, box_spots[index], Vector2.ZERO)
	var ball_spots: Array = _flag_snapshot.get("balls", [])
	for index: int in range(mini(balls.size(), ball_spots.size())):
		_place_ball(index, ball_spots[index], Vector2.ZERO)
	transport.restore_levers(_flag_snapshot.get("levers", {}))


## Host-confirmed door/death/Clear state: a body in the door waits hidden;
## a death brings both back (through the respawn packets); Clear shows a notice.
func _apply_zone() -> void:
	if transport == null:
		return
	for slot: int in players:
		var body: CharacterBody2D = players[slot]
		if transport.exited.get(slot, false) and body.get("stage_active"):
			body.call("finish_exit")
			body.hide()
			_cue(&"ready")
	_show_flags()
	if transport.adventure_deaths > _seen_deaths:
		_seen_deaths = transport.adventure_deaths
		_quiet_until = Time.get_ticks_msec() + 400 # Levers and plates go back with the checkpoint.
		_sound(&"death")
		_sound(&"respawn") # Waits for the death sound to end.
		_clear_arrows()
		_show_title(zone_id + "  다시 도전" if boss_kind in ["gatekeeper", "generator"] and transport.boss_state.get("state") != "defeated" else zone_id) # U04: same checkpoint, Graphs kept.
	_refresh_exit_status()
	if transport.adventure_clear and not clear_panel.visible:
		_sound(&"clear")
	clear_panel.visible = transport.adventure_clear


## "One is through, both must go" — and after a boss falls, the way out with
## the count of who is in (UI list 10).
func _refresh_exit_status() -> void:
	if transport == null or status_label == null:
		return
	var waiting: Array[int] = []
	for slot: int in [1, 2]:
		if transport.exited.get(slot, false):
			waiting.append(slot)
	var boss_down: bool = boss != null and transport.boss_state.get("state") == "defeated"
	status_label.visible = transport.phase == "play" and not transport.adventure_clear and (waiting.size() == 1 or (boss_down and waiting.is_empty()))
	if not status_label.visible:
		return
	if boss_down:
		status_label.text = "보스 격파 · 두 사람 모두 %s로 · 들어간 사람 %d / 2" % ["탈출구" if door_final else "문", waiting.size()]
	else:
		status_label.text = "P%d %s %s 통과 · 둘 다 들어가야 합니다" % [waiting[0], display_names.get(waiting[0], ""), "탈출구" if door_final else "문"]


func _queue_respawns() -> void:
	if transport.respawn_states.is_empty():
		_pending_respawns.clear()
		return
	if transport.role != "client":
		return
	for slot: int in transport.respawn_states:
		if players.has(slot) and int(players[slot].get("respawn_generation")) < transport.respawn_generations[slot]:
			_pending_respawns[slot] = transport.respawn_states[slot].duplicate(true)


## Client: Host respawns are applied inside the fixed physics callback.
func _apply_respawns() -> void:
	if _pending_respawns.has(owner_slot):
		_forget_own_swaps() # New input numbers: an old C wait would never end (Codex review W3-3).
	for slot: int in _pending_respawns:
		if transport.exited[slot] or not players.has(slot):
			continue
		var packet: Dictionary = _pending_respawns[slot]
		var state: Dictionary = packet["state"]
		_show_death(slot)
		players[slot].call("reset_for_respawn", Vector2(state["position"][0], state["position"][1]), int(packet["generation"]), int(packet["tick"]))
	_pending_respawns.clear()


## Host: both bodies back to this zone's start with a new generation.
func _respawn_slot(slot: int, at: Vector2 = Vector2.INF) -> void:
	var generation: int = transport.respawn_generations[slot] + 1
	_show_death(slot)
	players[slot].call("reset_for_respawn", _spawn_of(slot) if at == Vector2.INF else at, generation, transport.player_tick + 1)
	var state: Dictionary = players[slot].call("physical_state", 0 if slot == 2 else transport.player_tick + 1)
	state["grounded"] = false # Airborne reset, whatever the old floor cache says.
	transport.publish_respawn(slot, state)


## R4-12D: the body breaks where it stood before a respawn moves it (Host and
## Client alike). The respawn carries no death kind, so each peer looks at the
## spot itself: a body on a live wire is shocked, any other breaks (T4-E2).
func _show_death(slot: int) -> void:
	var body: CharacterBody2D = players.get(slot) as CharacterBody2D
	if is_instance_valid(body) and body.is_visible_in_tree():
		ART.death_burst(body.get_parent(), body.position, "shock" if _touches_live_wire(body) else "spike", slot, 34.0 / 16.0)


func _active(slot: int) -> bool:
	return players.has(slot) and not transport.exited.get(slot, false) and bool(players[slot].get("stage_active"))


func _clear_players() -> void:
	for node: Node2D in shields.values():
		node.queue_free()
	shields.clear()
	_clear_arrows()
	for player: CharacterBody2D in players.values():
		player.call("reset_prediction")
		player.set_physics_process(false)
		player.collision_layer = 0
		player.collision_mask = 0
		world.remove_child(player)
		player.queue_free()
	players.clear()


func _apply_players() -> void:
	if transport == null or transport.role != "client" or transport.phase != "play":
		return
	for slot: int in players:
		if transport.player_states.has(slot):
			players[slot].call("queue_snapshot", transport.player_states[slot], transport.player_tick)
	if not clone_devices.is_empty():
		_apply_clones()
	if not bomb_launchers.is_empty():
		_apply_launch_state()


func _physics_process(delta: float) -> void:
	if transport == null or transport.phase != "play" or transport.get("_closing") or transport.remote_id == 0 or players.size() != 2:
		return
	if not _swap_pairs.is_empty():
		_end_swap_pairs()
	# Adventure-only actions: arrows move, ↑/Space jump; puzzle-mode keys unchanged.
	var axis: float = Input.get_axis("adv_left", "adv_right")
	var jump: bool = Input.is_action_just_pressed("adv_jump")
	var held: bool = Input.is_action_pressed("adv_jump") # Held jump repeats on landing (2026-10-11).
	var jump_blocked: bool = false # No jump now, nor one kept while waiting for the Host.
	var door: bool = _door_request
	_door_request = false
	var swap: bool = _swap_request
	_swap_request = false
	# W3-2a: F held = a box stays overhead; a menu or the editor never lets go.
	var grab: bool = Input.is_action_pressed("adv_interact")
	var still: bool = menu.visible or back_dialog.visible # T3-A1: the restart question stands still like the menu.
	_grab_now[1] = grab and not still
	if still or transport.is_editing(owner_slot):
		grab = int(players[owner_slot].get("carry")) >= 0 or int(players[owner_slot].get("hold_ball")) >= 0 # A held ball stays held too (Codex review).
	if still or transport.is_editing(owner_slot):
		axis = 0.0 # Menu keys / the editor stands still (U11); physics still runs.
		jump = false
		held = false
		jump_blocked = true
	if _step_device_hold():
		axis = 0.0 # Holding a device: our player stays put, ↑ turns a value (no jump).
		jump = false
		held = false
		jump_blocked = true
	for slot: int in [1, 2]:
		players[slot].set("partner_frozen", transport.is_editing(3 - slot))
		players[slot].set("edit_frozen", transport.is_editing(slot))
	var turn: int = 0
	# Shift+←/→ turns a cannon; no walking meanwhile (U22) — only at a cannon
	# lever: elsewhere Shift does nothing (user report 2026-10-16: it stopped walking).
	if kb.held("aim") and not menu.visible and not transport.is_editing(owner_slot) and _turning_cannon(owner_slot, 1):
		turn = int(signf(axis))
		axis = 0.0
		jump = false
		held = false
		jump_blocked = true
	if _downed(owner_slot):
		axis = 0.0 # Lies still as a hard body (gravity only).
		jump = false
		held = false
		turn = 0
		jump_blocked = true
	if jump_blocked:
		door = false # Menu, editor, device, cannon or downed: no door either.
		swap = false
	var defend: int = _local_defend()
	defend_masks[owner_slot] = defend
	if transport.role == "client":
		_apply_respawns()
		players[1].call("resume_collision") # Solid remote body after a reset.
		if jump_blocked or not _active(2):
			transport.cancel_busy_jump() # Codex W2-4b: a kept jump never skips the menu / device / editor block.
		if _active(2):
			_sync_client_boxes() # The box tops where the Host last put them, before the replay.
			players[2].call("reconcile", transport)
			if transport.submit_player_input(axis, jump, defend, turn, held, door, grab, swap) == OK:
				# The sent record may carry a jump pressed while waiting for the Host.
				players[2].call("simulate", delta, axis, bool(transport.input_history.back()["jump"]), held, door, grab, swap)
			else:
				_door_request = _door_request or door # Waiting for the Host: the door goes with the next sent input (Codex review W3-0), like a kept jump.
				_swap_request = _swap_request or swap
			if not boxes.is_empty():
				_sync_client_boxes() # Ours follows our predicted head.
				_lift_on_boxes([2])
		if not wires.is_empty() and not (boxes.is_empty() and balls.is_empty()):
			_refresh_power() # Shown from the object spots the Host sent.
		_settle_stack(players[2], players[1]) # Our P2 riding the remote P1's jump.
		defend_masks[1] = int(transport.player_states.get(1, {}).get("defend", 0)) # Shown only.
		if not launchers.is_empty() or not spears.is_empty() or boss != null:
			_arrow_tick += 1
			if absi(transport.player_tick - _arrow_tick) > 3:
				_arrow_tick = transport.player_tick # Positions follow the tick directly.
			if boss != null:
				_step_boss(_arrow_tick)
			_step_arrows(_arrow_tick)
			_step_spears(_arrow_tick)
		return
	if _death_pending:
		# Joint checkpoint reset on the tick after the death, outside any step.
		_death_pending = false
		if transport.begin_adventure_death(_death_reason):
			for slot: int in [1, 2]:
				_respawn_slot(slot)
			_reset_boxes() # W3-2a: every box back to its start.
			_reset_launchers()
			_reset_balls()
			_restore_flag_snapshot() # D2: as they were at the last flag.
			_remove_clones() # W3-3: the clones are gone (make them again).
			if boss_kind in ["gatekeeper", "generator"] and transport.boss_state.get("state") == "fight":
				# T3-F2 (user 2026-10-22): 9-3 and 6-3 start over at once (HP,
				# launchers, bombs and arrows as at entry), no choice window.
				_clear_homing()
				transport.reset_boss(transport.player_tick + 1)
			elif boss != null and transport.boss_state.get("state") == "fight":
				# U34: the fight stops; the Host picks 3-2 or here (HP resets).
				transport.boss_state["state"] = "choice"
				transport.boss_state["shots"] = []
				transport.boss_state["arrows"] = []
				transport.boss_state["downed"] = []
				transport.commit_boss()
	# Fell behind (e.g. this window was busy): a second input this tick (W2-4b).
	var intents: Array[Dictionary] = transport.take_client_inputs()
	var intent: Dictionary = intents[0]
	var extra: Dictionary = intents[1] if intents.size() > 1 else {}
	if transport.is_editing(2) or _downed(2):
		# Keep the step marker and downed F history: only carry_step decides
		# whether a downed body may grab. An empty tick never becomes a step.
		for blocked: Dictionary in intents:
			blocked["axis"] = 0.0
			blocked["jump"] = false
			blocked["held"] = false
			blocked["door"] = false
			blocked["swap"] = false
			if not _downed(2):
				blocked["grab"] = false
	defend_masks[2] = transport.client_defend() if _alive(2) and not transport.is_editing(2) else 0
	if _active(1):
		players[1].call("simulate", delta, axis, jump, held, door, grab, swap)
	if _active(2):
		if int(intent["step"]) == 1:
			players[2].call("simulate", delta, intent["axis"], intent["jump"], bool(intent.get("held", false)), bool(intent.get("door", false)), bool(intent.get("grab", false)), bool(intent.get("swap", false)))
		elif not transport.is_editing(2) and (not bool(intent.get("grab", false)) or _downed(2)):
			# Silence still releases a held object, without an unnumbered move.
			carry_step(players[2], bool(intent.get("grab", false)), 0.0)
		_grab_now[2] = bool(intent.get("grab", false))
		if not extra.is_empty() and int(extra["step"]) == 1:
			players[2].call("simulate", delta, extra["axis"], extra["jump"], bool(extra.get("held", false)), bool(extra.get("door", false)), bool(extra.get("grab", false)), bool(extra.get("swap", false)))
	if not clones.is_empty():
		_step_clones(delta)
	_push_players(delta, {1: axis, 2: float(intent["axis"])}, {1: turn, 2: transport.client_turn()})
	if not boxes.is_empty():
		_step_boxes({1: axis, 2: float(intent["axis"])})
	if not balls.is_empty():
		_step_balls({1: axis, 2: float(intent["axis"])})
	if not bomb_launchers.is_empty():
		_step_bombs()
	if not wires.is_empty() and not (boxes.is_empty() and balls.is_empty()):
		_refresh_power() # W3-2b: objects moving on wires cut and free them every step.
	_settle_stack(players[1], players[2])
	_settle_stack(players[2], players[1])
	if not cannons.is_empty():
		_turn_cannons(delta, {1: turn, 2: transport.client_turn()})
	if not bomb_launchers.is_empty():
		_turn_launchers(delta, {1: turn, 2: transport.client_turn()})
	_step_devices()
	if (not launchers.is_empty() or not spears.is_empty() or boss != null) and not _death_pending:
		_arrow_tick = transport.player_tick
		if boss != null:
			_step_boss(_arrow_tick)
		_step_arrows(_arrow_tick)
		_step_spears(_arrow_tick)
	var entered: Array[int] = []
	for slot: int in [1, 2]:
		if not _active(slot) or _death_pending or players[slot].call("collision_pending"):
			continue # Just reset: stale overlaps of the old spot (B0 rule).
		var body: CharacterBody2D = players[slot]
		if body.position.y > RULES.FALL_DEATH_Y:
			_death_pending = true
			_death_reason = "fall"
		for trap: Area2D in trap_areas:
			if trap.overlaps_body(body):
				_death_pending = true
				_death_reason = "trap"
		if _spear_hits(body):
			_death_pending = true
			_death_reason = "spear"
		if _touches_live_wire(body):
			if boss_kind == "generator" and transport.boss_state.get("state") == "fight":
				_boss_hit_player(slot, "shock") # Down, the partner fights on.
			elif boss_kind == "generator" and transport.boss_state.get("state") == "defeated":
				pass # After the generator falls nothing hurts (as 3-3, Codex review W2-3b).
			else:
				_death_pending = true
				_death_reason = "shock"
		if _on_spikes(body):
			_death_pending = true
			_death_reason = "spike"
		if door_area.overlaps_body(body) and _door_open():
			entered.append(slot) # 3-3: when the boss falls; 3-2: with all three paths.
	_step_flags()
	if not clones.is_empty() and not _death_pending and _clone_died():
		_death_pending = true # W3-3: any body dying is a joint death (single-player rule).
		_death_reason = "clone"
	var states: Array[Dictionary] = [players[1].call("physical_state", transport.player_tick + 1), players[2].call("physical_state", transport.last_input_sequence)]
	states[0]["defend"] = defend_masks[1] # Shields shown on the Client.
	states[1]["defend"] = defend_masks[2]
	transport.publish_players(states, _box_states(), _clone_states(), _launch_state(), _homing_state())
	if _death_pending:
		return # A death outranks a door entered in the same tick.
	for slot: int in entered:
		transport.accept_adventure_exit(slot)
		if transport.phase != "play":
			return # Both inside: the next zone is loading (players are gone).


## After both steps: a lower player that rose (jump) leaves the one on its head
## sunk into it, because the moved body reaches the physics server only next
## step. Lift the upper body back onto the head with a real move (ceilings
## still block). Vertical only: this never carries anyone sideways (U23).
func _settle_stack(top: CharacterBody2D, low: CharacterBody2D) -> void:
	for slot: int in [1, 2]:
		if players.get(slot) == top and transport.is_editing(slot):
			return # A frozen editor is never lifted.
	if not top.get("stage_active") or not low.get("stage_active"):
		return # A body waiting in the door is not there.
	var gap: float = low.position.y - top.position.y
	if absf(top.position.x - low.position.x) < 30.0 and gap > 15.0 and gap < 30.0:
		top.call("lift_by", gap - 30.0, low)
		top.velocity.y = minf(top.velocity.y, 0.0)


## Host: a side contact blocks like a wall, but walking into the other player
## pushes it (still blocked by terrain). Opposite pushes cancel out.
func _push_players(delta: float, axes: Dictionary, turns: Dictionary = {}) -> void:
	for slot: int in [1, 2]:
		var axis: float = axes[slot]
		if is_zero_approx(axis) or not _active(slot) or not _active(3 - slot):
			continue
		var body: CharacterBody2D = players[slot]
		var other: CharacterBody2D = players[3 - slot]
		for index: int in range(body.get_slide_collision_count()):
			var contact: KinematicCollision2D = body.get_slide_collision(index)
			if contact.get_collider() == other and absf(contact.get_normal().x) > 0.7 and signf(contact.get_normal().x) == -signf(axis):
				if transport.is_editing(3 - slot) or _downed(3 - slot) or _turning_cannon(3 - slot, int(turns.get(3 - slot, 0))):
					break # The frozen editor (U11) / a downed body / a cannon turner is a wall, never pushed.
				other.move_and_collide(Vector2(signf(axis) * PUSH_SPEED * delta, 0))
				break


## Host: this player is turning a cannon from its lever (Shift+←/→). Like the
## editor, it is not pushed off meanwhile (user report 2026-10-11).
func _turning_cannon(slot: int, turn: int) -> bool:
	if turn != 0 and _launcher_at(players[slot]) >= 0:
		return true # User feedback 2026-10-17: Shift + ← → turns a bomb launcher too.
	if turn == 0 or cannons.is_empty():
		return false
	for id: int in cannons:
		if (cannons[id]["lever"] as Area2D).overlaps_body(players[slot]):
			return true
	return false


func _process(_delta: float) -> void:
	if transport != null and transport.phase != "play":
		_guide_since = Time.get_ticks_msec() # Counts from the start of play (review R3-3).
	ART.show_guide(key_guide, ART.guide_folded(_guide_since), kb.name_of("guide"))
	ART.fade_guide(key_guide, players.values(), _delta) # UX-4: no guide over the bodies.
	if not wind_marks.is_empty():
		_flow_wind()
	if not boxes.is_empty() and transport != null and transport.role == "client":
		_draw_client_boxes(_delta)
	if not balls.is_empty() and transport != null and transport.role == "client":
		_draw_client_balls(_delta)
	if not bomb_launchers.is_empty() and transport != null:
		_show_launchers()
	if players.has(owner_slot) and not _overview and not fixed_view:
		# Presentation only: never writes body/World position or velocity.
		# While our player waits in the door, follow the partner.
		var target: int = owner_slot if _active(owner_slot) or not _active(3 - owner_slot) else 3 - owner_slot
		var follow: Vector2 = _camera_target(target)
		var jumped: bool = camera.position.distance_to(follow) > 300.0 # Through a door: no slide across the zone.
		camera.position = follow
		if jumped:
			camera.reset_smoothing()
	_step_shake(_delta)
	_spark_clock += _delta
	if _spark_clock >= SPARK_SECONDS:
		_spark_clock = 0.0
		_crackle_wires()
	if window_boss != null:
		var t: float = Time.get_ticks_msec() / 1000.0
		window_boss.position = _window_center + Vector2(sin(t * 0.5) * _window_swing.x, sin(t * 1.1) * _window_swing.y)
		_animate_boss(window_boss, t)
	if boss != null:
		_animate_boss(boss, Time.get_ticks_msec() / 1000.0)
		var blink: bool = posmod(Time.get_ticks_msec(), 320) < 160
		for id: int in boss_keys:
			boss_keys[id].modulate = Color(1.5, 1.5, 1.5) if _boss_on_path.get(id, false) and blink else Color.WHITE
			boss_keys[id].queue_redraw()
	if transport != null and (not cannons.is_empty() or not door_needs.is_empty()):
		_update_lever_hints()
	_follow_ride()
	_follow_side(get_process_delta_time())
	_update_lever_hint()
	_update_shields()
	_separate_name_tags()
	_update_edit_hints()


## Client presentation: our P2 standing on the remote P1 is drawn with P1's
## interpolated (100ms-delayed) motion, so a lift does not look like stutter.
func _follow_ride() -> void:
	if transport == null or transport.role != "client" or players.size() != 2:
		return
	var top: CharacterBody2D = players[2]
	var low: CharacterBody2D = players[1]
	var riding: bool = _active(1) and _active(2) and absf(top.position.x - low.position.x) < 30.0 and absf(low.position.y - top.position.y - 30.0) < 3.0
	var offset: Vector2 = Vector2(0, (low.get("correction_offset") as Vector2).y) if riding else Vector2.ZERO
	if top.get("ride_offset") != offset:
		top.set("ride_offset", offset)
		top.call("_display_visual")


## Client presentation (W2-4 two-PC report): the remote P1 is drawn 100ms
## late, so pushing or being pushed showed a gap or an overlap. While the two
## bodies touch side by side, P1 is drawn at its latest spacing from our drawn
## P2 (eased in and out).
var _side_blend: float = 0.0
var _side_target: Vector2 = Vector2.ZERO


func _follow_side(delta: float) -> void:
	if transport == null or transport.role != "client" or players.size() != 2:
		return
	var low: CharacterBody2D = players[1]
	var own: CharacterBody2D = players[2]
	var states: Dictionary = transport.player_states
	var target: Vector2 = Vector2.ZERO
	# The drawn P1 still far from its Host spot (it went through a linked door
	# and is drawn jumping there later, W3-0): no side attach, and none left to
	# ease out, or it would be drawn sliding across or past the door (Codex review).
	var drawn_gap: Vector2 = (low.get("correction_offset") as Vector2).abs()
	if drawn_gap.x > 120.0 or drawn_gap.y > 120.0:
		_side_blend = 0.0
		_side_target = Vector2.ZERO
	elif _active(1) and _active(2) and states.has(1) and states.has(2):
		# The spacing on the Host at the same tick (P1 alone moves only every
		# snapshot, so the local spacing would saw-tooth).
		var dx: float = float(states[1]["position"][0]) - float(states[2]["position"][0])
		var dy: float = float(states[1]["position"][1]) - float(states[2]["position"][1])
		if absf(dx) < 36.0 and absf(dy) < 28.0: # Touching: 30px bodies plus collision margins.
			var drawn_own: float = own.position.x + (own.get("correction_offset") as Vector2).x
			var drawn_low: float = low.position.x + (low.get("correction_offset") as Vector2).x
			target.x = drawn_own + dx - drawn_low
	# Fully attached while touching; only the start and end ease (~0.1 s).
	_side_blend = move_toward(_side_blend, 1.0 if target != Vector2.ZERO else 0.0, delta * 10.0)
	if target != Vector2.ZERO:
		_side_target = target
	var offset: Vector2 = _side_target * _side_blend
	if low.get("ride_offset") != offset:
		low.set("ride_offset", offset)
		low.call("_display_visual")


## "G 수정하기" on the spot, or "편집 사용 중입니다" while someone else edits.
func _update_edit_hints() -> void:
	if transport == null:
		return
	var standing: String = _standing_point()
	if boss_kind != "generator":
		var practice: Dictionary = transport.boss_state.get("broken", {}) # 6-2 repair practice.
		for id: String in restore_hints:
			restore_hints[id].visible = practice.has(id)
			if practice.has(id):
				restore_hints[id].text = kb.fmt("탑 고장 · 전선 끊김 · {interact} 연타 복구 %d/%d") % [int(practice[id]), transport.RESTORE_PRESSES]
	if boss_kind == "generator":
		var broken: Dictionary = transport.boss_state.get("broken", {})
		var covers: Dictionary = transport.boss_state.get("cover", {})
		var ready: Dictionary = transport.boss_state.get("cover_ready", {})
		var near: String = _standing_restore()
		for id: String in restore_hints:
			var label: Label = restore_hints[id]
			label.visible = broken.has(id) or covers.has(id) or id == near
			if broken.has(id):
				label.text = kb.fmt("끊김 · {interact} 연타 복구 %d/%d") % [int(broken[id]), transport.RESTORE_PRESSES]
				label.add_theme_color_override("font_color", Color("c0392b"))
			elif covers.has(id):
				label.text = "절연 덮개 · %.1f초" % (maxf(float(COVER_TICKS - (_boss_tick - int(covers[id]))), 0.0) / 60.0)
				label.add_theme_color_override("font_color", Color("2f7fd0"))
			elif _boss_tick < int(ready.get(id, 0)):
				label.text = "덮개 재충전 %.1f초" % (float(int(ready[id]) - _boss_tick) / 60.0)
				label.add_theme_color_override("font_color", UI.TEXT_SUB)
			else:
				label.text = kb.fmt("{interact} 누르기 · 절연 덮개 (3초)")
				label.add_theme_color_override("font_color", Color("2f7fd0"))
		return # 6-3: no editing; repairs and covers under the towers only (user feedback 2026-10-16).
	for id: String in edit_hints:
		var hint: Label = edit_hints[id]
		hint.visible = id == standing and not transport.is_editing(owner_slot)
		hint.text = "편집 사용 중입니다" if transport.edit_owners.has(id) else kb.fmt("{interact}  대포 함수" if cannon_edit_areas.has(id) else "{edit} 수정하기")


## "Shift + ←→ 방향 조절" while our player stands on a lever (not editing).
func _update_lever_hints() -> void:
	door_lock_note.visible = not _door_open() and players.has(owner_slot) and _active(owner_slot) and door_area.overlaps_body(players[owner_slot])
	for id: int in cannons:
		var hint: Label = cannons[id]["lever_hint"]
		hint.visible = players.has(owner_slot) and _active(owner_slot) and not transport.is_editing(owner_slot) and (cannons[id]["lever"] as Area2D).overlaps_body(players[owner_slot]) and not (cannon_edit_areas[String(cannons[id]["point"])] as Area2D).overlaps_body(players[owner_slot]) # Review T2-D4: one hint where the spot and the lever meet.


func _standing_point() -> String:
	if transport == null or transport.phase != "play" or not players.has(owner_slot) or boss_kind == "generator":
		return "" # 6-3: the circuit is repaired with F under the towers, never redrawn.
	for id: String in edit_points:
		if edit_points[id].overlaps_body(players[owner_slot]):
			return id
	for id: String in cannon_edit_areas:
		if cannon_edit_areas[id].overlaps_body(players[owner_slot]):
			return id
	return ""



## Same rule as the Co-op Stage: both players often stand on one spot (shared
## start), so overlapping name tags are pushed apart. Presentation only.
func _separate_name_tags() -> void:
	if players.size() != 2:
		return
	var rects: Dictionary[int, Rect2] = {}
	for slot: int in [1, 2]:
		var player: CharacterBody2D = players[slot]
		var tag_size: Vector2 = player.call("label_size")
		var anchor: Vector2 = player.position + (player.call("label_anchor") as Vector2)
		rects[slot] = Rect2(anchor - tag_size * Vector2(0.5, 1.0), tag_size)
	var nudges: Dictionary[int, Vector2] = {1: Vector2.ZERO, 2: Vector2.ZERO}
	if rects[1].grow(2.0).intersects(rects[2]):
		var left_slot: int = 1 if rects[1].get_center().x <= rects[2].get_center().x else 2
		var needed: float = (rects[1].size.x + rects[2].size.x) * 0.5 + 4.0 - absf(rects[1].get_center().x - rects[2].get_center().x)
		var push: float = minf(needed * 0.5, 36.0)
		nudges[left_slot] = Vector2(-push, 0)
		nudges[3 - left_slot] = Vector2(push, 0)
		if push < needed * 0.5:
			nudges[2].y = -(rects[2].size.y + 2.0)
	for slot: int in [1, 2]:
		players[slot].call("set_label_nudge", nudges[slot])


func _input(event: InputEvent) -> void:
	if settings_panel != null and settings_panel.visible:
		settings_panel.call("handle_modal_input", event) # The settings window owns the keys (2026-10-17).
		return
	var defend_key: int = kb.group_index(event, "defend", DEFENSE.KEYS.size())
	if event is InputEventKey and not event.echo and defend_key >= 0:
		# Real press/release order, even within one physics frame (Codex review);
		# _local_defend() only corrects it with the held state.
		DEFENSE.note_key(_defend_order, defend_key, event.pressed)
	if transport == null or transport.phase != "play" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if not edit_window.visible and kb.matches(event, "guide"):
		get_viewport().set_input_as_handled()
		ART.toggle_guide(_guide_since) # R3-3: open or fold the key guide (local only).
		return
	if edit_window.visible and (event as InputEventKey).ctrl_pressed and (event as InputEventKey).physical_keycode in [KEY_Q, KEY_W, KEY_R]:
		get_viewport().set_input_as_handled() # A role, never typed or a defense.
		var code: Key = (event as InputEventKey).physical_keycode
		if point_kinds.get(transport.editing_point(owner_slot), "normal") == "normal" and (code != KEY_R or _rides_here()):
			edit_role = {KEY_Q: "simple", KEY_W: "electric", KEY_R: "wind"}[code]
			transport.local_edit_role = edit_role # The current role follows the choice.
			_refresh_chips()
		return
	if edit_window.visible:
		return # The edit window owns typing, the confirm key and ESC.
	if back_dialog.visible:
		get_viewport().set_input_as_handled()
		if event.keycode == KEY_BACKSPACE:
			_confirm_back()
		elif event.keycode == KEY_ESCAPE:
			back_dialog.hide()
		return
	if event.keycode == KEY_BACKSPACE and not menu.visible and not cannon_window.visible and not transport.adventure_clear:
		get_viewport().set_input_as_handled()
		back_dialog.show() # T3-A1 (user 2026-10-22): like the single adventure's Backspace.
		return
	if kb.matches(event, "clone") and not (event as InputEventKey).ctrl_pressed and not menu.visible and not transport.is_editing(owner_slot) and _own_clone_known():
		get_viewport().set_input_as_handled()
		_swap_request = true # W3-3: trade places with our clone in this tick's step.
		return
	if cannon_window.visible:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			transport.request_adventure_edit("cancel", transport.editing_point(owner_slot))
		return
	if kb.matches(event, "show_keys") and not menu.visible and not shields.is_empty():
		get_viewport().set_input_as_handled()
		_show_keys = not _show_keys
		return
	if _downed(owner_slot) and event.keycode != KEY_ESCAPE and not menu.visible:
		get_viewport().set_input_as_handled()
		return # Downed: no attack or defense until the boss falls; Esc and the open menu still work (T3-F2).
	var fire_key: int = kb.group_index(event, "fire", 3)
	if (boss != null or not bomb_launchers.is_empty()) and not menu.visible and fire_key >= 0:
		get_viewport().set_input_as_handled()
		transport.request_fire(fire_key + 1) # Keys 1·2·3 = cannons (U34).
		return
	if not restore_spots.is_empty() and event.is_action_pressed("adv_interact") and not menu.visible:
		var point: String = _standing_restore()
		if (transport.boss_state.get("broken", {}) as Dictionary).has(point):
			get_viewport().set_input_as_handled()
			transport.request_restore(point) # The Host counts the presses.
			return
	if event.is_action_pressed("adv_interact") and not menu.visible and not transport.is_editing(owner_slot) and not _standing_portal().is_empty():
		get_viewport().set_input_as_handled()
		_door_request = true # Goes out with this tick's input; the shared step moves the body.
		return
	if event.is_action_pressed("adv_interact") and not menu.visible and not transport.is_editing(owner_slot):
		var cannon_point: String = _standing_point()
		if cannon_edit_areas.has(cannon_point):
			get_viewport().set_input_as_handled()
			if not transport.edit_owners.has(cannon_point):
				transport.request_adventure_edit("open", cannon_point) # T2-D4: F at the cannon.
			return
		var lever: String = _standing_lever()
		if not lever.is_empty():
			get_viewport().set_input_as_handled()
			transport.request_lever(lever) # The Host checks the contact and toggles it.
		return
	if event.is_action_pressed("adv_edit") and not menu.visible:
		var point: String = _standing_point()
		if not point.is_empty() and not cannon_edit_areas.has(point): # Cannons open with F (T2-D4).
			get_viewport().set_input_as_handled()
			if not transport.edit_owners.has(point) and not transport.is_editing(owner_slot):
				transport.request_adventure_edit("open", point)
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if menu.visible:
			_close_menu()
		else:
			menu.show()
			menu_resume.grab_focus()


# ==========================================
# World 2 devices (W2-0): levers, pressure plates, gates. Same look as the
# single-player ones; the Host decides (online_transport.gd devices section).
# ==========================================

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
	handle.default_color = LEVER_OFF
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
	levers[String(data["id"])] = {"area": area, "handle": handle, "art_on": art_on, "art_off": art_off}


## On while a body stands on it (Host-judged).
func _add_plate(data: Dictionary) -> void:
	var width: float = float(data.get("width", 80.0))
	var area: Area2D = Area2D.new()
	area.name = "Plate_" + String(data["id"])
	area.position = data["position"]
	area.collision_layer = 0
	area.collision_mask = 2 | 16 # Players; W3-2a boxes (OBJECT_LAYER) press it too.
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(width - 8.0, 16)
	shape.shape = box
	shape.position = Vector2(0, -10)
	area.add_child(shape)
	var top: ColorRect = ColorRect.new()
	top.position = Vector2(-width * 0.5, -PLATE_HEIGHT)
	top.size = Vector2(width, PLATE_HEIGHT)
	top.color = PLATE_OFF
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(top)
	top.self_modulate.a = 0.0 # Pixel plate tile (UI-6), tinted while pressed.
	top.add_child(ART.patch("plate_tile", Rect2(Vector2(0, -4), Vector2(width, 16)), 4))
	world.add_child(area)
	plates[String(data["id"])] = {"area": area, "top": top}


## A real solid block (layer 1) while closed; open = no collision, faint.
func _add_gate(data: Dictionary) -> void:
	var rect: Rect2 = data["rect"]
	if rect.position.y <= 0.0:
		# Reaching the zone top: it goes on far above it, so no jump from a high
		# Graph clears it over the open top (Codex review W2-3a).
		rect = Rect2(rect.position.x, -RULES.ZONE_SIZE.y, rect.size.x, rect.end.y + RULES.ZONE_SIZE.y)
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
	gates.append({"rect": rect, "shape": shape, "visual": visual, "needs": PackedStringArray(data.get("needs", [])), "any": PackedStringArray(data.get("any", []))})


## Host: the requester's own body really stands at the lever.
func _lever_contact(slot: int, lever: String) -> bool:
	return levers.has(lever) and _near_device(slot, levers[lever]["area"])


## Host: the body at a 60×60 device area, with CONTACT_SLACK px to spare for
## the Client's latency (it pressed F on its own screen a few ticks earlier).
func _near_device(slot: int, area: Area2D) -> bool:
	if not _active(slot) or players[slot].call("collision_pending"):
		return false
	var offset: Vector2 = players[slot].position - (area.position + Vector2(0, -30))
	return absf(offset.x) < 45.0 + CONTACT_SLACK and absf(offset.y) < 45.0 + CONTACT_SLACK


## W3-0: a linked door as in the single player (frame, purple panel, the
## arrow of its way out, "연결 문 A"). Drawn only; judged by _in_portal.
func _add_portal(data: Dictionary) -> void:
	var id: String = data["id"]
	var center: Vector2 = (data["position"] as Vector2) + Vector2(0, -PORTAL_SIZE.y * 0.5)
	var dir: Vector2 = (data.get("dir", Vector2.RIGHT) as Vector2).normalized()
	var node: Node2D = Node2D.new()
	node.name = "Portal_" + id
	node.position = center
	var frame: ColorRect = ColorRect.new()
	frame.position = Vector2(-34, -49)
	frame.size = Vector2(68, 94)
	frame.color = Color("21384f")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(frame)
	var panel: ColorRect = ColorRect.new()
	panel.position = Vector2(-28, -43)
	panel.size = Vector2(56, 88)
	panel.color = Color("8e6bd6")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.add_child(panel)
	frame.hide() # Pixel linked door (UI-5); the arrow stays on top.
	panel.hide()
	node.add_child(ART.sprite("door_portal", 64, Vector2(0, -2)))
	var arrow: Polygon2D = Polygon2D.new() # Which way one comes out of this door.
	arrow.polygon = PackedVector2Array([dir * 18.0, dir.orthogonal() * 9.0 - dir * 6.0, -dir.orthogonal() * 9.0 - dir * 6.0])
	arrow.color = Color("fff3df")
	node.add_child(arrow)
	var label: Label = Label.new()
	label.name = "DoorLabel" # Found by name (9-3 shows the current pair on it).
	label.text = "연결 문 " + id
	label.position = Vector2(-60, -82)
	label.size = Vector2(120, 26)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("21384f"))
	node.add_child(label)
	world.add_child(node)
	portals[id] = {"center": center, "pair": String(data["pair"]), "dir": dir}


## The body's box touches the door's box.
func _in_portal(id: String, at: Vector2) -> bool:
	var gap: Vector2 = (at - (portals[id]["center"] as Vector2)).abs()
	return gap.x < PORTAL_SIZE.x * 0.5 + BODY_HALF and gap.y < PORTAL_SIZE.y * 0.5 + BODY_HALF


## The door our own player stands in, or "".
func _standing_portal() -> String:
	if portals.is_empty() or not players.has(owner_slot) or not _active(owner_slot):
		return ""
	for id: String in portals:
		if _in_portal(id, players[owner_slot].position):
			return id
	return ""


## Shared step (coop_player.door_hook, W3-0): out of the pair door, facing its
## way, at least walking speed, the horizontal speed kept until landing; a few
## steps further out when the spot in front is blocked (terrain, a closed gate
## or the other player), not at all when all are (single player rule).
func _portal_warp(body: CharacterBody2D) -> bool:
	var id: String = ""
	for door: String in portals:
		if _in_portal(door, body.position):
			id = door
			break
	if id.is_empty():
		return false
	var exit: Dictionary = portals[String(portals[id]["pair"])]
	var dir: Vector2 = exit["dir"]
	var center: Vector2 = exit["center"]
	var reach: float = (PORTAL_SIZE.x * 0.5 if absf(dir.x) > 0.5 else PORTAL_SIZE.y * 0.5) + BODY_HALF + 4.0
	if absf(dir.x) > 0.5:
		center.y += PORTAL_SIZE.y * 0.5 - BODY_HALF - 0.5 # Out on the floor in front of the door.
	var spot: Vector2 = Vector2.INF
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	for extra: float in [0.0, 20.0, 40.0]:
		var test: Vector2 = center + dir * (reach + extra)
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2.ONE * (BODY_HALF * 2.0 - 2.0)
		query.shape = square
		query.transform = Transform2D(0.0, test)
		query.collision_mask = 1 | 2 # Terrain, gates and solid Graphs; the other player.
		query.exclude = [body.get_rid()]
		if space.intersect_shape(query, 1).is_empty():
			spot = test
			break
	if not spot.is_finite():
		return false # The way out is blocked: stay.
	var speed: float = maxf(body.velocity.length(), PORTAL_MIN_SPEED)
	if not (body.get("ride") as Dictionary).is_empty():
		body.set("ride", {}) # Through a door off a wind or auto-move Graph: the ride ends here (Codex review W3-1).
		body.set("reboard_ticks", RIDE_REBOARD_TICKS)
	body.position = spot
	body.velocity = dir * speed
	body.set("flight_vx", body.velocity.x)
	body.set("snapshot_grounded", false)
	body.set("_restored_contact", true)
	body.set("warp_count", int(body.get("warp_count")) + 1)
	body.set("grab_prev", true) # User feedback 2026-10-17: the F that opened the door never takes a bomb out there.
	if int(body.get("slot")) == owner_slot and not bool(body.get("_replaying")):
		get_node("/root/GameAudio").play_sound(&"teleport")
	return true


# ------------------------------------------ W3-1 rides
# Auto-move Graphs (an edit point "kind": "auto", map-chosen) and wind paths
# (role Ctrl+R, World 3 only) work as in the single player. They are the
# body's ride_rules: called inside coop_player.simulate(), on the Host, in the
# prediction and in its replay alike; the ride is snapshot state. A rider stops
# behind the other player instead of passing it (user decision 2026-10-16).

const RIDE_SPEED: float = OBJECT_RULES.RIDE_SPEED
const RIDE_HOP: Vector2 = OBJECT_RULES.RIDE_HOP
const RIDE_JUMP_SPEED: float = OBJECT_RULES.RIDE_JUMP_SPEED
const RIDE_JUMP_MAX_UP: float = OBJECT_RULES.RIDE_JUMP_MAX_UP
const RIDE_REBOARD_TICKS: int = OBJECT_RULES.RIDE_REBOARD_TICKS
const AUTO_COLOR: Color = Color("247b72")
const WIND_SPEED: float = OBJECT_RULES.WIND_SPEED
const WIND_REACH: float = OBJECT_RULES.WIND_REACH
const WIND_LIFT: Vector2 = OBJECT_RULES.WIND_LIFT
const WIND_LEAVE_UP: float = OBJECT_RULES.WIND_LEAVE_UP
var wind_marks: Dictionary[String, Array] = {} # Wind Graph id -> flowing chevrons.


## World 3 zones: auto-move Graphs and the wind role.
func _rides_here() -> bool:
	return RULES.world_of(int(zone_id.get_slice("-", 0))) >= 3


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


func _up_of(along: Vector2) -> Vector2:
	return Vector2(along.y, -along.x)


## Terrain right under the body's feet.
func _support_colliders(center: Vector2) -> Array[Object]:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var strip: RectangleShape2D = RectangleShape2D.new()
	strip.size = Vector2(BODY_HALF * 2.0 - 4.0, 6.0)
	query.shape = strip
	query.transform = Transform2D(0.0, center + Vector2(0, BODY_HALF + 1.0))
	query.collision_mask = 1
	var found: Array[Object] = []
	for hit: Dictionary in world.get_world_2d().direct_space_state.intersect_shape(query, 8):
		found.append(hit["collider"])
	return found


## The other player at this spot: the rider waits behind it.
## The next ride spot is taken by the other player, or by a wall / gate / other
## Graph (user report 2026-10-18: riders went through walls): the rider waits
## there until it jumps off. Same rule as the single player (docs/rules).
func _ride_blocked(body: CharacterBody2D, spot: Vector2, graph: GraphPlatform = null) -> bool:
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var square: RectangleShape2D = RectangleShape2D.new()
	square.size = Vector2.ONE * (BODY_HALF * 2.0 - 2.0)
	query.shape = square
	query.transform = Transform2D(0.0, spot)
	query.collision_mask = 2
	query.exclude = [body.get_rid()]
	if not world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
		return true
	if graph == null:
		return false
	square.size = Vector2.ONE * 8.0 # Walls: the body's center, so grazing a corner is fine (as single).
	query.collision_mask = 1
	query.exclude = [body.get_rid(), graph.collision_body.get_rid()]
	return not world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty()


## After a normal step: touching an auto-move Graph from above boards it (the
## way the body was going); otherwise a body near a wind path is caught.
func try_board(body: CharacterBody2D, before: Vector2, steering: bool) -> void:
	if int(body.get("reboard_ticks")) > 0 or not (body.get("ride") as Dictionary).is_empty():
		return
	var touched: Array[Object] = _support_colliders(body.position)
	for index: int in range(body.get_slide_collision_count()):
		var contact: KinematicCollision2D = body.get_slide_collision(index)
		if contact.get_normal().y < -0.1:
			touched.append(contact.get_collider())
	for id: String in point_kinds:
		if point_kinds[id] != "auto" or not edit_graphs.has(id):
			continue
		var graph: GraphPlatform = edit_graphs[id]
		if not graph.visible or not touched.has(graph.collision_body):
			continue
		var u: float = clampf((body.position.x - graph.position.x) / RULES.PIXELS_PER_UNIT, graph.get_effective_x_min(), graph.get_effective_x_max())
		var slope: Vector2 = _graph_slope(graph, u)
		if not slope.is_finite() or slope.length() < 0.001:
			continue
		var direction: float = signf(before.x) if absf(before.x) > 1.0 else float(body.get("facing"))
		body.set("ride", {"id": id, "u": u, "dir": direction, "wind": false})
		return
	if not steering and not bool(body.get("wind_lock")):
		var hit: Dictionary = _wind_spot(body.position)
		if not hit.is_empty():
			body.set("ride", {"id": hit["id"], "u": hit["u"], "dir": 1.0, "wind": true})


## The nearest float spot of any wind path within WIND_REACH: {id, u}, or empty.
func _wind_spot(center: Vector2) -> Dictionary:
	var found: Dictionary = {}
	var best: float = WIND_REACH
	for id: String in wind_marks:
		var graph: GraphPlatform = edit_graphs[id]
		if not graph.visible:
			continue
		var high: float = graph.get_effective_x_max() - 0.02
		var near: float = (center.x - graph.position.x) / RULES.PIXELS_PER_UNIT
		var u: float = maxf(near - 1.0, graph.get_effective_x_min())
		while u <= minf(near + 1.0, high):
			var at: Vector2 = _graph_local(graph, u)
			if at.is_finite():
				var gap: float = (graph.position + at + WIND_LIFT).distance_to(center)
				var slope: Vector2 = _graph_slope(graph, u)
				if gap <= best and slope.is_finite() and slope.length() > 0.001:
					best = gap
					found = {"id": id, "u": u}
			u += 0.05
	return found


## One riding step. Auto-move: along the Graph at RIDE_SPEED either way, a jump
## leaves along its normal, an end hops off forward. Wind: from the pencil end
## to the far end without gravity, a jump lets go, the far end pushes on.
func step_ride(body: CharacterBody2D, delta: float, jump: bool) -> void:
	var ride: Dictionary = body.get("ride")
	var id: String = ride["id"]
	if not edit_graphs.has(id):
		end_ride(body, body.velocity)
		return
	var graph: GraphPlatform = edit_graphs[id]
	var wind: bool = bool(ride.get("wind", false))
	var u: float = ride["u"]
	var direction: float = 1.0 if wind else float(ride["dir"])
	var speed: float = WIND_SPEED if wind else RIDE_SPEED
	var slope: Vector2 = _graph_slope(graph, u)
	if not graph.visible or not slope.is_finite() or slope.length() < 0.001 or (wind and not wind_marks.has(id)):
		end_ride(body, body.velocity)
		return
	var along: Vector2 = slope.normalized()
	if jump:
		if wind:
			end_ride(body, along * WIND_SPEED + Vector2(0, -WIND_LEAVE_UP))
		else:
			var leap: Vector2 = along * RIDE_SPEED * direction + _up_of(along) * RIDE_JUMP_SPEED
			leap.y = maxf(leap.y, -RIDE_JUMP_MAX_UP)
			end_ride(body, leap)
			if int(body.get("slot")) == owner_slot and not bool(body.get("_replaying")):
				get_node("/root/GameAudio").play_sound(&"jump")
		return
	var low: float = graph.get_effective_x_min()
	var high: float = graph.get_effective_x_max()
	var next: float = clampf(u + direction * speed * delta / slope.length(), low, high)
	var at: Vector2 = _graph_local(graph, next)
	if not at.is_finite():
		end_ride(body, along * WIND_SPEED if wind else Vector2(RIDE_HOP.x * direction, RIDE_HOP.y))
		return
	if wind and next >= high:
		end_ride(body, along * WIND_SPEED)
		return
	slope = _graph_slope(graph, next)
	if slope.is_finite() and slope.length() > 0.001:
		along = slope.normalized()
	var up: Vector2 = _up_of(along)
	# Auto-move: the 30×30 body rests on the line (its support distance along the normal).
	var spot: Vector2 = graph.position + at + (WIND_LIFT if wind else up * (BODY_HALF * (absf(up.x) + absf(up.y)) + 0.5))
	if _ride_blocked(body, spot, graph):
		body.velocity = Vector2.ZERO # The other player or a wall is in the way: wait behind it.
		return
	body.position = spot
	body.velocity = along * speed * direction
	ride["u"] = next
	if not wind and ((direction > 0.0 and next >= high) or (direction < 0.0 and next <= low)):
		end_ride(body, Vector2(RIDE_HOP.x * direction, RIDE_HOP.y))


## Leaving a ride: the next step reads "not grounded", no stale jump timers,
## the horizontal speed kept until landing, a short wait before boarding again
## and no snag on the Graph just left.
func end_ride(body: CharacterBody2D, velocity: Vector2) -> void:
	release_left(body)
	var id: String = (body.get("ride") as Dictionary).get("id", "")
	if edit_graphs.has(id):
		body.add_collision_exception_with(edit_graphs[id].collision_body)
		body.set("ride_left", id)
	body.set("ride", {})
	body.set("snapshot_grounded", false)
	body.set("_restored_contact", true)
	body.set("sp_coyote_left", 0.0)
	body.set("sp_jump_buffer_left", 0.0)
	body.velocity = velocity
	body.set("flight_vx", velocity.x)
	body.set("reboard_ticks", RIDE_REBOARD_TICKS)


func release_left(body: CharacterBody2D) -> void:
	var id: String = body.get("ride_left")
	if edit_graphs.has(id):
		body.remove_collision_exception_with(edit_graphs[id].collision_body)
	body.set("ride_left", "")


## Client replay: the Host's ride state (and the Graph-end exception with it).
func restore_ride(body: CharacterBody2D, state: Dictionary) -> void:
	_restore_carry(body, state)
	var slot: int = int(body.get("slot"))
	if transport.role == "client" and clones.has(slot) and not (transport.clone_states.get(slot, {}) as Dictionary).is_empty():
		var host_clone: Dictionary = transport.clone_states[slot]
		_own_clone_state = host_clone.duplicate(true) # The replay starts with the Host's clone.
		_place_own_clone(slot, Vector2(host_clone["position"][0], host_clone["position"][1]))
	release_left(body)
	body.set("ride", (state.get("ride", {}) as Dictionary).duplicate())
	body.set("reboard_ticks", int(state.get("reboard", 0)))
	var id: String = String(state.get("left", ""))
	if edit_graphs.has(id):
		body.add_collision_exception_with(edit_graphs[id].collision_body)
		body.set("ride_left", id)


## Wind role: no ground, a thin pale line with chevrons flowing along it.
func _make_wind(id: String, graph: GraphPlatform) -> void:
	graph.deactivate_collision()
	graph.graph_color = Color(ROLE_COLORS["wind"], 0.55)
	graph.line_width = 3.0
	_rebuild_lines(graph, 0, 0)
	var marks: Array[Node2D] = []
	for index: int in range(6):
		var mark: Line2D = Line2D.new()
		mark.points = PackedVector2Array([Vector2(-6, -6), Vector2(2, 0), Vector2(-6, 6)])
		mark.width = 3.0
		mark.default_color = ROLE_COLORS["wind"]
		world.add_child(mark)
		marks.append(mark)
	wind_marks[id] = marks


func _clear_wind(id: String) -> void:
	if wind_marks.has(id):
		for mark: Node2D in wind_marks[id]:
			mark.queue_free()
		wind_marks.erase(id)


func _flow_wind() -> void:
	var clock: float = Time.get_ticks_msec() / 1000.0
	for id: String in wind_marks:
		var graph: GraphPlatform = edit_graphs[id]
		var low: float = graph.get_effective_x_min()
		var span: float = maxf(graph.get_effective_x_max() - low, 0.01)
		var marks: Array = wind_marks[id]
		for index: int in range(marks.size()):
			var mark: Node2D = marks[index]
			var u: float = low + fposmod(clock * 3.0 + span * index / marks.size(), span)
			var at: Vector2 = _graph_local(graph, u)
			var slope: Vector2 = _graph_slope(graph, u)
			mark.visible = graph.visible and at.is_finite() and slope.is_finite()
			if mark.visible:
				mark.position = graph.position + at
				mark.rotation = slope.angle()


# ------------------------------------------ W3-2a boxes
# Boxes as in the single player (user decision 2026-10-16): on the Host real
# rigid bodies (no rotation, OBJECT_LAYER, hitting terrain, Graphs, gates,
# each other and the players), and on both peers a kinematic solid copy on
# TOP_LAYER the players stand on and are stopped by (the bodies never touch
# the rigid box itself, so nothing presses a player into the floor). The Client
# never simulates a box: it draws the Host's 20Hz positions; only the box our
# own body holds overhead is predicted with it (the holder's `carry`). A held
# box stays solid on top, so the partner can stand on it (user decision).

const OBJECT_LAYER: int = 16
const TOP_LAYER: int = 8
const BOX_SIZE: float = OBJECT_RULES.BOX_SIZE
const CARRY_LIFT: float = OBJECT_RULES.CARRY_LIFT
const REACH_X: float = OBJECT_RULES.REACH_X
const REACH_Y: float = OBJECT_RULES.REACH_Y
const BOX_PUSH_SPEED: float = OBJECT_RULES.BOX_PUSH_SPEED
const THROW_SPEED: Vector2 = OBJECT_RULES.THROW_SPEED
const THROW_TICKS: int = OBJECT_RULES.THROW_TICKS
const CARRY_EASY_SLOPE: float = OBJECT_RULES.CARRY_EASY_SLOPE
const CARRY_STEEP_FACTOR: float = OBJECT_RULES.CARRY_STEEP_FACTOR
const OBJECT_PORTAL_TICKS: int = 20
# {home, rigid (Host), node (picture), top, carrier, thrown, door_wait, wind}
var boxes: Array[Dictionary] = []
var _box_homes: Array[Vector2] = []


func _add_box(at: Vector2, bomb: bool = false) -> void:
	var picture: Node2D
	var rigid: RigidBody2D = null
	if transport != null and transport.role == "host":
		rigid = RigidBody2D.new()
		rigid.name = "Box%d" % boxes.size()
		rigid.position = at
		rigid.collision_layer = OBJECT_LAYER
		rigid.collision_mask = 1 | OBJECT_LAYER | 2
		rigid.lock_rotation = true
		rigid.can_sleep = false
		rigid.freeze_mode = RigidBody2D.FREEZE_MODE_KINEMATIC
		var material: PhysicsMaterial = PhysicsMaterial.new()
		material.friction = 1.0
		material.bounce = 0.05
		rigid.physics_material_override = material
		var shape: CollisionShape2D = CollisionShape2D.new()
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2(BOX_SIZE, BOX_SIZE)
		shape.shape = square
		rigid.add_child(shape)
		picture = rigid
	else:
		picture = Node2D.new()
		picture.name = "Box%d" % boxes.size()
		picture.position = at
	picture.z_index = 1 # In front of doors and devices.
	if bomb:
		_draw_bomb(picture)
	else:
		var crate: ColorRect = ColorRect.new()
		crate.position = Vector2(-BOX_SIZE * 0.5, -BOX_SIZE * 0.5)
		crate.size = Vector2(BOX_SIZE, BOX_SIZE)
		crate.color = Color("c4965f")
		crate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crate.hide() # Pixel crate below (UI-5).
		picture.add_child(crate)
		picture.add_child(ART.sprite("box", BOX_SIZE))
	world.add_child(picture)
	var top: AnimatableBody2D = AnimatableBody2D.new()
	top.name = picture.name + "Solid"
	top.collision_layer = TOP_LAYER
	top.collision_mask = 0
	top.sync_to_physics = false # Moved every physics step.
	var top_shape: CollisionShape2D = CollisionShape2D.new()
	var solid: RectangleShape2D = RectangleShape2D.new()
	solid.size = Vector2(BOX_SIZE - 2.0, BOX_SIZE - 4.0)
	top_shape.shape = solid
	top_shape.position = Vector2(0, -2.0) # Top flush with the box, bottom 4px up.
	top.add_child(top_shape)
	top.position = at
	world.add_child(top)
	if bomb and rigid != null:
		rigid.contact_monitor = true # A launched bomb goes off on its first contact.
		rigid.max_contacts_reported = 2
	boxes.append({"home": at, "rigid": rigid, "node": picture, "top": top, "carrier": 0, "thrown": 0, "door_wait": 0, "wind": false, "bomb": bomb, "flying": 0, "away": 0})


## Where a box is now: the Host's rigid body; on the Client over the head of
## the body holding it, else the Host's last snapshot.
func _box_at(index: int) -> Vector2:
	var box: Dictionary = boxes[index]
	if box["rigid"] != null:
		return (box["rigid"] as RigidBody2D).position
	var carrier: int = _box_carrier(index)
	if carrier != 0 and players.has(carrier):
		return players[carrier].position + Vector2(0, -CARRY_LIFT)
	var states: Array = transport.object_states
	if index < states.size():
		return Vector2(float(states[index][0]), float(states[index][1]))
	return box["home"]


## Who holds a box (0 = nobody). On the Client our own predicted carry comes
## first, then the Host's word (its "ours" is over once we let go).
func _box_carrier(index: int) -> int:
	if transport.role == "host":
		return int(boxes[index]["carrier"])
	if players.has(owner_slot) and int(players[owner_slot].get("carry")) == index:
		return owner_slot
	var states: Array = transport.object_states
	var host_carrier: int = int(states[index][2]) if index < states.size() else 0
	return 0 if host_carrier == owner_slot else host_carrier


## F here works a door, lever or device first: no box is taken.
func _f_device_at(body: CharacterBody2D) -> bool:
	if _clone_device_at(body) >= 0:
		return true
	for id: String in portals:
		if _in_portal(id, body.position):
			return true
	for id: String in levers:
		if (levers[id]["area"] as Area2D).overlaps_body(body):
			return true
	for id: String in dials:
		if (dials[id]["area"] as Area2D).overlaps_body(body):
			return true
	for id: String in repairs:
		if (repairs[id]["area"] as Area2D).overlaps_body(body):
			return true
	return false


## The nearest free box within reach, or -1.
func _reachable_box(body: CharacterBody2D) -> int:
	var best: int = -1
	var best_distance: float = INF
	for index: int in range(boxes.size()):
		if _box_carrier(index) != 0 or int(boxes[index].get("own", 0)) > 0:
			continue
		var offset: Vector2 = _box_at(index) - body.position
		if absf(offset.x) <= REACH_X and absf(offset.y) <= REACH_Y and offset.length() < best_distance:
			best = index
			best_distance = offset.length()
	return best


## Shared step (coop_player.ride_rules): an uphill carry or push is slower, from
## a slope of 0.1 down to 15 % at slope 1.0; in the air the take-off slope still
## counts toward its uphill side (single-player rule, kept as body state).
func carry_factor(body: CharacterBody2D, axis: float) -> float:
	return (_box_factor(body, axis) if not boxes.is_empty() else 1.0) * (_ball_push_factor(body, axis) if not balls.is_empty() else 1.0)


## W3-2b: walking straight into a ball that is not held slows a little (it is
## kicked ahead, _step_balls); with a box right in front of it, to the box push speed.
func _ball_push_factor(body: CharacterBody2D, axis: float) -> float:
	if not body.is_on_floor():
		return 1.0
	for index: int in range(balls.size()):
		if _ball_holder(index) != 0:
			continue
		var offset: Vector2 = _ball_at(index) - body.position
		if signf(offset.x) == signf(axis) and absf(offset.x) <= BODY_HALF + BALL_RADIUS + 3.0 and absf(offset.y + 3.0) < 14.0:
			for box: int in range(boxes.size()):
				var ahead: Vector2 = _box_at(box) - _ball_at(index)
				if _box_carrier(box) == 0 and signf(ahead.x) == signf(axis) and absf(ahead.x) <= BALL_RADIUS + BOX_SIZE * 0.5 + 3.0 and absf(ahead.y + 3.0) < 16.0:
					return BOX_PUSH_SPEED / 250.0
			return BALL_PUSH_FACTOR
	return 1.0


func _box_factor(body: CharacterBody2D, axis: float) -> float:
	if int(body.get("carry")) < 0:
		body.set("carry_air", [1.0, 0.0, 1.0])
		if not body.is_on_floor():
			return 1.0
		var floor_normal: Vector2 = body.get_floor_normal()
		if floor_normal.x * axis >= 0.0 or absf(floor_normal.y) < 0.001 or _box_ahead(body, axis) < 0:
			return 1.0
		return _box_slope_factor(absf(floor_normal.x / floor_normal.y))
	if float(body.get("flight_vx")) != 0.0:
		body.set("carry_air", [1.0, 0.0, 1.0])
		return 1.0
	if body.is_on_floor():
		var normal: Vector2 = body.get_floor_normal()
		var uphill: float = -signf(normal.x) if absf(normal.y) > 0.001 else 0.0
		var slope: float = absf(normal.x / normal.y) if absf(normal.y) > 0.001 else 0.0
		var factor: float = _box_slope_factor(slope)
		body.set("carry_air", [factor, uphill, absf(normal.y)])
		return factor if uphill != 0.0 and signf(axis) == uphill else 1.0
	var air: Array = body.get("carry_air")
	if float(air[0]) >= 1.0 or float(air[1]) == 0.0 or signf(axis) != float(air[1]):
		return 1.0
	return float(air[0]) * float(air[2])


func _box_slope_factor(slope: float) -> float:
	return lerpf(1.0, CARRY_STEEP_FACTOR, clampf((slope - CARRY_EASY_SLOPE) / (1.0 - CARRY_EASY_SLOPE), 0.0, 1.0))


## The free box right in front of a walking body (higher up on a slope), or -1.
func _box_ahead(body: CharacterBody2D, axis: float) -> int:
	var normal: Vector2 = body.get_floor_normal()
	var rise: float = absf(normal.x / normal.y) if absf(normal.y) > 0.001 else 0.0
	for index: int in range(boxes.size()):
		if _box_carrier(index) != 0:
			continue
		var offset: Vector2 = _box_at(index) - body.position
		if signf(offset.x) == signf(axis) and absf(offset.x) <= BODY_HALF + BOX_SIZE * 0.5 + 3.0 and absf(offset.y + 5.0) < 12.0 + absf(offset.x) * rise:
			return index
	return -1


## Shared step, after moving: an F press takes the nearest free box overhead
## (not at a door, lever or device); letting go puts it down in front (else
## behind, else straight down), or throws it the arrow's way in the air. The
## Host moves the rigid box; the Client only changes its own carry.
func carry_step(body: CharacterBody2D, grab: bool, aim: float, _jump: bool = false) -> void:
	if boxes.is_empty() and balls.is_empty() and clone_devices.is_empty():
		return
	var downed: bool = _downed(int(body.get("slot")))
	var pressed: bool = grab and not bool(body.get("grab_prev")) and not downed
	body.set("grab_prev", grab) # F still held when getting up is no new press.
	if downed:
		grab = false # T3-F2: a downed body takes no bomb or box and lets go of one.
	if pressed and transport.role == "host" and players.values().has(body):
		var device: int = _clone_device_at(body)
		if device >= 0:
			_make_clone(int(body.get("slot")), device) # W3-3: Host-made, shown on the next snapshot.
			return
	var held: int = int(body.get("carry"))
	if held >= 0:
		if not grab:
			_let_go(body, held, aim)
		return
	if int(body.get("hold_ball")) >= 0:
		# User request 2026-10-17: a ball is held overhead like a box; F up puts
		# it down in front, or throws it the arrow's way (on the floor too).
		if not grab:
			_release_ball(body, aim, true)
		return
	if pressed and not _f_device_at(body):
		var near_ball: int = _reachable_ball(body) if _reachable_box(body) < 0 else -1
		if near_ball >= 0:
			body.set("hold_ball", near_ball)
			if transport.role == "host":
				var held_ball: RigidBody2D = balls[near_ball]["rigid"]
				balls[near_ball]["holder"] = int(body.get("slot"))
				balls[near_ball]["wind"] = false
				held_ball.gravity_scale = 1.0
				held_ball.freeze = true
				held_ball.collision_layer = 0 # Overhead: touches nothing.
				held_ball.collision_mask = 0
				_place_ball(near_ball, body.position + Vector2(0, -CARRY_LIFT), Vector2.ZERO)
			return
		var index: int = _reachable_box(body)
		if index >= 0:
			body.set("carry", index)
			body.add_collision_exception_with(boxes[index]["top"]) # Never its own ceiling.
			if transport.role == "host":
				var rigid: RigidBody2D = boxes[index]["rigid"]
				boxes[index]["carrier"] = int(body.get("slot"))
				boxes[index]["wind"] = false
				rigid.gravity_scale = 1.0
				rigid.freeze = true
				rigid.collision_layer = 0 # Overhead: only its solid top counts.
				rigid.collision_mask = 0
				_place_box(index, body.position + Vector2(0, -CARRY_LIFT), Vector2.ZERO)


func _let_go(body: CharacterBody2D, index: int, aim: float) -> void:
	body.set("carry", -1)
	body.remove_collision_exception_with(boxes[index]["top"])
	if transport.role != "host":
		return
	boxes[index]["carrier"] = 0
	var rigid: RigidBody2D = boxes[index]["rigid"]
	rigid.collision_layer = OBJECT_LAYER
	rigid.collision_mask = 1 | OBJECT_LAYER | 2
	rigid.freeze = false
	if not body.is_on_floor() and aim != 0.0:
		_place_box(index, rigid.position, Vector2(signf(aim) * THROW_SPEED.x, THROW_SPEED.y) + body.velocity * 0.5)
		boxes[index]["thrown"] = THROW_TICKS
		if int(body.get("slot")) == owner_slot:
			get_node("/root/GameAudio").play_sound(&"jump")
		return
	var spot: Vector2 = rigid.position
	var facing: float = float(body.get("facing"))
	for side: float in [facing, -facing]:
		var at: Vector2 = body.position + Vector2(side * (BODY_HALF + BOX_SIZE * 0.5 + 4.0), -5.0)
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2(BOX_SIZE - 2.0, BOX_SIZE - 2.0)
		query.shape = square
		query.transform = Transform2D(0.0, at)
		query.collision_mask = 1 | OBJECT_LAYER | 2 | TOP_LAYER
		query.exclude = [rigid.get_rid(), (boxes[index]["top"] as AnimatableBody2D).get_rid()]
		if world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			spot = at
			break
	_place_box(index, spot, Vector2.ZERO)


## The holder holds nothing. A respawn or swap drops the ball where it is
## (Host); an F release (`put`) throws it the arrow's way, else sets it down
## in front (else behind, else where it is).
func _release_ball(body: CharacterBody2D, aim: float = 0.0, put: bool = false) -> void:
	var ball: int = int(body.get("hold_ball"))
	body.set("hold_ball", -1)
	if transport.role != "host" or ball < 0 or ball >= balls.size() or int(balls[ball]["holder"]) != int(body.get("slot")):
		return
	balls[ball]["holder"] = 0
	var rigid: RigidBody2D = balls[ball]["rigid"]
	rigid.collision_layer = OBJECT_LAYER
	rigid.collision_mask = 1 | OBJECT_LAYER | 2
	rigid.freeze = false
	if not put:
		return
	if aim != 0.0:
		_place_ball(ball, rigid.position, Vector2(signf(aim) * BALL_THROW_SPEED.x, BALL_THROW_SPEED.y) + body.velocity * 0.5)
		if int(body.get("slot")) == owner_slot:
			get_node("/root/GameAudio").play_sound(&"jump")
		return
	var spot: Vector2 = rigid.position
	var facing: float = float(body.get("facing"))
	for side: float in [facing, -facing]:
		var at: Vector2 = body.position + Vector2(side * (BODY_HALF + BALL_RADIUS + 4.0), BODY_HALF - BALL_RADIUS - 1.0)
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = BALL_RADIUS - 1.0
		query.shape = circle
		query.transform = Transform2D(0.0, at)
		query.collision_mask = 1 | OBJECT_LAYER | 2 | TOP_LAYER
		query.exclude = [rigid.get_rid()]
		if world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
			spot = at
			break
	_place_ball(ball, spot, Vector2(body.velocity.x * 0.5, 0.0))


## A respawn or reset: the body holds nothing (the Host frees the box where it is).
func release_carry(body: CharacterBody2D) -> void:
	if int(body.get("hold_ball")) >= 0:
		_release_ball(body)
	var held: int = int(body.get("carry"))
	if held < 0 or held >= boxes.size():
		return
	body.remove_collision_exception_with(boxes[held]["top"])
	body.set("carry", -1)
	if transport.role == "host" and int(boxes[held]["carrier"]) == int(body.get("slot")):
		boxes[held]["carrier"] = 0
		var rigid: RigidBody2D = boxes[held]["rigid"]
		rigid.collision_layer = OBJECT_LAYER
		rigid.collision_mask = 1 | OBJECT_LAYER | 2
		rigid.freeze = false


## Client replay: the Host's carry state (and the own-top exception with it).
func _restore_carry(body: CharacterBody2D, state: Dictionary) -> void:
	var before: int = int(body.get("carry"))
	if before >= 0 and before < boxes.size():
		body.remove_collision_exception_with(boxes[before]["top"])
	var held: int = int(state.get("carry", -1))
	if held >= boxes.size():
		held = -1
	body.set("carry", held)
	var ball: int = int(state.get("ball", -1))
	body.set("hold_ball", ball if ball < balls.size() else -1)
	body.set("grab_prev", bool(state.get("grab_prev", false)))
	body.set("carry_air", (state.get("carry_air", [1.0, 0.0, 1.0]) as Array).duplicate())
	if held >= 0:
		body.add_collision_exception_with(boxes[held]["top"])


func _place_box(index: int, at: Vector2, velocity: Vector2) -> void:
	var rigid: RigidBody2D = boxes[index]["rigid"]
	rigid.global_position = at
	PhysicsServer2D.body_set_state(rigid.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, at))
	rigid.linear_velocity = velocity
	rigid.angular_velocity = 0.0
	(boxes[index]["top"] as AnimatableBody2D).position = at


## Host, after both bodies moved: held boxes ride overhead, walking into a box
## pushes it, boxes keep their heavy speed limit, go through linked doors,
## float in a wind and come back home when lost (single-player rules).
func _step_boxes(axes: Dictionary) -> void:
	for index: int in range(boxes.size()):
		var box: Dictionary = boxes[index]
		var rigid: RigidBody2D = box["rigid"]
		var carrier: int = int(box["carrier"])
		if carrier >= BOMB_AWAY:
			continue # W3-4a: a launched or exploded bomb (_step_bombs).
		if int(box["flying"]) > 0:
			continue # Launched: _step_bombs follows it.
		if carrier != 0:
			if not _active(carrier):
				release_carry(players[carrier]) # Gone into the exit door: let go.
			else:
				_place_box(index, players[carrier].position + Vector2(0, -CARRY_LIFT), Vector2.ZERO)
				continue
		box["thrown"] = maxi(0, int(box["thrown"]) - 1)
		box["door_wait"] = maxi(0, int(box["door_wait"]) - 1)
		if not bool(box["wind"]) and int(box["thrown"]) == 0 and absf(rigid.linear_velocity.x) > BOX_PUSH_SPEED:
			rigid.linear_velocity.x = signf(rigid.linear_velocity.x) * BOX_PUSH_SPEED
		var lost: bool = rigid.position.y > RULES.FALL_DEATH_Y + 40.0
		for trap: Area2D in trap_areas:
			lost = lost or trap.overlaps_body(rigid)
		if lost:
			_place_box(index, box["home"], Vector2.ZERO)
			continue
		_box_through_door(index)
		_box_in_wind(index)
		(box["top"] as AnimatableBody2D).position = rigid.position
	for slot: int in [1, 2]:
		var axis: float = axes[slot]
		if axis == 0.0 or not _active(slot) or not players[slot].is_on_floor() or int(players[slot].get("carry")) >= 0 or transport.is_editing(slot):
			continue
		var ahead: int = _box_ahead(players[slot], axis)
		if ahead >= 0:
			var normal: Vector2 = players[slot].get_floor_normal()
			var factor: float = 1.0
			if normal.x * axis < 0.0 and absf(normal.y) > 0.001:
				factor = _box_slope_factor(absf(normal.x / normal.y))
			(boxes[ahead]["rigid"] as RigidBody2D).linear_velocity.x = signf(axis) * BOX_PUSH_SPEED * factor
	_lift_on_boxes([1, 2])


## A box touching a linked door comes out of its pair (Host), like a body.
func _box_through_door(index: int) -> void:
	var box: Dictionary = boxes[index]
	if portals.is_empty() or int(box["door_wait"]) > 0:
		return
	var rigid: RigidBody2D = box["rigid"]
	for id: String in portals:
		var gap: Vector2 = (rigid.position - (portals[id]["center"] as Vector2)).abs()
		if gap.x < PORTAL_SIZE.x * 0.5 + BOX_SIZE * 0.5 and gap.y < PORTAL_SIZE.y * 0.5 + BOX_SIZE * 0.5:
			var exit: Dictionary = portals[String(portals[id]["pair"])]
			var dir: Vector2 = exit["dir"]
			var center: Vector2 = exit["center"]
			var half: float = BOX_SIZE * 0.5
			if absf(dir.x) > 0.5:
				center.y += PORTAL_SIZE.y * 0.5 - half - 0.5
			var spot: Vector2 = center + dir * ((PORTAL_SIZE.x * 0.5 if absf(dir.x) > 0.5 else PORTAL_SIZE.y * 0.5) + half + 4.0)
			var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
			var square: RectangleShape2D = RectangleShape2D.new()
			square.size = Vector2.ONE * (BOX_SIZE - 2.0)
			query.shape = square
			query.transform = Transform2D(0.0, spot)
			query.collision_mask = 1 | OBJECT_LAYER | 2
			query.exclude = [rigid.get_rid()]
			if world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
				_place_box(index, spot, dir * maxf(rigid.linear_velocity.length(), PORTAL_MIN_SPEED))
				box["door_wait"] = OBJECT_PORTAL_TICKS
			return


## A box near a wind path floats along it without gravity (Host).
func _box_in_wind(index: int) -> void:
	var box: Dictionary = boxes[index]
	var rigid: RigidBody2D = box["rigid"]
	var hit: Dictionary = {}
	if not wind_marks.is_empty():
		hit = _wind_spot(rigid.position + Vector2(0, BOX_SIZE * 0.5 + 3.0 + WIND_LIFT.y))
	if not hit.is_empty():
		var graph: GraphPlatform = edit_graphs[String(hit["id"])]
		var u: float = hit["u"]
		var at: Vector2 = graph.position + _graph_local(graph, u) + Vector2(0, -BOX_SIZE * 0.5 - 3.0)
		rigid.gravity_scale = 0.0
		rigid.linear_velocity = _graph_slope(graph, u).normalized() * WIND_SPEED + (at - rigid.position) * 8.0
		box["wind"] = true
	elif bool(box["wind"]):
		box["wind"] = false
		rigid.gravity_scale = 1.0


## A body resting on a held box is lifted with it (the holder's jump), like a
## partner on a head (_settle_stack). Host: both bodies; Client: our own.
func _lift_on_boxes(slots: Array) -> void:
	for index: int in range(boxes.size()):
		var carrier: int = _box_carrier(index)
		if carrier == 0 or carrier >= BOMB_AWAY:
			continue
		var top: AnimatableBody2D = boxes[index]["top"]
		var top_y: float = top.position.y - BOX_SIZE * 0.5
		for slot: int in slots:
			if slot == carrier or not _active(slot) or transport.is_editing(slot):
				continue
			var body: CharacterBody2D = players[slot]
			var gap: float = top_y - (body.position.y + BODY_HALF)
			if absf(body.position.x - top.position.x) < BOX_SIZE * 0.5 + BODY_HALF - 2.0 and gap < -0.5 and gap > -14.0:
				body.add_collision_exception_with(top)
				body.move_and_collide(Vector2(0, gap))
				body.remove_collision_exception_with(top)
				body.velocity.y = minf(body.velocity.y, 0.0)


## Host joint reset: every box back home, held by nobody.
func _reset_boxes() -> void:
	for index: int in range(boxes.size()):
		var box: Dictionary = boxes[index]
		box["carrier"] = 0
		box["flying"] = 0
		box["away"] = 0
		(box["node"] as Node2D).visible = true
		((box["top"] as AnimatableBody2D).get_child(0) as CollisionShape2D).disabled = false # Codex review W3-4a: a reset while away.
		(box["rigid"] as RigidBody2D).gravity_scale = 1.0
		box["thrown"] = 0
		box["door_wait"] = 0
		box["wind"] = false
		var rigid: RigidBody2D = box["rigid"]
		rigid.collision_layer = OBJECT_LAYER
		rigid.collision_mask = 1 | OBJECT_LAYER | 2
		rigid.gravity_scale = 1.0
		_end_arc(box) # Codex review: a joint death mid-arc leaves no arc settings behind.
		rigid.freeze = false
		_place_box(index, box["home"], Vector2.ZERO)


## Host snapshot: [x, y, holder] per box, then [x, y, holder, roll] per ball.
func _box_states() -> Array:
	var states: Array = []
	for box: Dictionary in boxes:
		var at: Vector2 = (box["rigid"] as RigidBody2D).position
		states.append([snappedf(at.x, 0.1), snappedf(at.y, 0.1), int(box["carrier"])]) # Shown only: 0.1 px keeps the packet small.
	for ball: Dictionary in balls:
		var rigid: RigidBody2D = ball["rigid"]
		states.append([snappedf(rigid.position.x, 0.1), snappedf(rigid.position.y, 0.1), int(ball["holder"]), snappedf(wrapf(rigid.rotation, -PI, PI), 0.01)])
	return states


## Client: each box's solid top where the Host last put it, or over the head
## of the body holding it (ours predicted, the partner's at its latest spot).
func _sync_client_boxes() -> void:
	for index: int in range(boxes.size()):
		var top: AnimatableBody2D = boxes[index]["top"]
		top.position = _box_at(index)
		(top.get_child(0) as CollisionShape2D).disabled = _box_carrier(index) >= BOMB_AWAY


## Client picture: a held box over the holder's drawn body, a free one eased
## toward the Host's spot (rendering only).
func _draw_client_boxes(delta: float) -> void:
	for index: int in range(boxes.size()):
		var picture: Node2D = boxes[index]["node"]
		var carrier: int = _box_carrier(index)
		picture.visible = carrier != BOMB_AWAY
		if carrier != 0 and players.has(carrier):
			var drawn: Node2D = players[carrier].get("visual")
			picture.position = drawn.global_position - world.global_position + Vector2(0, -CARRY_LIFT)
		else:
			var target: Vector2 = _box_at(index)
			picture.position = target if picture.position.distance_to(target) > 120.0 else picture.position.lerp(target, 1.0 - exp(-delta * 18.0))


# ------------------------------------------ W3-2b balls
# A Host rigid ball rolls and bounces, is kicked ahead by a body walking into
# it and rides overhead while F is held, like a box (user request 2026-10-17).
# The Client draws the Host's positions (and our own held ball over us).

const BALL_RADIUS: float = OBJECT_RULES.BALL_RADIUS
# User request 2026-10-17: a lighter, bouncier ball, kicked ahead by walking.
const BALL_DAMP: float = OBJECT_RULES.BALL_DAMP
const BALL_MASS: float = OBJECT_RULES.BALL_MASS
const BALL_BOUNCE: float = OBJECT_RULES.BALL_BOUNCE
const BALL_PUSH_FACTOR: float = OBJECT_RULES.BALL_PUSH_FACTOR
const BALL_KICK_SPEED: float = OBJECT_RULES.BALL_KICK_SPEED
const BALL_THROW_SPEED: Vector2 = OBJECT_RULES.BALL_THROW_SPEED
# {home, rigid (Host), node (picture), holder, door_wait, wind}
var balls: Array[Dictionary] = []
var _ball_homes: Array[Vector2] = []


func _add_ball(at: Vector2) -> void:
	var picture: Node2D
	var rigid: RigidBody2D = null
	if transport.role == "host":
		rigid = RigidBody2D.new()
		rigid.position = at
		rigid.collision_layer = OBJECT_LAYER
		rigid.collision_mask = 1 | OBJECT_LAYER | 2
		rigid.linear_damp = BALL_DAMP
		rigid.mass = BALL_MASS
		rigid.can_sleep = false
		var material: PhysicsMaterial = PhysicsMaterial.new()
		material.friction = 0.5
		material.bounce = BALL_BOUNCE
		rigid.physics_material_override = material
		var shape: CollisionShape2D = CollisionShape2D.new()
		var circle: CircleShape2D = CircleShape2D.new()
		circle.radius = BALL_RADIUS
		shape.shape = circle
		rigid.add_child(shape)
		picture = rigid
	else:
		picture = Node2D.new()
		picture.position = at
	picture.name = "Ball%d" % balls.size()
	picture.z_index = 1
	var disc: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in range(24):
		points.append(Vector2.from_angle(TAU * step / 24.0) * BALL_RADIUS)
	disc.polygon = points
	disc.color = Color("f0963c")
	disc.hide() # Pixel ball below (UI-5); its shine shows the roll.
	picture.add_child(disc)
	picture.add_child(ART.sprite("ball", BALL_RADIUS * 2.0 + 4.0))
	world.add_child(picture)
	balls.append({"home": at, "rigid": rigid, "node": picture, "holder": 0, "door_wait": 0, "wind": false})


func _ball_holder(index: int) -> int:
	if transport.role == "host":
		return int(balls[index]["holder"])
	if players.has(owner_slot) and int(players[owner_slot].get("hold_ball")) == index:
		return owner_slot
	var states: Array = transport.object_states
	var slot: int = boxes.size() + index
	var host_holder: int = int(states[slot][2]) if slot < states.size() else 0
	return 0 if host_holder == owner_slot else host_holder


func _ball_at(index: int) -> Vector2:
	var ball: Dictionary = balls[index]
	if ball["rigid"] != null:
		return (ball["rigid"] as RigidBody2D).position
	var holder: int = _ball_holder(index)
	if holder == owner_slot and players.has(holder):
		return players[holder].position + Vector2(0, -CARRY_LIFT)
	var states: Array = transport.object_states
	var slot: int = boxes.size() + index
	if slot < states.size():
		return Vector2(float(states[slot][0]), float(states[slot][1]))
	return ball["home"]


func _reachable_ball(body: CharacterBody2D) -> int:
	var best: int = -1
	var best_distance: float = INF
	for index: int in range(balls.size()):
		if _ball_holder(index) != 0:
			continue
		var offset: Vector2 = _ball_at(index) - body.position
		if absf(offset.x) <= REACH_X and absf(offset.y) <= REACH_Y and offset.length() < best_distance:
			best = index
			best_distance = offset.length()
	return best


func _place_ball(index: int, at: Vector2, velocity: Vector2) -> void:
	var rigid: RigidBody2D = balls[index]["rigid"]
	rigid.global_position = at
	PhysicsServer2D.body_set_state(rigid.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, at))
	rigid.linear_velocity = velocity
	rigid.angular_velocity = 0.0


## Host: a held ball rides over its holder; a ball walked into is kicked
## ahead; lost balls come home; balls go through linked doors and float in a
## wind like boxes.
func _step_balls(axes: Dictionary) -> void:
	for index: int in range(balls.size()):
		var ball: Dictionary = balls[index]
		var rigid: RigidBody2D = ball["rigid"]
		var holder: int = int(ball["holder"])
		if holder != 0:
			if not _active(holder):
				_release_ball(players[holder])
			else:
				_place_ball(index, players[holder].position + Vector2(0, -CARRY_LIFT), Vector2.ZERO)
				continue
		ball["door_wait"] = maxi(0, int(ball["door_wait"]) - 1)
		var lost: bool = rigid.position.y > RULES.FALL_DEATH_Y + 40.0
		for trap: Area2D in trap_areas:
			lost = lost or trap.overlaps_body(rigid)
		if lost:
			_place_ball(index, ball["home"], Vector2.ZERO)
			continue
		_object_through_door(ball, rigid, BALL_RADIUS)
		_object_in_wind(ball, rigid, BALL_RADIUS)
	for slot: int in [1, 2]:
		var axis: float = axes[slot]
		var body: CharacterBody2D = players[slot]
		if axis == 0.0 or not _active(slot) or not body.is_on_floor() or int(body.get("carry")) >= 0 or int(body.get("hold_ball")) >= 0 or transport.is_editing(slot):
			continue
		if bool(body.get("grab_prev")):
			continue # F held: reaching for the ball, not kicking it (review 2026-10-17).
		if _ball_push_factor(body, axis) < BALL_PUSH_FACTOR:
			continue # A box right ahead of the ball: pushed at box speed, no kick (as single).
		for index: int in range(balls.size()):
			if int(balls[index]["holder"]) != 0:
				continue
			var rigid: RigidBody2D = balls[index]["rigid"]
			var offset: Vector2 = rigid.position - body.position
			if signf(offset.x) == signf(axis) and absf(offset.x) <= BODY_HALF + BALL_RADIUS + 3.0 and absf(offset.y + 3.0) < 14.0 and rigid.linear_velocity.x * signf(axis) < BALL_KICK_SPEED:
				rigid.linear_velocity.x = signf(axis) * BALL_KICK_SPEED


func _reset_balls() -> void:
	for index: int in range(balls.size()):
		var ball: Dictionary = balls[index]
		ball["holder"] = 0
		ball["door_wait"] = 0
		ball["wind"] = false
		var rigid: RigidBody2D = ball["rigid"]
		rigid.collision_layer = OBJECT_LAYER
		rigid.collision_mask = 1 | OBJECT_LAYER | 2
		rigid.gravity_scale = 1.0
		rigid.freeze = false
		_place_ball(index, ball["home"], Vector2.ZERO)


## A box or ball touching a linked door comes out of its pair (Host).
func _object_through_door(object: Dictionary, rigid: RigidBody2D, half: float) -> void:
	if portals.is_empty() or int(object["door_wait"]) > 0:
		return
	for id: String in portals:
		var gap: Vector2 = (rigid.position - (portals[id]["center"] as Vector2)).abs()
		if gap.x < PORTAL_SIZE.x * 0.5 + half and gap.y < PORTAL_SIZE.y * 0.5 + half:
			var exit: Dictionary = portals[String(portals[id]["pair"])]
			var dir: Vector2 = exit["dir"]
			var center: Vector2 = exit["center"]
			if absf(dir.x) > 0.5:
				center.y += PORTAL_SIZE.y * 0.5 - half - 0.5
			var spot: Vector2 = center + dir * ((PORTAL_SIZE.x * 0.5 if absf(dir.x) > 0.5 else PORTAL_SIZE.y * 0.5) + half + 4.0)
			var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
			var square: RectangleShape2D = RectangleShape2D.new()
			square.size = Vector2.ONE * (half * 2.0 - 2.0)
			query.shape = square
			query.transform = Transform2D(0.0, spot)
			query.collision_mask = 1 | OBJECT_LAYER | 2
			query.exclude = [rigid.get_rid()]
			if world.get_world_2d().direct_space_state.intersect_shape(query, 1).is_empty():
				rigid.global_position = spot
				PhysicsServer2D.body_set_state(rigid.get_rid(), PhysicsServer2D.BODY_STATE_TRANSFORM, Transform2D(0.0, spot))
				rigid.linear_velocity = dir * maxf(rigid.linear_velocity.length(), PORTAL_MIN_SPEED)
				object["door_wait"] = OBJECT_PORTAL_TICKS
			return


## A box or ball near a wind path floats along it without gravity (Host).
func _object_in_wind(object: Dictionary, rigid: RigidBody2D, half: float) -> void:
	var hit: Dictionary = {}
	if not wind_marks.is_empty():
		hit = _wind_spot(rigid.position + Vector2(0, half + 3.0 + WIND_LIFT.y))
	if not hit.is_empty():
		var graph: GraphPlatform = edit_graphs[String(hit["id"])]
		var u: float = hit["u"]
		var at: Vector2 = graph.position + _graph_local(graph, u) + Vector2(0, -half - 3.0)
		rigid.gravity_scale = 0.0
		rigid.linear_velocity = _graph_slope(graph, u).normalized() * WIND_SPEED + (at - rigid.position) * 8.0
		object["wind"] = true
	elif bool(object["wind"]):
		object["wind"] = false
		rigid.gravity_scale = 1.0


## Client picture of the balls: ours over our drawn body, the others eased
## toward the Host's spot, rolled as the Host says.
func _draw_client_balls(delta: float) -> void:
	var states: Array = transport.object_states
	for index: int in range(balls.size()):
		var picture: Node2D = balls[index]["node"]
		var holder: int = _ball_holder(index)
		var slot: int = boxes.size() + index
		if slot < states.size() and (states[slot] as Array).size() > 3:
			picture.rotation = float(states[slot][3])
		if holder != 0 and players.has(holder): # Ours or the partner's: over the drawn body (review 2026-10-17).
			var drawn: Node2D = players[holder].get("visual")
			picture.position = drawn.global_position - world.global_position + Vector2(0, -CARRY_LIFT)
		else:
			var target: Vector2 = _ball_at(index)
			picture.position = target if picture.position.distance_to(target) > 120.0 else picture.position.lerp(target, 1.0 - exp(-delta * 18.0))


## Wire pieces with a box or ball inside carry no power (single-player rule,
## held objects too). Both peers: each from the object spots it knows.
func _cut_pieces() -> Dictionary:
	var cut: Dictionary = {} # Wire id -> {piece: true}
	if wires.is_empty() or (boxes.is_empty() and balls.is_empty()) or not world.is_inside_tree():
		return cut
	var spots: Array = []
	for index: int in range(boxes.size()):
		if _box_carrier(index) < BOMB_AWAY:
			spots.append([_box_at(index), BOX_SIZE * 0.5 + 3.0, false])
	for index: int in range(balls.size()):
		spots.append([_ball_at(index), BALL_RADIUS + 3.0, true])
	for spot: Array in spots:
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		if bool(spot[2]):
			var circle: CircleShape2D = CircleShape2D.new()
			circle.radius = float(spot[1])
			query.shape = circle
		else:
			var square: RectangleShape2D = RectangleShape2D.new()
			square.size = Vector2.ONE * float(spot[1]) * 2.0
			query.shape = square
		query.transform = Transform2D(0.0, spot[0])
		query.collision_mask = WIRE_LAYER
		for hit: Dictionary in world.get_world_2d().direct_space_state.intersect_shape(query, 32):
			for id: String in wires:
				if _wire_graph(id).collision_body == hit["collider"]:
					var shape_piece: PackedInt32Array = wires[id]["shape_piece"]
					var shape: int = int(hit["shape"])
					if shape < shape_piece.size():
						if not cut.has(id):
							cut[id] = {}
						cut[id][shape_piece[shape]] = true
	return cut


# ------------------------------------------ W3-3 clones
# As in the single player (user decisions 2026-10-16): F at a clone button
# makes your one clone, popping out of its machine; C trades places with it
# (you now control the body that rested there). The resting body is Host-
# simulated (gravity, plates, solid to everyone, stand on its head); any body
# dying is a joint death and the clones are gone. The players' bodies stay
# the controlled ones (all the network rules keep working), so C swaps the two
# bodies' physical states: in the shared step, predicted on the Client from
# the clone state in the same Host snapshot, so a replay gives the same.

const CLONE_TINT: Color = OBJECT_RULES.CLONE_TINT
const CLONE_POP_UP: float = OBJECT_RULES.CLONE_POP_UP
const CLONE_MOVED_AWAY: float = 600.0 # Client: a clone this far from its last spot is drawn anew (not slid there).
var clone_devices: Array[Dictionary] = [] # {button (floor point), machine (floor point), area}
var clones: Dictionary[int, CharacterBody2D] = {} # Slot -> its resting body.
var _clone_device: Dictionary[int, int] = {} # Host: slot -> the machine that made its clone (Client: nearest machine where it appeared).
var _clone_passing: Dictionary[int, bool] = {} # Just made inside its maker: no collision until apart.
var _swap_request: bool = false # Our C, sent with the next input.
var _clone_hold: Dictionary = {} # Client: {seq, pos} our clone stays here until the Host has our swap.
# Client: our clone's state as our own steps left it (a C not yet confirmed
# moved it); {} = the Host's. A snapshot restore starts again from the Host's
# (Codex review W3-3: two quick C presses).
var _own_clone_state: Dictionary = {}
# A teleport reaches the physics server only on the next step: the two swapped
# bodies ignore each other until then, or each still sees the other at its old
# spot and both are shoved ~30px apart. [body, clone, physics frame to end].
var _swap_pairs: Array = []


func _add_clone_device(data: Dictionary) -> void:
	var button_at: Vector2 = data["button"]
	var machine_at: Vector2 = data["machine"]
	var area: Area2D = Area2D.new()
	area.name = "CloneButton%d" % clone_devices.size()
	area.position = button_at
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(60, 60)
	shape.shape = box
	shape.position = Vector2(0, -30)
	area.add_child(shape)
	var post: ColorRect = ColorRect.new()
	post.position = Vector2(-4, -56)
	post.size = Vector2(8, 56)
	post.color = Color("21384f")
	post.mouse_filter = Control.MOUSE_FILTER_IGNORE
	post.hide() # Pixel button and booth below (UI-6, same look as the single adventure).
	area.add_child(post)
	area.add_child(ART.sprite("clone_button", 48, Vector2(0, -36)))
	world.add_child(area)
	var booth: AnimatedSprite2D = ART.animated("clone_booth", 3, 56, 5.0) # Shimmering booth (UI-7).
	booth.position = machine_at + Vector2(0, -42)
	world.add_child(booth)
	clone_devices.append({"button": button_at, "machine": machine_at, "area": area})


## T2-D3: the machine a clone that just appeared at `at` came out of.
func _nearest_clone_machine(at: Vector2) -> int:
	var best: int = -1
	for index: int in range(clone_devices.size()):
		if best < 0 or at.distance_to(clone_devices[index]["machine"]) < at.distance_to(clone_devices[best]["machine"]):
			best = index
	return best


## The clone button this body stands at, or -1.
func _clone_device_at(body: CharacterBody2D) -> int:
	for index: int in range(clone_devices.size()):
		if (clone_devices[index]["area"] as Area2D).overlaps_body(body):
			return index
	return -1


func _own_clone_known() -> bool:
	if transport.role == "host":
		return clones.has(owner_slot)
	return not (transport.clone_states.get(owner_slot, {}) as Dictionary).is_empty()


func _new_clone_body(slot: int, at: Vector2) -> CharacterBody2D:
	var host: bool = transport.role == "host"
	_cue(&"clone_spawn") # Host (_make_clone) and Client (_apply_clones) both build here.
	var body: CharacterBody2D = PLAYER.instantiate() as CharacterBody2D
	body.name = "Clone%d" % slot
	body.set("slot", slot)
	body.set("authoritative", host)
	body.set("predicted", false)
	body.set("play_bounds", Rect2(Vector2(0, 0), Vector2(zone_size.x, RULES.ZONE_SIZE.y)))
	body.set("player_mask", players[slot].get("player_mask"))
	body.set("remote_solid", not host)
	body.set("step_height", STEP_HEIGHT)
	if host:
		body.set("ride_rules", self)
	body.position = at
	world.add_child(body)
	body.call("set_display_name", String(display_names.get(slot, "")) + " 분신")
	body.call("apply_shared_gravity", Vector2.DOWN)
	(body.get("visual") as CanvasItem).modulate = CLONE_TINT
	return body


## Host, F at a clone button: the presser's one clone pops out of the machine.
func _make_clone(slot: int, device: int) -> void:
	if clones.has(slot):
		if int(_clone_device.get(slot, device)) == device:
			return # One each: C trades places with it.
		_drop_clone(slot) # D4: another zone part's machine moves your one clone there.
	_clone_device[slot] = device
	var machine: Vector2 = clone_devices[device]["machine"]
	var at: Vector2 = machine + Vector2(0, -BODY_HALF - 1.0)
	# One machine serves both players (user note 2026-10-17): a clone still
	# standing in it makes the next one pop out beside it instead of inside it.
	for step: int in range(4):
		var taken: bool = false
		for other: CharacterBody2D in clones.values():
			if absf(other.position.x - at.x) < 31.0 and absf(other.position.y - at.y) < 31.0:
				taken = true
		if not taken:
			break
		at.x += 34.0
	var clone: CharacterBody2D = _new_clone_body(slot, at)
	clone.velocity = Vector2(0, -CLONE_POP_UP)
	clone.set("snapshot_grounded", false)
	clone.set("_restored_contact", true)
	clones[slot] = clone
	for body: CharacterBody2D in players.values():
		if absf(body.position.x - at.x) < 31.0 and absf(body.position.y - at.y) < 31.0:
			_clone_passing[slot] = true # Someone stood in the machine: pass through until apart.
			clone.add_collision_exception_with(body)
			body.add_collision_exception_with(clone)


## Host: the resting bodies keep their physics (no input).
func _step_clones(delta: float) -> void:
	for slot: int in clones:
		var clone: CharacterBody2D = clones[slot]
		clone.set("edit_frozen", false)
		clone.call("simulate", delta, 0.0, false, false)
		if bool(_clone_passing.get(slot, false)):
			var apart: bool = true
			for body: CharacterBody2D in players.values():
				if absf(clone.position.x - body.position.x) < 31.0 and absf(clone.position.y - body.position.y) < 31.0:
					apart = false
			if apart:
				_clone_passing.erase(slot)
				for body: CharacterBody2D in players.values():
					clone.remove_collision_exception_with(body)
					body.remove_collision_exception_with(clone)


## Host: a resting body fell out, hit spikes, a spear or a live wire.
func _clone_died() -> bool:
	for clone: CharacterBody2D in clones.values():
		if clone.call("collision_pending"):
			continue
		if clone.position.y > RULES.FALL_DEATH_Y or _spear_hits(clone) or _on_spikes(clone) or _touches_live_wire(clone):
			return true
		for trap: Area2D in trap_areas:
			if trap.overlaps_body(clone):
				return true
	return false


## Client: no C of ours waits for the Host any more (confirmed, clone gone or
## our body reset with fresh input numbers).
func _forget_own_swaps() -> void:
	_clone_hold.clear()
	_own_clone_state.clear()


## Host: this slot's clone goes (a new one is made at another machine).
func _drop_clone(slot: int) -> void:
	var clone: CharacterBody2D = clones[slot]
	for body: CharacterBody2D in players.values():
		body.remove_collision_exception_with(clone)
	clone.call("reset_prediction")
	world.remove_child(clone)
	clone.queue_free()
	clones.erase(slot)
	_clone_passing.erase(slot)


func _remove_clones() -> void:
	_forget_own_swaps()
	for slot: int in clones:
		var clone: CharacterBody2D = clones[slot]
		for body: CharacterBody2D in players.values():
			body.remove_collision_exception_with(clone)
		clone.call("reset_prediction")
		world.remove_child(clone)
		clone.queue_free()
	clones.clear()
	_clone_passing.clear()
	_clone_device.clear()


## Host snapshot: each slot's clone state, {} without one.
func _clone_states() -> Array:
	var states: Array = [{}, {}]
	for slot: int in clones:
		var full: Dictionary = clones[slot].call("physical_state", 0)
		var small: Dictionary = {} # Only what drawing and a swap need (the snapshot stays under the MTU).
		for key: String in ["slot", "generation", "position", "velocity", "grounded", "rotation"]:
			small[key] = full[key]
		small["warp"] = int(full.get("warp", 0))
		states[slot - 1] = small
	return states


## Client: clone bodies follow the Host's states (drawn like the partner);
## ours stays where our predicted C put it until the Host has that input.
func _apply_clones() -> void:
	for slot: int in [1, 2]:
		var state: Dictionary = transport.clone_states.get(slot, {})
		if state.is_empty():
			if slot == owner_slot:
				_forget_own_swaps() # Codex review W3-3: a new clone never inherits an old C's wait.
			if clones.has(slot):
				var gone: CharacterBody2D = clones[slot]
				clones.erase(slot)
				world.remove_child(gone)
				gone.queue_free()
			continue
		var at: Vector2 = Vector2(state["position"][0], state["position"][1])
		if clones.has(slot) and clones[slot].position.distance_to(at) > CLONE_MOVED_AWAY and (slot != owner_slot or _clone_hold.is_empty()):
			var moved: CharacterBody2D = clones[slot] # D4: made anew at another machine.
			clones.erase(slot)
			world.remove_child(moved)
			moved.queue_free()
		if not clones.has(slot):
			clones[slot] = _new_clone_body(slot, at)
			_clone_device[slot] = _nearest_clone_machine(at) # T2-D3: the Client's guess for the hint.
		var clone: CharacterBody2D = clones[slot]
		if slot == owner_slot and not _clone_hold.is_empty():
			if int(transport.last_ack) < int(_clone_hold["seq"]):
				clone.call("reset_prediction")
				clone.position = _clone_hold["pos"]
				continue
			_forget_own_swaps() # Confirmed: the Host's clone again.
		clone.call("queue_snapshot", state, transport.player_tick)


## Shared step (coop_player swap): the controlled body takes its clone's
## physical state and the clone takes the old one (a held box is put down, a
## held ball let go, a ride ends first). The Host moves its clone body; the
## Client keeps the clone's new spot shown until the Host confirms.
func swap_step(body: CharacterBody2D) -> void:
	var slot: int = int(body.get("slot"))
	if players.get(slot) != body:
		return
	var other: Dictionary = {}
	if transport.role == "host":
		if not clones.has(slot):
			return
		other = clones[slot].call("physical_state", 0)
	else:
		other = _own_clone_state if not _own_clone_state.is_empty() else transport.clone_states.get(slot, {})
		if other.is_empty():
			return
	if int(body.get("carry")) >= 0:
		_let_go(body, int(body.get("carry")), 0.0)
	if int(body.get("hold_ball")) >= 0:
		_release_ball(body)
	release_left(body)
	var mine: Array = [body.position, body.velocity, body.is_on_floor()]
	_put_body(body, Vector2(other["position"][0], other["position"][1]), Vector2(other["velocity"][0], other["velocity"][1]), bool(other["grounded"]))
	if clones.has(slot):
		var clone: CharacterBody2D = clones[slot]
		body.add_collision_exception_with(clone)
		clone.add_collision_exception_with(body)
		_swap_pairs.append([body, clone, Engine.get_physics_frames() + 2])
	if transport.role == "host":
		_put_body(clones[slot], mine[0], mine[1], mine[2])
	else:
		_own_clone_state = {"position": [mine[0].x, mine[0].y], "velocity": [mine[1].x, mine[1].y], "grounded": mine[2]}
		if clones.has(slot):
			_place_own_clone(slot, mine[0]) # Out of our way at once, in a replay too.
		if not bool(body.get("_replaying")):
			_clone_hold = {"seq": int(transport.get("_input_sequence")), "pos": mine[0]}
	if slot == owner_slot and not bool(body.get("_replaying")):
		get_node("/root/GameAudio").play_sound(&"teleport")


## The swapped bodies collide again once the server has their new spots.
func _end_swap_pairs() -> void:
	var now: int = Engine.get_physics_frames()
	var kept: Array = []
	for pair: Array in _swap_pairs:
		if int(pair[2]) > now:
			kept.append(pair)
		elif is_instance_valid(pair[0]) and is_instance_valid(pair[1]):
			(pair[0] as CharacterBody2D).remove_collision_exception_with(pair[1])
			(pair[1] as CharacterBody2D).remove_collision_exception_with(pair[0])
	_swap_pairs = kept


## Client: our clone's solid body where the step needs it (the Host's spot on a
## snapshot restore, our old spot after a predicted C).
func _place_own_clone(slot: int, at: Vector2) -> void:
	var clone: CharacterBody2D = clones[slot]
	clone.call("reset_prediction")
	clone.position = at


func _put_body(body: CharacterBody2D, at: Vector2, velocity: Vector2, grounded: bool) -> void:
	body.position = at
	body.velocity = velocity
	body.set("snapshot_grounded", grounded)
	body.set("_restored_contact", true)
	body.set("flight_vx", 0.0)
	body.set("ride", {})
	body.set("reboard_ticks", 0)
	body.set("warp_count", int(body.get("warp_count")) + 1) # Drawn there at once, no slide.


# ------------------------------------------ W3-4a bombs and launchers
# User decision 2026-10-16: a bomb is carried like a box; put down inside a
# launcher it loads it, and key 1·2·3 fires that launcher (Host): the bomb flies
# straight the launcher's way and goes off on its first contact, breaking a
# target (or, in 9-3, hurting the boss) it hits; it comes back home after a
# moment. Keys 1·2·3 share one reload for both players (user decision).

const BOMB_AWAY: int = 3 # Carrier value: exploded, out of play until it comes home.
# Carrier value while launched (Codex review W3-4a): no one takes, pushes or
# stands on it, and its solid top is off so it flies past the players.
const BOMB_FLYING: int = 4
const BOMB_SPEED: float = 620.0
const BOMB_FLIGHT: int = 180 # 3 s at most.
const BOMB_HOME_TICKS: int = 90 # Back home 1.5 s after going off.
const BOMB_REACH: float = 34.0 # Bomb center this close to a target's edge hits it (user feedback 2026-10-17: was 26, too hard).
const LAUNCH_TURN_SPEED: float = 150.0 # Degrees a second with Shift + ← →.
const LAUNCH_LOWEST: float = 20.0 # The barrel turns down to 20° below level, no further.
const LAUNCH_RELOAD: int = 240 # 4 s, each launcher its own (user feedback 2026-10-17).
var _bomb_homes: Array[Vector2] = []
var bomb_launchers: Dictionary[int, Dictionary] = {} # id -> {position, dir, loaded (box index), label}
var bomb_targets: Dictionary[String, Dictionary] = {} # id -> {position, radius, broken, node}
# Host tick from which each launcher fires again: its own reload (user
# feedback 2026-10-17; the 3-3 and 6-3 keys keep one shared reload).
var launch_ready: Array = [0, 0, 0]


func _draw_bomb(picture: Node2D) -> void:
	var shell: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in range(20):
		points.append(Vector2.from_angle(TAU * step / 20.0) * (BOX_SIZE * 0.5))
	shell.polygon = points
	shell.color = Color("2b2d3a")
	shell.hide() # Pixel bomb below (UI-5).
	picture.add_child(shell)
	var bomb: AnimatedSprite2D = ART.animated("bomb", 2, BOX_SIZE + 8.0, 6.0) # Fuse spark (UI-7).
	bomb.position = Vector2(0, -3)
	picture.add_child(bomb)


func _add_launcher_pad(data: Dictionary) -> void:
	var id: int = int(data["id"])
	var at: Vector2 = data["position"]
	var dir: Vector2 = (data.get("dir", Vector2.UP) as Vector2).normalized()
	var node: Node2D = Node2D.new()
	node.name = "Launcher%d" % id
	node.position = at
	var base: ColorRect = ColorRect.new()
	base.position = Vector2(-32, -14)
	base.size = Vector2(64, 14)
	base.color = Color("21384f")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.hide() # Pixel pad (UI-6).
	node.add_child(base)
	node.add_child(ART.sprite("launcher_pad", 64, Vector2(0, -16)))
	var barrel: Line2D = Line2D.new() # Points the way it fires.
	barrel.points = PackedVector2Array([Vector2(0, -30), Vector2(0, -30) + dir * 46.0])
	barrel.width = 12.0
	barrel.default_color = Color("6b7480")
	node.add_child(barrel)
	ART.rim(barrel) # Navy rim (UI-6); turned with the barrel below.
	var label: Label = Label.new()
	label.text = str(id)
	label.position = Vector2(-60, -120)
	label.size = Vector2(120, 26)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 18)
	node.add_child(label)
	world.add_child(node)
	bomb_launchers[id] = {"position": at, "dir": dir, "loaded": -1, "label": label, "barrel": barrel,
		"fixed": bool(data.get("fixed", false)), "arc": bool(data.get("arc", false)),
		"auto": bool(data.get("auto", false)), "reload": int(data.get("reload", LAUNCH_RELOAD))}
	if bool(data.get("arc", false)):
		var dots: Node2D = Node2D.new() # 9-3: the dotted arc (user 2026-10-18).
		dots.name = "Arc%d" % id
		dots.z_index = 1
		world.add_child(dots)
		bomb_launchers[id]["dots"] = dots


func _add_bomb_target(data: Dictionary) -> void:
	var id: String = data["id"]
	var radius: float = float(data.get("radius", 40.0))
	var node: Node2D = Node2D.new()
	node.name = "Target_" + id
	node.position = data["position"]
	var ring: Polygon2D = Polygon2D.new()
	var points: PackedVector2Array = PackedVector2Array()
	for step: int in range(24):
		points.append(Vector2.from_angle(TAU * step / 24.0) * radius)
	ring.polygon = points
	ring.color = Color("e2725b")
	ART.outline_teeth(ring, true) # Navy rim (UI-6).
	node.add_child(ring)
	var eye: Polygon2D = Polygon2D.new()
	var inner: PackedVector2Array = PackedVector2Array()
	for step: int in range(24):
		inner.append(Vector2.from_angle(TAU * step / 24.0) * radius * 0.45)
	eye.polygon = inner
	eye.color = Color("fff3df")
	node.add_child(eye)
	world.add_child(node)
	bomb_targets[id] = {"position": data["position"], "radius": radius, "broken": false, "node": node}


## Host: a resting free bomb inside a launcher loads it (held in its mouth);
## a launched one flies until it touches something; an exploded one comes home.
func _step_bombs() -> void:
	for id: int in bomb_launchers:
		var pad: Dictionary = bomb_launchers[id]
		var loaded: int = int(pad["loaded"])
		if loaded >= 0 and int(boxes[loaded]["carrier"]) != 0:
			pad["loaded"] = -1 # Taken out again.
			loaded = -1
		if loaded < 0 and bool(pad.get("auto", false)):
			for index: int in range(boxes.size()): # T1-G: only its own bomb, as soon as it is back.
				if int(boxes[index].get("own", 0)) == id and int(boxes[index]["carrier"]) == 0 and int(boxes[index]["flying"]) <= 0:
					pad["loaded"] = index
					(boxes[index]["rigid"] as RigidBody2D).freeze = true
					_place_box(index, _launcher_mouth(id), Vector2.ZERO)
		elif loaded < 0:
			for index: int in range(boxes.size()):
				var box: Dictionary = boxes[index]
				if not bool(box["bomb"]) or int(box["carrier"]) != 0 or int(box["flying"]) > 0 or _bomb_loaded_in(index) >= 0 or int(box.get("own", 0)) > 0:
					continue
				var offset: Vector2 = (box["rigid"] as RigidBody2D).position - (pad["position"] as Vector2)
				var at_pad: bool = absf(offset.x) < 34.0 and offset.y < 0.0 and offset.y > -60.0
				if (at_pad and not bomb_doors.has(id)) or _in_bomb_door(id, (box["rigid"] as RigidBody2D).position): # Codex review: 9-3 only through its door.
					pad["loaded"] = index
					var rigid: RigidBody2D = box["rigid"]
					rigid.freeze = true
					_place_box(index, (pad["position"] as Vector2) + Vector2(0, -BOX_SIZE * 0.5 - 14.0), Vector2.ZERO)
					break
	for index: int in range(boxes.size()):
		var box: Dictionary = boxes[index]
		if not bool(box["bomb"]):
			continue
		var rigid: RigidBody2D = box["rigid"]
		if int(box["carrier"]) == BOMB_AWAY:
			box["away"] = maxi(0, int(box["away"]) - 1)
			if int(box["away"]) <= 0:
				if int(box.get("own", 0)) > 0 and not _launcher_mouth_free(int(box["own"]), index):
					continue # T1-G2 (Codex P3): wait out of play while a body or object is in its mouth.
				box["carrier"] = 0
				rigid.collision_layer = OBJECT_LAYER
				rigid.collision_mask = 1 | OBJECT_LAYER | 2
				rigid.freeze = int(box.get("own", 0)) > 0 # T1-G: a launcher's bomb goes straight back into its mouth.
				(box["node"] as Node2D).visible = true
				(boxes[index]["top"].get_child(0) as CollisionShape2D).disabled = false
				_place_box(index, box["home"], Vector2.ZERO)
			continue
		if int(box["flying"]) <= 0:
			if int(box["carrier"]) == 0 and int(box["thrown"]) > 0 and boss_kind == "gatekeeper" and boss != null and transport.boss_state.get("state") == "fight" and rigid.position.distance_to(boss.position) < BOSS.RADIUS + BOMB_REACH:
				_damage_boss(transport.player_tick) # User feedback 2026-10-17: a thrown bomb hits too.
				transport.commit_boss()
				_explode(index)
			continue
		box["flying"] = int(box["flying"]) - 1
		(box["top"] as AnimatableBody2D).position = rigid.position
		if bool(box.get("arc", false)) and int(box.get("bounced", 0)) < ARC_BOUNCES:
			var bounced: Vector2 = _reflect(rigid.position, rigid.linear_velocity, 1.0 / 60.0)
			if bounced != rigid.linear_velocity:
				rigid.linear_velocity = bounced
				box["bounced"] = int(box.get("bounced", 0)) + 1
				get_node("/root/GameAudio").play_sound(&"jump")
		var hit: String = ""
		for target: String in bomb_targets:
			var info: Dictionary = bomb_targets[target]
			if not bool(info["broken"]) and rigid.position.distance_to(info["position"]) < float(info["radius"]) + BOMB_REACH:
				hit = target
		if boss_kind == "gatekeeper" and boss != null and transport.boss_state.get("state") == "fight" and rigid.position.distance_to(boss.position) < BOSS.RADIUS + BOMB_REACH:
			_damage_boss(transport.player_tick) # W3-4b: a bomb hit costs the gatekeeper 1 HP.
			transport.commit_boss()
			_explode(index)
			continue
		var touched: bool = rigid.get_contact_count() > 0 and int(box["flying"]) < BOMB_FLIGHT - 3
		if not hit.is_empty() or touched or int(box["flying"]) == 0 or rigid.position.y < -40.0:
			if not hit.is_empty():
				bomb_targets[hit]["broken"] = true
			_explode(index)


## The launcher this body stands at (Shift + ← → turns it), or -1.
func _launcher_at(body: CharacterBody2D) -> int:
	for id: int in bomb_launchers:
		var offset: Vector2 = body.position - (bomb_launchers[id]["position"] as Vector2)
		if absf(offset.x) < 44.0 and offset.y < 4.0 and offset.y > -60.0:
			return id
	return -1


## Host: Shift + ← → at a launcher turns its barrel (Shift + → clockwise),
## 150° a second, almost all the way round: only down past 20° below level is
## out (user feedback 2026-10-17: the upper half alone was too little).
func _turn_launchers(delta: float, turns: Dictionary) -> void:
	for slot: int in [1, 2]:
		var turn: int = int(turns[slot])
		if turn == 0 or not _alive(slot) or transport.is_editing(slot):
			continue
		var id: int = _launcher_at(players[slot])
		if id < 0 or bool(bomb_launchers[id].get("fixed", false)):
			continue
		var turned: Vector2 = (bomb_launchers[id]["dir"] as Vector2).rotated(deg_to_rad(turn * LAUNCH_TURN_SPEED * delta))
		if turned.y > sin(deg_to_rad(LAUNCH_LOWEST)):
			continue # Never down into its own ledge (user feedback 2026-10-17: otherwise all the way round).
		bomb_launchers[id]["dir"] = turned
		_aim_barrel(id)


func _aim_barrel(id: int) -> void:
	var barrel: Line2D = bomb_launchers[id]["barrel"]
	barrel.points = PackedVector2Array([Vector2(0, -30), Vector2(0, -30) + (bomb_launchers[id]["dir"] as Vector2) * 46.0])
	if barrel.has_node("Rim"):
		(barrel.get_node("Rim") as Line2D).points = barrel.points


## Where a loaded bomb sits (in the launcher's mouth).
func _launcher_mouth(id: int) -> Vector2:
	return (bomb_launchers[id]["position"] as Vector2) + Vector2(0, -BOX_SIZE * 0.5 - 14.0)


## Host, T1-G2: nothing overlaps the bomb-sized spot in launcher id's mouth
## (a live body, another box or bomb in play, held ones too, or a ball).
func _launcher_mouth_free(id: int, own_index: int) -> bool:
	var mouth: Vector2 = _launcher_mouth(id)
	for slot: int in players:
		var offset: Vector2 = (players[slot] as CharacterBody2D).position - mouth
		if _active(slot) and absf(offset.x) < BOX_SIZE * 0.5 + BODY_HALF - 1.0 and absf(offset.y) < BOX_SIZE * 0.5 + BODY_HALF - 1.0:
			return false
	for index: int in range(boxes.size()):
		if index == own_index or int(boxes[index]["carrier"]) >= BOMB_AWAY:
			continue
		var offset: Vector2 = (boxes[index]["rigid"] as RigidBody2D).position - mouth
		if absf(offset.x) < BOX_SIZE - 1.0 and absf(offset.y) < BOX_SIZE - 1.0:
			return false
	var half: Vector2 = Vector2.ONE * BOX_SIZE * 0.5
	for ball: Dictionary in balls:
		if ball["rigid"] == null:
			continue
		var at: Vector2 = (ball["rigid"] as RigidBody2D).position # Review T1-G2: circle against the square, corners too.
		if at.distance_to(at.clamp(mouth - half, mouth + half)) < BALL_RADIUS - 1.0:
			return false
	return true


func _bomb_loaded_in(index: int) -> int:
	for id: int in bomb_launchers:
		if int(bomb_launchers[id]["loaded"]) == index:
			return id
	return -1


# 9-3 rework (user 2026-10-18): falling arcs and Graph reflectors (its
# numbered bomb-only doors were taken out in T1-G; the code stays for layouts
# that name "bomb_doors"). The arc preview steps exactly as the Host's physics does
# (velocity += g dt, then position += v dt, no damping), so the dots are
# where the bomb goes; one bounce off a confirmed Graph (by its slope).
const ARC_GRAVITY: float = 300.0 # px/s² (the world's is about 980).
const ARC_BOUNCES: int = 1
const ARC_TICKS: int = 180 # As BOMB_FLIGHT.
const ARC_DOT: int = 3 # Ticks per dash and per gap.
var bomb_doors: Dictionary[int, Vector2] = {} # launcher id -> door center
var _arc_key: String = ""
var _arc_paths: Dictionary[int, PackedVector2Array] = {}
var _reflector_cache: Array = [] # [[a, b], ...] world segments of the confirmed Graphs.


## A 9-3 arc bomb back to a normal object: damping as before, Graphs solid again.
func _end_arc(box: Dictionary) -> void:
	if not bool(box.get("arc", false)):
		return
	box["arc"] = false
	box["bounced"] = 0
	var rigid: RigidBody2D = box["rigid"]
	rigid.linear_damp_mode = RigidBody2D.DAMP_MODE_COMBINE
	for body: Node in rigid.get_collision_exceptions():
		rigid.remove_collision_exception_with(body)


func _world_gravity() -> float:
	return float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))


func _add_bomb_door(data: Dictionary) -> void:
	var id: int = int(data["id"])
	var center: Vector2 = (data["position"] as Vector2) + Vector2(0, -PORTAL_SIZE.y * 0.5)
	var node: Node2D = Node2D.new()
	node.name = "BombDoor%d" % id
	node.position = center
	node.add_child(ART.sprite("door_portal", 64, Vector2(0, -2)))
	node.modulate = Color(1.0, 0.85, 0.7)
	var label: Label = Label.new()
	label.text = "폭탄 → 발사대 %d" % id
	label.position = Vector2(-70, -82)
	label.size = Vector2(140, 26)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 16)
	label.add_theme_color_override("font_color", Color("21384f"))
	label.add_theme_color_override("font_outline_color", Color("fdf3e1"))
	label.add_theme_constant_override("outline_size", 5)
	node.add_child(label)
	world.add_child(node)
	bomb_doors[id] = center


## A free bomb (set down or thrown) inside launcher `id`'s door loads it.
func _in_bomb_door(id: int, at: Vector2) -> bool:
	if not bomb_doors.has(id):
		return false
	var gap: Vector2 = (at - bomb_doors[id]).abs()
	return gap.x < (PORTAL_SIZE.x + BOX_SIZE) * 0.5 and gap.y < (PORTAL_SIZE.y + BOX_SIZE) * 0.5 # Touching the door.


func _reflector_bodies() -> Array[PhysicsBody2D]:
	var bodies: Array[PhysicsBody2D] = []
	for id: String in edit_graphs:
		var graph: GraphPlatform = edit_graphs[id]
		if transport.edit_graphs.has(id) and graph.collision_body != null:
			bodies.append(graph.collision_body)
	return bodies


## World segments of every confirmed Graph here (rebuilt when they change).
func _reflectors() -> Array:
	var key: String = str(transport.edit_graphs)
	for id: String in edit_graphs:
		key += ":%d" % (edit_graphs[id] as GraphPlatform).graph_line.points.size() # The drawn line may come a frame later.
	if key == _arc_key:
		return _reflector_cache
	_arc_key = key
	_arc_paths.clear()
	_reflector_cache = []
	for id: String in edit_graphs:
		if not transport.edit_graphs.has(id):
			continue
		var graph: GraphPlatform = edit_graphs[id]
		var lines: Array[Line2D] = [graph.graph_line]
		lines.append_array(graph.extra_lines)
		for line: Line2D in lines:
			for k: int in range(line.points.size() - 1):
				var a: Vector2 = world.to_local(line.to_global(line.points[k]))
				var b: Vector2 = world.to_local(line.to_global(line.points[k + 1]))
				if a.distance_to(b) > 0.01:
					_reflector_cache.append([a, b])
	return _reflector_cache


## The velocity after this step: mirrored by the segment it would cross.
func _reflect(at: Vector2, velocity: Vector2, dt: float) -> Vector2:
	var next: Vector2 = at + velocity * dt
	for segment: Array in _reflectors():
		if Geometry2D.segment_intersects_segment(at, next, segment[0], segment[1]) != null:
			var normal: Vector2 = ((segment[1] as Vector2) - (segment[0] as Vector2)).orthogonal().normalized()
			if velocity.dot(normal) > 0.0:
				normal = -normal
			return velocity - 2.0 * velocity.dot(normal) * normal
	return velocity


## Launcher `id`'s arc from its loaded spot, as the Host's physics flies it,
## until it meets terrain, leaves the screen or runs out of time.
func _arc_path(id: int) -> PackedVector2Array:
	var pad: Dictionary = bomb_launchers[id]
	var dir: Vector2 = pad["dir"]
	var at: Vector2 = (pad["position"] as Vector2) + Vector2(0, -BOX_SIZE * 0.5 - 14.0) + dir * 30.0
	var velocity: Vector2 = dir * BOMB_SPEED
	var dt: float = 1.0 / 60.0
	var path: PackedVector2Array = PackedVector2Array([at])
	var bounces: int = 0
	var solids: Array = RULES.zone_layout(zone_id).get("solids", [])
	for step: int in range(ARC_TICKS):
		velocity.y += ARC_GRAVITY * dt
		if bounces < ARC_BOUNCES:
			var bounced: Vector2 = _reflect(at, velocity, dt)
			if bounced != velocity:
				velocity = bounced
				bounces += 1
		at += velocity * dt
		path.append(at)
		if at.x < 0.0 or at.x > zone_size.x or at.y < -40.0 or at.y > zone_size.y:
			break
		var hit: bool = false
		for rect: Rect2 in solids:
			if rect.grow(BOX_SIZE * 0.5 - 2.0).has_point(at) and step > 3:
				hit = true
		if hit:
			break
	return path


## Both peers: the dotted arcs (redrawn when the Graphs change), bright while
## the boss is on one (as the 3-3 cannon paths).
func _show_arcs(boss_at: Vector2, fighting: bool) -> void:
	var key_before: String = _arc_key
	_reflectors()
	var radius: float = BOSS.radius_at(boss_at)
	for id: int in bomb_launchers:
		var pad: Dictionary = bomb_launchers[id]
		if not pad.has("dots"):
			continue
		var dots: Node2D = pad["dots"]
		if not _arc_paths.has(id) or key_before != _arc_key:
			_arc_paths[id] = _arc_path(id)
			for child: Node in dots.get_children():
				child.queue_free()
			var path: PackedVector2Array = _arc_paths[id]
			for k: int in range(0, path.size() - 1, ARC_DOT * 2):
				var dash: Line2D = Line2D.new()
				for j: int in range(k, mini(k + ARC_DOT, path.size() - 1) + 1):
					dash.add_point(path[j])
				dash.width = 5.0
				dash.default_color = Color(CANNON_BLUE, 0.6)
				dots.add_child(dash)
		var path: PackedVector2Array = _arc_paths[id]
		var on: bool = fighting and BOSS.first_hit(path, 0, path.size() - 1, boss_at, radius) >= 0
		if on and not _boss_on_path.get(id, false):
			get_node("/root/GameAudio").play_sound(&"item_pickup") # Alert: fire now.
		_boss_on_path[id] = on
		dots.modulate = Color(1.6, 1.6, 1.3) if on else Color.WHITE
		for dash: Node in dots.get_children():
			(dash as Line2D).width = 8.0 if on else 5.0


## Host, key 1·2·3: the loaded launcher fires (one reload for all keys).
func _fire_launcher(slot: int, id: int) -> void:
	if not bomb_launchers.has(id) or not _alive(slot):
		return
	var tick: int = transport.player_tick
	var pad: Dictionary = bomb_launchers[id]
	var index: int = int(pad["loaded"])
	if tick < int(launch_ready[id - 1]) or index < 0:
		return
	launch_ready[id - 1] = tick + int(pad.get("reload", LAUNCH_RELOAD)) # T1-G: 9-3 5 s.
	pad["loaded"] = -1
	var box: Dictionary = boxes[index]
	var rigid: RigidBody2D = box["rigid"]
	rigid.collision_layer = OBJECT_LAYER
	rigid.collision_mask = 1 | OBJECT_LAYER # Past the players.
	rigid.gravity_scale = 0.0 # Straight the barrel's way.
	box["arc"] = bool(pad.get("arc", false))
	box["bounced"] = 0
	if bool(box["arc"]):
		rigid.gravity_scale = ARC_GRAVITY / _world_gravity() # 9-3: a falling arc (user 2026-10-18).
		rigid.linear_damp_mode = RigidBody2D.DAMP_MODE_REPLACE
		rigid.linear_damp = 0.0 # Exactly the dotted arc.
		for body: PhysicsBody2D in _reflector_bodies():
			rigid.add_collision_exception_with(body) # Bounced by hand (_reflect), not by physics.
	rigid.freeze = false
	box["flying"] = BOMB_FLIGHT
	box["carrier"] = BOMB_FLYING # Codex review W3-4a: never taken or stood on in flight.
	((box["top"] as AnimatableBody2D).get_child(0) as CollisionShape2D).disabled = true
	_place_box(index, rigid.position + (pad["dir"] as Vector2) * 30.0, (pad["dir"] as Vector2) * BOMB_SPEED)
	get_node("/root/GameAudio").play_sound(&"cannon")


func _explode(index: int) -> void:
	var box: Dictionary = boxes[index]
	var rigid: RigidBody2D = box["rigid"]
	_show_blast(rigid.position)
	box["flying"] = 0
	box["carrier"] = BOMB_AWAY
	box["away"] = BOMB_HOME_TICKS
	rigid.gravity_scale = 1.0
	_end_arc(box)
	rigid.freeze = true
	rigid.collision_layer = 0
	rigid.collision_mask = 0
	(box["node"] as Node2D).visible = false
	(box["top"].get_child(0) as CollisionShape2D).disabled = true


func _show_blast(at: Vector2) -> void:
	# R4-12B: the 4-frame pixel explosion once (flash, fireball, smoke, dust),
	# growing as the old star did; freed when it ends, so a fast screen still
	# shows every frame (review R4-12B R2).
	var flash: Node2D = Node2D.new()
	var picture: AnimatedSprite2D = ART.animated("explosion", 4, 68.0, 13.0)
	picture.sprite_frames.set_animation_loop(&"default", false)
	picture.animation_finished.connect(flash.queue_free)
	flash.add_child(picture)
	flash.position = at
	flash.z_index = 2
	world.add_child(flash)
	flash.create_tween().tween_property(flash, "scale", Vector2.ONE * 1.85, 0.3)
	_shake_screen(5.0, 0.2)
	get_node("/root/GameAudio").play_sound(&"bomb")


func _reset_launchers() -> void:
	for id: int in bomb_launchers:
		bomb_launchers[id]["loaded"] = -1
	launch_ready = [0, 0, 0]


## Host snapshot: [reload ticks 1, 2, 3, loaded 1, 2, 3 (0/1), broken targets
## (0/1)..., barrel angles 1, 2, 3 (degrees + 360)].
func _launch_state() -> Array:
	if bomb_launchers.is_empty():
		return []
	var state: Array = launch_ready.duplicate()
	for id: int in [1, 2, 3]:
		state.append(1 if bomb_launchers.has(id) and int(bomb_launchers[id]["loaded"]) >= 0 else 0)
	var names: Array = bomb_targets.keys()
	names.sort()
	for target: String in names:
		state.append(1 if bool(bomb_targets[target]["broken"]) else 0)
	for id: int in [1, 2, 3]: # Barrel angles (degrees + 360, whole numbers).
		state.append(roundi(rad_to_deg((bomb_launchers[id]["dir"] as Vector2).angle())) + 360 if bomb_launchers.has(id) else 0)
	return state


## Client: loaded launchers, the reload and broken targets from the Host.
func _apply_launch_state() -> void:
	var state: Array = transport.launch_state
	if state.size() < 6:
		return
	var fired: bool = false
	for index: int in range(3):
		fired = fired or (index < launch_ready.size() and int(state[index]) > int(launch_ready[index]))
	if fired:
		_cue(&"cannon") # Client: a launcher reloads only after firing.
	launch_ready = [int(state[0]), int(state[1]), int(state[2])]
	for id: int in [1, 2, 3]:
		if bomb_launchers.has(id):
			bomb_launchers[id]["loaded"] = 0 if int(state[2 + id]) == 1 else -1
	var names: Array = bomb_targets.keys()
	names.sort()
	for index: int in range(names.size()):
		if 6 + index < state.size():
			bomb_targets[names[index]]["broken"] = int(state[6 + index]) == 1
	# Codex review W3-4a: every explosion flashes on the Client too, hit or miss.
	var turns_at: int = 6 + names.size()
	for id: int in [1, 2, 3]:
		if bomb_launchers.has(id) and turns_at + id - 1 < state.size() and int(state[turns_at + id - 1]) > 0:
			bomb_launchers[id]["dir"] = Vector2.from_angle(deg_to_rad(float(int(state[turns_at + id - 1]) - 360)))
			_aim_barrel(id)
	var objects: Array = transport.object_states
	for index: int in range(boxes.size()):
		if not bool(boxes[index]["bomb"]) or index >= objects.size():
			continue
		var gone: bool = int(objects[index][2]) == BOMB_AWAY
		if gone and not bool(boxes[index].get("seen_away", false)):
			_show_blast((boxes[index]["node"] as Node2D).position)
		boxes[index]["seen_away"] = gone


## "1 · 장전됨" (gold when it can fire now), "1 · 재충전", "1 · 비어 있음";
## a broken target fades.
func _show_launchers() -> void:
	var tick: int = transport.player_tick
	for id: int in bomb_launchers:
		var pad: Dictionary = bomb_launchers[id]
		var label: Label = pad["label"]
		var loaded: bool = int(pad["loaded"]) >= 0
		var ready_now: bool = tick >= int(launch_ready[id - 1])
		label.text = "%d · %s" % [id, ("장전됨" if ready_now else "재충전") if loaded else "비어 있음"]
		label.add_theme_color_override("font_color", Color("c78a12") if loaded and ready_now else Color("21384f"))
	for target: String in bomb_targets:
		(bomb_targets[target]["node"] as Node2D).modulate.a = 0.25 if bool(bomb_targets[target]["broken"]) else 1.0


# ------------------------------------------ W3-4b the gatekeeper (9-3)
# User decisions 2026-10-17: the gatekeeper drifts like the 3-3 boss and only
# shoots arrows that home in on their target all the way (turning at most a
# few degrees a tick, so running and the roofs ("cover") let you dodge; terrain
# and a shield stop them). It keeps changing which launcher ledge door S leads
# to: every 5 s, every 3 s in phase 2 (from the fight's start tick, the same on
# both peers; the door blinks before it changes; 9-3 has no door S since the
# 2026-10-18 rework). The ledge launchers load their own bombs (T1-G); a bomb
# hit costs 1 of 6 HP. Downs and the choice as in 3-3.

const HOMING_SPEED: float = 280.0 # A little faster than walking: run under a roof.
const HOMING_TURN: float = 2.2 # Degrees per tick.
const HOMING_LIFE: int = 420
const GATE_ARROW_GAP: Dictionary = {1: 150, 2: 100}
const GATE_SWAP: Dictionary = {1: 300, 2: 180}
const GATE_DOORS: Array[String] = ["L1", "L2", "L3"]
var homing: Dictionary[int, Dictionary] = {} # id -> {position, previous, dir, target, born, node}
var _homing_next_id: int = 1


func _step_gatekeeper(tick: int) -> void:
	var state: Dictionary = transport.boss_state
	var phase_name: String = str(state.get("state", ""))
	var start: int = int(state.get("start", tick))
	var at: Vector2 = BOSS.position(tick - start)
	if phase_name != "defeated":
		boss.position = at
	var fighting: bool = phase_name == "fight"
	var phase: int = 2 if int(state.get("phase2", 0)) > 0 else 1
	var eye: Polygon2D = boss.get_node("Eye") as Polygon2D
	eye.color = Color("f3eee2")
	_show_arcs(at, fighting)
	if fighting:
		_gate_pairs(tick, start, int(state.get("phase2", 0)))
		var since: int = tick - start - BOSS.GRACE
		var gap: int = GATE_ARROW_GAP[phase]
		if since >= 0:
			var until: int = gap - 1 - posmod(since, gap)
			if until < 30:
				eye.color = Color("ff4d4d") if posmod(until, 8) < 5 else Color("ffb0a0")
			if until == 29:
				_cue(&"warning")
			if until == 0 and transport.role == "host":
				_fire_homing(tick, at, phase)
	if transport.role == "host":
		_step_homing(tick, fighting)
	else:
		_show_homing()


## Door S leads to one ledge door at a time; the ledge doors always lead back.
func _gate_pairs(tick: int, start: int, phase2: int) -> void:
	if not portals.has("S"):
		return
	var period: int = GATE_SWAP[2 if phase2 > 0 else 1]
	var from: int = phase2 if phase2 > 0 else start
	var step: int = floori(float(maxi(tick - from, 0)) / period) + (1000 if phase2 > 0 else 0)
	var target: String = GATE_DOORS[posmod(step * 2 + start, 3)]
	portals["S"]["pair"] = target
	# User report 2026-10-18: show where S leads now. The label is found by name
	# (the door picture's children moved in UI-5); the linked door lights up.
	var left: int = period - posmod(tick - from, period)
	var blink: float = 0.35 if left < 60 and posmod(left, 12) < 6 else 1.0 # About to change.
	var label: Label = world.get_node_or_null("Portal_S/DoorLabel") as Label
	if label != null:
		label.text = "연결 문 S → %s  (%d초)" % [target, ceili(left / 60.0)]
		label.modulate.a = blink
	for door: String in GATE_DOORS:
		var node: Node2D = world.get_node_or_null("Portal_" + door) as Node2D
		if node == null:
			continue
		var linked: bool = door == target
		node.modulate = Color(1.15, 1.15, 0.9) if linked else Color(1, 1, 1, 0.45)
		var door_label: Label = node.get_node_or_null("DoorLabel") as Label
		if door_label != null:
			door_label.text = ("연결 문 %s ← S" % door) if linked else ("연결 문 " + door)
			door_label.modulate.a = blink if linked else 1.0


## Host: an arrow (phase 2: one at each standing player) that homes in.
func _fire_homing(tick: int, at: Vector2, phase: int) -> void:
	var targets: Array[int] = []
	for slot: int in [1, 2]:
		if _alive(slot):
			targets.append(slot)
	if targets.is_empty():
		return
	if phase == 1 and targets.size() > 1:
		targets = [targets[0] if players[targets[0]].position.distance_to(at) <= players[targets[1]].position.distance_to(at) else targets[1]]
	for slot: int in targets:
		var id: int = _homing_next_id
		_homing_next_id += 1
		homing[id] = {"position": at, "previous": at, "dir": (players[slot].position - at).normalized(), "target": slot, "born": tick, "node": _homing_node()}
	get_node("/root/GameAudio").play_sound(&"ui")


func _homing_node() -> Node2D:
	var node: Node2D = Node2D.new()
	var shaft: Line2D = Line2D.new()
	shaft.points = PackedVector2Array([Vector2(-ARROW_LENGTH, 0), Vector2(0, 0)])
	shaft.width = 4.0
	shaft.default_color = Color("5a2a55")
	node.add_child(shaft)
	var head: Polygon2D = Polygon2D.new()
	head.polygon = PackedVector2Array([Vector2(7, 0), Vector2(-4, -7), Vector2(-4, 7)])
	head.color = Color("c0392b")
	node.add_child(head)
	world.add_child(node)
	return node


## Host: steer each arrow a little toward its target, move it, stop it on
## terrain (the roofs), the zone edge or old age; a shield stops it, a body
## hit downs that player (3-3 rule).
func _step_homing(tick: int, fighting: bool) -> void:
	if not fighting:
		_clear_homing()
		return
	var space: PhysicsDirectSpaceState2D = world.get_world_2d().direct_space_state
	var bounds: Rect2 = Rect2(-60, -60, zone_size.x + 120, RULES.VIEW_BOTTOM + 120)
	for id: int in homing.keys():
		var arrow: Dictionary = homing[id]
		var slot: int = arrow["target"]
		var dir: Vector2 = arrow["dir"]
		if _active(slot):
			var want: float = dir.angle_to(players[slot].position - (arrow["position"] as Vector2))
			dir = dir.rotated(clampf(want, -deg_to_rad(HOMING_TURN), deg_to_rad(HOMING_TURN)))
		var previous: Vector2 = arrow["position"]
		var next: Vector2 = previous + dir * HOMING_SPEED / float(Engine.physics_ticks_per_second)
		var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(previous, next, 1)
		if tick - int(arrow["born"]) > HOMING_LIFE or not bounds.has_point(next) or not space.intersect_ray(query).is_empty():
			_drop_homing(id)
			continue
		arrow["dir"] = dir
		arrow["previous"] = previous
		arrow["position"] = next
		var node: Node2D = arrow["node"]
		node.position = next
		node.rotation = dir.angle()
		var stopped: bool = false
		for other: int in [1, 2]:
			if _active(other) and DEFENSE.blocks(defend_masks[other], players[other].position, previous, next):
				stopped = true
				arrow_blocks += 1
		if stopped:
			_drop_homing(id)
			continue
		for other: int in [1, 2]:
			if _alive(other) and not players[other].call("collision_pending") and DEFENSE.hits_body(players[other].position, next):
				_drop_homing(id)
				_boss_hit_player(other, "arrow")
				break


func _drop_homing(id: int) -> void:
	if homing.has(id):
		(homing[id]["node"] as Node2D).queue_free()
		homing.erase(id)


func _clear_homing() -> void:
	for id: int in homing.keys():
		_drop_homing(id)


## Host snapshot: [[id, x, y, angle], ...].
func _homing_state() -> Array:
	var state: Array = []
	for id: int in homing:
		var arrow: Dictionary = homing[id]
		state.append([id, snappedf((arrow["position"] as Vector2).x, 0.1), snappedf((arrow["position"] as Vector2).y, 0.1), snappedf((arrow["dir"] as Vector2).angle(), 0.01)])
	return state


## Client: the Host's arrows, eased toward their latest spots.
func _show_homing() -> void:
	var seen: Dictionary[int, bool] = {}
	for entry: Array in transport.homing_state:
		var id: int = int(entry[0])
		seen[id] = true
		var at: Vector2 = Vector2(float(entry[1]), float(entry[2]))
		if not homing.has(id):
			homing[id] = {"position": at, "previous": at, "dir": Vector2.from_angle(float(entry[3])), "target": 0, "born": 0, "node": _homing_node()}
			(homing[id]["node"] as Node2D).position = at
		var node: Node2D = homing[id]["node"]
		node.position = node.position.lerp(at, 0.5)
		node.rotation = float(entry[3])
	for id: int in homing.keys():
		if not seen.has(id):
			_drop_homing(id)


## Hint over our body for objects; false when nothing to say.
func _object_hint(body: CharacterBody2D) -> bool:
	var text: String = ""
	if int(body.get("carry")) >= 0:
		text = "{interact} 떼기 · 내려놓기  (점프 중 {left} {right}와 떼면 던지기)"
	elif int(body.get("hold_ball")) >= 0:
		text = "{interact} 떼기 · 내려놓기  ({left} {right}와 떼면 던지기)"
	elif _launcher_at(body) >= 0 and not bool(bomb_launchers[_launcher_at(body)].get("fixed", false)):
		text = "{aim} + {left} {right}  발사대 방향" + ("  ·  {interact} 누르고 있기 · 폭탄 들기" if _reachable_box(body) >= 0 else "")
	elif _reachable_box(body) >= 0:
		text = "{interact} 누르고 있기 · 폭탄 들기" if bool(boxes[_reachable_box(body)]["bomb"]) else "{interact} 누르고 있기 · 상자 들기"
	elif not balls.is_empty() and _reachable_ball(body) >= 0:
		text = "{interact} 누르고 있기 · 공 들기"
	if text.is_empty():
		return false
	text = kb.fmt(text)
	lever_hint.visible = true
	lever_hint.text = text
	lever_hint.size.x = 480.0
	lever_hint.position = body.position + Vector2(-lever_hint.size.x * 0.5, -96)
	return true


## The lever our own player stands at, or "".
func _standing_lever() -> String:
	if not players.has(owner_slot) or not _active(owner_slot):
		return ""
	for id: String in levers:
		if (levers[id]["area"] as Area2D).overlaps_body(players[owner_slot]):
			return id
	return ""


func _switch_on(id: String, plate_state: Dictionary) -> bool:
	if bomb_targets.has(id):
		return bool(bomb_targets[id]["broken"]) # W3-4a: a target hit by a bomb.
	if towers.has(id):
		return bool(towers[id]["powered"]) # A receiving tower lit by a wire.
	if plate_state.has(id):
		return bool(plate_state[id])
	return bool(transport.device_state["levers"].get(id, false))


## Host, after both bodies moved: plates by real overlaps, then each gate by
## its rule. A gate about to close waits while a body is inside it (it would
## trap the body in solid terrain otherwise).
func _step_devices() -> void:
	if plates.is_empty() and gates.is_empty() and phases.is_empty():
		return
	_refresh_power() # Gates read the towers lit this step.
	var plate_state: Dictionary = {}
	for id: String in plates:
		var on: bool = false
		for slot: int in [1, 2]:
			if _active(slot) and not players[slot].call("collision_pending") and (plates[id]["area"] as Area2D).overlaps_body(players[slot]):
				on = true
		for box: Dictionary in boxes:
			if int(box["carrier"]) == 0 and (plates[id]["area"] as Area2D).overlaps_body(box["rigid"]):
				on = true # W3-2a: a box resting on it.
		for ball: Dictionary in balls:
			if (plates[id]["area"] as Area2D).overlaps_body(ball["rigid"]):
				on = true # W3-2b: a ball on it.
		for clone: CharacterBody2D in clones.values():
			if not clone.call("collision_pending") and (plates[id]["area"] as Area2D).overlaps_body(clone):
				on = true # W3-3: a resting clone presses it.
		plate_state[id] = on
	var gate_state: Array = []
	for index: int in range(gates.size()):
		var gate: Dictionary = gates[index]
		var open: bool = true
		for id: String in gate["needs"]:
			open = open and _switch_on(id, plate_state)
		if not (gate["any"] as PackedStringArray).is_empty():
			var some: bool = false
			for id: String in gate["any"]:
				some = some or _switch_on(id, plate_state)
			open = open and some
		var was_open: bool = index < transport.device_state["gates"].size() and bool(transport.device_state["gates"][index])
		if not open and was_open:
			for slot: int in [1, 2]:
				if _active(slot) and (gate["rect"] as Rect2).intersects(Rect2(players[slot].position - Vector2(15, 15), Vector2(30, 30))):
					open = true # Wait until the body is out.
			if not open:
				_push_out_of_gate(gate["rect"])
		gate_state.append(open)
	transport.set_device_inputs(plate_state, gate_state, _phase_states())


## Host, a gate closing (user decision 2026-10-18, same in single): clones,
## boxes and balls inside are pushed out to the nearer side; players still
## keep it open until they are out.
func _push_out_of_gate(rect: Rect2) -> void:
	for clone: CharacterBody2D in clones.values():
		if rect.intersects(Rect2(clone.position - Vector2(15, 15), Vector2(30, 30))):
			clone.position.x = _gate_side(rect, clone.position.x, 15.0)
	for index: int in range(boxes.size()):
		var rigid: RigidBody2D = boxes[index]["rigid"]
		if int(boxes[index]["carrier"]) == 0 and rect.intersects(Rect2(rigid.position - Vector2.ONE * BOX_SIZE * 0.5, Vector2.ONE * BOX_SIZE)):
			_place_box(index, Vector2(_gate_side(rect, rigid.position.x, BOX_SIZE * 0.5), rigid.position.y), Vector2.ZERO)
	for index: int in range(balls.size()):
		var rigid: RigidBody2D = balls[index]["rigid"]
		if int(balls[index]["holder"]) == 0 and rect.intersects(Rect2(rigid.position - Vector2.ONE * BALL_RADIUS, Vector2.ONE * BALL_RADIUS * 2.0)):
			_place_ball(index, Vector2(_gate_side(rect, rigid.position.x, BALL_RADIUS), rigid.position.y), Vector2.ZERO)


## x just outside a gate on the side nearer to `x`.
static func _gate_side(rect: Rect2, x: float, half: float) -> float:
	return rect.position.x - half - 1.0 if x < rect.get_center().x else rect.end.x + half + 1.0


## Both peers: the Host-confirmed device state on screen and in collision.
func _apply_devices() -> void:
	if transport == null:
		return
	var state: Dictionary = transport.device_state
	for id: String in levers:
		var on: bool = bool(state["levers"].get(id, false))
		_cue_change("lever:" + id, on, &"lever", &"lever")
		var handle: Line2D = levers[id]["handle"]
		handle.rotation = 0.5 if on else -0.5
		handle.default_color = LEVER_ON if on else LEVER_OFF
		ART.set_lever(levers[id]["art_on"], levers[id]["art_off"], on)
	for id: String in plates:
		var pressed: bool = bool(state["plates"].get(id, false))
		_cue_change("plate:" + id, pressed, &"plate_press", &"plate_release")
		var top: ColorRect = plates[id]["top"]
		top.color = PLATE_ON if pressed else PLATE_OFF
		(top.get_child(0) as CanvasItem).modulate = Color("ffc98a") if pressed else Color.WHITE
		(top.get_child(0) as Control).position.y = -1.0 if pressed else -4.0 # Sinks while pressed (UI-7).
		top.position.y = -PLATE_HEIGHT * (0.5 if pressed else 1.0)
	_refresh_power()
	_refresh_devices()
	for index: int in range(phases.size()):
		_set_phase(index, index < state["phases"].size() and bool(state["phases"][index]))
	for index: int in range(gates.size()):
		var open: bool = index < state["gates"].size() and bool(state["gates"][index])
		_cue_change("gate:%d" % index, open, &"door_open", &"door_close")
		(gates[index]["shape"] as CollisionShape2D).set_deferred("disabled", open)
		(gates[index]["visual"] as ColorRect).modulate.a = 0.18 if open else 1.0 # The stripes fade too (UI-5).


## Device sound on both peers, from the states they both apply. Quiet while
## the zone is being built (its first states are not player actions).
func _cue(event: StringName) -> void:
	if _quiet_until >= 0 and Time.get_ticks_msec() >= _quiet_until:
		_sound(event)


## Transport signals can still reach a zone that is leaving the tree.
func _sound(event: StringName) -> void:
	if is_inside_tree():
		get_node("/root/GameAudio").play_sound(event)


## A state seen for the first time is only remembered (Codex review: a tower
## lit from the start played power_on while the zone loaded).
func _cue_change(key: String, on: bool, on_event: StringName, off_event: StringName) -> void:
	if _heard.has(key) and bool(_heard[key]) != on:
		_cue(on_event if on else off_event)
	_heard[key] = on


## "F  레버" over the lever our player stands at.
func _update_lever_hint() -> void:
	if lever_hint == null:
		return
	var free: bool = transport != null and not transport.is_editing(owner_slot) and _hold.is_empty()
	var portal: String = _standing_portal() if free else ""
	var lever: String = _standing_lever() if free and portal.is_empty() else ""
	var device: String = _standing_device() if free and lever.is_empty() and portal.is_empty() else ""
	lever_hint.visible = not lever.is_empty() or not device.is_empty() or not portal.is_empty()
	var clone_button: int = _clone_device_at(players[owner_slot]) if free and portal.is_empty() and players.has(owner_slot) else -1
	lever_hint.visible = lever_hint.visible or clone_button >= 0
	if not portal.is_empty():
		lever_hint.text = kb.fmt("{interact}  연결 문")
		lever_hint.position = (portals[portal]["center"] as Vector2) + Vector2(-lever_hint.size.x * 0.5, -110)
	elif clone_button >= 0:
		var text: String = "{interact}  분신 만들기"
		if clones.has(owner_slot):
			# T2-D3 (user 2026-10-20): another machine's button makes your one clone anew there.
			text = "분신이 이미 있음 · {clone}로 바꾸기" if int(_clone_device.get(owner_slot, clone_button)) == clone_button else "{interact}  새로 분신 불러오기 · 있던 분신은 사라짐"
		lever_hint.text = kb.fmt(text)
		lever_hint.position = (clone_devices[clone_button]["button"] as Vector2) + Vector2(-lever_hint.size.x * 0.5, -120)
	elif not lever.is_empty():
		lever_hint.text = kb.fmt("{interact}  레버")
		lever_hint.position = (levers[lever]["area"] as Area2D).position + Vector2(-lever_hint.size.x * 0.5, -96)
	elif free and players.has(owner_slot) and _active(owner_slot) and _object_hint(players[owner_slot]):
		pass # User feedback 2026-10-17: what F (and Shift) do with bombs, boxes and launchers.
	elif not device.is_empty():
		var busy: bool = (transport.device_state["pending"] as Dictionary).has(device)
		lever_hint.text = "다른 플레이어가 조작 중" if busy else kb.fmt("{interact} + {left} {right}  계수" if dials.has(device) else "{interact} + {left} {right}  함수 · {interact} + ↑ ↓  %s" % repairs[device]["broken"])
		lever_hint.position = (dials.get(device, repairs.get(device, {}))["area"] as Area2D).position + Vector2(-lever_hint.size.x * 0.5, -136)
	ART.keep_in_view(lever_hint, camera) # UI list 9: never cut at the screen edge.


# ==========================================
# World 2 circuits (W2-1): Graph roles (Ctrl+Q simple / Ctrl+W electric in the
# edit window), towers, wires drawn by players or by the map, shocks, spike
# Graphs. Power follows only the confirmed Graphs and the Host device state,
# so both peers compute the same; the Host alone judges shocks and spikes.
# ==========================================

## Tower on the floor with a terminal ring a wire must pass (±0.25 unit).
## "source" feeds power; "off_when" switches (any on) cut it, "on_when"
## switches (all on) are needed for it.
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
	label.text = String(data.get("label", "전원" if source else "받는 탑"))
	label.position = terminal + Vector2(-50, -46)
	label.size = Vector2(100, 24)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color("21384f"))
	node.add_child(label)
	world.add_child(node)
	towers[String(data["id"])] = {"terminal": terminal, "source": source, "powered": false, "ring": ring,
		"off_when": PackedStringArray(data.get("off_when", [])), "on_when": PackedStringArray(data.get("on_when", []))}


func _tower_line(parent: Node, points: Array, width: float) -> void:
	var line: Line2D = Line2D.new()
	line.points = PackedVector2Array(points)
	line.width = width
	line.default_color = Color("21384f")
	parent.add_child(line)


## A wire drawn by the map (no pencil): the same electric Graph as a player's.
func _add_fixed_wire(data: Dictionary) -> void:
	var id: String = data["id"]
	var graph: GraphPlatform = _new_graph(data["origin"], float(data["x_max"]), WIRE_OFF)
	graph.try_set_formula(String(data["formula"]))
	graph.confirm_graph()
	graph.graph_label.hide()
	graph.show()
	fixed_wires[id] = graph
	_make_wire(id, graph)


func _wire_graph(id: String) -> GraphPlatform:
	return fixed_wires[id] if fixed_wires.has(id) else edit_graphs[id]


## A confirmed edit Graph shown in its role (and its spikes for a spike point).
func _apply_role(id: String, edit_role: String) -> void:
	var graph: GraphPlatform = edit_graphs[id]
	wires.erase(id)
	var sparks: Node = graph.get_node_or_null("Sparks") # No crackle left on a non-wire Graph (Codex review UI-7).
	if sparks != null:
		graph.remove_child(sparks)
		sparks.queue_free()
	_clear_wind(id)
	if edit_role == "electric" and point_kinds.get(id, "normal") == "normal":
		_make_wire(id, graph)
	elif edit_role == "wind" and point_kinds.get(id, "normal") == "normal":
		_make_wind(id, graph)
	else:
		graph.graph_color = AUTO_COLOR if point_kinds.get(id, "normal") == "auto" else GRAPH_COLOR
		graph.line_width = GRAPH_WIDTH
		graph.activate_collision()
		_rebuild_lines(graph, graph.collision_body.collision_layer, graph.collision_body.collision_mask)
	if spike_spans.has(id):
		_build_spikes(id)


## Electric: no ground (all bodies pass), found by queries on WIRE_LAYER only.
func _make_wire(id: String, graph: GraphPlatform) -> void:
	graph.deactivate_collision()
	graph.graph_color = WIRE_OFF
	graph.line_width = 5.0
	_rebuild_lines(graph, WIRE_LAYER, 0)
	wires[id] = _new_wire(graph)


## Line2D width is set when the lines are built: rebuild, keeping the layers.
func _rebuild_lines(graph: GraphPlatform, layer: int, mask: int) -> void:
	graph.build_graph()
	graph.graph_label.hide()
	graph.collision_body.collision_layer = layer
	graph.collision_body.collision_mask = mask


## Unbroken pieces of a wire (a Graph torn at an asymptote is several wires)
## and the towers whose terminal each piece passes (same as single-player).
func _new_wire(graph: GraphPlatform) -> Dictionary:
	var reach: float = TERMINAL_REACH * RULES.PIXELS_PER_UNIT + 0.01
	var piece_of: Dictionary[String, int] = {}
	var best: Dictionary[String, float] = {}
	var shape_piece: PackedInt32Array = PackedInt32Array()
	var piece: int = -1
	var last_end: Vector2 = Vector2.INF
	for segment: SegmentShape2D in _wire_segments(graph):
		if not segment.a.is_equal_approx(last_end):
			piece += 1
		last_end = segment.b
		shape_piece.append(piece)
		for tower: String in towers:
			var terminal: Vector2 = (towers[tower]["terminal"] as Vector2) - graph.position
			var gap: float = Geometry2D.get_closest_point_to_segment(terminal, segment.a, segment.b).distance_to(terminal)
			if gap <= reach and gap < float(best.get(tower, INF)):
				best[tower] = gap
				piece_of[tower] = piece
	var pieces: Array[PackedStringArray] = []
	var live: Array[bool] = []
	for index: int in range(piece + 1):
		var group: PackedStringArray = PackedStringArray()
		for tower: String in piece_of:
			if piece_of[tower] == index:
				group.append(tower)
		pieces.append(group)
		live.append(false)
	return {"pieces": pieces, "shape_piece": shape_piece, "live": live}


func _wire_segments(graph: GraphPlatform) -> Array[SegmentShape2D]:
	var segments: Array[SegmentShape2D] = []
	for child: Node in graph.collision_body.get_children():
		if child is CollisionShape2D and (child as CollisionShape2D).shape is SegmentShape2D:
			segments.append((child as CollisionShape2D).shape as SegmentShape2D)
	return segments


## A source feeds power unless an off switch is on or an on switch is off.
func _source_live(tower: String) -> bool:
	if not bool(towers[tower]["source"]):
		return false
	for id: String in towers[tower]["off_when"]:
		if _device_on(id):
			return false
	for id: String in towers[tower]["on_when"]:
		if not _device_on(id):
			return false
	return true


func _device_on(id: String) -> bool:
	if transport == null:
		return false
	var state: Dictionary = transport.device_state
	return bool(state["levers"].get(id, state["plates"].get(id, false)))


## Both peers: current spreads from live sources through every wire piece.
func _refresh_power() -> void:
	if towers.is_empty():
		return
	var powered: Dictionary[String, bool] = {}
	for tower: String in towers:
		if _source_live(tower):
			powered[tower] = true
	var broken: Dictionary = transport.boss_state.get("broken", {}) if transport != null and (boss_kind == "generator" or not restore_spots.is_empty()) else {}
	var cut: Dictionary = _cut_pieces() # W3-2b: a box or ball on a wire piece.
	var spread: bool = true
	while spread:
		spread = false
		for id: String in wires:
			if broken.has(id):
				continue # Hit by an orb: dark, no power until mended (W2-3b).
			var pieces: Array = wires[id]["pieces"]
			for piece: int in range(pieces.size()):
				if (cut.get(id, {}) as Dictionary).has(piece):
					continue
				var group: PackedStringArray = pieces[piece]
				var live: bool = false
				for tower: String in group:
					live = live or powered.has(tower)
				if live:
					for tower: String in group:
						if not powered.has(tower):
							powered[tower] = true
							spread = true
	for id: String in wires:
		var live: Array[bool] = []
		var pieces: Array = wires[id]["pieces"]
		for piece: int in range(pieces.size()):
			var group: PackedStringArray = pieces[piece]
			var on: bool = false
			if broken.has(id) or (cut.get(id, {}) as Dictionary).has(piece):
				live.append(false)
				continue
			for tower: String in group:
				on = on or powered.has(tower)
			live.append(on)
		wires[id]["live"] = live
		_show_wire(id)
	for tower: String in towers:
		_cue_change("tower:" + tower, powered.has(tower), &"power_on", &"power_off")
		towers[tower]["powered"] = powered.has(tower)
		(towers[tower]["ring"] as Line2D).default_color = ROLE_COLORS["electric"] if powered.has(tower) else WIRE_OFF
		ART.set_powered((towers[tower]["ring"] as Node).get_parent(), powered.has(tower)) # Sparking cap (UI-7).


const SPARK_SECONDS: float = 0.06 # Live wires crackle: new sparks this often (as the single adventure).
var _spark_clock: float = 0.0


## Live wires crackle (user request 2026-10-17): short zigzag sparks jump to
## new spots along the lit pieces only. Drawing only, on both peers.
func _crackle_wires() -> void:
	for id: String in wires:
		var graph: GraphPlatform = _wire_graph(id)
		if graph == null:
			continue
		var holder: Node2D = graph.get_node_or_null("Sparks") as Node2D
		if holder == null:
			holder = Node2D.new()
			holder.name = "Sparks"
			holder.z_index = 2
			graph.add_child(holder)
		for child: Node in holder.get_children():
			child.queue_free()
		var live: Array[bool] = wires[id]["live"]
		var lines: Array[Line2D] = [graph.graph_line]
		lines.append_array(graph.extra_lines)
		var lit: Array[Line2D] = []
		for index: int in range(lines.size()):
			if index < live.size() and live[index] and lines[index].points.size() >= 2:
				lit.append(lines[index])
		holder.visible = graph.visible and not lit.is_empty()
		if not holder.visible:
			continue
		for spark: int in range(4):
			var line: Line2D = lit.pick_random()
			var k: int = randi() % (line.points.size() - 1)
			var a: Vector2 = graph.to_local(line.to_global(line.points[k]))
			var b: Vector2 = graph.to_local(line.to_global(line.points[k + 1]))
			if a.distance_to(b) < 0.5:
				continue
			var along: Vector2 = (b - a).normalized()
			var up: Vector2 = _up_of(along)
			var at: Vector2 = a.lerp(b, randf())
			var zigzag: Line2D = Line2D.new()
			for step: int in range(5):
				zigzag.add_point(at + along * (step * 5.0 - 10.0) + up * randf_range(-7.0, 7.0))
			zigzag.width = 2.0
			zigzag.default_color = Color("e6f7ff") if (transport.boss_state.get("cover", {}) as Dictionary).has(id) else Color("fff6b0")
			holder.add_child(zigzag)


## Lit pieces glow, dead ones are dull (line i = piece i).
func _show_wire(id: String) -> void:
	var graph: GraphPlatform = _wire_graph(id)
	var live: Array[bool] = wires[id]["live"]
	var lines: Array[Line2D] = [graph.graph_line]
	lines.append_array(graph.extra_lines)
	var covered: bool = transport != null and (transport.boss_state.get("cover", {}) as Dictionary).has(id)
	for index: int in range(lines.size()):
		var on: bool = index < live.size() and live[index]
		lines[index].default_color = (COVER_COLOR if covered else ROLE_COLORS["electric"]) if on else WIRE_OFF
		lines[index].width = 7.0 if on else 5.0


## Host: the body touches a live wire piece (dead pieces are passed through).
func _touches_live_wire(body: CharacterBody2D) -> bool:
	if wires.is_empty():
		return false
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var square: RectangleShape2D = RectangleShape2D.new()
	square.size = Vector2(30, 30)
	query.shape = square
	query.transform = Transform2D(0.0, body.position)
	query.collision_mask = WIRE_LAYER
	for hit: Dictionary in world.get_world_2d().direct_space_state.intersect_shape(query, 32):
		for id: String in wires:
			if _wire_graph(id).collision_body == hit["collider"]:
				var shape_piece: PackedInt32Array = wires[id]["shape_piece"]
				var shape: int = int(hit["shape"])
				var live: Array[bool] = wires[id]["live"]
				if shape < shape_piece.size() and shape_piece[shape] < live.size() and live[shape_piece[shape]]:
					return true
	return false


## Small spikes along the confirmed Graph on the map's stretches.
func _build_spikes(id: String) -> void:
	if spike_marks.has(id):
		spike_marks[id].queue_free()
	var graph: GraphPlatform = edit_graphs[id]
	var marks: Node2D = Node2D.new()
	marks.position = graph.position
	for span: Vector2 in spike_spans[id]:
		var u: float = span.x + 0.1
		while u < span.y:
			var y: float = graph.calculate_y(u)
			if is_finite(y) and y >= graph.clip_y_min and y <= graph.clip_y_max:
				var at: Vector2 = graph.math_to_local(u, y)
				var spike: Polygon2D = Polygon2D.new()
				spike.polygon = PackedVector2Array([at + Vector2(-5, -2), at + Vector2(0, -12), at + Vector2(5, -2)])
				spike.color = SPIKE_COLOR
				marks.add_child(spike)
			u += 0.2
	world.add_child(marks)
	spike_marks[id] = marks


## Host: the body stands on (or slides against) a spike Graph with its feet
## over a spike stretch. Walking along a flat Graph reports no slide contact,
## so the strip under the feet counts too.
func _on_spikes(body: CharacterBody2D) -> bool:
	if spike_spans.is_empty():
		return false
	var touched: Array[Object] = []
	var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
	var strip: RectangleShape2D = RectangleShape2D.new()
	strip.size = Vector2(26, 6)
	query.shape = strip
	query.transform = Transform2D(0.0, body.position + Vector2(0, 16))
	query.collision_mask = 1
	for hit: Dictionary in world.get_world_2d().direct_space_state.intersect_shape(query, 8):
		touched.append(hit["collider"])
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


## Chips over the screen while our player edits: the two roles with their
## keys, the one in use filled (spike points draw simple Graphs only).
func _refresh_chips() -> void:
	for child: Node in role_chips.get_children():
		role_chips.remove_child(child)
		child.queue_free()
	var point: String = transport.editing_point(owner_slot) if transport != null else ""
	role_chips.visible = edit_window.visible and edit_points.has(point)
	if not role_chips.visible:
		return
	if point_kinds.get(point, "normal") == "auto":
		role_chips.add_child(_chip("자동이동 그래프 · 올라타면 움직임", AUTO_COLOR, true))
		return
	if point_kinds.get(point, "normal") != "normal":
		role_chips.add_child(_chip("가시 그래프 · 역할은 단순 고정", SPIKE_COLOR, true))
		return
	if edit_role == "wind" and not _rides_here():
		edit_role = "simple" # The wind is a World 3 role.
	role_chips.add_child(_role_banner({"simple": "단순", "electric": "전기", "wind": "바람"}.get(edit_role, "단순"), ROLE_COLORS.get(edit_role, ROLE_COLORS["simple"])))
	role_chips.add_child(_chip("Ctrl+Q  단순", ROLE_COLORS["simple"], edit_role == "simple"))
	role_chips.add_child(_chip("Ctrl+W  전기", ROLE_COLORS["electric"], edit_role == "electric"))
	if _rides_here():
		role_chips.add_child(_chip("Ctrl+R  바람", ROLE_COLORS["wind"], edit_role == "wind"))


## The role this Graph gets, big: it stays from the last choice, so a bridge
## after a wire would come out a wire unnoticed (UI list 14).
func _role_banner(role_name: String, color: Color) -> Label:
	var banner: Label = _chip("지금: %s 그래프" % role_name, color, true)
	banner.add_theme_font_size_override("font_size", 26)
	return banner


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


# ==========================================
# World 2 machine devices (W2-2): coefficient dials, function repair devices
# and A/B Graphs. F held at a dial / repair device: ← → (and ↑ ↓ on a repair)
# change a dotted preview both players see; letting go applies it (Host).
# A/B Graphs follow their lever: A solid while it is off, B while it is on; a
# Graph turning solid waits while a body is inside it (Host).
# ==========================================

func _add_dial(data: Dictionary) -> void:
	var id: String = data["id"]
	var origin: Vector2 = data["origin"]
	var x_max: float = float(data["x_max"])
	var area: Area2D = _device_area("Dial_" + id, data["position"], DIAL_COLOR)
	_device_mark(area, [Vector2(0, -42), Vector2(8, -50)])
	dials[id] = {"area": area, "label": area.get_node("Value"), "formula_label": _formula_label(), "graph": _map_graph(origin, x_max, "0", DIAL_COLOR), "preview": _map_preview(origin, x_max, DIAL_COLOR),
		"template": String(data["template"]), "value": float(data.get("value", 1.0)), "min": float(data.get("min", -3.0)), "max": float(data.get("max", 3.0)), "step": float(data.get("step", DEVICE_STEP)), "shown": ""}


func _add_repair(data: Dictionary) -> void:
	var id: String = data["id"]
	var origin: Vector2 = data["origin"]
	var x_max: float = float(data["x_max"])
	var area: Area2D = _device_area("Repair_" + id, data["position"], REPAIR_COLOR)
	_device_mark(area, [Vector2(-6, -46), Vector2(6, -38)])
	var broken: String = String(data.get("broken", "k"))
	repairs[id] = {"area": area, "label": area.get_node("Value"), "formula_label": _formula_label(), "graph": _map_graph(origin, x_max, "0", REPAIR_COLOR), "preview": _map_preview(origin, x_max, REPAIR_COLOR),
		"a": float(data.get("a", 1.0)), "h": float(data.get("h", 0.0)), "k": float(data.get("k", 0.0)), "f": String(data.get("f", "sin")), "broken": broken, "shown": ""}


func _add_phase(data: Dictionary) -> void:
	var group: String = data.get("group", "A")
	var graph: GraphPlatform = _map_graph(data["origin"], float(data["x_max"]), String(data["formula"]), Color("5b6bbf") if group == "A" else Color("bf5b8a"))
	var label: RichTextLabel = _formula_label()
	_place_formula(label, graph, "%s: y = %s" % [group, String(data["formula"])])
	phases.append({"graph": graph, "group": group, "lever": String(data["lever"])})
	_set_phase(phases.size() - 1, false)


## Device on the floor (a post with a round panel) with its value above it.
func _device_area(node_name: String, at: Vector2, color: Color) -> Area2D:
	var area: Area2D = Area2D.new()
	area.name = "Device" + node_name
	area.position = at
	area.collision_layer = 0
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(60, 60)
	shape.shape = box
	shape.position = Vector2(0, -30)
	area.add_child(shape)
	var post: Line2D = Line2D.new()
	post.points = PackedVector2Array([Vector2(0, 0), Vector2(0, -30)])
	post.width = 6.0
	post.default_color = Color("21384f")
	area.add_child(post)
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


func _device_mark(area: Area2D, points: Array) -> void:
	var mark: Line2D = Line2D.new()
	mark.points = PackedVector2Array(points)
	mark.width = 3.0
	mark.default_color = Color("fff3df")
	area.add_child(mark)


func _rich_label(font_size: int) -> RichTextLabel:
	var label: RichTextLabel = RichTextLabel.new()
	label.bbcode_enabled = true
	label.scroll_active = false
	label.autowrap_mode = TextServer.AUTOWRAP_OFF
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("normal_font_size", font_size)
	label.add_theme_color_override("default_color", Color("21384f"))
	return label


func _formula_label() -> RichTextLabel:
	var label: RichTextLabel = _rich_label(18)
	label.size = Vector2(320, 30)
	world.add_child(label)
	return label


## The formula over a map Graph, above its highest point near the left end.
func _place_formula(label: RichTextLabel, graph: GraphPlatform, bbcode: String) -> void:
	label.text = bbcode
	var top: float = INF
	var low: float = graph.get_effective_x_min()
	var u: float = low
	while u <= minf(low + 2.0, graph.get_effective_x_max()):
		var y: float = graph.calculate_y(u)
		if is_finite(y) and y >= graph.clip_y_min and y <= graph.clip_y_max:
			top = minf(top, graph.math_to_local(u, y).y)
		u += 0.1
	if not is_finite(top):
		top = 0.0
	label.position = graph.position + Vector2(low * RULES.PIXELS_PER_UNIT, top - 40.0)


func _map_graph(origin: Vector2, x_max: float, formula: String, color: Color) -> GraphPlatform:
	var graph: GraphPlatform = _new_graph(origin, x_max, color)
	graph.clip_y_min = -floorf((RULES.FALL_DEATH_Y + 15.0 - origin.y) / RULES.PIXELS_PER_UNIT)
	graph.clip_y_max = floorf(origin.y / RULES.PIXELS_PER_UNIT)
	graph.try_set_formula(formula)
	graph.confirm_graph()
	graph.activate_collision()
	graph.graph_label.hide()
	graph.show()
	return graph


func _map_preview(origin: Vector2, x_max: float, color: Color) -> GraphPlatform:
	var preview: GraphPlatform = _new_graph(origin, x_max, Color(color, 0.6))
	preview.clip_y_min = -floorf((RULES.FALL_DEATH_Y + 15.0 - origin.y) / RULES.PIXELS_PER_UNIT)
	preview.clip_y_max = floorf(origin.y / RULES.PIXELS_PER_UNIT)
	return preview


## {value} of a dial, {f, v} of a repair (v = the broken coefficient).
func _device_formula(id: String, state: Dictionary) -> String:
	if dials.has(id):
		return String(dials[id]["template"]).replace("{a}", "(%s)" % _number(float(state["value"])))
	var repair: Dictionary = repairs[id]
	var coef: Dictionary = {"a": repair["a"], "h": repair["h"], "k": repair["k"]}
	coef[String(repair["broken"])] = float(state["v"])
	var inner: String = "(x-(%s))" % _number(float(coef["h"]))
	var body: String = String(state["f"]) + inner
	match String(state["f"]):
		"x2":
			body = inner + "^2"
		"x3":
			body = inner + "^3"
		"x":
			body = inner
	return "(%s)*%s+(%s)" % [_number(float(coef["a"])), body, _number(float(coef["k"]))]


func _number(value: float) -> String:
	return str(snappedf(value, 0.01))


func _shown_number(value: float) -> String:
	var rounded: float = snappedf(value, 0.01)
	return str(int(rounded)) if is_equal_approx(rounded, roundf(rounded)) else str(rounded)


func _paint(text: String, color: String) -> String:
	return "[color=%s]%s[/color]" % [color, text]


## The formula as read (the changeable parts coloured), as single-player.
func _pretty_formula(id: String, state: Dictionary) -> String:
	if dials.has(id):
		return String(dials[id]["template"]).replace("{a}", _paint(_shown_number(float(state["value"])), COEF_COLOR)).replace("*", "·")
	var repair: Dictionary = repairs[id]
	var broken: String = repair["broken"]
	var parts: Dictionary = {}
	for key: String in ["a", "h", "k"]:
		var value: float = float(state["v"]) if key == broken else float(repair[key])
		parts[key] = _paint(_shown_number(value), COEF_COLOR) if key == broken else _shown_number(value)
	var f: String = state["f"]
	var inner: String = "x" if (broken != "h" and is_zero_approx(float(repair["h"]))) else "x−(%s)" % parts["h"]
	var body: String = _paint(REPAIR_NAMES.get(f, f), FUNC_COLOR) + "(%s)" % inner
	match f:
		"x":
			body = _paint("(%s)" % inner, FUNC_COLOR)
		"x2":
			body = "(%s)%s" % [inner, _paint("²", FUNC_COLOR)]
		"x3":
			body = "(%s)%s" % [inner, _paint("³", FUNC_COLOR)]
	var text: String = "%s·%s" % [parts["a"], body]
	if broken == "k" or not is_zero_approx(float(repair["k"])):
		text += " + %s" % parts["k"]
	return text


func _device_text(id: String, state: Dictionary, held: bool) -> String:
	if dials.has(id):
		return "[center]a = %s[/center]" % _paint(_shown_number(float(state["value"])), COEF_COLOR)
	var f: String = state["f"]
	var index: int = RULES.REPAIR_FUNCS.find(f)
	var before: String = RULES.REPAIR_FUNCS[posmod(index - 1, RULES.REPAIR_FUNCS.size())]
	var after: String = RULES.REPAIR_FUNCS[posmod(index + 1, RULES.REPAIR_FUNCS.size())]
	var name: String = _paint(REPAIR_NAMES.get(f, f), FUNC_COLOR)
	var cards: String = "%s ‹ %s › %s" % [REPAIR_NAMES.get(before, before), name, REPAIR_NAMES.get(after, after)] if held else name
	var broken: String = repairs[id]["broken"]
	return "[center]%s\n%s = %s[/center]" % [cards, broken, _paint(_shown_number(float(state["v"])), COEF_COLOR)]


## Both peers: a device's real Graph from the applied state, the dotted
## preview from our own hold or the partner's (Host-sent) pending one.
func _show_device(id: String) -> void:
	var device: Dictionary = dials[id] if dials.has(id) else repairs[id]
	var state: Dictionary = transport.device_state
	var applied: Dictionary = {"value": float(state["dials"].get(id, device.get("value", 0.0)))} if dials.has(id) else (state["repairs"].get(id, {"f": device["f"], "v": device[device["broken"]]}) as Dictionary)
	var held: Dictionary = {}
	if String(_hold.get("id", "")) == id:
		held = _hold["state"]
	elif (state["pending"] as Dictionary).has(id):
		held = state["pending"][id]
	var graph: GraphPlatform = device["graph"]
	var formula: String = _device_formula(id, applied)
	if device["shown"] != formula:
		device["shown"] = formula
		graph.try_set_formula(formula)
		graph.graph_label.hide()
	var preview: GraphPlatform = device["preview"]
	if held.is_empty():
		preview.hide()
		_place_formula(device["formula_label"], graph, _pretty_formula(id, applied))
		(device["label"] as RichTextLabel).text = _device_text(id, applied, false)
		return
	if preview.try_set_formula(_device_formula(id, held)):
		preview.build_graph()
		preview.set_preview_mode()
		preview.graph_label.hide()
		_dash(preview, true)
		var lines: Array[Line2D] = [preview.graph_line]
		lines.append_array(preview.extra_lines)
		for line: Line2D in lines:
			line.default_color = Color(graph.graph_color, 0.9)
		preview.show()
		_place_formula(device["formula_label"], preview, _pretty_formula(id, held))
	(device["label"] as RichTextLabel).text = _device_text(id, held, true)


## Dotted line look (Line2D texture tiled along the line).
func _dash(graph: GraphPlatform, dotted: bool) -> void:
	_dash_tex()
	var lines: Array[Line2D] = [graph.graph_line]
	lines.append_array(graph.extra_lines)
	for line: Line2D in lines:
		line.texture = _dash_texture if dotted else null
		line.texture_mode = Line2D.LINE_TEXTURE_TILE if dotted else Line2D.LINE_TEXTURE_NONE
		line.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED if dotted else CanvasItem.TEXTURE_REPEAT_PARENT_NODE


func _dash_tex() -> ImageTexture:
	if _dash_texture == null:
		var image: Image = Image.create(16, 4, false, Image.FORMAT_RGBA8)
		image.fill(Color(1, 1, 1, 0))
		image.fill_rect(Rect2i(0, 0, 9, 4), Color.WHITE)
		_dash_texture = ImageTexture.create_from_image(image)
	return _dash_texture


## Solid = walkable (layer 1); dotted = GHOST_LAYER, passed by every body.
func _set_phase(index: int, solid: bool) -> void:
	var graph: GraphPlatform = phases[index]["graph"]
	graph.collision_body.collision_layer = 1 if solid else GHOST_LAYER
	graph.collision_body.collision_mask = 1 if solid else 0
	graph.modulate.a = 1.0 if solid else 0.55
	_dash(graph, not solid)


## Host: A solid while its lever is off, B while it is on; turning solid waits
## while a body is inside the Graph.
func _phase_states() -> Array:
	var states: Array = []
	for index: int in range(phases.size()):
		var entry: Dictionary = phases[index]
		var want: bool = _device_on(String(entry["lever"])) == (String(entry["group"]) == "B")
		var was: bool = index < transport.device_state["phases"].size() and bool(transport.device_state["phases"][index])
		if want and not was and _phase_blocked(entry["graph"]):
			want = false # Not yet: someone is inside.
		states.append(want)
	return states


func _phase_blocked(graph: GraphPlatform) -> bool:
	for slot: int in [1, 2]:
		if not _active(slot):
			continue
		var query: PhysicsShapeQueryParameters2D = PhysicsShapeQueryParameters2D.new()
		var square: RectangleShape2D = RectangleShape2D.new()
		square.size = Vector2(30, 30)
		query.shape = square
		query.transform = Transform2D(0.0, players[slot].position)
		query.collision_mask = GHOST_LAYER
		for hit: Dictionary in world.get_world_2d().direct_space_state.intersect_shape(query, 8):
			if hit["collider"] == graph.collision_body:
				return true
	return false


## Host: our own body really stands at this dial / repair device.
func _device_contact(slot: int, id: String) -> bool:
	var device: Dictionary = dials.get(id, repairs.get(id, {}))
	return not device.is_empty() and _near_device(slot, device["area"])


func _standing_device() -> String:
	if not players.has(owner_slot) or not _active(owner_slot):
		return ""
	for id: String in dials:
		if (dials[id]["area"] as Area2D).overlaps_body(players[owner_slot]):
			return id
	for id: String in repairs:
		if (repairs[id]["area"] as Area2D).overlaps_body(players[owner_slot]):
			return id
	return ""


## Our own F hold at a device (every physics step). True while holding: our
## player stands still, ↑ is no jump. Each change sends the preview.
func _step_device_hold() -> bool:
	if dials.is_empty() and repairs.is_empty():
		return false
	var busy: bool = menu.visible or back_dialog.visible or transport.is_editing(owner_slot) or _downed(owner_slot)
	if not _hold.is_empty() and (transport.adventure_deaths != int(_hold["deaths"]) or not _active(owner_slot)):
		_hold.clear() # A death: the Host already dropped the preview.
		_refresh_devices()
		return false
	if _hold.is_empty():
		var id: String = _standing_device()
		if busy or id.is_empty() or not Input.is_action_pressed("adv_interact") or (transport.device_state["pending"] as Dictionary).has(id):
			return false
		var start: Dictionary = {"value": float(transport.device_state["dials"][id])} if dials.has(id) else (transport.device_state["repairs"][id] as Dictionary).duplicate()
		_hold = {"id": id, "state": start, "held": 0, "held_v": 0, "deaths": transport.adventure_deaths}
		_send_hold("hold")
		_refresh_devices()
		return true
	var owner: int = int(transport.device_state["pending"].get(String(_hold["id"]), {}).get("slot", 0))
	if owner != 0 and owner != owner_slot:
		_hold.clear() # The partner's hold won (Codex review W2-2): show theirs, walk again.
		_refresh_devices()
		return false
	if busy or _standing_device() != String(_hold["id"]):
		transport.request_device(String(_hold["id"]), "cancel") # Also when pushed off the device.
		_hold.clear()
		_refresh_devices()
		return false
	if not Input.is_action_pressed("adv_interact"):
		var state: Dictionary = _hold["state"]
		var id: String = _hold["id"]
		_hold.clear() # Before the Host's synchronous apply redraws (Codex review W2-2).
		if dials.has(id):
			transport.request_device(id, "release", float(state["value"]))
		else:
			transport.request_device(id, "release", float(state["v"]), String(state["f"]))
		_refresh_devices()
		return false
	var id: String = _hold["id"]
	var state: Dictionary = _hold["state"]
	var changed: bool = false
	var turn: float = Input.get_axis("adv_left", "adv_right")
	if turn == 0.0:
		_hold["held"] = 0
	else:
		var held: int = _hold["held"]
		_hold["held"] = held + 1
		if held == 0 or (held >= HOLD_REPEAT_DELAY and (held - HOLD_REPEAT_DELAY) % HOLD_REPEAT_EVERY == 0):
			if dials.has(id):
				state["value"] = clampf(float(state["value"]) + signf(turn) * float(dials[id]["step"]), float(dials[id]["min"]), float(dials[id]["max"]))
			else:
				var index: int = RULES.REPAIR_FUNCS.find(String(state["f"]))
				state["f"] = RULES.REPAIR_FUNCS[posmod(index + int(signf(turn)), RULES.REPAIR_FUNCS.size())]
			changed = true
	if repairs.has(id):
		var lift: float = (1.0 if Input.is_physical_key_pressed(KEY_UP) else 0.0) - (1.0 if Input.is_physical_key_pressed(KEY_DOWN) else 0.0)
		if lift == 0.0:
			_hold["held_v"] = 0
		else:
			var held_v: int = _hold["held_v"]
			_hold["held_v"] = held_v + 1
			if held_v == 0 or (held_v >= HOLD_REPEAT_DELAY and (held_v - HOLD_REPEAT_DELAY) % HOLD_REPEAT_EVERY == 0):
				state["v"] = clampf(float(state["v"]) + lift * DEVICE_STEP, -RULES.REPAIR_LIMIT, RULES.REPAIR_LIMIT)
				changed = true
	if changed:
		_send_hold("hold")
		_refresh_devices()
		get_node("/root/GameAudio").play_sound(&"ui")
	return true


func _send_hold(action: String) -> void:
	var state: Dictionary = _hold["state"]
	var id: String = _hold["id"]
	if dials.has(id):
		transport.request_device(id, action, float(state["value"]))
	else:
		transport.request_device(id, action, float(state["v"]), String(state["f"]))


func _refresh_devices() -> void:
	for id: String in dials:
		_show_device(id)
	for id: String in repairs:
		_show_device(id)


# ==========================================
# 6-3 generator boss (W2-3b, user decisions 2026-10-15/16). The 6-2 circuit
# comes along (transport circuit memory). Its shield is down while two or
# more attack towers are lit; keys 1·2·3 then send a bolt from that tower
# (each reloads 4 s) — the Host takes 1 HP at once. Instead of 3-3's laser it
# drops an insulating orb: a warning shadow on a lit wire, then the wire is
# erased; F ×8 at its pencil brings it back (or draw it again). Arrows as 3-3.
# A shock in the fight downs only that player.
# ==========================================

const ATTACK_TOWERS: Array[String] = ["a1", "a2", "a3"]
const ORB_COLOR: Color = Color("6d8fa8")
# The attack is an EMP ring spreading slowly from the tower (user feedback
# 2026-10-16: the boss's drift must be read): it hits if the ring passes the
# boss before it fades out.
const EMP_SPEED: float = 170.0 # px per second
const EMP_RANGE: float = 420.0
const EMP_BAND: float = 18.0 # Half thickness of the ring that hits.
const EMP_TICKS: int = 148 # EMP_RANGE / EMP_SPEED seconds at 60 ticks.


func _add_generator() -> void:
	boss = make_boss(BOSS.RADIUS)
	boss.position = BOSS.position(0)
	world.add_child(boss)
	shield_ring = Line2D.new() # Shield: a bright ring while fewer than two towers are lit.
	for step: int in range(33):
		shield_ring.add_point(Vector2.from_angle(TAU * step / 32.0) * BOSS.RADIUS * 1.55)
	shield_ring.width = 6.0
	shield_ring.default_color = Color("8fd6ff")
	boss.add_child(shield_ring)
	boss_wave = Line2D.new() # Unused here; the 3-3 code hides it.
	boss_wave.hide()
	world.add_child(boss_wave)
	orb_node = _disc(Vector2.ZERO, 12.0, ORB_COLOR)
	orb_node.add_child(_disc(Vector2.ZERO, 6.0, Color("dfe8ee")))
	orb_node.hide()
	world.add_child(orb_node)
	orb_shadow = Line2D.new()
	for step: int in range(25):
		orb_shadow.add_point(Vector2.from_angle(TAU * step / 24.0) * 22.0)
	orb_shadow.width = 4.0
	orb_shadow.default_color = Color(1.0, 0.3, 0.3, 0.8)
	orb_shadow.hide()
	world.add_child(orb_shadow)
	door_area.hide() # Opens when the generator falls.


## Host and own hints: the spot under the attack tower a broken wire fed.
func _restore_contact(slot: int, point: String) -> bool:
	return restore_spots.has(point) and _alive(slot) and not players[slot].call("collision_pending") and _near_spot(players[slot].position, restore_spots[point], CONTACT_SLACK) # A downed body repairs nothing (Codex review W2-3b).


func _near_spot(body: Vector2, spot: Vector2, slack: float) -> bool:
	var offset: Vector2 = body - (spot + Vector2(0, -30))
	return absf(offset.x) < 45.0 + slack and absf(offset.y) < 45.0 + slack


func _standing_restore() -> String:
	if not players.has(owner_slot) or not _active(owner_slot):
		return ""
	for point: String in restore_spots:
		if _near_spot(players[owner_slot].position, restore_spots[point], 0.0):
			return point
	return ""


## User 2026-10-18: any lit attack tower drops the shield and can fire (was:
## two of them), so power reaching tower 1 already lets key 1 attack.
# Insulating covers (user 2026-10-18): one F press at a wire's tower spot (the
# repair spot) while the wire is whole covers it for COVER_TICKS (3 s, held
# or not); an orb landing on a covered wire breaks nothing. Then
# COVER_RELOAD (4 s) to recharge.
const COVER_TICKS: int = 180
const COVER_RELOAD: int = 240
const COVER_COLOR: Color = Color("4fc3ff") # A covered wire (still live, still flowing).
var _grab_now: Dictionary = {1: false, 2: false} # Host: F held this tick per body.
var _grab_was: Dictionary = {1: false, 2: false} # Host: F held the tick before (press edge).


## Host, during the generator fight: start, keep or end each tower's cover.
func _step_covers(tick: int, state: Dictionary) -> void:
	if transport.role != "host" or restore_spots.is_empty():
		return
	var covers: Dictionary = state.get("cover", {})
	var ready: Dictionary = state.get("cover_ready", {})
	var broken: Dictionary = state.get("broken", {})
	var changed: bool = false
	var pressed: Dictionary = {}
	for slot: int in [1, 2]:
		var now: bool = bool(_grab_now.get(slot, false))
		pressed[slot] = now and not bool(_grab_was.get(slot, false))
		_grab_was[slot] = now
	for point: String in restore_spots:
		var press: bool = false
		for slot: int in [1, 2]:
			press = press or (_alive(slot) and bool(pressed[slot]) and _near_spot(players[slot].position, restore_spots[point], CONTACT_SLACK))
		if covers.has(point):
			if broken.has(point) or tick - int(covers[point]) >= COVER_TICKS:
				covers.erase(point)
				ready[point] = tick + COVER_RELOAD
				changed = true
		elif press and not broken.has(point) and tick >= int(ready.get(point, 0)):
			covers[point] = tick
			changed = true
	state["cover"] = covers
	state["cover_ready"] = ready
	if changed:
		transport.commit_boss()


func _shield_down() -> bool:
	for id: String in ATTACK_TOWERS:
		if bool(towers.get(id, {}).get("powered", false)):
			return true
	return false


## The lit wire an orb falls on (the same on both peers): {point, at} or {}.
## User 2026-10-18: the wire whose middle is nearest to the boss when the
## attack starts (it no longer always picks the power → tower 1 wire first).
func _orb_target(boss_at: Vector2) -> Dictionary:
	var best: Dictionary = {}
	var best_gap: float = INF
	var ids: Array = edit_points.keys()
	ids.sort() # A tie goes the same way on both peers.
	for id: String in ids:
		if transport.edit_roles.get(id, "simple") != "electric" or not edit_graphs[id].visible or (transport.boss_state.get("broken", {}) as Dictionary).has(id):
			continue
		var graph: GraphPlatform = edit_graphs[id]
		var u: float = graph.x_max * 0.5
		var y: float = graph.calculate_y(u)
		if not is_finite(y):
			continue
		var at: Vector2 = graph.position + graph.math_to_local(u, y)
		if at.distance_to(boss_at) < best_gap - 0.01:
			best_gap = at.distance_to(boss_at)
			best = {"point": id, "at": at}
	return best


## Both peers: the orb drops from where the boss was toward its wire during
## the warning; the Host erases that wire when it lands. A shield the orb
## enters stops it like an arrow (user request after the two-PC check
## 2026-10-16): the Host records it in the boss state, the Client hides it at
## once on its own view (cosmetic, like arrows).
func _step_orb(attack: Dictionary, since: int, start: int) -> void:
	var warn: int = attack["warn"]
	var from: Vector2 = BOSS.position(int(attack["sequence"]) + int(attack["begin"]) - start)
	var target: Dictionary = _orb_target(from)
	if target.is_empty() or since > warn:
		return
	var key: String = "%d:%d:%d" % [attack["phase"], attack["sequence"], attack["index"]]
	if transport.boss_state.get("orb_block", "") == key or _orb_hidden == key:
		return # Blocked: no orb, no erase.
	var at: Vector2 = from.lerp(target["at"], clampf(float(since) / warn, 0.0, 1.0))
	for slot: int in [1, 2]:
		if _alive(slot) and DEFENSE.blocks(defend_masks[slot], players[slot].position, at, at):
			_orb_hidden = key
			get_node("/root/GameAudio").play_sound(&"shield_block")
			if transport.role == "host":
				transport.boss_state["orb_block"] = key
				transport.commit_boss()
			return
	orb_node.position = at
	orb_node.show()
	orb_shadow.position = target["at"]
	orb_shadow.modulate.a = 0.5 + 0.5 * float(posmod(since, 10) < 5)
	orb_shadow.show()
	if since == warn and transport.role == "host":
		if (transport.boss_state.get("cover", {}) as Dictionary).has(String(target["point"])):
			get_node("/root/GameAudio").play_sound(&"shield_block") # The cover took it: nothing breaks.
		else:
			transport.erase_circuit_wire(String(target["point"]))


## Host: one HP off; phase 2 at PHASE2_HP; at 0 the boss falls.
func _damage_boss(tick: int) -> void:
	var state: Dictionary = transport.boss_state
	state["hp"] = maxi(int(state["hp"]) - 1, 0)
	if int(state["hp"]) == 0:
		state["state"] = "defeated"
		state["downed"] = [] # The fallen partner gets back up.
		state["arrows"] = [] # Arrows still flying vanish with the boss.
	elif int(state["hp"]) <= BOSS.PHASE2_HP and int(state["phase2"]) == 0:
		state["phase2"] = maxi(tick, 1) # 0 means "not yet".


## Host: a bolt from a lit attack tower while the shield is down (hits at once).
func _fire_bolt(slot: int, tower: int) -> void:
	var state: Dictionary = transport.boss_state
	if state.get("state") != "fight" or not _alive(slot) or not bool(towers.get("a%d" % tower, {}).get("powered", false)) or not _shield_down():
		return
	var tick: int = transport.player_tick
	if tick < int(state["ready"][tower - 1]):
		return
	state["ready"] = [tick + BOSS.RELOAD, tick + BOSS.RELOAD, tick + BOSS.RELOAD] # Keys 1·2·3 share one reload (user decision 2026-10-16).
	_prune_boss(tick)
	(state["shots"] as Array).append({"cannon": tower, "tick": tick, "shooter": slot, "cut": -1}) # cut = the age it hit at.
	transport.commit_boss()


## The ring `age` ticks after leaving `center` passes a boss at `boss_at`.
func _emp_hits(center: Vector2, age: int, boss_at: Vector2) -> bool:
	if age < 0 or age > EMP_TICKS:
		return false
	var ring: float = EMP_SPEED * age / 60.0
	return absf(center.distance_to(boss_at) - ring) <= EMP_BAND + BOSS.radius_at(boss_at)


## Both peers: EMP rings spreading from the tower terminal; the Host judges
## them against the boss each tick (one hit per ring).
func _step_bolts(tick: int, state: Dictionary) -> void:
	var seen: Dictionary[String, bool] = {}
	var changed: bool = false
	var at: Vector2 = BOSS.position(tick - int(state.get("start", tick)))
	for shot: Dictionary in state.get("shots", []):
		var key: String = "%d:%d" % [shot["cannon"], shot["tick"]]
		var age: int = tick - int(shot["tick"])
		var tower: Dictionary = towers.get("a%d" % int(shot["cannon"]), {})
		if tower.is_empty() or age < 0 or age > EMP_TICKS:
			continue
		seen[key] = true
		var center: Vector2 = tower["terminal"]
		# User 2026-10-18: a ring fired from a lit tower hits even if a wire
		# breaks while it spreads (the shot was decided when it left).
		if transport.role == "host" and state.get("state") == "fight" and int(shot["cut"]) < 0 and _emp_hits(center, age, at):
			shot["cut"] = age
			_damage_boss(tick)
			changed = true
		if not _shot_lines.has(key):
			_cue(&"power_on")
			var made: Line2D = Line2D.new()
			made.width = 8.0
			made.default_color = Color("ffe680")
			for step: int in range(41):
				made.add_point(Vector2.from_angle(TAU * step / 40.0))
			world.add_child(made)
			_shot_lines[key] = made
		var line: Line2D = _shot_lines[key]
		line.position = center
		line.scale = Vector2.ONE * maxf(EMP_SPEED * age / 60.0, 1.0)
		line.width = 8.0 / maxf(line.scale.x, 1.0) * 1.0 # Constant on screen.
		line.modulate.a = (1.0 if int(shot["cut"]) < 0 else 0.35) * (1.0 - float(age) / EMP_TICKS)
	for key: String in _shot_lines.keys():
		if not seen.has(key):
			_shot_lines[key].queue_free()
			_shot_lines.erase(key)
	if changed:
		transport.commit_boss()


# ==========================================
# 3-3 boss fight (B6b, U34)
# ==========================================

## Boss yard backdrop: dusk sky, the Demon King's castle on the horizon; the
## cannon muzzles sit in its wall where the 3-2 cannons hung. Decoration only.
func _add_castle() -> void:
	var sky: Polygon2D = Polygon2D.new()
	sky.polygon = PackedVector2Array([Vector2(0, 0), Vector2(zone_size.x, 0), Vector2(zone_size.x, 640), Vector2(0, 640)])
	sky.vertex_colors = PackedColorArray([Color("3b3150"), Color("3b3150"), Color("a79cbd"), Color("a79cbd")])
	world.add_child(sky)
	var castle: Polygon2D = Polygon2D.new()
	castle.polygon = PackedVector2Array([Vector2(250, 350), Vector2(250, 170), Vector2(300, 170), Vector2(300, 120), Vector2(340, 70), Vector2(380, 120), Vector2(380, 170),
		Vector2(470, 170), Vector2(470, 90), Vector2(520, 30), Vector2(570, 90), Vector2(570, 150), Vector2(620, 150), Vector2(620, 60), Vector2(680, 0), Vector2(740, 60),
		Vector2(740, 150), Vector2(790, 150), Vector2(790, 90), Vector2(840, 30), Vector2(890, 90), Vector2(890, 170), Vector2(980, 170), Vector2(980, 120), Vector2(1020, 70),
		Vector2(1060, 120), Vector2(1060, 170), Vector2(1110, 170), Vector2(1110, 350)])
	castle.color = Color("2a2238")
	world.add_child(castle)
	for light: Vector2 in [Vector2(340, 150), Vector2(520, 110), Vector2(680, 90), Vector2(840, 110), Vector2(1020, 150), Vector2(600, 220), Vector2(840, 220)]:
		var window: ColorRect = ColorRect.new()
		window.position = light - Vector2(5, 9)
		window.size = Vector2(10, 18)
		window.color = Color("e8b04a")
		window.mouse_filter = Control.MOUSE_FILTER_IGNORE
		world.add_child(window)
	var haze: ColorRect = ColorRect.new() # The yard between the castle and us.
	haze.position = Vector2(0, 350)
	haze.size = Vector2(zone_size.x, 290)
	haze.color = Color(0.66, 0.61, 0.74, 0.35)
	haze.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(haze)


## The cannon paths (3-2 settings, same screen spots) running down from the
## castle muzzles, the boss and its laser wave.
func _add_boss() -> void:
	if boss_kind == "generator":
		_add_generator()
		return
	if boss_kind == "gatekeeper":
		boss = make_boss(BOSS.RADIUS) # W3-4b: drifts like the 3-3 boss, no castle or cannon paths.
		boss.position = BOSS.position(0)
		world.add_child(boss)
		boss_wave = Line2D.new()
		boss_wave.hide()
		world.add_child(boss_wave)
		door_area.hide() # Opens when the boss falls.
		return
	for id: int in [1, 2, 3]:
		var line: Line2D = Line2D.new()
		line.width = 8.0
		line.default_color = Color(CANNON_BLUE, 0.45)
		world.add_child(line)
		boss_path_lines[id] = line
		var muzzle: Node2D = Node2D.new()
		muzzle.add_child(_disc(Vector2.ZERO, 16.0, Color("c9a227")))
		muzzle.add_child(_disc(Vector2.ZERO, 11.0, Color("1c232d")))
		var number: Label = Label.new()
		number.text = str(id)
		number.position = Vector2(-20, -46)
		number.size = Vector2(40, 26)
		number.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		number.add_theme_font_size_override("font_size", 18)
		number.add_theme_color_override("font_color", Color("fff3df"))
		muzzle.add_child(number)
		muzzle.hide()
		world.add_child(muzzle)
		boss_muzzles[id] = muzzle
	boss = make_boss(BOSS.RADIUS)
	boss.position = BOSS.position(0)
	world.add_child(boss)
	boss_wave = Line2D.new()
	boss_wave.hide()
	world.add_child(boss_wave)
	door_area.hide() # Opens when the boss falls.


## Boss HUD under the zone title: HP cells and the 1·2·3 cannon keys whose
## dark sector shrinks while reloading (U34); the death choice panel.
func _build_boss_hud() -> void:
	# Navy bar (S17): the boss name reads on bright maps too (known issue fixed).
	var bar: PanelContainer = PanelContainer.new()
	bar.name = "BossBar"
	bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	bar.offset_top = 66
	bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.NAVY, UI.NAVY, 0, 0, 12), 22, 8))
	add_child(bar)
	boss_hud = HBoxContainer.new()
	boss_hud.add_theme_constant_override("separation", 8)
	boss_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(boss_hud)
	var name_label: Label = Label.new()
	name_label.text = {"generator": "발전기", "gatekeeper": "문지기"}.get(boss_kind, "마왕")
	name_label.add_theme_font_size_override("font_size", 26)
	name_label.add_theme_color_override("font_color", Color.WHITE)
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boss_hud.add_child(name_label)
	var name_gap: Control = Control.new()
	name_gap.custom_minimum_size = Vector2(8, 0)
	boss_hud.add_child(name_gap)
	for index: int in range(BOSS.HP):
		var cell: ColorRect = ColorRect.new()
		cell.custom_minimum_size = Vector2(38, 20)
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.mouse_filter = Control.MOUSE_FILTER_IGNORE
		boss_hud.add_child(cell)
		boss_hp_cells.append(cell)
	var gap: Control = Control.new()
	gap.custom_minimum_size = Vector2(24, 0)
	boss_hud.add_child(gap)
	for id: int in [1, 2, 3]:
		var key: Control = Control.new()
		key.custom_minimum_size = Vector2(44, 44)
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key.draw.connect(_draw_boss_key.bind(id))
		boss_hud.add_child(key)
		boss_keys[id] = key
	status_label.offset_top = 150 # Below the boss HUD.
	boss_choice = PanelContainer.new()
	boss_choice.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	boss_choice.grow_horizontal = Control.GROW_DIRECTION_BOTH
	boss_choice.grow_vertical = Control.GROW_DIRECTION_BOTH
	boss_choice.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.SURFACE, UI.NAVY, 3, 8, 13), 40, 26))
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	boss_choice.add_child(box)
	var title: Label = Label.new()
	title.text = "보스전에서 둘 다 쓰러졌습니다"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.add_theme_color_override("font_color", UI.NAVY)
	box.add_child(title)
	boss_choice_note = Label.new()
	boss_choice_note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	boss_choice_note.add_theme_font_size_override("font_size", 20)
	boss_choice_note.add_theme_color_override("font_color", UI.TEXT_SUB)
	box.add_child(boss_choice_note)
	boss_choice_buttons = HBoxContainer.new()
	boss_choice_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	boss_choice_buttons.add_theme_constant_override("separation", 12)
	box.add_child(boss_choice_buttons)
	var back_zone: String = "%s-%d" % [zone_id.get_slice("-", 0), int(zone_id.get_slice("-", 1)) - 1]
	var choices: Array = [["%s로 돌아가기" % back_zone, func() -> void: transport.boss_retreat()], [zone_id + "  다시 도전", func() -> void: transport.reset_boss(transport.player_tick + 1)]] # T3-F2: one wording for the three bosses.
	if boss_kind == "generator":
		choices = [[zone_id + "  다시 도전", func() -> void: transport.reset_boss(transport.player_tick + 1)]] # User 2026-10-18: no way back to 6-2 (T3-F2: a joint death restarts at once anyway).
	for entry: Array in choices:
		var button: Button = Button.new()
		button.text = entry[0]
		button.custom_minimum_size = Vector2(260, 60)
		button.focus_mode = Control.FOCUS_NONE # Mouse only (no PLAY key clash).
		button.add_theme_font_size_override("font_size", 22)
		button.pressed.connect(entry[1])
		boss_choice_buttons.add_child(button)
	boss_choice.hide()
	add_child(boss_choice)


func _draw_boss_key(id: int) -> void:
	var key: Control = boss_keys[id]
	var center: Vector2 = key.size * 0.5
	var armed: bool = (bool(towers.get("a%d" % id, {}).get("powered", false)) and _shield_down()) if boss_kind == "generator" else boss_paths.get(id, PackedVector2Array()).size() > 1
	if boss_kind == "gatekeeper":
		armed = bomb_launchers.has(id) and int(bomb_launchers[id]["loaded"]) >= 0 # A bomb loaded there.
	var ready_color: Color = (Color("e0a81c") if boss_kind == "generator" else CANNON_BLUE) if armed else Color("6b6478")
	key.draw_circle(center, 21.0, Color("21384f"))
	key.draw_circle(center, 18.0, ready_color)
	var ready: Array = transport.boss_state.get("ready", []) if transport != null else []
	if boss_kind == "gatekeeper":
		ready = launch_ready # Each launcher its own reload (user feedback 2026-10-17).
	if ready.size() == 3:
		var left: float = clampf(float(int(ready[id - 1]) - _boss_tick) / (float((bomb_launchers.get(id, {}) as Dictionary).get("reload", LAUNCH_RELOAD)) if boss_kind == "gatekeeper" else BOSS.RELOAD), 0.0, 1.0)
		if left > 0.0: # Reloading: a dark sector that shrinks clockwise.
			var fan: PackedVector2Array = PackedVector2Array([center])
			for step: int in range(25):
				fan.append(center + Vector2.from_angle(-PI * 0.5 + TAU * (1.0 - left) + TAU * left * step / 24.0) * 18.0)
			key.draw_colored_polygon(fan, Color(0.05, 0.05, 0.1, 0.7))
	key.draw_string(key.get_theme_default_font(), center + Vector2(-6, 7), str(id), HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Color("fff3df"))


## Paths from the confirmed 3-2 cannons, drawn where they hung in 3-2: thin
## at the castle muzzle (top, far), thicker as they come down (near).
func _apply_boss_paths() -> void:
	if boss_kind in ["generator", "gatekeeper"]:
		return # Bolts from the attack towers / bombs from launchers: no 3-2 cannon paths.
	for cannon: Dictionary in RULES.zone_layout("3-2")["cannons"]:
		var id: int = cannon["id"]
		var setting: Dictionary = transport.cannon_settings.get(id, {"fn": "", "angle": 270.0})
		var path: PackedVector2Array = cannon_path(setting, muzzle_at(hang_pivot(cannon["position"]), float(setting["angle"])))
		boss_paths[id] = path
		var line: Line2D = boss_path_lines[id]
		line.points = path
		line.visible = path.size() > 1
		boss_muzzles[id].visible = path.size() > 1
		if path.size() > 1:
			line.width_curve = _perspective_curve(path, path.size() - 1, 0.3)
			boss_muzzles[id].position = path[0]


## Width along points 0..upto: `far` × width high up, full width low down.
func _perspective_curve(path: PackedVector2Array, upto: int, far: float) -> Curve:
	var curve: Curve = Curve.new()
	for step: int in range(9):
		var along: float = step / 8.0
		curve.add_point(Vector2(along, lerpf(far, 1.0, BOSS.near_factor(path[roundi(along * upto)].y))))
	return curve


func _downed(slot: int) -> bool:
	return boss != null and transport != null and slot in transport.boss_state.get("downed", [])


## In the fight and able to act (a downed player is only a hard obstacle).
func _alive(slot: int) -> bool:
	return _active(slot) and not _downed(slot)


## Host-confirmed state: HP cells, hit flashes, phase 2, downed X marks, the
## death choice, the exit.
func _apply_boss() -> void:
	if transport != null and boss == null and not restore_spots.is_empty():
		_refresh_power() # 6-2 repair practice: a broken or mended wire (no boss here).
		return
	if transport == null or boss == null:
		return
	if boss_hud == null:
		_build_boss_hud()
	if boss_kind == "generator":
		_refresh_power() # Broken wires go dark, mended ones light up.
	var state: Dictionary = transport.boss_state
	var hp: int = int(state.get("hp", BOSS.HP))
	var phase_name: String = str(state.get("state", ""))
	var phase2: int = int(state.get("phase2", 0))
	for index: int in range(boss_hp_cells.size()):
		boss_hp_cells[index].color = (Color("c0392b") if phase2 > 0 else Color("e2725b")) if index < hp else Color("5f6b73") # Grey on the navy bar (UI redesign).
	if hp < _boss_seen_hp and phase_name in ["fight", "defeated"]:
		boss.modulate = Color(4, 4, 4)
		boss.create_tween().tween_property(boss, "modulate", Color.WHITE, 0.3)
		_shake_hud()
		_shake_screen(16.0 if hp == 0 else 9.0, 0.6 if hp == 0 else 0.3)
		_sound(&"boss_hit")
	_boss_seen_hp = hp
	if phase2 > 0 and _boss_seen_phase2 == 0 and phase_name == "fight":
		_show_title({"generator": "발전기가 과열됐다!", "gatekeeper": "문지기가 분노했다!"}.get(boss_kind, "마왕이 분노했다!")) # Phase 2: faster.
		boss.modulate = Color(3, 0.6, 0.6)
		boss.create_tween().tween_property(boss, "modulate", Color.WHITE, 0.8)
		_shake_screen(12.0, 0.5)
		_sound(&"warning")
	_boss_seen_phase2 = phase2
	var hits: Array = state.get("hit", [0, 0])
	for slot: int in [1, 2]:
		if players.has(slot) and int(hits[slot - 1]) > int(_boss_seen_hits[slot - 1]):
			_flash_hit(slot) # Hit effect on both screens, like the boss's.
			_sound(&"hurt")
		_boss_seen_hits[slot - 1] = int(hits[slot - 1])
	for slot: int in players:
		_mark_downed(slot, _downed(slot))
	boss_choice.visible = phase_name == "choice"
	boss_choice_buttons.visible = transport.role == "host"
	if boss_kind == "generator":
		boss_choice_note.text = "보스 HP가 처음으로 돌아갑니다 · 다시 도전하세요" if transport.role == "host" else "보스 HP가 처음으로 돌아갑니다 · 호스트가 다시 도전합니다"
	else:
		boss_choice_note.text = "보스 HP가 처음으로 돌아갑니다 · 이어서 할 곳을 고르세요" if transport.role == "host" else "보스 HP가 처음으로 돌아갑니다 · 호스트가 고르는 중입니다"
	if phase_name == "defeated" and _boss_seen_state != "defeated":
		_clear_arrows()
		var fade: Tween = boss.create_tween().set_parallel()
		fade.tween_property(boss, "scale", Vector2.ZERO, 0.9).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
		fade.tween_property(boss, "modulate:a", 0.0, 0.9)
		boss_wave.hide()
		door_area.show()
		_sound(&"boss_defeat")
		_show_title({"generator": "발전기 격파!", "gatekeeper": "문지기 격파!"}.get(boss_kind, "마왕 격파!"))
		_clear_homing()
	elif phase_name == "fight" and _boss_seen_state == "choice":
		_show_title(zone_id + "  다시 도전") # Restarted here (T3-F2 wording).
	_boss_seen_state = phase_name
	_refresh_exit_status()
	if phase_name != "fight":
		for id: int in _boss_on_path:
			_boss_on_path[id] = false


## S2 (Roadmap 5, 2026-10-17): a short camera shake, presentation only — the
## stronger of two at once wins; off in 설정 > 화면.
func _shake_screen(power: float, time: float) -> void:
	if camera == null or not bool(kb.screen_shake):
		return
	if _shake_left <= 0.0 or power >= _shake_power:
		_shake_power = power
		_shake_total = time
		_shake_left = time


func _step_shake(delta: float) -> void:
	if camera == null:
		return
	if _shake_left <= 0.0:
		camera.offset = Vector2.ZERO
		return
	_shake_left = maxf(_shake_left - delta, 0.0)
	var strength: float = _shake_power * (_shake_left / _shake_total) / maxf(camera.zoom.x, 0.25)
	camera.offset = Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * strength


func _shake_hud() -> void:
	var bar: Control = boss_hud.get_parent() as Control # The navy bar shakes as one (UI redesign).
	bar.position.x += 6.0
	bar.create_tween().tween_property(bar, "position:x", bar.position.x - 6.0, 0.25).set_trans(Tween.TRANS_ELASTIC)


## A downed body: grey with a red X, solid like a block (user decision 2026-10-09).
func _mark_downed(slot: int, downed: bool) -> void:
	var body: CharacterBody2D = players[slot]
	var mark: Node = body.get_node_or_null("DownedMark")
	if downed and mark == null:
		var cross: Node2D = Node2D.new()
		cross.name = "DownedMark"
		for points: Array in [[Vector2(-13, -13), Vector2(13, 13)], [Vector2(13, -13), Vector2(-13, 13)]]:
			var line: Line2D = Line2D.new()
			line.points = PackedVector2Array(points)
			line.width = 5.0
			line.default_color = Color("c0392b")
			cross.add_child(line)
		body.add_child(cross)
		body.modulate = DOWNED_TINT
		_sound(&"death" if slot == owner_slot else &"mate_death")
	elif not downed and mark != null:
		mark.queue_free()
		body.modulate = Color.WHITE
		_flash_hit(slot) # Back on its feet when the boss falls.


## The running attack: phase 1 counts from the fight start, phase 2 from the
## switch tick, each with its own shuffled order.
func _boss_attack(tick: int, state: Dictionary) -> Dictionary:
	var phase2: int = int(state.get("phase2", 0))
	var phase: int = 2 if phase2 > 0 else 1
	var sequence: int = phase2 if phase2 > 0 else int(state.get("start", tick))
	var attack: Dictionary = BOSS.attack_at(tick - sequence, phase, sequence)
	if not attack.is_empty():
		attack["rel"] = tick - sequence
		attack["sequence"] = sequence
		attack["phase"] = phase
	return attack


## Every tick on both peers (the Host also judges): the boss drifts on the
## shared timetable, paths glow while it is on them, attacks are announced
## (red eye + sound before an arrow, a faint wave before a laser), cannon
## lasers run down their paths.
func _step_boss(tick: int) -> void:
	_boss_tick = tick
	if boss_kind == "gatekeeper":
		_step_gatekeeper(tick)
		return
	var state: Dictionary = transport.boss_state
	var phase_name: String = str(state.get("state", ""))
	if phase_name == "defeated":
		if boss_kind == "generator":
			_step_bolts(tick, state)
			orb_node.hide()
			orb_shadow.hide()
		else:
			_step_shots(tick, state, false)
		return
	if boss_kind == "generator":
		shield_ring.visible = not _shield_down()
		orb_node.hide()
		orb_shadow.hide()
		if phase_name == "fight":
			_step_covers(tick, state)
	var start: int = int(state.get("start", tick))
	var at: Vector2 = BOSS.position(tick - start)
	var radius: float = BOSS.radius_at(at)
	boss.position = at
	boss.scale = Vector2.ONE * BOSS.scale_at(at)
	var fighting: bool = phase_name == "fight"
	for id: int in boss_path_lines:
		var path: PackedVector2Array = boss_paths.get(id, PackedVector2Array())
		var on: bool = fighting and path.size() > 1 and BOSS.first_hit(path, 0, path.size() - 1, at, radius) >= 0
		if on and not _boss_on_path.get(id, false):
			get_node("/root/GameAudio").play_sound(&"item_pickup") # Alert: aim now.
		_boss_on_path[id] = on
		var line: Line2D = boss_path_lines[id]
		line.width = 14.0 if on else 8.0
		line.default_color = Color("8fc3ff") if on else Color(CANNON_BLUE, 0.45)
	var attack: Dictionary = _boss_attack(tick, state) if fighting else {}
	var eye: Polygon2D = boss.get_node("Eye") as Polygon2D
	eye.color = Color("f3eee2")
	boss_wave.hide()
	var anchor: Vector2 = at
	var firing: bool = false
	if not attack.is_empty():
		var key: String = "%d:%d:%d" % [attack["phase"], attack["sequence"], attack["index"]]
		if key != _boss_attack_key:
			_boss_attack_key = key # A new attack begins: its sound cue.
			get_node("/root/GameAudio").play_sound(&"warning")
		var since: int = int(attack["rel"]) - int(attack["begin"])
		var warn: int = attack["warn"]
		if attack["kind"] == "arrow":
			if since < warn:
				eye.color = Color("ff4d4d") if posmod(since, 8) < 5 else Color("ffb0a0")
		elif boss_kind == "generator":
			_step_orb(attack, since, start) # An insulating orb instead of the laser.
		elif since < warn + BOSS.LASER_FIRE:
			firing = since >= warn
			anchor = BOSS.position(int(attack["sequence"]) + int(attack["begin"]) + warn - start) if firing else at
			boss_wave.points = BOSS.wave_points(anchor)
			boss_wave.width = 16.0 if firing else 6.0
			boss_wave.default_color = Color("ff4d6d") if firing else Color(1.0, 0.3, 0.43, 0.28)
			boss_wave.show()
	if boss_kind == "generator":
		_step_bolts(tick, state)
	else:
		_step_shots(tick, state, fighting)
	if transport.role != "host" or not fighting or attack.is_empty() or transport.boss_state.get("state") != "fight":
		return # A shot may have just felled the boss: no new attack this tick (Codex review).
	if attack["kind"] == "arrow" and int(attack["rel"]) - int(attack["begin"]) == int(attack["warn"]):
		_boss_arrow(tick, at, int(attack["phase"]))
	if firing:
		for slot: int in [1, 2]:
			if _alive(slot) and not players[slot].call("collision_pending") and BOSS.wave_hits(anchor, players[slot].position, DEFENSE.BODY_HALF):
				_boss_hit_player(slot, "boss_laser") # Shields never help (U34).


## Host: an aimed arrow, straight at the nearest standing player at the moment
## it flies; phase 2 adds two more in a fan.
func _boss_arrow(tick: int, at: Vector2, phase: int) -> void:
	var target: CharacterBody2D = null
	for slot: int in [1, 2]:
		if _alive(slot) and (target == null or players[slot].position.distance_to(at) < target.position.distance_to(at)):
			target = players[slot]
	if target == null:
		return
	var aim: Vector2 = (target.position - at).normalized()
	_prune_boss(tick)
	var spread: Array = [0.0] if phase == 1 else [-BOSS.FAN_DEGREES, 0.0, BOSS.FAN_DEGREES]
	for index: int in range(spread.size()):
		var direction: Vector2 = aim.rotated(deg_to_rad(float(spread[index])))
		(transport.boss_state["arrows"] as Array).append({"id": BOSS.ARROW_ID_BASE + tick * 4 + index, "tick": tick, "origin": [at.x, at.y], "direction": [direction.x, direction.y]})
	transport.commit_boss()


## Host: a hit in the fight. The player lies down as a hard X-marked body
## while the partner fights on; when both are down it is a joint death and
## the Host choice (user decision 2026-10-09). Developer mode: flash only.
func _boss_hit_player(slot: int, reason: String) -> void:
	var state: Dictionary = transport.boss_state
	var last: int = int(state["hit"][slot - 1]) # 0 = never hit in this fight.
	if state.get("state") != "fight" or not _alive(slot) or (last > 0 and transport.player_tick - last < 15):
		return # After the boss falls nothing hurts (user report 2026-10-09).
	state["hit"][slot - 1] = transport.player_tick
	_flash_hit(slot)
	if not transport.dev_mode:
		if _alive(3 - slot):
			(state["downed"] as Array).append(slot)
		elif not _death_pending:
			_death_pending = true
			_death_reason = reason
	transport.commit_boss()


## Host: keys 1·2·3 from either standing player. One reload for all three keys,
## shared by both players (U34; user decision 2026-10-16: all keys together).
func _try_fire(slot: int, cannon: int) -> void:
	if (boss == null or boss_kind == "gatekeeper") and not bomb_launchers.is_empty():
		if boss_kind == "gatekeeper" and transport.boss_state.get("state") != "fight":
			return
		if transport.role == "host":
			_fire_launcher(slot, cannon)
		return
	if boss_kind == "generator":
		if transport.role == "host":
			_fire_bolt(slot, cannon)
		return
	var state: Dictionary = transport.boss_state
	if transport.role != "host" or state.get("state") != "fight" or not _alive(slot) or boss_paths.get(cannon, PackedVector2Array()).size() < 2:
		return
	var tick: int = transport.player_tick
	if tick < int(state["ready"][cannon - 1]):
		return
	state["ready"] = [tick + BOSS.RELOAD, tick + BOSS.RELOAD, tick + BOSS.RELOAD] # Keys 1·2·3 share one reload (user decision 2026-10-16).
	_prune_boss(tick)
	(state["shots"] as Array).append({"cannon": cannon, "tick": tick, "shooter": slot, "cut": -1})
	transport.commit_boss()


## Host: finished shots and old arrows leave the state (keeps packets small).
func _prune_boss(tick: int) -> void:
	var state: Dictionary = transport.boss_state
	var keep: int = EMP_TICKS if boss_kind == "generator" else BOSS.SHOT_TICKS + BOSS.SHOT_FADE
	state["shots"] = (state["shots"] as Array).filter(func(shot: Dictionary) -> bool: return tick - int(shot["tick"]) <= keep)
	state["arrows"] = (state["arrows"] as Array).filter(func(arrow: Dictionary) -> bool: return tick - int(arrow["tick"]) <= BOSS.ARROW_LIFETIME)


## Cannon lasers leave the castle muzzle and run down the path: thin and faint
## high up, thick and sharp low (perspective). A boss hit stops the rest (cut).
func _step_shots(tick: int, state: Dictionary, judge: bool) -> void:
	var seen: Dictionary[String, bool] = {}
	var changed: bool = false
	for shot: Dictionary in state.get("shots", []):
		var key: String = "%d:%d" % [shot["cannon"], shot["tick"]]
		var path: PackedVector2Array = boss_paths.get(int(shot["cannon"]), PackedVector2Array())
		var age: int = tick - int(shot["tick"])
		if path.size() < 2 or age < 0 or age > BOSS.SHOT_TICKS + BOSS.SHOT_FADE:
			continue
		seen[key] = true
		if judge and transport.role == "host" and int(shot["cut"]) < 0:
			changed = _judge_shot(key, shot, path, BOSS.head_index(path.size(), age), tick) or changed
		var head: int = BOSS.head_index(path.size(), age)
		if int(shot["cut"]) >= 0:
			head = mini(head, int(shot["cut"]))
		if not _shot_lines.has(key):
			_cue(&"laser")
			var made: Line2D = Line2D.new()
			made.width = BOSS.SHOT_WIDTH
			made.gradient = Gradient.new()
			world.add_child(made)
			_shot_lines[key] = made
		var line: Line2D = _shot_lines[key]
		line.points = path.slice(0, head + 1)
		line.visible = head > 0
		if head > 0:
			line.width_curve = _perspective_curve(path, head, 0.25)
			var top: float = BOSS.near_factor(path[0].y)
			var low: float = BOSS.near_factor(path[head].y)
			line.gradient.set_color(0, Color(CANNON_BLUE, lerpf(0.3, 1.0, top))) # Far: faint.
			line.gradient.set_color(1, Color(Color("d6ecff"), lerpf(0.3, 1.0, low))) # Near: sharp.
		line.modulate.a = 1.0 - clampf(float(age - BOSS.SHOT_TICKS) / BOSS.SHOT_FADE, 0.0, 1.0)
	for key: String in _shot_lines.keys():
		if not seen.has(key):
			_shot_lines[key].queue_free()
			_shot_lines.erase(key)
			_shot_reached.erase(key)
	if changed:
		transport.commit_boss()


## Host: the stretch the head newly covered this tick. Any standing player it
## touches is hit, the shooter too (user decision 2026-10-09); the boss loses
## 1 HP and the laser ends there. At PHASE2_HP the boss turns to phase 2.
func _judge_shot(key: String, shot: Dictionary, path: PackedVector2Array, head: int, tick: int) -> bool:
	var from: int = _shot_reached.get(key, 0)
	if from > head:
		return false
	_shot_reached[key] = head + 1
	var state: Dictionary = transport.boss_state
	var at: Vector2 = BOSS.position(tick - int(state["start"]))
	var hit: int = BOSS.first_hit(path, from, head, at, BOSS.radius_at(at))
	for slot: int in [1, 2]:
		if _alive(slot) and not players[slot].call("collision_pending") and BOSS.first_hit(path, from, hit if hit >= 0 else head, players[slot].position, DEFENSE.BODY_HALF + BOSS.PLAYER_REACH) >= 0:
			_boss_hit_player(slot, "cannon_laser")
	if hit < 0:
		return false
	shot["cut"] = hit
	state["hp"] = maxi(int(state["hp"]) - 1, 0)
	if int(state["hp"]) == 0:
		state["state"] = "defeated"
		state["downed"] = [] # The fallen partner gets back up.
		state["arrows"] = [] # Arrows still flying vanish with the boss.
	elif int(state["hp"]) <= BOSS.PHASE2_HP and int(state["phase2"]) == 0:
		state["phase2"] = maxi(tick, 1) # 0 means "not yet" (Codex review).
	return true
