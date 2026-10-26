extends "res://tests/stage_layout_validation.gd"
## T5-M4 thesis measurement (2026-10-27): walking on Graph terrain, sliding off steep
## Graphs, landing from high falls, two Graphs meeting, and Graph ends next to
## platforms. Runs in the real single-puzzle editor on Stage 1 with its filler walls
## removed at run time (the .tscn is not touched); Graphs and Domains are set as a
## player would. Movement is real input, except the fall tests, which place the
## body high above the Graph first. Each condition runs TRIALS times with the
## geometry shifted by a few hundredths of a unit so the 0.1 sampling grid falls
## differently. Game code is not changed.
## godot_test.ps1 -Test tests/measure/m4_physics.gd -Full

const SHIFTS: Array[float] = [0.0, 0.03, 0.05, 0.07, 0.09]
const UNIT: float = 50.0
const HALF_BODY: float = 15.0 # Player collision box half height (px).

var data: StageData


## Open Stage 1 in EDIT, clear its filler walls, add Graphs with optional Domains
## ([] = whole range, [a, b] = Domain), then press PLAY.
func _setup(formulas: Array, domains: Array) -> void:
	main = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	editor = main.get_node("GraphEditor")
	var stage_scenes: Array[PackedScene] = editor.get("stage_scenes") as Array[PackedScene]
	var isolated: GDScript = GDScript.new()
	isolated.source_code = (editor.get_script() as GDScript).source_code.replace(
		"res://scripts/stage_progress.gd", "res://tests/ui_progress_fixture.gd")
	isolated.reload()
	editor.set_script(isolated)
	editor.set("stage_scenes", stage_scenes)
	editor.set("initial_stage_index", 0)
	root.add_child(main)
	await process_frame
	player = main.get_node("Player") as CharacterBody2D
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	data = stage.data
	data.max_graph_count = 3 # In memory only, for two-Graph cases.
	for child: Node in stage.get_children():
		if String(child.name).begins_with("FillWall"):
			child.free()
	for index: int in range(formulas.size()):
		editor.call("_on_add_pressed")
		(editor.get("formula_input") as LineEdit).text = String(formulas[index])
		editor.call("_on_save_pressed")
		var domain: Array = domains[index] if index < domains.size() else []
		if domain.size() == 2:
			((editor.get("graphs") as Array)[index] as GraphPlatform).set_domain(true, float(domain[0]), float(domain[1]))
	editor.call("_on_start_pressed")
	start_serial = int(editor.get("attempt_serial"))
	await _ticks(12)


func _close() -> void:
	Input.action_release(&"adv_left")
	Input.action_release(&"adv_right")
	Input.action_release(&"jump")
	await _ticks(30)
	paused = false
	root.remove_child(main)
	main.free()
	await process_frame


func _math() -> Vector2:
	return data.stage_to_math_position(player.position)


func _died() -> bool:
	return int(editor.get("attempt_serial")) != start_serial


## A: walk right from the start ground onto y = tan(angle)(x - x0).
func _slopes() -> void:
	print("## M4-A 경사 걷기: 출발 발판(위 y=0, 오른쪽 끝 x=0.8)에서 → 300틱, 그 뒤 손 떼고 60틱")
	print("M4A | 각도 | 시행 | 오른 높이 3 이상(또는 x 18) | 멈춤(60틱 동안 2px 미만, 목표 전) | 최고 높이 평균 | 손 뗀 뒤 미끄러짐 평균 px | 죽음")
	for angle: float in [0.0, 15.0, 30.0, 40.0, 45.0, 46.0, 50.0, 60.0, 70.0]:
		var reached: int = 0
		var stalls: int = 0
		var deaths: int = 0
		var height_sum: float = 0.0
		var drift_sum: float = 0.0
		for shift: float in SHIFTS:
			var x0: float = 0.8 + shift
			await _setup(["%.6f*(x-%.3f)" % [tan(deg_to_rad(angle)), x0]], [[x0, 20.0]])
			Input.action_press(&"adv_right")
			var top: float = 0.0
			var history: Array[float] = []
			var stalled: bool = false
			var done: bool = false
			for tick: int in range(300):
				await physics_frame
				if _died() or bool(editor.get("stage_cleared")):
					break
				var at: Vector2 = _math()
				var feet: float = at.y - HALF_BODY / UNIT
				top = maxf(top, feet)
				history.append(player.position.x)
				if feet >= 3.0 or at.x >= 18.0:
					done = true
					break
				if history.size() > 60 and absf(history[-1] - history[-61]) < 2.0 and not stalled:
					stalled = true
			Input.action_release(&"adv_right")
			var before: Vector2 = player.position
			await _ticks(60)
			var drift: float = 0.0 if _died() else player.position.distance_to(before)
			reached += int(done)
			stalls += int(stalled and not done)
			deaths += int(_died())
			height_sum += top
			drift_sum += drift
			await _close()
		var trials: float = float(SHIFTS.size())
		print("M4A | %d° | %d | %d | %d | %.2f | %.1f | %d" % [angle, SHIFTS.size(), reached, stalls, height_sum / trials, drift_sum / trials, deaths])


## B: drop from high above onto a Graph, at ten x positions per surface.
func _falls() -> void:
	print("## M4-B 높은 곳 낙하: 몸을 y 14(위 경계 근처)에 두고 놓음")
	print("M4B | 표면 | 시행 | 위에 섬 | 뚫고 아래로 | 죽음 | 닿기 직전 최대 낙하 속도 px/s(px/틱)")
	for surface: Array in [["0", 0.0], ["0.5x", 26.6], ["x-2", 45.0]]:
		var on_top: int = 0
		var through: int = 0
		var deaths: int = 0
		var fastest: float = 0.0
		var parser: MathFormula = MathFormula.new()
		parser.compile(String(surface[0]))
		var trials: int = 0
		for index: int in range(10):
			var x: float = 4.0 + float(index) * 0.137
			await _setup([surface[0]], [[2.0, 20.0]])
			player.global_position = data.math_to_stage_position(Vector2(x, 14.0))
			player.velocity = Vector2.ZERO
			for tick: int in range(150):
				await physics_frame
				if _died():
					break
				fastest = maxf(fastest, player.velocity.y)
			trials += 1
			if _died():
				deaths += 1
			else:
				var at: Vector2 = _math()
				if at.y - HALF_BODY / UNIT < parser.evaluate(at.x) - 0.2:
					through += 1
				elif player.is_on_floor() or player.get("steep_sliding"):
					on_top += 1
			await _close()
		print("M4B | %s (%.1f°) | %d | %d | %d | %d | %.0f (%.1f)" % [surface[0], surface[1], trials, on_top, through, deaths, fastest, fastest / 60.0])


## C: walk right across the place where two Graphs meet.
func _meetings() -> void:
	print("## M4-C 두 그래프가 만나는 곳: → 500틱, 30틱 멈추면 점프 1회(구조), 뚫림 = 두 그래프 아래로 0.5 넘게")
	print("M4C | 경우 | 시행 | 지나감 | 멈춤 횟수(합) | 점프 구조 뒤 지나감 | 뚫림 | 죽음")
	var cases: Array = [
		["V 26.6° 골짜기", "-0.5*(x-0.8)", "0.5*(x-%.3f)-2.5", 5.8],
		["V 45° 골짜기", "-(x-0.8)", "(x-%.3f)-2.5", 3.3],
		["Λ 26.6° 꼭대기", "0.5*(x-0.8)", "-0.5*(x-%.3f)+2.5", 5.8],
		["X 평지+오르막", "0", "0.4*(x-%.3f)", 8.0],
		["X 평지+위에서 내려오는 선", "0", "-0.4*(x-%.3f)", 8.0],
	]
	for case: Array in cases:
		var passed: int = 0
		var stall_events: int = 0
		var rescued: int = 0
		var fell: int = 0
		var deaths: int = 0
		for shift: float in SHIFTS:
			var meet: float = float(case[3]) + shift
			var a: MathFormula = MathFormula.new()
			var b: MathFormula = MathFormula.new()
			var second: String = String(case[2]) % meet
			a.compile(String(case[1]))
			b.compile(second)
			await _setup([case[1], second], [[0.8, 20.0], [0.8, 20.0]])
			Input.action_press(&"adv_right")
			var history: Array[float] = []
			var jumped: bool = false
			var through: bool = false
			var crossed: bool = false
			var stalled_here: int = 0
			for tick: int in range(500):
				await physics_frame
				if _died() or bool(editor.get("stage_cleared")):
					break
				var at: Vector2 = _math()
				var lowest: float = minf(a.evaluate(at.x), b.evaluate(at.x))
				if at.x > 1.2 and at.y - HALF_BODY / UNIT < lowest - 0.5:
					through = true
					break
				if at.x >= meet + 3.0:
					crossed = true
					break
				history.append(player.position.x)
				if history.size() > 30 and absf(history[-1] - history[-31]) < 1.0:
					stalled_here += 1
					history.clear()
					if not jumped:
						jumped = true
						Input.action_press(&"jump")
						await _ticks(3)
						Input.action_release(&"jump")
			passed += int(crossed)
			stall_events += stalled_here
			rescued += int(crossed and jumped)
			fell += int(through)
			deaths += int(_died())
			await _close()
		print("M4C | %s | %d | %d | %d | %d | %d | %d" % [case[0], SHIFTS.size(), passed, stall_events, rescued, fell, deaths])


## D: start ground (top y 0, right edge x 0.8) → constant Graph y = c → goal ground
## (top y 0, left edge x 19.6), walking right to the Exit.
func _ends() -> void:
	print("## M4-D 그래프 끝 ↔ 발판: 출발 발판 → y=c → 도착 발판, → 900틱")
	print("M4D | c(발판 대비 높이) | 그래프 끝 | 시행 | 출구 도착 | 출발쪽 이음에서 멈춤 | 도착쪽 이음에서 멈춤 | 떨어짐(죽음)")
	for row: Array in [[-0.2, 0.0], [-0.12, 0.0], [-0.1, 0.0], [0.0, 0.0], [0.1, 0.0], [0.2, 0.0], [0.0, -0.3], [0.0, -0.1]]:
		var c: float = float(row[0])
		var cleared: int = 0
		var stuck_start: int = 0
		var stuck_goal: int = 0
		var deaths: int = 0
		for shift: float in SHIFTS:
			var end_x: float = 19.6 + float(row[1]) - shift * 0.5
			await _setup(["%.3f" % c], [[0.8 + shift * 0.5, end_x]])
			Input.action_press(&"adv_right")
			var history: Array[float] = []
			var stuck_at: float = NAN
			for tick: int in range(900):
				await physics_frame
				if _died() or bool(editor.get("stage_cleared")):
					break
				history.append(player.position.x)
				if history.size() > 60 and absf(history[-1] - history[-61]) < 2.0:
					stuck_at = _math().x
					break
			cleared += int(bool(editor.get("stage_cleared")))
			deaths += int(_died())
			if not is_nan(stuck_at):
				if stuck_at < 10.0:
					stuck_start += 1
				else:
					stuck_goal += 1
			await _close()
		print("M4D | %+.2f (%+.0f px) | %s | %d | %d | %d | %d | %d" % [c, c * UNIT, "발판 앞 %.1f 틈" % -float(row[1]) if float(row[1]) < 0.0 else "발판에 닿음", SHIFTS.size(), cleared, stuck_start, stuck_goal, deaths])


func _run() -> void:
	var only: String = ""
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--only="):
			only = arg.trim_prefix("--only=")
	if only.is_empty() or only == "a":
		await _slopes()
	if only.is_empty() or only == "b":
		await _falls()
	if only.is_empty() or only == "c":
		await _meetings()
	if only.is_empty() or only == "d":
		await _ends()
	print("M4 DONE trials_per_condition=", SHIFTS.size())
	quit(0)
