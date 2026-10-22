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


## T3-F4 (user 2026-10-22): a floating pillar's end caps (`cap` world px each)
## become solid, safe blocks; the hit shape keeps only the body between. Called
## by its picture (stage_13_entity_visual.gd) before the grace inset.
func make_safe_caps(cap: float, tall: bool) -> void:
	var shape_node: CollisionShape2D = get_node_or_null("CollisionShape2D") as CollisionShape2D
	if shape_node == null or shape_node.shape is not RectangleShape2D or cap <= 0.0 or get_parent() == null:
		return
	var scale_abs: Vector2 = global_scale.abs()
	var box: RectangleShape2D = shape_node.shape.duplicate() as RectangleShape2D
	var world_size: Vector2 = box.size * scale_abs
	var axis: Vector2 = Vector2.DOWN if tall else Vector2.RIGHT
	var length: float = world_size.y if tall else world_size.x
	var thickness: float = world_size.x if tall else world_size.y
	for side: float in [-1.0, 1.0]:
		var block: StaticBody2D = StaticBody2D.new()
		block.name = "%sCap%s" % [name, "A" if side < 0.0 else "B"]
		block.position = position + axis * side * (length * 0.5 - cap * 0.5)
		var solid: CollisionShape2D = CollisionShape2D.new()
		solid.name = "CollisionShape2D"
		var rect: RectangleShape2D = RectangleShape2D.new()
		rect.size = Vector2(thickness, cap) if tall else Vector2(cap, thickness)
		solid.shape = rect
		block.add_child(solid)
		get_parent().add_child.call_deferred(block)
	var body: float = length - cap * 2.0
	if body <= 0.5:
		shape_node.set_deferred("disabled", true) # All cap: no hazard left.
		return
	if tall:
		box.size.y = body / maxf(scale_abs.y, 0.001)
	else:
		box.size.x = body / maxf(scale_abs.x, 0.001)
	shape_node.shape = box


func _on_body_entered(body: Node2D) -> void:
	if not body.is_in_group("player"):
		return

	if body.has_method("die"):
		body.call("die")
