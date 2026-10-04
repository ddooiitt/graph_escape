extends "res://tests/stage_layout_validation.gd"

const UPPER: String = "6.4648+0.088*x-0.055*x^2"
const BEFORE_D: String = "6.4648*x+0.044*x^2-0.0183333333333333*x^3"
var orbit: Node2D

func _mark(label: String) -> bool:
	print(label, " position=", player.position, " coins=", player.get("coin_count"), " phase=", orbit.get("elapsed"), " serial=",editor.get("attempt_serial"))
	return int(editor.get("attempt_serial")) == start_serial

func _setup(third: bool = false, derivative: bool = false) -> void:
	var formulas: Array[String] = ["0.2", BEFORE_D if derivative else UPPER]
	if third: formulas.append("-1")
	await _open(15, formulas)
	editor.call("return_to_edit_mode")
	await _ticks(5)
	var graphs: Array = editor.get("graphs")
	_check((graphs[0] as GraphPlatform).set_domain(true,-11.2,8.6), "Lower finite Domain")
	_check((graphs[1] as GraphPlatform).set_domain(true,-6.0,6.4), "Upper finite Domain / G axis clearance")
	if third: _check((graphs[2] as GraphPlatform).set_domain(true,13,14), "Third Graph alternative remains away from G axis")
	editor.call("_on_start_pressed")
	start_serial = int(editor.get("attempt_serial"))
	orbit = (editor.get("current_stage") as EscapeStage).get_node("OrbitHazard") as Node2D
	await _ticks(15)

func _hop(direction: float, delay: int, ticks: int) -> void:
	await _ticks(4)
	_check(player.is_on_floor(), "Hop has real support")
	Input.action_press(&"jump")
	await _ticks(1)
	Input.action_release(&"jump")
	await _ticks(delay)
	var action: StringName = &"move_right" if direction>0 else &"move_left"
	Input.action_press(action)
	await _ticks(ticks)
	Input.action_release(action)
	await _ticks(55)

func _left(derivative: bool = false) -> void:
	await _move_to(700)
	await _jump(-1,24)
	await _move_to(550)
	await _move_to(450)
	_check(int((editor.get("inventory") as Dictionary).get(&"differentiate",0))==1, "Negative X derivative pickup")
	if derivative:
		editor.call("_open_item_targets", &"differentiate")
		editor.call("_focus_calculus_graph",1)
		editor.call("_apply_calculus_workspace")
		await _ticks(4)
		_check((editor.get("graphs") as Array)[1].formula != BEFORE_D, "Derivative Apply changes upper Graph")
	await _move_to(350)
	await _ticks(50)
	await _move_to(390)
	await _move_to(350)
	await _hop(-1,19,28)
	await _move_to(230)
	await _move_to(350)
	await _ticks(50)
	await _hop(1,19,20)
	await _move_to(510)
	_mark("LEFT / TRANSFORM LEDGE")
	await _hop(1,10,16)
	_mark("LEFT / BRIDGE LANDING")
	await _move_to(610)
	await _jump(1,24)
	_mark("LEFT / HUB LANDING")
	await _move_to(780)
	_check(player.is_on_floor() and absf(player.position.y-390)<3, "Left branch returns central Hub")
	_mark("LEFT / HUB")

func _phase(bottom: bool) -> void:
	var reached: bool = false
	for tick: int in range(400):
		await physics_frame
		var elapsed: float = float(orbit.get("elapsed"))
		if (elapsed < 0.07) if bottom else (elapsed >= 3.0 and elapsed < 3.07):
			reached = true
			break
	_check(reached and int(editor.get("attempt_serial"))==start_serial, "Orbit phase wait on safe Ground")

func _right(return_hub: bool) -> void:
	await _move_to(1000)
	await _phase(false)
	await _move_to(1150)
	await _hop(1,19,25)
	await _move_to(1260)
	_check(int((editor.get("inventory") as Dictionary).get(&"integrate",0))==1 and int((editor.get("inventory") as Dictionary).get(&"gravity",0))==1, "Right integral/G contact pickup")
	_mark("RIGHT / G")
	if return_hub:
		await _phase(false)
		await _move_to(1000)
		await _jump(-1,24)
		await _move_to(900)
		await _hop(-1,19,24)
		await _move_to(780)
		_check(player.is_on_floor() and absf(player.position.y-390)<3, "Right branch returns central Hub")
		_mark("RIGHT / HUB")

func _upper() -> void:
	editor.call("_open_gravity_selector")
	_check(paused, "Gravity Preview pauses")
	editor.call("_apply_gravity_selection", Vector2.UP)
	await _ticks(75)
	_check(player.is_on_floor() and absf(player.position.y-240)<3, "UP real ceiling landing")
	await _move_to(1250)
	await _move_to(1210)
	await _phase(true)
	await _jump(-1,34)
	await _move_to(1070)
	_mark("UPPER / ORBIT COIN")
	await _move_to(820)
	await _move_to(650)
	await _move_to(460)
	await _ticks(55)
	await _move_to(240)
	_mark("EXIT")

func _integrate() -> void:
	# Apply while supported by RightWait, then use the changed lower ramp.
	await _phase(false)
	await _move_to(1000)
	await _jump(-1,24)
	await _move_to(900)
	editor.call("use_math_item", &"integrate",0)
	(editor.get("integration_constant_input") as LineEdit).text = "0.2"
	editor.call("_update_integration_preview","0.2")
	var at: Vector2 = orbit.position
	await _ticks(20)
	_check(paused and orbit.position==at, "Integration Preview freezes Orbit")
	editor.call("_apply_integration_preview")
	_check(not paused and (editor.get("graphs") as Array)[0].formula != "0.2", "Integration Apply / C / resume")
	await _phase(false)
	await _move_to(1150)
	await _jump(1,25)
	await _move_to(1260)
	_mark("TRANSFORMED / G")

func _close() -> void:
	Input.action_release(&"move_left")
	Input.action_release(&"move_right")
	Input.action_release(&"jump")
	paused=false
	root.remove_child(main)
	main.free()
	await process_frame

func _route(right_first: bool, third: bool = false, easy: bool = false) -> void:
	await _setup(third)
	if right_first and not easy: await _right(true)
	if not easy: await _left()
	await _right(false)
	if not easy: await _integrate()
	await _upper()
	await _ticks(10)
	var count: int = int(player.get("coin_count"))
	var data: StageData = (editor.get("current_stage") as EscapeStage).data
	var expected: int = int(data.calculate_score(count,8,3 if third else 2)["total"])
	_check(int(editor.get("attempt_serial"))==start_serial and bool(editor.get("stage_cleared")), "Actual input Clear / no death")
	_check(count<8 if easy else count==8, "Easy partial / full 8 Coin by contact")
	_check(int((editor.get("last_score") as Dictionary).get("total",-1))==expected, "Actual Clear score uses 8 total Coins")
	_check((editor.get("next_button") as Button).visible, "Stage 15 now offers Stage 16 NEXT")
	print("RESULT right_first=",right_first," easy=",easy," graphs=",3 if third else 2," coins=",count,"/8 score=",editor.get("last_score"))
	Input.action_press(&"restart")
	await _ticks(1)
	Input.action_release(&"restart")
	await _ticks(5)
	_check(not bool(editor.call("is_play_active")) and (player.call("get_gravity_direction") as Vector2)==Vector2.DOWN and (editor.get("graphs") as Array)[0].formula=="0.2", "Clear R restores gravity / original formula / EDIT")
	_check(float(orbit.get("elapsed"))==0.0 and orbit.position==Vector2(1080,455), "Clear R Orbit reset")
	await _close()

func _states() -> void:
	await _setup(false,true)
	await _left(true)
	editor.call("_toggle_pause")
	var at: Vector2=orbit.position
	await _ticks(20)
	_check(paused and orbit.position==at, "Pause freezes Orbit")
	editor.call("_close_pause")
	# Intentional death: do not use the no-death route helper for this contact.
	Input.action_press(&"move_left")
	for tick: int in range(300):
		await physics_frame
		if int(editor.get("attempt_serial"))!=start_serial: break
	Input.action_release(&"move_left")
	_check(int(editor.get("attempt_serial"))!=start_serial, "Physical Hazard death")
	_check(orbit.position.distance_to(Vector2(1080,455))<7.0 and float(orbit.get("elapsed"))<0.1, "Death resets Orbit start phase")
	await _ticks(5)
	_check(bool(editor.call("is_play_active")) and (editor.get("inventory") as Dictionary).is_empty() and int(player.get("coin_count"))==0, "Death restores PLAY / Coin / Inventory")
	_check((editor.get("graphs") as Array)[1].formula==BEFORE_D, "Death restores transformed formula")
	Input.action_press(&"restart")
	await _ticks(1)
	Input.action_release(&"restart")
	await _ticks(5)
	_check(not bool(editor.call("is_play_active")) and orbit.position.distance_to(Vector2(1080,455))<0.01 and float(orbit.get("elapsed"))==0.0, "R EDIT / Orbit reset")
	await _close()

func _migration() -> void:
	var progress: GDScript=preload("res://scripts/stage_progress.gd")
	for length: int in [13,14]:
		var path: String="res://.godot/b2-save-%d.cfg"%length
		var cfg: ConfigFile=ConfigFile.new()
		var records: PackedInt32Array=PackedInt32Array()
		var cleared: PackedInt32Array=PackedInt32Array()
		for i: int in range(length):
			records.append(50+i)
			cleared.append(i)
		cfg.set_value("progress","highest_unlocked_stage",length-1)
		cfg.set_value("progress","cleared_stages",cleared)
		for key: String in ["best_score_by_stage","best_coins_by_stage","coin_totals_by_stage"]: cfg.set_value("progress",key,records)
		_check(cfg.save(path)==OK,"Old save fixture")
		var result: Dictionary=progress.load_progress(path)
		_check(result["highest_unlocked_stage"]==length and result["best_score_by_stage"].size()==16,"Save extends / new unlock")
		for i: int in range(length):
			for key: String in ["best_score_by_stage","best_coins_by_stage","coin_totals_by_stage"]: _check(result[key][i]==records[i],"Preserve old save record")
		_check(progress.mark_stage_cleared(14,8,8,100,path)==OK and progress.load_progress(path)["best_score_by_stage"][14]==100,"Stage 15 save/reload")

func _run() -> void:
	_migration()
	if OS.get_cmdline_user_args().has("--states-only"):
		await _states()
	else:
		await _route(false)
		await _route(true)
		await _route(false,true)
		await _route(true,false,true)
	if failures.is_empty():
		print("STAGE 15 VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)
