extends Node2D
## Presentation only. Lives below the original entity; never owns collision or input.

const PALETTE: Shader = preload("res://scripts/world_entity_palette.gdshader")
const PLAYER: Texture2D = preload("res://assets/world/kenney_abstract_platformer/PNG/Players/Player Red/playerRed_stand.png")
const COIN: Texture2D = preload("res://assets/world/kenney_abstract_platformer/PNG/Items/discGreen.png")
const DOOR: Texture2D = preload("res://assets/world/kenney_abstract_platformer/PNG/Other/doorOpen.png")
const DOOR_TOP: Texture2D = preload("res://assets/world/kenney_abstract_platformer/PNG/Other/doorOpen_top.png")
const SPIKES: Texture2D = preload("res://assets/world/kenney_abstract_platformer/PNG/Other/spikesLow.png")
const MOVING: Texture2D = preload("res://assets/world/kenney_abstract_platformer/PNG/Enemies/enemySpikey_1.png")
const TILE: Texture2D = preload("res://assets/world/kenney_abstract_platformer/PNG/Tiles/Blue tiles/tileBlue_17.png")
const DIFFERENTIATE_ICON: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Extra/Double/icon_repeat_outline.png")
const INTEGRATE_ICON: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Grey/Double/icon_outline_square.png")
const GRAVITY_ICON: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Extra/Double/icon_arrow_down_outline.png")

# Warm World palette on the Ivory coordinate space (shared with the SP map Preview).
const TERRAIN: Color = Color("#c4895a")
const TERRAIN_SHADOW: Color = Color("#7a4a2c")
const TERRAIN_TOP: Color = Color("#e9c290")
const TERRAIN_BOTTOM: Color = Color("#5b3820")
const HAZARD: Color = Color("#e0604f")
const COIN_COLOR: Color = Color("#edc76b")

var kind: StringName = &"player"
var extent: Vector2 = Vector2(30, 30)
var visual_orientation_degrees: int = 0


func _ready() -> void:
	rotation_degrees = float(visual_orientation_degrees)
	if posmod(visual_orientation_degrees, 180) == 90:
		extent = Vector2(extent.y, extent.x)
	if kind == &"player":
		# Cyan like the Co-op local Player; near-white vanished on the Ivory coordinate space.
		_sprite(PLAYER, Vector2(0, -1), 32.0 / float(PLAYER.get_height()), Color("#37cfc8"))
	elif kind == &"coin":
		_sprite(COIN, Vector2.ZERO, 20.0 / float(COIN.get_width()), COIN_COLOR, false, true)
	elif kind == &"exit":
		_sprite(DOOR_TOP, Vector2(0, -15), 30.0 / float(DOOR_TOP.get_width()), Color("#73e0cc"), true)
		_sprite(DOOR, Vector2(0, 15), 30.0 / float(DOOR.get_width()), Color("#73e0cc"), true)
	elif kind == &"hazard":
		var factor: float = extent.y / float(SPIKES.get_height())
		var tile_width: float = float(SPIKES.get_width()) * factor
		var left: float = -extent.x * 0.5
		while left < extent.x * 0.5 - 0.01:
			var width: float = minf(tile_width, extent.x * 0.5 - left)
			var sprite: Sprite2D = _sprite(SPIKES, Vector2(left, -extent.y * 0.5), factor, HAZARD, true)
			sprite.centered = false
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0, 0, width / factor, SPIKES.get_height())
			left += width
	elif kind == &"moving_hazard":
		_sprite(MOVING, Vector2.ZERO, 40.0 / float(MOVING.get_width()), HAZARD)
	elif kind in [&"differentiate", &"integrate", &"gravity"]:
		var icon: Sprite2D = Sprite2D.new()
		icon.texture = item_icon(kind)
		icon.modulate = item_accent(kind)
		icon.position = Vector2(0, -6)
		icon.scale = Vector2.ONE * (18.0 / float(maxi(icon.texture.get_width(), icon.texture.get_height())))
		add_child(icon)
	elif kind == &"ground":
		var factor: float = extent.y / float(TILE.get_height())
		var tile_width: float = float(TILE.get_width()) * factor
		var left: float = -extent.x * 0.5
		while left < extent.x * 0.5 - 0.01:
			var width: float = minf(tile_width, extent.x * 0.5 - left)
			var sprite: Sprite2D = _sprite(TILE, Vector2(left, -extent.y * 0.5), factor, TERRAIN, true)
			(sprite.material as ShaderMaterial).set_shader_parameter("shadow", TERRAIN_SHADOW)
			sprite.centered = false
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0, 0, width / factor, TILE.get_height())
			left += width
	queue_redraw()


func _draw() -> void:
	if kind == &"coin":
		draw_arc(Vector2.ZERO, 9.2, 0.0, TAU, 24, COIN_COLOR.darkened(0.35), 1.4, true) # Edge readable on Ivory.
	elif kind == &"exit":
		# A quiet goal marker inside the door, not a new trigger or label panel.
		draw_line(Vector2(-6, 5), Vector2(6, 5), Color("#e8f2f5"), 1.5, true)
		draw_polyline(PackedVector2Array([Vector2(1, 0), Vector2(6, 5), Vector2(1, 10)]), Color("#e8f2f5"), 1.5, true)
	elif kind == &"moving_hazard":
		draw_arc(Vector2.ZERO, 13.0, PI * 1.1, PI * 1.6, 12, Color("#f5aaa0"), 1.0, true)
	elif kind in [&"differentiate", &"integrate", &"gravity"]:
		_draw_item()
	elif kind == &"ground":
		# Light walkable top edge over a darker base: the standable surface reads first.
		draw_line(Vector2(-extent.x * 0.5, -extent.y * 0.5), Vector2(extent.x * 0.5, -extent.y * 0.5), TERRAIN_TOP, 3.0)
		draw_line(Vector2(-extent.x * 0.5, extent.y * 0.5), Vector2(extent.x * 0.5, extent.y * 0.5), TERRAIN_BOTTOM, 1.0)


func _draw_item() -> void:
	var accent: Color = item_accent(kind)
	var points: PackedVector2Array = PackedVector2Array([
		Vector2(-8, -16), Vector2(8, -16), Vector2(16, -8), Vector2(16, 8),
		Vector2(8, 16), Vector2(-8, 16), Vector2(-16, 8), Vector2(-16, -8),
	])
	draw_colored_polygon(points, Color("#111e2d"))
	points.append(points[0])
	draw_polyline(points, accent, 1.5, true)
	draw_line(Vector2(-7, -12), Vector2(7, -12), accent.darkened(0.45), 1.0, true)
	var text: String = "d/dx" if kind == &"differentiate" else ("∫" if kind == &"integrate" else "G")
	var font_size: int = 10 if kind == &"differentiate" else 13
	var font: Font = ThemeDB.fallback_font
	var width: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, Vector2(-width * 0.5, 11), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#e8f2f5"))


static func item_icon(item_id: StringName) -> Texture2D:
	match item_id:
		&"differentiate": return DIFFERENTIATE_ICON
		&"integrate": return INTEGRATE_ICON
		&"gravity": return GRAVITY_ICON
	return null


static func item_accent(item_id: StringName) -> Color:
	match item_id:
		&"integrate": return Color("#73e0cc")
		&"gravity": return Color("#eba672")
	return Color("#ad8ae4")


func _sprite(texture: Texture2D, at: Vector2, factor: float, accent: Color, ramp: bool = false, green: bool = false) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.show_behind_parent = true
	sprite.position = at
	sprite.scale = Vector2.ONE * factor
	var material: ShaderMaterial = ShaderMaterial.new()
	material.shader = PALETTE
	material.set_shader_parameter("accent", accent)
	material.set_shader_parameter("tonal_ramp", ramp)
	material.set_shader_parameter("green_key", green)
	sprite.material = material
	add_child(sprite)
	return sprite
