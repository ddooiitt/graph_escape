extends Control
## Snapshot a detached Stage scene. No Stage callbacks, physics, or processing run.

var bounds: Rect2
var data: StageData
var shapes: Array[Dictionary] = []
var barrier_style: int = 0
const PREVIEW_GRID_SPACING: float = 16.0
# SP map palette (Ivory coordinate space + Warm World); Co-op overrides _draw.
const SP_KIND_COLORS: Dictionary = {
	"terrain": Color("#c4895a"), "hazard": Color("#e0604f"), "moving_hazard": Color("#e0604f"),
	"exit": Color("#2c9a8a"),
}


func _init() -> void:
	clip_contents = true


func set_stage(stage: EscapeStage) -> void:
	# Floating hazard style of the World (stage_13_entity_visual.gd): Stage N % 3.
	var found: RegExMatch = RegEx.create_from_string("^Stage([0-9]+)$").search(String(stage.name))
	barrier_style = int(found.get_string(1)) % 3 if found != null else 0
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
	var own_path: String = (node.get_script() as Script).resource_path if node is Node2D and node.get_script() != null else ""
	if own_path.ends_with("periodic_laser.gd") or own_path.ends_with("falling_rock.gd"):
		# T1-H: their shapes are made in _ready from the exports.
		var length: float = float(node.get("beam_length")) if own_path.ends_with("periodic_laser.gd") else 0.0
		var size: Vector2 = Vector2(48, 56) if length <= 0.0 else (Vector2(12, length) if bool(node.get("vertical")) else Vector2(length, 12))
		# T3-F8: drawn like the World (emitters + beam, the hanging rock), not as a saw.
		var drawn: String = "laser" if length > 0.0 else "falling_rock"
		shapes.append({"position": transform.origin, "size": size * transform.get_scale().abs(), "color": Color("#ee7a78"), "circle": false, "kind": drawn, "source": String(node.name)})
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
			if kind == "terrain": # The World's light walkable top edge (T2-A3).
				var top: float = at.y - maxf(extent.y, 2.0) * 0.5
				draw_line(Vector2(at.x - extent.x * 0.5, top + 1.0), Vector2(at.x + extent.x * 0.5, top + 1.0), Color("#e9c290"), 2.0)
			if kind == "blink_point":
				draw_string(ThemeDB.fallback_font, at + Vector2(-5, -11), shape["label"], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#eba672"))


## Floating static hazard in its Stage's World picture (T2-A3): Stage N % 3 is
## 0 electric barrier (first frame), 1 thorn pillar, 2 spike column.
func _draw_barrier(at: Vector2, extent: Vector2) -> void:
	match barrier_style:
		1:
			_draw_upright(_art("thorn_pillar"), at, extent, 12)
		2:
			_draw_upright(_art("spike_column"), at, extent, 0)
		_:
			_draw_upright(_art("barrier_red_0"), at, extent, 12)


## A 16 px wide upright picture along the footprint's long side, as wide as its
## thickness: `cap` rows at each end once, the rows between repeated (the same
## layout as the World's _draw_upright_art, at preview scale).
func _draw_upright(texture: Texture2D, at: Vector2, extent: Vector2, cap: int) -> void:
	var tall: bool = extent.y > extent.x # The World's rule and turn (review R2/R3).
	var length: float = maxf(extent.y if tall else extent.x, 6.0)
	var pixel: float = maxf(extent.x if tall else extent.y, 4.0) / float(texture.get_width())
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_set_transform(at, 0.0 if tall else -PI * 0.5, Vector2.ONE * pixel)
	var half_width: float = texture.get_width() * 0.5
	var height: float = float(texture.get_height())
	var span: float = length / pixel
	var end: float = minf(float(cap), span * 0.5)
	if end > 0.0:
		draw_texture_rect_region(texture, Rect2(-half_width, -span * 0.5, half_width * 2.0, end), Rect2(0, 0, half_width * 2.0, end))
		draw_texture_rect_region(texture, Rect2(-half_width, span * 0.5 - end, half_width * 2.0, end), Rect2(0, height - end, half_width * 2.0, end))
	var middle: float = height - cap * 2.0
	var y: float = -span * 0.5 + end
	while y < span * 0.5 - end - 0.01:
		var piece: float = minf(middle, span * 0.5 - end - y)
		draw_texture_rect_region(texture, Rect2(-half_width, y, half_width * 2.0, piece), Rect2(0, cap, half_width * 2.0, piece))
		y += piece
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


const PREVIEW_ART_DIR: String = "res://assets/sprites/world/"
var _preview_art: Dictionary = {}


## Pixel pictures of the World (UI-6/7, 2026-10-17): the preview shows the
## same coin, door, player, items and spikes as the Stage itself.
func _art(picture: String) -> Texture2D:
	if not _preview_art.has(picture):
		_preview_art[picture] = load(PREVIEW_ART_DIR + picture + ".png")
	return _preview_art[picture]


func _draw_art(picture: String, at: Vector2, size: Vector2) -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect(_art(picture), Rect2(at - size * 0.5, size), false)


func _draw_entity(kind: String, at: Vector2, extent: Vector2, color: Color, circle: bool) -> void:
	match kind:
		"coin":
			var side: float = maxf(14.0, extent.x * 1.3)
			_draw_art("coin_single", at, Vector2(side, side))
			return
		"player":
			var player_side: float = maxf(14.0, extent.x * 1.2)
			_draw_art("player_single", at, Vector2(player_side, player_side))
			return
		"exit":
			var door_width: float = maxf(12.0, extent.x * 1.1)
			_draw_art("door_single", at, Vector2(door_width, door_width * 1.5))
			return
		"differentiate", "integrate", "gravity":
			var item: String = {"differentiate": "item_derivative", "integrate": "item_integral", "gravity": "item_gravity"}[kind]
			_draw_art(item, at, Vector2(20, 20))
			return
		"falling_rock": # periodic_laser.gd / falling_rock.gd look (T3-F8): the hanging rock picture.
			_draw_art("falling_rock_0", at, extent.max(Vector2(12, 14)))
			return
		"laser": # Calm beam between two navy emitters (periodic_laser.gd _draw, on).
			var tall: bool = extent.y > extent.x
			var beam: Vector2 = extent.max(Vector2(3, 3))
			draw_rect(Rect2(at - beam * 0.5, beam), Color("#e0604f", 0.35))
			var core: Vector2 = Vector2(maxf(1.0, beam.x * 0.25), beam.y) if tall else Vector2(beam.x, maxf(1.0, beam.y * 0.25))
			draw_rect(Rect2(at - core * 0.5, core), Color("#f5aaa0", 0.85))
			for side: float in [-1.0, 1.0]: # Emitter boxes outside each end, 1.8 beam widths across.
				var end: Vector2 = at + (Vector2(0, side * beam.y * 0.5) if tall else Vector2(side * beam.x * 0.5, 0))
				var box: Vector2 = Vector2(beam.x * 1.8, beam.x) if tall else Vector2(beam.y, beam.y * 1.8)
				var corner: Vector2 = end - Vector2(box.x * 0.5, 0.0 if side > 0.0 else box.y) if tall else end - Vector2(0.0 if side > 0.0 else box.x, box.y * 0.5)
				draw_rect(Rect2(corner, box), Color("#21384f"))
			return
		"moving_hazard": # The world's saw picture, first frame (R4-12C, review R1).
			var hazard_side: float = maxf(16.0, extent.x)
			_draw_art("saw_0", at, Vector2(hazard_side, hazard_side))
			return
	match kind:
		"blink_point":
			draw_arc(at, maxf(7.0, extent.x * 0.5), 0, TAU, 24, color, 1.5, true)
		"hazard":
			if circle:
				var round_side: float = maxf(16.0, extent.x)
				_draw_art("saw_0", at, Vector2(round_side, round_side))
				return
			var rect: Rect2 = Rect2(at - extent.max(Vector2(10, 8)) * 0.5, extent.max(Vector2(10, 8)))
			if rect.size.y > rect.size.x * 2.0: # An upright spike wall: the spike column picture (T2-A3).
				_draw_upright(_art("spike_column"), at, rect.size, 0)
				return
			# Spike tiles along the strip (the World's spike picture).
			texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			var tile: float = clampf(minf(rect.size.x, rect.size.y), 8.0, 16.0)
			var spikes: Texture2D = _art("spikes")
			var side: float = float(spikes.get_height()) # Square picture of any size (R4-13A: 32 px).
			var x: float = rect.position.x
			while x < rect.end.x - 0.5:
				var w: float = minf(tile, rect.end.x - x)
				draw_texture_rect_region(spikes, Rect2(Vector2(x, rect.end.y - tile), Vector2(w, tile)), Rect2(0, 0, side * w / tile, side))
				x += tile
		_:
			extent = extent.max(Vector2(2, 2))
			draw_rect(Rect2(at-extent*0.5, extent), color)
