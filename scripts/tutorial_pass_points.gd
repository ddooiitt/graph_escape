extends Node2D
## Tutorial pass points (T2, 2026-10-11), drawn on the Stage: a Coral ring until
## a Graph passes within ±0.25 units, then filled green with a check. Display
## only; the editor decides the states.

const OPEN: Color = Color("e2725b")
const DONE: Color = Color("2f9e5b")
const RADIUS: float = 11.0

var points: PackedVector2Array = PackedVector2Array() # Stage coordinates.
var passed: Array[bool] = []


func set_states(states: Array[bool]) -> void:
	if states == passed:
		return
	passed = states.duplicate()
	queue_redraw()


func _draw() -> void:
	for index: int in range(points.size()):
		var at: Vector2 = points[index]
		var done: bool = index < passed.size() and passed[index]
		if done:
			draw_circle(at, RADIUS, DONE)
			draw_polyline(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-1, 4), at + Vector2(6, -4)]), Color.WHITE, 2.5, true)
		else:
			draw_circle(at, RADIUS, Color(1.0, 0.953, 0.875, 0.9))
			draw_arc(at, RADIUS, 0.0, TAU, 32, OPEN, 3.0, true)
			draw_circle(at, 3.0, OPEN)
