extends SceneTree
## T5-M6/M7 thesis measurement (2026-10-27), multiplayer adventure 1-1, localhost.
## One coordinator process (run through tools/godot_test.ps1, so it holds the test
## lock) starts a Host and a Client Godot process per condition and, for M7, relays
## the Client's UDP traffic through a delay queue (each direction held DELAY ms, so
## the round trip grows by 2 x DELAY). Game code is not changed: like the existing
## online tests, each process only swaps the transport's PORT constant in memory.
## Both players walk side by side → / ← on the same tick schedule (2 s legs, 4 rounds).
## The Client records, every drawn frame, where the Host's body (P1) is drawn on its
## screen; walking together it should stay still, so frame-to-frame movement after
## each turn has settled is the "shake" (W2-4 measured the same thing). The Client
## also records every reconciliation of its own predicted body.
##   M6: frame rate 60 / 100 / 144 / unlimited, no added delay.
##   M7: added delay 0 / 50 / 100 / 200 ms per direction, 60 fps.
## godot_test.ps1 -Test tests/measure/m67_net.gd -Full -TimeoutSec 1800 [-UserArgs '--only=m6']

const OUT: String = "res://.godot/measure/"
const HOST_PORT: int = 17791
const RELAY_PORT: int = 17792
const LEG_TICKS: int = 120
const ROUNDS: int = 4
const SETTLE_TICKS: int = 30 # Frames right after a turn are not counted as shake.
const RUN_TIMEOUT_MS: int = 90000

var args: Dictionary = {}
var screen: Control
var transport: Node


func _init() -> void:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--") and arg.contains("="):
			var parts: PackedStringArray = arg.trim_prefix("--").split("=", true, 1)
			args[parts[0]] = parts[1]
		elif arg.begins_with("--"):
			args[arg.trim_prefix("--")] = "1"
	if args.has("role"):
		_run_role.call_deferred()
	else:
		_coordinate.call_deferred()


# ------------------------------------------------------------------ coordinator

func _coordinate() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
	var only: String = str(args.get("only", ""))
	var commit: String = OS.get_environment("M_COMMIT")
	print("M67 godot=", Engine.get_version_info()["string"], " cpu=", OS.get_processor_name(), " commit=", commit)
	print("M67 schedule: legs ", LEG_TICKS, " ticks x ", ROUNDS * 2, ", shake counted from ", SETTLE_TICKS, " ticks after each turn")
	if only.is_empty() or only == "m6":
		print("## M6 떨림: Client 화면의 P1, 지연 추가 없음")
		print("M6 | fps | 측정 프레임 | 평균 흔들림 px/프레임 | 최대 px | 95% px | 보정(0.5px 초과) | 결과")
		var rates: Array = [60, 100, 144, 0]
		if args.has("fps-list"):
			rates = Array(str(args["fps-list"]).split(":")).map(func(value: String) -> int: return int(value))
		for fps: int in rates:
			_report("M6", fps, 0, _run_pair(("m6w-fps%d" if args.has("window") else "m6-fps%d") % fps, fps, 0))
	if only.is_empty() or only == "m7":
		print("## M7 지연: 60 fps, 한 방향마다 지연 추가(왕복 +2배)")
		print("M7 | 지연 ms(한 방향) | 측정 프레임 | P1 평균 흔들림 px | P1 최대 px | 보정 횟수(받은 스냅샷) | 0.5px 넘는 보정 | 평균 보정 px | 최대 보정 px | 순간이동(snap) | 확인 안 된 입력 평균 | 결과")
		var reps: int = int(args.get("reps", "1"))
		for delay: int in [0, 50, 100, 200]:
			for rep: int in range(reps):
				_report("M7", 60, delay, _run_pair("m7-delay%d" % delay + ("-r%d" % (rep + 1) if reps > 1 else ""), 60, delay))
	print("M67 DONE")
	quit(0)


func _report(kind: String, fps: int, delay: int, result: Dictionary) -> void:
	if not result.get("ok", false):
		print("%s | %s | 실패: %s" % [kind, str(fps) if kind == "M6" else str(delay), result.get("error", "?")])
		return
	if kind == "M6":
		print("M6 | %s | %d | %.3f | %.2f | %.2f | %d | ok" % ["무제한" if fps == 0 else str(fps), result["frames"], result["shake_mean"], result["shake_max"], result["shake_p95"], result["corrections_over"]])
	else:
		print("M7 | %d | %d | %.3f | %.2f | %d | %d | %.3f | %.2f | %d | %.1f | ok" % [delay, result["frames"], result["shake_mean"], result["shake_max"], result["reconciles"], result["corrections_over"], result["correction_mean"], result["correction_max"], result["snaps"], result["unacked_mean"]])


func _run_pair(tag: String, fps: int, delay: int) -> Dictionary:
	for role: String in ["host", "client"]:
		var stale: String = ProjectSettings.globalize_path(OUT + "%s-%s.json" % [tag, role])
		if FileAccess.file_exists(stale):
			DirAccess.remove_absolute(stale)
		for mark: String in ["go-host", "go-client", "done-host", "done-client"]:
			if FileAccess.file_exists(OUT + tag + "-" + mark):
				DirAccess.remove_absolute(ProjectSettings.globalize_path(OUT + tag + "-" + mark))
	var exe: String = OS.get_executable_path()
	# M6b `--window`: two real windows side by side (960x540), vsync off so the fps
	# cap is the only pacing; otherwise both run headless.
	var window: bool = args.has("window")
	var base: PackedStringArray = PackedStringArray(["--path", ProjectSettings.globalize_path("res://")])
	base.append_array(PackedStringArray(["--resolution", "960x540"]) if window else PackedStringArray(["--headless"]))
	base.append_array(PackedStringArray(["-s", "res://tests/measure/m67_net.gd", "--"]))
	var host_args: PackedStringArray = PackedStringArray(["--log-file", ProjectSettings.globalize_path(OUT + tag + "-host.log")])
	if window:
		host_args.append_array(PackedStringArray(["--position", "0,40"]))
	host_args.append_array(base)
	host_args.append_array(PackedStringArray(["--role=host", "--tag=" + tag, "--fps=%d" % fps, "--port=%d" % HOST_PORT]))
	var client_args: PackedStringArray = PackedStringArray(["--log-file", ProjectSettings.globalize_path(OUT + tag + "-client.log")])
	if window:
		client_args.append_array(PackedStringArray(["--position", "970,40"]))
	client_args.append_array(base)
	client_args.append_array(PackedStringArray(["--role=client", "--tag=" + tag, "--fps=%d" % fps, "--port=%d" % (RELAY_PORT if delay > 0 else HOST_PORT)]))
	var host_pid: int = OS.create_process(exe, host_args)
	OS.delay_msec(800)
	var client_pid: int = OS.create_process(exe, client_args)
	var relay: Dictionary = _relay_open() if delay > 0 else {}
	var deadline: int = Time.get_ticks_msec() + RUN_TIMEOUT_MS
	while (OS.is_process_running(host_pid) or OS.is_process_running(client_pid)) and Time.get_ticks_msec() < deadline:
		if delay > 0:
			_relay_pump(relay, delay * 1000)
			OS.delay_usec(200)
		else:
			OS.delay_msec(20)
	for pid: int in [host_pid, client_pid]:
		if OS.is_process_running(pid):
			OS.kill(pid)
	if delay > 0:
		(relay["client"] as PacketPeerUDP).close()
		(relay["host"] as PacketPeerUDP).close()
	var path: String = OUT + "%s-client.json" % tag
	if not FileAccess.file_exists(path):
		return {"ok": false, "error": "Client result missing (timeout or join failure)"}
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return parsed if parsed is Dictionary else {"ok": false, "error": "bad result file"}


func _relay_open() -> Dictionary:
	var client_side: PacketPeerUDP = PacketPeerUDP.new()
	client_side.bind(RELAY_PORT, "127.0.0.1")
	var host_side: PacketPeerUDP = PacketPeerUDP.new()
	host_side.bind(0, "127.0.0.1")
	host_side.set_dest_address("127.0.0.1", HOST_PORT)
	return {"client": client_side, "host": host_side, "up": [], "down": [], "client_ip": "", "client_port": 0}


## Client → Host packets go "up", Host → Client "down"; each waits delay_usec.
func _relay_pump(relay: Dictionary, delay_usec: int) -> void:
	var now: int = Time.get_ticks_usec()
	var client_side: PacketPeerUDP = relay["client"]
	var host_side: PacketPeerUDP = relay["host"]
	while client_side.get_available_packet_count() > 0:
		var packet: PackedByteArray = client_side.get_packet()
		relay["client_ip"] = client_side.get_packet_ip()
		relay["client_port"] = client_side.get_packet_port()
		(relay["up"] as Array).append([now + delay_usec, packet])
	while host_side.get_available_packet_count() > 0:
		(relay["down"] as Array).append([now + delay_usec, host_side.get_packet()])
	var up: Array = relay["up"]
	while not up.is_empty() and int(up[0][0]) <= now:
		host_side.put_packet(up.pop_front()[1])
	var down: Array = relay["down"]
	if int(relay["client_port"]) > 0:
		client_side.set_dest_address(str(relay["client_ip"]), int(relay["client_port"]))
		while not down.is_empty() and int(down[0][0]) <= now:
			client_side.put_packet(down.pop_front()[1])


# ------------------------------------------------------------------ host / client

func _run_role() -> void:
	var role: String = str(args["role"])
	var tag: String = str(args["tag"])
	Engine.max_fps = int(args.get("fps", "60"))
	if DisplayServer.get_name() != "headless":
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var source: GDScript = load("res://scripts/online_transport.gd")
	source.source_code = source.source_code.replace("const PORT: int = 7777", "const PORT: int = %d" % int(args["port"]))
	if source.reload() != OK:
		_finish(tag, role, {"ok": false, "error": "port patch failed"})
		return
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	transport.set("adventure_progress_path", OUT + "missing-progress.cfg")
	await process_frame
	var ok: bool = false
	if role == "host":
		ok = await _host_flow()
	else:
		ok = await _client_flow()
	if not ok:
		var stage: Control = screen.get("coop_stage") as Control
		_finish(tag, role, {"ok": false, "error": "%s did not reach PLAY in 1-1 (role=%s phase=%s names=%d mode=%s stage=%d unlocked=%d enter=%s has_stage=%s players=%s)" % [
			role, transport.role, transport.phase, transport.player_names.size(), transport.game_mode, transport.selected_stage,
			int(transport.get("adventure_unlocked")), str(transport.get("enter_count")), stage != null, str(_has_slot(stage.get("players"), 2)) if stage != null else "-"]})
		return
	await _mark_and_wait(tag, "go", role)
	await _ticks_physics(30)
	var result: Dictionary = await _walk_and_record(role)
	_finish(tag, role, result)
	await _mark_and_wait(tag, "done", role) # Keep the session open until both are done.
	transport.close_session()
	await process_frame
	quit(0)


func _host_flow() -> bool:
	transport.host_session("호스트")
	if not await _until(func() -> bool: return transport.player_names.size() == 2, 40000):
		return false
	transport.set_ready(true)
	if not await _until(func() -> bool: return transport.phase == "stage_select", 20000):
		return false
	transport.select_mode("adventure")
	transport.select_world(1)
	transport.select_stage(1)
	if transport.request_stage_enter() != OK:
		return false
	return await _until(_in_play, 20000)


func _client_flow() -> bool:
	for attempt: int in range(10):
		if transport.join_session("127.0.0.1", "손님") == OK:
			var deadline: int = Time.get_ticks_msec() + 15000
			while transport.role == "connecting" and Time.get_ticks_msec() < deadline:
				await process_frame
		if transport.role == "client":
			break
		await create_timer(1.0).timeout
	if transport.role != "client":
		return false
	if not await _until(func() -> bool: return transport.player_names.size() == 2, 20000):
		return false
	transport.set_ready(true)
	return await _until(_in_play, 40000)


func _in_play() -> bool:
	var stage: Control = screen.get("coop_stage") as Control
	return transport.phase == "play" and stage != null and _has_slot(stage.get("players"), 2)


func _has_slot(players: Variant, slot: int) -> bool:
	if players is Dictionary:
		return (players as Dictionary).get(slot) != null
	if players is Array:
		return (players as Array).size() > slot and (players as Array)[slot] != null
	return false


func _body(slot: int) -> CharacterBody2D:
	return (screen.get("coop_stage") as Control).get("players")[slot] as CharacterBody2D


func _walk_and_record(role: String) -> Dictionary:
	var remote: CharacterBody2D = _body(1)
	var own: CharacterBody2D = _body(2)
	var drawn_remote: CanvasItem = remote.get("visual") as CanvasItem
	var shake: Array[float] = []
	var csv: PackedStringArray = PackedStringArray(["frame_usec,physics_tick,leg,p1_screen_x,p1_screen_y,p2_screen_x,p1_world_x,p2_world_x,correction_error,p2_body_screen_x"])
	var reconciles: int = 0
	var over: int = 0
	var snaps: int = 0
	var correction_sum: float = 0.0
	var correction_max: float = 0.0
	var unacked_sum: float = 0.0
	var last_host_tick: int = -1
	var tick: int = 0
	var previous: Vector2 = Vector2.INF
	var leg_started_tick: int = 0
	var leg: int = 0
	var total_ticks: int = LEG_TICKS * ROUNDS * 2
	Input.action_press(&"adv_right")
	var physics_counter: Array[int] = [0]
	var counter: Callable = func() -> void: physics_counter[0] += 1
	physics_frame.connect(counter)
	while physics_counter[0] < total_ticks:
		await process_frame
		tick = physics_counter[0]
		var wanted: int = tick / LEG_TICKS
		if wanted != leg and wanted < ROUNDS * 2:
			leg = wanted
			leg_started_tick = tick
			Input.action_release(&"adv_right")
			Input.action_release(&"adv_left")
			Input.action_press(&"adv_left" if leg % 2 == 1 else &"adv_right")
			previous = Vector2.INF
		if role != "client":
			continue
		var at: Vector2 = drawn_remote.get_global_transform_with_canvas().origin
		var own_at: Vector2 = (own.get("visual") as CanvasItem).get_global_transform_with_canvas().origin
		csv.append("%d,%d,%d,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f,%.3f" % [Time.get_ticks_usec(), tick, leg, at.x, at.y, own_at.x, (drawn_remote as Node2D).global_position.x, (own.get("visual") as Node2D).global_position.x, float((own.get("last_reconcile") as Dictionary).get("correction_error", 0.0)), own.get_global_transform_with_canvas().origin.x])
		if tick - leg_started_tick >= SETTLE_TICKS and previous != Vector2.INF:
			shake.append(at.distance_to(previous))
		previous = at
		var info: Dictionary = own.get("last_reconcile") as Dictionary
		if not info.is_empty() and int(info.get("host_tick", -1)) != last_host_tick:
			last_host_tick = int(info["host_tick"])
			reconciles += 1
			var error: float = float(info["correction_error"])
			correction_sum += error
			correction_max = maxf(correction_max, error)
			over += int(error > 0.5)
			snaps += int(str(info["correction_mode"]) == "snap")
			unacked_sum += float(info["unacked_count"])
	physics_frame.disconnect(counter)
	Input.action_release(&"adv_right")
	Input.action_release(&"adv_left")
	if role != "client":
		return {"ok": true}
	var file: FileAccess = FileAccess.open(OUT + str(args["tag"]) + "-client.csv", FileAccess.WRITE)
	file.store_string("\n".join(csv))
	file.close()
	var sorted: Array[float] = shake.duplicate()
	sorted.sort()
	var total: float = 0.0
	for value: float in shake:
		total += value
	return {"ok": true, "frames": shake.size(), "display": DisplayServer.get_name(), "refresh_hz": DisplayServer.screen_get_refresh_rate(), "vsync": DisplayServer.window_get_vsync_mode() if DisplayServer.get_name() != "headless" else -1,
		"shake_mean": total / maxf(1.0, float(shake.size())), "shake_max": sorted.back() if not sorted.is_empty() else 0.0,
		"shake_p95": sorted[int(sorted.size() * 0.95)] if not sorted.is_empty() else 0.0,
		"reconciles": reconciles, "corrections_over": over, "snaps": snaps,
		"correction_mean": correction_sum / maxf(1.0, float(reconciles)), "correction_max": correction_max,
		"unacked_mean": unacked_sum / maxf(1.0, float(reconciles))}


func _finish(tag: String, role: String, result: Dictionary) -> void:
	var file: FileAccess = FileAccess.open(OUT + "%s-%s.json" % [tag, role], FileAccess.WRITE)
	file.store_string(JSON.stringify(result))
	file.close()
	if not result.get("ok", false):
		quit(1)


func _mark_and_wait(tag: String, mark: String, role: String) -> void:
	var file: FileAccess = FileAccess.open(OUT + "%s-%s-%s" % [tag, mark, role], FileAccess.WRITE)
	file.store_string("1")
	file.close()
	var other: String = "client" if role == "host" else "host"
	await _until(func() -> bool: return FileAccess.file_exists(OUT + "%s-%s-%s" % [tag, mark, other]), 30000)


func _until(predicate: Callable, timeout_ms: int) -> bool:
	var deadline: int = Time.get_ticks_msec() + timeout_ms
	while not bool(predicate.call()) and Time.get_ticks_msec() < deadline:
		await process_frame
	return bool(predicate.call())


func _ticks_physics(count: int) -> void:
	for index: int in range(count):
		await physics_frame
