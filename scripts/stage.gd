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
	for x_index: int in range(int(data.graph_x_min), int(data.graph_x_max) + 1):
		var screen_x: float = origin.x + float(x_index) * unit
		draw_line(Vector2(screen_x, 130.0), Vector2(screen_x, 645.0), Color(0.16, 0.19, 0.24), 1.0)
		draw_string(font, Vector2(screen_x - 4.0, 635.0), str(x_index), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.55, 0.61, 0.68))
	for y_index: int in range(-1, 9):
		var screen_y: float = origin.y - float(y_index) * unit
		draw_line(Vector2(120.0, screen_y), Vector2(1120.0, screen_y), Color(0.16, 0.19, 0.24), 1.0)
		draw_string(font, Vector2(102.0, screen_y + 4.0), str(y_index), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 12, Color(0.55, 0.61, 0.68))
	draw_line(Vector2(120.0, origin.y), Vector2(1120.0, origin.y), Color(0.35, 0.41, 0.48), 2.0)
