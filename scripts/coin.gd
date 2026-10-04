extends Area2D


const ATTEMPT_RESET_GROUP: StringName = &"attempt_resettable"

@export_range(1, 100) var value: int = 1

var collected: bool = false


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	add_to_group(ATTEMPT_RESET_GROUP)
	add_to_group("coins")
	queue_redraw()


func _draw() -> void:
	# 임시 그래픽
	draw_circle(
		Vector2.ZERO,
		10.0,
		Color(1.0, 0.8, 0.1)
	)


func _on_body_entered(body: Node2D) -> void:
	if collected:
		return

	if not body.is_in_group("player"):
		return

	if not body.has_method("is_gameplay_active") or not bool(body.call("is_gameplay_active")):
		return

	collected = true

	if body.has_method("add_coin"):
		body.call("add_coin", value)
	get_node("/root/GameAudio").play_sound(&"coin")

	_set_active(false)


func reset_for_attempt() -> void:
	collected = false
	_set_active(true)


func _set_active(active: bool) -> void:
	visible = active
	set_deferred("monitoring", active)
