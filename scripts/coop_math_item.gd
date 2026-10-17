extends "res://scripts/math_item.gd"
## Co-op field Item. Reuses the SP Item shape/drawing; pickup is confirmed only
## by the Host Stage from this real Area2D contact (no SP inventory/audio path).

@export var item_key: String = ""
var stage: Node

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_coop_body_entered)
	queue_redraw()

func _on_body_entered(_body: Node2D) -> void:
	pass # SP pickup lifecycle is not used in Co-op.

func _on_coop_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("item_contact", self, body, item_key)

func present_taken(taken: bool, host_monitoring: bool) -> void:
	collected = taken
	visible = not taken
	set_deferred("monitoring", host_monitoring and not taken)

## Pixel item (UI-6): the same picture as the single puzzle inventory badge.
func _draw() -> void:
	var picture: String = {&"differentiate": "item_derivative", &"integrate": "item_integral", &"gravity": "item_gravity"}.get(item_id, "item_derivative")
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var bob: float = roundf(sin(Time.get_ticks_msec() * 0.004) * 2.0) * 2.0 # Gentle pixel bob (UI-7).
	draw_texture_rect(load("res://assets/sprites/world/%s.png" % picture) as Texture2D, Rect2(Vector2(-20, -20 + bob), Vector2(40, 40)), false)


func _process(_delta: float) -> void:
	queue_redraw() # Drawing only; the Area does not move.
