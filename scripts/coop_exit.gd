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
	# Pixel door in the owner's colour (UI-6) over the same 30x60 Area.
	var color: Color = PALETTE.owner_color(owner_slot)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	draw_texture_rect(load("res://assets/sprites/world/door_p%d.png" % owner_slot) as Texture2D, Rect2(Vector2(-20, -30), Vector2(40, 60)), false)
	draw_string(ThemeDB.fallback_font, Vector2(-11, -36), "P%d" % owner_slot, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color.darkened(0.35))

func _on_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("objective_contact", self, body, "")
