extends SceneTree
## T5-M3 thesis measurement (2026-10-27): GraphPlatform.build_graph on x 0..20 for
## sample steps h = 0.05 / 0.1 / 0.2 / 0.5. Per function and h: collision segment
## count, build time (mean / min / max over REPS runs after WARMUP), and the largest
## vertical gap between each segment and the true curve (px, 200 checks per segment).
## The game uses h = 0.1 (graph_platform.gd sample_step). Game code is not changed.
## godot_test.ps1 -Test tests/measure/m3_terrain.gd -Full

const GRAPH_SCENE: PackedScene = preload("res://scenes/graph_platform.tscn")
const FUNCTIONS: Array[String] = ["0.25x", "0.04(x-10)^2+1", "1.5sin(0.5x)", "3.8exp(-(x-10)^2/12)", "tan(0.0628x)"]
const STEPS: Array[float] = [0.05, 0.1, 0.2, 0.5]
const WARMUP: int = 5
const REPS: int = 100
const CHECKS: int = 200


func _init() -> void:
	_run.call_deferred()


func _segments(graph: GraphPlatform) -> Array[SegmentShape2D]:
	var list: Array[SegmentShape2D] = []
	for child: Node in graph.get_node("StaticBody2D").get_children():
		list.append((child as CollisionShape2D).shape as SegmentShape2D)
	return list


func _run() -> void:
	var memory: Dictionary = OS.get_memory_info()
	print("M3 PC | cpu=", OS.get_processor_name(), " | threads=", OS.get_processor_count(), " | ram_gb=%.1f" % (float(memory.get("physical", 0)) / 1073741824.0),
		" | os=", OS.get_name(), " ", OS.get_version(), " | godot=", Engine.get_version_info()["string"], " | headless=", DisplayServer.get_name())
	print("M3 | function | h | segments | mean_ms | min_ms | max_ms | max_vertical_error_px")
	for formula: String in FUNCTIONS:
		var curve: MathFormula = MathFormula.new()
		curve.compile(formula)
		for step: float in STEPS:
			var graph: GraphPlatform = GRAPH_SCENE.instantiate() as GraphPlatform
			graph.x_min = 0.0
			graph.x_max = 20.0
			graph.sample_step = step
			graph.formula = formula
			root.add_child(graph)
			await process_frame
			var times: Array[float] = []
			for rep: int in range(WARMUP + REPS):
				var start: int = Time.get_ticks_usec()
				graph.build_graph()
				var used: float = float(Time.get_ticks_usec() - start) / 1000.0
				if rep >= WARMUP:
					times.append(used)
				await process_frame # Let the freed old segments go before the next run.
			var segments: Array[SegmentShape2D] = _segments(graph)
			var worst: float = 0.0
			var unit: float = graph.pixels_per_unit
			for segment: SegmentShape2D in segments:
				for check: int in range(CHECKS + 1):
					var point: Vector2 = segment.a.lerp(segment.b, float(check) / float(CHECKS))
					var true_y: float = -curve.evaluate(point.x / unit) * unit
					worst = maxf(worst, absf(point.y - true_y))
			var total: float = 0.0
			for value: float in times:
				total += value
			print("M3 | %s | %.2f | %d | %.4f | %.4f | %.4f | %.4f" % [formula, step, segments.size(), total / times.size(), times.min(), times.max(), worst])
			graph.queue_free()
			await process_frame
	print("M3 DONE reps=", REPS, " warmup=", WARMUP)
	quit(0)
