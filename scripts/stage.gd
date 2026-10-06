class_name EscapeStage
extends Node2D

@export var data: StageData

const SHARED_ENTITY_VISUAL: GDScript = preload("res://scripts/stage_13_entity_visual.gd")
const COIN_SCRIPT: GDScript = preload("res://scripts/coin.gd")
const EXIT_SCRIPT: GDScript = preload("res://scripts/exit.gd")
const HAZARD_SCRIPT: GDScript = preload("res://scripts/hazard.gd")
const MOVING_HAZARD_SCRIPT: GDScript = preload("res://scripts/moving_hazard.gd")
const ORBIT_HAZARD_SCRIPT: GDScript = preload("res://scripts/orbit_hazard.gd")
const ITEM_SCRIPT: GDScript = preload("res://scripts/math_item.gd")

# Presentation only: PLAY hides the coordinate grid/axes/numbers; EDIT shows them.
var show_coordinate_grid: bool = true
var shared_player_polygon: Polygon2D
var shared_player_tint: Color


func _ready() -> void:
	# Stage 13 has its own placement script; the other stages share these visual-only attachments.
	var main: Node = get_parent().get_parent()
	if main != null and main.has_node("Player/Polygon2D"):
		shared_player_polygon = main.get_node("Player/Polygon2D") as Polygon2D
		shared_player_tint = shared_player_polygon.self_modulate
		_attach_shared_visual(shared_player_polygon, &"player")
	for child: Node in get_children():
		if child.name == "Coins":
			for coin: Node in child.get_children():
				if coin.get_script() == COIN_SCRIPT:
					_attach_shared_visual(coin as Node2D, &"coin", Vector2(20, 20))
		elif child is StaticBody2D:
			var shape_node: CollisionShape2D = child.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if shape_node != null and shape_node.shape is RectangleShape2D:
				_attach_shared_visual(child as Node2D, &"ground", (shape_node.shape as RectangleShape2D).size)
		elif child.get_script() == EXIT_SCRIPT:
			_attach_shared_visual(child as Node2D, &"exit", Vector2(30, 60))
		elif child.get_script() == HAZARD_SCRIPT:
			_attach_shared_visual(child as Node2D, &"hazard", Vector2(120, 30))
		elif child.get_script() in [MOVING_HAZARD_SCRIPT, ORBIT_HAZARD_SCRIPT]:
			_attach_shared_visual(child as Node2D, &"moving_hazard", Vector2(38, 38))
		elif child.get_script() == ITEM_SCRIPT:
			_attach_shared_visual(child as Node2D, child.get("item_id") as StringName, Vector2(36, 36))


func _attach_shared_visual(parent: Node2D, kind: StringName, extent: Vector2 = Vector2(30, 30)) -> void:
	var visual: Node2D = SHARED_ENTITY_VISUAL.new() as Node2D
	visual.name = "WorldVisual"
	visual.set("kind", kind)
	visual.set("extent", extent)
	visual.set("visual_orientation_degrees", int(parent.get_meta("visual_orientation_degrees", 0)))
	if kind == &"hazard" and not is_zero_approx(parent.scale.x) and not is_zero_approx(parent.scale.y):
		visual.scale = Vector2(1.0 / parent.scale.x, 1.0 / parent.scale.y)
		visual.set("extent", extent * parent.scale)
	parent.self_modulate = Color(1, 1, 1, 0)
	for child: Node in parent.get_children():
		if child is Polygon2D:
			(child as Polygon2D).self_modulate = Color(1, 1, 1, 0)
	parent.add_child(visual)


func _exit_tree() -> void:
	if not is_instance_valid(shared_player_polygon):
		return
	shared_player_polygon.self_modulate = shared_player_tint
	var visual: Node = shared_player_polygon.get_node_or_null("WorldVisual")
	if visual != null:
		shared_player_polygon.remove_child(visual)
		visual.queue_free()


func get_coin_total() -> int:
	var total: int = 0
	for coin: Node in get_tree().get_nodes_in_group("coins"):
		if is_ancestor_of(coin):
			total += int(coin.get("value"))
	return total


func set_gameplay_enabled(enabled: bool) -> void:
	for hazard: Node in get_tree().get_nodes_in_group("moving_hazards"):
		if is_ancestor_of(hazard):
			hazard.call("set_gameplay_enabled", enabled)


# Coordinate space matches the Co-op World palette (coop_palette.gd).
const GRID_COLOR: Color = Color("#ddd6c8")
const AXIS_COLOR: Color = Color("#8c928f")
const COORDINATE_TEXT: Color = Color("#4d5654")


func _draw() -> void:
	if data == null or not show_coordinate_grid:
		return
	var origin: Vector2 = data.graph_origin
	var unit: float = data.pixels_per_unit
	if unit <= 0.0:
		return
	var font: Font = ThemeDB.fallback_font
	var minimum_x_index: int = floori(data.graph_x_min)
	var maximum_x_index: int = ceili(data.graph_x_max)
	var bounds: Rect2 = data.get_grid_bounds()
	var map_left: float = bounds.position.x
	var map_right: float = bounds.end.x
	var map_top: float = bounds.position.y
	var map_bottom: float = bounds.end.y
	for x_index: int in range(minimum_x_index, maximum_x_index + 1):
		var screen_x: float = origin.x + float(x_index) * unit
		if screen_x < map_left or screen_x > map_right:
			continue
		draw_line(Vector2(screen_x, map_top), Vector2(screen_x, map_bottom), GRID_COLOR, 1.0)
		draw_string(font, Vector2(screen_x - 4.0, map_bottom - 10.0), str(x_index), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, COORDINATE_TEXT)
	var minimum_y_index: int = floori(data.graph_y_min)
	var maximum_y_index: int = ceili(data.graph_y_max)
	for y_index: int in range(minimum_y_index, maximum_y_index + 1):
		var screen_y: float = origin.y - float(y_index) * unit
		if screen_y < map_top or screen_y > map_bottom:
			continue
		draw_line(Vector2(map_left, screen_y), Vector2(map_right, screen_y), GRID_COLOR, 1.0)
		draw_string(font, Vector2(map_left - 18.0, screen_y + 4.0), str(y_index), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, COORDINATE_TEXT)
	if origin.y >= map_top and origin.y <= map_bottom:
		draw_line(Vector2(map_left, origin.y), Vector2(map_right, origin.y), AXIS_COLOR, 2.0)
	if origin.x >= map_left and origin.x <= map_right:
		draw_line(Vector2(origin.x, map_top), Vector2(origin.x, map_bottom), AXIS_COLOR, 2.0)
