extends "res://scripts/moving_hazard.gd"
## Co-op hazard (static when travel_distance is 0). Death is decided only by the
## Host Stage from this real Area2D contact; it triggers the joint reset.

const BASE: Color = Color("#5b3820")
const SPIKE: Color = Color("#e0604f")
@export var hazard_size: Vector2 = Vector2(90, 24)
var stage: Node

func _ready() -> void:
	start_position = position
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_coop_body_entered)
	queue_redraw()

func _on_body_entered(_body: Node2D) -> void:
	pass # SP die() lifecycle is not used in Co-op.

func _on_coop_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("hazard_contact", self, body)

func _draw() -> void:
	# Pixel spikes (UI-6): the single puzzle spike tile, repeated along the strip.
	var half: Vector2 = hazard_size * 0.5
	var spikes: Texture2D = load("res://assets/sprites/world/spikes.png") as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tile: float = hazard_size.y
	var x: float = -half.x
	while x < half.x - 0.5:
		var w: float = minf(tile, half.x - x)
		draw_texture_rect_region(spikes, Rect2(Vector2(x, -half.y), Vector2(w, tile)), Rect2(0, 0, 16.0 * w / tile, 16))
		x += tile
