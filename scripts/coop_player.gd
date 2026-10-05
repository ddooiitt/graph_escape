extends "res://scripts/player.gd"

const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")

var slot: int = 0
var authoritative: bool = false
var snapshot_grounded: bool = false

func _ready() -> void:
	super._ready()
	remove_from_group("player") # SP Coin/Item/Exit callbacks do not own Co-op bodies.
	add_to_group("coop_players")
	visual.color = PALETTE.owner_color(slot)
	var label: Label = Label.new()
	label.text = "P%d" % slot
	label.position = Vector2(-13, -39)
	label.add_theme_font_size_override("font_size", 18)
	label.add_theme_color_override("font_color", PALETTE.TEXT)
	add_child(label)
	# Same rectangle and Graph mask; bodies do not obstruct each other in this
	# baseline. Player-to-Player collision policy remains a later stage decision.
	gameplay_enabled = authoritative
	player_shape.set_deferred("disabled", not authoritative)
	set_deferred("collision_layer", 2 if authoritative else 0)
	set_deferred("collision_mask", 1 if authoritative else 0)

func _physics_process(_delta: float) -> void:
	pass # Only the Co-op Stage on Host calls simulate(), exactly once per tick.

func simulate(delta: float, axis: float, jump_requested: bool) -> void:
	if authoritative and gameplay_enabled:
		_step_movement(delta, axis, jump_requested)

func apply_snapshot(state: Dictionary) -> void:
	if authoritative:
		return
	position = Vector2(state["position"][0], state["position"][1])
	velocity = Vector2(state["velocity"][0], state["velocity"][1])
	snapshot_grounded = state["grounded"]
	visual.rotation = state["rotation"]

func physical_state(sequence: int) -> Dictionary:
	return {"slot": slot, "position": [position.x, position.y], "velocity": [velocity.x, velocity.y], "grounded": is_on_floor(), "rotation": visual.rotation, "input_sequence": sequence}
