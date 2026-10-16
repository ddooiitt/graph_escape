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
