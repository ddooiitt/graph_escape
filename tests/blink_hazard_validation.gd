extends "res://tests/stage_layout_validation.gd"

const FIXTURE: PackedScene = preload("res://tests/blink_hazard_fixture.tscn")
const PREVIEW: GDScript = preload("res://scripts/stage_map_preview.gd")
var blink: Area2D

func _shape_off() -> bool:
	return (blink.get_node("CollisionShape2D") as CollisionShape2D).disabled

func _wait_phase(target: int, limit: int = 225) -> void:
	var reached: bool = false
	for tick: int in range(limit):
		await physics_frame
		if int(blink.get("phase")) == target:
			reached = true
			break
	_check(reached, "Phase reachable %d" % target)

func _preview() -> void:
	var stage: EscapeStage = FIXTURE.instantiate() as EscapeStage
	var preview: Control = PREVIEW.new() as Control
	preview.call("set_stage", stage)
	var points: int = 0
	var expected: PackedVector2Array = PackedVector2Array([Vector2(420,545),Vector2(550,545),Vector2(650,545)])
	for shape: Dictionary in preview.get("shapes"):
		if shape["source"] != "BlinkHazard": continue
		_check(shape["kind"]=="blink_point" and shape["label"]==String.chr(65+points) and shape["position"]==expected[points] and shape["size"]==Vector2(38,38), "Detached Preview point / order / physical size")
		points+=1
	_check(points==3,"Preview all A/B/C points without duplicate body")
	root.add_child(preview)
	preview.size=Vector2(420,220)
	await process_frame
	preview.queue_redraw()
	await process_frame
	preview.free()
	stage.free()

func _open_fixture() -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	editor = main.get_node("GraphEditor")
	var isolated: GDScript = GDScript.new()
	isolated.source_code = (editor.get_script() as GDScript).source_code.replace("res://scripts/stage_progress.gd", "res://tests/ui_progress_fixture.gd")
	_check(isolated.reload() == OK, "Isolated editor compiles")
	editor.set_script(isolated)
	editor.set("stage_scenes", [FIXTURE] as Array[PackedScene])
	editor.set("initial_stage_index", 0)
	root.add_child(main)
	await process_frame
	player = main.get_node("Player") as CharacterBody2D
	blink = (editor.get("current_stage") as EscapeStage).get_node("BlinkHazard") as Area2D
	editor.call("_on_add_pressed")
	(editor.get("formula_input") as LineEdit).text = "0"
	editor.call("_on_save_pressed")



func _cycle() -> void:
	await _open_fixture()
	_check(_shape_off() and int(blink.get("phase"))==0 and blink.position==Vector2(420,545), "EDIT starts hidden A / contact OFF")
	await _ticks(20)
	_check(float(blink.get("elapsed"))==0.0,"EDIT phase stopped")
	editor.call("_on_start_pressed")
	start_serial=int(editor.get("attempt_serial"))
	var frames: int=0
	var expected_lengths: Array[int]=[90,60,75]
	for point: int in range(3):
		_check(blink.position==[Vector2(420,545),Vector2(550,545),Vector2(650,545)][point],"Fixed A/B/C position")
		for state: int in range(3):
			_check(int(blink.get("phase"))==state,"Ordered hidden / warning / active")
			frames=0
			while int(blink.get("phase"))==state and frames<130:
				await physics_frame
				frames+=1
				if int(blink.get("phase"))==state and frames>2:
					_check(_shape_off()==(state!=2),"Collision only active")
			_check(absi(frames-expected_lengths[state])<=1,"Timing point %d state %d = %d ticks"%[point,state,frames])
	_check(int(blink.get("point_index"))==0 and int(blink.get("phase"))==0,"C returns hidden A")
	_check(blink.has_node("WorldVisual") and blink.get_child_count()==2,"One physical body / shared visual")
	await _move_to(230)
	await _wait_phase(1)
	editor.call("_toggle_pause")
	var at: float=float(blink.get("elapsed"))
	await _ticks(35)
	_check(paused and float(blink.get("elapsed"))==at and _shape_off(),"Pause freezes warning / collision OFF")
	editor.call("_close_pause")
	await _ticks(8)
	_check(float(blink.get("elapsed"))!=at,"Resume continues warning")
	editor.call("_open_item_targets", &"differentiate")
	at=float(blink.get("elapsed"))
	await _ticks(35)
	_check(paused and float(blink.get("elapsed"))==at and is_instance_valid(editor.get("transform_preview")),"Physical Item Preview freezes phase")
	editor.call("_cancel_calculus_workspace")
	await _wait_phase(2)
	editor.call("_toggle_pause")
	at=float(blink.get("elapsed"))
	await _ticks(20)
	_check(paused and float(blink.get("elapsed"))==at and not _shape_off(),"Pause freezes active")
	editor.call("_close_pause")
	Input.action_press(&"restart")
	await _ticks(1)
	Input.action_release(&"restart")
	await _ticks(5)
	_check(not bool(editor.call("is_play_active")) and _shape_off() and int(blink.get("phase"))==0 and int(blink.get("point_index"))==0 and float(blink.get("elapsed"))==0.0,"R initializes hidden A / EDIT")
	editor.call("_on_start_pressed")
	start_serial=int(editor.get("attempt_serial"))
	await _move_to(40)
	await _ticks(8)
	at=float(blink.get("elapsed"))
	await _ticks(20)
	_check(bool(editor.get("stage_cleared")) and float(blink.get("elapsed"))==at and _shape_off(),"Physical Exit Clear stops phase / contact")
	await _close()

func _close() -> void:
	paused=false
	root.remove_child(main)
	main.free()
	await process_frame

func _overlap() -> void:
	await _open_fixture()
	editor.call("_on_start_pressed")
	start_serial=int(editor.get("attempt_serial"))
	await _move_to(420)
	await _wait_phase(1)
	# Player is stationary at A before activation; ordinary movement, no teleport.
	await _ticks(45)
	_check(int(blink.get("phase"))==1 and _shape_off() and int(editor.get("attempt_serial"))==start_serial,"Standing in warning safely")
	blink.emit_signal("body_entered",player)
	await _ticks(2)
	_check(int(editor.get("attempt_serial"))==start_serial,"Warning residual signal ignored")
	for tick: int in range(50):
		await physics_frame
		if int(editor.get("attempt_serial"))!=start_serial: break
	_check(int(editor.get("attempt_serial"))!=start_serial,"Activation kills already overlapping Player via actual Area2D")
	_check(int(blink.get("point_index"))==0 and int(blink.get("phase"))==0 and float(blink.get("elapsed"))<0.05,"Death initializes hidden A")
	await _ticks(5)
	_check(bool(editor.call("is_play_active")) and _shape_off(),"Death respawns PLAY / hidden Collision OFF")
	start_serial=int(editor.get("attempt_serial"))
	blink.emit_signal("body_entered",player)
	await _ticks(2)
	_check(int(editor.get("attempt_serial"))==start_serial,"Hidden stale signal ignored")
	# A second real contact enters an already active shape.
	await _wait_phase(2)
	Input.action_press(&"move_right")
	for tick: int in range(95):
		await physics_frame
		if int(editor.get("attempt_serial"))!=start_serial:break
	Input.action_release(&"move_right")
	_check(int(editor.get("attempt_serial"))!=start_serial,"Actual entry into active shape Death")
	await _ticks(5)
	await _close()

func _run() -> void:
	await _preview()
	await _cycle()
	await _overlap()
	if failures.is_empty():
		print("BLINK HAZARD VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures:push_error(failure)
		quit(1)
