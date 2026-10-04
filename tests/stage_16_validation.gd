extends "res://tests/stage_15_validation.gd"

const BRIDGE: String = "4.9+1.8*exp(-((x+2.6)^2)/3.24)+0.6*exp(-((x-3.2)^2)/3.24)"
var blink: Node2D

func _check(value: bool, message: String) -> void:
	super._check(value,message)
	if not value: quit(1)

func _setup16(four: bool = false, calculus: bool = false) -> void:
	var formulas: Array[String] = ["0.4*x" if calculus else "0.4", BRIDGE, "-0.8" if calculus else "9.3-0.8*x"]
	if four: formulas.append("-1")
	await _open(16, formulas)
	editor.call("return_to_edit_mode")
	await _ticks(5)
	var graphs: Array = editor.get("graphs")
	_check((graphs[0] as GraphPlatform).set_domain(true,-8.4,8), "Lower Domain")
	_check((graphs[1] as GraphPlatform).set_domain(true,-3,4.2), "Upper Domain")
	_check((graphs[2] as GraphPlatform).set_domain(true,4.9,8.4), "Return Domain")
	if four: _check((graphs[3] as GraphPlatform).set_domain(true,14,15), "Fourth alternative Domain")
	editor.call("_on_start_pressed")
	start_serial=int(editor.get("attempt_serial"))
	var stage: EscapeStage=editor.get("current_stage") as EscapeStage
	orbit=stage.get_node("OrbitHazard")
	blink=stage.get_node("BlinkHazard")
	await _ticks(15)

func _log16(label: String) -> void:
	print(label," position=",player.position," coins=",player.get("coin_count")," orbit=",orbit.get("elapsed")," blink=",blink.get("point_index"),"/",blink.get("phase"),"/",blink.get("elapsed")," serial=",editor.get("attempt_serial"))

func _blink_window() -> void:
	var reached: bool=false
	for tick: int in range(800):
		await physics_frame
		if int(blink.get("point_index"))==0 and int(blink.get("phase"))==0 and float(blink.get("elapsed"))<0.08:
			reached=true
			break
	_check(reached and int(editor.get("attempt_serial"))==start_serial,"Blink cycle wait without death")

func _left16(calculus: bool=false, high: bool=true) -> void:
	await _move_to(580)
	_log16("LEFT WAIT")
	if calculus:
		editor.call("_open_item_targets",&"differentiate")
		editor.call("_focus_calculus_graph",0)
		editor.call("_apply_calculus_workspace")
		await _ticks(4)
		_check((editor.get("graphs") as Array)[0].formula!="0.4*x","Derivative applied")
	if high:
		await _phase(true)
		await _jump(-1,32)
		_log16("ORBIT HIGH")
		await _move_to(520)
		await _move_to(490)
		await _phase(true)
		await _hop(1,19,25)
	await _move_to(400)
	await _ticks(40)
	await _jump(-1,24)
	await _move_to(190)
	await _move_to(260)
	_log16("G1 PREP")
	await _move_to(340)
	await _phase(false)
	await _jump(1,34)
	await _move_to(490)
	await _phase(true)
	await _hop(1,19,25)
	await _move_to(620)
	await _jump(1,24)
	await _move_to(780)
	_check(player.is_on_floor() and absf(player.position.y-375)<3,"Left returns Hub")
	_log16("LEFT HUB")

func _right16(calculus: bool=false) -> void:
	await _move_to(1080)
	await _move_to(1150)
	await _hop(1,11,25)
	await _move_to(1320)
	await _move_to(1260)
	_log16("RIGHT PREP")
	if calculus:
		editor.call("use_math_item",&"integrate",2)
		(editor.get("integration_constant_input") as LineEdit).text="9.3"
		editor.call("_update_integration_preview","9.3")
		var at: Vector2=orbit.position
		var phase: float=float(blink.get("elapsed"))
		await _ticks(20)
		_check(paused and orbit.position==at and float(blink.get("elapsed"))==phase,"Item Preview freezes both hazards")
		editor.call("_apply_integration_preview")
		await _ticks(4)
		_check((editor.get("graphs") as Array)[2].formula!="-0.8","Integral applied")
	# The upper Graph supports a walk off the high return ramp. Use the lower
	# preparation route instead, then the existing left ledge to reach the Hub.
	await _move_to(1080)
	await _move_to(650)
	await _hop(-1,19,26)
	await _move_to(620)
	await _jump(1,24)
	await _move_to(780)
	_check(player.is_on_floor() and absf(player.position.y-375)<3,"Right returns Hub")
	_log16("RIGHT HUB")

func _upper16(stop_at_a: bool=false) -> void:
	await _move_to(580)
	await _move_to(400)
	await _ticks(40)
	await _jump(-1,24)
	await _move_to(260)
	editor.call("_open_gravity_selector")
	editor.call("_apply_gravity_selection",Vector2.UP)
	await _ticks(75)
	_check(player.is_on_floor() and absf(player.position.y-240)<3,"G1 UP ceiling landing")
	await _move_to(300)
	await _move_to(390)
	await _phase(true)
	await _jump(1,34)
	await _move_to(560)
	_log16("UP WAIT")
	await _blink_window()
	await _jump(1,24)
	if stop_at_a:
		await _move_to(650)
		return
	# Jump away from the UP ceiling before the central Goal corner;
	# then jump across the next Domain endpoint onto the return ramp underside.
	await _jump(1,40)
	await _move_to(940)
	_log16("BLINK B")
	_check(player.position.distance_to(Vector2(940,300))<35,"Actual Blink B location contact")
	await _jump(1,40)
	await _move_to(1200)
	_log16("BLINK C UP PASS")
	await _move_to(1260)
	await _ticks(55)
	await _move_to(1300)
	await _move_to(1260)
	_log16("G2")
	editor.call("_open_gravity_selector")
	editor.call("_apply_gravity_selection",Vector2.DOWN)
	await _ticks(75)
	_check(player.is_on_floor() and absf(player.position.y-470)<3,"G2 DOWN landing")
	await _move_to(1320)
	await _move_to(1260)
	# Observe C warning and activation from the existing safe landing Ground.
	var warning_seen: bool=false
	var active_seen: bool=false
	for tick: int in range(750):
		await physics_frame
		if int(blink.get("point_index"))==2:
			warning_seen=warning_seen or int(blink.get("phase"))==1
			active_seen=active_seen or int(blink.get("phase"))==2
		if warning_seen and active_seen: break
	_check(warning_seen and active_seen and player.is_on_floor() and int(editor.get("attempt_serial"))==start_serial,"C warning/activation safe Ground wait")
	await _blink_window()
	await _jump(-1,24)
	await _move_to(1025)
	_log16("FINAL RAMP")
	await _jump(-1,43)
	await _move_to(780)
	await _ticks(10)
	_log16("EXIT")

func _route16(right_first: bool, four: bool=false, calculus: bool=false, easy: bool=false) -> void:
	await _setup16(four,calculus)
	if right_first: await _right16()
	await _left16(calculus,not easy)
	if not right_first and not easy: await _right16(calculus)
	await _upper16()
	var count: int=int(player.get("coin_count"))
	var data: StageData=(editor.get("current_stage") as EscapeStage).data
	var expected: int=int(data.calculate_score(count,9,4 if four else 3)["total"])
	_check(int(editor.get("attempt_serial"))==start_serial and bool(editor.get("stage_cleared")),"Actual Clear without forced state")
	_check(count<9 if easy else count==9,"Partial/full 9 Coin")
	_check(int((editor.get("last_score") as Dictionary).get("total",-1))==expected,"Actual 3/4 Graph score")
	var orbit_phase: float=float(orbit.get("elapsed"))
	var blink_phase: float=float(blink.get("elapsed"))
	await _ticks(20)
	_check(float(orbit.get("elapsed"))==orbit_phase and float(blink.get("elapsed"))==blink_phase,"Clear freezes both hazards")
	print("RESULT right_first=",right_first," calculus=",calculus," easy=",easy," graphs=",4 if four else 3," coins=",count,"/9 clear=",editor.get("stage_cleared")," score=",editor.get("last_score"))
	Input.action_press(&"restart")
	await _ticks(1)
	Input.action_release(&"restart")
	await _ticks(5)
	_check(not bool(editor.call("is_play_active")) and float(orbit.get("elapsed"))==0 and int(blink.get("point_index"))==0 and int(blink.get("phase"))==0,"R restores EDIT and both hazards")
	_check(int(player.get("coin_count"))==0 and (editor.get("inventory") as Dictionary).is_empty() and (player.call("get_gravity_direction") as Vector2)==Vector2.DOWN,"R restores Coin/Item/gravity")
	_check((editor.get("graphs") as Array)[0].formula==("0.4*x" if calculus else "0.4") and (editor.get("graphs") as Array)[2].formula==("-0.8" if calculus else "9.3-0.8*x"),"R restores attempt formulas")
	await _close()

func _states16() -> void:
	await _setup16()
	editor.call("_toggle_pause")
	var at: Vector2=orbit.position
	var phase: float=float(blink.get("elapsed"))
	await _ticks(20)
	_check(paused and orbit.position==at and float(blink.get("elapsed"))==phase,"Pause freezes both")
	editor.call("_close_pause")
	await _upper16(true)
	_check(int(blink.get("phase"))==1 and int(editor.get("attempt_serial"))==start_serial,"Actual A warning overlap safe")
	for tick: int in range(120):
		await physics_frame
		if int(editor.get("attempt_serial"))!=start_serial: break
	_check(int(editor.get("attempt_serial"))!=start_serial,"Actual A activation overlap Death")
	await _ticks(5)
	_check(bool(editor.call("is_play_active")) and int(player.get("coin_count"))==0 and (player.call("get_gravity_direction") as Vector2)==Vector2.DOWN,"Death restores PLAY/Coin/gravity")
	_check(int(blink.get("point_index"))==0 and int(blink.get("phase"))==0 and float(orbit.get("elapsed"))<0.2,"Death resets both hazards")
	await _close()

func _registration16() -> void:
	var progress: GDScript=preload("res://scripts/stage_progress.gd")
	var path: String="res://.godot/b3-save-15.cfg"
	var cfg: ConfigFile=ConfigFile.new()
	var records: PackedInt32Array=PackedInt32Array()
	var cleared: PackedInt32Array=PackedInt32Array()
	for i: int in range(15):
		records.append(60+i)
		cleared.append(i)
	cfg.set_value("progress","highest_unlocked_stage",14)
	cfg.set_value("progress","cleared_stages",cleared)
	for key: String in ["best_score_by_stage","best_coins_by_stage","coin_totals_by_stage"]: cfg.set_value("progress",key,records)
	_check(cfg.save(path)==OK,"15-record fixture")
	var result: Dictionary=progress.load_progress(path)
	_check(result["highest_unlocked_stage"]==15 and result["best_score_by_stage"].size()==16,"Stage 16 unlock migration")
	for i: int in range(15):
		for key: String in ["best_score_by_stage","best_coins_by_stage","coin_totals_by_stage"]: _check(result[key][i]==records[i],"Preserve Stage 1~15 records")
	_check(progress.mark_stage_cleared(15,9,9,100,path)==OK,"Stage 16 save")
	_check(progress.load_progress(path)["best_score_by_stage"][15]==100,"Stage 16 reload")
	var stage: EscapeStage=(load("res://stages/stage_16.tscn") as PackedScene).instantiate() as EscapeStage
	var preview: Control=preload("res://scripts/stage_map_preview.gd").new() as Control
	preview.call("set_stage",stage)
	var points: int=0
	for shape: Dictionary in preview.get("shapes"):
		if shape["source"]=="BlinkHazard":
			_check(shape["label"]==String.chr(65+points),"Stage 16 Preview Blink order")
			points+=1
	_check(points==3,"Stage 16 Preview all Blink points")
	preview.free()
	stage.free()
	print("STAGE 16 REGISTRATION / SAVE / PREVIEW PASSED")

func _run() -> void:
	_registration16()
	if OS.get_cmdline_user_args().has("--registration-only"):
		quit(0)
		return
	if OS.get_cmdline_user_args().has("--states-only"):
		await _states16()
	else:
		await _route16(false)
		await _route16(true)
		await _route16(false,true)
		await _route16(false,false,true)
		await _route16(false,false,false,true)
	if failures.is_empty():
		print("STAGE 16 VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)
