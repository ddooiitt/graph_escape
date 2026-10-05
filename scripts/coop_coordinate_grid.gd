extends Node2D

const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
@export var data: StageData

# Reuse StageData's World bounds without the Single Player stage lifecycle.
func _draw() -> void:
	if data == null or data.pixels_per_unit <= 0.0:
		return
	var origin: Vector2 = data.graph_origin
	var unit: float = data.pixels_per_unit
	var bounds: Rect2 = data.get_grid_bounds()
	var font: Font = ThemeDB.fallback_font
	for x_index: int in range(floori(data.graph_x_min), ceili(data.graph_x_max) + 1):
		var x: float = origin.x + float(x_index) * unit
		if x < bounds.position.x or x > bounds.end.x:
			continue
		draw_line(Vector2(x, bounds.position.y), Vector2(x, bounds.end.y), PALETTE.GRID, 1.0)
		var number: String = str(x_index)
		var text_x: float = x + 3.0 if x < bounds.end.x else x - font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16).x - 3.0
		draw_string(font, Vector2(text_x, bounds.end.y - 10.0), number, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, PALETTE.TEXT)
	for y_index: int in range(floori(data.graph_y_min), ceili(data.graph_y_max) + 1):
		var y: float = origin.y - float(y_index) * unit
		if y < bounds.position.y or y > bounds.end.y:
			continue
		draw_line(Vector2(bounds.position.x, y), Vector2(bounds.end.x, y), PALETTE.GRID, 1.0)
		draw_string(font, Vector2(bounds.position.x + 5.0, clampf(y + 4.0, bounds.position.y + 16.0, bounds.end.y - 28.0)), str(y_index), HORIZONTAL_ALIGNMENT_LEFT, -1.0, 16, PALETTE.TEXT)
	if origin.y >= bounds.position.y and origin.y <= bounds.end.y:
		draw_line(Vector2(bounds.position.x, origin.y), Vector2(bounds.end.x, origin.y), PALETTE.AXIS, 2.0)
	if origin.x >= bounds.position.x and origin.x <= bounds.end.x:
		draw_line(Vector2(origin.x, bounds.position.y), Vector2(origin.x, bounds.end.y), PALETTE.AXIS, 2.0)
