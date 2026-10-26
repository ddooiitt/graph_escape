extends "res://tests/stage_layout_validation.gd"
## T5-M5 thesis measurement (2026-10-27): is there a real-input route to the Exit
## in Stages 13-16 with the hint Graphs? Simple driver per Stage: a plan of walking
## directions; each Gravity Item is used the moment it is picked up (direction from
## the plan) and the next leg starts. Jumps only when stuck against something.
## The start is delayed by 0..280 ticks to try other moving-hazard timings.
## One PROBE line per try. Game code is not changed.
## godot_test.ps1 -Test tests/measure/m5_late_route_probe.gd -Full

const DELAYS: Array[int] = [0, 20, 40, 60, 80, 100, 120, 140, 160, 180, 200, 220, 240, 260, 280]
const LIMIT: int = 3600
## Legs: [walk direction, gravity to set when this leg's Gravity Item is picked up
## (ZERO = last leg, walk until the Exit)].
const PLANS: Dictionary = {
	13: [[1.0, Vector2.UP], [1.0, Vector2.ZERO]],
	14: [[1.0, Vector2.UP], [1.0, Vector2.ZERO]],
	15: [[1.0, Vector2.UP], [-1.0, Vector2.ZERO]],
	16: [[-1.0, Vector2.UP], [1.0, Vector2.DOWN], [-1.0, Vector2.ZERO]],
}


func _open_hint(stage_number: int) -> void:
	await _open(stage_number, [] as Array[String])
	editor.call("return_to_edit_mode")
	await _ticks(4)
	var data: StageData = (editor.get("current_stage") as EscapeStage).data
	editor.call("_apply_hint_graph", data.hint_graphs.size() - 1)
	await process_frame
	editor.call("_on_start_pressed")
	start_serial = int(editor.get("attempt_serial"))
	await _ticks(12)


func _press_walk(direction: float) -> void:
	Input.action_release(&"adv_left")
	Input.action_release(&"adv_right")
	Input.action_press(&"adv_right" if direction > 0.0 else &"adv_left")


func _try(stage_number: int, delay: int) -> bool:
	await _open_hint(stage_number)
	var plan: Array = PLANS[stage_number]
	var total: int = int(editor.get("total_coins"))
	var graphs: int = (editor.get("graphs") as Array).size()
	await _ticks(delay)
	var leg: int = 0
	var stuck: int = 0
	var last_x: float = player.position.x
	var ticks: int = 0
	var jump_left: int = 0
	_press_walk(float(plan[0][0]))
	while ticks < LIMIT:
		await physics_frame
		ticks += 1
		if bool(editor.get("stage_cleared")) or int(editor.get("attempt_serial")) != start_serial:
			break
		var gravity: Vector2 = plan[leg][1]
		if gravity != Vector2.ZERO and int((editor.get("inventory") as Dictionary).get(&"gravity", 0)) > 0:
			editor.call("_open_gravity_selector")
			editor.call("_apply_gravity_selection", gravity)
			leg += 1
			_press_walk(float(plan[leg][0]))
		stuck = stuck + 1 if absf(player.position.x - last_x) < 0.2 else 0
		last_x = player.position.x
		if jump_left > 0:
			jump_left -= 1
			if jump_left == 0:
				Input.action_release(&"jump")
		elif stuck > 10 and player.is_on_floor():
			Input.action_press(&"jump")
			jump_left = 3
			stuck = 0
	Input.action_release(&"adv_left")
	Input.action_release(&"adv_right")
	Input.action_release(&"jump")
	var cleared: bool = bool(editor.get("stage_cleared"))
	var died: bool = int(editor.get("attempt_serial")) != start_serial
	print("M5 LATE PROBE Stage ", stage_number, " delay=", delay, " graphs=", graphs, " clear=", cleared, " death=", died,
		" coins=", player.get("coin_count"), "/", total, " legs_done=", leg, "/", plan.size() - 1,
		" end=", player.position.round(), " ticks=", ticks)
	await _ticks(30) # A pending respawn finishes before the scene goes.
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame
	return cleared


func _run() -> void:
	var stages: Array = [13, 14, 15, 16]
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--stages="):
			stages = Array(arg.trim_prefix("--stages=").split(",")).map(func(value: String) -> int: return int(value))
	for stage_number: int in stages:
		var found: bool = false
		for delay: int in DELAYS:
			if await _try(stage_number, delay):
				found = true
				break
		print("M5 LATE RESULT Stage ", stage_number, " reached_exit=", found)
	print("M5 LATE DONE")
	quit(0)
