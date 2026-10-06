extends "res://scripts/stage_map_preview.gd"
## Detached snapshot of the actual Co-op scene; no gameplay callbacks run.

const RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")
const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")

var stage_number: int = 0

func _ready() -> void:
	resized.connect(queue_redraw)
	if stage_number == 0:
		load_stage(1)


## Snapshot the selected Co-op Stage Scene (detached; no gameplay callbacks).
func load_stage(stage: int) -> void:
	if stage == stage_number or not RULES.valid_stage(stage):
		return
	stage_number = stage
	var scene: Control = load(RULES.stage_path(stage)).instantiate() as Control
	var world: Node2D = scene.get_node("WorldView/Viewport/World") as Node2D
	data = world.get_node("CoordinateGrid").get("data") as StageData
	bounds = data.get_grid_bounds()
	shapes.clear()
	_snapshot(world, Transform2D.IDENTITY)
	scene.free()
	queue_redraw()


func count_kind(kinds: Array[String]) -> int:
	var count: int = 0
	for shape: Dictionary in shapes:
		if String(shape["kind"]) in kinds:
			count += 1
	return count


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
	# Fixed Stage 1 edit ownership from the same rules the EDIT screen enforces.
	var font: Font = get_theme_default_font()
	for slot: int in [2, 1]:
		var left: float = origin.x + RULES.minimum(slot) * data.pixels_per_unit * factor
		var right: float = origin.x + RULES.maximum(slot) * data.pixels_per_unit * factor
		var band: Rect2 = Rect2(Vector2(left, rect.position.y), Vector2(right - left, rect.size.y)).intersection(rect)
		var tint: Color = PALETTE.owner_color(slot)
		tint.a = 0.10
		draw_rect(band, tint)
		var caption: String = "P%d 편집  x %d ~ %d" % [slot, int(RULES.minimum(slot)), int(RULES.maximum(slot))]
		draw_string(font, band.position + Vector2(8, 20), caption, HORIZONTAL_ALIGNMENT_LEFT, band.size.x - 16, 14, Color("21384f"))
	var split: float = origin.x + RULES.maximum(2) * data.pixels_per_unit * factor
	draw_dashed_line(Vector2(split, rect.position.y), Vector2(split, rect.end.y), Color("8c928f"), 1.0, 6.0)
	for shape: Dictionary in shapes:
		var at: Vector2 = offset + ((shape["position"] as Vector2) - bounds.position) * factor
		_draw_entity(shape["kind"], at, (shape["size"] as Vector2) * factor, shape["color"], shape["circle"])
