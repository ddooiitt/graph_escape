extends "res://scripts/moving_hazard.gd"
## Center is in the parent's coordinates. Collision never follows the guide width.

@export var orbit_center: Vector2 = Vector2.ZERO
@export_range(0.0, 1000.0) var orbit_radius: float = 65.0
@export var start_angle_degrees: float = 90.0
@export_enum("Clockwise", "Counterclockwise") var orbit_direction: int = 0
@export_range(0.1, 120.0) var orbit_period: float = 6.0

var guides: Array[Line2D] = []


func _ready() -> void:
	super._ready()
	for radius: float in [maxf(0.0, orbit_radius - 19.0), orbit_radius, orbit_radius + 19.0]:
		var guide: Line2D = Line2D.new()
		guide.name = "OrbitGuide%d" % guides.size()
		guide.width = 1.0
		guide.default_color = Color("#ee7a78")
		guide.default_color.a = 0.55 if guides.size() == 1 else 0.25
		guide.z_index = -1
		for index: int in range(65):
			guide.add_point(Vector2.from_angle(TAU * float(index) / 64.0) * radius)
		add_child(guide)
		guides.append(guide)
	reset_for_attempt()
	set_gameplay_enabled(false)


func orbit_position(time: float) -> Vector2:
	var direction: float = 1.0 if orbit_direction == 0 else -1.0
	var angle: float = deg_to_rad(start_angle_degrees) + direction * TAU * time / maxf(0.1, orbit_period)
	return orbit_center + Vector2.from_angle(angle) * maxf(0.0, orbit_radius)


func _physics_process(delta: float) -> void:
	if not gameplay_enabled:
		return
	elapsed = fposmod(elapsed + delta, maxf(0.1, orbit_period))
	position = orbit_position(elapsed)
	_update_guides()


func _update_guides() -> void:
	for guide: Line2D in guides:
		guide.position = orbit_center - position


func set_gameplay_enabled(enabled: bool) -> void:
	super.set_gameplay_enabled(enabled)
	# Deferred shape changes are safe during body_entered/Death/Clear callbacks.
	$CollisionShape2D.set_deferred("disabled", not enabled)


func reset_for_attempt() -> void:
	elapsed = 0.0
	position = orbit_position(0.0)
	_update_guides()


func _on_body_entered(body: Node2D) -> void:
	if not gameplay_enabled or get_tree().paused:
		return
	super._on_body_entered(body)
