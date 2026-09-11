extends "res://scripts/hazard.gd"

# A positive/negative distance selects right/left or down/up from the placed node.
@export_enum("Horizontal", "Vertical") var movement_axis: int = 0
@export var travel_distance: float = 180.0
@export_range(0.0, 240.0) var move_speed: float = 75.0

var start_position: Vector2 = Vector2.ZERO
var elapsed: float = 0.0
var gameplay_enabled: bool = false


func _ready() -> void:
	super._ready()
	start_position = position
	add_to_group("moving_hazards")
	add_to_group("attempt_resettable")


func _physics_process(delta: float) -> void:
	if not gameplay_enabled or is_zero_approx(travel_distance):
		return
	elapsed += delta
	var distance: float = pingpong(elapsed * move_speed, absf(travel_distance)) * signf(travel_distance)
	var direction: Vector2 = Vector2.RIGHT if movement_axis == 0 else Vector2.DOWN
	position = start_position + direction * distance


func set_gameplay_enabled(enabled: bool) -> void:
	gameplay_enabled = enabled


func reset_for_attempt() -> void:
	elapsed = 0.0
	position = start_position
