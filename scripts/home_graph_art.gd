extends Control
## Home-only illustration. No gameplay nodes, physics, or input.

const MINT: Color = Color("#ef8774")
const MUTED: Color = Color("#21384f")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var factor: float = minf(size.x / 640.0, size.y / 420.0)
	var origin: Vector2 = (size - Vector2(640.0, 420.0) * factor) * 0.5
	draw_set_transform(origin, 0.0, Vector2.ONE * factor)
	var grid_color: Color = Color("#ead9bf")
	for x: int in range(40, 621, 40):
		draw_line(Vector2(x, 20), Vector2(x, 380), grid_color, 1.0)
	for y: int in range(20, 381, 40):
		draw_line(Vector2(40, y), Vector2(620, y), grid_color, 1.0)
	draw_line(Vector2(40, 340), Vector2(620, 340), Color("#21384f"), 2.0)
	draw_line(Vector2(120, 380), Vector2(120, 20), Color("#21384f"), 2.0)
	var curve: PackedVector2Array = PackedVector2Array()
	for step: int in range(101):
		var x: float = 52.0 + float(step) * 5.4
		var y: float = 340.0 - 0.00105 * pow(x - 120.0, 2.0)
		curve.append(Vector2(x, y))
	draw_polyline(curve, MINT, 4.0, true)
	# A simple square echoes the actual player silhouette.
	var player_point: Vector2 = curve[29]
	draw_set_transform(origin + (player_point + Vector2(0, -19)) * factor, -0.21, Vector2.ONE * factor)
	draw_rect(Rect2(-15, -15, 30, 30), Color("#fff6e4"))
	draw_rect(Rect2(-15, -15, 30, 30), Color("#21384f"), false, 2.0)
	draw_set_transform(origin, 0.0, Vector2.ONE * factor)
	for index: int in [47, 65, 82]:
		var coin_point: Vector2 = curve[index] + Vector2(0, -38)
		draw_circle(coin_point, 7.0, Color("#edc76b"))
		draw_circle(coin_point, 3.0, Color("#112030"))
	draw_rect(Rect2(578, 55, 30, 50), MINT, false, 2.0)
	draw_line(Vector2(586, 80), Vector2(600, 80), MINT, 2.0)
	draw_line(Vector2(595, 75), Vector2(600, 80), MINT, 2.0)
	draw_line(Vector2(595, 85), Vector2(600, 80), MINT, 2.0)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(605, 365), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, MUTED)
	draw_string(font, Vector2(94, 30), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, MUTED)
	draw_string(font, Vector2(100, 365), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)

