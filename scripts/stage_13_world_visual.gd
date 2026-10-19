extends "res://scripts/stage.gd"
## Stage-scoped visual attachment. The inherited stage/gameplay behavior is unchanged.

const ENTITY_VISUAL: GDScript = preload("res://scripts/stage_13_entity_visual.gd")
var player_polygon: Polygon2D
var player_original_tint: Color


func _ready() -> void:
	var main: Node = get_parent().get_parent()
	if main != null and main.has_node("Player/Polygon2D"):
		player_polygon = main.get_node("Player/Polygon2D") as Polygon2D
		player_original_tint = player_polygon.self_modulate
		_attach(player_polygon, &"player")
	for coin: Node in $Coins.get_children():
		_attach(coin as Node2D, &"coin", Vector2(20, 20))
	_attach($Exit, &"exit", Vector2(30, 60))
	# Every hazard wall piece and ground (difficulty pass 2026-10-19 added gate walls).
	for child: Node in get_children():
		if child.get_script() == HAZARD_SCRIPT:
			_attach(child as Node2D, &"hazard", Vector2(120, 30))
		elif child.get_script() == MOVING_HAZARD_SCRIPT:
			_attach(child as Node2D, &"moving_hazard", Vector2(38, 38))
		elif child is StaticBody2D:
			var shape_node: CollisionShape2D = child.get_node_or_null("CollisionShape2D") as CollisionShape2D
			if shape_node != null and shape_node.shape is RectangleShape2D:
				_attach(child as Node2D, &"ground", (shape_node.shape as RectangleShape2D).size)
	for item: Node2D in [$DifferentiateItem, $IntegrationItem, $GravityItem]:
		_attach(item, item.get("item_id") as StringName, Vector2(36, 36))


func _attach(parent: Node2D, kind: StringName, extent: Vector2 = Vector2(30, 30)) -> void:
	var visual: Node2D = ENTITY_VISUAL.new() as Node2D
	visual.name = "WorldVisual"
	visual.set("kind", kind)
	visual.set("extent", extent)
	visual.set("visual_orientation_degrees", int(parent.get_meta("visual_orientation_degrees", 0)))
	if kind == &"hazard":
		# Existing Stage 13 hazard has an anisotropic transform; fit art uniformly in world space.
		visual.scale = Vector2(1.0 / parent.scale.x, 1.0 / parent.scale.y)
		visual.set("extent", extent * parent.scale)
	# self_modulate suppresses only the parent's placeholder drawing, not child visuals.
	parent.self_modulate = Color(1, 1, 1, 0)
	for child: Node in parent.get_children():
		if child is Polygon2D:
			(child as Polygon2D).self_modulate = Color(1, 1, 1, 0)
	parent.add_child(visual)


func _exit_tree() -> void:
	if not is_instance_valid(player_polygon):
		return
	player_polygon.self_modulate = player_original_tint
	var visual: Node = player_polygon.get_node_or_null("WorldVisual")
	if visual != null:
		player_polygon.remove_child(visual)
		visual.queue_free()
