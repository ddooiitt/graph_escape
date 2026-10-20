extends Node2D
## Presentation only. Lives below the original entity; never owns collision or input.

const PALETTE: Shader = preload("res://scripts/world_entity_palette.gdshader")
# Pixel art (UI redesign 2026-10-17, tools/pixel_icons): drawn as-is, nearest
# filter, no palette shader. The ground tile stays Kenney + shader for now.
const PLAYER: Texture2D = preload("res://assets/sprites/world/player_single.png")
const COIN: Texture2D = preload("res://assets/sprites/world/coin_single.png")
const DOOR: Texture2D = preload("res://assets/sprites/world/door_single.png")
const SPIKES: Texture2D = preload("res://assets/sprites/world/spikes.png")
const ART: GDScript = preload("res://scripts/adventure_art.gd")
# R4-12C (2026-10-20): the electric barrier (sets/barrier_v in red, two frames)
# and the spike column, 16 px wide pictures run along a floating hazard.
const BARRIER_FRAMES: Array[Texture2D] = [preload("res://assets/sprites/world/barrier_red_0.png"), preload("res://assets/sprites/world/barrier_red_1.png")]
const SPIKE_COLUMN: Texture2D = preload("res://assets/sprites/world/spike_column.png")
const TILE: Texture2D = preload("res://assets/world/kenney_abstract_platformer/PNG/Tiles/Blue tiles/tileBlue_17.png")
const DIFFERENTIATE_ICON: Texture2D = preload("res://assets/sprites/world/item_derivative.png")
const INTEGRATE_ICON: Texture2D = preload("res://assets/sprites/world/item_integral.png")
const GRAVITY_ICON: Texture2D = preload("res://assets/sprites/world/item_gravity.png")

# Warm World palette on the Ivory coordinate space (shared with the SP map Preview).
const TERRAIN: Color = Color("#c4895a")
const TERRAIN_SHADOW: Color = Color("#7a4a2c")
const TERRAIN_TOP: Color = Color("#e9c290")
const TERRAIN_BOTTOM: Color = Color("#5b3820")
const HAZARD: Color = Color("#e0604f")
const COIN_COLOR: Color = Color("#edc76b")

const BARRIER_POST: Color = Color("#21384f")
const BARRIER_GLOW: Color = Color("#f5aaa0")
const ITEM_LABELS: Dictionary = {&"differentiate": "미분", &"integrate": "적분", &"gravity": "중력"}

var kind: StringName = &"player"
var extent: Vector2 = Vector2(30, 30)
var visual_orientation_degrees: int = 0
# Static hazard art (B9e): spikes when standing on ground, an electric barrier when floating.
# Collision is the parent's own shape either way; only the look changes.
var hazard_grounded: bool = true
var hazard_base_gap: float = 0.0
var barrier_time: float = 0.0
var barrier_frame: int = 0
# R3-5 (UI list 18, user 2026-10-19): floating hazards look different per Stage —
# 0 electric barrier, 1 laser, 2 spike column — and a tall one runs along its
# length (its crackle jitters sideways, not up and down).
var barrier_style: int = 0


func _ready() -> void:
	rotation_degrees = float(visual_orientation_degrees)
	if posmod(visual_orientation_degrees, 180) == 90:
		extent = Vector2(extent.y, extent.x)
	if kind == &"player":
		# Cyan like the Co-op local Player; near-white vanished on the Ivory coordinate space.
		_pixel(PLAYER, Vector2(0, -1), 32.0)
	elif kind == &"coin":
		_pixel(COIN, Vector2.ZERO, 24.0) # Same shape as the multiplayer coin, in Coin Yellow.
	elif kind == &"exit":
		_pixel(DOOR, Vector2.ZERO, 40.0) # 16x24 art over the 30x60 Exit area.
	elif kind == &"hazard":
		_find_hazard_support()
		if not hazard_grounded:
			barrier_style = _stage_style()
			texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST # Sharp barrier / column pictures.
			set_process(true) # Barrier flicker only; no spike sprites in the air.
			queue_redraw()
			return
		var factor: float = extent.y / float(SPIKES.get_height())
		var tile_width: float = float(SPIKES.get_width()) * factor
		var left: float = -extent.x * 0.5
		while left < extent.x * 0.5 - 0.01:
			var width: float = minf(tile_width, extent.x * 0.5 - left)
			var sprite: Sprite2D = _pixel(SPIKES, Vector2(left, -extent.y * 0.5), 0.0)
			sprite.scale = Vector2.ONE * factor
			sprite.centered = false
			sprite.region_enabled = true
			sprite.region_rect = Rect2(0, 0, width / factor, SPIKES.get_height())
			left += width
	elif kind == &"moving_hazard":
		# R4-12C: a spinning saw (4 frames) over the 19 px hit circle.
		var saw: AnimatedSprite2D = ART.animated("saw", 4, 40.0, 8.0)
		saw.show_behind_parent = true
		add_child(saw)
	elif kind in [&"differentiate", &"integrate", &"gravity"]:
		_pixel(item_icon(kind), Vector2.ZERO, 32.0) # Same PNG as the inventory and Item Workspace.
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


func _process(delta: float) -> void:
	if kind != &"hazard" or hazard_grounded or barrier_style == 2:
		set_process(false) # Spike columns stand still: no redraws (review R3-5).
		return
	barrier_time += delta
	if barrier_time >= 0.12:
		barrier_time = 0.0
		barrier_frame += 1
		queue_redraw()


## Grounded when a StaticBody2D top (or bottom, for ceiling art) meets the hazard's base.
func _find_hazard_support() -> void:
	hazard_grounded = false
	var hazard: Node2D = get_parent() as Node2D
	if hazard == null or hazard.get_parent() == null:
		return
	var flipped: bool = posmod(visual_orientation_degrees, 360) == 180
	var half: Vector2 = extent * 0.5
	var center: Vector2 = hazard.global_position
	var base_y: float = center.y - half.y if flipped else center.y + half.y
	for body: Node in hazard.get_parent().get_children():
		if body is not StaticBody2D:
			continue
		var shape_node: CollisionShape2D = body.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node == null or shape_node.shape is not RectangleShape2D:
			continue
		var size: Vector2 = (shape_node.shape as RectangleShape2D).size * (body as Node2D).global_scale.abs()
		var body_center: Vector2 = shape_node.global_position
		var overlap: float = minf(center.x + half.x, body_center.x + size.x * 0.5) - maxf(center.x - half.x, body_center.x - size.x * 0.5)
		if overlap < extent.x * 0.5:
			continue
		var surface_y: float = body_center.y + size.y * 0.5 if flipped else body_center.y - size.y * 0.5
		var gap: float = base_y - surface_y if flipped else surface_y - base_y
		if gap >= -6.0 and gap <= 14.0:
			hazard_grounded = true
			hazard_base_gap = maxf(0.0, gap)
			return


func _draw() -> void:
	if kind == &"hazard":
		if hazard_grounded:
			_draw_spike_base()
		else:
			_draw_barrier()
	elif kind in [&"differentiate", &"integrate", &"gravity"]:
		_draw_item()
	elif kind == &"ground":
		# Light walkable top edge over a darker base: the standable surface reads first.
		draw_line(Vector2(-extent.x * 0.5, -extent.y * 0.5), Vector2(extent.x * 0.5, -extent.y * 0.5), TERRAIN_TOP, 3.0)
		draw_line(Vector2(-extent.x * 0.5, extent.y * 0.5), Vector2(extent.x * 0.5, extent.y * 0.5), TERRAIN_BOTTOM, 1.0)


## Metal plate under the spikes, down to the ground surface.
func _draw_spike_base() -> void:
	var half: Vector2 = extent * 0.5
	var plate_top: float = half.y - 4.0
	var plate: Rect2 = Rect2(-half.x, plate_top, extent.x, 4.0 + hazard_base_gap)
	draw_rect(plate, BARRIER_POST)
	draw_line(Vector2(-half.x, plate_top), Vector2(half.x, plate_top), HAZARD.lightened(0.25), 1.0)


## Style by the Stage this hazard is in (Stage N scene root): N % 3.
func _stage_style() -> int:
	var node: Node = get_parent()
	var pattern: RegEx = RegEx.create_from_string("^Stage([0-9]+)$")
	while node != null:
		var found: RegExMatch = pattern.search(String(node.name))
		if found != null:
			return int(found.get_string(1)) % 3
		node = node.get_parent()
	return 0


## Floating static hazard in its Stage's style. A tall one is drawn turned a
## quarter so it runs along its length.
func _draw_barrier() -> void:
	var tall: bool = extent.y > extent.x # Any upright one runs along its height (review R3-5).
	var span: Vector2 = Vector2(extent.y, extent.x) if tall else extent
	if tall:
		draw_set_transform(Vector2.ZERO, PI * 0.5, Vector2.ONE)
	match barrier_style:
		1:
			_draw_laser(span)
		2:
			_draw_spike_column(span)
		_:
			_draw_electric(span)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## A laser: emitter caps at both ends and a soft beam that pulses slowly.
func _draw_laser(span: Vector2) -> void:
	var half: Vector2 = span * 0.5
	var cap: float = minf(10.0, span.x * 0.2)
	var glow: float = maxf(4.0, span.y - 2.0) # The whole hit width glows (review R3-5).
	# T1-H (user 2026-10-20: it glared): dimmer, a small slow pulse, a pale core.
	var pulse: float = 0.3 if int(barrier_frame / 3.0) % 2 == 0 else 0.36
	draw_rect(Rect2(-half.x + cap, -glow * 0.5, span.x - cap * 2.0, glow), Color(HAZARD, pulse))
	draw_rect(Rect2(-half.x + cap, -1.0, span.x - cap * 2.0, 2.0), Color(BARRIER_GLOW, 0.8))
	for side: float in [-1.0, 1.0]:
		var at: float = side * half.x - (0.0 if side < 0.0 else cap)
		draw_rect(Rect2(at, -half.y, cap, span.y), BARRIER_POST)
		draw_rect(Rect2(at + (cap - 3.0 if side < 0.0 else 0.0), -2.5, 3.0, 5.0), BARRIER_GLOW)


## A spike column (R4-12C picture): a rail with teeth out on both sides (still).
func _draw_spike_column(span: Vector2) -> void:
	_draw_upright_art(SPIKE_COLUMN, span, 0)


## Emitter posts with a flickering electric beam between (R4-12C picture, its
## two frames taking turns on the flicker timer).
func _draw_electric(span: Vector2) -> void:
	_draw_upright_art(BARRIER_FRAMES[barrier_frame % 2], span, 12)


## A 16 px wide upright picture laid along the span's length (x), as wide as the
## span's thickness: `cap` rows at each end once, the rows between repeated.
## Sets its own transform (the tall turn included); _draw_barrier resets it.
func _draw_upright_art(texture: Texture2D, span: Vector2, cap: int) -> void:
	var pixel: float = span.y / float(texture.get_width())
	if pixel <= 0.0 or span.x <= 0.0:
		return # A flat hazard draws nothing (no endless repeat; review R4-12C R2).
	var turn: float = (PI * 0.5 if extent.y > extent.x else 0.0) - PI * 0.5 # The picture's y onto the span's x.
	draw_set_transform(Vector2.ZERO, turn, Vector2.ONE * pixel)
	var half_width: float = texture.get_width() * 0.5
	var height: float = float(texture.get_height())
	var length: float = span.x / pixel
	var end: float = minf(float(cap), length * 0.5)
	if end > 0.0:
		draw_texture_rect_region(texture, Rect2(-half_width, -length * 0.5, half_width * 2.0, end), Rect2(0, 0, half_width * 2.0, end))
		draw_texture_rect_region(texture, Rect2(-half_width, length * 0.5 - end, half_width * 2.0, end), Rect2(0, height - end, half_width * 2.0, end))
	var middle: float = height - cap * 2.0
	var y: float = -length * 0.5 + end
	while y < length * 0.5 - end - 0.01:
		var piece: float = minf(middle, length * 0.5 - end - y)
		draw_texture_rect_region(texture, Rect2(-half_width, y, half_width * 2.0, piece), Rect2(0, cap, half_width * 2.0, piece))
		y += piece


func _draw_item() -> void:
	var font: Font = ThemeDB.fallback_font
	# Korean name under the badge so the symbol is not the only clue (B9e).
	var label: String = String(ITEM_LABELS.get(kind, ""))
	var label_width: float = font.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x
	draw_string_outline(font, Vector2(-label_width * 0.5, 32), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color("#fff3df"))
	draw_string(font, Vector2(-label_width * 0.5, 32), label, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, BARRIER_POST)


static func item_icon(item_id: StringName) -> Texture2D:
	match item_id:
		&"differentiate": return DIFFERENTIATE_ICON
		&"integrate": return INTEGRATE_ICON
		&"gravity": return GRAVITY_ICON
	return null


## Text color matching each item badge (derivative coral, integral mint, gravity yellow).
static func item_accent(item_id: StringName) -> Color:
	match item_id:
		&"integrate": return Color("#2f8f7e")
		&"gravity": return Color("#a87b22")
	return Color("#c9533d")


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


## Pixel sprite `width` px wide (0 keeps the scale for the caller), sharp and unshaded.
func _pixel(texture: Texture2D, at: Vector2, width: float) -> Sprite2D:
	var sprite: Sprite2D = Sprite2D.new()
	sprite.texture = texture
	sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sprite.show_behind_parent = true
	sprite.position = at
	if width > 0.0:
		sprite.scale = Vector2.ONE * (width / float(texture.get_width()))
	add_child(sprite)
	return sprite
