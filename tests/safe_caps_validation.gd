extends SceneTree
## T3-F4/F5 (user 2026-10-22): a floating puzzle pillar's end caps are solid,
## safe blocks and only the body between them hurts (single: thorn pillar and
## electric barrier caps; multi: the sockets). Stage 16's very short pillars are
## plain wall blocks.

const COOP_HAZARD: GDScript = preload("res://scripts/coop_hazard.gd")

var failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)


func _world_rect(body: Node2D) -> Rect2:
	var shape: CollisionShape2D = body.get_node("CollisionShape2D") if body.has_node("CollisionShape2D") else body.get_node("Shape")
	var size: Vector2 = (shape.shape as RectangleShape2D).size * shape.global_scale.abs()
	if absf(sin(shape.global_rotation)) > 0.5:
		size = Vector2(size.y, size.x)
	return Rect2(shape.global_position - size * 0.5, size)


func _run() -> void:
	# Single puzzle: Stage 16 (thorn pillars, Stage 16 % 3 = 1).
	var stage: Node2D = (load("res://stages/stage_16.tscn") as PackedScene).instantiate() as Node2D
	root.add_child(stage)
	for frame: int in range(4):
		await process_frame
	var gate: Node2D = stage.get_node("Gate2")
	var cap_a: StaticBody2D = stage.get_node_or_null("Gate2CapA") as StaticBody2D
	var cap_b: StaticBody2D = stage.get_node_or_null("Gate2CapB") as StaticBody2D
	var length: float = 30.0 * gate.scale.y
	var cap: float = 12.0 * 30.0 / 16.0
	_check(cap_a != null and cap_b != null, "Stage 16 Gate2: two solid caps")
	if cap_a != null and cap_b != null:
		var top: Rect2 = _world_rect(cap_a)
		var bottom: Rect2 = _world_rect(cap_b)
		var hit: Rect2 = _world_rect(gate)
		_check(is_equal_approx(top.size.y, cap) and is_equal_approx(top.size.x, 30.0) and is_equal_approx(top.position.y, gate.position.y - length * 0.5), "Gate2 top cap = the picture's 12 end rows at the very top (%s)" % top)
		_check(is_equal_approx(bottom.end.y, gate.position.y + length * 0.5), "Gate2 bottom cap at the very bottom (%s)" % bottom)
		_check(not hit.intersects(top) and not hit.intersects(bottom) and hit.size.y > 0.0, "Gate2 hurts only between its caps (%s)" % hit)
	_check(stage.get_node_or_null("Gate5") == null and stage.get_node_or_null("WallBlock5") is StaticBody2D and stage.get_node_or_null("WallBlock8") is StaticBody2D and stage.get_node_or_null("WallBlock10") is StaticBody2D, "T3-F5: Stage 16's very short pillars are wall blocks")
	stage.queue_free()
	# Single puzzle Stage 5 (% 3 = 2): spike columns have no caps.
	var spikes: Node2D = (load("res://stages/stage_5.tscn") as PackedScene).instantiate() as Node2D
	root.add_child(spikes)
	for frame: int in range(4):
		await process_frame
	var capped: bool = false
	for child: Node in spikes.get_children():
		capped = capped or String(child.name).contains("Cap")
	_check(not capped, "Stage 5 spike columns get no caps")
	spikes.queue_free()
	# Multi puzzle: an upright wall standing on a floor strip gets one socket at that end.
	var world: Node2D = Node2D.new()
	root.add_child(world)
	var floor_strip: Area2D = _coop_hazard(Vector2(400, 600), 0.0, Vector2(400, 24))
	world.add_child(floor_strip)
	var wall: Area2D = _coop_hazard(Vector2(400, 600 - 12 - 74), PI * 0.5, Vector2(148, 24))
	wall.name = "Wall"
	world.add_child(wall)
	for frame: int in range(4):
		await process_frame
	var socket: StaticBody2D = world.get_node_or_null("WallSocketB") as StaticBody2D
	_check(socket != null and world.get_node_or_null("WallSocketA") == null, "Multi: one socket, at the end on the floor strip")
	if socket != null:
		var block: Rect2 = _world_rect(socket)
		var hit: Rect2 = _world_rect(wall)
		_check(is_equal_approx(block.end.y, 588.0) and is_equal_approx(block.size.y, 24.0 * 0.7) and is_equal_approx(block.size.x, 24.0 * 1.4), "Multi socket block = the socket picture at the wall's foot (%s)" % block)
		_check(not hit.intersects(block) and hit.end.y <= block.position.y + 0.01, "Multi wall hurts only above its socket (%s)" % hit)
	world.queue_free()
	await process_frame
	if failures.is_empty():
		print("SAFE CAPS VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _coop_hazard(at: Vector2, turn: float, size: Vector2) -> Area2D:
	var hazard: Area2D = COOP_HAZARD.new() as Area2D
	hazard.position = at
	hazard.rotation = turn
	hazard.set("travel_distance", 0.0)
	hazard.set("hazard_size", size)
	var shape: CollisionShape2D = CollisionShape2D.new()
	shape.name = "Shape"
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = size
	shape.shape = box
	hazard.add_child(shape)
	return hazard
