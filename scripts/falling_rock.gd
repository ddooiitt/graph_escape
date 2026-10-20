extends "res://scripts/moving_hazard.gd"
## T1-H (user 2026-10-20): a rock hanging from above. When the player comes
## within `trigger_half` px sideways (anywhere below), it shakes for SHAKE_TIME,
## then falls and breaks on the ground or a Graph; REST_TIME later it hangs
## again. Walking straight on is caught: step in, back off, pass while it is gone.

@export var trigger_half: float = 90.0

const SHAKE_TIME: float = 0.4
const FALL_GRAVITY: float = 1200.0
const REST_TIME: float = 2.5
const TRIGGER_DEPTH: float = 500.0 # Not for a player far down on another level.
const FALL_LIMIT: float = 1400.0 # Gone below this far under its hook.
const SIZE: Vector2 = Vector2(40, 46) # Hit box (the 5 px grace comes off at run time).
const HANG_ART: Texture2D = preload("res://assets/sprites/world/falling_rock_0.png")
const FALL_ART: Texture2D = preload("res://assets/sprites/world/falling_rock_1.png")
const TERRAIN_MASK: int = 1 # Ground bodies and confirmed Graphs.

enum State { HANG, SHAKE, FALL, GONE }
var state: State = State.HANG
var timer: float = 0.0
var speed: float = 0.0
var art: Sprite2D


func _ready() -> void:
	travel_distance = 0.0 # Moves only by falling.
	super._ready()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = SIZE
	$CollisionShape2D.shape = shape
	art = Sprite2D.new()
	art.name = "RockArt"
	art.texture = HANG_ART
	art.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	art.scale = Vector2.ONE * 2.0 # 24 × 28 art at 2×.
	add_child(art)
	reset_for_attempt()
	set_gameplay_enabled(false)


func _physics_process(delta: float) -> void:
	if not gameplay_enabled:
		return
	match state:
		State.HANG:
			var player: Node2D = _player()
			if player != null and absf(player.global_position.x - global_position.x) <= trigger_half and player.global_position.y > global_position.y and player.global_position.y - global_position.y < TRIGGER_DEPTH:
				_set_state(State.SHAKE)
		State.SHAKE:
			timer += delta
			art.position.x = sin(timer * 60.0) * 2.0
			if timer >= SHAKE_TIME:
				_set_state(State.FALL)
		State.FALL:
			speed += FALL_GRAVITY * delta
			var next: Vector2 = global_position + Vector2.DOWN * speed * delta
			var query: PhysicsRayQueryParameters2D = PhysicsRayQueryParameters2D.create(global_position + Vector2(0, SIZE.y * 0.5), next + Vector2(0, SIZE.y * 0.5), TERRAIN_MASK)
			var player: CollisionObject2D = _player() as CollisionObject2D
			if player != null:
				var skip: Array[RID] = [player.get_rid()]
				query.exclude = skip # The body is on layer 1 too: it is hit, not landed on.
			if not get_world_2d().direct_space_state.intersect_ray(query).is_empty() or position.y - start_position.y > FALL_LIMIT:
				_set_state(State.GONE) # Broke on the ground or a Graph.
			else:
				global_position = next
		State.GONE:
			timer += delta
			if timer >= REST_TIME:
				_set_state(State.HANG)


func _player() -> Node2D:
	for body: Node in get_tree().get_nodes_in_group("player"):
		if body is Node2D:
			return body as Node2D
	return null


func _set_state(next: State) -> void:
	state = next
	timer = 0.0
	if next == State.HANG:
		position = start_position
		speed = 0.0
	art.position = Vector2.ZERO
	art.texture = FALL_ART if next == State.FALL else HANG_ART
	visible = next != State.GONE
	_sync_collision.call_deferred()


func _sync_collision() -> void:
	$CollisionShape2D.disabled = not (gameplay_enabled and state != State.GONE)


func set_gameplay_enabled(enabled: bool) -> void:
	super.set_gameplay_enabled(enabled)
	_sync_collision.call_deferred()


func reset_for_attempt() -> void:
	super.reset_for_attempt()
	_set_state(State.HANG)


func _on_body_entered(body: Node2D) -> void:
	if not gameplay_enabled or state == State.GONE or get_tree().paused:
		return
	super._on_body_entered(body)
