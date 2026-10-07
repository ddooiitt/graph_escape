extends Control
## Multiplayer Adventure zone. B1: the placeholder 1-1 (flat floor, side walls,
## one shared start) entered straight into PLAY without an EDIT phase.
## Movement reuses the Co-op Host-authority / prediction / interpolation loop.

const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const PLAYER: PackedScene = preload("res://scenes/coop_player.tscn")
const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
@export var zone_id: String = "1-1"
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
	view = SubViewportContainer.new()
	view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	view.stretch = true
	view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(view)
	var viewport: SubViewport = SubViewport.new()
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
	var hint: Label = Label.new()
	hint.text = "←/→ 이동 · Space/↑ 점프 · ESC 메뉴"
	hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint.offset_top = -40
	hint.offset_bottom = -14
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.add_theme_font_size_override("font_size", 15)
	hint.add_theme_color_override("font_color", Color(0.13, 0.22, 0.31, 0.6))
	add_child(hint)
	set_participants("", "")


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


func present_phase(value: String) -> void:
	if value == "play":
		_spawn_players()
	else:
		menu.hide()
		_clear_players()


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
		player.position = spawn_position # U04: both start at the same spot.
		world.add_child(player)
		players[slot] = player
		player.call("set_display_name", display_names.get(slot, ""))
		player.call("apply_shared_gravity", Vector2.DOWN)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 12.0
	camera.position = players[owner_slot].position
	camera.reset_smoothing()
	transport.physics_trace("adventure_spawn", {"zone": zone_id, "position": str(spawn_position)})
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
	var axis: float = Input.get_axis("move_left", "move_right")
	var jump: bool = Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_up")
	if menu.visible:
		axis = 0.0 # Keys belong to the menu; the body still runs physics.
		jump = false
	if transport.role == "client":
		players[2].call("reconcile", transport)
		if transport.submit_player_input(axis, jump) == OK:
			players[2].call("simulate", delta, axis, jump)
		return
	var intent: Dictionary = transport.take_client_input()
	players[1].call("simulate", delta, axis, jump)
	players[2].call("simulate", delta, intent["axis"], intent["jump"])
	transport.publish_players([players[1].call("physical_state", transport.player_tick + 1), players[2].call("physical_state", transport.last_input_sequence)])


func _process(_delta: float) -> void:
	if players.has(owner_slot):
		# Presentation only: never writes body/World position or velocity.
		camera.position = players[owner_slot].position
	_separate_name_tags()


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
	if event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		if menu.visible:
			_close_menu()
		else:
			menu.show()
			menu_resume.grab_focus()
