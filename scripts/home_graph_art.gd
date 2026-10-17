extends Control
## Home-only illustration. No gameplay nodes, physics, or input.
## UI redesign 2026-10-17: Ivory map with the pixel players, coins and door.

# Co-op ownership colors (coop_palette.gd) echo two graphs meeting at one Exit.
const P1: Color = Color("#37cfc8")
const P2: Color = Color("#ff946b")
const MUTED: Color = Color("#21384f")
const IVORY: Color = Color("#f4efe3")
const GRID: Color = Color("#ddd6c8")
const PLAYER_P1: Texture2D = preload("res://assets/sprites/world/player_single.png")
const PLAYER_P2: Texture2D = preload("res://assets/sprites/world/player_p2.png")
const COIN: Texture2D = preload("res://assets/sprites/world/coin_single.png")
const DOOR: Texture2D = preload("res://assets/sprites/world/door_shared.png")


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Pixel sprites stay sharp.
	resized.connect(queue_redraw)


func _draw() -> void:
	var factor: float = minf(size.x / 640.0, size.y / 420.0)
	var origin: Vector2 = (size - Vector2(640.0, 420.0) * factor) * 0.5
	draw_set_transform(origin, 0.0, Vector2.ONE * factor)
	draw_rect(Rect2(20, 0, 620, 400), IVORY)
	for x: int in range(40, 621, 40):
		draw_line(Vector2(x, 0), Vector2(x, 400), GRID, 1.0)
	for y: int in range(20, 381, 40):
		draw_line(Vector2(20, y), Vector2(640, y), GRID, 1.0)
	draw_line(Vector2(20, 340), Vector2(640, 340), Color("#8c928f"), 2.0)
	draw_line(Vector2(120, 400), Vector2(120, 0), Color("#8c928f"), 2.0)
	# A rising and a falling curve cross once; the Exit sits above that point.
	var rising: PackedVector2Array = PackedVector2Array()
	var falling: PackedVector2Array = PackedVector2Array()
	for step: int in range(101):
		var x: float = 52.0 + float(step) * 5.4
		rising.append(Vector2(x, 300.0 - 0.0005 * pow(x - 52.0, 2.0)))
		falling.append(Vector2(x, 130.0 + 0.0005 * pow(x - 52.0, 2.0)))
	draw_polyline(falling, P2, 6.0, true)
	draw_polyline(rising, P1, 6.0, true)
	var meet: Vector2 = Vector2(52.0 + sqrt(85.0 / 0.0005), 215.0)
	_draw_sprite(PLAYER_P1, rising[18] + Vector2(0, -2), 48)
	_draw_sprite(PLAYER_P2, falling[85] + Vector2(0, -2), 48)
	for index: int in [30, 60]:
		_draw_sprite(COIN, rising[index] + Vector2(0, -30), 32)
	_draw_sprite(DOOR, meet + Vector2(0, -40), 32)
	var font: Font = ThemeDB.fallback_font
	draw_string(font, Vector2(615, 365), "x", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, MUTED)
	draw_string(font, Vector2(96, 22), "y", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, MUTED)
	draw_string(font, Vector2(100, 365), "0", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, MUTED)


## Draws a pixel sprite standing on `foot` (bottom center), `width` wide.
func _draw_sprite(texture: Texture2D, foot: Vector2, width: float) -> void:
	var height: float = width * texture.get_size().y / texture.get_size().x
	draw_texture_rect(texture, Rect2(foot - Vector2(width * 0.5, height), Vector2(width, height)), false)
