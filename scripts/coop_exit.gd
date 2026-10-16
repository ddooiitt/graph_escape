extends "res://scripts/exit.gd"
## Multiplayer puzzle exit (MPZ-0): one per player, only its owner enters it.

const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")

@export_range(1, 2) var owner_slot: int = 1
var stage: Node

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _draw() -> void:
	# A Warm door in its owner's color over the same 30x60 Area; shape unchanged.
	var door: Rect2 = Rect2(Vector2(-15, -30), Vector2(30, 60))
	var color: Color = PALETTE.owner_color(owner_slot)
	draw_rect(door, Color("fff6e4"))
	draw_rect(door.grow(-5), Color(color, 0.45))
	draw_rect(door, color.darkened(0.3), false, 3.0)
	draw_string(ThemeDB.fallback_font, Vector2(-11, -36), "P%d" % owner_slot, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, color.darkened(0.35))
	draw_line(Vector2(-6, 0), Vector2(6, 0), Color("21384f"), 2.0)
	draw_line(Vector2(1, -5), Vector2(6, 0), Color("21384f"), 2.0)
	draw_line(Vector2(1, 5), Vector2(6, 0), Color("21384f"), 2.0)

func _on_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("objective_contact", self, body, "")
