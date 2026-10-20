extends "res://scripts/moving_hazard.gd"
## T1-H (user 2026-10-20): a laser fixed in one place that is off for a while,
## then on for a while (Blink moves between points instead). The emitters blink
## for WARNING seconds before it comes on. It only hurts while on. The cycle
## starts over with each attempt; `phase_offset` shifts it.

@export var on_time: float = 1.5
@export var off_time: float = 1.5
@export var phase_offset: float = 0.0 # Seconds into the cycle when the attempt starts.
@export var beam_length: float = 160.0 # Between the emitters' inner faces.
@export var vertical: bool = false

const WARNING: float = 0.5
const BEAM_WIDTH: float = 12.0
const POST: Vector2 = Vector2(12, 22) # One emitter.
const BEAM: Color = Color("#e0604f")
const CORE: Color = Color("#f5aaa0")
const NAVY: Color = Color("#21384f")
const WARN_LIGHT: Color = Color("#edc76b")

var _was_on: bool = false


func _ready() -> void:
	travel_distance = 0.0 # Never moves.
	super._ready()
	var shape: RectangleShape2D = RectangleShape2D.new()
	shape.size = Vector2(BEAM_WIDTH, beam_length) if vertical else Vector2(beam_length, BEAM_WIDTH)
	$CollisionShape2D.shape = shape
	reset_for_attempt()
	set_gameplay_enabled(false)


func cycle_time() -> float:
	return fposmod(elapsed + phase_offset, maxf(0.1, on_time + off_time))


func is_on() -> bool:
	return cycle_time() >= off_time


func is_warning() -> bool:
	var t: float = cycle_time()
	return t < off_time and t >= off_time - WARNING


func _physics_process(delta: float) -> void:
	if not gameplay_enabled:
		return
	elapsed += delta
	var on: bool = is_on()
	if on != _was_on:
		_was_on = on
		_sync_collision.call_deferred()
	queue_redraw()
	if on and not get_tree().paused:
		# A body already standing in the beam when it comes on is hit too.
		for body: Node2D in get_overlapping_bodies():
			_on_body_entered(body)


func _sync_collision() -> void:
	$CollisionShape2D.disabled = not (gameplay_enabled and is_on())


func set_gameplay_enabled(enabled: bool) -> void:
	super.set_gameplay_enabled(enabled)
	_was_on = is_on()
	_sync_collision.call_deferred()
	queue_redraw()


func reset_for_attempt() -> void:
	super.reset_for_attempt()
	_was_on = is_on()
	_sync_collision.call_deferred()
	queue_redraw()


func _on_body_entered(body: Node2D) -> void:
	if not gameplay_enabled or not is_on() or get_tree().paused:
		return
	super._on_body_entered(body)


## Calm colours (T1-H: the old laser glared): a soft beam with a pale core,
## no flicker; off shows the emitters and a faint dotted path, the warning
## brightens the dots and blinks their lights.
func _draw() -> void:
	if vertical:
		draw_set_transform(Vector2.ZERO, PI * 0.5, Vector2.ONE)
	var half: float = beam_length * 0.5
	var on: bool = gameplay_enabled and is_on()
	if on:
		draw_rect(Rect2(-half, -BEAM_WIDTH * 0.5, beam_length, BEAM_WIDTH), Color(BEAM, 0.35))
		draw_rect(Rect2(-half, -1.5, beam_length, 3.0), Color(CORE, 0.85))
	else: # Its path stays dotted while off, in EDIT and on the clear screen too (T1-H review).
		var dash: float = -half
		var faint: float = 0.35 if gameplay_enabled and is_warning() else 0.18
		while dash < half:
			draw_rect(Rect2(dash, -1.0, minf(8.0, half - dash), 2.0), Color(BEAM, faint))
			dash += 16.0
	var blink: bool = gameplay_enabled and is_warning() and int(cycle_time() * 8.0) % 2 == 0
	for side: float in [-1.0, 1.0]:
		var face: float = side * half
		var post: Rect2 = Rect2(face - (POST.x if side < 0.0 else 0.0), -POST.y * 0.5, POST.x, POST.y)
		draw_rect(post, NAVY)
		var light: Color = BEAM if on else (WARN_LIGHT if blink else Color(CORE, 0.45))
		draw_rect(Rect2(face - (4.0 if side < 0.0 else 0.0), -4.0, 4.0, 8.0), light)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
