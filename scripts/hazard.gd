extends Area2D

## T1-A (user 2026-10-20): the hit shape sits this far inside the drawing, so a
## pixel of touch is safe. The art and the position stay as placed.
const HITBOX_GRACE: float = 5.0


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_apply_hitbox_grace.call_deferred() # After the Stage has sized the art from the shape.


## Insets each own rectangle / circle shape by HITBOX_GRACE world px (at least
## half of it stays). Duplicated first: Stage scenes share their sub-resources.
func _apply_hitbox_grace() -> void:
	if not is_inside_tree():
		return
	for child: Node in get_children():
		var node: CollisionShape2D = child as CollisionShape2D
		if node == null or node.shape == null or node.has_meta("hitbox_grace"):
			continue
		var scale_abs: Vector2 = node.global_scale.abs()
		var inset: Vector2 = Vector2(HITBOX_GRACE / maxf(scale_abs.x, 0.001), HITBOX_GRACE / maxf(scale_abs.y, 0.001))
		var shape: Shape2D = node.shape.duplicate() as Shape2D
		if shape is RectangleShape2D:
			var box: RectangleShape2D = shape as RectangleShape2D
			box.size = Vector2(maxf(box.size.x - inset.x * 2.0, box.size.x * 0.5), maxf(box.size.y - inset.y * 2.0, box.size.y * 0.5))
		elif shape is CircleShape2D:
			var circle: CircleShape2D = shape as CircleShape2D
			circle.radius = maxf(circle.radius - inset.x, circle.radius * 0.5)
		else:
			continue
		node.shape = shape
		node.set_meta("hitbox_grace", true)


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	if body.has_method("die"):
		body.call("die")
