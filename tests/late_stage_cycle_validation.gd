extends "res://tests/stage_pair_layout_validation.gd"
## Difficulty witnesses and limited bypass samples; no forced body/pickup/clear state.

func _close_cycle() -> void:
	Input.action_release(&"move_right")
	Input.action_release(&"move_left")
	Input.action_release(&"jump")
	paused=false
	root.remove_child(main)
	main.free()
	await process_frame

func _result_cycle(number: int, total: int, full: bool) -> void:
	await _ticks(65)
	var count: int=int(player.get("coin_count"))
	var graphs: int=(editor.get("graphs") as Array).size()
	var data: StageData=(editor.get("current_stage") as EscapeStage).data
	_check(bool(editor.get("stage_cleared")) and int(editor.get("attempt_serial"))==start_serial,"Stage %d actual Clear without Death"%number)
	_check(count==total if full else count<total,"Stage %d full/partial contact collection"%number)
	_check(int((editor.get("last_score") as Dictionary).get("total",-1))==int(data.calculate_score(count,total,graphs)["total"]),"Score uses actual total Coin")
	print("CYCLE Stage ",number," full=",full," coins=",count,"/",total," graphs=",graphs," recommended=",data.recommended_graph_count," clear=",editor.get("stage_cleared")," score=",editor.get("last_score"))
	await _close_cycle()

func _wait_cycle(name: String, axis: String, threshold: float, rising: bool=true) -> void:
	var hazard: Node2D=(editor.get("current_stage") as EscapeStage).get_node(name) as Node2D
	var previous: float=hazard.position.x if axis=="x" else hazard.position.y
	var reached: bool=false
	for tick: int in range(800):
		await physics_frame
		var at: float=hazard.position.x if axis=="x" else hazard.position.y
		if (at>=threshold and at>previous) if rising else (at<=threshold and at<previous):
			reached=true
			break
		previous=at
	_check(reached and int(editor.get("attempt_serial"))==start_serial,"Actual safe wait "+name)

func _easy_ten() -> void:
	await _open(10,["0.04x^2-1.05"])
	await _move_to(665)
	await _jump(1,35)
	await _move_to(740)
	await _result_cycle(10,4,false)

func _easy_eleven() -> void:
	await _open(11,["0.02x^2"])
	await _move_to(300)
	await _jump(1,22)
	await _move_to(390)
	await _wait_cycle("MovingHazardH","x",650)
	await _move_to(500)
	await _jump(1,43)
	await _move_to(680)
	await _wait_cycle("MovingHazardV","y",440)
	await _jump(1,34)
	await _move_to(820)
	await _move_to(960)
	await _result_cycle(11,3,true)

func _single_twelve(full: bool) -> void:
	# One continuous Graph is the upper envelope of the existing flat/ramp pair.
	await _open(12,["0.4*((x-10)+abs(x-10))"])
	await _low_route()
	await _move_to(740)
	await _ticks(35)
	if full:
		await _jump(-1,25)
		await _move_to(480)
		await _move_to(700)
		await _ticks(35)
	await _jump(1,43)
	await _move_to(900)
	if full: await _jump()
	await _wait_cycle("MovingHazardV","y",400)
	await _move_to(1160)
	await _result_cycle(12,4,full)

func _easy_thirteen() -> void:
	await _open(13,["0.7-2*exp(-((x+2)^2)/4)"])
	editor.call("return_to_edit_mode")
	await _ticks(4)
	_check(((editor.get("graphs") as Array)[0] as GraphPlatform).set_domain(true,-3.2,10.5),"Stage13 finite lower Domain")
	editor.call("_on_start_pressed")
	start_serial=int(editor.get("attempt_serial"))
	await _ticks(12)
	await _move_to(825)
	await _wait_cycle("MovingHazardVertical","y",300,false)
	editor.call("_open_gravity_selector")
	editor.call("_apply_gravity_selection",Vector2.UP)
	await _move_to(940)
	await _ticks(80)
	await _wait_cycle("MovingHazardCeiling","x",1140)
	await _jump(1,34)
	await _jump(1,26)
	await _move_to(1415)
	await _result_cycle(13,7,false)

func _probe_cycle(number: int, formula: String) -> void:
	await _open(number,[formula])
	var peak: Array[int]=[int(player.get("coin_count"))]
	player.connect("coin_count_changed",func(count: int) -> void: peak[0]=maxi(peak[0],count))
	for tick: int in range(600):
		Input.action_press(&"move_right")
		if player.is_on_floor() and tick%24==0: Input.action_press(&"jump")
		else: Input.action_release(&"jump")
		await physics_frame
		if bool(editor.get("stage_cleared")) or int(editor.get("attempt_serial"))!=start_serial:break
	print("BYPASS Stage ",number," formula=",formula," peak_coins=",peak[0]," clear=",editor.get("stage_cleared")," death=",int(editor.get("attempt_serial"))!=start_serial," score=",editor.get("last_score"))
	await _close_cycle()

func _run() -> void:
	if OS.get_cmdline_user_args().has("--bypass-only"):
		for number: int in range(10,17):
			for formula: String in ["0","0.3*x"]: await _probe_cycle(number,formula)
	else:
		await _easy_ten()
		await _easy_eleven()
		await _single_twelve(true)
		await _single_twelve(false)
		await _easy_thirteen()
	if failures.is_empty():
		print("LATE STAGE CYCLE VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures:push_error(failure)
		quit(1)
