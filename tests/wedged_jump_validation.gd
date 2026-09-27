extends SceneTree

var failures: Array[String] = []
var diagnostic: bool = false

func _init() -> void:
	diagnostic = "--diagnostic" in OS.get_cmdline_user_args()
	_run.call_deferred()

func _check(value: bool, message: String) -> void:
	if not value: failures.append(message)

func _segment(holder: Node2D, a: Vector2, b: Vector2, rotation_value: float) -> void:
	var body: StaticBody2D = StaticBody2D.new()
	var collider: CollisionShape2D = CollisionShape2D.new()
	var shape: SegmentShape2D = SegmentShape2D.new()
	shape.a = a
	shape.b = b
	collider.shape = shape
	body.rotation = rotation_value
	body.add_child(collider)
	holder.add_child(body)

func _step(player: CharacterBody2D, ticks: int) -> void:
	for tick: int in range(ticks):
		await physics_frame
		player.call("_physics_process", 1.0/60.0)

func _run() -> void:
	for kind: String in ["floor", "wall", "air", "gentle", "steep", "valley", "intersection", "sin"]:
		if "--valley-only" in OS.get_cmdline_user_args() and kind != "valley": continue
		for gravity: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
			await _fixture(kind, gravity)
	if failures.is_empty():
		print("WEDGED JUMP %s PASSED" % ("DIAGNOSTIC" if diagnostic else "VALIDATION"))
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)

func _fixture(kind: String, gravity: Vector2) -> void:
	var holder: Node2D = Node2D.new()
	var stub: Node = Node.new()
	stub.name = "GraphEditor"
	holder.add_child(stub)
	root.add_child(holder)
	var angle: float = Vector2.DOWN.angle_to(gravity)
	var spawn: Vector2 = Vector2(0, -160)
	match kind:
		"floor": _segment(holder, Vector2(-500, 0), Vector2(500, 0), angle)
		"wall":
			_segment(holder, Vector2(25, -1000), Vector2(25, 1000), angle)
			spawn = Vector2(10, -160)
		"gentle": _segment(holder, Vector2(-500, -250), Vector2(500, 250), angle)
		"steep": _segment(holder, Vector2(-800, -1200), Vector2(800, 1200), angle)
		"valley":
			_segment(holder, Vector2(-200, -300), Vector2.ZERO, angle)
			_segment(holder, Vector2.ZERO, Vector2(200, -300), angle)
		"intersection":
			_segment(holder, Vector2(-200, -300), Vector2(200, 300), angle)
			_segment(holder, Vector2(-200, 300), Vector2(200, -300), angle)
		"sin":
			var graph: GraphPlatform = (load("res://scenes/graph_platform.tscn") as PackedScene).instantiate() as GraphPlatform
			graph.formula = "sin(2x)"
			graph.x_min = -2
			graph.x_max = 1
			graph.rotation = angle
			holder.add_child(graph)
			graph.confirm_graph()
			graph.activate_collision()
			spawn = Vector2(-PI/4*50, -160)
	var player: CharacterBody2D = (load("res://scenes/player.tscn") as PackedScene).instantiate() as CharacterBody2D
	holder.add_child(player)
	player.set_physics_process(false)
	player.set("play_bounds", Rect2(-10000, -10000, 20000, 20000))
	player.call("set_gravity_direction", gravity)
	player.global_position = spawn.rotated(angle)
	player.call("set_gameplay_enabled", true)
	await _step(player, 50)
	var normals: Array[Vector2] = []
	for slide: int in range(player.get_slide_collision_count()):
		var collision: KinematicCollision2D = player.get_slide_collision(slide)
		normals.append(collision.get_normal())
	print("%s gravity=%s floor=%s steep=%s pos=%s normals=%s" % [kind, gravity, player.is_on_floor(), player.get("steep_sliding"), player.position, normals])
	if not diagnostic:
		var wedged: bool = bool(player.get("wedged_support"))
		if kind in ["valley", "intersection", "sin"]:
			_check(wedged or player.is_on_floor(), "Two-surface support available: " + kind + str(gravity))
		else:
			_check(not wedged, "Single surface cannot become wedge: " + kind)
		if kind in ["floor", "gentle"]: _check(player.is_on_floor(), "Normal floor/slope unchanged")
		if kind == "steep": _check(bool(player.get("steep_sliding")), "Single steep slope still slides")
		var before: Vector2 = player.global_position
		Input.action_press("jump")
		await physics_frame
		player.call("_physics_process", 1.0/60.0)
		var upward_speed: float = player.velocity.dot(-gravity)
		Input.action_release("jump")
		print("jump %s speed=%s wedge=%s" % [kind, upward_speed, wedged])
		if kind in ["floor", "gentle", "valley", "intersection", "sin"]:
			_check(upward_speed > 200, "Jump points against gravity: " + kind + str(gravity))
			await _step(player, 5)
			_check((player.global_position-before).dot(-gravity) > 15, "Actually escapes upwards: " + kind)
		if kind in ["wall", "air"]:
			_check(upward_speed <= 0, "Single wall cannot jump")
			for repeat: int in range(3):
				Input.action_press("jump")
				await physics_frame
				player.call("_physics_process", 1.0/60.0)
				Input.action_release("jump")
				_check(player.velocity.dot(-gravity) <= 0, "Repeated single wall jump cannot climb")
		if kind == "valley":
			player.call("set_gravity_direction", -gravity)
			_check(not bool(player.get("wedged_support")), "Gravity change clears stale wedge contacts")
	root.remove_child(holder)
	holder.free()
	await process_frame
