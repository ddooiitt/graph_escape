extends RefCounted
## Adventure world pictures (UI-5, 2026-10-17): pixel PNGs from
## tools/pixel_icons, shared by the single and multiplayer adventure stages.
## Drawing only — collision shapes and sizes stay where the stages put them.

const DIR: String = "res://assets/sprites/world/"
const NAVY: Color = Color("21384f")


## A sharp pixel picture `width` px wide, centred on `at` (height keeps the ratio).
static func sprite(picture: String, width: float, at: Vector2 = Vector2.ZERO) -> Sprite2D:
	var node: Sprite2D = Sprite2D.new()
	node.name = "Art_" + picture
	node.texture = load(DIR + picture + ".png") as Texture2D
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.position = at
	if node.texture != null:
		node.scale = Vector2.ONE * width / node.texture.get_width()
	return node


## Ground / wall look: a lighter top band and a navy edge over the plain fill.
## With a world `theme` ("w1": grass over soil, R4 sample 2026-10-20) the pixel
## tiles cover the fill instead (drawing only, the body and shape stay).
static func dress_solid(body: Node2D, size: Vector2, color: Color, theme: String = "") -> void:
	if not theme.is_empty() and _dress_tiles(body, size, theme):
		return
	if size.x >= 24.0 and size.y >= 16.0:
		var band: ColorRect = ColorRect.new()
		band.position = -size * 0.5
		band.size = Vector2(size.x, minf(8.0, size.y * 0.25))
		band.color = color.lightened(0.28)
		band.mouse_filter = Control.MOUSE_FILTER_IGNORE
		body.add_child(band)
	var edge: ReferenceRect = ReferenceRect.new()
	edge.position = -size * 0.5
	edge.size = size
	edge.border_color = Color(NAVY, 0.55)
	edge.border_width = 2.0
	edge.editor_only = false
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(edge)


## Tiles at 3x (one 16 px tile = 48 px; the adventure camera is zoomed out): a 64 px nine-patch (16 px corners and
## edges, 32 px middle repeated) for ground and walls, a 48 x 10 ledge for
## strips under 40 px tall. A length that is not a whole number of middle
## tiles cuts the last one (a small seam in the soil specks). False when the
## theme has no tiles.
const TILE_SCALE: float = 3.0


static func _dress_tiles(body: Node2D, size: Vector2, theme: String) -> bool:
	var thin: bool = size.y < 40.0
	var texture: Texture2D = load(DIR + "tile_%s%s.png" % [theme, "_ledge" if thin else ""]) as Texture2D
	if texture == null:
		return false
	var tiles: NinePatchRect = NinePatchRect.new()
	tiles.name = "Tiles" # The multiplayer stage dims it in dark zones (R4-12B).
	tiles.texture = texture
	tiles.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tiles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pixel: float = size.y / 10.0 if thin else TILE_SCALE # The 10 px ledge fills the strip's height (20 px → 2x, 30 px → 3x; review R4-2).
	var texels: Vector2 = size / pixel # Texture pixels.
	var side: int = mini(16, floori(texels.x * 0.5))
	tiles.patch_margin_left = side
	tiles.patch_margin_right = side
	if thin:
		tiles.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	else:
		var cap: int = mini(16, floori(texels.y * 0.5))
		tiles.patch_margin_top = cap
		tiles.patch_margin_bottom = cap
		tiles.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE
	tiles.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	tiles.position = -size * 0.5
	tiles.size = texels
	tiles.scale = Vector2.ONE * pixel
	for plain: Node in body.get_children():
		if plain is ColorRect:
			(plain as ColorRect).visible = false # The rounded tile corners show the world, not the flat fill (review R4-2).
	body.add_child(tiles)
	return true


## Spike strip picture (R4-12B, 2026-10-20) over a trap of `size`, centred on
## the trap. Standing: the 12-row strip fills the trap, teeth in its top half as
## the old polygon teeth were. Hanging: only the teeth and one base row, upside
## down, tips at the bottom edge as before. Drawing only; the hit box stays.
## T2-A1 (user 2026-10-20: a "||" seam): the width in picture pixels is snapped
## to whole 8 px teeth and the middle tiles unsqueezed; the leftover goes into
## the horizontal scale. T2-A2: a hanging strip with `world` > 0 gets that
## world's earth clump above it (outside the trap), so it hangs from something.
static func spike_strip(size: Vector2, hanging: bool, world: int = 0) -> Node2D:
	var holder: Node2D = Node2D.new()
	holder.name = "Art_spike_strip"
	var teeth: Node2D = Node2D.new()
	teeth.scale.y = -1.0 if hanging else 1.0
	holder.add_child(teeth)
	var region: Rect2 = Rect2(0, 1, 48, 6) if hanging else Rect2(0, 0, 48, 12)
	var pixel: float = size.y / region.size.y
	var width: int = _whole_teeth(size.x / pixel)
	var stretch: Vector2 = Vector2(size.x / float(width), pixel)
	var strip: NinePatchRect = _strip_patch("spike_strip", region, width)
	strip.position = -size * 0.5
	strip.size = Vector2(width, region.size.y)
	strip.scale = stretch
	teeth.add_child(strip)
	if hanging and world > 0:
		var clump: NinePatchRect = _strip_patch("spike_clump_w%d" % clampi(world, 1, 3), Rect2(0, 0, 48, 8), width)
		clump.position = Vector2(-size.x * 0.5, -size.y * 0.5 - 8.0 * pixel)
		clump.size = Vector2(width, 8)
		clump.scale = stretch
		holder.add_child(clump)
	return holder


## T2-D5 (user 2026-10-20): the earth above a floating hanging strip is a
## real half block (24 px = half a 48 px tile) the players can stand on.
const SPIKE_LEDGE_HEIGHT: float = 24.0


## Drawn with the world's half-block picture (`world/half_block_w1..3`, a
## 48 x 8 strip: 16 px ends, the middle tiled), its top = the collision top.
static func spike_ledge(rect: Rect2, world: int) -> StaticBody2D:
	var body: StaticBody2D = StaticBody2D.new()
	body.position = Vector2(rect.get_center().x, rect.position.y - SPIKE_LEDGE_HEIGHT * 0.5)
	var size: Vector2 = Vector2(rect.size.x, SPIKE_LEDGE_HEIGHT)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var texture: Texture2D = load(DIR + "half_block_w%d.png" % clampi(world, 1, 3)) as Texture2D
	if texture == null:
		return body
	var pixel: float = SPIKE_LEDGE_HEIGHT / float(texture.get_height()) # 3 for the 8 px picture, like the ground tiles.
	var width: int = maxi(1, roundi(size.x / pixel))
	var picture: NinePatchRect = NinePatchRect.new()
	picture.name = "HalfBlock"
	picture.texture = texture
	picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	picture.patch_margin_left = mini(16, width / 2)
	picture.patch_margin_right = mini(16, width / 2)
	picture.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	picture.position = -size * 0.5
	picture.size = Vector2(width, texture.get_height())
	picture.scale = Vector2(size.x / float(width), pixel)
	body.add_child(picture)
	return body


## The clump world for a hanging strip: 0 (no clump) when a solid's bottom
## already meets the strip's top, so the clump does not cover a ceiling (review R1).
static func clump_world(rect: Rect2, solids: Array, world: int) -> int:
	for solid: Rect2 in solids:
		var overlap: float = minf(rect.end.x, solid.end.x) - maxf(rect.position.x, solid.position.x)
		if overlap > 0.0 and absf(solid.end.y - rect.position.y) <= 2.0:
			return 0
	return world


## A 48 px wide strip picture region as a 9-patch `width` picture pixels long:
## 16 px ends (or half the width) and the middle tiled whole.
static func _strip_patch(picture: String, region: Rect2, width: int) -> NinePatchRect:
	var patch: NinePatchRect = NinePatchRect.new()
	patch.texture = load(DIR + picture + ".png") as Texture2D
	patch.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	patch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	patch.region_rect = region
	var side: int = mini(16, width / 2)
	patch.patch_margin_left = side
	patch.patch_margin_right = side
	patch.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE
	patch.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_STRETCH
	return patch


## Picture width snapped to whole teeth: 16 px ends plus 8 px teeth between
## (the picture's middle tile is two teeth), at least the two ends.
static func _whole_teeth(texels: float) -> int:
	if texels < 32.0:
		return maxi(16, 8 * roundi(texels / 8.0))
	return 32 + 8 * maxi(0, roundi((texels - 32.0) / 8.0))


## Spike strip: a navy outline along the red teeth (child of the teeth, so a
## flipped ceiling strip flips with them).
static func outline_teeth(teeth: Polygon2D, closed: bool = false) -> void:
	var line: Line2D = Line2D.new()
	line.points = teeth.polygon
	line.closed = closed
	line.width = 2.0
	line.default_color = NAVY
	line.joint_mode = Line2D.LINE_JOINT_SHARP
	teeth.add_child(line)


## Pressure plate top: navy edge that moves with it; a grey base stays below.
static func dress_plate(area: Node2D, top: ColorRect, width: float) -> void:
	var base: ColorRect = ColorRect.new()
	base.position = Vector2(-width * 0.5 - 4.0, -3.0)
	base.size = Vector2(width + 8.0, 3.0)
	base.color = Color("8c928f")
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	area.add_child(base)
	var edge: ReferenceRect = ReferenceRect.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.border_color = NAVY
	edge.border_width = 2.0
	edge.editor_only = false
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.add_child(edge)


## Gate block: white with red stripes and a navy edge, all children of the
## gate visual so its fade (open) applies to the whole picture.
static func dress_gate(visual: ColorRect) -> void:
	var size: Vector2 = visual.size
	var y: float = 0.0
	while y < size.y:
		var stripe: ColorRect = ColorRect.new()
		stripe.position = Vector2(0, y)
		stripe.size = Vector2(size.x, minf(12.0, size.y - y))
		stripe.color = Color("e0604f")
		stripe.mouse_filter = Control.MOUSE_FILTER_IGNORE
		visual.add_child(stripe)
		y += 24.0
	var edge: ReferenceRect = ReferenceRect.new()
	edge.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	edge.border_color = NAVY
	edge.border_width = 3.0
	edge.editor_only = false
	edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	visual.add_child(edge)


const PIXEL: float = 3.0 # One art pixel on screen for stretched pieces.


## A stretched piece (gate, plate): the 9-patch keeps its rim `margin` art
## pixels thick and tiles the middle, at any size. `rect` is in parent space.
static func patch(picture: String, rect: Rect2, margin: int) -> NinePatchRect:
	var node: NinePatchRect = NinePatchRect.new()
	node.name = "Art_" + picture
	node.texture = load(DIR + picture + ".png") as Texture2D
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.patch_margin_left = margin
	node.patch_margin_right = margin
	node.patch_margin_top = margin
	node.patch_margin_bottom = margin
	node.axis_stretch_horizontal = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	node.axis_stretch_vertical = NinePatchRect.AXIS_STRETCH_MODE_TILE_FIT
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.scale = Vector2.ONE * PIXEL
	node.position = rect.position
	node.size = rect.size / PIXEL
	return node


## Electric tower of any height: feet at `ground`, cap at `top`, the lattice
## tiled between (all pictures, 48 px wide; the art may be any width — R4-13B
## uses 32 px pictures, so the scale comes from the picture).
static func tower(parent: Node, ground: Vector2, top: Vector2) -> void:
	var width: float = 16.0 * PIXEL
	var cap: AnimatedSprite2D = _tower_cap(width, top + Vector2(0, 12))
	var feet: Sprite2D = sprite("tower_base", width, ground + Vector2(0, -width * 0.5))
	var from_y: float = top.y + 12.0 + width * 0.5
	var to_y: float = ground.y - width
	if to_y > from_y:
		var lattice: TextureRect = TextureRect.new()
		lattice.name = "Art_tower_mid"
		lattice.texture = load(DIR + "tower_mid.png") as Texture2D
		lattice.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		lattice.stretch_mode = TextureRect.STRETCH_TILE
		lattice.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		lattice.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var art: float = float(lattice.texture.get_width())
		lattice.scale = Vector2.ONE * width / art
		lattice.position = Vector2(ground.x - width * 0.5, from_y)
		lattice.size = Vector2(art, (to_y - from_y) * art / width)
		parent.add_child(lattice)
	parent.add_child(feet)
	parent.add_child(cap)


## Shield arc as a pixel-style line: a navy rim behind a mint band, square ends.
static func style_arc(arc: Line2D, color: Color = Color("73e0cc")) -> void:
	arc.width = 6.0
	arc.default_color = color
	arc.begin_cap_mode = Line2D.LINE_CAP_NONE
	arc.end_cap_mode = Line2D.LINE_CAP_NONE
	var rim: Line2D = Line2D.new()
	rim.name = "Rim"
	rim.points = arc.points
	rim.width = 11.0
	rim.default_color = NAVY
	rim.show_behind_parent = true
	arc.add_child(rim)


## Navy rim behind any line (bomb launcher barrel and the like); it follows
## later point changes only if the caller copies them, so use it on fixed lines.
static func rim(line: Line2D, extra: float = 6.0) -> void:
	var back: Line2D = Line2D.new()
	back.name = "Rim"
	back.points = line.points
	back.width = line.width + extra
	back.default_color = NAVY
	back.show_behind_parent = true
	line.add_child(back)


## Looping pixel animation from frames `<picture>_0`, `<picture>_1`, ... (UI-7).
static func animated(picture: String, frames: int, width: float, fps: float = 6.0) -> AnimatedSprite2D:
	var set: SpriteFrames = SpriteFrames.new()
	set.set_animation_speed(&"default", fps)
	set.set_animation_loop(&"default", true)
	for index: int in range(frames):
		set.add_frame(&"default", load(DIR + "%s_%d.png" % [picture, index]) as Texture2D)
	var node: AnimatedSprite2D = AnimatedSprite2D.new()
	node.name = "Art_" + picture
	node.sprite_frames = set
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	var first: Texture2D = set.get_frame_texture(&"default", 0)
	if first != null:
		node.scale = Vector2.ONE * width / first.get_width()
	node.play(&"default")
	return node



## Death picture (R4-12D, 2026-10-20) left where a body died: the cube
## breaking on spikes ("spike", 5 frames of 48 px) or shocked ("shock", 6 of
## 32 px), played once, then gone. `body_scale` = screen px per art px of that
## body (the frame centre is the body centre). Drawing only: the respawn is not
## delayed, the body is already back at its start.
static func death_burst(parent: Node, at: Vector2, kind: String, slot: int, body_scale: float) -> void:
	if parent == null:
		return
	var shock: bool = kind == "shock"
	var picture: AnimatedSprite2D = animated("death_%s_p%d" % ["shock" if shock else "spike", clampi(slot, 1, 2)], 6 if shock else 5, (32.0 if shock else 48.0) * body_scale, 12.0)
	picture.name = "DeathBurst"
	picture.sprite_frames.set_animation_loop(&"default", false)
	picture.animation_finished.connect(picture.queue_free)
	picture.position = at
	picture.z_index = 3
	parent.add_child(picture)


## Tower cap: still while unpowered, sparking while powered (UI-7).
static func _tower_cap(width: float, at: Vector2) -> AnimatedSprite2D:
	var frames: SpriteFrames = SpriteFrames.new()
	frames.add_animation(&"off")
	frames.add_frame(&"off", load(DIR + "tower_top.png") as Texture2D)
	frames.add_animation(&"on")
	frames.set_animation_speed(&"on", 8.0)
	frames.add_frame(&"on", load(DIR + "tower_on_0.png") as Texture2D)
	frames.add_frame(&"on", load(DIR + "tower_on_1.png") as Texture2D)
	frames.remove_animation(&"default")
	var node: AnimatedSprite2D = AnimatedSprite2D.new()
	node.name = "Art_tower_cap"
	node.sprite_frames = frames
	node.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	node.scale = Vector2.ONE * width / float(frames.get_frame_texture(&"off", 0).get_width())
	node.position = at
	node.play(&"off")
	return node


## Tower power shown on its cap (call where the tower ring is recoloured).
static func set_powered(tower_node: Node, on: bool) -> void:
	var cap: AnimatedSprite2D = tower_node.get_node_or_null("Art_tower_cap") as AnimatedSprite2D
	if cap != null and cap.animation != (&"on" if on else &"off"):
		cap.play(&"on" if on else &"off")


## Lever picture swap with a small pop when it actually flips (UI-7).
static func set_lever(art_on: Node2D, art_off: Node2D, on: bool) -> void:
	if art_on.visible == on:
		return
	art_on.visible = on
	art_off.visible = not on
	var shown: Node2D = art_on if on else art_off
	# R5-3: remember the real size; a flip within the pop must not keep the squash.
	var rest: Vector2 = shown.get_meta("rest_scale", shown.scale)
	shown.set_meta("rest_scale", rest)
	if shown.has_meta("pop"): # get_meta with a null default still errors when missing.
		var running: Tween = shown.get_meta("pop") as Tween
		if running != null and running.is_valid():
			running.kill()
	shown.scale = Vector2(rest.x * 1.2, rest.y * 0.8)
	var pop: Tween = shown.create_tween()
	pop.tween_property(shown, "scale", rest, 0.18).set_trans(Tween.TRANS_BACK)
	shown.set_meta("pop", pop)


## Key guide fades while a body is under it on screen (UX-4): it never hides
## the world there. `bodies` are world nodes; drawing only.
static func fade_guide(guide: Control, bodies: Array, delta: float, base_alpha: float = 0.82) -> void:
	if guide == null or not guide.visible:
		return
	if bool(guide.get_meta("folded", false)): # The small folded tab never fades (user 2026-10-20).
		guide.modulate.a = move_toward(guide.modulate.a, base_alpha, delta * 4.0)
		return
	var area: Rect2 = guide.get_global_rect().grow(70.0)
	var near: bool = false
	for body: Variant in bodies:
		if body is CanvasItem and is_instance_valid(body) and (body as CanvasItem).is_visible_in_tree():
			near = near or area.has_point((body as CanvasItem).get_global_transform_with_canvas().origin)
	var target: float = 0.15 if near else base_alpha
	guide.modulate.a = move_toward(guide.modulate.a, target, delta * 4.0)


# R3-3 (UI list 16, user decision 2026-10-20): the key guide shows for a few
# seconds when a zone starts, then folds into a small tab; the guide key (K by
# default, in the key settings) opens or folds it, and that choice stays.
const GUIDE_OPEN_MSEC: int = 6000
static var guide_choice: String = "auto" # "auto" | "open" | "closed"


static func guide_folded(since_msec: int) -> bool:
	return guide_choice == "closed" or (guide_choice == "auto" and Time.get_ticks_msec() - since_msec > GUIDE_OPEN_MSEC)


static func toggle_guide(since_msec: int) -> void:
	guide_choice = "open" if guide_folded(since_msec) else "closed"


## The full lines (child "Text") or the small tab (child "Folded", made here).
static func show_guide(guide: PanelContainer, folded: bool, key_name: String) -> void:
	if guide == null:
		return
	var full: Control = guide.get_node_or_null("Text") as Control
	var small: Label = guide.get_node_or_null("Folded") as Label
	if small == null:
		small = Label.new()
		small.name = "Folded"
		small.add_theme_font_size_override("font_size", 20)
		small.add_theme_color_override("font_color", Color("21384f"))
		small.hide()
		guide.add_child(small)
	small.text = "%s  키 안내" % key_name
	if full == null or (small.visible == folded and full.visible != folded):
		return
	full.visible = not folded
	small.visible = folded
	guide.set_meta("folded", folded)
	guide.reset_size()


## A world-space hint label stays on screen: its text (centred in the label)
## is pulled in from the camera's left and right edges (UI list 9).
static func keep_in_view(label: Control, camera: Camera2D, margin: float = 10.0) -> void:
	if label == null or camera == null or not label.visible:
		return
	var half_view: float = camera.get_viewport_rect().size.x * 0.5 / camera.zoom.x
	var center_x: float = camera.get_screen_center_position().x
	var half_text: float = minf(label.get_minimum_size().x, label.size.x) * 0.5
	var text_center: float = label.position.x + label.size.x * 0.5
	var low: float = center_x - half_view + margin + half_text
	var high: float = center_x + half_view - margin - half_text
	if low <= high:
		label.position.x += clampf(text_center, low, high) - text_center
