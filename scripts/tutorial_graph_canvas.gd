extends Control
## Tutorial free graph canvas (T1, 2026-10-11): a Desmos-like view in the game's
## warm style. Wheel zooms around the pointer, dragging pans, and the pointer
## shows the nearest curve's coordinates. Drawing only — no collision.

signal view_changed

const BACKGROUND: Color = Color("f4efe3")
const GRID_MINOR: Color = Color("e6dfd0")
const GRID_MAJOR: Color = Color("d4cbb8")
const AXIS: Color = Color("21384f")
const LABEL: Color = Color("5b6b78")
const DEFAULT_UNIT: float = 50.0 # Pixels per unit at the start view.
const MIN_UNIT: float = 2.0
const MAX_UNIT: float = 4000.0
const ZOOM_STEP: float = 1.15
const SAMPLE_PX: float = 2.0 # One sample every 2 screen pixels.
const HOVER_REACH: float = 14.0 # Pixels from a curve that still count as "on" it.

var center: Vector2 = Vector2.ZERO # Math coordinate at the canvas center.
var unit: float = DEFAULT_UNIT
## Each entry: {"formula": MathFormula, "color": Color, "visible": bool, "name": String}.
var curves: Array[Dictionary] = []
var _dragging: bool = false
var _drag_from: Vector2 = Vector2.ZERO
var _drag_center: Vector2 = Vector2.ZERO
var _pointer: Vector2 = Vector2(-1, -1)


func _ready() -> void:
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_DRAG
	mouse_exited.connect(func() -> void:
		_pointer = Vector2(-1, -1)
		queue_redraw())


func reset_view() -> void:
	center = Vector2.ZERO
	unit = DEFAULT_UNIT
	queue_redraw()
	view_changed.emit()


func set_curves(entries: Array[Dictionary]) -> void:
	curves = entries
	queue_redraw()


func math_to_screen(point: Vector2) -> Vector2:
	return size * 0.5 + Vector2(point.x - center.x, center.y - point.y) * unit


func screen_to_math(point: Vector2) -> Vector2:
	var offset: Vector2 = (point - size * 0.5) / unit
	return Vector2(center.x + offset.x, center.y - offset.y)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		var button: InputEventMouseButton = event as InputEventMouseButton
		if button.pressed and button.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_zoom_at(button.position, ZOOM_STEP if button.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / ZOOM_STEP)
			accept_event()
		elif button.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_MIDDLE]:
			_dragging = button.pressed
			_drag_from = button.position
			_drag_center = center
			accept_event()
	elif event is InputEventMouseMotion:
		_pointer = (event as InputEventMouseMotion).position
		if _dragging:
			var moved: Vector2 = (_pointer - _drag_from) / unit
			center = _drag_center + Vector2(-moved.x, moved.y)
			view_changed.emit()
		queue_redraw()


## The math point under the pointer stays under it while the scale changes.
func _zoom_at(at: Vector2, factor: float) -> void:
	var before: Vector2 = screen_to_math(at)
	unit = clampf(unit * factor, MIN_UNIT, MAX_UNIT)
	var after: Vector2 = screen_to_math(at)
	center += before - after
	queue_redraw()
	view_changed.emit()


## Grid spacing in units: 1, 2 or 5 × 10^k, about `target_px` apart on screen.
static func nice_step(unit_px: float, target_px: float = 80.0) -> float:
	var raw: float = target_px / unit_px
	var power: float = pow(10.0, floorf(log(raw) / log(10.0)))
	for factor: float in [1.0, 2.0, 5.0, 10.0]:
		if power * factor >= raw:
			return power * factor
	return power * 10.0


static func format_number(value: float) -> String:
	if is_zero_approx(value):
		return "0"
	if absf(value) >= 10000.0 or absf(value) < 0.001:
		return "%.1e" % value
	var text: String = ("%.4f" % value).rstrip("0").rstrip(".")
	return text


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), BACKGROUND)
	var top_left: Vector2 = screen_to_math(Vector2.ZERO)
	var bottom_right: Vector2 = screen_to_math(size)
	var step: float = nice_step(unit)
	_draw_grid(step / 5.0, GRID_MINOR, top_left, bottom_right)
	_draw_grid(step, GRID_MAJOR, top_left, bottom_right)
	var origin: Vector2 = math_to_screen(Vector2.ZERO)
	draw_line(Vector2(0, origin.y), Vector2(size.x, origin.y), AXIS, 2.0)
	draw_line(Vector2(origin.x, 0), Vector2(origin.x, size.y), AXIS, 2.0)
	_draw_labels(step, top_left, bottom_right, origin)
	for curve: Dictionary in curves:
		if bool(curve.get("visible", true)) and curve.get("formula") != null:
			_draw_curve(curve["formula"] as MathFormula, curve["color"] as Color, top_left.x, bottom_right.x)
	_draw_hover()


func _draw_grid(step: float, color: Color, top_left: Vector2, bottom_right: Vector2) -> void:
	if step * unit < 6.0:
		return # Too dense to read.
	var x: float = ceilf(top_left.x / step) * step
	while x <= bottom_right.x:
		var sx: float = math_to_screen(Vector2(x, 0)).x
		draw_line(Vector2(sx, 0), Vector2(sx, size.y), color, 1.0)
		x += step
	var y: float = ceilf(bottom_right.y / step) * step
	while y <= top_left.y:
		var sy: float = math_to_screen(Vector2(0, y)).y
		draw_line(Vector2(0, sy), Vector2(size.x, sy), color, 1.0)
		y += step


## Numbers along the axes; kept inside the canvas when an axis is off screen.
func _draw_labels(step: float, top_left: Vector2, bottom_right: Vector2, origin: Vector2) -> void:
	var font: Font = get_theme_default_font()
	var font_size: int = 14
	var label_y: float = clampf(origin.y + 18.0, 16.0, size.y - 6.0)
	var x: float = ceilf(top_left.x / step) * step
	while x <= bottom_right.x:
		if not is_zero_approx(x):
			var text: String = format_number(x)
			var sx: float = math_to_screen(Vector2(x, 0)).x
			draw_string(font, Vector2(sx - font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x * 0.5, label_y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, LABEL)
		x += step
	var label_x: float = clampf(origin.x - 6.0, 40.0, size.x - 4.0)
	var y: float = ceilf(bottom_right.y / step) * step
	while y <= top_left.y:
		if not is_zero_approx(y):
			var text: String = format_number(y)
			var sy: float = math_to_screen(Vector2(0, y)).y
			var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
			draw_string(font, Vector2(label_x - width, sy + 5.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, LABEL)
		y += step
	draw_string(font, origin + Vector2(-14, 18), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, LABEL)


## One sample per SAMPLE_PX; a gap (NaN) or a real jump (tan, sec, floor …)
## breaks the line instead of drawing a wall that is not on the graph.
func _draw_curve(formula: MathFormula, color: Color, x_from: float, x_to: float) -> void:
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = int(size.x / SAMPLE_PX) + 1
	for index: int in range(steps + 1):
		var x: float = lerpf(x_from, x_to, float(index) / float(steps))
		var y: float = formula.evaluate(x)
		if not is_finite(y):
			_flush(points, color)
			points = PackedVector2Array() # Packed arrays are copies: reset here.
			continue
		var point: Vector2 = math_to_screen(Vector2(x, y))
		point.y = clampf(point.y, -size.y, size.y * 2.0) # Far off screen: keep the direction only.
		if not points.is_empty() and absf(point.y - points[-1].y) > JUMP_CHECK_PX and is_jump(formula, x - (x_to - x_from) / float(steps), x, unit):
			_flush(points, color)
			points = PackedVector2Array()
		points.append(point)
	_flush(points, color)


## A screen step bigger than this is checked for a real discontinuity.
const JUMP_CHECK_PX: float = 6.0


## Bisects [a, b] toward the bigger change: a continuous curve's change shrinks
## with the interval, a step (floor, sign) or a pole (tan) keeps its size
## (Codex review T1: floor drew risers at the default zoom).
static func is_jump(formula: MathFormula, a: float, b: float, unit_px: float) -> bool:
	var ya: float = formula.evaluate(a)
	var yb: float = formula.evaluate(b)
	if not is_finite(ya) or not is_finite(yb):
		return true
	for step: int in range(24):
		var mid: float = (a + b) * 0.5
		var ym: float = formula.evaluate(mid)
		if not is_finite(ym):
			return true
		if absf(ym - ya) >= absf(yb - ym):
			b = mid
			yb = ym
		else:
			a = mid
			ya = ym
	return absf(yb - ya) * unit_px > 2.0 # Still a visible gap at ~1e-7 of the start width.


func _flush(points: PackedVector2Array, color: Color) -> void:
	if points.size() >= 2:
		draw_polyline(points, color, 3.0, true)


## The pointer's coordinate, or the nearest curve's point under it.
func _draw_hover() -> void:
	if _pointer.x < 0.0 or _dragging:
		return
	var at: Vector2 = screen_to_math(_pointer)
	var best: float = HOVER_REACH
	var hit: Dictionary = {}
	for curve: Dictionary in curves:
		if not bool(curve.get("visible", true)) or curve.get("formula") == null:
			continue
		var y: float = (curve["formula"] as MathFormula).evaluate(at.x)
		if not is_finite(y):
			continue
		var distance: float = absf(math_to_screen(Vector2(at.x, y)).y - _pointer.y)
		if distance < best:
			best = distance
			hit = {"point": Vector2(at.x, y), "color": curve["color"], "name": curve.get("name", "")}
	var font: Font = get_theme_default_font()
	var text: String = "(%s, %s)" % [format_number(snappedf(at.x, 0.01)), format_number(snappedf(at.y, 0.01))]
	var color: Color = AXIS
	var anchor: Vector2 = _pointer
	if not hit.is_empty():
		var point: Vector2 = hit["point"]
		anchor = math_to_screen(point)
		color = hit["color"]
		draw_circle(anchor, 6.0, color)
		draw_circle(anchor, 3.0, BACKGROUND)
		text = "%s (%s, %s)" % [hit["name"], format_number(snappedf(point.x, 0.01)), format_number(snappedf(point.y, 0.01))]
	var box: Vector2 = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16) + Vector2(14, 10)
	var top: Vector2 = anchor + Vector2(12, -box.y - 8)
	top.x = minf(top.x, size.x - box.x - 4.0)
	top.y = maxf(top.y, 4.0)
	draw_rect(Rect2(top, box), Color(1.0, 0.953, 0.875, 0.95))
	draw_rect(Rect2(top, box), color, false, 1.5)
	draw_string(font, top + Vector2(7, box.y - 9), text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, AXIS)
