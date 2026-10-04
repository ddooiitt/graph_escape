extends "res://tests/stage_layout_validation.gd"

const ORBIT: PackedScene = preload("res://scenes/orbit_hazard.tscn")
const FIXTURE: PackedScene = preload("res://tests/orbit_hazard_fixture.tscn")
const PREVIEW: GDScript = preload("res://scripts/stage_map_preview.gd")
var orbit: Node2D


func _geometry() -> void:
	var detached: Node2D = ORBIT.instantiate() as Node2D
	detached.set("orbit_center", Vector2(-80, 200))
	detached.set("start_angle_degrees", 0.0)
	_check((detached.call("orbit_position", 0.0) as Vector2).distance_to(Vector2(-15, 200)) < 0.01, "Configured center/start angle")
	_check((detached.call("orbit_position", 1.5) as Vector2).distance_to(Vector2(-80, 265)) < 0.01, "Clockwise quarter period")
	_check((detached.call("orbit_position", 6.0) as Vector2).distance_to(Vector2(-15, 200)) < 0.01, "One complete period")
	detached.set("orbit_direction", 1)
	_check((detached.call("orbit_position", 1.5) as Vector2).distance_to(Vector2(-80, 135)) < 0.01, "Counterclockwise quarter period")
	detached.set("orbit_period", 12.0)
	_check((detached.call("orbit_position", 3.0) as Vector2).distance_to(Vector2(-80, 135)) < 0.01, "Configured period")
	detached.free()
	var stage: EscapeStage = FIXTURE.instantiate() as EscapeStage
	var preview: Control = PREVIEW.new() as Control
	preview.call("set_stage", stage)
	var paths: int = 0
	var bodies: int = 0
	for shape: Dictionary in preview.get("shapes"):
		if shape["kind"] == "orbit_path":
			paths += 1
			_check((shape["points"] as PackedVector2Array).size() == 65 and shape["position"] == Vector2(420, 480), "Detached Preview full fixed-center orbit")
		if shape["source"] == "OrbitHazard" and shape["kind"] == "moving_hazard":
			bodies += 1
			_check(shape["position"] == Vector2(420, 545) and shape["size"] == Vector2(38, 38), "Preview initial body / physical size")
	_check(paths == 3 and bodies == 1, "Preview includes centerline / swept bounds / body")
	root.add_child(preview)
	preview.size = Vector2(420, 220)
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
	orbit = (editor.get("current_stage") as EscapeStage).get_node("OrbitHazard") as Node2D
	editor.call("_on_add_pressed")
	(editor.get("formula_input") as LineEdit).text = "0"
	editor.call("_on_save_pressed")


func _states() -> void:
	await _open_fixture()
	var initial: Vector2 = Vector2(420, 545)
	_check(orbit.position == initial and (orbit.get_node("CollisionShape2D") as CollisionShape2D).disabled, "EDIT initial / collision disabled")
	_check(orbit.has_node("WorldVisual") and (orbit.get("guides") as Array).size() == 3, "Shared visual / world orbit guides")
	await _ticks(20)
	_check(orbit.position == initial and float(orbit.get("elapsed")) == 0.0, "EDIT phase stopped")
	# Actual collision overlap in EDIT using a standalone physical probe.
	var probe: CharacterBody2D = CharacterBody2D.new()
	var probe_shape: CollisionShape2D = CollisionShape2D.new()
	var rectangle: RectangleShape2D = RectangleShape2D.new()
	rectangle.size = Vector2(30, 30)
	probe_shape.shape = rectangle
	probe.add_child(probe_shape)
	probe.position = initial
	root.add_child(probe)
	await _ticks(4)
	_check(not (orbit as Area2D).overlaps_body(probe), "EDIT actual overlap disabled")
	probe.free()
	editor.call("_on_start_pressed")
	start_serial = int(editor.get("attempt_serial"))
	await _ticks(20)
	_check(not (orbit.get_node("CollisionShape2D") as CollisionShape2D).disabled and orbit.position != initial, "PLAY collision and phase enabled")
	_check(absf(orbit.position.distance_to(Vector2(420,480)) - 65.0) < 0.01, "Live circular radius")
	var phase: float = float(orbit.get("elapsed"))
	var at: Vector2 = orbit.position
	await _ticks(360)
	_check(orbit.position.distance_to(at) < 1.2 and absf(float(orbit.get("elapsed")) - phase) < 0.02, "Live complete period repeats")
	await _move_to(240)
	editor.call("_toggle_pause")
	phase = float(orbit.get("elapsed"))
	at = orbit.position
	await _ticks(30)
	_check(paused and orbit.position == at and float(orbit.get("elapsed")) == phase, "Pause freezes phase")
	editor.call("_close_pause")
	await _ticks(10)
	_check(orbit.position != at, "Resume advances phase")
	_check(int((editor.get("inventory") as Dictionary).get(&"differentiate",0)) == 1, "Physical Item pickup")
	editor.call("_open_item_targets", &"differentiate")
	phase = float(orbit.get("elapsed"))
	at = orbit.position
	await _ticks(30)
	_check(paused and orbit.position == at and float(orbit.get("elapsed")) == phase and is_instance_valid(editor.get("transform_preview")), "Item Preview freezes phase / displays Graph")
	editor.call("_cancel_calculus_workspace")
	await _ticks(8)
	_check(not paused and orbit.position != at, "Preview Cancel resumes")
	# Walk into the moving Area2D through ordinary Player input; no teleport.
	Input.action_press(&"move_right")
	for tick: int in range(65):
		await physics_frame
		if player.position.x >= 420.0 or int(editor.get("attempt_serial")) != start_serial: break
	Input.action_release(&"move_right")
	for tick: int in range(400):
		await physics_frame
		if int(editor.get("attempt_serial")) != start_serial: break
	_check(int(editor.get("attempt_serial")) != start_serial, "Orbit physical contact Death")
	_check(float(orbit.get("elapsed")) < 0.1 and orbit.position.distance_to(initial) < 7.0, "Death resets phase / start angle")
	await _ticks(8)
	_check(bool(editor.call("is_play_active")) and bool(orbit.get("gameplay_enabled")), "Death respawns in PLAY")
	Input.action_press(&"restart")
	await _ticks(1)
	Input.action_release(&"restart")
	await _ticks(5)
	_check(not bool(editor.call("is_play_active")) and orbit.position == initial and float(orbit.get("elapsed")) == 0.0, "R resets phase and returns EDIT")
	_check((orbit.get_node("CollisionShape2D") as CollisionShape2D).disabled, "R disables contact")
	editor.call("_on_start_pressed")
	await _ticks(8)
	_check(bool(orbit.get("gameplay_enabled")) and orbit.position != initial, "EDIT to PLAY restarts")
	start_serial = int(editor.get("attempt_serial"))
	await _move_to(40)
	await _ticks(8)
	phase = float(orbit.get("elapsed"))
	at = orbit.position
	await _ticks(20)
	_check(bool(editor.get("stage_cleared")) and orbit.position == at and float(orbit.get("elapsed")) == phase and (orbit.get_node("CollisionShape2D") as CollisionShape2D).disabled, "Physical Exit / Clear freezes phase and disables contact")
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


func _run() -> void:
	await _geometry()
	await _states()
	if failures.is_empty():
		print("ORBIT HAZARD VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures: push_error(failure)
		quit(1)
