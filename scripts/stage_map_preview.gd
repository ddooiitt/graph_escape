extends Control
## Snapshot a detached Stage scene. No Stage callbacks, physics, or processing run.

var bounds: Rect2
var data: StageData
var shapes: Array[Dictionary] = []


func _init() -> void:
	clip_contents = true


func set_stage(stage: EscapeStage) -> void:
	data = stage.data
	bounds = data.get_play_bounds()
	shapes.clear()
	_snapshot(stage, Transform2D.IDENTITY)
	shapes.append({"position": stage.transform * data.get_spawn_position(), "size": Vector2(30, 30), "color": Color("#e8f2f5"), "circle": false, "kind": "player", "source": "PlayerSpawn"})
	queue_redraw()


func _snapshot(node: Node, parent_transform: Transform2D) -> void:
	var transform: Transform2D = parent_transform
	if node is Node2D:
		transform *= (node as Node2D).transform
	if node is CollisionShape2D:
		var shape: Shape2D = (node as CollisionShape2D).shape
		if not (shape is RectangleShape2D or shape is CircleShape2D):
			return
		var parent: Node = node.get_parent()
		var color: Color = Color("#3d5367")
		var kind: String = "terrain"
		var script: Script = parent.get_script() as Script
		var path: String = script.resource_path if script != null else ""
		if path.ends_with("coin.gd"):
			color = Color("#edc76b")
			kind = "coin"
		elif path.ends_with("exit.gd"):
			color = Color("#73e0cc")
			kind = "exit"
		elif path.ends_with("hazard.gd"):
			color = Color("#ee7a78")
			kind = "moving_hazard" if path.ends_with("moving_hazard.gd") else "hazard"
		elif path.ends_with("math_item.gd"):
			var item: StringName = parent.get("item_id") as StringName
			color = Color("#ad8ae4") if item == &"differentiate" else (Color("#73e0cc") if item == &"integrate" else Color("#eba672"))
			kind = String(item)
		var extent: Vector2 = (shape as RectangleShape2D).size if shape is RectangleShape2D else Vector2.ONE * (shape as CircleShape2D).radius * 2.0
		shapes.append({"position": transform.origin, "size": extent * transform.get_scale().abs(), "color": color, "circle": shape is CircleShape2D, "kind": kind, "source": String(parent.name)})
	for child: Node in node.get_children():
		_snapshot(child, transform)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#0b1420"))
	if data == null or not bounds.has_area():
		return
	var scale_factor: float = minf((size.x - 20) / bounds.size.x, (size.y - 20) / bounds.size.y)
	var offset: Vector2 = (size - bounds.size * scale_factor) * 0.5
	var rect: Rect2 = Rect2(offset, bounds.size * scale_factor)
	draw_rect(rect, Color("#2e475c"), false, 1.0)
	for x: int in range(ceili(data.graph_x_min), floori(data.graph_x_max) + 1):
		var at: float = offset.x + (data.math_to_stage_position(Vector2(x, 0)).x - bounds.position.x) * scale_factor
		if at >= rect.position.x and at <= rect.end.x:
			draw_line(Vector2(at, rect.position.y), Vector2(at, rect.end.y), Color("#203448"))
	for y: int in range(ceili(data.graph_y_min), floori(data.graph_y_max) + 1):
		var at: float = offset.y + (data.math_to_stage_position(Vector2(0, y)).y - bounds.position.y) * scale_factor
		if at >= rect.position.y and at <= rect.end.y:
			draw_line(Vector2(rect.position.x, at), Vector2(rect.end.x, at), Color("#203448"))
	# Collision-sized markers were reduced to 2px and lost their identity at preview scale.
	# Keep positions exact; give entities a readable minimum icon size above terrain.
	for terrain_pass: bool in [true, false]:
		for shape: Dictionary in shapes:
			var kind: String = shape["kind"]
			if (kind == "terrain") != terrain_pass: continue
			var at: Vector2 = offset + ((shape["position"] as Vector2) - bounds.position) * scale_factor
			var extent: Vector2 = (shape["size"] as Vector2) * scale_factor
			_draw_entity(kind, at, extent, shape["color"] as Color, bool(shape["circle"]))


func _draw_entity(kind: String, at: Vector2, extent: Vector2, color: Color, circle: bool) -> void:
	match kind:
		"coin":
			draw_circle(at, maxf(4.0, extent.x * 0.5), color)
			draw_circle(at, maxf(1.0, extent.x * 0.22), Color("#0b1420"))
		"player":
			var player_size: Vector2 = extent.max(Vector2(12, 12))
			draw_rect(Rect2(at-player_size*0.5, player_size), color)
			draw_circle(at+Vector2(1, -1), 1.0, Color("#0b1420"))
		"exit":
			var door_size: Vector2 = extent.max(Vector2(10, 14))
			draw_rect(Rect2(at-door_size*0.5, door_size), color, false, 2.0)
			draw_circle(at+Vector2(door_size.x*0.2, 0), 1.0, color)
		"hazard", "moving_hazard":
			if circle:
				draw_circle(at, maxf(7.0, extent.x*0.5), color)
				draw_line(at-Vector2(2, 2), at+Vector2(2, 2), Color("#0b1420"), 1.0)
				draw_line(at+Vector2(-2, 2), at+Vector2(2, -2), Color("#0b1420"), 1.0)
			else:
				var width: float = maxf(10.0, extent.x)
				var height: float = maxf(8.0, extent.y)
				draw_colored_polygon(PackedVector2Array([at+Vector2(-width/2, height/2), at+Vector2(0, -height/2), at+Vector2(width/2, height/2)]), color)
		"differentiate", "integrate", "gravity":
			draw_circle(at, 9.0, Color("#0b1420"))
			draw_arc(at, 9.0, 0, TAU, 24, color, 1.0)
			var symbol: String = "D" if kind == "differentiate" else ("∫" if kind == "integrate" else "↓")
			draw_string(ThemeDB.fallback_font, at+Vector2(-4, 5), symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
		_:
			extent = extent.max(Vector2(2, 2))
			draw_rect(Rect2(at-extent*0.5, extent), color)
