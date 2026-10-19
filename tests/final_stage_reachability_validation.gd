extends "res://tests/stage_layout_validation.gd"
## Unchanged Stage 1/9 physical routes supplement recent-stage regressions.
## Stage 13's route changed in the puzzle difficulty pass (2026-10-19): see puzzle_difficulty_validation.gd.


func _stage_one() -> void:
	await _open(1, ["0"])
	await _move_to(1160)
	await _finish("Stage 1 existing horizontal route", 4)


func _stage_nine() -> void:
	await _open(9, ["3.8*exp(-((x-10)^2)/12)"])
	await _move_to(1160)
	await _finish("Stage 9 existing Gaussian route", 5)


func _scores() -> void:
	var expected_recommendations: PackedInt32Array = PackedInt32Array([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 2])
	var expected_maximums: PackedInt32Array = PackedInt32Array([1, 2, 3, 1, 1, 1, 2, 3, 2, 1, 1, 3, 3]) # R2 (2026-10-20): Stage 6 one kinked Graph.
	for number: int in range(1, 14):
		var data: StageData = load("res://stages/stage_%d.tres" % number) as StageData
		_check(data.recommended_graph_count == expected_recommendations[number - 1], "Stage %d recommendation matches playtest adjustment" % number)
		_check(data.max_graph_count == expected_maximums[number - 1], "Stage %d maximum Graph count is unchanged" % number)
		_check(data.recommended_graph_count >= 1 and data.recommended_graph_count <= data.max_graph_count, "Valid recommendation Stage %d" % number)
		for count: int in range(1, data.max_graph_count + 1):
			var expected: int = 70 + roundi(30.0 * minf(1.0, float(data.recommended_graph_count) / float(count)))
			_check(int(data.calculate_score(1, 1, count)["total"]) == expected, "Stage %d Graph count %d score" % [number, count])
		_check(int(data.calculate_score(0, 1, data.recommended_graph_count)["total"]) == 30, "Coins still required for full score Stage %d" % number)
		print("SCORE Stage ", number, " recommended=", data.recommended_graph_count, " maximum=", data.max_graph_count)


func _run() -> void:
	await _stage_one()
	await _stage_nine()
	_scores()
	if failures.is_empty():
		print("FINAL STAGE REACHABILITY PASSED: 1/9 physical full-Coin clears; all Stage scores")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
