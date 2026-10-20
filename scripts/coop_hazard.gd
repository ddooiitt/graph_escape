extends "res://scripts/moving_hazard.gd"
## Co-op hazard (static when travel_distance is 0). Death is decided only by the
## Host Stage from this real Area2D contact; it triggers the joint reset.

const BASE: Color = Color("#5b3820")
const SPIKE: Color = Color("#e0604f")
@export var hazard_size: Vector2 = Vector2(90, 24)
var stage: Node

func _ready() -> void:
	start_position = position
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_coop_body_entered)
	_apply_hitbox_grace.call_deferred() # T1-A: hits 5 px inside the drawn strip.
	queue_redraw()

func _on_body_entered(_body: Node2D) -> void:
	pass # SP die() lifecycle is not used in Co-op.

func _on_coop_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("hazard_contact", self, body)

func _draw() -> void:
	# Pixel spikes (UI-6): the single puzzle spike tile, repeated along the strip.
	var half: Vector2 = hazard_size * 0.5
	var spikes: Texture2D = load("res://assets/sprites/world/spikes.png") as Texture2D
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var tile: float = hazard_size.y
	var side: float = float(spikes.get_height()) # Square picture of any size (R4-13A: 32 px).
	var x: float = -half.x
	while x < half.x - 0.5:
		var w: float = minf(tile, half.x - x)
		draw_texture_rect_region(spikes, Rect2(Vector2(x, -half.y), Vector2(w, tile)), Rect2(0, 0, side * w / tile, side))
		x += tile


# Shared clock (user request 2026-10-18, Codex audit A01): the position comes
# from the seconds since the attempt started. The Host sends its clock in the
# snapshot and the Client eases toward it, so both screens agree.
var clock: float = 0.0


func _physics_process(delta: float) -> void:
	if not gameplay_enabled:
		return
	clock += delta
	_apply_clock()


func _apply_clock() -> void:
	elapsed = clock
	if is_zero_approx(travel_distance):
		return
	var distance: float = pingpong(clock * move_speed, absf(travel_distance)) * signf(travel_distance)
	position = start_position + (Vector2.RIGHT if movement_axis == 0 else Vector2.DOWN) * distance


## Client: the Host's clock (a big gap jumps, a small one eases in).
func sync_time(host_clock: float) -> void:
	clock = host_clock if absf(host_clock - clock) > 0.25 else lerpf(clock, host_clock, 0.2)
	_apply_clock()


func reset_for_attempt() -> void:
	clock = 0.0
	super.reset_for_attempt()
