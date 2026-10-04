extends Area2D

@export var item_id: StringName = &"differentiate"
@export var display_text: String = "d/dx"

var collected: bool = false


func _ready() -> void:
	add_to_group("attempt_resettable")
	body_entered.connect(_on_body_entered)
	queue_redraw()


func _draw() -> void:
	var item_color: Color = Color(0.65, 0.4, 1.0)
	if item_id == &"integrate":
		item_color = Color(0.18, 0.85, 0.83)
	elif item_id == &"gravity":
		item_color = Color(1.0, 0.58, 0.18)
	draw_circle(Vector2.ZERO, 18.0, item_color)
	draw_arc(Vector2.ZERO, 18.0, 0.0, TAU, 32, item_color.lightened(0.3), 2.0)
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
	get_node("/root/GameAudio").play_sound(&"item_pickup")
	visible = false
	set_deferred("monitoring", false)


func reset_for_attempt() -> void:
	collected = false
	visible = true
	set_deferred("monitoring", true)
