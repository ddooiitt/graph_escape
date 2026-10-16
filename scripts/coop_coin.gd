extends "res://scripts/coin.gd"
## Multiplayer puzzle coin (MPZ-0): only its owner collects it (user decision);
## both players' coins add up to one team score. Drawn as a pixel coin in the
## owner's color (user feedback 2026-10-16), made here pixel by pixel.

const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const GRID: int = 14 # Pixels across.
const PIXEL: float = 1.8 # Screen size of one pixel (about a 25 px coin).

@export var coin_id: String = ""
@export_range(1, 2) var owner_slot: int = 1
var stage: Node

func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	body_entered.connect(_on_body_entered)
	queue_redraw()

func _draw() -> void:
	var base: Color = PALETTE.owner_color(owner_slot)
	var outline: Color = base.darkened(0.55)
	var shade: Color = base.darkened(0.22)
	var face: Color = base.lightened(0.18)
	var shine: Color = base.lightened(0.65)
	var half: float = GRID * 0.5
	for y: int in range(GRID):
		for x: int in range(GRID):
			var d: float = Vector2(x + 0.5 - half, y + 0.5 - half).length()
			if d > half:
				continue
			var color: Color
			if d > half - 1.0:
				color = outline
			elif d > half - 2.2:
				# Rim: lit on the upper left, shaded on the lower right.
				color = shine if x + y < GRID - 5 else (shade if x + y > GRID + 3 else base)
			elif d > half - 3.2:
				color = shade # Inner ring.
			else:
				color = face
				if x == int(half) - 1 and y >= int(half) - 2 and y <= int(half) + 1:
					color = shine # A small upright glint in the middle.
			draw_rect(Rect2(Vector2(x - half, y - half) * PIXEL, Vector2.ONE * PIXEL), color)

func _on_body_entered(body: Node2D) -> void:
	if stage != null:
		stage.call("objective_contact", self, body, coin_id)

func present_collected(value: bool, host_monitoring: bool) -> void:
	collected = value
	visible = not collected
	set_deferred("monitoring", host_monitoring and not collected)
