extends "res://scripts/exit.gd"

var stage: Node

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _draw() -> void:
	# Co-op instance only: a Warm door over the same 30x60 Area; shape unchanged.
	var door: Rect2 = Rect2(Vector2(-15, -30), Vector2(30, 60))
	draw_rect(door, Color("fff6e4"))
	draw_rect(door.grow(-5), Color(0.33, 0.68, 0.44, 0.35))
	draw_rect(door, Color("21384f"), false, 2.0)
	draw_line(Vector2(-6, 0), Vector2(6, 0), Color("21384f"), 2.0)
	draw_line(Vector2(1, -5), Vector2(6, 0), Color("21384f"), 2.0)
	draw_line(Vector2(1, 5), Vector2(6, 0), Color("21384f"), 2.0)

func _on_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("objective_contact", self, body, "")
