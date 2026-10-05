extends "res://scripts/coin.gd"

@export var coin_id: String = ""
var stage: Node

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	queue_redraw() # Reuse SP visual/shape, without SP groups/audio/attempt lifecycle.

func _on_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("objective_contact", self, body, coin_id)

func present_collected(value: bool, host_monitoring: bool) -> void:
	collected = value
	visible = not collected
	set_deferred("monitoring", host_monitoring and not collected)
