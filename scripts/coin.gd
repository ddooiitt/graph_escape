extends Area2D

@export var value: int = 1

var collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group("attempt_resettable")
	queue_redraw()


func _draw() -> void:
	# 임시 그래픽
	draw_circle(
		Vector2.ZERO,
		10.0,
		Color(1.0, 0.8, 0.1)
	)


func _on_body_entered(body: Node2D) -> void:
	if collected:
		return

	if not body.is_in_group("player"):
		return

	collected = true

	if body.has_method("add_coin"):
		body.add_coin(value)

	visible = false
	set_deferred("monitoring", false)

func reset_for_attempt() -> void:
	collected = false
	visible = true
	set_deferred("monitoring", true)
