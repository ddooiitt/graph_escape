extends Node2D
## Presentation only (puzzle EDIT): marching dashed lines on both sides of the
## selected Graph, so the selection is visible on the map (user request 2026-10-10).
## Child of the selected GraphPlatform; reads its visible Line2D segments.

const DASH: float = 10.0
const GAP: float = 7.0
const SPEED: float = 28.0 # Pixels per second along the curve.
const COLOR: Color = Color("21384f")

var offset_pixels: float = 9.0
var phase: float = 0.0


func _process(delta: float) -> void:
	phase = fposmod(phase + SPEED * delta, DASH + GAP)
	queue_redraw()


func _draw() -> void:
	var graph: Node = get_parent()
	if graph == null:
		return
	for child: Node in graph.get_children():
		var line: Line2D = child as Line2D
		if line == null or not line.visible or line.points.size() < 2:
			continue
		for side: float in [-1.0, 1.0]:
			_draw_dashes(_offset_points(line.points, side * offset_pixels), side)


## Each point moved along the local normal (average of its two neighbours).
func _offset_points(points: PackedVector2Array, distance: float) -> PackedVector2Array:
	var result: PackedVector2Array = PackedVector2Array()
	for index: int in range(points.size()):
		var before: Vector2 = points[maxi(index - 1, 0)]
		var after: Vector2 = points[mini(index + 1, points.size() - 1)]
		var tangent: Vector2 = (after - before).normalized()
		result.append(points[index] + Vector2(-tangent.y, tangent.x) * distance)
	return result


## Dashes walk forward on one side and backward on the other: a moving border.
func _draw_dashes(points: PackedVector2Array, side: float) -> void:
	var period: float = DASH + GAP
	var travelled: float = phase if side > 0.0 else period - phase
	for index: int in range(points.size() - 1):
		var start: Vector2 = points[index]
		var end: Vector2 = points[index + 1]
		var length: float = start.distance_to(end)
		var at: float = 0.0
		while at < length:
			var cycle: float = fposmod(travelled + at, period)
			var step: float = minf(length - at, (DASH - cycle) if cycle < DASH else (period - cycle))
			if cycle < DASH:
				draw_line(start.lerp(end, at / length), start.lerp(end, (at + step) / length), COLOR, 2.0, true)
			at += maxf(step, 0.01)
		travelled += length
