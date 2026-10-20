extends SceneTree
## Reachability witnesses use normal input and physical contact, never teleportation.
## Example formulas prove possible routes; they are not required player answers.

var failures: Array[String] = []
var main: Node
var editor: Node
var player: CharacterBody2D
var start_serial: int


func _init() -> void:
	_run.call_deferred()


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)
		print("FAIL: ", message, " position=", player.position if is_instance_valid(player) else Vector2.ZERO)


func _ticks(count: int) -> void:
	for tick: int in range(count):
		await physics_frame


func _open(stage_number: int, formulas: Array[String]) -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	editor = main.get_node("GraphEditor")
	var stage_scenes: Array[PackedScene] = editor.get("stage_scenes") as Array[PackedScene]
	# Follow the existing UI test's isolated save dependency; preserve real progress.
	var isolated: GDScript = GDScript.new()
	isolated.source_code = (editor.get_script() as GDScript).source_code.replace(
		"res://scripts/stage_progress.gd", "res://tests/ui_progress_fixture.gd")
	_check(isolated.reload() == OK, "Isolated editor compiles")
	editor.set_script(isolated)
	editor.set("stage_scenes", stage_scenes)
	editor.set("initial_stage_index", stage_number - 1)
	root.add_child(main)
	await process_frame
	player = main.get_node("Player") as CharacterBody2D
	_check((editor.get("current_stage") as EscapeStage).name == "Stage%d" % stage_number, "Stage %d loads" % stage_number)
	for formula: String in formulas:
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = formula
		editor.call("_on_save_pressed")
	_check((editor.get("graphs") as Array).size() == formulas.size(), "Graphs saved")
	editor.call("_on_start_pressed")
	start_serial = int(editor.get("attempt_serial"))
	await _ticks(12)
	_check(bool(editor.call("is_play_active")), "PLAY starts")


func _move_to(target_x: float, limit: int = 420) -> void:
	var direction: float = signf(target_x - player.position.x)
	var action: StringName = &"adv_right" if direction > 0.0 else &"adv_left"
	Input.action_press(action)
	var reached: bool = false
	for tick: int in range(limit):
		await physics_frame
		if bool(editor.get("stage_cleared")) or direction * (target_x - player.position.x) <= 3.0:
			reached = true
			break
		if int(editor.get("attempt_serial")) != start_serial:
			break
	Input.action_release(action)
	await _ticks(3)
	_check(reached, "Move to %s" % target_x)


func _jump(direction: float = 0.0, moving_ticks: int = 0) -> void:
	await _ticks(8)
	_check(player.is_on_floor(), "Jump has real floor support")
	var action: StringName = &"adv_right" if direction > 0.0 else &"adv_left"
	if direction != 0.0:
		Input.action_press(action)
	Input.action_press("jump")
	await _ticks(1)
	Input.action_release("jump")
	if moving_ticks > 0:
		await _ticks(moving_ticks)
	if direction != 0.0:
		Input.action_release(action)
	await _ticks(65)


## T1-H (user 2026-10-20): the rock over Stage 3's low path drops when the
## player comes near; stand back until it has fallen and broken.
func _let_rock_fall(rock_name: String) -> void:
	var rock: Node = (editor.get("current_stage") as Node).get_node(rock_name)
	for tick: int in range(240):
		await physics_frame
		if int(rock.get("state")) == 3: # GONE
			break
	_check(int(rock.get("state")) == 3, rock_name + " fell and broke while the player waited")


## T1-H: Stage 4's periodic laser; waits until it has just gone off.
func _wait_laser_off(laser_name: String) -> void:
	var laser: Node = (editor.get("current_stage") as Node).get_node(laser_name)
	for tick: int in range(300):
		await physics_frame
		if not bool(laser.call("is_on")) and float(laser.call("cycle_time")) < 0.3:
			break
	_check(not bool(laser.call("is_on")), laser_name + " is off")


func _finish(label: String, total: int) -> void:
	# A route can leave the Graph endpoint above the Exit and land on GoalGround.
	await _ticks(65)
	_check(int(editor.get("attempt_serial")) == start_serial, label + " has no death/reset")
	_check(int(player.get("coin_count")) == total, label + " collects every Coin by contact")
	_check(bool(editor.get("stage_cleared")), label + " reaches Exit by contact")
	var data: StageData = (editor.get("current_stage") as EscapeStage).data
	var expected_score: int = int(data.calculate_score(total, total, (editor.get("graphs") as Array).size())["total"])
	var actual_score: int = int((editor.get("last_score") as Dictionary).get("total", -1))
	_check(actual_score == expected_score, label + " score matches recommendation (" + str(expected_score) + ")")
	print(label, " coins=", player.get("coin_count"), "/", total, " clear=", editor.get("stage_cleared"), " score=", actual_score)
	Input.action_release("adv_left")
	Input.action_release("adv_right")
	Input.action_release("jump")
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


func _stage_three() -> void:
	await _open(3, ["0", "0.65*(x-14.6)"])
	await _move_to(270) # Near enough to shake the rock, clear of where it lands.
	await _let_rock_fall("FallingRock1")
	await _move_to(1000)
	await _jump(-1.0, 25)
	await _move_to(320)
	await _move_to(1160)
	await _finish("Stage 3 two routes", 6)


func _stage_eight() -> void:
	await _open(8, ["0", "0.5*(x-8)"])
	await _move_to(560)
	await _jump(1.0, 43)
	await _move_to(800)
	await _jump()
	await _move_to(980)
	await _move_to(1160)
	await _finish("Stage 8 two collection regions", 4)


func _stage_ten(use_item: bool) -> void:
	await _open(10, ["0.08x" if use_item else "0.04x^2-1.05"])
	await _move_to(220)
	if not use_item:
		await _jump()
	await _move_to(370)
	await _move_to(430)
	if use_item:
		_check(int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 1, "Stage 10 Item collected by contact")
		editor.call("use_math_item", &"integrate", 0)
		(editor.get("integration_constant_input") as LineEdit).text = "-1.05"
		editor.call("_update_integration_preview", "-1.05")
		editor.call("_apply_integration_preview")
		await process_frame
		_check(not paused and int((editor.get("inventory") as Dictionary).get(&"integrate", 0)) == 0, "Integral Apply consumes and resumes")
		await _ticks(20)
	await _move_to(500)
	await _jump()
	await _move_to(630)
	await _jump()
	await _move_to(665)
	await _jump(1.0, 35)
	await _move_to(740)
	await _finish("Stage 10 " + ("with integral" if use_item else "without Item"), 4)


func _run() -> void:
	await _stage_three()
	await _stage_eight()
	await _stage_ten(true)
	await _stage_ten(false)
	for stage_number: int in [3, 8]:
		var data: StageData = load("res://stages/stage_%d.tres" % stage_number) as StageData
		_check(int(data.calculate_score(1, 1, 2)["total"]) == 85, "Stage %d two Graphs score against one-Graph recommendation" % stage_number)
		_check(int(data.calculate_score(1, 1, 3)["total"]) == 80, "Stage %d third Graph penalty" % stage_number)
	if failures.is_empty():
		print("STAGE LAYOUT VALIDATION PASSED: 3/8/10 physical full-Coin clears; integral optional")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
