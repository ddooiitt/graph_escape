extends "res://scripts/coin.gd"
## Multiplayer puzzle coin (MPZ-0): only its owner collects it (user decision);
## both players' coins add up to one team score. Drawn as a pixel coin in the
## owner's color (user feedback 2026-10-16): the R4 coin_p1 / coin_p2 picture
## since R4-12C (2026-10-20), same 25 px size as the old hand-made one.

const SIZE: float = 25.2 # Screen size (was 14 pixels x 1.8).
# Preloaded: a texture first loaded inside _draw showed as a white square.
const PICTURES: Array[Texture2D] = [preload("res://assets/sprites/world/coin_p1.png"), preload("res://assets/sprites/world/coin_p2.png")]

@export var coin_id: String = ""
@export_range(1, 2) var owner_slot: int = 1
var stage: Node

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	queue_redraw()

func _draw() -> void:
	draw_texture_rect(PICTURES[clampi(owner_slot, 1, 2) - 1], Rect2(-Vector2.ONE * SIZE * 0.5, Vector2.ONE * SIZE), false)

func _on_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("objective_contact", self, body, coin_id)

func present_collected(value: bool, host_monitoring: bool) -> void:
	collected = value
	visible = not collected
	set_deferred("monitoring", host_monitoring and not collected)
