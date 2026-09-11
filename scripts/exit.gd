extends Area2D


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _draw() -> void:
	draw_rect(
		Rect2(
			Vector2(-15, -30),
			Vector2(30, 60)
		),
		Color(0.3, 1.0, 0.4)
	)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	if body.has_method("reach_exit"):
		body.call("reach_exit")
