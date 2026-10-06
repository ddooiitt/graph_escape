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
	var half: Vector2 = hazard_size * 0.5
	draw_rect(Rect2(Vector2(-half.x, half.y - 6.0), Vector2(hazard_size.x, 6.0)), BASE)
	var count: int = maxi(1, roundi(hazard_size.x / 18.0))
	var width: float = hazard_size.x / float(count)
	for index: int in range(count):
		var left: float = -half.x + width * index
		draw_colored_polygon(PackedVector2Array([Vector2(left, half.y - 6.0), Vector2(left + width * 0.5, -half.y), Vector2(left + width, half.y - 6.0)]), SPIKE)
