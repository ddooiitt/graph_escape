extends Area2D

@export var item_id: StringName = &"differentiate"
@export var display_text: String = "d/dx"

var collected: bool = false


func _ready() -> void:
	add_to_group("attempt_resettable")
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, 18.0, Color(0.65, 0.4, 1.0))
	draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 32, Color(0.9, 0.8, 1.0), 2.0)
	draw_string(ThemeDB.fallback_font, Vector2(-15.0, 5.0), display_text,
		HORIZONTAL_ALIGNMENT_LEFT, -1.0, 13, Color.WHITE)


func _on_body_entered(body: Node2D) -> void:
	if collected or not body.is_in_group("player"):
		return
	if not body.has_method("add_math_item"):
		return
	if not bool(body.call("add_math_item", item_id)):
		return
	collected = true
	visible = false
	set_deferred("monitoring", false)


func reset_for_attempt() -> void:
	collected = false
	visible = true
	set_deferred("monitoring", true)
