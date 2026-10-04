extends "res://scripts/moving_hazard.gd"
## Fixed points are in the parent's coordinates, independent of the body's phase.

@export var spawn_points: PackedVector2Array = PackedVector2Array([Vector2.ZERO, Vector2(150, 0), Vector2(300, 0)])

const HIDDEN_TIME: float = 1.5
const WARNING_TIME: float = 1.0
const ACTIVE_TIME: float = 1.25
const ENTITY_VISUAL: GDScript = preload("res://scripts/stage_13_entity_visual.gd")
enum Phase { HIDDEN, WARNING, ACTIVE }
var phase: Phase = Phase.HIDDEN
var point_index: int = 0
var body_visual: Node2D


func _ready() -> void:
	super._ready()
	body_visual = ENTITY_VISUAL.new() as Node2D
	body_visual.name = "WorldVisual"
	body_visual.set("kind", &"moving_hazard")
	body_visual.set("extent", Vector2(38, 38))
	add_child(body_visual)
	reset_for_attempt()
	set_gameplay_enabled(false)


func phase_duration() -> float:
	return ACTIVE_TIME if phase == Phase.ACTIVE else (WARNING_TIME if phase == Phase.WARNING else HIDDEN_TIME)


func _physics_process(delta: float) -> void:
	if not gameplay_enabled:
		return
	elapsed += delta
	while elapsed + 0.000001 >= phase_duration():
		elapsed = maxf(0.0, elapsed - phase_duration())
		if phase == Phase.ACTIVE:
			phase = Phase.HIDDEN
			point_index = (point_index + 1) % maxi(1, spawn_points.size())
			position = spawn_points[point_index] if not spawn_points.is_empty() else start_position
		else:
			phase = Phase.WARNING if phase == Phase.HIDDEN else Phase.ACTIVE
		_sync_collision.call_deferred()
	_sync_visual()
	if _contact_enabled():
		# Covers a stationary body already present when the shape becomes active.
		for body: Node2D in get_overlapping_bodies():
			_on_body_entered(body)


func _contact_enabled() -> bool:
	return gameplay_enabled and phase == Phase.ACTIVE and not get_tree().paused


func _sync_collision() -> void:
	# Read current state at commit time: queued changes from an old phase cannot arm it.
	$CollisionShape2D.disabled = not (gameplay_enabled and phase == Phase.ACTIVE)


func set_gameplay_enabled(enabled: bool) -> void:
	super.set_gameplay_enabled(enabled)
	_sync_collision.call_deferred()
	_sync_visual()


func reset_for_attempt() -> void:
	point_index = 0
	phase = Phase.HIDDEN
	elapsed = 0.0
	position = spawn_points[0] if not spawn_points.is_empty() else start_position
	_sync_collision.call_deferred()
	_sync_visual()


func _sync_visual() -> void:
	if is_instance_valid(body_visual):
		body_visual.visible = phase == Phase.ACTIVE
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not _contact_enabled() or not overlaps_body(body):
		return
	super._on_body_entered(body)


func _draw() -> void:
	var font: Font = ThemeDB.fallback_font
	for index: int in range(spawn_points.size()):
		var at: Vector2 = spawn_points[index] - position
		draw_arc(at, 19.0, 0, TAU, 32, Color(0.93, 0.65, 0.45, 0.35), 1.0, true)
		draw_string(font, at + Vector2(-5, -26), String.chr(65 + index), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#8fa8bd"))
	if phase == Phase.WARNING:
		draw_circle(Vector2.ZERO, 19.0, Color(0.93, 0.65, 0.45, 0.18))
		draw_arc(Vector2.ZERO, 19.0, 0, TAU, 32, Color("#eba672"), 2.0, true)
		draw_string(font, Vector2(-5, 6), "!", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("#eba672"))
		draw_string(font, Vector2(-18, 37), "%.1fs" % maxf(0.0, WARNING_TIME - elapsed), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#eba672"))
	var next_index: int = (point_index + 1) % maxi(1, spawn_points.size()) if phase == Phase.ACTIVE else point_index
	if not spawn_points.is_empty():
		draw_string(font, spawn_points[next_index] - position + Vector2(-24, -42), "NEXT " + String.chr(65 + next_index), HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color("#eba672"))
