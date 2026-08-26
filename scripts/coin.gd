extends Area2D

@export var value: int = 1


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _draw() -> void:
	# 임시 그래픽
	draw_circle(
		Vector2.ZERO,
		10.0,
		Color(1.0, 0.8, 0.1)
	)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	if body.has_method("add_coin"):
		body.add_coin(value)

	queue_free()
