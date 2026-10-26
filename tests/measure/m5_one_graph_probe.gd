extends "res://tests/stage_layout_validation.gd"
## T5-M5 thesis measurement (2026-10-27): can Stages 3 and 8 be cleared with every
## Coin using ONE Graph (★★★, recommended count 1)? Same real-input routes as
## stage_layout_validation, but the two hint lines are joined into one kinked Graph
## (upper envelope via abs). Reports the outcome; game code is not changed.
## godot_test.ps1 -Test tests/measure/m5_one_graph_probe.gd


func _report(label: String, total: int) -> void:
	await _ticks(65)
	var graphs: int = (editor.get("graphs") as Array).size()
	var cleared: bool = bool(editor.get("stage_cleared"))
	var died: bool = int(editor.get("attempt_serial")) != start_serial
	var coins: int = int(player.get("coin_count"))
	var stars: int = int(editor.call("_clear_stars")) if cleared else 0
	print("M5 PROBE ", label, " graphs=", graphs, " coins=", coins, "/", total, " clear=", cleared,
		" death=", died, " score=", (editor.get("last_score") as Dictionary).get("total", -1), " stars=", stars)
	Input.action_release("adv_left")
	Input.action_release("adv_right")
	Input.action_release("jump")
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


func _three_one_graph() -> void:
	await _open(3, ["0.325*((x-14.6)+abs(x-14.6))"])
	await _move_to(270)
	await _let_rock_fall("FallingRock1")
	await _move_to(1000)
	await _jump(-1.0, 25)
	await _move_to(320)
	await _move_to(1160)
	await _report("Stage 3 one kinked Graph", 6)


func _eight_one_graph() -> void:
	await _open(8, ["0.25*((x-8)+abs(x-8))"])
	await _move_to(560)
	await _jump(1.0, 43)
	await _move_to(800)
	await _jump()
	await _move_to(980)
	await _move_to(1160)
	await _report("Stage 8 one kinked Graph", 4)


func _run() -> void:
	await _three_one_graph()
	await _eight_one_graph()
	# Failed _check lines above only mean a step of the borrowed route missed;
	# the PROBE lines are the measurement.
	print("M5 PROBE DONE checks_failed=", failures.size())
	quit(0)
