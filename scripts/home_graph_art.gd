extends Control
## Home-only illustration. No gameplay nodes, physics, or input.

# Co-op ownership colors (coop_palette.gd) echo two graphs meeting at one Exit.
const P1: Color = Color("#37cfc8")
const P2: Color = Color("#ff946b")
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
	# A rising and a falling curve cross once; the Exit sits above that point.
	var rising: PackedVector2Array = PackedVector2Array()
	var falling: PackedVector2Array = PackedVector2Array()
	for step: int in range(101):
		var x: float = 52.0 + float(step) * 5.4
		rising.append(Vector2(x, 300.0 - 0.0005 * pow(x - 52.0, 2.0)))
		falling.append(Vector2(x, 130.0 + 0.0005 * pow(x - 52.0, 2.0)))
	draw_polyline(falling, P2, 4.0, true)
	draw_polyline(rising, P1, 4.0, true)
	var meet: Vector2 = Vector2(52.0 + sqrt(85.0 / 0.0005), 215.0)
	draw_circle(meet, 5.0, MUTED)
	_draw_player(rising[18], -0.09, P1)
	_draw_player(falling[85], 0.43, P2)
	for index: int in [30, 60]:
		var coin_point: Vector2 = rising[index] + Vector2(0, -38)
		draw_circle(coin_point, 7.0, Color("#edc76b"))
		draw_circle(coin_point, 3.0, Color("#112030"))
	var door: Rect2 = Rect2(meet + Vector2(-15, -96), Vector2(30, 50))
	draw_rect(door, Color("#fff6e4"))
	draw_rect(door, MUTED, false, 2.0)
	draw_line(door.position + Vector2(8, 25), door.position + Vector2(22, 25), MUTED, 2.0)
	draw_line(door.position + Vector2(17, 20), door.position + Vector2(22, 25), MUTED, 2.0)
	draw_line(door.position + Vector2(17, 30), door.position + Vector2(22, 25), MUTED, 2.0)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(605, 365), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, MUTED)
	draw_string(font, Vector2(94, 30), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, MUTED)
	draw_string(font, Vector2(100, 365), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, MUTED)


func _draw_player(point: Vector2, angle: float, fill: Color) -> void:
	# A simple square echoes the actual player silhouette.
	var factor: float = minf(size.x / 640.0, size.y / 420.0)
	var origin: Vector2 = (size - Vector2(640.0, 420.0) * factor) * 0.5
	draw_set_transform(origin + (point + Vector2(0, -19).rotated(angle)) * factor, angle, Vector2.ONE * factor)
	draw_rect(Rect2(-15, -15, 30, 30), fill)
	draw_rect(Rect2(-15, -15, 30, 30), MUTED, false, 2.0)
	draw_set_transform(origin, 0.0, Vector2.ONE * factor)
