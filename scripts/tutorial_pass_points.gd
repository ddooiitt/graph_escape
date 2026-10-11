extends Node2D
## Tutorial pass points (T2, 2026-10-11), drawn on the Stage: a Coral ring until
## a Graph passes within ±0.25 units, then filled green with a check. Display
## only; the editor decides the states. Puzzle hint 3 reuses it: with `labels`
## each ring takes its Graph's letter and colour (user request 2026-10-11).

const OPEN: Color = Color("e2725b")
const DONE: Color = Color("2f9e5b")
const RADIUS: float = 11.0

var points: PackedVector2Array = PackedVector2Array() # Stage coordinates.
var passed: Array[bool] = []
var labels: PackedStringArray = PackedStringArray() # Empty, or one letter per point.
var colors: Array[Color] = [] # Ring colour per point when labelled.


func set_states(states: Array[bool]) -> void:
	if states == passed:
		return
	passed = states.duplicate()
	queue_redraw()


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	for index: int in range(points.size()):
		var at: Vector2 = points[index]
		var done: bool = index < passed.size() and passed[index]
		var letter: String = labels[index] if index < labels.size() else ""
		var ring: Color = colors[index] if not letter.is_empty() and index < colors.size() else OPEN
		var radius: float = RADIUS + (3.0 if not letter.is_empty() else 0.0)
		if done:
			draw_circle(at, radius, DONE)
		else:
			draw_circle(at, radius, Color(1.0, 0.953, 0.875, 0.9))
			draw_arc(at, radius, 0.0, TAU, 32, ring, 3.0, true)
		if not letter.is_empty():
			var size: Vector2 = font.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
			draw_string(font, at + Vector2(-size.x * 0.5, size.y * 0.32), letter, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color.WHITE if done else ring.darkened(0.25))
		elif done:
			draw_polyline(PackedVector2Array([at + Vector2(-5, 0), at + Vector2(-1, 4), at + Vector2(6, -4)]), Color.WHITE, 2.5, true)
		else:
			draw_circle(at, 3.0, OPEN)
