extends "res://scripts/moving_hazard.gd"
## Co-op hazard (static when travel_distance is 0). Death is decided only by the
## Host Stage from this real Area2D contact; it triggers the joint reset.

const BASE: Color = Color("#5b3820")
const SPIKE: Color = Color("#e0604f")
@export var hazard_size: Vector2 = Vector2(90, 24)
var stage: Node

func _ready() -> void:
	start_position = position
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_coop_body_entered)
	_apply_hitbox_grace.call_deferred() # T1-A: hits 5 px inside the drawn strip.
	_find_sockets.call_deferred() # Siblings and the grid are all in by then.
	queue_redraw()

func _on_body_entered(_body: Node2D) -> void:
	pass # SP die() lifecycle is not used in Co-op.

func _on_coop_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("hazard_contact", self, body)

const SPIKE_COLUMN: Texture2D = preload("res://assets/sprites/world/spike_column.png")
const SOCKET: Texture2D = preload("res://assets/sprites/world/column_socket.png")
const PLATE: Color = Color("#21384f")
# T2-A5 (user 2026-10-20: the red sawtooth walls floated): an upright wall is the
# single puzzle's spike column, sunk into a socket at an end that meets the map
# edge or another still hazard. Look only; the hit area is hazard_size as before.
var socket_ends: Array[float] = [] # -1.0 / 1.0: which local x end has a socket.


func _is_column() -> bool:
	return absf(sin(rotation)) > 0.5 and hazard_size.x > hazard_size.y * 2.0


## Ends of a still upright wall that touch the grid edge or another still hazard.
func _find_sockets() -> void:
	socket_ends.clear()
	var world: Node = get_parent()
	if world == null or not is_zero_approx(travel_distance) or not _is_column():
		return
	var grid: Node = world.get_node_or_null("CoordinateGrid")
	var grid_data: Resource = grid.get("data") as Resource if grid != null else null
	var edges: Rect2 = Rect2()
	if grid_data != null:
		var origin: Vector2 = grid_data.get("graph_origin")
		var unit: float = float(grid_data.get("pixels_per_unit"))
		edges = Rect2(origin.x + float(grid_data.get("graph_x_min")) * unit, origin.y - float(grid_data.get("graph_y_max")) * unit,
			(float(grid_data.get("graph_x_max")) - float(grid_data.get("graph_x_min"))) * unit,
			(float(grid_data.get("graph_y_max")) - float(grid_data.get("graph_y_min"))) * unit)
	for side: float in [-1.0, 1.0]:
		var end: Vector2 = position + Vector2(side * hazard_size.x * 0.5, 0).rotated(rotation)
		var touches: bool = edges.has_area() and (absf(end.y - edges.position.y) <= 4.0 or absf(end.y - edges.end.y) <= 4.0)
		for other: Node in world.get_children():
			if touches:
				break
			if other == self or other.get_script() != get_script() or not is_zero_approx(float(other.get("travel_distance"))):
				continue
			var other_node: Node2D = other as Node2D
			var other_size: Vector2 = other.get("hazard_size")
			var footprint: Vector2 = Vector2(other_size.x, 0).rotated(other_node.rotation).abs() + Vector2(0, other_size.y).rotated(other_node.rotation).abs()
			touches = Rect2(other_node.position - footprint * 0.5, footprint).grow(4.0).has_point(end)
		if touches:
			socket_ends.append(side)
	_solid_sockets()
	queue_redraw()


## T3-F4 (user 2026-10-22): each socket is a solid, safe block (stand on it,
## bump a head on it); the hit area keeps only the column between. Built the
## same on both peers from the scene data (no packet).
func _solid_sockets() -> void:
	var shape_node: CollisionShape2D = get_node_or_null("Shape") as CollisionShape2D
	if socket_ends.is_empty() or shape_node == null or shape_node.shape is not RectangleShape2D:
		return
	var thickness: float = hazard_size.y
	var depth: float = thickness * 0.7 # The 16 x 8 socket drawn at thickness * 1.4 / 16 a pixel.
	var box: RectangleShape2D = shape_node.shape.duplicate() as RectangleShape2D
	for side: float in socket_ends:
		var block: StaticBody2D = StaticBody2D.new()
		block.name = "%sSocket%s" % [name, "A" if side < 0.0 else "B"]
		block.position = position + Vector2(side * (hazard_size.x * 0.5 - depth * 0.5), 0).rotated(rotation)
		block.rotation = rotation
		var solid: CollisionShape2D = CollisionShape2D.new()
		solid.name = "CollisionShape2D"
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(depth, thickness * 1.4)
		solid.shape = rect
		block.add_child(solid)
		get_parent().add_child(block)
		box.size.x = maxf(box.size.x - depth, 1.0)
		shape_node.position.x -= side * depth * 0.5
	shape_node.shape = box


func _draw() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if _is_column():
		_draw_column()
		return
	# Pixel spikes (UI-6): the single puzzle spike tile, repeated along the strip.
	var half: Vector2 = hazard_size * 0.5
	var spikes: Texture2D = load("res://assets/sprites/world/spikes.png") as Texture2D
	var tile: float = hazard_size.y
	var side: float = float(spikes.get_height()) # Square picture of any size (R4-13A: 32 px).
	var x: float = -half.x
	while x < half.x - 0.5:
		var w: float = minf(tile, half.x - x)
		draw_texture_rect_region(spikes, Rect2(Vector2(x, -half.y), Vector2(w, tile)), Rect2(0, 0, side * w / tile, side))
		x += tile
	# Metal plate under the teeth (T2-A5), like the single puzzle's grounded spikes.
	var plate: float = maxf(2.0, hazard_size.y / 6.0)
	draw_rect(Rect2(-half.x, half.y - plate, hazard_size.x, plate), PLATE)
	draw_line(Vector2(-half.x, half.y - plate), Vector2(half.x, half.y - plate), SPIKE.lightened(0.25), 1.0)


## The spike column picture along the wall's length (local x), the whole picture
## repeated; then a socket at each touching end, its wide base at the very end.
func _draw_column() -> void:
	var thickness: float = hazard_size.y
	var pixel: float = thickness / float(SPIKE_COLUMN.get_width())
	draw_set_transform(Vector2.ZERO, -PI * 0.5, Vector2.ONE * pixel) # Picture y along local x.
	var half_width: float = SPIKE_COLUMN.get_width() * 0.5
	var height: float = float(SPIKE_COLUMN.get_height())
	var length: float = hazard_size.x / pixel
	var y: float = -length * 0.5
	while y < length * 0.5 - 0.01:
		var piece: float = minf(height, length * 0.5 - y)
		draw_texture_rect_region(SPIKE_COLUMN, Rect2(-half_width, y, half_width * 2.0, piece), Rect2(0, 0, half_width * 2.0, piece))
		y += piece
	var socket_pixel: float = thickness * 1.4 / float(SOCKET.get_width()) # A bit wider than the column.
	for side: float in socket_ends:
		# The picture's base (its +y) toward this end: -90 degrees for +x, +90 for -x.
		draw_set_transform(Vector2(side * hazard_size.x * 0.5, 0), -PI * 0.5 * side, Vector2.ONE * socket_pixel)
		draw_texture(SOCKET, Vector2(-SOCKET.get_width() * 0.5, -SOCKET.get_height()))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# Shared clock (user request 2026-10-18, Codex audit A01): the position comes
# from the seconds since the attempt started. The Host sends its clock in the
# snapshot and the Client eases toward it, so both screens agree.
var clock: float = 0.0


func _physics_process(delta: float) -> void:
	if not gameplay_enabled:
		return
	clock += delta
	_apply_clock()


func _apply_clock() -> void:
	elapsed = clock
	if is_zero_approx(travel_distance):
		return
	var distance: float = pingpong(clock * move_speed, absf(travel_distance)) * signf(travel_distance)
	position = start_position + (Vector2.RIGHT if movement_axis == 0 else Vector2.DOWN) * distance


## Client: the Host's clock (a big gap jumps, a small one eases in).
func sync_time(host_clock: float) -> void:
	clock = host_clock if absf(host_clock - clock) > 0.25 else lerpf(clock, host_clock, 0.2)
	_apply_clock()


func reset_for_attempt() -> void:
	clock = 0.0
	super.reset_for_attempt()
