extends "res://scripts/stage_map_preview.gd"
## Detached snapshot of the actual Co-op scene; no gameplay callbacks run.

func _ready() -> void:
	var stage: Control = load("res://scenes/coop_stage_1.tscn").instantiate() as Control
	var world: Node2D = stage.get_node("WorldView/Viewport/World") as Node2D
	data = world.get_node("CoordinateGrid").get("data") as StageData
	bounds = data.get_grid_bounds()
	shapes.clear()
	_snapshot(world, Transform2D.IDENTITY)
	stage.free()
	resized.connect(queue_redraw)
	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("f4efe3"))
	if data == null or not bounds.has_area():
		return
	var factor: float = minf((size.x - 20) / bounds.size.x, (size.y - 20) / bounds.size.y)
	var offset: Vector2 = (size - bounds.size * factor) * 0.5
	var rect: Rect2 = Rect2(offset, bounds.size * factor)
	draw_rect(rect, Color("21384f"), false, 1.0)
	var origin: Vector2 = offset + (data.graph_origin - bounds.position) * factor
	var lines: PackedVector2Array = _preview_grid_lines(rect, origin)
	for index: int in range(0, lines.size(), 2):
		draw_line(lines[index], lines[index + 1], Color("ddd6c8"))
	for shape: Dictionary in shapes:
		var at: Vector2 = offset + ((shape["position"] as Vector2) - bounds.position) * factor
		_draw_entity(shape["kind"], at, (shape["size"] as Vector2) * factor, shape["color"], shape["circle"])
