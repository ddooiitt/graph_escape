extends "res://scripts/orbit_hazard.gd"
## Multi puzzle orbit hazard (user request 2026-10-18): the single puzzle's
## circling hazard on the shared clock; the Host Stage judges contacts.

var stage: Node
var clock: float = 0.0


func _ready() -> void:
	super._ready()
	collision_layer = 0
	collision_mask = 2
	# R4-12C: the single puzzle's saw picture over the octagon (drawing only).
	var polygon: Polygon2D = get_node_or_null("Polygon2D") as Polygon2D
	if polygon != null:
		polygon.visible = false
	var visual: Node2D = (load("res://scripts/stage_13_entity_visual.gd") as GDScript).new() as Node2D
	visual.name = "WorldVisual"
	visual.set("kind", &"moving_hazard")
	visual.set("extent", Vector2(38, 38))
	add_child(visual)


func _physics_process(delta: float) -> void:
	if not gameplay_enabled:
		return
	clock += delta
	_apply_clock()


func _apply_clock() -> void:
	elapsed = fposmod(clock, maxf(0.1, orbit_period))
	position = orbit_position(elapsed)
	_update_guides()


func sync_time(host_clock: float) -> void:
	clock = host_clock if absf(host_clock - clock) > 0.25 else lerpf(clock, host_clock, 0.2)
	_apply_clock()


func reset_for_attempt() -> void:
	clock = 0.0
	super.reset_for_attempt()


func _on_body_entered(body: Node2D) -> void:
	if gameplay_enabled and stage != null:
		stage.call("hazard_contact", self, body)
