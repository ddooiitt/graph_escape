extends Control
## Snapshot a detached Stage scene. No Stage callbacks, physics, or processing run.

var bounds: Rect2
var data: StageData
var shapes: Array[Dictionary] = []
const PREVIEW_GRID_SPACING: float = 16.0
# SP map palette (Ivory coordinate space + Warm World); Co-op overrides _draw.
const SP_KIND_COLORS: Dictionary = {
	"terrain": Color("#c4895a"), "hazard": Color("#e0604f"), "moving_hazard": Color("#e0604f"),
	"exit": Color("#2c9a8a"),
}


func _init() -> void:
	clip_contents = true


func set_stage(stage: EscapeStage) -> void:
	data = stage.data
	bounds = data.get_play_bounds()
	shapes.clear()
	_snapshot(stage, Transform2D.IDENTITY)
	_mark_grounded_hazards()
	shapes.append({"position": stage.transform * data.get_spawn_position(), "size": Vector2(30, 30), "color": Color("#37cfc8"), "circle": false, "kind": "player", "source": "PlayerSpawn"})
	queue_redraw()


func _snapshot(node: Node, parent_transform: Transform2D) -> void:
	var transform: Transform2D = parent_transform
	if node is Node2D:
		transform *= (node as Node2D).transform
	if node is Node2D and node.get_script() != null and (node.get_script() as Script).resource_path.ends_with("orbit_hazard.gd"):
		# Detached snapshot: exported geometry only, without _ready or processing.
		var center: Vector2 = parent_transform * (node.get("orbit_center") as Vector2)
		var radius: float = maxf(0.0, float(node.get("orbit_radius")))
		transform.origin = parent_transform * (node.call("orbit_position", 0.0) as Vector2)
		for guide_radius: float in [maxf(0.0, radius - 19.0), radius, radius + 19.0]:
			var points: PackedVector2Array = PackedVector2Array()
			for index: int in range(65):
				points.append(center + parent_transform.basis_xform(Vector2.from_angle(TAU * float(index) / 64.0) * guide_radius))
			shapes.append({"position": center, "size": Vector2.ZERO, "color": Color("#ee7a78"), "circle": false, "kind": "orbit_path", "points": points, "source": String(node.name)})
	if node is Node2D and node.get_script() != null and (node.get_script() as Script).resource_path.ends_with("blink_hazard.gd"):
		var points: PackedVector2Array = node.get("spawn_points") as PackedVector2Array
		for index: int in range(points.size()):
			shapes.append({"position": parent_transform * points[index], "size": Vector2(38, 38) * parent_transform.get_scale().abs(), "color": Color("#eba672"), "circle": true, "kind": "blink_point", "label": String.chr(65 + index), "source": String(node.name)})
		# Snapshot all configured locations, not a duplicate body at its authored position.
		return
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
		if path.ends_with("coop_coin.gd") or path.ends_with("coop_exit.gd"):
			color = Color("37cfc8") if int(parent.get("owner_slot")) == 1 else Color("ff946b") # Multiplayer puzzle: the owner's color.
		elif path.ends_with("hazard.gd"):
			color = Color("#ee7a78")
			kind = "moving_hazard" if path.ends_with("moving_hazard.gd") or path.ends_with("orbit_hazard.gd") else "hazard"
		elif path.ends_with("math_item.gd"):
			var item: StringName = parent.get("item_id") as StringName
			color = Color("#ad8ae4") if item == &"differentiate" else (Color("#73e0cc") if item == &"integrate" else Color("#eba672"))
			kind = String(item)
		var extent: Vector2 = (shape as RectangleShape2D).size if shape is RectangleShape2D else Vector2.ONE * (shape as CircleShape2D).radius * 2.0
		# Axis-aligned footprint, so a rotated rectangle (puzzle spike ceilings and
		# cup walls) is drawn where it is; unrotated shapes are unchanged.
		var footprint: Vector2 = (transform.basis_xform(Vector2(extent.x, 0)).abs() + transform.basis_xform(Vector2(0, extent.y)).abs()) if shape is RectangleShape2D else extent * transform.get_scale().abs()
		shapes.append({"position": transform.origin, "size": footprint, "color": color, "circle": shape is CircleShape2D, "kind": kind, "source": String(parent.name)})
	for child: Node in node.get_children():
		_snapshot(child, transform)


## Same rule as the World art (stage_13_entity_visual.gd): a static hazard whose
## base meets a terrain top is spikes; otherwise it is drawn as an electric barrier.
func _mark_grounded_hazards() -> void:
	for hazard: Dictionary in shapes:
		if hazard["kind"] != "hazard" or bool(hazard["circle"]):
			continue
		var half: Vector2 = (hazard["size"] as Vector2) * 0.5
		var center: Vector2 = hazard["position"]
		hazard["grounded"] = false
		for terrain: Dictionary in shapes:
			if terrain["kind"] != "terrain":
				continue
			var terrain_half: Vector2 = (terrain["size"] as Vector2) * 0.5
			var terrain_center: Vector2 = terrain["position"]
			var overlap: float = minf(center.x + half.x, terrain_center.x + terrain_half.x) - maxf(center.x - half.x, terrain_center.x - terrain_half.x)
			var gap: float = (terrain_center.y - terrain_half.y) - (center.y + half.y)
			if overlap >= half.x and gap >= -6.0 and gap <= 14.0:
				hazard["grounded"] = true
				break


func _preview_grid_lines(rect: Rect2, origin: Vector2) -> PackedVector2Array:
	# Screen-space spacing adapts the world interval to any Bounds/preview scale.
	# Anchor to the real graph origin, but fill the whole map instead of graph limits.
	var lines: PackedVector2Array = PackedVector2Array()
	var first_x: float = rect.position.x + fposmod(origin.x - rect.position.x, PREVIEW_GRID_SPACING)
	var first_y: float = rect.position.y + fposmod(origin.y - rect.position.y, PREVIEW_GRID_SPACING)
	for index: int in range(maxi(0, floori((rect.end.x - first_x) / PREVIEW_GRID_SPACING) + 1)):
		var at: float = first_x + float(index) * PREVIEW_GRID_SPACING
		lines.append(Vector2(at, rect.position.y))
		lines.append(Vector2(at, rect.end.y))
	for index: int in range(maxi(0, floori((rect.end.y - first_y) / PREVIEW_GRID_SPACING) + 1)):
		var at: float = first_y + float(index) * PREVIEW_GRID_SPACING
		lines.append(Vector2(rect.position.x, at))
		lines.append(Vector2(rect.end.x, at))
	return lines


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("#f4efe3"))
	if data == null or not bounds.has_area():
		return
	var scale_factor: float = minf((size.x - 20) / bounds.size.x, (size.y - 20) / bounds.size.y)
	var offset: Vector2 = (size - bounds.size * scale_factor) * 0.5
	var rect: Rect2 = Rect2(offset, bounds.size * scale_factor)
	draw_rect(rect, Color("#8c928f"), false, 1.0)
	var origin: Vector2 = offset + (data.graph_origin - bounds.position) * scale_factor
	var grid_lines: PackedVector2Array = _preview_grid_lines(rect, origin)
	for index: int in range(0, grid_lines.size(), 2):
		draw_line(grid_lines[index], grid_lines[index + 1], Color("#ddd6c8"))
	# Collision-sized markers were reduced to 2px and lost their identity at preview scale.
	# Keep positions exact; give entities a readable minimum icon size above terrain.
	for terrain_pass: bool in [true, false]:
		for shape: Dictionary in shapes:
			var kind: String = shape["kind"]
			if (kind == "terrain") != terrain_pass: continue
			if kind == "orbit_path":
				var points: PackedVector2Array = PackedVector2Array()
				for point: Vector2 in shape["points"]:
					points.append(offset + (point - bounds.position) * scale_factor)
				draw_polyline(points, Color(0.93, 0.48, 0.47, 0.45), 1.0, true)
				continue
			var at: Vector2 = offset + ((shape["position"] as Vector2) - bounds.position) * scale_factor
			var extent: Vector2 = (shape["size"] as Vector2) * scale_factor
			if kind == "hazard" and not bool(shape["circle"]) and not bool(shape.get("grounded", true)):
				_draw_barrier(at, extent)
				continue
			_draw_entity(kind, at, extent, SP_KIND_COLORS.get(kind, shape["color"]) as Color, bool(shape["circle"]))
			if kind == "blink_point":
				draw_string(ThemeDB.fallback_font, at + Vector2(-5, -11), shape["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#eba672"))


## Floating static hazard: Navy posts with a Coral zigzag, like the World barrier.
func _draw_barrier(at: Vector2, extent: Vector2) -> void:
	var size_now: Vector2 = extent.max(Vector2(14, 8))
	var half: Vector2 = size_now * 0.5
	var post: float = maxf(2.0, size_now.x * 0.14)
	draw_rect(Rect2(at - half + Vector2(post, 1), Vector2(size_now.x - post * 2.0, size_now.y - 2)), Color(0.88, 0.38, 0.31, 0.3))
	var points: PackedVector2Array = PackedVector2Array()
	var steps: int = maxi(3, int(size_now.x / 5.0))
	for index: int in range(steps + 1):
		var x: float = lerpf(-half.x + post, half.x - post, float(index) / float(steps))
		points.append(at + Vector2(x, (half.y - 2.0) * (0.0 if index == 0 or index == steps else (1.0 if index % 2 == 0 else -1.0))))
	draw_polyline(points, Color("#e0604f"), 1.5, true)
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(at + Vector2(side * half.x - (0.0 if side < 0.0 else post), -half.y), Vector2(post, size_now.y)), Color("#21384f"))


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
		"blink_point":
			draw_arc(at, maxf(7.0, extent.x * 0.5), 0, TAU, 24, color, 1.5, true)
		"hazard", "moving_hazard":
			if circle:
				draw_circle(at, maxf(7.0, extent.x*0.5), color)
				draw_line(at-Vector2(2, 2), at+Vector2(2, 2), Color("#0b1420"), 1.0)
				draw_line(at+Vector2(-2, 2), at+Vector2(2, -2), Color("#0b1420"), 1.0)
			else:
				var width: float = maxf(10.0, extent.x)
				var height: float = maxf(8.0, extent.y)
				if width > height * 3.0 or height > width * 3.0:
					draw_rect(Rect2(at - Vector2(width, height) * 0.5, Vector2(width, height)), color) # A spike strip.
				else:
					draw_colored_polygon(PackedVector2Array([at+Vector2(-width/2, height/2), at+Vector2(0, -height/2), at+Vector2(width/2, height/2)]), color)
		"differentiate", "integrate", "gravity":
			draw_circle(at, 9.0, Color("#0b1420"))
			draw_arc(at, 9.0, 0, TAU, 24, color, 1.0)
			var symbol: String = "D" if kind == "differentiate" else ("∫" if kind == "integrate" else "↓")
			draw_string(ThemeDB.fallback_font, at+Vector2(-4, 5), symbol, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color)
		_:
			extent = extent.max(Vector2(2, 2))
			draw_rect(Rect2(at-extent*0.5, extent), color)
