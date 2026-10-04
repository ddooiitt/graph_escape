extends "res://tests/final_stage_reachability_validation.gd"

const LOWER: String = "0.2*((x-8.8)+abs(x-8.8))"
const UPPER: String = "6.7-1.4*exp(-((x-17.8)^2)/1.5)"

func _guard(label: String) -> void:
	print(label, " pos=", player.position, " coins=", player.get("coin_count"), " serial=", editor.get("attempt_serial"))
	if not failures.is_empty() or int(editor.get("attempt_serial")) != start_serial:
		push_error("Route stopped at " + label)
		quit(1)
		await process_frame

func _setup14() -> void:
	await _open(14, [LOWER, UPPER])
	editor.call("return_to_edit_mode")
	await _ticks(4)
	var graphs: Array = editor.get("graphs") as Array
	_check((graphs[0] as GraphPlatform).set_domain(true, 2.0, 12.4), "Lower Domain EDIT")
	_check((graphs[1] as GraphPlatform).set_domain(true, 15.6, 20.0), "Upper Domain EDIT")
	editor.call("_on_start_pressed")
	start_serial = int(editor.get("attempt_serial"))
	await _ticks(12)

func _route14(full: bool) -> void:
	await _setup14()
	await _move_to(510)
	await _guard("Lower Coins")
	await _jump(1.0, 31)
	await _move_to(660)
	await _guard("Wait Ground")
	if full:
		await _jump(-1.0, 34)
		await _move_to(470)
		await _guard("Shelf Coin")
		await _move_to(650)
		await _ticks(30)
	await _move_to(720)
	await _jump()
	await _move_to(820)
	await _ticks(60)
	await _guard("G Ground")
	_check(player.is_on_floor(), "Downward landing before G")
	_check(int((editor.get("inventory") as Dictionary).get(&"gravity", 0)) == 1, "Real G pickup")
	editor.call("_open_gravity_selector")
	_check(paused and bool((editor.get("gravity_map_overlay") as Control).visible), "Map gravity overlay reused")
	editor.call("_apply_gravity_selection", Vector2.UP)
	await _ticks(75)
	_check(player.is_on_floor() and player.position.y < 260, "Actual first inverted ceiling landing")
	await _move_to(880)
	await _jump(1.0, 15)
	await _move_to(940)
	await _guard("Entry ceiling")
	await _wait_hazard("MovingHazardVertical", "y", 400, true)
	await _move_to(1050)
	await _guard("Upper Domain / gap Coin")
	await _ticks(20)
	await _wait_hazard("MovingHazardCeiling", "x", 1280, true)
	await _move_to(1230)
	await _guard("Ceiling safe jump start")
	await _jump(1.0,42)
	if full:
		# Return for C7 while the patrol is well to the left, then leave for Exit.
		await _move_to(1290)
		await _guard("C7 contact")
	await _move_to(1440)
	await _guard("Exit")
	_check((editor.get("next_button") as Button).visible, "Stage 14 now offers Stage 15 NEXT")
	if full:
		await _finish("Stage 14 full 2 Graph physical route", 7)
	else:
		var count: int = int(player.get("coin_count"))
		_check(count < 7 and count >= 4, "Easy Clear skips optional Coins")
		var data: StageData=(editor.get("current_stage") as EscapeStage).data
		var expected: int=int(data.calculate_score(count,7,2)["total"])
		_check(bool(editor.get("stage_cleared")) and int(editor.get("attempt_serial"))==start_serial,"Easy actual Clear")
		_check(int((editor.get("last_score") as Dictionary).get("total",-1))==expected,"Easy score uses total 7 Coin")
		print("Stage 14 easy coins=",count,"/7 score=",expected," clear=",editor.get("stage_cleared"))
		paused=false
		root.remove_child(main)
		main.free()
		await process_frame

func _migration() -> void:
	var path: String = "res://.godot/b1-old-progress.cfg"
	var old: ConfigFile = ConfigFile.new()
	var scores: PackedInt32Array = PackedInt32Array()
	var coins: PackedInt32Array = PackedInt32Array()
	var cleared: PackedInt32Array = PackedInt32Array()
	for index: int in range(13):
		scores.append(80 + index)
		coins.append(index + 1)
		cleared.append(index)
	old.set_value("progress", "highest_unlocked_stage", 12)
	old.set_value("progress", "cleared_stages", cleared)
	old.set_value("progress", "best_score_by_stage", scores)
	old.set_value("progress", "best_coins_by_stage", coins)
	old.set_value("progress", "coin_totals_by_stage", coins)
	_check(old.save(path) == OK, "Old 13-stage fixture saved")
	var progress: GDScript = preload("res://scripts/stage_progress.gd")
	var migrated: Dictionary = progress.load_progress(path)
	_check(int(migrated["highest_unlocked_stage"]) == 13, "Old final Clear unlocks 14")
	_check((migrated["best_score_by_stage"] as PackedInt32Array).size() == 16, "Records extend to 16")
	for index: int in range(13):
		_check(migrated["best_score_by_stage"][index] == scores[index] and migrated["best_coins_by_stage"][index] == coins[index] and migrated["coin_totals_by_stage"][index] == coins[index], "Preserve old record %d" % index)
	_check(progress.mark_stage_cleared(13, 7, 7, 100, path) == OK, "Save new Stage record")
	migrated = progress.load_progress(path)
	_check(migrated["best_score_by_stage"][13] == 100 and (migrated["cleared_stages"] as PackedInt32Array).has(13), "Reload new record")
	var data: StageData = load("res://stages/stage_14.tres") as StageData
	_check(data.recommended_graph_count == 2 and data.max_graph_count == 3, "Recommendation/max 2/3")
	_check(data.calculate_score(7,7,2)["total"] == 100 and data.calculate_score(7,7,3)["total"] == 90, "Existing efficiency 2=100 / 3=90")

func _states14() -> void:
	await _setup14()
	await _move_to(280)
	var graphs: Array = editor.get("graphs") as Array
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var original: String = (graphs[1] as GraphPlatform).formula
	editor.call("_open_item_targets", &"differentiate")
	editor.call("_focus_calculus_graph", 1)
	editor.call("_apply_calculus_workspace")
	await _ticks(4)
	_check((graphs[1] as GraphPlatform).formula != original and int((editor.get("inventory") as Dictionary).get(&"differentiate", 0)) == 0, "Real pickup / derivative Apply and consumption")
	var hazard: Node2D = stage.get_node("MovingHazardVertical") as Node2D
	editor.call("_toggle_pause")
	var stopped_player: Vector2 = player.position
	var stopped_hazard: Vector2 = hazard.position
	await _ticks(30)
	_check(paused and player.position == stopped_player and hazard.position == stopped_hazard, "Pause freezes Player / Hazard")
	editor.call("_close_pause")
	# Contact StaticHazard through normal rightward movement, with no rescue jump.
	Input.action_press(&"move_right")
	for tick: int in range(200):
		await physics_frame
		if int(editor.get("attempt_serial")) != start_serial: break
	Input.action_release(&"move_right")
	await _ticks(3)
	_check(int(editor.get("attempt_serial")) != start_serial and bool(editor.call("is_play_active")), "Hazard death physically respawns in PLAY")
	_check(int(player.get("coin_count")) == 0 and (editor.get("inventory") as Dictionary).is_empty(), "Death resets contact Coins/Inventory")
	_check((graphs[1] as GraphPlatform).formula == original and (graphs[1] as GraphPlatform).domain_enabled, "Death restores attempt formula and preserves Domain")
	_check((player.call("get_gravity_direction") as Vector2) == Vector2.DOWN and hazard.position.distance_to(Vector2(990,430)) < 10.0, "Death restores gravity and hazard start")
	start_serial = int(editor.get("attempt_serial"))
	await _move_to(510)
	await _jump(1.0,31)
	await _move_to(820)
	await _ticks(60)
	_check(int((editor.get("inventory") as Dictionary).get(&"gravity",0)) == 1, "G recollected after death")
	# Integral of a constant is supported; transformed upper Graph is far from Player.
	editor.call("use_math_item", &"integrate", 0)
	_check(not paused and (graphs[0] as GraphPlatform).formula == LOWER, "Unsupported/Cancel does not change attempt Graph")
	editor.call("_open_gravity_selector")
	editor.call("_apply_gravity_selection",Vector2.UP)
	await _ticks(75)
	_check(player.is_on_floor(), "Second real inverted landing before R")
	Input.action_press(&"restart")
	await _ticks(1)
	Input.action_release(&"restart")
	await _ticks(4)
	_check(not bool(editor.call("is_play_active")) and int(player.get("coin_count")) == 0 and (editor.get("inventory") as Dictionary).is_empty(), "R input returns to EDIT and resets attempt")
	_check((player.call("get_gravity_direction") as Vector2) == Vector2.DOWN and (graphs[0] as GraphPlatform).formula == LOWER and (graphs[1] as GraphPlatform).formula == original, "R restores gravity / formulas")
	_check(hazard.position == Vector2(990,430) and (graphs[0] as GraphPlatform).domain_min == 2.0, "R resets Hazard and keeps Domain")
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame

func _run() -> void:
	_migration()
	if not OS.get_cmdline_user_args().has("--states-only"):
		await _route14(true)
		await _route14(false)
	await _states14()
	if failures.is_empty():
		print("STAGE 14 STATES / MIGRATION PASSED" if OS.get_cmdline_user_args().has("--states-only") else "STAGE 14 VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)
