class_name EscapeStage
extends Node2D

@export var data: StageData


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


func _draw() -> void:
	if data == null:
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
		draw_line(Vector2(screen_x, map_top), Vector2(screen_x, map_bottom), Color(0.16, 0.19, 0.24), 1.0)
		draw_string(font, Vector2(screen_x - 4.0, map_bottom - 10.0), str(x_index), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.55, 0.61, 0.68))
	var minimum_y_index: int = floori(data.graph_y_min)
	var maximum_y_index: int = ceili(data.graph_y_max)
	for y_index: int in range(minimum_y_index, maximum_y_index + 1):
		var screen_y: float = origin.y - float(y_index) * unit
		if screen_y < map_top or screen_y > map_bottom:
			continue
		draw_line(Vector2(map_left, screen_y), Vector2(map_right, screen_y), Color(0.16, 0.19, 0.24), 1.0)
		draw_string(font, Vector2(map_left - 18.0, screen_y + 4.0), str(y_index), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.55, 0.61, 0.68))
	if origin.y >= map_top and origin.y <= map_bottom:
		draw_line(Vector2(map_left, origin.y), Vector2(map_right, origin.y), Color(0.35, 0.41, 0.48), 2.0)
	if origin.x >= map_left and origin.x <= map_right:
		draw_line(Vector2(origin.x, map_top), Vector2(origin.x, map_bottom), Color(0.35, 0.41, 0.48), 2.0)
