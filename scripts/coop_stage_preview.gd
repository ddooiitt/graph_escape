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
	var origin: Vector2 = offset + (data.graph_origin - bounds.position) * factor
	var lines: PackedVector2Array = _preview_grid_lines(rect, origin)
	for index: int in range(0, lines.size(), 2):
		draw_line(lines[index], lines[index + 1], Color("ddd6c8"))
	for shape: Dictionary in shapes:
		var at: Vector2 = offset + ((shape["position"] as Vector2) - bounds.position) * factor
		_draw_entity(shape["kind"], at, (shape["size"] as Vector2) * factor, shape["color"], shape["circle"])
	draw_rect(rect, Color("ddd6c8"), false, 3.0) # Map frame (UI redesign 2026-10-17, S15).


## Pixel pictures (UI-6): the same coins, doors, spikes and items as the World.
const ART_DIR: String = "res://assets/sprites/world/"
var _owner_art: Dictionary = {}


func _texture(picture: String) -> Texture2D:
	if not _owner_art.has(picture):
		_owner_art[picture] = load(ART_DIR + picture + ".png")
	return _owner_art[picture]


func _owner_of(color: Color) -> int:
	var p1: Color = PALETTE.owner_color(1)
	var p2: Color = PALETTE.owner_color(2)
	var d1: float = Vector3(color.r - p1.r, color.g - p1.g, color.b - p1.b).length()
	var d2: float = Vector3(color.r - p2.r, color.g - p2.g, color.b - p2.b).length()
	return 1 if d1 <= d2 else 2


func _draw_entity(kind: String, at: Vector2, extent: Vector2, color: Color, circle: bool) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	match kind:
		"coin":
			var side: float = maxf(16.0, extent.x * 1.3)
			draw_texture_rect(_texture("coin_p%d" % _owner_of(color)), Rect2(at - Vector2(side, side) * 0.5, Vector2(side, side)), false)
		"exit":
			var width: float = maxf(14.0, extent.x * 1.1)
			var size: Vector2 = Vector2(width, width * 1.5)
			draw_texture_rect(_texture("door_p%d" % _owner_of(color)), Rect2(at - size * 0.5, size), false)
		_:
			super._draw_entity(kind, at, extent, color, circle)
