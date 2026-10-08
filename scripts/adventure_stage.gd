extends Control
## Multiplayer Adventure checkpoint zone (B4: Stage 1 = 1-1 ~ 1-3), entered
## straight into PLAY without an EDIT phase. Real terrain, one edit point, a
## void or spike trap under the Graph region and a door (exit in x-3).
## Movement reuses the Co-op Host-authority / prediction / interpolation loop.
## The Host alone decides deaths (fall / trap Area) and door entries.

const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const PLAYER: PackedScene = preload("res://scenes/coop_player.tscn")
const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
const GRAPH: PackedScene = preload("res://scenes/graph_platform.tscn")
const EDIT_WINDOW: GDScript = preload("res://scripts/adventure_edit_window.gd")
const GRAPH_COLOR: Color = Color("3b5b7a")
const INVENTORY: GDScript = preload("res://scripts/adventure_inventory.gd")
const SPAWN_GAP: float = 40.0 # Same start spot, side by side (no overlap).
const PUSH_SPEED: float = 150.0 # A side push moves the other at 60% walk speed.
const SLOT_KEYS: Array[String] = ["A", "S", "D", "F"]
var inventory: RefCounted = INVENTORY.new()
var slot_panels: Array[PanelContainer] = []
var slot_labels: Array[Label] = []
var key_guide: PanelContainer
@export var zone_id: String = "1-1"
# Edit points (B2): pencil Area, hint, confirmed Graph, partner preview, grid.
var edit_points: Dictionary[String, Area2D] = {}
var edit_hints: Dictionary[String, Label] = {}
var edit_graphs: Dictionary[String, GraphPlatform] = {}
var edit_previews: Dictionary[String, GraphPlatform] = {}
var edit_grids: Dictionary[String, Node2D] = {}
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
var display_names: Dictionary[int, String] = {}
var name_labels: Dictionary[int, Label] = {}
var zone_label: Label
var menu: PanelContainer
var menu_resume: Button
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
const SPEAR_WIDTH: float = 20.0 # = one pit spike: the head is the same triangle.
const SPEAR_GAP: float = 20.0 # Spears of a group sit side by side, like the spikes.
var _spear_slots: Array[float] = [] # Pit spike centers taken by spears.
var cannons: Dictionary[int, Dictionary] = {} # id -> nodes and pivots
var cannon_edit_areas: Dictionary[String, Area2D] = {} # cannon point id -> edit icon
var cannon_window: PanelContainer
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
const STEP_HEIGHT: float = 5.0 # Walk-up ledge (0.1 unit), user decision 2026-10-08.


func _ready() -> void:
	theme = WARM_THEME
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
	resized.connect(_fit_camera)
	_fit_camera()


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
	var wall: float = layout["wall"]
	spawn_position = layout["spawn"]
	var background: ColorRect = ColorRect.new()
	background.size = Vector2(zone_size.x, RULES.VIEW_BOTTOM)
	background.color = world_color
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(background)
	if layout.has("window"):
		_add_window(layout["window"])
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
	for point: Dictionary in layout.get("edit_points", []):
		_add_edit_point(point)
	for launcher: Dictionary in layout.get("launchers", []):
		_add_launcher(launcher, layout)
	for cannon: Dictionary in layout.get("cannons", []):
		_add_cannon(cannon)
	if layout.has("placeholder"):
		var note: Label = Label.new()
		note.text = layout["placeholder"]
		note.position = Vector2(zone_size.x * 0.5 - 300, 300)
		note.size = Vector2(600, 40)
		note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		note.add_theme_font_size_override("font_size", 24)
		note.add_theme_color_override("font_color", Color("21384f"))
		world.add_child(note)


## 3-1 spears: a row thrusting up from the spike pit like spears, on the
## shared Host-tick timetable (both peers draw the same; the Host judges).
func _add_spears(group: Dictionary) -> void:
	for index: int in range(int(group["count"])):
		var x: float = float(group["x"]) + index * SPEAR_GAP
		var node: Node2D = Node2D.new()
		node.position = Vector2(x, 680.0) # Pit strip center line (spike bases).
		var shaft: ColorRect = ColorRect.new()
		shaft.color = Color("7a2f27")
		shaft.mouse_filter = Control.MOUSE_FILTER_IGNORE
		shaft.name = "Shaft"
		node.add_child(shaft)
		var head: Polygon2D = Polygon2D.new()
		head.polygon = PackedVector2Array([Vector2(-SPEAR_WIDTH * 0.5, 0), Vector2(0, -20), Vector2(SPEAR_WIDTH * 0.5, 0)])
		head.color = Color("b8473a") # Same as the pit spikes.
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
		var head: Polygon2D = node.get_node("Head") as Polygon2D
		head.position.y = -lift
		head.rotation = sin(tick * 1.7) * 0.06 if extension > 0.0 and extension < 0.3 else 0.0 # Peek shake.
		var shaft: ColorRect = node.get_node("Shaft") as ColorRect
		shaft.position = Vector2(-3, -lift)
		shaft.size = Vector2(6, lift + 20)


## Host: a spear out of the pit touching a body kills (developer mode does
## not protect from spikes, user decision 2026-10-09).
func _spear_hits(body: CharacterBody2D) -> bool:
	for spear: Dictionary in spears:
		var top: float = spear["top"]
		if spear.get("out", false) and absf(body.position.x - float(spear["x"])) < DEFENSE.BODY_HALF + SPEAR_WIDTH * 0.4 and body.position.y + DEFENSE.BODY_HALF > top:
			return true
	return false


## 3-2 cannon: edit icon (E → button window, instant confirm), a lever (thin
## stick + small knob) turned with Shift+←/→ while standing on it, a barrel and
## its always-shown blue path (U32/U33, user decisions 2026-10-09).
func _add_cannon(data: Dictionary) -> void:
	var id: int = data["id"]
	var base: Vector2 = data["position"]
	var point: String = RULES.cannon_point(zone_id, id)
	var edit_area: Area2D = _cannon_area(base + Vector2(-60, -30))
	# The edit-point pencil in cannon blue (user decision 2026-10-09).
	var pencil: Polygon2D = Polygon2D.new()
	pencil.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, 16), Vector2(0, 28), Vector2(-6, 16)])
	pencil.color = Color("5aa0ff")
	pencil.rotation = 0.5
	edit_area.add_child(pencil)
	var cap: Polygon2D = Polygon2D.new()
	cap.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, -18), Vector2(-6, -18)])
	cap.color = Color("21384f")
	cap.rotation = 0.5
	edit_area.add_child(cap)
	var hint: Label = Label.new()
	hint.position = Vector2(-90, -78)
	hint.size = Vector2(180, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("21384f"))
	hint.modulate.a = 0.75
	hint.hide()
	edit_area.add_child(hint)
	cannon_edit_areas[point] = edit_area
	edit_hints[point] = hint
	var lever_area: Area2D = _cannon_area(base + Vector2(60, -30))
	var lever_hint: Label = Label.new()
	lever_hint.text = "Shift + ←→ 방향 조절"
	lever_hint.position = Vector2(-110, -96)
	lever_hint.size = Vector2(220, 28)
	lever_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lever_hint.add_theme_font_size_override("font_size", 18)
	lever_hint.add_theme_color_override("font_color", Color("21384f"))
	lever_hint.modulate.a = 0.75
	lever_hint.hide()
	lever_area.add_child(lever_hint)
	for plate: Rect2 in [Rect2(-18, 22, 36, 8), Rect2(-11, 15, 22, 7)]:
		var rect: ColorRect = ColorRect.new()
		rect.position = plate.position
		rect.size = plate.size
		rect.color = Color("21384f")
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lever_area.add_child(rect)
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
	# Carriage with two wheels, a round turret and a banded, tapered barrel.
	var pivot: Vector2 = base + Vector2(0, -40)
	var carriage: Polygon2D = Polygon2D.new()
	carriage.polygon = PackedVector2Array([Vector2(-26, -14), Vector2(26, -14), Vector2(20, 0), Vector2(-20, 0)])
	carriage.position = base + Vector2(0, -12)
	carriage.color = Color("5b4636")
	world.add_child(carriage)
	for wheel_x: float in [-16.0, 16.0]:
		world.add_child(_disc(base + Vector2(wheel_x, -10), 10.0, Color("2e2a33")))
		world.add_child(_disc(base + Vector2(wheel_x, -10), 4.0, Color("c9a227")))
	var barrel: Node2D = Node2D.new()
	barrel.position = pivot
	var tube: Polygon2D = Polygon2D.new()
	tube.polygon = PackedVector2Array([Vector2(-4, -10), Vector2(42, -7), Vector2(42, 7), Vector2(-4, 10)])
	tube.color = Color("2e3a4a")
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
	var end_mark: Line2D = Line2D.new() # Path end = where the 3-3 muzzle will be.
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
	label.position = base + Vector2(-60, -150)
	label.size = Vector2(120, 26)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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
		(parts["label"] as Label).text = label_text
		var path: Line2D = parts["path"]
		path.points = cannon_path(setting, cannon_muzzle(id))
		path.visible = not str(setting["fn"]).is_empty()
		var end_mark: Line2D = parts["end_mark"]
		end_mark.visible = path.visible and path.points.size() > 1
		if end_mark.visible:
			end_mark.position = path.points[path.points.size() - 1]


func cannon_muzzle(id: int) -> Vector2:
	var angle: float = float(transport.cannon_settings.get(id, {"angle": 0.0})["angle"])
	return (cannons[id]["pivot"] as Vector2) + Vector2.from_angle(-deg_to_rad(angle)) * 46.0


## The cannon curve y = f(x), x ≥ 0 from the muzzle, rotated to the cannon's
## angle, cut at CANNON_RANGE_PX along the curve (U33).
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
		points.append(muzzle + local.rotated(turn))
	return points


func _build_cannon_window() -> void:
	cannon_window = PanelContainer.new()
	cannon_window.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	cannon_window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	cannon_window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	cannon_window.offset_bottom = -16
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 16)
	cannon_window.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	margin.add_child(box)
	var title: Label = Label.new()
	title.text = "대포 함수 · 누르면 바로 확정 (x ≥ 0, 포구에서 시작)"
	title.add_theme_font_size_override("font_size", 20)
	box.add_child(title)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	for entry: Array in RULES.CANNON_FUNCTIONS:
		var button: Button = Button.new()
		button.text = "y = " + String(entry[0])
		button.custom_minimum_size = Vector2(110, 52)
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 20)
		var formula: String = entry[1]
		button.pressed.connect(func() -> void: transport.request_adventure_edit("confirm", transport.editing_point(owner_slot), formula))
		row.add_child(button)
	var cancel: Button = Button.new()
	cancel.text = "취소  ESC"
	cancel.custom_minimum_size = Vector2(130, 44)
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(func() -> void: transport.request_adventure_edit("cancel", transport.editing_point(owner_slot)))
	box.add_child(cancel)
	cannon_window.hide()
	add_child(cannon_window)


## Arrow launcher: fixed direction, or aimed at the editor on a pencil.
func _add_launcher(data: Dictionary, layout: Dictionary) -> void:
	var at: Vector2 = data["position"]
	var direction: Vector2 = Vector2.from_angle(-deg_to_rad(float(data.get("angle", 0.0))))
	if data.has("aim"):
		for point: Dictionary in layout["edit_points"]:
			if point["id"] == data["aim"]:
				direction = ((point["position"] as Vector2) + Vector2(0, -DEFENSE.BODY_HALF) - at).normalized()
	var node: Node2D = Node2D.new()
	node.position = at
	node.rotation = direction.angle()
	var box: Polygon2D = Polygon2D.new()
	box.polygon = PackedVector2Array([Vector2(-14, -12), Vector2(10, -12), Vector2(18, 0), Vector2(10, 12), Vector2(-14, 12)])
	box.color = Color("21384f")
	node.add_child(box)
	world.add_child(node)
	launchers.append({"position": at, "direction": direction, "period": int(data["period"]), "offset": int(data["offset"]), "speed": float(data["speed"]), "node": node})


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
		if not bounds.has_point(next) or (age > 0 and not space.intersect_ray(query).is_empty()):
			_remove_arrow(id)
			continue
		arrow["previous"] = previous
		arrow["position"] = next
		(arrow["node"] as Node2D).position = next
		if transport.role == "host":
			_judge_arrow(id)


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
	world.add_child(node)
	arrows[id] = {"origin": launcher["position"], "fired": fired, "position": launcher["position"], "previous": launcher["position"], "direction": launcher["direction"], "speed": launcher["speed"], "node": node}


## Developer-mode hit: a short white flash instead of a death.
func _flash_hit(slot: int) -> void:
	var body: CharacterBody2D = players[slot]
	body.modulate = Color(3, 3, 3)
	body.create_tween().tween_property(body, "modulate", Color.WHITE, 0.25)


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
		if _active(slot) and not players[slot].call("collision_pending") and DEFENSE.hits_body(players[slot].position, arrow["position"]):
			_remove_arrow(id)
			if transport.dev_mode:
				_flash_hit(slot) # Developer mode: hits never kill.
				return
			if not _death_pending:
				_death_pending = true
				_death_reason = "arrow"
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
	if launchers.is_empty() or menu.visible or transport.is_editing(owner_slot) or not _active(owner_slot):
		_defend_order.clear()
		return 0
	var pressed: Array[bool] = []
	for key: Key in DEFENSE.KEYS:
		pressed.append(Input.is_physical_key_pressed(key))
	DEFENSE.update_order(_defend_order, pressed)
	return DEFENSE.mask_from_order(_defend_order)


## Shield arcs (all seven, shown per held key) and, for the own player, the
## faint Q~U guide drawn on the play map (U21).
func _new_shield(slot: int) -> Node2D:
	var node: Node2D = Node2D.new()
	for index: int in range(DEFENSE.KEYS.size()):
		var arc: Line2D = Line2D.new()
		var center: float = DEFENSE.sector_center(index)
		for step: int in range(7):
			var angle: float = deg_to_rad(center - 15.0 + step * 5.0)
			arc.add_point(Vector2(cos(angle), -sin(angle)) * DEFENSE.SHIELD_RADIUS)
		arc.width = 6.0
		arc.default_color = Color(PALETTE.owner_color(slot), 0.85)
		arc.visible = false
		arc.name = "Arc%d" % index
		node.add_child(arc)
		if slot == owner_slot:
			var label: Label = Label.new()
			label.text = DEFENSE.LETTERS[index]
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
				(node.get_node("Key%d" % index) as Label).modulate.a = 0.95 if held else 0.35


## 3-2 backdrop: a castle window onto the boss yard, the boss drifting
## outside. Decoration only (no collision, no gameplay effect).
func _add_window(rect: Rect2) -> void:
	var frame: ColorRect = ColorRect.new()
	frame.position = rect.position - Vector2(14, 14)
	frame.size = rect.size + Vector2(28, 28)
	frame.color = Color("3a3346")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(frame)
	var sky: ColorRect = ColorRect.new()
	sky.position = rect.position
	sky.size = rect.size
	sky.color = Color("2b2440")
	sky.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(sky)
	var yard: ColorRect = ColorRect.new()
	yard.position = Vector2(rect.position.x, rect.end.y - 46)
	yard.size = Vector2(rect.size.x, 46)
	yard.color = Color("42355a")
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
		boss.add_child(ring)
	boss.add_child(_disc(Vector2.ZERO, radius * 1.06, Color("6a3fc2")))
	boss.add_child(_disc(Vector2.ZERO, radius, Color("17121f")))
	boss.add_child(_disc(Vector2(0, -radius * 0.05), radius * 0.48, Color("f3eee2")))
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
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	area.add_child(shape)
	# A strip hanging under a ceiling points down and needs no pit base.
	var hanging: bool = rect.end.y < 600.0 # Pit strips sit at the bottom (660+).
	var base: ColorRect = ColorRect.new()
	base.visible = not hanging
	base.position = Vector2(-rect.size.x * 0.5, 0)
	base.size = Vector2(rect.size.x, RULES.VIEW_BOTTOM - rect.get_center().y) # Ends at the shown bottom.
	base.color = Color("5a3a35")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(base)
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
	var frame: ColorRect = ColorRect.new()
	frame.position = Vector2(-34, -49)
	frame.size = Vector2(68, 94)
	frame.color = Color("21384f")
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	door_area.add_child(frame)
	var panel: ColorRect = ColorRect.new()
	panel.position = Vector2(-28, -43)
	panel.size = Vector2(56, 88)
	panel.color = Color("247b72") if door_final else Color("a8774f")
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	door_area.add_child(panel)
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
	pencil.color = Color("f2b84b")
	pencil.rotation = 0.5
	area.add_child(pencil)
	var tip: Polygon2D = Polygon2D.new()
	tip.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, -18), Vector2(-6, -18)])
	tip.color = Color("e2725b")
	tip.rotation = 0.5
	area.add_child(tip)
	var hint: Label = Label.new()
	hint.position = Vector2(-90, -90)
	hint.size = Vector2(180, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", Color("21384f"))
	hint.modulate.a = 0.75
	hint.hide()
	area.add_child(hint)
	world.add_child(area)
	edit_points[id] = area
	edit_hints[id] = hint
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
	for graph: GraphPlatform in [edit_graphs[id], edit_previews[id]]:
		graph.clip_y_min = y_min # Nothing is drawn or solid outside the grid.
		graph.clip_y_max = y_max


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
	edit_banner.offset_top = 52
	edit_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	edit_banner.add_theme_font_size_override("font_size", 20)
	edit_banner.add_theme_color_override("font_color", Color("21384f"))
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fff3df")
	style.border_color = Color("e2725b")
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 4
	style.content_margin_bottom = 6
	edit_banner.add_theme_stylebox_override("normal", style)
	edit_banner.hide()
	add_child(edit_banner)
	edit_window = EDIT_WINDOW.new() as PanelContainer
	edit_window.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	edit_window.offset_left = 48 # Spans the play width (user 2026-10-08).
	edit_window.offset_right = -48
	edit_window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	edit_window.offset_bottom = -16
	add_child(edit_window)
	edit_window.draft_changed.connect(func(formula: String) -> void: transport.request_adventure_edit("draft", transport.editing_point(owner_slot), formula))
	edit_window.confirm_requested.connect(func(formula: String) -> void: transport.request_adventure_edit("confirm", transport.editing_point(owner_slot), formula))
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
	world.add_child(body)


func _build_hud() -> void:
	var names: VBoxContainer = VBoxContainer.new()
	names.position = Vector2(20, 16)
	names.add_theme_constant_override("separation", 6)
	add_child(names)
	for slot: int in [1, 2]:
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", 18)
		label.add_theme_color_override("font_color", Color("21384f"))
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("fff3df")
		style.border_color = PALETTE.owner_color(slot)
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 2
		style.content_margin_bottom = 4
		label.add_theme_stylebox_override("normal", style)
		names.add_child(label)
		name_labels[slot] = label
	zone_label = Label.new()
	zone_label.text = zone_id
	zone_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	zone_label.offset_top = 16
	zone_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	zone_label.add_theme_font_size_override("font_size", 22)
	zone_label.add_theme_color_override("font_color", Color("21384f"))
	add_child(zone_label)
	status_label = Label.new()
	status_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	status_label.offset_top = 96
	status_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status_label.add_theme_font_size_override("font_size", 18)
	status_label.add_theme_color_override("font_color", Color("21384f"))
	status_label.add_theme_stylebox_override("normal", _note_style(Color("247b72")))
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
	title_label.add_theme_color_override("font_color", Color("21384f"))
	title_label.add_theme_color_override("font_outline_color", Color("fff3df"))
	title_label.add_theme_constant_override("outline_size", 12)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.modulate.a = 0.0
	add_child(title_label)
	_build_clear_panel()
	dev_badge = Label.new()
	dev_badge.text = "개발자 모드 · 피격 무적"
	dev_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dev_badge.offset_right = -16
	dev_badge.offset_top = 16
	dev_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dev_badge.add_theme_font_size_override("font_size", 16)
	dev_badge.add_theme_color_override("font_color", Color("21384f"))
	dev_badge.add_theme_stylebox_override("normal", _note_style(Color("4cc46a")))
	dev_badge.hide()
	add_child(dev_badge)
	_build_key_guide()
	_build_inventory_hud()
	set_participants("", "")


func _refresh_dev() -> void:
	if transport == null or not is_inside_tree():
		return
	dev_badge.visible = transport.dev_mode
	menu_dev.set_pressed_no_signal(transport.dev_mode)
	menu_dev.disabled = transport.role != "host"


func _note_style(border: Color) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color("fff3df")
	style.border_color = border
	style.set_border_width_all(2)
	style.set_corner_radius_all(8)
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 4
	style.content_margin_bottom = 6
	return style


## Stage Clear notice; the Host returns both to Stage Select shortly after.
func _build_clear_panel() -> void:
	clear_panel = PanelContainer.new()
	clear_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	clear_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	clear_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	clear_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = _note_style(Color("e2725b"))
	style.set_border_width_all(3)
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 20
	style.content_margin_bottom = 24
	clear_panel.add_theme_stylebox_override("panel", style)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	clear_panel.add_child(box)
	var title: Label = Label.new()
	title.text = "STAGE %s CLEAR" % zone_id.get_slice("-", 0)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", Color("21384f"))
	box.add_child(title)
	var note: Label = Label.new()
	note.text = "잠시 후 스테이지 선택으로 돌아갑니다"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", Color("21384f"))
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
	key_guide = PanelContainer.new()
	# Top-left under the names: the zone start (bottom-left) stays visible.
	key_guide.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	key_guide.offset_left = 16
	key_guide.offset_top = 84
	key_guide.modulate.a = 0.72
	key_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1, 0.97, 0.9, 0.85)
	style.border_color = Color("21384f")
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	key_guide.add_theme_stylebox_override("panel", style)
	var text: Label = Label.new()
	text.text = "← →  이동\n↑ / Space  점프\nE  편집점\nA S D F  인벤토리\nESC  메뉴"
	if not launchers.is_empty():
		text.text += "\nQ W E R T Y U  방어(최대 2키)"
	if not cannons.is_empty():
		text.text += "\nShift + ← →  대포 회전(레버 위)"
	text.add_theme_font_size_override("font_size", 15)
	text.add_theme_color_override("font_color", Color("21384f"))
	key_guide.add_child(text)
	add_child(key_guide)


## Four inventory slots (U20); the selected one gets the Navy focus border.
func _build_inventory_hud() -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	row.offset_bottom = -16
	row.grow_horizontal = Control.GROW_DIRECTION_BOTH
	row.grow_vertical = Control.GROW_DIRECTION_BEGIN
	row.add_theme_constant_override("separation", 8)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	for index: int in range(INVENTORY.SLOT_COUNT):
		var panel: PanelContainer = PanelContainer.new()
		panel.custom_minimum_size = Vector2(64, 64)
		row.add_child(panel)
		var label: Label = Label.new()
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		label.add_theme_font_size_override("font_size", 15)
		label.add_theme_color_override("font_color", Color("21384f"))
		panel.add_child(label)
		slot_panels.append(panel)
		slot_labels.append(label)
	_refresh_inventory()


func _refresh_inventory() -> void:
	for index: int in range(slot_panels.size()):
		var filled: bool = index < inventory.slots.size()
		var chosen: bool = index == inventory.selected
		slot_labels[index].text = SLOT_KEYS[index] + ("\n%s ×%d" % [inventory.slots[index]["kind"], inventory.slots[index]["count"]] if filled else "")
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color(1, 0.98, 0.94, 0.85) if filled else Color(1, 0.97, 0.9, 0.5)
		style.border_color = Color("21384f")
		style.set_border_width_all(3 if chosen else 1)
		style.set_corner_radius_all(8)
		slot_panels[index].add_theme_stylebox_override("panel", style)


## Local menu only; the World keeps running for both players (no shared pause).
func _build_menu() -> void:
	menu = PanelContainer.new()
	menu.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	menu.grow_horizontal = Control.GROW_DIRECTION_BOTH
	menu.grow_vertical = Control.GROW_DIRECTION_BOTH
	add_child(menu)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	menu.add_child(box)
	var title: Label = Label.new()
	title.text = "메뉴"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	menu_resume = Button.new()
	menu_resume.text = "계속하기"
	menu_resume.custom_minimum_size = Vector2(280, 48)
	menu_resume.pressed.connect(_close_menu)
	box.add_child(menu_resume)
	menu_leave = Button.new()
	menu_leave.text = "스테이지 선택으로"
	menu_leave.custom_minimum_size = Vector2(280, 48)
	menu_leave.pressed.connect(func() -> void:
		_close_menu()
		if transport != null:
			transport.request_flow("stage_select")
	)
	box.add_child(menu_leave)
	# Host only; the Client sees the state (user decision 2026-10-09).
	menu_dev = CheckButton.new()
	menu_dev.text = "개발자 모드 (피격 무적)"
	menu_dev.focus_mode = Control.FOCUS_NONE
	menu_dev.toggled.connect(func(on: bool) -> void:
		if transport != null and transport.role == "host":
			transport.set_dev_mode(on))
	box.add_child(menu_dev)
	menu_resume.focus_neighbor_bottom = menu_resume.get_path_to(menu_leave)
	menu_resume.focus_neighbor_top = menu_resume.focus_neighbor_bottom
	menu_leave.focus_neighbor_top = menu_leave.get_path_to(menu_resume)
	menu_leave.focus_neighbor_bottom = menu_leave.focus_neighbor_top
	menu.hide()


func _close_menu() -> void:
	menu.hide()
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


## While anyone edits, BOTH screens show the whole zone (U11); rendering only.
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


## Fit the whole zone into the screen area left free by the HUD and, for the
## editor, by the edit window, so no part of the region is hidden.
func _apply_overview() -> void:
	var top: float = 84.0
	var bottom: float = size.y - 12.0
	if edit_window.visible:
		bottom = size.y - edit_window.get_combined_minimum_size().y - 28.0
	elif cannon_window.visible:
		bottom = size.y - cannon_window.get_combined_minimum_size().y - 28.0
	var area: Rect2 = Rect2(12.0, top, size.x - 24.0, maxf(bottom - top, 80.0))
	var shown: Vector2 = Vector2(zone_size.x, RULES.VIEW_BOTTOM)
	var zoom: float = minf(area.size.x / shown.x, area.size.y / shown.y)
	camera.zoom = Vector2.ONE * zoom
	camera.position = shown * 0.5 - (area.get_center() - size * 0.5) / zoom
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
	transport.players_changed.connect(_apply_players)
	transport.changed.connect(_refresh_dev)
	_refresh_dev()
	transport.adventure_edit_changed.connect(_apply_edit)
	transport.adventure_zone_changed.connect(_apply_zone)
	transport.respawns_changed.connect(_queue_respawns)
	transport.arrow_blocked.connect(func(id: int) -> void:
		if transport.role == "client":
			_remove_arrow(id)
			arrow_blocks += 1)
	var ids: Array[String] = []
	ids.assign(edit_points.keys())
	ids.append_array(cannon_edit_areas.keys())
	transport.adventure_cannons_changed.connect(_apply_cannons)
	_apply_cannons()
	transport.register_edit_points(ids)
	transport.edit_contact = _edit_contact


## Host: the requester's authoritative body really overlaps the pencil Area.
## Mid-air works too: the editor then hangs there like a structure (user
## decision 2026-10-08, see coop_player edit_frozen).
## A body waiting in the door or just reset (stale overlaps of its old spot,
## e.g. a delayed open after a joint respawn) never counts (Codex review).
func _edit_contact(slot: int, point: String) -> bool:
	if not _active(slot) or players[slot].call("collision_pending"):
		return false
	if cannon_edit_areas.has(point):
		return cannon_edit_areas[point].overlaps_body(players[slot])
	return edit_points.has(point) and edit_points[point].overlaps_body(players[slot])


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
		if formula.is_empty():
			graph.deactivate_collision()
			graph.hide()
		elif graph.formula != formula or not graph.visible:
			if graph.try_set_formula(formula):
				graph.confirm_graph()
				graph.activate_collision()
				graph.graph_label.hide()
				graph.show()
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
	var cannon_mine: bool = cannon_edit_areas.has(my_point)
	if cannon_mine != cannon_window.visible:
		cannon_window.visible = cannon_mine
		if _overview:
			_apply_overview()
	var mine: bool = not my_point.is_empty() and not cannon_mine
	if mine and not edit_window.visible:
		edit_window.call("open", transport.edit_graphs.get(my_point, ""))
		if _overview:
			_apply_overview()
	elif not mine and edit_window.visible:
		edit_window.call("close")
		if _overview:
			_apply_overview()
	edit_banner.visible = editing
	slot_panels[0].get_parent().visible = not edit_window.visible and not cannon_window.visible # Window owns the bottom.
	key_guide.visible = not edit_window.visible and not cannon_window.visible
	if editing:
		var editors: Array[String] = []
		for slot: int in [1, 2]:
			if transport.is_editing(slot) and (slot == owner_slot) == mine:
				editors.append("P%d %s" % [slot, display_names.get(slot, "")])
		edit_banner.text = "%s 편집 중 · %s" % [", ".join(editors), "Enter 확정 · ESC 취소" if mine else "편집하는 동안 지켜 주세요"]
	_set_overview(editing)


func present_phase(value: String) -> void:
	if value == "play":
		_spawn_players()
	else:
		menu.hide()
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
		player.set("player_mask", 3)
		player.set("remote_solid", transport.role == "client" and slot == 1)
		player.set("step_height", STEP_HEIGHT)
		player.position = _spawn_of(slot)
		world.add_child(player)
		players[slot] = player
		player.call("set_display_name", display_names.get(slot, ""))
		player.call("apply_shared_gravity", Vector2.DOWN)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 12.0
	camera.position = _camera_target(owner_slot)
	camera.reset_smoothing()
	transport.physics_trace("adventure_spawn", {"zone": zone_id, "position": str(spawn_position)})
	_seen_deaths = transport.adventure_deaths
	if not launchers.is_empty():
		for slot: int in [1, 2]:
			shields[slot] = _new_shield(slot)
	_show_title(zone_id)
	if not zone_id.ends_with("-1"):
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
	return spawn_position + Vector2(SPAWN_GAP * (-0.5 if slot == 1 else 0.5), 0)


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
	if transport.adventure_deaths > _seen_deaths:
		_seen_deaths = transport.adventure_deaths
		_clear_arrows()
		_show_title(zone_id) # U04: same checkpoint, Graphs kept.
	var waiting: Array[int] = []
	for slot: int in [1, 2]:
		if transport.exited.get(slot, false):
			waiting.append(slot)
	status_label.visible = waiting.size() == 1 and transport.phase == "play"
	if status_label.visible:
		status_label.text = "P%d %s %s 통과 · 둘 다 들어가야 합니다" % [waiting[0], display_names.get(waiting[0], ""), "탈출구" if door_final else "문"]
	clear_panel.visible = transport.adventure_clear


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
	for slot: int in _pending_respawns:
		if transport.exited[slot] or not players.has(slot):
			continue
		var packet: Dictionary = _pending_respawns[slot]
		var state: Dictionary = packet["state"]
		players[slot].call("reset_for_respawn", Vector2(state["position"][0], state["position"][1]), int(packet["generation"]), int(packet["tick"]))
	_pending_respawns.clear()


## Host: both bodies back to this zone's start with a new generation.
func _respawn_slot(slot: int) -> void:
	var generation: int = transport.respawn_generations[slot] + 1
	players[slot].call("reset_for_respawn", _spawn_of(slot), generation, transport.player_tick + 1)
	var state: Dictionary = players[slot].call("physical_state", 0 if slot == 2 else transport.player_tick + 1)
	state["grounded"] = false # Airborne reset, whatever the old floor cache says.
	transport.publish_respawn(slot, state)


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


func _physics_process(delta: float) -> void:
	if transport == null or transport.phase != "play" or transport.get("_closing") or transport.remote_id == 0 or players.size() != 2:
		return
	# Adventure-only actions: arrows move, ↑/Space jump; puzzle-mode keys unchanged.
	var axis: float = Input.get_axis("adv_left", "adv_right")
	var jump: bool = Input.is_action_just_pressed("adv_jump")
	if menu.visible or transport.is_editing(owner_slot):
		axis = 0.0 # Menu keys / the editor stands still (U11); physics still runs.
		jump = false
	for slot: int in [1, 2]:
		players[slot].set("partner_frozen", transport.is_editing(3 - slot))
		players[slot].set("edit_frozen", transport.is_editing(slot))
	var turn: int = 0
	if Input.is_key_pressed(KEY_SHIFT) and not menu.visible and not transport.is_editing(owner_slot):
		turn = int(signf(axis)) # Shift+←/→ turns a cannon; no walking meanwhile (U22).
		axis = 0.0
		jump = false
	var defend: int = _local_defend()
	defend_masks[owner_slot] = defend
	if transport.role == "client":
		_apply_respawns()
		players[1].call("resume_collision") # Solid remote body after a reset.
		if _active(2):
			players[2].call("reconcile", transport)
			if transport.submit_player_input(axis, jump, defend, turn) == OK:
				players[2].call("simulate", delta, axis, jump)
		_settle_stack(players[2], players[1]) # Our P2 riding the remote P1's jump.
		defend_masks[1] = int(transport.player_states.get(1, {}).get("defend", 0)) # Shown only.
		if not launchers.is_empty() or not spears.is_empty():
			_arrow_tick += 1
			if absi(transport.player_tick - _arrow_tick) > 3:
				_arrow_tick = transport.player_tick # Positions follow the tick directly.
			_step_arrows(_arrow_tick)
			_step_spears(_arrow_tick)
		return
	if _death_pending:
		# Joint checkpoint reset on the tick after the death, outside any step.
		_death_pending = false
		if transport.begin_adventure_death(_death_reason):
			for slot: int in [1, 2]:
				_respawn_slot(slot)
	var intent: Dictionary = transport.take_client_input()
	if transport.is_editing(2):
		intent = {"axis": 0.0, "jump": false} # Host enforces the frozen editor.
	defend_masks[2] = transport.client_defend() if _active(2) and not transport.is_editing(2) else 0
	if _active(1):
		players[1].call("simulate", delta, axis, jump)
	if _active(2):
		players[2].call("simulate", delta, intent["axis"], intent["jump"])
	_push_players(delta, {1: axis, 2: float(intent["axis"])})
	_settle_stack(players[1], players[2])
	_settle_stack(players[2], players[1])
	if not cannons.is_empty():
		_turn_cannons(delta, {1: turn, 2: transport.client_turn()})
	if (not launchers.is_empty() or not spears.is_empty()) and not _death_pending:
		_arrow_tick = transport.player_tick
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
		if door_area.overlaps_body(body):
			entered.append(slot)
	var states: Array[Dictionary] = [players[1].call("physical_state", transport.player_tick + 1), players[2].call("physical_state", transport.last_input_sequence)]
	states[0]["defend"] = defend_masks[1] # Shields shown on the Client.
	states[1]["defend"] = defend_masks[2]
	transport.publish_players(states)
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
func _push_players(delta: float, axes: Dictionary) -> void:
	for slot: int in [1, 2]:
		var axis: float = axes[slot]
		if is_zero_approx(axis) or not _active(slot) or not _active(3 - slot):
			continue
		var body: CharacterBody2D = players[slot]
		var other: CharacterBody2D = players[3 - slot]
		for index: int in range(body.get_slide_collision_count()):
			var contact: KinematicCollision2D = body.get_slide_collision(index)
			if contact.get_collider() == other and absf(contact.get_normal().x) > 0.7 and signf(contact.get_normal().x) == -signf(axis):
				if transport.is_editing(3 - slot):
					break # The frozen editor (U11) is a wall, never pushed.
				other.move_and_collide(Vector2(signf(axis) * PUSH_SPEED * delta, 0))
				break


func _process(_delta: float) -> void:
	if players.has(owner_slot) and not _overview and not fixed_view:
		# Presentation only: never writes body/World position or velocity.
		# While our player waits in the door, follow the partner.
		var target: int = owner_slot if _active(owner_slot) or not _active(3 - owner_slot) else 3 - owner_slot
		camera.position = _camera_target(target)
	if window_boss != null:
		var t: float = Time.get_ticks_msec() / 1000.0
		window_boss.position = _window_center + Vector2(sin(t * 0.5) * _window_swing.x, sin(t * 1.1) * _window_swing.y)
		_animate_boss(window_boss, t)
	if transport != null and not cannons.is_empty():
		_update_lever_hints()
	_follow_ride()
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


## "E 수정하기" on the spot, or "편집 사용 중입니다" while someone else edits.
func _update_edit_hints() -> void:
	if transport == null:
		return
	var standing: String = _standing_point()
	for id: String in edit_hints:
		var hint: Label = edit_hints[id]
		hint.visible = id == standing and not transport.is_editing(owner_slot)
		hint.text = "편집 사용 중입니다" if transport.edit_owners.has(id) else "E 수정하기"


## "Shift + ←→ 방향 조절" while our player stands on a lever (not editing).
func _update_lever_hints() -> void:
	for id: int in cannons:
		var hint: Label = cannons[id]["lever_hint"]
		hint.visible = players.has(owner_slot) and _active(owner_slot) and not transport.is_editing(owner_slot) and (cannons[id]["lever"] as Area2D).overlaps_body(players[owner_slot])


func _standing_point() -> String:
	if transport == null or transport.phase != "play" or not players.has(owner_slot):
		return ""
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
	if event is InputEventKey and not event.echo and DEFENSE.KEYS.has(event.physical_keycode):
		# Real press/release order, even within one physics frame (Codex review);
		# _local_defend() only corrects it with the held state.
		DEFENSE.note_key(_defend_order, DEFENSE.KEYS.find(event.physical_keycode), event.pressed)
	if transport == null or transport.phase != "play" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if edit_window.visible:
		return # The edit window owns typing, the confirm key and ESC.
	if cannon_window.visible:
		if event.keycode == KEY_ESCAPE:
			get_viewport().set_input_as_handled()
			transport.request_adventure_edit("cancel", transport.editing_point(owner_slot))
		return
	if not menu.visible:
		for index: int in range(SLOT_KEYS.size()):
			if event.is_action_pressed("adv_slot_%d" % (index + 1)):
				get_viewport().set_input_as_handled()
				inventory.press(index)
				_refresh_inventory()
				return
	if event.is_action_pressed("adv_edit") and not menu.visible:
		var point: String = _standing_point()
		if not point.is_empty():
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
