extends SceneTree
## Puzzle difficulty pass (2026-10-19): Stages 5, 11, 13-16 gate walls; R2 (2026-10-20) 6, 7 and 9.
## Bug-like checks only (user rule 2026-10-19: the user plays for difficulty/clear).
## The hint example routes stay clear of hazards and platforms, walls stay inside the
## grid (no drawing over the HUD), filler walls leave easy routes and jumps free,
## arrow keys work, and old saves still extend to 16 Stages. Constant-line counts are
## printed for information only. Real input routes for 5/11: stage_minor_layout.

const HAZARD_SCRIPT: GDScript = preload("res://scripts/hazard.gd")
const BODY: float = 0.6
const HALF_WIDTH: float = 0.3

var failures: Array[String] = []


func _check(condition: bool, label: String) -> void:
	if not condition:
		failures.append(label)


func _formula(source: String) -> MathFormula:
	var parser: MathFormula = MathFormula.new()
	_check(parser.compile(source), "Formula compiles: " + source)
	return parser


## Hazard rectangles in math units (x0, y0, x1, y1); prefix = only nodes named so.
func _hazards(stage: Node2D, data: StageData, prefix: String = "") -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for child: Node in stage.get_children():
		if child.get_script() != HAZARD_SCRIPT or not String(child.name).begins_with(prefix):
			continue
		var node: Node2D = child as Node2D
		var half: Vector2 = Vector2(60, 15) * node.scale.abs()
		var a: Vector2 = data.stage_to_math_position(node.position - half)
		var b: Vector2 = data.stage_to_math_position(node.position + half)
		rects.append(Rect2(minf(a.x, b.x), minf(a.y, b.y), absf(b.x - a.x), absf(b.y - a.y)))
	return rects


## Platform rectangles (StaticBody2D), shrunk a little so standing on one is no hit.
func _grounds(stage: Node2D, data: StageData, prefix: String = "") -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for child: Node in stage.get_children():
		if child is not StaticBody2D or not String(child.name).begins_with(prefix):
			continue
		var shape: CollisionShape2D = child.get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape == null or shape.shape is not RectangleShape2D:
			continue
		var half: Vector2 = (shape.shape as RectangleShape2D).size * 0.5
		var a: Vector2 = data.stage_to_math_position((child as Node2D).position - half)
		var b: Vector2 = data.stage_to_math_position((child as Node2D).position + half)
		rects.append(Rect2(minf(a.x, b.x), minf(a.y, b.y), absf(b.x - a.x), absf(b.y - a.y)).grow(-0.08))
	return rects


func _body_hits(rects: Array[Rect2], x: float, y: float, inverted: bool) -> bool:
	var low: float = y - BODY if inverted else y
	var body: Rect2 = Rect2(x - HALF_WIDTH, low + 0.01, HALF_WIDTH * 2.0, BODY - 0.02)
	for rect: Rect2 in rects:
		if rect.intersects(body):
			return true
	return false


## route = [formula, x min, x max, inverted]; spans = [x min, x max, inverted, lowest useful y]
## (a constant must fail over each span; empty = one span per route).
func _check_stage(number: int, routes: Array, spans: Array = []) -> void:
	var stage: Node2D = (load("res://stages/stage_%d.tscn" % number) as PackedScene).instantiate() as Node2D
	var data: StageData = stage.get("data") as StageData
	var rects: Array[Rect2] = _hazards(stage, data)
	for block: Rect2 in _grounds(stage, data, "WallBlock"):
		rects.append(block.grow(0.08)) # T3-F5: short wall pieces became solid blocks; they still block a body.
	_check(rects.size() >= 10, "Stage %d has dense gate walls (%d pieces)" % [number, rects.size()])
	for route: Array in routes:
		var parser: MathFormula = _formula(String(route[0]))
		var low: float = float(route[1])
		var high: float = float(route[2])
		var inverted: bool = bool(route[3])
		var clear: bool = true
		var x: float = low
		while x <= high:
			if _body_hits(rects, x, parser.evaluate(x), inverted):
				clear = false
				print("  Stage %d %s hits a hazard at x=%.2f" % [number, route[0], x])
				break
			x += 0.05
		_check(clear, "Stage %d example route clears the walls: %s" % [number, route[0]])
		var grounds: Array[Rect2] = _grounds(stage, data)
		x = low + 0.35 # Route ends meet their start/landing platforms by design.
		while x <= high - 0.35:
			if _body_hits(grounds, x, parser.evaluate(x), inverted):
				_check(false, "Stage %d example route %s passes through a platform at x=%.2f" % [number, route[0], x])
				break
			x += 0.05
	if spans.is_empty():
		for route: Array in routes:
			spans.append([route[1], route[2], route[3], -INF])
	var pieces: int = 0
	for span: Array in spans:
		var span_pieces: int = _constant_pieces(rects, data, float(span[0]), float(span[1]), bool(span[2]), float(span[3]))
		print("  Stage %d span x %.1f..%.1f%s: %d constant pieces" % [number, span[0], span[1], " (inverted)" if span[2] else "", span_pieces])
		pieces += span_pieces
	var grid: Rect2 = Rect2(data.graph_x_min, data.graph_y_min, data.graph_x_max - data.graph_x_min, data.graph_y_max - data.graph_y_min).grow(0.05)
	for rect: Rect2 in rects:
		_check(grid.encloses(rect), "Stage %d hazard stays inside the grid (%s)" % [number, rect])
	print("STAGE ", number, " hazards=", rects.size(), " routes=", routes.size(), " constant pieces=", pieces, " max graphs=", data.max_graph_count)
	stage.free()


## Fewest constant lines (each over its own x range) that pass the walls in a span.
## Walls stop at the grid edge, so only bodies inside the grid count.
func _constant_pieces(rects: Array[Rect2], data: StageData, low: float, high: float, inverted: bool, lowest: float) -> int:
	var all: Array[float] = []
	var c: float = maxf(data.graph_y_min + (BODY if inverted else 0.0), lowest)
	while c <= data.graph_y_max - (0.0 if inverted else BODY):
		all.append(c)
		c += 0.05
	var pieces: int = 1
	var alive: Array[float] = all.duplicate()
	var x: float = low
	while x <= high:
		var still: Array[float] = alive.filter(func(value: float) -> bool: return not _body_hits(rects, x, value, inverted))
		if still.is_empty():
			pieces += 1
			still = all.filter(func(value: float) -> bool: return not _body_hits(rects, x, value, inverted))
		alive = still
		x += 0.05
	return pieces


func _check_easy(number: int, routes: Array) -> void:
	var stage: Node2D = (load("res://stages/stage_%d.tscn" % number) as PackedScene).instantiate() as Node2D
	var data: StageData = stage.get("data") as StageData
	var rects: Array[Rect2] = _hazards(stage, data, "FillWall") # The old hazards keep their own timing rules.
	var fillers: int = 0
	for child: Node in stage.get_children():
		if String(child.name).begins_with("FillWall"):
			fillers += 1
	_check(fillers >= 3, "Stage %d has filler walls (%d)" % [number, fillers])
	for route: Array in routes:
		var parser: MathFormula = _formula(String(route[0]))
		var x: float = float(route[1])
		while x <= float(route[2]):
			var y: float = parser.evaluate(x)
			# Jump room too: the body plus a full jump (about 2.1) stays clear.
			if _body_hits(rects, x, y, false) or _body_hits(rects, x, y + 2.1, false):
				_check(false, "Stage %d easy route %s stays clear at x=%.2f" % [number, route[0], x])
				break
			x += 0.05
	print("EASY STAGE ", number, " fillers=", fillers)
	stage.free()


## EDIT: ← → / ↑ ↓ pick the previous/next Graph in the list (user request 2026-10-19).
func _editor_arrows() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var editor: Node = main.get_node("GraphEditor")
	editor.set("initial_stage_index", 13)
	root.add_child(main)
	await process_frame
	await process_frame
	editor.call("_apply_hint_graph", 1) # Two Graphs, A and B.
	editor.call("_select_graph", 0)
	var picked: Array[int] = []
	for keycode: Key in [KEY_RIGHT, KEY_RIGHT, KEY_LEFT, KEY_DOWN, KEY_UP]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = keycode
		key.pressed = true
		root.push_input(key)
		await process_frame
		picked.append(int(editor.get("selected_graph_index")))
	_check(picked == [1, 0, 1, 0, 1], "Arrow keys cycle the chosen Graph in EDIT: %s" % [picked])
	main.queue_free()
	await process_frame


## Multi puzzle gate walls (2026-10-19): static spike columns stay inside the grid and
## leave every example route (the hints' answers, before and after Items) clear.
func _check_multi() -> void:
	var routes: Dictionary = {
		1: [["0.3x+1.5", 1.5, 18.5, false], ["1", 1.5, 18.5, false]],
		2: [["6-0.28x-1.2*exp(-((x-10)/1.6)^2)", 1.0, 18.5, false], ["1.5+0.33x-1.2*exp(-((x-13)/1.6)^2)", 1.5, 18.5, false]],
		3: [["3+0.25x", 1.0, 18.5, false], ["-0.8x+14.4", 12.0, 19.5, false]],
		4: [["2.5", 1.0, 7.0, false], ["1", 1.0, 15.0, false], ["8", 7.0, 10.0, true]],
		5: [["0.1x+6.5", 2.0, 19.4, false], ["0.8", 2.0, 19.4, false], ["0.1", 2.0, 10.0, false], ["0.8x-1.1", 2.0, 7.5, false]],
		6: [["3", 1.0, 16.0, false], ["-0.8x+14.4", 12.0, 19.5, false]],
	}
	var grid: Rect2 = Rect2(0.0, -1.0, 20.0, 10.0).grow(0.05)
	for number: int in routes:
		var scene: Node = (load("res://scenes/coop_stage_%d.tscn" % number) as PackedScene).instantiate()
		var world: Node = scene.get_node("WorldView/Viewport/World")
		var rects: Array[Rect2] = []
		var gates: int = 0
		for child: Node in world.get_children():
			if child.get_script() != preload("res://scripts/coop_hazard.gd") or float(child.get("travel_distance")) != 0.0:
				continue # Moving hazards are timing, not route blockers.
			var node: Node2D = child as Node2D
			var size: Vector2 = child.get("hazard_size") as Vector2
			if absf(sin(node.rotation)) > 0.5:
				size = Vector2(size.y, size.x)
			var center: Vector2 = Vector2((node.position.x - 120.0) / 50.0, (560.0 - node.position.y) / 50.0)
			var rect: Rect2 = Rect2(center - size / 100.0, size / 50.0)
			rects.append(rect)
			if String(child.name).begins_with("GateWall"):
				gates += 1
				_check(grid.encloses(rect), "Multi %d gate stays inside the grid" % number)
		_check(gates >= 2, "Multi %d has gate walls (%d)" % [number, gates])
		for route: Array in routes[number]:
			var parser: MathFormula = _formula(String(route[0]))
			var x: float = float(route[1])
			while x <= float(route[2]):
				if _body_hits(rects, x, parser.evaluate(x), bool(route[3])):
					_check(false, "Multi %d example route %s is blocked at x=%.2f" % [number, route[0], x])
					break
				x += 0.05
		print("MULTI STAGE ", number, " gate pieces=", gates)
		scene.free()


## Saves from 13/14/15-Stage builds extend to 16 and keep their records (kept from the
## removed stage_14/15/16 route tests; layout independent).
func _save_migration() -> void:
	var progress: GDScript = preload("res://scripts/stage_progress.gd")
	for length: int in [13, 14, 15]:
		var path: String = "res://.godot/puzzle-save-%d.cfg" % length
		var cfg: ConfigFile = ConfigFile.new()
		var records: PackedInt32Array = PackedInt32Array()
		var cleared: PackedInt32Array = PackedInt32Array()
		for i: int in range(length):
			records.append(50 + i)
			cleared.append(i)
		cfg.set_value("progress", "highest_unlocked_stage", length - 1)
		cfg.set_value("progress", "cleared_stages", cleared)
		for key: String in ["best_score_by_stage", "best_coins_by_stage", "coin_totals_by_stage"]:
			cfg.set_value("progress", key, records)
		_check(cfg.save(path) == OK, "Old %d-Stage save fixture" % length)
		var result: Dictionary = progress.load_progress(path)
		_check(int(result["highest_unlocked_stage"]) == length and (result["best_score_by_stage"] as PackedInt32Array).size() == 16, "%d-Stage save extends to 16 and unlocks the next" % length)
		for i: int in range(length):
			for key: String in ["best_score_by_stage", "best_coins_by_stage", "coin_totals_by_stage"]:
				_check(result[key][i] == records[i], "%d-Stage save keeps record %d" % [length, i])
		_check(progress.mark_stage_cleared(length, 7, 7, 100, path) == OK and int(progress.load_progress(path)["best_score_by_stage"][length]) == 100, "New Stage %d record saves and reloads" % (length + 1))


## Stage Select: arrows move the chosen card on the 4-column grid (user request 2026-10-19).
func _select_arrows() -> void:
	var screen: Node = (load("res://scenes/stage_select.tscn") as PackedScene).instantiate()
	root.add_child(screen)
	await process_frame
	screen.call("_preview_stage", 5)
	var picked: Array[int] = []
	for keycode: Key in [KEY_RIGHT, KEY_DOWN, KEY_LEFT, KEY_UP]:
		var key: InputEventKey = InputEventKey.new()
		key.keycode = keycode
		key.pressed = true
		root.push_input(key)
		await process_frame
		picked.append(int(screen.get("selected_stage_index")))
	_check(picked == [6, 10, 9, 5], "Stage Select arrows move the card: %s" % [picked])
	screen.queue_free()
	await process_frame


func _hint_routes(number: int, inverted_slots: Array[int]) -> Array:
	var data: StageData = load("res://stages/stage_%d.tres" % number) as StageData
	var routes: Array = []
	for slot: int in range(data.hint_graphs.size()):
		var parts: PackedStringArray = data.hint_graphs[slot].split("|")
		routes.append([parts[0], float(parts[1]), float(parts[2]), slot in inverted_slots])
	return routes


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	# 5: 0.05x^2, then d/dx on the safe ground.
	var derivative: String = MathDerivative.new().differentiate("0.05x^2")
	_check(not derivative.is_empty(), "Stage 5 example differentiates")
	_check_stage(5, [["0.05x^2", 0.8, 7.3, false], [derivative, 8.9, 19.6, false]], [[0.8, 19.6, false, -INF]])
	# 11: 0.5, then integral with C = -3 on the safe ground.
	var integral: String = MathIntegration.new().integrate("0.5")
	_check(not integral.is_empty(), "Stage 11 example integrates")
	_check_stage(11, [["0.5", 0.0, 6.0, false], ["(%s)-3" % integral, 7.0, 15.6, false]], [[0.0, 15.6, false, -INF]])
	_check_stage(13, _hint_routes(13, [1]))
	_check_stage(14, _hint_routes(14, [1]))
	_check_stage(15, _hint_routes(15, [1]))
	var routes_16: Array = _hint_routes(16, [1])
	# Route C: a lone constant reachable from DownLanding (top 1.5, jump ~2) stays below 3.6,
	# but must reach 4.6 to jump onto Goal (top 6.8), so only A and B need the constant check.
	_check_stage(16, routes_16, [[routes_16[0][1], routes_16[0][2], false, -INF], [routes_16[1][1], routes_16[1][2], true, -INF], [routes_16[2][1], routes_16[2][2], false, 1.5]])
	# R2 (2026-10-20): 7 and 9 gates follow the function family (cosine wave, Gaussian bell).
	# 6: the old merge hazard (x 14.1..15.5) is jumped or passed riding a slope corner
	# (physical route: stage_pair_layout); the static body check skips that stretch.
	_check_stage(6, [["0.35*(x-10.6)+0.35*abs(x-10.6)", 0.0, 13.4, false], ["0.35*(x-10.6)+0.35*abs(x-10.6)", 15.9, 19.6, false]])
	_check_stage(7, [["0.5-1.5*cos(0.6283*x)", 0.0, 20.0, false]])
	_check_stage(9, [["3.8*exp(-((x-10)^2)/12)", 0.0, 20.0, false]])
	# Easy Stages only got wide filler walls: the old example routes stay clear.
	var easy: Dictionary = {
		1: [["0", 0.0, 20.0]], 2: [["0.25x", 0.0, 20.0]],
		3: [["0", 0.0, 15.0], ["0.65*(x-14.6)", 14.6, 20.6]], 4: [["0.038*(x-10)^2-1.9", 0.0, 20.0]],
		8: [["0", 0.0, 10.0], ["0.5*(x-8)", 8.0, 20.6]],
		10: [["0.04x^2-1.05", 0.0, 12.0]], 12: [["0.4*((x-10)+abs(x-10))", 0.0, 20.0]],
	}
	for number: int in easy:
		_check_easy(number, easy[number])
	_check_multi()
	await _editor_arrows()
	_save_migration()
	await _select_arrows()
	print("derivative=", derivative, " integral=", integral)
	if failures.is_empty():
		print("PUZZLE DIFFICULTY VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
