extends Control
## Multiplayer Adventure zone. B1: the placeholder 1-1 (flat floor, side walls,
## one shared start) entered straight into PLAY without an EDIT phase.
## Movement reuses the Co-op Host-authority / prediction / interpolation loop.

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


func _ready() -> void:
	theme = WARM_THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var margin_fill: ColorRect = ColorRect.new() # Outside the zone when zoomed out.
	margin_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin_fill.color = Color("e6dccb")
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
	camera.limit_bottom = roundi(RULES.ZONE_SIZE.y)
	viewport.add_child(camera)
	_build_zone()
	_build_hud()
	_build_edit_ui()
	_build_menu()
	resized.connect(_fit_camera)
	_fit_camera()


## Real StaticBody2D terrain (layer 1, the Player mask), never coordinate checks.
func _build_zone() -> void:
	var layout: Dictionary = RULES.zone_layout(zone_id)
	assert(not layout.is_empty(), "Adventure zone layout must exist")
	var floor_top: float = layout["floor_top"]
	var wall: float = layout["wall"]
	spawn_position = layout["spawn"]
	var background: ColorRect = ColorRect.new()
	background.size = RULES.ZONE_SIZE
	background.color = PALETTE.WORLD
	background.mouse_filter = Control.MOUSE_FILTER_IGNORE
	world.add_child(background)
	_add_solid("Floor", Rect2(0, floor_top, RULES.ZONE_SIZE.x, RULES.ZONE_SIZE.y - floor_top), Color("c9b79c"))
	_add_solid("LeftWall", Rect2(-wall, -RULES.ZONE_SIZE.y, wall, RULES.ZONE_SIZE.y * 2.0), Color("21384f"))
	_add_solid("RightWall", Rect2(RULES.ZONE_SIZE.x, -RULES.ZONE_SIZE.y, wall, RULES.ZONE_SIZE.y * 2.0), Color("21384f"))
	for point: Dictionary in layout.get("edit_points", []):
		_add_edit_point(point)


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
	edit_grids[id] = _new_grid(origin, float(point["x_max"]), float(point["y_max"]))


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
func _new_grid(origin: Vector2, x_max: float, y_max: float) -> Node2D:
	var grid: Node2D = Node2D.new()
	grid.position = origin
	var unit: float = RULES.PIXELS_PER_UNIT
	for x: int in range(0, int(x_max) + 1):
		_grid_line(grid, Vector2(x * unit, 0), Vector2(x * unit, -y_max * unit), x == 0)
	for y: int in range(0, int(y_max) + 1):
		_grid_line(grid, Vector2(0, -y * unit), Vector2(x_max * unit, -y * unit), y == 0)
	for x: int in range(0, int(x_max) + 1, 5):
		_grid_number(grid, str(x), Vector2(x * unit - 20, 6))
	for y: int in range(5, int(y_max) + 1, 5):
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
	edit_window.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	edit_window.grow_horizontal = Control.GROW_DIRECTION_BOTH
	edit_window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	edit_window.offset_bottom = -16
	add_child(edit_window)
	edit_window.draft_changed.connect(func(formula: String) -> void: transport.request_adventure_edit("draft", transport.edit_point, formula))
	edit_window.confirm_requested.connect(func(formula: String) -> void: transport.request_adventure_edit("confirm", transport.edit_point, formula))
	edit_window.cancel_requested.connect(func() -> void: transport.request_adventure_edit("cancel", transport.edit_point))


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
	zone_label.text = "%s · 임시 구역" % zone_id
	zone_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	zone_label.offset_top = 16
	zone_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	zone_label.add_theme_font_size_override("font_size", 22)
	zone_label.add_theme_color_override("font_color", Color("21384f"))
	add_child(zone_label)
	_build_key_guide()
	_build_inventory_hud()
	set_participants("", "")


## Translucent key guide frame (U21 adds the defense keys here in B5).
func _build_key_guide() -> void:
	key_guide = PanelContainer.new()
	key_guide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	key_guide.offset_left = 16
	key_guide.offset_bottom = -16
	key_guide.grow_vertical = Control.GROW_DIRECTION_BEGIN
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
	if _overview:
		_apply_overview()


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
	else:
		camera.limit_left = 0
		camera.limit_top = 0
		camera.limit_right = roundi(RULES.ZONE_SIZE.x)
		camera.limit_bottom = roundi(RULES.ZONE_SIZE.y)
		_fit_camera()
		if players.has(owner_slot):
			camera.position = players[owner_slot].position
			camera.position_smoothing_enabled = true
		camera.reset_smoothing()


## Fit the whole zone into the screen area left free by the HUD and, for the
## editor, by the edit window, so no part of the region is hidden.
func _apply_overview() -> void:
	var top: float = 84.0
	var bottom: float = size.y - 12.0
	if edit_window.visible:
		bottom = size.y - edit_window.get_combined_minimum_size().y - 28.0
	var area: Rect2 = Rect2(12.0, top, size.x - 24.0, maxf(bottom - top, 80.0))
	var zoom: float = minf(area.size.x / RULES.ZONE_SIZE.x, area.size.y / RULES.ZONE_SIZE.y)
	camera.zoom = Vector2.ONE * zoom
	camera.position = RULES.ZONE_SIZE * 0.5 - (area.get_center() - size * 0.5) / zoom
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
	transport.adventure_edit_changed.connect(_apply_edit)
	var ids: Array[String] = []
	ids.assign(edit_points.keys())
	transport.register_edit_points(ids)
	transport.edit_contact = _edit_contact


## Host: the requester's authoritative body really overlaps the pencil Area.
func _edit_contact(slot: int, point: String) -> bool:
	return players.has(slot) and edit_points.has(point) and edit_points[point].overlaps_body(players[slot])


## Presents the Host-confirmed edit state: Graphs (real collision), the
## partner preview (no collision), editor-only grid/window, shared zoom-out.
func _apply_edit() -> void:
	if transport == null:
		return
	var editing: bool = transport.phase == "play" and transport.edit_owner != 0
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
		var draft: String = transport.edit_draft if editing and transport.edit_point == id else ""
		if draft.is_empty() or draft == formula or not preview.try_set_formula(draft):
			preview.hide()
		else:
			preview.graph_color = Color(PALETTE.owner_color(transport.edit_owner), 0.5)
			preview.build_graph()
			preview.set_preview_mode()
			preview.graph_label.hide()
			preview.show()
		edit_grids[id].visible = editing and transport.edit_point == id and transport.edit_owner == owner_slot
	var mine: bool = editing and transport.edit_owner == owner_slot
	if mine and not edit_window.visible:
		edit_window.call("open", transport.edit_graphs.get(transport.edit_point, ""))
		if _overview:
			_apply_overview()
	elif not mine and edit_window.visible:
		edit_window.call("close")
		if _overview:
			_apply_overview()
	edit_banner.visible = editing
	slot_panels[0].get_parent().visible = not edit_window.visible # Window owns the bottom.
	if editing:
		var editor_name: String = display_names.get(transport.edit_owner, "")
		edit_banner.text = "P%d %s 편집 중 · %s" % [transport.edit_owner, editor_name, "\\ 확정 · ESC 취소" if mine else "편집하는 동안 지켜 주세요"]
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
		player.set("play_bounds", Rect2(Vector2.ZERO, RULES.ZONE_SIZE))
		# U23: players collide; the Client keeps the remote body solid.
		player.set("player_mask", 3)
		player.set("remote_solid", transport.role == "client" and slot == 1)
		player.position = spawn_position + Vector2(SPAWN_GAP * (-0.5 if slot == 1 else 0.5), 0)
		world.add_child(player)
		players[slot] = player
		player.call("set_display_name", display_names.get(slot, ""))
		player.call("apply_shared_gravity", Vector2.DOWN)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 12.0
	camera.position = players[owner_slot].position
	camera.reset_smoothing()
	transport.physics_trace("adventure_spawn", {"zone": zone_id, "position": str(spawn_position)})
	# Lower/upper stacking rule lives in each body's own step (Host and replay).
	players[1].set("stack_partner", players[2])
	players[2].set("stack_partner", players[1])
	if not transport.player_states.is_empty():
		_apply_players()


func _clear_players() -> void:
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
	if menu.visible or transport.edit_owner == owner_slot:
		axis = 0.0 # Menu keys / the editor stands still (U11); physics still runs.
		jump = false
	for slot: int in [1, 2]:
		players[slot].set("partner_frozen", transport.edit_owner == 3 - slot)
	if transport.role == "client":
		players[2].call("reconcile", transport)
		if transport.submit_player_input(axis, jump) == OK:
			players[2].call("simulate", delta, axis, jump)
		_settle_stack(players[2], players[1]) # Our P2 riding the remote P1's jump.
		return
	var intent: Dictionary = transport.take_client_input()
	if transport.edit_owner == 2:
		intent = {"axis": 0.0, "jump": false} # Host enforces the frozen editor.
	players[1].call("simulate", delta, axis, jump)
	players[2].call("simulate", delta, intent["axis"], intent["jump"])
	_push_players(delta, {1: axis, 2: float(intent["axis"])})
	_settle_stack(players[1], players[2])
	_settle_stack(players[2], players[1])
	transport.publish_players([players[1].call("physical_state", transport.player_tick + 1), players[2].call("physical_state", transport.last_input_sequence)])


## After both steps: a lower player that rose (jump) leaves the one on its head
## sunk into it, because the moved body reaches the physics server only next
## step. Lift the upper body back onto the head with a real move (ceilings
## still block). Vertical only: this never carries anyone sideways (U23).
func _settle_stack(top: CharacterBody2D, low: CharacterBody2D) -> void:
	if transport.edit_owner != 0 and players.get(transport.edit_owner) == top:
		return # The frozen editor is never lifted.
	var gap: float = low.position.y - top.position.y
	if absf(top.position.x - low.position.x) < 30.0 and gap > 15.0 and gap < 30.0:
		top.call("lift_by", gap - 30.0, low)
		top.velocity.y = minf(top.velocity.y, 0.0)


## Host: a side contact blocks like a wall, but walking into the other player
## pushes it (still blocked by terrain). Opposite pushes cancel out.
func _push_players(delta: float, axes: Dictionary) -> void:
	for slot: int in [1, 2]:
		var axis: float = axes[slot]
		if is_zero_approx(axis):
			continue
		var body: CharacterBody2D = players[slot]
		var other: CharacterBody2D = players[3 - slot]
		for index: int in range(body.get_slide_collision_count()):
			var contact: KinematicCollision2D = body.get_slide_collision(index)
			if contact.get_collider() == other and absf(contact.get_normal().x) > 0.7 and signf(contact.get_normal().x) == -signf(axis):
				if transport.edit_owner == 3 - slot:
					break # The frozen editor (U11) is a wall, never pushed.
				other.move_and_collide(Vector2(signf(axis) * PUSH_SPEED * delta, 0))
				break


func _process(_delta: float) -> void:
	if players.has(owner_slot) and not _overview:
		# Presentation only: never writes body/World position or velocity.
		camera.position = players[owner_slot].position
	_follow_ride()
	_separate_name_tags()
	_update_edit_hints()


## Client presentation: our P2 standing on the remote P1 is drawn with P1's
## interpolated (100ms-delayed) motion, so a lift does not look like stutter.
func _follow_ride() -> void:
	if transport == null or transport.role != "client" or players.size() != 2:
		return
	var top: CharacterBody2D = players[2]
	var low: CharacterBody2D = players[1]
	var riding: bool = absf(top.position.x - low.position.x) < 30.0 and absf(low.position.y - top.position.y - 30.0) < 3.0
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
		hint.visible = id == standing and transport.edit_owner != owner_slot
		hint.text = "E 수정하기" if transport.edit_owner == 0 else "편집 사용 중입니다"


func _standing_point() -> String:
	if transport == null or transport.phase != "play" or not players.has(owner_slot):
		return ""
	for id: String in edit_points:
		if edit_points[id].overlaps_body(players[owner_slot]):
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
	if transport == null or transport.phase != "play" or not event is InputEventKey or not event.pressed or event.echo:
		return
	if edit_window.visible:
		return # The edit window owns typing, the confirm key and ESC.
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
			if transport.edit_owner == 0:
				transport.request_adventure_edit("open", point)
		return
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if menu.visible:
			_close_menu()
		else:
			menu.show()
			menu_resume.grab_focus()
