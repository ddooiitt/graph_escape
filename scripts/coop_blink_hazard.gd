extends "res://scripts/blink_hazard.gd"
## Multi puzzle blink hazard (user request 2026-10-18): hidden → warning →
## active at A, B, C… worked out from the shared clock, so a joint reset or a
## late Client shows the same spot and phase. The Host Stage judges contacts.

var stage: Node
var clock: float = 0.0


func _ready() -> void:
	super._ready()
	collision_layer = 0
	collision_mask = 2


func _physics_process(delta: float) -> void:
	if not gameplay_enabled:
		return
	clock += delta
	_apply_clock()
	if monitoring and _contact_enabled(): # Host only: the Client's copy does not monitor.
		for body: Node2D in get_overlapping_bodies():
			_on_body_entered(body) # A body already standing there when it turns on.


func _apply_clock() -> void:
	var cycle: float = HIDDEN_TIME + WARNING_TIME + ACTIVE_TIME
	var round_index: int = floori(clock / cycle)
	var within: float = clock - round_index * cycle
	var was: Phase = phase
	point_index = posmod(round_index, maxi(1, spawn_points.size()))
	if within < HIDDEN_TIME:
		phase = Phase.HIDDEN
		elapsed = within
	elif within < HIDDEN_TIME + WARNING_TIME:
		phase = Phase.WARNING
		elapsed = within - HIDDEN_TIME
	else:
		phase = Phase.ACTIVE
		elapsed = within - HIDDEN_TIME - WARNING_TIME
	position = spawn_points[point_index] if not spawn_points.is_empty() else start_position
	if phase != was:
		_sync_collision.call_deferred()
	_sync_visual()


func sync_time(host_clock: float) -> void:
	clock = host_clock if absf(host_clock - clock) > 0.25 else lerpf(clock, host_clock, 0.2)
	_apply_clock()


func reset_for_attempt() -> void:
	clock = 0.0
	super.reset_for_attempt()


func _on_body_entered(body: Node2D) -> void:
	if _contact_enabled() and overlaps_body(body) and stage != null:
		stage.call("hazard_contact", self, body)
