extends SceneTree
## T2-D5: every floating hanging spike strip (single and multiplayer
## Adventure, both sections) gets a 24 px solid ledge above it. The ledge must
## not cut into other ground and must leave room to walk over it.

const ART: GDScript = preload("res://scripts/adventure_art.gd")
const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const SP: GDScript = preload("res://scripts/single_adventure_rules.gd")
const ROOM: float = 60.0 # A 30 px body plus a hop.

var failures: Array[String] = []
var ledges: int = 0


func _init() -> void:
	_run.call_deferred()


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)


func _zone(where: String, traps: Array, solids: Array) -> void:
	for rect: Rect2 in traps:
		if rect.end.y >= 600.0 or rect.size.x < rect.size.y or ART.clump_world(rect, solids, 1) == 0:
			continue # Not a floating hanging pixel strip.
		ledges += 1
		var ledge: StaticBody2D = ART.spike_ledge(rect, 1)
		var size: Vector2 = ((ledge.get_child(0) as CollisionShape2D).shape as RectangleShape2D).size
		var top: Rect2 = Rect2(ledge.position - size * 0.5, size)
		var picture: NinePatchRect = ledge.get_node_or_null("HalfBlock") as NinePatchRect
		_check(picture != null and is_equal_approx(picture.position.y, -size.y * 0.5) and is_equal_approx(picture.size.y * picture.scale.y, size.y) and is_equal_approx(picture.size.x * picture.scale.x, size.x), "%s: the half-block picture covers the ledge exactly" % where)
		ledge.free()
		_check(is_equal_approx(top.end.y, rect.position.y) and is_equal_approx(top.size.x, rect.size.x) and is_equal_approx(top.size.y, ART.SPIKE_LEDGE_HEIGHT), "%s: the ledge sits right on the strip, as wide (%s)" % [where, str(top)])
		var room: float = top.position.y
		for solid: Rect2 in solids:
			_check(not solid.intersects(top), "%s: the ledge %s cuts into ground %s" % [where, str(top), str(solid)])
			if solid.end.y <= top.position.y and minf(solid.end.x, top.end.x) > maxf(solid.position.x, top.position.x):
				room = minf(room, top.position.y - solid.end.y)
		_check(room >= ROOM, "%s: only %.0f px over the ledge %s" % [where, room, str(top)])


func _run() -> void:
	for stage: String in ["1-1", "1-2", "1-3", "1-4", "1-5", "1-6", "dev"]:
		var zones: Array[Dictionary] = SP.zones(stage)
		for index: int in range(zones.size()):
			_zone("SP %s zone %d" % [stage, index + 1], zones[index].get("traps", []), zones[index].get("solids", []))
	RULES.set_section_a_only(false)
	for stage: int in range(1, RULES.STAGE_COUNT + 1):
		for zone_id: String in RULES.zone_ids(stage):
			var layout: Dictionary = RULES.zone_layout(zone_id)
			_zone("MP %s" % zone_id, layout.get("traps", []), layout.get("solids", []))
	_check(ledges == 9, "Nine floating hanging strips get a ledge (found %d)" % ledges)
	if failures.is_empty():
		print("SPIKE LEDGE VALIDATION PASSED (%d ledges)" % ledges)
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
