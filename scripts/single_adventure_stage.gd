extends Control
## Single Adventure play screen (SA0 skeleton, 2026-10-13, docs/single_adventure_plan.md).
## No Host and no network: one local player steps in this node's physics
## callback. Terrain, doors, edit points, the grid and the camera follow the
## multiplayer Adventure screen (adventure_stage.gd), copied here so the
## multiplayer code is never touched (user decision: avoid regressions).
## Flags are checkpoints inside a zone; a death or Backspace (confirmed in a
## window) returns to the last flag and keeps every confirmed Graph.

const RULES: GDScript = preload("res://scripts/single_adventure_rules.gd")
const PROGRESS: GDScript = preload("res://scripts/single_adventure_progress.gd")
const PLAYER: PackedScene = preload("res://scenes/coop_player.tscn")
const GRAPH: PackedScene = preload("res://scenes/graph_platform.tscn")
const EDIT_WINDOW: GDScript = preload("res://scripts/adventure_edit_window.gd")
const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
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
var cleared: bool = false
var _respawn_generation: int = 0
var _death_pending: bool = false
# HUD
var zone_label: Label
var flag_label: Label
var title_label: Label
var key_guide: PanelContainer
var edit_banner: Label
var edit_window: PanelContainer
var menu: PanelContainer
var menu_resume: Button
var menu_dev: CheckButton
var menu_jump: VBoxContainer
var back_dialog: ColorRect
var back_confirm: Button
var clear_panel: PanelContainer
var dev_badge: Label
var _title_tween: Tween


func _ready() -> void:
	theme = WARM_THEME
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
	_build_menu()
	_build_back_dialog()
	_build_clear_panel()
	resized.connect(_fit_camera)
	get_node("/root/GameAudio").request_music(&"gameplay")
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
	_close_edit()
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
		_add_edit_point(point)
	for at: Vector2 in zone.get("flags", []):
		_add_flag(at)
	_spawn_player(spawn_position)
	camera.limit_left = 0
	camera.limit_top = 0
	camera.limit_right = roundi(zone_size.x)
	camera.limit_bottom = roundi(zone_size.y + 60.0)
	_fit_camera()
	camera.position = _camera_target()
	camera.reset_smoothing()
	_refresh_hud()
	_rebuild_jump_menu()
	_show_title("%s · %d" % [RULES.stage_title(stage_id), zone_index + 1])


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
	area.collision_mask = 2
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = rect.size
	shape.shape = box
	area.add_child(shape)
	var base: ColorRect = ColorRect.new()
	base.position = Vector2(-rect.size.x * 0.5, 0)
	base.size = Vector2(rect.size.x, zone_size.y + 60.0 - rect.get_center().y)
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
		points.append(Vector2(left + step * (spike + 0.5), -rect.size.y * 0.5))
		points.append(Vector2(left + step * (spike + 1), 0))
	spikes.polygon = points
	spikes.color = Color("b8473a")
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
	var frame: ColorRect = ColorRect.new()
	frame.position = Vector2(-34, -49)
	frame.size = Vector2(68, 94)
	frame.color = NAVY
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
	world.add_child(area)
	flags.append(area)
	flag_marks.append(cloth)


## Pencil spot on the floor (one Graph per edit point, decision #28).
func _add_edit_point(point: Dictionary) -> void:
	var id: String = point["id"]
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
	var pencil: Polygon2D = Polygon2D.new()
	pencil.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, 16), Vector2(0, 28), Vector2(-6, 16)])
	pencil.color = Color("f2b84b")
	pencil.rotation = 0.5
	area.add_child(pencil)
	var tip: Polygon2D = Polygon2D.new()
	tip.polygon = PackedVector2Array([Vector2(-6, -26), Vector2(6, -26), Vector2(6, -18), Vector2(-6, -18)])
	tip.color = CORAL
	tip.rotation = 0.5
	area.add_child(tip)
	var hint: Label = Label.new()
	hint.text = "G 편집"
	hint.position = Vector2(-90, -90)
	hint.size = Vector2(180, 28)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", NAVY)
	hint.modulate.a = 0.75
	hint.hide()
	area.add_child(hint)
	world.add_child(area)
	edit_points[id] = area
	edit_hints[id] = hint
	var origin: Vector2 = point["origin"]
	edit_graphs[id] = _new_graph(origin, float(point["x_max"]), GRAPH_COLOR)
	edit_previews[id] = _new_graph(origin, float(point["x_max"]), Color(GRAPH_COLOR, 0.45))
	var y_min: float = float(point.get("y_min", -floorf((zone_size.y + RULES.FALL_MARGIN + 15.0 - origin.y) / RULES.PIXELS_PER_UNIT)))
	var y_max: float = float(point.get("y_max", floorf(origin.y / RULES.PIXELS_PER_UNIT)))
	edit_grids[id] = _new_grid(origin, float(point["x_max"]), y_min, y_max)
	for graph: GraphPlatform in [edit_graphs[id], edit_previews[id]]:
		graph.clip_y_min = y_min # Nothing drawn or solid outside the grid.
		graph.clip_y_max = y_max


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
	player = PLAYER.instantiate() as CharacterBody2D
	player.name = "Player"
	player.set("slot", 1)
	player.set("authoritative", true)
	player.set("player_mask", 1) # Terrain and Graphs only (no partner).
	player.set("step_height", STEP_HEIGHT)
	player.set("play_bounds", Rect2(Vector2.ZERO, zone_size))
	player.position = at
	world.add_child(player)
	(player.get("_label") as Label).hide() # One player: no name tag.
	player.call("apply_shared_gravity", Vector2.DOWN)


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
	player.call("simulate", delta, axis, jump, held)
	if player.call("collision_pending"):
		return # Just reset: stale overlaps of the old spot.
	for index: int in range(flags.size()):
		if index != active_flag and flags[index].overlaps_body(player):
			_activate_flag(index)
	if player.position.y > zone_size.y + RULES.FALL_MARGIN:
		_die("fall")
		return
	for trap: Area2D in trap_areas:
		if trap.overlaps_body(player):
			_die("trap")
			return
	if door_area.overlaps_body(player):
		_enter_door()


func _activate_flag(index: int) -> void:
	active_flag = index
	for flag: int in range(flag_marks.size()):
		flag_marks[flag].color = FLAG_ON if flag == index else FLAG_OFF
	get_node("/root/GameAudio").play_sound(&"ui")
	_refresh_hud()


## Death: the next physics tick returns to the last flag (the zone start before
## any flag). Unconfirmed formulas are dropped; confirmed Graphs stay.
func _die(_reason: String) -> void:
	if _death_pending:
		return
	deaths += 1
	_death_pending = true
	_close_edit()


func _respawn_at_flag() -> void:
	var at: Vector2 = spawn_position if active_flag < 0 else (flags[active_flag].position + Vector2(0, -SPAWN_LIFT))
	_respawn_generation += 1
	player.call("reset_for_respawn", at, _respawn_generation, 0)
	camera.position = _camera_target()
	camera.reset_smoothing()


func _enter_door() -> void:
	if door_final:
		_clear_stage()
	else:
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


func open_edit(id: String) -> void:
	if not edit_points.has(id) or not editing_point.is_empty():
		return
	editing_point = id
	var graph: GraphPlatform = edit_graphs[id]
	edit_window.call("open", graph.formula if graph.visible else "")
	edit_grids[id].show()
	edit_banner.show()
	key_guide.hide()
	_set_overview(true)


func _close_edit() -> void:
	if editing_point.is_empty():
		return
	if edit_grids.has(editing_point):
		edit_grids[editing_point].hide()
		edit_previews[editing_point].hide()
	editing_point = ""
	if edit_window != null:
		edit_window.call("close")
	edit_banner.hide()
	key_guide.show()
	_set_overview(false)


func _on_draft(formula: String) -> void:
	if editing_point.is_empty():
		return
	var preview: GraphPlatform = edit_previews[editing_point]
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
		graph.activate_collision()
		graph.graph_label.hide()
		graph.show()
		get_node("/root/GameAudio").play_sound(&"ui")
	_close_edit()


func _build_edit_ui() -> void:
	edit_banner = Label.new()
	edit_banner.text = "편집 중 · Enter 확정 · ESC 취소 · 세상은 계속 움직입니다"
	edit_banner.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	edit_banner.offset_top = 52
	edit_banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	edit_banner.add_theme_font_size_override("font_size", 20)
	edit_banner.add_theme_color_override("font_color", NAVY)
	edit_banner.add_theme_stylebox_override("normal", _note_style(CORAL))
	edit_banner.hide()
	add_child(edit_banner)
	edit_window = EDIT_WINDOW.new() as PanelContainer
	edit_window.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	edit_window.offset_left = 48
	edit_window.offset_right = -48
	edit_window.grow_vertical = Control.GROW_DIRECTION_BEGIN
	edit_window.offset_bottom = -16
	add_child(edit_window)
	edit_window.connect("draft_changed", _on_draft)
	edit_window.connect("confirm_requested", confirm_edit)
	edit_window.connect("cancel_requested", _close_edit)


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
		_apply_overview()
		return
	camera.zoom = Vector2.ONE * maxf(size.y / RULES.VIEW_HEIGHT, 0.25) * zoom_factor


func set_zoom_factor(value: float) -> void:
	zoom_factor = clampf(value, 1.0, RULES.MAX_ZOOM)
	_fit_camera()


func _set_overview(enabled: bool) -> void:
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
		bottom = size.y - edit_window.get_combined_minimum_size().y - 28.0
	var area: Rect2 = Rect2(12.0, top, size.x - 24.0, maxf(bottom - top, 80.0))
	var shown: Vector2 = Vector2(zone_size.x, zone_size.y + 60.0)
	var zoom: float = minf(area.size.x / shown.x, area.size.y / shown.y)
	camera.zoom = Vector2.ONE * zoom
	camera.position = shown * 0.5 - (area.get_center() - size * 0.5) / zoom
	camera.reset_smoothing()
	camera.force_update_scroll()


func _process(_delta: float) -> void:
	if player != null and not _overview:
		camera.position = _camera_target()
	var standing: String = _standing_point()
	for id: String in edit_hints:
		edit_hints[id].visible = id == standing and editing_point.is_empty()


# ==========================================
# Input
# ==========================================

func _input(event: InputEvent) -> void:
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
			_close_menu()
		else:
			_open_menu()
		return
	if menu.visible:
		return
	if key.keycode == KEY_BACKSPACE:
		get_viewport().set_input_as_handled()
		open_back_dialog()
	elif event.is_action_pressed("adv_edit"):
		var id: String = _standing_point()
		if not id.is_empty():
			get_viewport().set_input_as_handled()
			open_edit(id)


# ==========================================
# HUD, menu, Backspace window, Clear
# ==========================================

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


func _build_hud() -> void:
	zone_label = Label.new()
	zone_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	zone_label.offset_top = 16
	zone_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	zone_label.add_theme_font_size_override("font_size", 22)
	zone_label.add_theme_color_override("font_color", NAVY)
	add_child(zone_label)
	flag_label = Label.new()
	flag_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	flag_label.offset_right = -16
	flag_label.offset_top = 16
	flag_label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	flag_label.add_theme_font_size_override("font_size", 18)
	flag_label.add_theme_color_override("font_color", NAVY)
	flag_label.add_theme_stylebox_override("normal", _note_style(FLAG_ON))
	add_child(flag_label)
	dev_badge = Label.new()
	dev_badge.text = "개발자 모드"
	dev_badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	dev_badge.offset_right = -16
	dev_badge.offset_top = 56
	dev_badge.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dev_badge.add_theme_font_size_override("font_size", 16)
	dev_badge.add_theme_color_override("font_color", NAVY)
	dev_badge.add_theme_stylebox_override("normal", _note_style(Color("8e6bd6")))
	add_child(dev_badge)
	title_label = Label.new()
	title_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	title_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	title_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	title_label.offset_top = -120
	title_label.offset_bottom = -120
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_label.add_theme_font_size_override("font_size", 64)
	title_label.add_theme_color_override("font_color", NAVY)
	title_label.add_theme_color_override("font_outline_color", Color("fff3df"))
	title_label.add_theme_constant_override("outline_size", 12)
	title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label.modulate.a = 0.0
	add_child(title_label)
	key_guide = PanelContainer.new()
	key_guide.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	key_guide.offset_left = 16
	key_guide.offset_top = 16
	key_guide.modulate.a = 0.72
	key_guide.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = Color(1, 0.97, 0.9, 0.85)
	style.border_color = NAVY
	style.set_border_width_all(1)
	style.set_corner_radius_all(8)
	style.content_margin_left = 12
	style.content_margin_right = 12
	style.content_margin_top = 6
	style.content_margin_bottom = 8
	key_guide.add_theme_stylebox_override("panel", style)
	var text: Label = Label.new()
	text.text = "← →  이동\n↑ / Space  점프\nG  편집점\nBackspace  깃발로\n휠  확대\nESC  메뉴"
	text.add_theme_font_size_override("font_size", 15)
	text.add_theme_color_override("font_color", NAVY)
	key_guide.add_child(text)
	add_child(key_guide)


func _refresh_hud() -> void:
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
	button.custom_minimum_size = Vector2(280, 48)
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
	box.add_theme_constant_override("separation", 12)
	menu.add_child(box)
	var title: Label = Label.new()
	title.text = "메뉴"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 22)
	box.add_child(title)
	menu_resume = _menu_button(box, "계속하기", _close_menu)
	menu_resume.theme_type_variation = &"CoralButton"
	var back: Button = _menu_button(box, "깃발에서 다시", func() -> void:
		_close_menu()
		open_back_dialog())
	var leave: Button = _menu_button(box, "스테이지 선택으로", func() -> void:
		_close_menu()
		leave_to_select())
	menu_dev = CheckButton.new()
	menu_dev.text = "개발자 모드"
	menu_dev.toggled.connect(func(on: bool) -> void:
		PROGRESS.set_dev_mode(on)
		_refresh_hud()
		menu_jump.visible = on)
	box.add_child(menu_dev)
	menu_jump = VBoxContainer.new()
	box.add_child(menu_jump)
	# Keyboard too (Codex review SA0): ↑ ↓ cycle the four items, Enter picks.
	var order: Array[Control] = [menu_resume, back, leave, menu_dev]
	for index: int in range(order.size()):
		var item: Control = order[index]
		item.focus_mode = Control.FOCUS_ALL
		item.focus_neighbor_bottom = item.get_path_to(order[(index + 1) % order.size()])
		item.focus_neighbor_top = item.get_path_to(order[(index + order.size() - 1) % order.size()])
		item.focus_neighbor_left = NodePath(".")
		item.focus_neighbor_right = NodePath(".")
	menu.hide()


## Developer mode: jump to any zone of this stage or any flag of this zone.
func _rebuild_jump_menu() -> void:
	for child: Node in menu_jump.get_children():
		menu_jump.remove_child(child)
		child.queue_free()
	var title: Label = Label.new()
	title.text = "개발자 · 구역 / 깃발 이동"
	title.add_theme_font_size_override("font_size", 16)
	menu_jump.add_child(title)
	var grid: GridContainer = GridContainer.new()
	grid.columns = 4
	menu_jump.add_child(grid)
	for index: int in range(RULES.zone_count(stage_id)):
		var jump: Button = Button.new()
		jump.text = "구역 %d" % (index + 1)
		jump.focus_mode = Control.FOCUS_NONE
		jump.pressed.connect(func() -> void:
			_close_menu()
			load_zone(index))
		grid.add_child(jump)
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
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()


## Backspace window (decision S4b): Backspace again = go back, ESC = cancel,
## both buttons work with the mouse too.
func _build_back_dialog() -> void:
	back_dialog = ColorRect.new()
	back_dialog.name = "BackDialog"
	back_dialog.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_dialog.color = Color(0.99, 0.95, 0.87, 0.6)
	back_dialog.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(back_dialog)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_dialog.add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	var style: StyleBoxFlat = _note_style(NAVY)
	style.content_margin_left = 28
	style.content_margin_right = 28
	style.content_margin_top = 18
	style.content_margin_bottom = 22
	panel.add_theme_stylebox_override("panel", style)
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	var title: Label = Label.new()
	title.text = "마지막 깃발로 돌아갈까요?"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 26)
	title.add_theme_color_override("font_color", NAVY)
	box.add_child(title)
	var note: Label = Label.new()
	note.text = "그린 그래프는 그대로 남습니다."
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 17)
	note.add_theme_color_override("font_color", NAVY)
	box.add_child(note)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(row)
	back_confirm = _menu_button(row, "돌아가기  Backspace", confirm_back)
	back_confirm.custom_minimum_size = Vector2(220, 52)
	back_confirm.theme_type_variation = &"CoralButton"
	var cancel: Button = _menu_button(row, "취소  ESC", close_back_dialog)
	cancel.custom_minimum_size = Vector2(160, 52)
	back_dialog.hide()


func open_back_dialog() -> void:
	if cleared:
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	back_dialog.show()


func close_back_dialog() -> void:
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
	var style: StyleBoxFlat = _note_style(CORAL)
	style.set_border_width_all(3)
	style.content_margin_left = 40
	style.content_margin_right = 40
	style.content_margin_top = 20
	style.content_margin_bottom = 24
	clear_panel.add_theme_stylebox_override("panel", style)
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "Box"
	box.add_theme_constant_override("separation", 8)
	clear_panel.add_child(box)
	var title: Label = Label.new()
	title.name = "Title"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 40)
	title.add_theme_color_override("font_color", NAVY)
	box.add_child(title)
	var note: Label = Label.new()
	note.text = "잠시 후 스테이지 선택으로 돌아갑니다"
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.add_theme_font_size_override("font_size", 18)
	note.add_theme_color_override("font_color", NAVY)
	box.add_child(note)
	clear_panel.hide()
	add_child(clear_panel)
