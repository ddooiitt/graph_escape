extends AnimatedSprite2D
## Animated pixel player (UI-7, drawing only). Picks idle / walk / air from how
## far the drawn body moved since the last frame, so it looks the same for the
## local player, the partner (interpolated) and clones — no input, physics or
## network state is read or changed.

const DIR: String = "res://assets/sprites/world/"
const WALK_SPEED: float = 20.0 # px/s along the body's floor.
const AIR_SPEED: float = 55.0 # px/s across it.
const SETTLE_TICKS: int = 3 # A new state must hold this many physics ticks (no flicker).

var _last: Vector2 = Vector2.INF
var _pending_ticks: int = 0
var _pending_animation: StringName = &""


static func make(slot: int) -> AnimatedSprite2D:
	var node: AnimatedSprite2D = (load("res://scripts/pixel_body.gd") as GDScript).new() as AnimatedSprite2D
	node.name = "PixelBody"
	var prefix: String = "p1" if slot == 1 else "p2"
	var base: Texture2D = load(DIR + ("player_single.png" if slot == 1 else "player_p2.png")) as Texture2D
	var frames: SpriteFrames = SpriteFrames.new()
	frames.add_animation(&"idle")
	frames.set_animation_speed(&"idle", 3.0)
	for index: int in range(5):
		frames.add_frame(&"idle", base)
	frames.add_frame(&"idle", load(DIR + prefix + "_blink.png") as Texture2D)
	frames.add_animation(&"walk")
	frames.set_animation_speed(&"walk", 12.0) # R4 cube (2026-10-20): 4 walk frames (was 2 at 8 fps).
	for index: int in range(4):
		frames.add_frame(&"walk", load(DIR + prefix + "_walk_%d.png" % index) as Texture2D)
	frames.add_animation(&"air")
	frames.add_frame(&"air", load(DIR + prefix + "_air.png") as Texture2D)
	frames.remove_animation(&"default")
	node.sprite_frames = frames
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.scale = Vector2.ONE * 34.0 / 16.0
	node.position = Vector2(0, -1)
	node.play(&"idle")
	return node


## Sampled on physics ticks (bodies move there) as a speed, so a fast screen
## never sees "no movement" frames between ticks (Codex review UI-7).
func _physics_process(delta: float) -> void:
	var at: Vector2 = global_position
	if _last == Vector2.INF or delta <= 0.0:
		_last = at
		return
	# Movement in the body's own frame, so gravity flips still read as walking.
	var velocity: Vector2 = (at - _last).rotated(-global_rotation) / delta
	_last = at
	var wanted: StringName = &"idle"
	if absf(velocity.y) > AIR_SPEED:
		wanted = &"air"
	elif absf(velocity.x) > WALK_SPEED:
		wanted = &"walk"
	if absf(velocity.x) > WALK_SPEED:
		flip_h = velocity.x < 0.0
	if wanted == animation:
		_pending_ticks = 0
		return
	if wanted != _pending_animation: # Count only ticks of the same new state (Codex review UI-7).
		_pending_animation = wanted
		_pending_ticks = 0
	_pending_ticks += 1
	if _pending_ticks >= SETTLE_TICKS:
		_pending_ticks = 0
		play(wanted)
