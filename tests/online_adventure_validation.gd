extends SceneTree
## B1 Multiplayer Adventure flow with two real processes: Lobby → Host-only
## mode window → Adventure Stage Select (Host progress locks) → Stage 1 enters
## the placeholder 1-1 straight into PLAY (no EDIT) → both players move with
## real input/physics → menu back to Stage Select → mode window → Lobby.
## B4: Stage 1 zones — door waiting, joint fall/trap deaths at the checkpoint
## (Graphs kept), both-in-door zone change, re-entry from 1-1, 1-3 exit Clear
## with the Host's unlock save.

const MARKS: String = "res://.godot/adventure/"
const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const PROGRESS: GDScript = preload("res://scripts/adventure_progress.gd")
const BOSS: GDScript = preload("res://scripts/adventure_boss.gd")
var screen: Control
var transport: Node
var failures: Array[String] = []
var phases_seen: Array[String] = []

func _init() -> void:
	if "--test-port" in OS.get_cmdline_user_args():
		# Test-only port (same approach as the MP pair runner); production stays 7777.
		var source: GDScript = load("res://scripts/online_transport.gd")
		source.source_code = source.source_code.replace("const PORT: int = 7777", "const PORT: int = 17777")
		if source.reload() != OK:
			push_error("Test-port fixture compilation failed")
			quit(1)
			return
	_run.call_deferred()

func _run() -> void:
	screen = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	current_scene = screen
	transport = screen.get_node("Transport")
	# Never read or write the real player's progress file during checks.
	transport.set("adventure_progress_path", MARKS + "missing-progress.cfg")
	if "--host" in OS.get_cmdline_user_args() and FileAccess.file_exists(MARKS + "missing-progress.cfg"):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(MARKS + "missing-progress.cfg")) # Last run's Clear.
	transport.changed.connect(func() -> void:
		if phases_seen.is_empty() or phases_seen.back() != transport.phase:
			phases_seen.append(transport.phase)
	)
	transport.message.connect(func(text: String) -> void: print(text))
	await process_frame
	# `--only=w3`: World 3 steps alone (user rule 2026-10-16: check only what
	# changed). Starts as after the Stage 6 Clear: 월드 2's cards, Stage 7 open.
	var only_w3: bool = "--only=w3" in OS.get_cmdline_user_args()
	# D2 (2026-10-18): World 1 zones are twice as long; the older steps cover the
	# original part only, `--only=w1` checks the new part and the flags.
	var only_w1: bool = "--only=w1" in OS.get_cmdline_user_args()
	RULES.set_section_a_only(not only_w1)
	if "--host" in OS.get_cmdline_user_args() and only_w1:
		transport.host_session("호스트")
		await _w1_only_host()
	elif only_w1:
		for attempt: int in range(6):
			if transport.join_session("127.0.0.1", "손님") == OK:
				var deadline: int = Time.get_ticks_msec() + 20000
				while transport.role == "connecting" and Time.get_ticks_msec() < deadline:
					await process_frame
			if transport.role == "client":
				break
			await create_timer(1.0).timeout
		await _w1_only_client()
	elif "--host" in OS.get_cmdline_user_args() and only_w3:
		_rules_checks()
		transport.host_session("호스트")
		await _w3_only_host()
	elif "--host" in OS.get_cmdline_user_args():
		_rules_checks()
		await _stack_physics_checks()
		await _step_up_checks()
		await _stuck_jump_checks()
		_remote_smooth_checks()
		_input_wait_checks()
		_progress_checks()
		transport.host_session("호스트")
		await _host()
	elif only_w3:
		for attempt: int in range(6):
			if transport.join_session("127.0.0.1", "손님") == OK:
				var deadline: int = Time.get_ticks_msec() + 20000
				while transport.role == "connecting" and Time.get_ticks_msec() < deadline:
					await process_frame
			if transport.role == "client":
				break
			await create_timer(1.0).timeout
		await _w3_only_client()
	else:
		# The Host runs its offline checks before opening the room, so an early
		# join can time out; retry (test-only flake fix, B8).
		for attempt: int in range(6):
			if transport.join_session("127.0.0.1", "손님") == OK:
				var deadline: int = Time.get_ticks_msec() + 20000
				while transport.role == "connecting" and Time.get_ticks_msec() < deadline:
					await process_frame
			if transport.role == "client":
				break
			await create_timer(1.0).timeout
		await _client()
	for action: String in ["adv_left", "adv_right", "jump", "ui_up"]:
		Input.action_release(action)
	transport.close_session()
	await process_frame
	current_scene = null
	screen.queue_free()
	for player: Node in root.get_node("/root/GameAudio").get_children():
		if player is AudioStreamPlayer:
			(player as AudioStreamPlayer).stop() # A sound still playing at quit reports a leak.
	await process_frame
	await process_frame
	for failure: String in failures:
		push_error(failure)
	print("ADVENTURE B1 VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)

func _check(value: bool, text: String) -> void:
	if not value:
		failures.append(text)

func _wait(predicate: Callable, text: String, timeout: int = 15000) -> void:
	var deadline: int = Time.get_ticks_msec() + timeout
	while not predicate.call() and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(bool(predicate.call()), text)
	if not failures.is_empty():
		for failure: String in failures:
			push_error(failure)
		print("ADVENTURE B1 VALIDATION FAILED")
		quit(1)
		await process_frame

func _mark(value: String) -> void:
	var file: FileAccess = FileAccess.open(MARKS + value + "-" + transport.role, FileAccess.WRITE)
	file.store_string("ready")
	file.close()

func _sync(value: String) -> void:
	_mark(value)
	var other: String = "client" if transport.role == "host" else "host"
	await _wait(func() -> bool: return FileAccess.file_exists(MARKS + value + "-" + other), "Both peers reached " + value)

## A key press and release in one frame (GUI buttons act on Enter's release).
func _tap_key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)


func _key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)
	await process_frame

func _hold(code: Key, pressed: bool) -> void:
	var key: InputEventKey = InputEventKey.new()
	key.keycode = code
	key.physical_keycode = code
	key.pressed = pressed
	Input.parse_input_event(key) # Real InputMap/Gameplay path, not moved transforms.

func _ticks(count: int) -> void:
	for index: int in range(count):
		await physics_frame
		await process_frame

func _stage() -> Control:
	return screen.get("coop_stage") as Control

func _body(slot: int) -> CharacterBody2D:
	return _stage().get("players")[slot] as CharacterBody2D

## Optional screenshots (non-headless `--capture`) at both reference sizes.
func _capture(name: String) -> void:
	if not "--capture" in OS.get_cmdline_user_args():
		return
	var sizes: Array[Vector2i] = [Vector2i(1280, 720)]
	if "--capture-1900" in OS.get_cmdline_user_args():
		sizes.append(Vector2i(1900, 960)) # Resizing live windows can stall a busy PC.
	for dimensions: Vector2i in sizes:
		root.size = dimensions
		await _ticks(4)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s%s-%s-%d.png" % [MARKS, name, transport.role, dimensions.x])
	root.size = Vector2i(1280, 720)
	await _ticks(2)

func _view(name: String) -> Control:
	return screen.get(name) as Control

func _rules_checks() -> void:
	_check(RULES.ZONE_SIZE == Vector2(2800, 700) and RULES.ZONE_SIZE / RULES.PIXELS_PER_UNIT == Vector2(56, 14), "Zone size 2800×700 = 56×14 units")
	_check(", ".join(RULES.zone_ids(1)) == "1-1, 1-2, 1-3" and ", ".join(RULES.zone_ids(4)) == "4-1, 4-2, 4-3" and ", ".join(RULES.zone_ids(7)) == "7-1, 7-2, 7-3" and RULES.zone_ids(10).is_empty(), "Three checkpoint zones per Stage, Stage 7 too (W3-1)")
	_check(str(RULES.world_stages(3)) == "[7, 8, 9]" and RULES.world_of(7) == 3 and RULES.is_boss_stage(9) and RULES.has_content(7) and RULES.has_content(8) and RULES.has_content(9) and RULES.zone_count(7) == 3 and RULES.zone_count(8) == 3 and RULES.zone_count(9) == 3 and RULES.zone_count(1) == 3, "World 3 = Stages 7-9 (W3-0)")
	_check(RULES.is_boss_stage(3) and RULES.is_boss_stage(6) and not RULES.is_boss_stage(4) and RULES.world_of(3) == 1 and RULES.world_of(4) == 2, "Bosses on Stages 3 and 6; Stage 4 starts World 2")
	_check(RULES.has_content(6) and RULES.zone_layout("6-3").get("boss") == "generator" and RULES.zone_layout("6-2").get("circuit", false), "W2-3b content: Stages 1-6 with the 6-3 generator boss")
	_check(RULES.zone_layout("3-2")["size"] == Vector2(1240, 700) and RULES.zone_layout("3-2")["fixed"] and (RULES.zone_layout("3-2")["cannons"] as Array).size() == 3, "3-2: one fixed screen with three cannons (U31)")
	for zone: String in RULES.zone_ids(2):
		_check(not (RULES.zone_layout(zone)["launchers"] as Array).is_empty(), zone + " has arrow launchers (U30)")
	_defense_checks()
	var finals: Array[bool] = []
	for zone: String in RULES.zone_ids(1):
		var layout: Dictionary = RULES.zone_layout(zone)
		finals.append(bool(layout["door"]["final"]))
		_check(layout["edit_points"].size() == (2 if zone == "1-2" else 1) and layout["spawn"] == Vector2(200, 560), zone + ": edit points (1-2 split at the pillar), shared start")
	_check(finals == [false, false, true], "Only x-3 has the exit; x-1/x-2 have doors (U02)")

## Offline real-physics check of the stacking rules on a StaticBody floor.
func _stack_physics_checks() -> void:
	var lab: Node2D = Node2D.new()
	root.add_child(lab)
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.position = Vector2(400, 700)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(800, 100)
	shape.shape = box
	floor_body.add_child(shape)
	lab.add_child(floor_body)
	var bodies: Array[CharacterBody2D] = []
	for slot: int in [1, 2]:
		var body: CharacterBody2D = (load("res://scenes/coop_player.tscn") as PackedScene).instantiate() as CharacterBody2D
		body.set("slot", slot)
		body.set("authoritative", true)
		body.set("player_mask", 3)
		body.position = Vector2(400, 635 - 30 * (slot - 1)) # Slot 2 on slot 1's head.
		lab.add_child(body)
		bodies.append(body)
	bodies[0].set("stack_partner", bodies[1])
	bodies[1].set("stack_partner", bodies[0])
	for frozen: bool in [true, false]:
		for step: int in range(20): # Settle both on the floor / head.
			await physics_frame
			for body: CharacterBody2D in bodies:
				body.call("simulate", 1.0 / 60.0, 0.0, false)
		var start_y: float = bodies[0].position.y
		var top_start: float = bodies[1].position.y
		bodies[0].set("partner_frozen", frozen)
		for step: int in range(10):
			await physics_frame
			bodies[0].call("simulate", 1.0 / 60.0, 0.0, step == 0)
			bodies[1].call("simulate", 1.0 / 60.0, 0.0, false)
			var gap: float = bodies[0].position.y - bodies[1].position.y
			if not frozen and gap > 15.0 and gap < 30.0:
				bodies[1].call("lift_by", gap - 30.0, bodies[0])
		if frozen:
			_check(absf(bodies[0].position.y - start_y) < 1.0 and absf(bodies[1].position.y - top_start) < 1.0, "Lower player cannot jump into the frozen editor on its head")
		else:
			_check(start_y - bodies[0].position.y > 30.0 and top_start - bodies[1].position.y > 30.0, "Lower player's jump lifts a non-editor on its head")
	lab.queue_free()
	await process_frame

## Offline real physics: a 5px ledge is walked up, a 10px one still blocks
## (adventure step_height); the puzzle-mode default (0) never steps.
func _step_up_checks() -> void:
	for case: Array in [[5.0, 5.0, true], [10.0, 5.0, false], [5.0, 0.0, false]]:
		var lab: Node2D = Node2D.new()
		root.add_child(lab)
		for rect: Rect2 in [Rect2(0, 650, 400, 100), Rect2(400, 650 - float(case[0]), 400, 100)]:
			var body: StaticBody2D = StaticBody2D.new()
			body.position = rect.get_center()
			var shape: CollisionShape2D = CollisionShape2D.new()
			var box: RectangleShape2D = RectangleShape2D.new()
			box.size = rect.size
			shape.shape = box
			body.add_child(shape)
			lab.add_child(body)
		var player: CharacterBody2D = (load("res://scenes/coop_player.tscn") as PackedScene).instantiate() as CharacterBody2D
		player.set("slot", 1)
		player.set("authoritative", true)
		player.set("step_height", case[1])
		player.position = Vector2(340, 630)
		lab.add_child(player)
		for step: int in range(60):
			await physics_frame
			player.call("simulate", 1.0 / 60.0, 1.0 if step > 10 else 0.0, false)
		_check((player.position.x > 450.0) == case[2], "Ledge %dpx with step %dpx: %s (x=%.1f)" % [int(case[0]), int(case[1]), "walks up" if case[2] else "blocks", player.position.x])
		lab.queue_free()
		await process_frame

## User video 2026-10-14: a body stuck inside a Graph drawn across it (still
## "grounded") pressed jump again and again; the jumps piled up (-450 each)
## and flung it far up once the Graph turned into a wire. A floor jump now sets
## the vertical speed: freed, it rises like one normal jump at most.
func _stuck_jump_checks() -> void:
	var lab: Node2D = Node2D.new()
	root.add_child(lab)
	var floor_body: StaticBody2D = StaticBody2D.new()
	floor_body.position = Vector2(400, 690)
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(800, 100)
	shape.shape = box
	floor_body.add_child(shape)
	lab.add_child(floor_body)
	var body: CharacterBody2D = (load("res://scenes/coop_player.tscn") as PackedScene).instantiate() as CharacterBody2D
	body.set("slot", 2)
	body.set("authoritative", true)
	body.set("player_mask", 3)
	body.position = Vector2(400, 625)
	lab.add_child(body)
	for step: int in range(20):
		await physics_frame
		body.call("simulate", 1.0 / 60.0, 0.0, false)
	var graph: GraphPlatform = (load("res://scenes/graph_platform.tscn") as PackedScene).instantiate() as GraphPlatform
	graph.position = Vector2(300, 640)
	graph.x_min = 0.0
	graph.x_max = 6.0
	graph.pixels_per_unit = 50.0
	lab.add_child(graph)
	graph.try_set_formula("0.5") # 25 px up: across the 30 px body.
	graph.confirm_graph()
	graph.activate_collision()
	for step: int in range(40):
		await physics_frame
		body.call("simulate", 1.0 / 60.0, 0.0, step % 7 == 0)
	var stuck_speed: float = body.velocity.y
	graph.deactivate_collision()
	graph.collision_body.collision_layer = 32 # Now a wire: no ground.
	var start_y: float = body.position.y
	var top: float = start_y
	for step: int in range(60):
		await physics_frame
		body.call("simulate", 1.0 / 60.0, 0.0, false)
		top = minf(top, body.position.y)
	_check(stuck_speed >= -451.0 and start_y - top < 130.0, "Stuck jumps never pile up: freed, it rises one jump at most (stuck v %.0f, rose %.0f px)" % [stuck_speed, start_y - top])
	lab.queue_free()
	await process_frame

## W2-4: the Client draws the remote body one step per physics tick (with the
## camera and the own body), a snapshot arriving between ticks does not move
## it, and arrival jitter only eases its speed (no freeze, no jump).
func _remote_smooth_checks() -> void:
	var body: CharacterBody2D = (load("res://scenes/coop_player.tscn") as PackedScene).instantiate() as CharacterBody2D
	body.set("slot", 1)
	root.add_child(body)
	body.set_physics_process(false) # Ticks are driven by hand below.
	var speed: float = 250.0 / 60.0
	var arrivals: Dictionary = {} # Client tick → Host snapshot ticks arriving just before it.
	var lag: Array[int] = [1, 1, 1, 1, 6, 6, 6, 6, 2, 2, 1, 1] # Runs of early and late packets.
	for index: int in range(100):
		var tick: int = 1 + index * 3
		var at: int = tick + lag[index % lag.size()]
		arrivals[at] = arrivals.get(at, []) + [tick]
	var drawn: Callable = func() -> float: return body.position.x + (body.get("visual") as Node2D).position.x
	var still: bool = true
	var steps: Array[float] = []
	for tick: int in range(1, 290):
		for host_tick: int in arrivals.get(tick, []):
			var before: float = drawn.call()
			body.call("queue_snapshot", {"position": [100.0 + host_tick * speed, 625.0], "velocity": [250.0, 0.0], "grounded": true, "rotation": 0.0, "generation": 0}, host_tick)
			if tick > 20 and absf(drawn.call() - before) > 0.001:
				still = false
		var last: float = drawn.call()
		body.call("_physics_process", 1.0 / 60.0)
		if tick > 30:
			steps.append(drawn.call() - last)
	_check(still, "Remote body: a snapshot between ticks does not move the drawn body")
	_check(steps.min() > speed * 0.85 and steps.max() < speed * 1.15, "Remote body: jittery arrivals only ease the speed, no freeze or jump (steps %.2f..%.2f px, walk %.2f)" % [steps.min(), steps.max(), speed])
	body.queue_free()

## W2-4b (Codex review): a Host that fell 120 inputs behind catches up while
## the Client keeps sending one per tick; a jump pressed while the Client waits
## for ACKs goes out with its next input.
func _input_wait_checks() -> void:
	var host: Node = load("res://scripts/online_transport.gd").new()
	host.role = "host"
	host.phase = "play"
	root.add_child(host)
	var queue: Array = host.get("_host_inputs")
	var sent: int = 0
	for index: int in range(120):
		sent += 1
		queue.append({"sequence": sent, "axis": 1.0, "jump": false, "held": false, "defend": 0, "turn": 0})
	var released_at: int = -1
	for tick: int in range(600):
		sent += 1
		queue.append({"sequence": sent, "axis": 0.0 if tick >= 100 else 1.0, "jump": false, "held": false, "defend": 0, "turn": 0})
		host.set("_input_received_ms", Time.get_ticks_msec())
		for intent: Dictionary in host.call("take_client_inputs"):
			if released_at < 0 and is_zero_approx(float(intent["axis"])):
				released_at = tick
	# Codex reproduction: one per tick kept 118 waiting and applied the release at tick 121.
	_check(queue.size() <= host.INPUT_DRAIN_AT and int(host.get("last_input_sequence")) == sent - queue.size() and released_at >= 100 and released_at <= 115, "A Host 120 inputs behind catches up (queue %d, every input once; the release sent at tick 100 applied at %d)" % [queue.size(), released_at])
	host.free()
	var client: Node = load("res://scripts/online_transport.gd").new()
	client.role = "client"
	client.remote_id = 1
	client.phase = "play"
	root.add_child(client)
	for index: int in range(client.MAX_INPUT_HISTORY):
		client.call("submit_player_input", 0.0, false)
	var busy: bool = client.call("submit_player_input", 0.0, true) == ERR_BUSY and client.call("submit_player_input", 0.0, false) == ERR_BUSY
	client.call("acknowledge_inputs", 60)
	var resumed: bool = client.call("submit_player_input", 0.0, false) == OK and bool(client.input_history.back()["jump"])
	var once: bool = client.call("submit_player_input", 0.0, false) == OK and not bool(client.input_history.back()["jump"])
	_check(busy and resumed and once, "A jump pressed while waiting for the Host is sent once with the next input")
	for index: int in range(client.MAX_INPUT_HISTORY - client.input_history.size()):
		client.call("submit_player_input", 0.0, false)
	client.call("submit_player_input", 0.0, true) # Kept while waiting…
	client.call("cancel_busy_jump") # …then a menu / device hold blocks input.
	client.call("acknowledge_inputs", 200)
	_check(client.call("submit_player_input", 0.0, false) == OK and not bool(client.input_history.back()["jump"]), "A kept jump is dropped once input is blocked (menu, device, editor)")
	client.free()

func _progress_checks() -> void:
	var path: String = MARKS + "progress-unit.cfg"
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	_check(PROGRESS.load_unlocked(path) == 1, "No progress file → Stage 1 open")
	_check(PROGRESS.record_clear(1, path) == 2 and PROGRESS.load_unlocked(path) == 2, "Clear Stage 1 → Stage 2 saved")
	_check(PROGRESS.record_clear(1, path) == 2, "Re-clear never lowers progress")
	_check(PROGRESS.record_clear(6, path) == 7 and PROGRESS.record_clear(9, path) == 10 and PROGRESS.record_clear(12, path) == 10, "Stage 6 opens World 3; Stage 9 saves 10 (all cleared); invalid Stage ignored")
	_check(PROGRESS.SAVE_PATH != "user://stage_progress.cfg", "Separate from the SP puzzle progress file")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _mode_window_checks(is_host: bool) -> void:
	await _wait(func() -> bool: return transport.phase == "stage_select" and _view("mode_screen").visible, "Lobby READY → mode window")
	_check(transport.game_mode == "" and not _view("adventure_select").visible, "Only the mode window is shown")
	var adventure_button: Button = _view("mode_screen").get("adventure_button") as Button
	_check(adventure_button.disabled != is_host and (_view("mode_screen").get("puzzle_button") as Button).disabled != is_host, "Only the Host can choose the mode (Adventure or Puzzle, MPZ-0)")
	_check(transport.select_mode("coop") == ERR_UNAUTHORIZED, "The archived Co-op mode cannot be chosen")
	if not is_host:
		_check(screen.get_viewport().gui_get_focus_owner() == null, "Client mode window has no default focus (no accidental disconnect)")
	_check(transport.select_stage(1) == ERR_UNAUTHORIZED and transport.request_stage_enter() != OK, "No Stage choice/entry before a mode")

func _host() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Client joined")
	transport.set_ready(true)
	await _mode_window_checks(true)
	await _capture("mode")
	await _sync("mode-window")
	# Mouse only (user decision 2026-10-08): no focus, Enter/ESC do nothing.
	_check(screen.get_viewport().gui_get_focus_owner() == null, "Host mode window has no keyboard focus")
	await _key(KEY_ENTER)
	await _key(KEY_ESCAPE)
	await _ticks(4)
	_check(transport.game_mode == "" and transport.phase == "stage_select", "Enter / ESC do nothing in the mode window")
	await _click(_view("mode_screen").get("adventure_button") as Control)
	await _wait(func() -> bool: return transport.game_mode == "adventure" and _view("adventure_select").visible, "Host clicks 모험 모드")
	# W3-0 (user decision 2026-10-16): world cards → Stage cards, like the
	# single-player select; ← → / Enter / ESC and the mouse, Host only.
	_check(transport.adventure_unlocked == 1 and transport.selected_stage == 1 and transport.adventure_world == 0, "Fresh Host progress: the world cards, Stage 1")
	var select: Control = _view("adventure_select")
	var cards: Array = select.get("cards")
	_check(cards.size() == 3 and (cards[0] as Button).text.contains("월드 1") and (cards[2] as Button).text.contains("잠김"), "Three world cards; 월드 3 is locked")
	await _key(KEY_RIGHT)
	await _wait(func() -> bool: return transport.selected_stage == 4, "→ selects 월드 2 (its first Stage)")
	await _key(KEY_ENTER)
	await _ticks(4)
	_check(transport.adventure_world == 0, "A locked world does not open")
	await _key(KEY_LEFT)
	await _wait(func() -> bool: return transport.selected_stage == 1, "← back to 월드 1")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.adventure_world == 1 and (select.get("title") as Label).text.contains("월드 1"), "Enter opens 월드 1's Stage cards")
	await _key(KEY_RIGHT)
	await _wait(func() -> bool: return transport.selected_stage == 2, "→ selects Stage 2")
	_check(transport.request_stage_enter() == ERR_UNAVAILABLE, "Locked Stage 2 cannot be entered")
	await _key(KEY_ENTER)
	await _ticks(4)
	_check(transport.phase == "stage_select", "Enter on a locked Stage does nothing")
	_check(transport.select_stage(10) == ERR_UNAUTHORIZED and transport.select_world(4) == ERR_UNAUTHORIZED, "Only Stages 1-9, Worlds 0-3")
	await _capture("select-locked")
	await _sync("stage-2-selected")
	await _sync("client-requested")
	await _ticks(10)
	_check(transport.selected_stage == 2 and transport.phase == "stage_select", "Client select/enter requests are ignored in Adventure")
	# ESC: Stage cards → world cards → mode window; Adventure again starts on the world cards.
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.adventure_world == 0 and transport.game_mode == "adventure", "ESC → world cards")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.game_mode == "" and _view("mode_screen").visible, "ESC again → mode window")
	await _sync("back-to-mode")
	_check(transport.select_mode("adventure") == OK, "Host re-picks Adventure")
	await _wait(func() -> bool: return transport.selected_stage == 1 and transport.adventure_world == 0 and _view("adventure_select").visible, "Stage 1 / world cards again")
	await _sync("adventure-again")
	await _click(select.get("cards")[0] as Control)
	await _wait(func() -> bool: return transport.adventure_world == 1, "Clicking the selected world card opens it")
	await _ticks(2)
	await _click(select.get("cards")[1] as Control)
	await _wait(func() -> bool: return transport.selected_stage == 2, "Clicking Stage 2 selects it")
	await _click(select.get("cards")[0] as Control)
	await _wait(func() -> bool: return transport.selected_stage == 1, "Clicking Stage 1 selects it")
	await _click(select.get("cards")[0] as Control)
	await _play_checks()
	await _sync("pause-sent")
	await _ticks(10)
	_check(not transport.coop_paused and transport.phase == "play", "Adventure ignores the legacy shared pause request")
	await _edit_host()
	await _b3_host()
	await _b4_host()
	await _sync("moved")
	await _wait(func() -> bool: return transport.phase == "stage_select" and _stage() == null and _view("adventure_select").visible and transport.game_mode == "adventure", "Client menu → shared Adventure Stage Select")
	await _sync("returned")
	await _b4_clear_host()
	_check(transport.select_mode("") == OK, "Back to the mode window")
	await _wait(func() -> bool: return _view("mode_screen").visible, "Mode window again")
	(_view("mode_screen").get("back_button") as Button).pressed.emit()
	await _wait(func() -> bool: return transport.phase == "lobby" and transport.game_mode == "" and (screen.get("lobby_panel") as Control).visible, "Mode window → Lobby")
	await _sync("lobby")

func _client() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Joined")
	transport.set_ready(true)
	await _mode_window_checks(false)
	_check(transport.select_mode("adventure") == ERR_UNAUTHORIZED, "Client cannot choose the mode")
	await _sync("mode-window")
	await _wait(func() -> bool: return transport.game_mode == "adventure" and transport.selected_stage == 2 and transport.adventure_world == 1 and _view("adventure_select").visible and (_view("adventure_select").get("title") as Label).text.contains("월드 1"), "Client mirrors Adventure / 월드 1 / Stage 2")
	await _key(KEY_LEFT)
	await _key(KEY_ESCAPE)
	await _click(_view("adventure_select").get("cards")[0] as Control)
	await _ticks(6)
	_check(transport.selected_stage == 2 and transport.adventure_world == 1 and transport.select_world(0) == ERR_UNAUTHORIZED, "Client keys and clicks change nothing (view only)")
	await _sync("stage-2-selected")
	_check(transport.select_stage(1) == ERR_UNAUTHORIZED, "Client cannot change the Stage directly")
	transport.request_flow("select", 1)
	transport.request_flow("enter")
	await _sync("client-requested")
	await _wait(func() -> bool: return transport.game_mode == "" and _view("mode_screen").visible, "Client follows the mode window")
	await _sync("back-to-mode")
	await _wait(func() -> bool: return transport.game_mode == "adventure" and transport.selected_stage == 1, "Client mirrors Stage 1")
	await _sync("adventure-again")
	await _play_checks()
	_check(transport.request_flow("pause") == OK, "Client can send the legacy pause request")
	await _sync("pause-sent")
	await _edit_client()
	await _b3_client()
	await _b4_client()
	# Local menu: ESC → 스테이지 선택으로 (Client requests, Host executes).
	await _key(KEY_ESCAPE)
	var menu: Control = _stage().get("menu") as Control
	_check(menu.visible and (_stage().get("menu_resume") as Button).has_focus(), "ESC opens the local menu")
	await _sync("moved")
	(_stage().get("menu_leave") as Button).pressed.emit()
	await _wait(func() -> bool: return transport.phase == "stage_select" and _stage() == null and _view("adventure_select").visible, "Client back on Adventure Stage Select")
	await _sync("returned")
	await _b4_clear_client()
	await _wait(func() -> bool: return transport.phase == "lobby" and transport.game_mode == "", "Client follows to Lobby")
	await _sync("lobby")

const POINT: String = "1-1/edit/0"
const PENCIL_X: float = 830.0 # Beside the 1-1 region origin (900).

func _window() -> Control:
	return _stage().get("edit_window") as Control

func _formula() -> LineEdit:
	return _window().get("formula_input") as LineEdit

func _graph() -> GraphPlatform:
	return _stage().get("edit_graphs")[POINT] as GraphPlatform

func _hint() -> Label:
	return _stage().get("edit_hints")[POINT] as Label

## Walk the own player with real keys until it reaches the target x.
func _walk_to(target: float) -> void:
	var own: int = transport.local_slot()
	for step: int in range(600):
		var dx: float = target - _body(own).position.x
		if absf(dx) < 6.0:
			break
		_hold(KEY_RIGHT, dx > 0.0)
		_hold(KEY_LEFT, dx < 0.0)
		await _ticks(1)
	_hold(KEY_RIGHT, false)
	_hold(KEY_LEFT, false)
	await _ticks(4)

func _type(text: String) -> void:
	for character: String in text:
		var key: InputEventKey = InputEventKey.new()
		key.pressed = true
		key.unicode = character.unicode_at(0)
		root.push_input(key, true)
	await process_frame

func _type_replace(text: String) -> void:
	_formula().grab_focus()
	_formula().select_all()
	await _key(KEY_BACKSPACE)
	await _type(text)

## Real mouse press/release at a point inside a control (its center by default).
func _click(control: Control, local: Vector2 = Vector2(-1, -1)) -> void:
	var at: Vector2 = control.get_global_rect().get_center() if local.x < 0.0 else control.get_global_transform() * local
	for pressed: bool in [true, false]:
		var click: InputEventMouseButton = InputEventMouseButton.new()
		click.button_index = MOUSE_BUTTON_LEFT
		click.pressed = pressed
		click.position = at
		click.global_position = at
		root.push_input(click, true)
		await process_frame

## Real mouse drag across a control by dx pixels.
func _drag(control: Control, dx: float) -> void:
	var start: Vector2 = control.get_global_rect().get_center()
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = start
	press.global_position = start
	root.push_input(press, true)
	await process_frame
	for step: int in range(1, 11):
		var motion: InputEventMouseMotion = InputEventMouseMotion.new()
		motion.position = start + Vector2(dx * step / 10.0, 0)
		motion.global_position = motion.position
		motion.button_mask = MOUSE_BUTTON_MASK_LEFT
		root.push_input(motion, true)
		await process_frame
	var release: InputEventMouseButton = press.duplicate() as InputEventMouseButton
	release.pressed = false
	release.position = start + Vector2(dx, 0)
	release.global_position = release.position
	root.push_input(release, true)
	await process_frame

## Click a keypad button by its label with the mouse (buttons never take focus).
func _press_button(label: String) -> void:
	for button: Button in _window().get("buttons"):
		if button.text == label:
			var at: Vector2 = button.get_global_rect().get_center()
			for pressed: bool in [true, false]:
				var click: InputEventMouseButton = InputEventMouseButton.new()
				click.button_index = MOUSE_BUTTON_LEFT
				click.pressed = pressed
				click.position = at
				click.global_position = at
				root.push_input(click, true)
				await process_frame

func _edit_host() -> void:
	await _sync("edit-start")
	await _walk_to(PENCIL_X)
	await _wait(func() -> bool: return _hint().visible and _hint().text == "G 수정하기", "Hint G 수정하기 on the pencil (edit key G, 2026-10-11)")
	# Jump + E: the editor hangs in the air without gravity (user decision 2026-10-08).
	_hold(KEY_UP, true)
	await _ticks(6)
	_hold(KEY_UP, false)
	await _key(KEY_G)
	await _wait(func() -> bool: return transport.edit_owners.get(POINT, 0) == 1 and _window().visible, "Jump + E opens the editor mid-air")
	var hang_y: float = _body(1).position.y
	await _ticks(30)
	_check(not _body(1).is_on_floor() and absf(_body(1).position.y - hang_y) < 0.5, "The mid-air editor hangs still (no gravity)")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.edit_owners.is_empty() and not _window().visible, "ESC closes the mid-air editor")
	await _wait(func() -> bool: return _body(1).is_on_floor(), "Gravity returns after editing")
	await _key(KEY_G)
	await _wait(func() -> bool: return transport.edit_owners.get(POINT, 0) == 1 and _window().visible, "E opens the editor after Host confirmation")
	_check((_stage().get("edit_grids")[POINT] as Node2D).visible and bool(_stage().get("_overview")) and String(_stage().get("_focus_point")) == POINT and _formula().has_focus() and _formula().is_editing(), "Editor: own grid, framed grid ±5 view (T4-E5), typing focus in edit mode")
	var x: float = _body(1).position.x
	_hold(KEY_RIGHT, true)
	await _ticks(15)
	_hold(KEY_RIGHT, false)
	_check(absf(_body(1).position.x - x) < 1.0, "Editor stands still")
	await _type("0.5x+1")
	await _wait(func() -> bool: return transport.edit_drafts.get(POINT, "") == "0.5x+1", "Draft for the screenshots")
	await _capture("edit-editor")
	await _type_replace("")
	await _wait(func() -> bool: return transport.edit_drafts.get(POINT, "") == "", "Empty line clears the draft")
	await _sync("p1-editing")
	await _sync("p2-busy-checked")
	_check(absf(_body(1).position.x - x) < 1.0 and _body(2).position.x - _body(1).position.x >= 29.0, "The frozen editor is a wall: the partner cannot push it")
	await _type("1")
	await _wait(func() -> bool: return transport.edit_drafts.get(POINT, "") == "1", "Typed draft reaches the Host state")
	await _sync("draft-seen")
	await _type_replace("sin(")
	await _key(KEY_BACKSLASH)
	_check(transport.edit_owners.get(POINT, 0) == 1 and transport.edit_graphs.is_empty() and (_window().get("error_label") as Label).text.contains("완전하지") and not _formula().text.contains("\\"), "Incomplete formula: warning, editor stays open, nothing confirmed")
	await _wait(func() -> bool: return transport.edit_drafts.get(POINT, "") == "", "Incomplete text clears the partner preview")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return not transport.edit_owners.has(POINT) and not _window().visible and not bool(_stage().get("_overview")) and String(_stage().get("_focus_point")).is_empty(), "ESC cancels the draft; camera follows the player again")
	_check(transport.edit_graphs.is_empty() and not _graph().visible and not (_stage().get("menu") as Control).visible, "Cancel keeps no Graph; ESC did not open the menu")
	await _key(KEY_G)
	await _wait(func() -> bool: return transport.edit_owners.get(POINT, 0) == 1 and _window().visible, "Re-open the editor")
	_check(_formula().text.is_empty(), "No confirmed formula yet → empty line")
	await _press_button("1")
	_check(_formula().text == "1", "Focused button + Enter inserts the token")
	# No caret keys (user request 2026-10-10): ")" steps over the auto-closed one.
	_check(not (_window().get("buttons") as Array).any(func(button: Button) -> bool: return button.text in ["◀", "▶"]), "No caret keys on the keypad")
	await _press_button("sin")
	await _press_button(")")
	await _press_button("2")
	_check(_formula().text == "1sin()2", "\")\" steps over the auto-closed parenthesis")
	await _press_button("C")
	await _press_button("1")
	await _press_button("2")
	await _press_button("⌫")
	_check(_formula().text == "1", "⌫ deletes before the caret")
	_check(_formula().has_focus() and (_window().get("buttons") as Array).all(func(button: Button) -> bool: return button.focus_mode == Control.FOCUS_NONE), "Mouse buttons keep the typing focus in the line")
	await _key(KEY_DOWN)
	_check(_formula().has_focus(), "↓ never leaves the formula line")
	_check((_window().get("buttons") as Array).any(func(button: Button) -> bool: return button.text == "*") and (_window().get("buttons") as Array).any(func(button: Button) -> bool: return button.text == "/"), "Multiply / divide labels are * and /")
	await _capture("edit-buttons")
	await _key(KEY_ENTER) # Enter confirms too (user decision 2026-10-08).
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT) == "1" and not transport.edit_owners.has(POINT) and _graph().visible and _graph().collision_active, "Confirm key closes the editor with a real-collision Graph")
	await _sync("p1-confirmed")
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT) == "1.5" and _graph().formula == "1.5", "Client re-edit confirmed by the Host")
	await _sync("p2-confirmed")
	await _sync("p2-cleared") # P2 waits under the Graph's far end (B3 collision).
	# Real collision: run and jump onto y = 1.5 (75px above the floor).
	await _hop_onto_graph()
	await _wait(func() -> bool: return _body(1).is_on_floor() and _body(1).position.x > 905.0 and absf(_body(1).position.y - (640.0 - 75.0 - 15.0)) < 4.0, "P1 stands on the confirmed Graph (real collision)")
	await _sync("on-graph")

func _edit_client() -> void:
	await _sync("edit-start")
	await _sync("p1-editing")
	await _wait(func() -> bool: return transport.edit_owners.get(POINT, 0) == 1 and (_stage().get("edit_banner") as Control).visible and not bool(_stage().get("_overview")) and String(_stage().get("_focus_point")).is_empty(), "Partner: banner, own play camera while P1 edits (T4-E5)")
	_check(not _window().visible and not (_stage().get("edit_grids")[POINT] as Node2D).visible, "Partner has no edit window or grid")
	var x: float = _body(2).position.x
	_hold(KEY_RIGHT, true)
	await _ticks(10)
	_hold(KEY_RIGHT, false)
	_check(_body(2).position.x > x + 10.0, "Partner keeps moving while P1 edits")
	await _capture("edit-partner")
	await _walk_to(PENCIL_X + 30.0) # Beside the editor: players collide (B3).
	await _wait(func() -> bool: return _hint().visible and _hint().text == "편집 사용 중입니다", "Busy hint on the pencil")
	await _key(KEY_G)
	_check(transport.request_adventure_edit("open", POINT) == OK, "Client may still send an open request")
	await _ticks(10)
	_check(transport.edit_owners.get(POINT, 0) == 1 and not _window().visible, "One editor per point")
	_hold(KEY_LEFT, true) # Walk into the editor from the side.
	await _ticks(20)
	_hold(KEY_LEFT, false)
	await _sync("p2-busy-checked")
	var preview: GraphPlatform = _stage().get("edit_previews")[POINT] as GraphPlatform
	await _wait(func() -> bool: return preview.visible and preview.formula == "1" and not preview.collision_active, "Partner sees the draft preview without collision")
	await _sync("draft-seen")
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT) == "1" and _graph().visible and _graph().collision_active and not bool(_stage().get("_overview")) and String(_stage().get("_focus_point")).is_empty() and not preview.visible, "Confirmed Graph on the Client; camera back")
	await _sync("p1-confirmed")
	await _key(KEY_G)
	await _wait(func() -> bool: return transport.edit_owners.get(POINT, 0) == 2 and _window().visible, "Anyone can re-edit (Client)")
	_check(_formula().text == "1", "Re-edit starts from the confirmed formula")
	await _type_replace("1.5")
	await _key(KEY_BACKSLASH)
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT) == "1.5" and not transport.edit_owners.has(POINT) and _graph().formula == "1.5", "Client re-edit confirmed")
	await _sync("p2-confirmed")
	await _hop_onto_graph() # Out of P1's way, over the void on the y=1.5 Graph.
	await _walk_to(1400.0)
	await _sync("p2-cleared")
	await _sync("on-graph")
	await _wait(func() -> bool: return _body(1).position.y < 560.0, "Client sees P1 on the Graph")

func _b3_host() -> void:
	# P1 leaves the Graph and waits on the floor at x=600; P2 comes from x≈400.
	await _walk_to(600.0)
	await _wait(func() -> bool: return _body(1).is_on_floor() and _body(1).position.y > 600.0, "P1 back on the floor")
	await _sync("b3-p1-ready")
	var before: float = _body(1).position.x
	await _wait(func() -> bool: return _body(1).position.x < before - 20.0, "P2 walking into P1 pushes it (Host physics)", 20000)
	_check(_body(2).position.x - _body(1).position.x >= 29.0, "Side contact never overlaps the bodies")
	await _sync("b3-pushed")
	await _wait(func() -> bool: return _body(2).is_on_floor() and absf(_body(2).position.y - (_body(1).position.y - 30.0)) < 3.0 and absf(_body(2).position.x - _body(1).position.x) < 30.0, "P2 stands on P1's head", 20000)
	# The lower player's jump lifts the one on its head (user decision 2026-10-08).
	await _sync("b3-lift-start")
	var start_y: float = _body(2).position.y
	var lowest: float = start_y
	_hold(KEY_UP, true)
	await _ticks(2)
	_hold(KEY_UP, false)
	for tick: int in range(45):
		await _ticks(1)
		lowest = minf(lowest, _body(2).position.y)
	_check(start_y - lowest > 40.0, "P1's jump lifts P2 on its head (Host, rose %.1f)" % (start_y - lowest))
	await _wait(func() -> bool: return _body(1).is_on_floor() and absf(_body(2).position.y - (_body(1).position.y - 30.0)) < 3.0 and absf(_body(2).position.x - _body(1).position.x) < 30.0, "P2 lands back on P1's head after the lift")
	await _sync("b3-lift-end")
	var top_x: float = _body(2).position.x
	var p1_start: float = _body(1).position.x
	_hold(KEY_RIGHT, true)
	await _ticks(5)
	_hold(KEY_RIGHT, false)
	_check(absf(_body(2).position.x - top_x) < 2.0 and _body(1).position.x > p1_start + 15.0, "Lower P1 walks out; P2 on its head is not carried (P2 %.1f→%.1f, P1 %.1f→%.1f)" % [top_x, _body(2).position.x, p1_start, _body(1).position.x])
	await _sync("b3-head")

func _b3_client() -> void:
	# Arrows only; A/D never move. No item slots any more (W2-0, user decision
	# 2026-10-14): F is the interact key and does nothing away from a lever.
	var x: float = _body(2).position.x
	_hold(KEY_D, true)
	await _ticks(12)
	_hold(KEY_D, false)
	_check(absf(_body(2).position.x - x) < 1.0, "D does not move in Adventure (arrows only)")
	await _key(KEY_F)
	await _ticks(4)
	_check(_stage().get("slot_panels") == null and absf(_body(2).position.x - x) < 1.0, "No item slots; F away from a lever does nothing")
	await _sync("b3-p1-ready")
	_hold(KEY_LEFT, true) # From the right side, into P1.
	await _wait(func() -> bool: return _marked_other("b3-pushed"), "Host saw the push", 20000)
	_hold(KEY_LEFT, false)
	await _sync("b3-pushed")
	# Jump onto P1's head: hold ← for a few ticks, then stop over it.
	_hold(KEY_UP, true)
	_hold(KEY_LEFT, true)
	await _ticks(2)
	_hold(KEY_UP, false)
	await _ticks(7)
	_hold(KEY_LEFT, false)
	await _sync("b3-lift-start")
	var start_y: float = _body(2).position.y
	var lowest: float = start_y
	_mark("b3-lift-end")
	while not FileAccess.file_exists(MARKS + "b3-lift-end-host"):
		lowest = minf(lowest, _body(2).position.y)
		await process_frame
	_check(start_y - lowest > 40.0, "Client P2 rises with the remote P1's jump (rose %.1f)" % (start_y - lowest))
	await _wait(func() -> bool: return absf(_body(2).position.y - (_body(1).position.y - 30.0)) < 3.0, "Client P2 rests on P1 again")
	await _sync("b3-lift-end")
	await _sync("b3-head")

func _marked_other(value: String) -> bool:
	_mark(value)
	return FileAccess.file_exists(MARKS + value + "-" + ("client" if transport.role == "host" else "host"))

func _play_checks() -> void:
	await _wait(func() -> bool: return transport.phase == "play" and _stage() != null and _stage().get_script() == load("res://scripts/adventure_stage.gd") and (_stage().get("players") as Dictionary).size() == 2, "Stage 1 → Adventure 1-1 PLAY")
	_check("edit" not in phases_seen and "play_preparing" not in phases_seen and transport.graph_states.is_empty(), "No EDIT/PLAY preparation phase in Adventure")
	var spawn: Vector2 = RULES.zone_layout("1-1")["spawn"]
	_check(_body(1).position.distance_to(spawn + Vector2(-20, 0)) < 1.0 and _body(2).position.distance_to(spawn + Vector2(20, 0)) < 1.0, "Both start at the zone spawn, side by side")
	await _wait(func() -> bool: return _body(1).position.y > 600 and _body(2).position.y > 600 and absf(_body(1).velocity.y) < 1.0, "Both land on the real floor")
	await _sync("landed")
	# Each peer walks its own player right with the real key path.
	var own: int = transport.local_slot()
	var start: float = _body(own).position.x
	_hold(KEY_RIGHT, true)
	await _ticks(40)
	_hold(KEY_RIGHT, false)
	_check(_body(own).position.x > start + 100.0, "Own player walks right by real input")
	await _sync("walked")
	var partner: int = 3 - own
	await _wait(func() -> bool: return _body(partner).position.x > spawn.x + 100.0, "Partner movement arrives (Host authority / snapshot)")
	var zoom: float = (_stage().get("camera") as Camera2D).zoom.y
	_check(is_equal_approx(zoom, maxf(_stage().size.y / RULES.ZONE_SIZE.y, 0.25)), "Camera shows the full zone height")
	await _capture("play")
	await _sync("captured")


## Run and jump from the 1-1 floor onto the y = 1.5 Graph (75px up).
func _hop_onto_graph() -> void:
	await _walk_to(820.0)
	_hold(KEY_RIGHT, true)
	_hold(KEY_UP, true)
	await _ticks(2)
	_hold(KEY_UP, false)
	await _ticks(45)
	_hold(KEY_RIGHT, false)

## Hold → (tapping ↑ when blocked) until the own player is in the door/exit.
func _run_to_door() -> void:
	var own: int = transport.local_slot()
	var last_x: float = _body(own).position.x
	var stall: int = 0
	_hold(KEY_RIGHT, true)
	for step: int in range(1800):
		await _ticks(1)
		if transport.phase != "play" or _stage() == null or transport.exited[own]:
			break
		if not Input.is_action_pressed("adv_right"):
			_hold(KEY_RIGHT, true) # A window focus change releases held keys.
		var x: float = _body(own).position.x
		stall = stall + 1 if x - last_x < 0.5 else 0
		last_x = x
		if stall > 8:
			_hold(KEY_UP, true)
			await _ticks(2)
			_hold(KEY_UP, false)
			stall = 0
	_hold(KEY_RIGHT, false)

func _at_spawn(slot: int) -> bool:
	var spawn: Vector2 = RULES.zone_layout(_stage().get("zone_id"))["spawn"]
	return _body(slot).visible and absf(_body(slot).position.x - (spawn.x + (-20.0 if slot == 1 else 20.0))) < 10.0 # A held key may add one tick. and _body(slot).position.y < 641.0

## T4-E6: a fixed zone is shown whole from entry, centred, never on the player.
func _whole_zone_shown() -> bool:
	var stage: Control = _stage()
	var camera: Camera2D = stage.get("camera")
	return bool(stage.get("fixed_view")) and absf(camera.get_screen_center_position().x - (stage.get("zone_size") as Vector2).x * 0.5) < 2.0


func _zone_ready(zone: String) -> bool:
	return transport.phase == "play" and _stage() != null and _stage().get("zone_id") == zone and (_stage().get("players") as Dictionary).size() == 2

func _b4_host() -> void:
	await _sync("b4-start")
	_check(transport.adventure_zone == 1 and _stage().get("zone_id") == "1-1" and not bool(_stage().get("door_final")), "1-1 has a door, not the exit")
	# P1 alone in the door waits hidden; the zone does not change (U03).
	await _hop_onto_graph()
	await _run_to_door()
	await _wait(func() -> bool: return transport.exited[1] and not _body(1).visible, "P1 enters the door and waits hidden")
	_check(transport.request_adventure_edit("open", POINT) == ERR_BUSY, "A body waiting in the door cannot open an edit point")
	_check(transport.phase == "play" and transport.adventure_zone == 1 and (_stage().get("status_label") as Label).visible, "One player alone keeps the zone (waiting notice)")
	await _sync("p1-in-door")
	# P2 falls into the void → both restart at the 1-1 start (U04).
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "P2's fall is a joint death")
	await _wait(func() -> bool: return not transport.exited[1] and _at_spawn(1) and _at_spawn(2), "Both respawn at the 1-1 start, the waiting P1 too")
	await _ticks(10)
	_check(transport.respawn_generations == {1: 1, 2: 1} and transport.adventure_deaths == 1 and _stage().get("_death_reason") == "fall", "Fall death: one death, one new generation per player")
	_check(transport.edit_graphs.get(POINT) == "1.5" and _graph().visible and _graph().collision_active, "Confirmed Graph kept after the death")
	await _sync("respawned")
	# P2 (right of P1) goes in first; then P1 → both in → 1-2.
	await _sync("p2-in-door")
	_check(transport.exited[2] and not _body(2).visible, "P2 waits in the door")
	await _capture("door-wait")
	await _hop_onto_graph()
	await _run_to_door()
	await _wait(func() -> bool: return _zone_ready("1-2"), "Both in the door → 1-2 behind a fade", 20000)
	_check(transport.adventure_zone == 2 and transport.edit_graphs.is_empty() and transport.adventure_deaths == 0 and not transport.exited[1] and not transport.exited[2], "1-2 starts clean (new edit point, no exits)")
	_check(phases_seen.slice(-4) == ["stage_fade_out", "stage_loading", "edit_fade_in", "play"], "Zone change runs the fade/load barrier")
	_check((_stage().get("title_label") as Label).text == "1-2", "Title 1-2 shown")
	await _ticks(4)
	_check(_body(1).get("entry_offset") != Vector2.ZERO, "Players slide out of the wall (presentation)")
	await _wait(func() -> bool: return _body(1).get("entry_offset") == Vector2.ZERO and _at_spawn(1) and _at_spawn(2), "Entry slide ends at the 1-2 start")
	await _capture("zone-2")
	await _sync("zone-2")
	# P2 runs into the spikes: a trap death restarts both at 1-2, not 1-1.
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "Trap death", 20000)
	_check(_stage().get("_death_reason") == "trap", "Spike Area (not a fall) killed")
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Both restart at the 1-2 checkpoint")
	await _ticks(10)
	_check(transport.adventure_zone == 2 and _stage().get("zone_id") == "1-2" and transport.adventure_deaths == 1, "Checkpoint stays 1-2; one trap contact is one death")
	await _sync("trap-death")
	# Test fixture: the Host's contact check passes, so the pillar pencil need
	# not be reached; the per-point ownership protocol is what is checked.
	transport.edit_contact = func(_slot: int, _point: String) -> bool: return true
	_check(transport.request_adventure_edit("open", "1-2/edit/0") == OK, "P1 opens 1-2 point A")
	await _sync("a-open")
	await _wait(func() -> bool: return transport.edit_owners == {"1-2/edit/0": 1, "1-2/edit/1": 2} and _window().visible, "Both edit their own point at once")
	_check(transport.request_adventure_edit("open", "1-2/edit/1") == ERR_BUSY, "A point in use cannot be taken; one point per player")
	await _type("0.3x")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.edit_graphs.get("1-2/edit/0") == "0.3x" and transport.edit_owners == {"1-2/edit/1": 2}, "P1 confirms A while P2 still edits B")
	await _sync("a-confirmed")
	await _wait(func() -> bool: return transport.edit_graphs.get("1-2/edit/1") == "-0.3x" and transport.edit_owners.is_empty(), "P2 confirms B")
	await _sync("b-confirmed")

func _b4_client() -> void:
	await _sync("b4-start")
	await _sync("p1-in-door")
	await _wait(func() -> bool: return transport.exited[1] and not _body(1).visible, "Client: P1 waits hidden in the door")
	_hold(KEY_RIGHT, true) # Under the Graph and off the floor edge into the void.
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "Client: joint death after the fall")
	_hold(KEY_RIGHT, false)
	await _wait(func() -> bool: return not transport.exited[1] and _at_spawn(1) and _at_spawn(2), "Client: both back at the 1-1 start")
	_check(_graph().visible and _graph().collision_active, "Client keeps the confirmed Graph")
	await _sync("respawned")
	await _hop_onto_graph()
	await _run_to_door()
	await _wait(func() -> bool: return transport.exited[2] and not _body(2).visible, "Client P2 in the door")
	await _sync("p2-in-door")
	await _wait(func() -> bool: return _zone_ready("1-2"), "Client follows to 1-2", 20000)
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Client: both at the 1-2 start")
	await _sync("zone-2")
	_hold(KEY_RIGHT, true)
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "Client: trap death", 20000)
	_hold(KEY_RIGHT, false)
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Client: both restart at 1-2")
	await _sync("trap-death")
	await _sync("a-open")
	await _wait(func() -> bool: return transport.edit_owners.get("1-2/edit/0", 0) == 1, "Client sees P1 on point A")
	transport.request_adventure_edit("open", "1-2/edit/1")
	await _wait(func() -> bool: return transport.edit_owners.get("1-2/edit/1", 0) == 2 and _window().visible and (_stage().get("edit_grids")["1-2/edit/1"] as Node2D).visible and not (_stage().get("edit_grids")["1-2/edit/0"] as Node2D).visible, "Client edits B with its own grid")
	await _capture("dual-edit")
	await _sync("a-confirmed")
	await _type("-0.3x")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.edit_graphs.get("1-2/edit/1") == "-0.3x" and transport.edit_graphs.get("1-2/edit/0") == "0.3x", "Client has both 1-2 Graphs")
	await _sync("b-confirmed")

const POINT_3: String = "1-3/edit/0"

func _b4_clear_host() -> void:
	_check(transport.adventure_zone == 1, "Stage Select resets the checkpoint (U03)")
	_check(transport.request_stage_enter() == OK, "Re-enter Stage 1")
	await _wait(func() -> bool: return _zone_ready("1-1"), "Re-entry starts at 1-1", 20000)
	await _sync("reentered")
	# Test shortcut: the Host's own zone loader (the door path) jumps to 1-3.
	transport.call("_begin_zone_load", 3)
	await _wait(func() -> bool: return _zone_ready("1-3"), "Host loads 1-3", 20000)
	_check(bool(_stage().get("door_final")), "1-3 has the exit")
	await _sync("zone-3")
	await _sync("p2-confirmed-3")
	_check(transport.edit_graphs.get(POINT_3) == "x/6", "Client's 1-3 Graph confirmed by the Host")
	await _sync("p2-in-exit")
	_check(transport.exited[2] and not transport.adventure_clear, "One player in the exit is not a Clear")
	await _run_to_door()
	await _wait(func() -> bool: return transport.adventure_clear and (_stage().get("clear_panel") as Control).visible, "Both through the exit → Stage 1 Clear")
	_check(transport.adventure_unlocked == 2 and PROGRESS.load_unlocked(MARKS + "missing-progress.cfg") == 2, "Host saves Stage 2 unlocked")
	await _capture("clear")
	await _wait(func() -> bool: return transport.phase == "stage_select" and _view("adventure_select").visible, "Clear → shared Stage Select", 10000)
	await _sync("cleared")
	await _b5_host()

func _b4_clear_client() -> void:
	await _wait(func() -> bool: return _zone_ready("1-1"), "Client re-enters 1-1", 20000)
	await _sync("reentered")
	await _wait(func() -> bool: return _zone_ready("1-3"), "Client follows to 1-3", 20000)
	await _sync("zone-3")
	await _walk_to(440.0) # The 1-3 pencil beside its origin.
	await _wait(func() -> bool: return (_stage().get("edit_hints")[POINT_3] as Label).visible, "1-3 pencil hint")
	await _key(KEY_G)
	await _wait(func() -> bool: return transport.edit_owners.get(POINT_3, 0) == 2 and _window().visible, "Client edits 1-3")
	await _type("x/6")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.edit_graphs.get(POINT_3) == "x/6" and transport.edit_owners.is_empty(), "1-3 Graph y = x/6 confirmed")
	await _sync("p2-confirmed-3")
	await _run_to_door() # Along x/6 under the ceiling onto the 6-unit ledge.
	await _wait(func() -> bool: return transport.exited[2], "Client P2 through the exit, waiting")
	await _sync("p2-in-exit")
	await _wait(func() -> bool: return transport.adventure_clear and (_stage().get("clear_panel") as Control).visible, "Client sees Stage 1 Clear")
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.adventure_unlocked == 2, "Client: Stage Select with Stage 2 unlocked", 10000)
	await _sync("cleared")
	await _b5_client()

const DEFENSE: GDScript = preload("res://scripts/adventure_defense.gd")

## U21 sectors (four since 2026-10-11), one key at a time (the first held keeps
## it), the shield circle and the open lower half.
func _defense_checks() -> void:
	var sectors: Array[int] = []
	for angle: float in [180.0, 150.0, 120.0, 90.0, 60.0, 30.0, 0.0, 194.0, -14.0, 200.0, 270.0, -20.0]:
		sectors.append(DEFENSE.sector_of(angle))
	_check(sectors == [0, 0, 1, 2, 2, 3, 3, 0, 3, -1, -1, -1], "Q W E R split 195°..-15° in four, the lower half is open (%s)" % str(sectors))
	var order: Array[int] = []
	var held: Array[bool] = [true, false, false, false] # Q
	DEFENSE.update_order(order, held)
	held[2] = true # + E while Q is held: Q keeps the shield.
	DEFENSE.update_order(order, held)
	var first: int = DEFENSE.mask_from_order(order)
	held[0] = false # Q released: E takes over.
	DEFENSE.update_order(order, held)
	_check(first == 0b1 and DEFENSE.mask_from_order(order) == 0b100, "One key at a time: a second key never takes over; release hands over (%s)" % str(order))
	var events: Array[int] = []
	for index: int in [3, 1]: # R then W within one frame: R keeps it.
		DEFENSE.note_key(events, index, true)
	var mask: int = DEFENSE.mask_from_order(events)
	DEFENSE.note_key(events, 3, false)
	_check(mask == 0b1000 and DEFENSE.mask_from_order(events) == 0b10, "Event order within a frame; the first press keeps the shield")
	_check(DEFENSE.valid_mask(1) and DEFENSE.valid_mask(8) and not DEFENSE.valid_mask(3) and not DEFENSE.valid_mask(16) and not DEFENSE.valid_mask(1.5), "Mask validation (1 bit, 4 keys)")
	var center: Vector2 = Vector2(500, 500)
	_check(DEFENSE.blocks(1, center, Vector2(425, 500), Vector2(431, 500)), "Q blocks an arrow from the left at the arc")
	_check(not DEFENSE.blocks(1 << 3, center, Vector2(425, 500), Vector2(431, 500)), "R does not block an arrow from the left")
	_check(not DEFENSE.blocks(0b1111, center, Vector2(500, 575), Vector2(500, 569)), "Nothing blocks an arrow from below")
	_check(DEFENSE.blocks(1, center, Vector2(450, 500), Vector2(456, 500)), "Inside the shield circle blocks any time (moving defender, 2026-10-11)")
	_check(DEFENSE.blocks(1, Vector2(220, 625), Vector2(145, 615), Vector2(151.7, 615)) and not DEFENSE.hits_body(Vector2(180, 625), Vector2(151.7, 615)), "A shield 40px away covers the partner before the arrow reaches it")

## Stage 2 (B5): the 2-1 launcher shoots at the pencil. P1 on it is hit (a
## joint death); then P2 beside it holds T+Y and its shield also covers P1.
func _b5_host() -> void:
	_check(transport.select_stage(2) == OK and transport.request_stage_enter() == OK, "Stage 2 unlocked and entered")
	await _wait(func() -> bool: return _zone_ready("2-1"), "Stage 2 → 2-1", 20000)
	_check((_stage().get("launchers") as Array).size() == 2, "2-1: pencil-aimed and ceiling launchers")
	for zone: String in RULES.zone_ids(2):
		for launcher: Dictionary in RULES.zone_layout(zone)["launchers"]:
			var horizontal: bool = launcher.has("angle") and absf(sin(deg_to_rad(float(launcher["angle"])))) < 0.1
			_check(not (horizontal and absf(float((launcher["position"] as Vector2).y) - 615.0) < 60.0 and float((launcher["position"] as Vector2).x) < 100.0), zone + ": no arrow sweeps the start area")
	await _sync("b5-start")
	await _walk_to(PENCIL_X)
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "Undefended arrow at the pencil → joint death", 15000)
	_check(_stage().get("_death_reason") == "arrow", "Death reason arrow")
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Both back at the 2-1 start")
	await _sync("b5-respawned")
	await _sync("b5-guard-ready") # P2 stands beside the pencil with E held.
	await _walk_to(PENCIL_X)
	await _wait(func() -> bool: return int(_stage().get("arrow_blocks")) >= 2, "P2's shield blocks two arrows aimed at P1 (Host)", 20000)
	_check(transport.adventure_deaths == 1 and int((_stage().get("defend_masks") as Dictionary)[2]) == 0b100, "No death while P2 guards; Host sees P2's E")
	await _capture("shield")
	await _sync("b5-blocked")
	# Developer mode (Host only): the next arrow at P1 does not kill.
	_check(transport.set_dev_mode(true) == OK and (_stage().get("dev_badge") as Control).visible, "Host turns developer mode on; badge shown")
	await _sync("b5-dev-on")
	var hits_before: int = transport.adventure_deaths
	var blocks_before: int = int(_stage().get("arrow_blocks"))
	await _wait(func() -> bool: return (_stage().get("arrows") as Dictionary).is_empty() == false, "An arrow flies at P1", 10000)
	await _ticks(260)
	_check(transport.adventure_deaths == hits_before and int(_stage().get("arrow_blocks")) == blocks_before, "Developer mode: unshielded arrow hits never kill")
	transport.set_dev_mode(false)
	await _sync("b5-dev-off")
	_check(transport.request_flow("stage_select") == OK, "Leave Stage 2")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Back on Stage Select")
	await _sync("b5-done")
	await _b6a_host()

func _b5_client() -> void:
	await _wait(func() -> bool: return _zone_ready("2-1"), "Client: 2-1", 20000)
	await _sync("b5-start")
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "Client: arrow death", 15000)
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Client: both back at the 2-1 start")
	await _sync("b5-respawned")
	_hold(KEY_E, true) # The 2-1 arrow comes in at about 40°: E (90~37.5°).
	_hold(KEY_W, true) # Held second: never takes over from E.
	await _walk_to(PENCIL_X + 30.0) # Right of the pencil, toward the launcher.
	_check(int((_stage().get("defend_masks") as Dictionary)[2]) == 0b100 and ((_stage().get("shields") as Dictionary)[2] as Node2D).get_node("Arc2").visible and not ((_stage().get("shields") as Dictionary)[2] as Node2D).get_node("Arc1").visible, "E shows the own shield arc; W held later does not interfere")
	# Clock jumps (late/lost snapshots) never move an arrow twice (Codex review).
	await _wait(func() -> bool: return not (_stage().get("arrows") as Dictionary).is_empty(), "An arrow is in flight", 10000)
	var flying: Dictionary = (_stage().get("arrows") as Dictionary).values()[0]
	var fired: int = int(flying["fired"])
	_stage().call("_step_arrows", fired + 5)
	var at_five: Vector2 = flying["position"]
	_stage().call("_step_arrows", fired + 20)
	_stage().call("_step_arrows", fired + 5)
	var expected: Vector2 = (flying["origin"] as Vector2) + (flying["direction"] as Vector2) * float(flying["speed"]) * 5.0 / 60.0
	_check(at_five.distance_to(expected) < 0.01 and (flying["position"] as Vector2).distance_to(expected) < 0.01, "Arrow position follows its launch tick after a clock rewind")
	await _sync("b5-guard-ready")
	await _wait(func() -> bool: return int(_stage().get("arrow_blocks")) >= 2, "Client sees the blocks", 20000)
	await _sync("b5-blocked")
	_hold(KEY_E, false)
	_hold(KEY_W, false)
	await _wait(func() -> bool: return transport.dev_mode and (_stage().get("dev_badge") as Control).visible and ((_stage().get("menu_dev") as CheckButton).disabled), "Client sees developer mode (view only)")
	_check(transport.set_dev_mode(false) == ERR_UNAUTHORIZED, "Client cannot change developer mode")
	await _sync("b5-dev-on")
	await _sync("b5-dev-off")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Client back on Stage Select")
	await _sync("b5-done")
	await _b6a_client()

## B6a: 3-1 spears (timetable, peek never kills), 3-2 cannons (function by
## the button window, Shift+→ on the lever turns it, synced), kept into 3-3,
## reset by leaving the Stage.
func _b6a_host() -> void:
	transport.set("adventure_unlocked", 3) # Fixture: Stage 2 Clear is not walked here.
	_check(transport.select_stage(3) == OK and transport.request_stage_enter() == OK, "Enter Stage 3")
	await _wait(func() -> bool: return _zone_ready("3-1"), "Stage 3 → 3-1", 20000)
	var stage: Control = _stage()
	_check((stage.get("spears") as Array).size() == 12, "3-1: four spear groups of three")
	_check(is_zero_approx(stage.call("_spear_extension", 290, 0)) and float(stage.call("_spear_extension", 10, 0)) < 0.2 and is_equal_approx(float(stage.call("_spear_extension", 80, 0)), 1.0), "Spear timetable: down, peek, out (5 s cycle)")
	var dummy: CharacterBody2D = CharacterBody2D.new()
	var spear: Dictionary = (stage.get("spears") as Array)[0]
	dummy.position = Vector2(float(spear["x"]), 615.0)
	stage.call("_step_spears", 10) # Peek.
	_check(not stage.call("_spear_hits", dummy), "The warning peek does not kill")
	stage.call("_step_spears", 80) # Out.
	_check(stage.call("_spear_hits", dummy), "An extended spear kills a body above it")
	dummy.position.x += 250.0 # Between two spear groups.
	_check(not stage.call("_spear_hits", dummy), "Between spear groups is safe")
	dummy.free()
	stage.call("_step_spears", 80)
	await _capture("spears")
	await _sync("b6-3-1")
	transport.call("_begin_zone_load", 2) # Test shortcut (the 3-1 door path).
	await _wait(func() -> bool: return _zone_ready("3-2"), "3-2 loads", 20000)
	_check(bool(_stage().get("fixed_view")) and (_stage().get("cannons") as Dictionary).size() == 3, "3-2: fixed screen, three cannons")
	_check(_whole_zone_shown(), "3-2: the whole zone is shown from entry (T4-E6)")
	_check(is_equal_approx(float(transport.cannon_settings[1]["angle"]), 270.0), "3-2 cannons hang under the catwalk aiming down")
	await _sync("b6-3-2")
	# Test shortcut: P2 straight onto the catwalk (the steps are walked by people).
	_stage().call("_respawn_slot", 2, Vector2(300, 120))
	await _wait(func() -> bool: return transport.cannon_settings[1]["fn"] == "x^2", "Client's cannon 1 function confirmed by the Host", 20000)
	_check(not _stage().call("_door_open"), "3-2: the door stays shut until all three cannons have a path")
	await _sync("b6-fn")
	await _wait(func() -> bool: return float(transport.cannon_settings[1]["angle"]) < 250.0, "Client's Shift+→ turns cannon 1 clockwise (Host)", 20000)
	_check(bool(_stage().call("_turning_cannon", 2, 1)) and not bool(_stage().call("_turning_cannon", 2, 0)), "A player turning from the lever counts as a wall for pushes (2026-10-11)")
	await _sync("b6-turned")
	await _capture("cannons")
	transport.call("_begin_zone_load", 3)
	await _wait(func() -> bool: return _zone_ready("3-3"), "3-3 loads", 20000)
	_check(_whole_zone_shown(), "3-3 boss: the whole zone is shown from entry (T4-E6)")
	_check(transport.cannon_settings[1]["fn"] == "x^2" and float(transport.cannon_settings[1]["angle"]) < 250.0, "Cannon settings are kept into 3-3")
	await _sync("b6-3-3")
	await _b6b_host()
	_check(transport.request_flow("stage_select") == OK, "Leave Stage 3")
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.cannon_settings[1]["fn"] == "", "Leaving the Stage resets the cannons")
	await _sync("b6-done")
	# Developer-mode jump (Host): any zone with content except the boss zone.
	_check(transport.dev_jump(1, 2) == ERR_UNAUTHORIZED, "No zone jump without developer mode")
	transport.set_dev_mode(true)
	_check(transport.dev_jump(3, 3) == ERR_UNAUTHORIZED, "3-3 is not a jump target (needs 3-2)")
	_check(transport.dev_jump(2, 2) == OK, "Developer mode: jump to 2-2")
	await _wait(func() -> bool: return _zone_ready("2-2"), "Both land in 2-2", 20000)
	await _sync("b6-jump")
	transport.set_dev_mode(false)
	_check(transport.request_flow("stage_select") == OK, "Leave after the jump")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Back on Stage Select after the jump")
	await _sync("b6-jump-done")
	await _w2_host()

func _b6a_client() -> void:
	await _wait(func() -> bool: return _zone_ready("3-1"), "Client: 3-1", 20000)
	await _sync("b6-3-1")
	await _wait(func() -> bool: return _zone_ready("3-2"), "Client: 3-2", 20000)
	await _sync("b6-3-2")
	var point: String = "3-2/cannon/1"
	await _wait(func() -> bool: return _body(2).position.y < 165.0 and _body(2).is_on_floor(), "Client: P2 on the catwalk", 20000)
	await _walk_to(420.0) # T2-D4: at cannon 1 itself (on the catwalk, no pencil).
	await _wait(func() -> bool: return (_stage().get("edit_hints")[point] as Label).visible and (_stage().get("edit_hints")[point] as Label).text == "F  대포 함수", "Cannon hint: F  대포 함수")
	var window: Control = _stage().get("cannon_window") as Control
	await _key(KEY_G)
	await _ticks(10)
	_check(not transport.edit_owners.has(point) and not window.visible, "T2-D4: the edit key no longer opens a cannon")
	_tap_key(KEY_F)
	await _wait(func() -> bool: return transport.edit_owners.get(point, 0) == 2 and window.visible and root.gui_get_focus_owner() is Button and (root.gui_get_focus_owner() as Button).text == "y = x", "T2-D4: F at the cannon opens its window, y = x focused")
	_check(_preview_matches("x"), "T3-F7: the dotted preview follows y = x from the cannon")
	_tap_key(KEY_RIGHT)
	await _ticks(2)
	_check(_preview_matches("x^2"), "T3-F7: → moves the preview to y = x²")
	_tap_key(KEY_ENTER)
	await _wait(func() -> bool: return transport.cannon_settings[1]["fn"] == "x^2" and not window.visible and ((_stage().get("cannons") as Dictionary)[1]["path"] as Line2D).visible, "T2-D4: → then Enter confirms y = x²; the blue path shows")
	_check(not (_stage().get("_cannon_preview") as Line2D).visible, "T3-F7: the preview closes with the window")
	_check(root.gui_get_focus_owner() == null or not window.is_ancestor_of(root.gui_get_focus_owner()), "T2-D4: the closed window keeps no focus")
	_tap_key(KEY_F)
	await _wait(func() -> bool: return window.visible and (root.gui_get_focus_owner() as Button).text == "y = x²", "T2-D4: reopened on the current function")
	_tap_key(KEY_ESCAPE)
	await _wait(func() -> bool: return not window.visible and not transport.edit_owners.has(point) and transport.cannon_settings[1]["fn"] == "x^2", "T2-D4: ESC cancels, the function stays")
	await _sync("b6-fn")
	await _walk_to(480.0) # The lever.
	var x: float = _body(2).position.x
	_hold(KEY_SHIFT, true)
	_hold(KEY_RIGHT, true)
	await _ticks(70)
	_hold(KEY_RIGHT, false)
	_hold(KEY_SHIFT, false)
	_check(absf(_body(2).position.x - x) < 1.0, "Shift held: no walking while turning (U22)")
	await _wait(func() -> bool: return float(transport.cannon_settings[1]["angle"]) < 250.0, "Client sees cannon 1 turned")
	await _sync("b6-turned")
	await _wait(func() -> bool: return _zone_ready("3-3"), "Client: 3-3", 20000)
	_check(transport.cannon_settings[1]["fn"] == "x^2", "Client keeps the cannon settings into 3-3")
	await _sync("b6-3-3")
	await _b6b_client()
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.cannon_settings[1]["fn"] == "" and is_equal_approx(float(transport.cannon_settings[1]["angle"]), 270.0), "Client: leaving the Stage resets the cannons")
	await _sync("b6-done")
	await _wait(func() -> bool: return _zone_ready("2-2"), "Client: developer jump to 2-2", 20000)
	await _sync("b6-jump")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Client back after the jump")
	await _sync("b6-jump-done")
	await _w2_client()

## B6b: the 3-3 boss fight. Developer mode keeps the random boss attacks from
## ending the test; downs are made on purpose with cannon lasers.

func _b6b_host() -> void:
	var stage: Control = _stage()
	_check(stage.get("boss") != null and transport.boss_state.get("state") == "fight" and int(transport.boss_state.get("hp", 0)) == BOSS.HP, "3-3: the boss fight starts with HP 6")
	_check(not (stage.get("door_area") as Area2D).visible and (stage.get("boss_paths") as Dictionary)[1].size() > 1, "3-3: exit closed; cannon 1 path from 3-2")
	var path: PackedVector2Array = (stage.get("boss_paths") as Dictionary)[1]
	_check(BOSS.PATH_BOUNDS.has_point(path[path.size() - 1]) and path[0].y < 300.0, "Paths start high (castle muzzle) and stay on screen")
	_check(BOSS.attack_at(BOSS.GRACE - 1, 1, 77).is_empty() and int(BOSS.attack_at(BOSS.GRACE, 1, 77)["begin"]) == BOSS.GRACE, "First attack after the grace")
	var kinds: Array[String] = []
	var t: int = BOSS.GRACE
	for index: int in range(12):
		var attack: Dictionary = BOSS.attack_at(t, 1, 77)
		kinds.append(attack["kind"])
		t = int(attack["begin"]) + (int(BOSS.PHASES[1]["arrow"]) if attack["kind"] == "arrow" else int(BOSS.PHASES[1]["warn"]) + BOSS.LASER_FIRE + int(BOSS.PHASES[1]["rest"]))
	_check("arrow" in kinds and "laser" in kinds and BOSS.attack_at(t, 1, 77) == BOSS.attack_at(t, 1, 77), "Shuffled arrows and lasers, the same on both peers")
	_check(int(BOSS.PHASES[2]["arrow"]) < int(BOSS.PHASES[1]["arrow"]) and int(BOSS.PHASES[2]["warn"]) < int(BOSS.PHASES[1]["warn"]), "Phase 2 attacks come faster")
	_check(BOSS.radius_at(Vector2(0, BOSS.AREA.position.y)) < BOSS.radius_at(Vector2(0, BOSS.AREA.end.y)), "Toward the castle the boss and its hit size shrink")
	var anchor: Vector2 = Vector2(600, 300)
	_check(BOSS.wave_hits(anchor, Vector2(BOSS.wave_x(anchor, 620.0), 620), 15.0) and not BOSS.wave_hits(anchor, Vector2(BOSS.wave_x(anchor, 620.0) + 60.0, 620), 15.0), "Boss laser wave hits on its curve only")
	var line: PackedVector2Array = PackedVector2Array([Vector2(0, 0), Vector2(10, 0), Vector2(20, 0)])
	_check(BOSS.head_index(3, 0) == 0 and BOSS.head_index(3, BOSS.SHOT_TICKS) == 2 and BOSS.first_hit(line, 0, 2, Vector2(10, 3), 5.0) == 1, "Cannon laser runs from the muzzle down its path")
	_check(transport.set_dev_mode(true) == OK, "Developer mode on for the fight checks")
	await _key(KEY_H)
	_check(bool(stage.get("_show_keys")), "H shows the defense letters")
	await _wait(func() -> bool: return not (transport.boss_state.get("arrows", []) as Array).is_empty(), "The boss shoots an aimed arrow after the grace", 10000)
	await _sync("b6b-arrow")
	await _wait(func() -> bool: return (transport.boss_state["shots"] as Array).size() >= 1 and int(transport.boss_state["shots"][-1]["shooter"]) == 2, "Client key 1 fires cannon 1 (Host)", 10000)
	await _sync("b6b-fired")
	_check(int(transport.boss_state["ready"][0]) > transport.player_tick and int(transport.boss_state["ready"][1]) > transport.player_tick and int(transport.boss_state["ready"][2]) > transport.player_tick, "After key 1 no key fires within 4 s: 1·2·3 share one reload (user decision 2026-10-16)")
	await _capture("boss")
	# One down: P2 lies as a hard X-marked body, the fight goes on.
	await _laser_through(stage, 2, 1)
	_check(transport.boss_state["state"] == "fight" and 2 in transport.boss_state["downed"] and (_body(2).get_node_or_null("DownedMark") != null), "A hit player lies down (X) while the partner fights on")
	_check(transport.request_fire(2) == OK, "The standing player can still fire")
	await _sync("b6b-downed")
	# The shooter is hit by its own laser too → both down → the Host choice.
	await _laser_through(stage, 1, 1)
	await _wait(func() -> bool: return transport.boss_state.get("state") == "choice" and (transport.boss_state["downed"] as Array).is_empty(), "Both down: joint death, the fight stops for the Host choice")
	_check((stage.get("boss_choice") as Control).visible and (stage.get("boss_choice_buttons") as Control).visible, "Host sees the 3-2 / continue choice")
	await _sync("b6b-choice")
	transport.reset_boss(transport.player_tick + 1) # "3-3  다시 도전"
	_check(transport.boss_state.get("state") == "fight" and int(transport.boss_state["hp"]) == BOSS.HP, "Continue here: fight again with HP 6")
	_check(((stage.get("boss_choice_buttons") as Control).get_child(1) as Button).text == "3-3  다시 도전", "T3-F2: the 3-3 button says \"3-3  다시 도전\"")
	await _ticks(3)
	_check((stage.get("title_label") as Label).text == "3-3  다시 도전", "T3-F2: the restart title says \"3-3  다시 도전\"")
	await _sync("b6b-continue")
	await _laser_through(stage, 2, 1)
	await _laser_through(stage, 1, 1)
	await _wait(func() -> bool: return transport.boss_state.get("state") == "choice", "Both down again")
	_check(transport.boss_retreat() == OK, "Host goes back to 3-2")
	await _wait(func() -> bool: return _zone_ready("3-2"), "3-2 after the boss-fight death", 20000)
	_check(transport.cannon_settings[1]["fn"] == "x^2", "Back in 3-2 the cannons are kept")
	await _sync("b6b-retreat")
	transport.call("_begin_zone_load", 3)
	await _wait(func() -> bool: return _zone_ready("3-3") and transport.boss_state.get("state") == "fight", "3-3 again", 20000)
	stage = _stage()
	await _laser_through(stage, 2, 1) # P2 down; P1 alone finishes the boss.
	_check(2 in transport.boss_state["downed"], "P2 is down before P1 finishes alone")
	for index: int in range(BOSS.HP):
		var at: Vector2 = BOSS.position(transport.player_tick - int(transport.boss_state["start"]))
		var shot: Dictionary = {"cannon": 1, "tick": transport.player_tick, "shooter": 1, "cut": -1}
		_check(stage.call("_judge_shot", "test:%d" % index, shot, PackedVector2Array([at - Vector2(300, 0), at, at + Vector2(300, 0)]), 2, transport.player_tick) and int(shot["cut"]) == 1, "A laser touching the boss takes 1 HP and stops there")
		if index == BOSS.HP - BOSS.PHASE2_HP - 1:
			_check(int(transport.boss_state["phase2"]) > 0, "At 3 HP the boss enters phase 2")
	transport.commit_boss()
	_check(transport.boss_state["state"] == "defeated" and (transport.boss_state["downed"] as Array).is_empty() and (stage.get("door_area") as Area2D).visible, "One survivor wins: boss defeated, P2 gets up, the exit opens")
	await _sync("b6b-defeated")
	transport.set_dev_mode(false)


## Host: a cannon laser (shot by `shooter`) running through `slot`'s body,
## once the body is past its respawn frame (Codex review: no tick-0 races).
func _laser_through(stage: Control, slot: int, shooter: int) -> void:
	await _ticks(3)
	await _wait(func() -> bool: return transport.player_tick > 20 and not _body(slot).call("collision_pending"), "P%d ready for the fixture laser" % slot)
	transport.boss_state["hit"] = [0, 0] # Developer-mode flashes just before must not swallow this hit.
	var body: Vector2 = _body(slot).position
	# Developer mode stays on around the fixture so random boss attacks cannot
	# down anyone first; off only for this one judged laser.
	transport.dev_mode = false
	stage.call("_judge_shot", "down:%d:%d" % [slot, Time.get_ticks_usec()], {"cannon": 2, "tick": transport.player_tick, "shooter": shooter, "cut": -1}, PackedVector2Array([body + Vector2(0, -60), body, body + Vector2(0, 60)]), 2, transport.player_tick)
	transport.dev_mode = true


func _b6b_client() -> void:
	await _wait(func() -> bool: return not (transport.boss_state.get("arrows", []) as Array).is_empty() and int(transport.boss_state["hp"]) == BOSS.HP, "Client: the boss state and an aimed arrow arrive", 10000)
	await _sync("b6b-arrow")
	await _key(KEY_1)
	await _wait(func() -> bool: return (transport.boss_state["shots"] as Array).size() >= 1, "Client: its cannon 1 shot comes back from the Host", 10000)
	await _key(KEY_1) # Still reloading.
	await _ticks(20)
	await _sync("b6b-fired")
	await _wait(func() -> bool: return 2 in transport.boss_state.get("downed", []) and _body(2).get_node_or_null("DownedMark") != null, "Client: its P2 lies down with an X")
	var x: float = _body(2).position.x
	_hold(KEY_LEFT, true)
	await _ticks(20)
	_check(absf(_body(2).position.x - x) < 1.0, "Downed: no moving")
	await _key(KEY_ESCAPE)
	await _ticks(2)
	_hold(KEY_LEFT, false)
	_check((_stage().get("menu") as Control).visible, "Downed: Esc opens the menu (T3-F2)")
	await _key(KEY_ESCAPE)
	await _ticks(2)
	_check(not (_stage().get("menu") as Control).visible, "Downed: Esc closes the menu again")
	await _sync("b6b-downed")
	await _wait(func() -> bool: return transport.boss_state.get("state") == "choice" and (_stage().get("boss_choice") as Control).visible and not (_stage().get("boss_choice_buttons") as Control).visible and _body(2).get_node_or_null("DownedMark") == null, "Client sees the choice panel without buttons")
	await _sync("b6b-choice")
	await _wait(func() -> bool: return transport.boss_state.get("state") == "fight" and int(transport.boss_state["hp"]) == BOSS.HP and not (_stage().get("boss_choice") as Control).visible, "Client: the fight restarts here")
	await _sync("b6b-continue")
	await _wait(func() -> bool: return _zone_ready("3-2"), "Client: back in 3-2", 20000)
	await _sync("b6b-retreat")
	await _wait(func() -> bool: return _zone_ready("3-3") and transport.boss_state.get("state") == "defeated", "Client: boss defeated", 20000)
	_check((_stage().get("door_area") as Area2D).visible and int(transport.boss_state["hp"]) == 0 and _body(2).get_node_or_null("DownedMark") == null, "Client: the exit opens and P2 is back up")
	await _sync("b6b-defeated")


## W2-0/W2-1 (2026-10-14): Stage 4 circuits. 4-1: the Client draws a wire
## with Ctrl+W (role synced, no ground), the receiving tower lights and opens
## the gate on both; a live wire shocks; a spike Graph kills on its stretches.
## 4-3: a plate at either end cuts the corridor's map wire while pressed (one
## holds it for the other), the exit lever (F, Host-checked, kept through a
## death) feeds the exit circuit, a drawn wire opens the exit gate.
func _ctrl_key(code: Key) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.keycode = code
	event.physical_keycode = code
	event.ctrl_pressed = true
	event.pressed = true
	root.push_input(event, true)
	await process_frame
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)
	await process_frame


## Our own player at a pencil: G, an optional Ctrl role, the formula, Enter.
func _draw_at(point: String, pencil_x: float, formula: String, role_key: Key = KEY_NONE) -> void:
	await _walk_to(pencil_x)
	await _wait(func() -> bool: return (_stage().get("edit_hints")[point] as Label).visible, point + " pencil hint")
	await _key(KEY_G)
	await _wait(func() -> bool: return transport.edit_owners.get(point, 0) == transport.local_slot() and _window().visible, "Editing " + point)
	if role_key != KEY_NONE:
		await _ctrl_key(role_key)
	await _type_replace(formula) # The window opens with the confirmed formula, if any.
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.edit_graphs.get(point) == formula and not transport.edit_owners.has(point), point + " confirmed: " + formula)


func _w2_host() -> void:
	transport.set_dev_mode(true)
	_check(transport.dev_jump(4, 1) == OK, "Developer jump to 4-1")
	await _wait(func() -> bool: return _zone_ready("4-1"), "4-1 loaded", 20000)
	transport.set_dev_mode(false) # Shocks and spikes are real deaths here.
	var stage: Control = _stage()
	_check(stage.get("slot_panels") == null and not ((stage.get("key_guide") as PanelContainer).get_child(0) as Label).text.contains("A S D F"), "No item slots on the HUD or the key guide")
	var towers: Dictionary = stage.get("towers")
	_check(towers.size() == 2 and not bool(towers["t2"]["powered"]) and not bool(transport.device_state["gates"][0]), "4-1: a dark receiving tower, a closed gate")
	await _sync("w2-41")
	await _wait(func() -> bool: return transport.edit_roles.get("4-1/edit/0") == "electric" and bool(towers["t2"]["powered"]), "The Client's wire (Ctrl+W) lights the receiving tower on the Host", 20000)
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]), "The lit tower opens the gate")
	var wire: GraphPlatform = (stage.get("edit_graphs") as Dictionary)["4-1/edit/0"]
	_check(wire.collision_body.collision_layer == 32 and wire.collision_body.collision_mask == 0, "A wire is no ground (query layer only)")
	await _capture("w21-wire")
	await _sync("w2-wired")
	stage.call("_respawn_slot", 1, Vector2(700, 488)) # Test shortcut: P1 into the live wire (x 5 → y 3).
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "Touching the live wire is a joint death")
	_check(stage.get("_death_reason") == "shock", "Death reason shock")
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Both back at the 4-1 start; the wire stays")
	_check(transport.edit_graphs.get("4-1/edit/0") == "x/4+1.75" and bool(towers["t2"]["powered"]), "The wire and its power stay after the death")
	await _sync("w2-shocked")
	await _draw_at("4-1/edit/1", 1430.0, "0")
	_check(transport.edit_roles.get("4-1/edit/1") == "simple" and ((stage.get("spike_marks") as Dictionary)["4-1/edit/1"] as Node2D).get_child_count() >= 8, "The spike point draws a simple Graph with small spikes")
	await _capture("w21-spikes")
	await _walk_to(1620.0) # Onto the 2~3 stretch.
	await _wait(func() -> bool: return transport.adventure_deaths == 2, "Walking onto a spike stretch is a joint death")
	_check(stage.get("_death_reason") == "spike", "Death reason spike")
	await _sync("w2-41-done")
	# 4-3: the corridor wire, plates, the exit lever and wire.
	transport.set_dev_mode(true)
	_check(transport.dev_jump(4, 3) == OK, "Developer jump to 4-3")
	await _wait(func() -> bool: return _zone_ready("4-3"), "4-3 loaded", 20000)
	transport.set_dev_mode(false)
	stage = _stage()
	towers = stage.get("towers")
	var wires: Dictionary = stage.get("wires")
	_check(bool(towers["ts"]["powered"]) and (wires["4-3/wire"]["live"] as Array).has(true), "4-3: the corridor's map wire is live")
	await _walk_to(850.0) # Onto plate A.
	await _wait(func() -> bool: return not bool(towers["ts"]["powered"]) and not (wires["4-3/wire"]["live"] as Array).has(true), "P1 on plate A cuts the corridor wire")
	await _sync("w2-43-a")
	await _sync("w2-43-b") # P2 walked through and stands on plate B.
	var deaths: int = transport.adventure_deaths
	await _walk_to(1830.0) # Through the corridor while P2 holds plate B.
	_check(transport.adventure_deaths == deaths and not bool(towers["ts"]["powered"]), "P1 walks through the dead corridor wire")
	await _sync("w2-43-through")
	await _wait(func() -> bool: return bool(transport.device_state["levers"]["l5"]) and bool(towers["t5"]["powered"]), "The Client's F at the exit lever powers the exit source")
	_check(transport.request_lever("l5") == ERR_BUSY, "Host P1 away from the lever: no toggle")
	await _draw_at("4-3/edit/0", 2100.0, "x/4+2", KEY_W)
	await _wait(func() -> bool: return bool(towers["t6"]["powered"]) and bool(transport.device_state["gates"][0]), "The exit wire lights the last tower and opens the exit gate")
	await _capture("w21-exit")
	await _sync("w2-43-open")
	stage.set("_death_reason", "test")
	stage.set("_death_pending", true)
	await _wait(func() -> bool: return transport.adventure_deaths == deaths + 1 and _at_spawn(1) and _at_spawn(2), "Joint death: both back at the 4-3 start")
	await _ticks(10)
	_check(bool(transport.device_state["levers"]["l5"]) and bool(towers["t6"]["powered"]) and bool(transport.device_state["gates"][0]), "The lever (and so the exit circuit) stays on through a death")
	await _sync("w2-after-death")
	_check(transport.request_flow("stage_select") == OK, "Leave Stage 4")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Back on Stage Select")
	await _ticks(4)
	_check(transport.selected_stage == 4 and (_view("adventure_select").get("title") as Label).text.contains("월드 2"), "Stage Select on Stage 4 reads 월드 2")
	await _capture("w2-select")
	await _sync("w2-done")
	await _w22_host()


func _w2_client() -> void:
	await _wait(func() -> bool: return _zone_ready("4-1"), "Client: 4-1", 20000)
	await _sync("w2-41")
	await _walk_to(380.0)
	await _wait(func() -> bool: return (_stage().get("edit_hints")["4-1/edit/0"] as Label).visible, "Client: 4-1 pencil hint")
	await _key(KEY_G)
	await _wait(func() -> bool: return transport.edit_owners.get("4-1/edit/0", 0) == 2 and _window().visible, "Client edits the wire point")
	var chips: HBoxContainer = _stage().get("role_chips")
	_check(chips.visible and chips.get_child_count() == 3 and (chips.get_child(0) as Label).text.contains("지금: 단순") and String(_stage().get("edit_role")) == "simple", "Role chips over the screen: the current-role banner, simple first")
	await _ctrl_key(KEY_W)
	_check(String(_stage().get("edit_role")) == "electric" and _formula().text.is_empty(), "Ctrl+W picks electric, nothing typed")
	await _capture("w21-chips")
	await _type("x/4+1.75")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.edit_roles.get("4-1/edit/0") == "electric" and bool((_stage().get("towers") as Dictionary)["t2"]["powered"]), "Client: its wire lights the receiving tower")
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]) and (_stage().get("gates") as Array)[0]["shape"].disabled, "Client: the gate opens")
	await _sync("w2-wired")
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "Client: the shock death")
	await _sync("w2-shocked")
	await _wait(func() -> bool: return transport.adventure_deaths == 2, "Client: the spike death")
	await _sync("w2-41-done")
	await _wait(func() -> bool: return _zone_ready("4-3"), "Client: 4-3", 20000)
	await _sync("w2-43-a")
	var deaths: int = transport.adventure_deaths
	await _walk_to(1900.0) # Through the corridor (P1 holds plate A) onto plate B.
	await _wait(func() -> bool: return bool(transport.device_state["plates"]["pb"]), "Client: P2 on plate B")
	_check(transport.adventure_deaths == deaths, "Client: no shock in the dead corridor")
	await _sync("w2-43-b")
	await _sync("w2-43-through")
	await _walk_to(2010.0)
	await _wait(func() -> bool: return (_stage().get("lever_hint") as Label).visible, "Client: F hint at the exit lever")
	await _key(KEY_F)
	await _wait(func() -> bool: return bool(transport.device_state["levers"]["l5"]), "Client: F turns the exit lever on")
	await _sync("w2-43-open")
	await _sync("w2-after-death")
	_check(bool(transport.device_state["levers"]["l5"]) and bool(transport.device_state["gates"][0]), "Client: lever and exit gate still on after the death")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Client back on Stage Select")
	await _sync("w2-done")
	await _w22_client()


## W2-2 (2026-10-15): Stage 5 machines. 5-1: two plate pairs, each player
## holds a gate for the other. 5-2: the Client holds F at the dial (the Host
## sees its dotted preview, the real Graph unchanged), letting go applies a = 0;
## the Host repairs tan → sin, k → 0; both stay through a death. 5-3: the A/B
## lever — the Host up ramp A pulls the exit lever, the Client switches to B
## while the Host is on A (it drops: a fall death), lever states stay, both
## cross B and walk out: Stage 5 Clear.
## Past the partner standing in the way: hop (↑ held) toward the target,
## then walk the last bit precisely.
func _hop_to(target: float) -> void:
	var own: int = transport.local_slot()
	var right: bool = _body(own).position.x < target
	_hold(KEY_RIGHT if right else KEY_LEFT, true)
	_hold(KEY_UP, true)
	for step: int in range(600):
		var x: float = _body(own).position.x
		if (x >= target - 40.0) if right else (x <= target + 40.0):
			break
		await _ticks(1)
	_hold(KEY_UP, false)
	await _wait(func() -> bool: return bool(_body(own).is_on_floor()), "Landed after the hop")
	_hold(KEY_RIGHT, false)
	_hold(KEY_LEFT, false)
	await _ticks(2)
	await _walk_to(target)


## Walk right until our own body is in the door (it waits hidden there).
func _walk_into_door() -> void:
	var own: int = transport.local_slot()
	_hold(KEY_RIGHT, true)
	for step: int in range(900):
		if transport.exited.get(own, false) or transport.phase != "play":
			break
		await _ticks(1)
	_hold(KEY_RIGHT, false)
	await _ticks(2)


func _hold_f_and(keys: Array[Key]) -> void:
	_hold(KEY_F, true)
	await _ticks(3)
	for code: Key in keys:
		_hold(code, true)
		await _ticks(1)
		_hold(code, false)
		await _ticks(1)
	await _ticks(2)


func _w22_host() -> void:
	transport.set_dev_mode(true)
	_check(transport.dev_jump(5, 1) == OK, "Developer jump to 5-1")
	await _wait(func() -> bool: return _zone_ready("5-1"), "5-1 loaded", 20000)
	transport.set_dev_mode(false)
	await _sync("w22-51")
	await _walk_to(900.0)
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]), "P1 on plate A holds gate 1")
	await _sync("w22-p1-a")
	await _sync("w22-p2-b") # P2 through gate 1, on plate B.
	await _hop_to(1800.0) # Over P2, through gate 1 (held by P2) onto plate C.
	await _wait(func() -> bool: return bool(transport.device_state["gates"][1]), "P1 on plate C holds gate 2")
	await _sync("w22-p1-c")
	await _sync("w22-p2-d") # P2 through gate 2, on plate D.
	await _walk_to(2100.0)
	_check(_body(1).position.x > 2050.0 and _body(2).position.x > 2150.0, "Both through both gates by holding them for each other")
	await _sync("w22-51-done")
	# 5-2: dial (Client) and repair (Host), arrows harmless in developer mode.
	transport.set_dev_mode(true)
	_check(transport.dev_jump(5, 2) == OK, "Developer jump to 5-2")
	await _wait(func() -> bool: return _zone_ready("5-2"), "5-2 loaded", 20000)
	var stage: Control = _stage()
	var dials: Dictionary = stage.get("dials")
	_check(is_equal_approx(float(transport.device_state["dials"]["d1"]), 2.0) and (dials["d1"]["graph"] as GraphPlatform).formula == "(2.0)*sin(x)", "5-2: the dial starts at a = 2")
	await _sync("w22-52")
	await _wait(func() -> bool: return (transport.device_state["pending"] as Dictionary).has("d1") and is_zero_approx(float(transport.device_state["pending"]["d1"]["value"])), "The Client's held preview a = 0 reaches the Host")
	await _ticks(2)
	_check((dials["d1"]["preview"] as GraphPlatform).visible and (dials["d1"]["graph"] as GraphPlatform).formula == "(2.0)*sin(x)" and int(transport.device_state["pending"]["d1"]["slot"]) == 2, "Host sees the partner's dotted preview; the real Graph is unchanged")
	await _capture("w22-dial")
	await _sync("w22-dial-held")
	await _wait(func() -> bool: return is_zero_approx(float(transport.device_state["dials"]["d1"])) and not (transport.device_state["pending"] as Dictionary).has("d1"), "Letting go applies a = 0")
	_check((dials["d1"]["graph"] as GraphPlatform).formula == "(0.0)*sin(x)" and not (dials["d1"]["preview"] as GraphPlatform).visible, "The dial Graph is flat, no preview")
	await _hop_to(1150.0) # Over P2 and the flat dial bridge to the repair device.
	await _hold_f_and([KEY_LEFT, KEY_LEFT, KEY_UP, KEY_UP, KEY_UP, KEY_UP])
	_check(String(transport.device_state["pending"]["r1"]["f"]) == "sin" and is_zero_approx(float(transport.device_state["pending"]["r1"]["v"])) and absf(_body(1).position.x - 1150.0) < 8.0, "F held: cards tan → sin, ↑ fixes k to 0; the player stays put")
	await _capture("w22-repair")
	_hold(KEY_F, false)
	await _wait(func() -> bool: return String(transport.device_state["repairs"]["r1"]["f"]) == "sin", "Letting go repairs the bridge")
	_check((stage.get("repairs") as Dictionary)["r1"]["graph"].formula == "(0.5)*sin(x-(0.0))+(0.0)", "Repaired Graph (%s)" % (stage.get("repairs") as Dictionary)["r1"]["graph"].formula)
	await _ticks(3)
	var repair: Dictionary = (stage.get("repairs") as Dictionary)["r1"]
	_check(not (repair["preview"] as GraphPlatform).visible and not (repair["label"] as RichTextLabel).text.contains("‹"), "Host let go: no dotted preview or held cards left (Codex review W2-2)")
	# Codex review W2-2: a release away from the device (pushed off) is dropped,
	# never applied; a hold the partner won is let go at once.
	transport.device_state["pending"]["r1"] = {"slot": 2, "f": "cos", "v": 3.0}
	_check(transport.call("_adjust_device", 2, {"device": "r1", "action": "release", "value": 3.0, "f": "cos"}) == false and String(transport.device_state["repairs"]["r1"]["f"]) == "sin" and not (transport.device_state["pending"] as Dictionary).has("r1"), "A release away from the device is dropped, not applied")
	_hold(KEY_F, true)
	await _ticks(3)
	_check(String((stage.get("_hold") as Dictionary).get("id", "")) == "r1", "Host holds the repair device again")
	transport.device_state["pending"]["r1"] = {"slot": 2, "f": "x", "v": 1.0} # As if the partner's hold had won.
	await _ticks(3)
	_check((stage.get("_hold") as Dictionary).is_empty() and String(transport.device_state["pending"]["r1"]["f"]) == "x", "A hold the partner won is let go (the partner's preview stays)")
	_hold(KEY_F, false)
	transport.device_state["pending"].erase("r1")
	await _ticks(2)
	stage.set("_death_reason", "test")
	stage.set("_death_pending", true)
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Joint death: both back at the 5-2 start")
	await _ticks(6)
	_check(is_zero_approx(float(transport.device_state["dials"]["d1"])) and String(transport.device_state["repairs"]["r1"]["f"]) == "sin", "Dial and repair values stay through a death")
	await _sync("w22-52-done")
	# 5-3: A/B.
	_check(transport.dev_jump(5, 3) == OK, "Developer jump to 5-3")
	await _wait(func() -> bool: return _zone_ready("5-3"), "5-3 loaded", 20000)
	transport.set_dev_mode(false)
	await _wait(func() -> bool: return transport.device_state["phases"] == [true, false], "Lever off: A (ramp) solid, B (bridge) dotted")
	await _sync("w22-53")
	await _hop_to(560.0) # Over P2 at the start (flat ground).
	await _walk_to(1330.0) # Up ramp A onto the ledge.
	_check(_body(1).position.y < 440.0, "P1 walked up ramp A onto the ledge (%s)" % _body(1).position)
	await _key(KEY_F)
	await _wait(func() -> bool: return bool(transport.device_state["levers"]["lh"]) and bool(transport.device_state["gates"][0]), "The ledge lever opens the exit gate")
	await _capture("w22-ab")
	await _walk_to(1050.0) # Back down onto ramp A.
	await _sync("w22-p1-on-a")
	var deaths: int = transport.adventure_deaths
	await _wait(func() -> bool: return transport.device_state["phases"] == [false, true], "The Client switches to B")
	await _wait(func() -> bool: return bool(_body(1).is_on_floor()) and _body(1).position.y > 600.0, "A turns dotted: P1 drops onto the B bridge")
	_check(transport.adventure_deaths == deaths, "Dropping onto B is safe")
	await _walk_to(1500.0) # Out on the bridge, past ramp A.
	await _sync("w22-p1-on-b")
	await _wait(func() -> bool: return transport.adventure_deaths == deaths + 1, "Switched back to A with P1 on B: the bridge turns dotted, P1 falls (joint death)")
	_check(_stage().get("_death_reason") == "fall", "Death reason fall")
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Both back at the 5-3 start")
	await _ticks(6)
	_check(transport.device_state["phases"] == [true, false] and bool(transport.device_state["levers"]["lh"]), "Lever states stay through the death (A again, the exit lever still on)")
	await _sync("w22-fallen")
	await _sync("w22-b-again")
	await _hop_to(900.0) # Over P2 at the lever, onto the B bridge.
	await _walk_to(2700.0)
	await _wait(func() -> bool: return transport.adventure_clear, "Both across B and out of the exit: Stage 5 Clear", 20000)
	await _sync("w22-clear")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Back on Stage Select", 10000)
	await _sync("w22-done")
	await _w23_host()


func _w22_client() -> void:
	await _wait(func() -> bool: return _zone_ready("5-1"), "Client: 5-1", 20000)
	await _sync("w22-51")
	await _sync("w22-p1-a")
	await _hop_to(1300.0) # Over P1, through gate 1 onto plate B.
	await _wait(func() -> bool: return bool(transport.device_state["plates"]["pb"]), "Client: P2 on plate B")
	await _sync("w22-p2-b")
	await _sync("w22-p1-c")
	await _hop_to(2200.0) # Over P1, through gate 2 onto plate D.
	await _wait(func() -> bool: return bool(transport.device_state["plates"]["pd"]), "Client: P2 on plate D")
	await _sync("w22-p2-d")
	await _sync("w22-51-done")
	await _wait(func() -> bool: return _zone_ready("5-2"), "Client: 5-2", 20000)
	await _sync("w22-52")
	await _walk_to(450.0)
	await _wait(func() -> bool: return (_stage().get("lever_hint") as Label).visible and (_stage().get("lever_hint") as Label).text.contains("계수"), "Client: F hint at the dial")
	await _hold_f_and([KEY_LEFT, KEY_LEFT, KEY_LEFT, KEY_LEFT])
	_check(is_zero_approx(float((_stage().get("_hold") as Dictionary)["state"]["value"])) and absf(_body(2).position.x - 450.0) < 8.0, "Client: F + ← ×4 → a = 0 held, the player stays put")
	await _sync("w22-dial-held")
	_hold(KEY_F, false)
	await _wait(func() -> bool: return is_zero_approx(float(transport.device_state["dials"]["d1"])), "Client: a = 0 applied")
	await _wait(func() -> bool: return String(transport.device_state["repairs"]["r1"]["f"]) == "sin", "Client sees the repaired bridge")
	await _sync("w22-52-done")
	await _wait(func() -> bool: return _zone_ready("5-3"), "Client: 5-3", 20000)
	await _sync("w22-53")
	await _sync("w22-p1-on-a") # P1 went up A first (no one in its way).
	await _walk_to(700.0) # At the A/B lever.
	await _key(KEY_F)
	await _wait(func() -> bool: return bool(transport.device_state["levers"]["ab"]), "Client: F switches to B")
	await _sync("w22-p1-on-b")
	await _key(KEY_F)
	await _wait(func() -> bool: return transport.adventure_deaths >= 1 and _at_spawn(2), "Client: switched back to A, P1 fell, both back at the start", 20000)
	await _sync("w22-fallen")
	await _walk_to(700.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return transport.device_state["phases"] == [false, true], "Client: B again")
	await _sync("w22-b-again")
	await _ticks(60) # P1 hops past first.
	await _walk_to(2700.0)
	await _wait(func() -> bool: return transport.adventure_clear, "Client: Stage 5 Clear", 20000)
	await _sync("w22-clear")
	await _wait(func() -> bool: return transport.phase == "stage_select", "Client back on Stage Select", 10000)
	await _sync("w22-done")
	await _w23_client()


## W2-3a (2026-10-15): Stage 6 before the boss. 6-1: the Client draws the wire
## while arrows fly at its pencil (developer mode: hits only flash), the tower
## opens gate 1; a plate pair; the spike bridge point. 6-2 (one fixed screen):
## the chain circuit power → tower 1 → 2 → 3 drawn by both, the door stays
## shut (with its note) until all three are lit, then both walk out (the 6-2
## door is the Stage exit until the boss arrives in W2-3b).
func _w23_host() -> void:
	transport.set_dev_mode(true)
	_check(transport.dev_jump(6, 3) == ERR_UNAUTHORIZED and transport.dev_jump(6, 1) == OK, "Developer jump to 6-1 (6-3, the boss zone, is no jump target)")
	await _wait(func() -> bool: return _zone_ready("6-1"), "6-1 loaded", 20000)
	var stage: Control = _stage()
	_check((stage.get("launchers") as Array).size() == 1 and (stage.get("towers") as Dictionary).size() == 2 and (stage.get("spike_spans") as Dictionary).has("6-1/edit/1"), "6-1: an aimed launcher, two towers, a spike point")
	# Codex review W2-3a: a simple x+1 from the wire point, jumped off its high
	# end, never clears the closed gate over the open zone top.
	await _hop_to(380.0) # Over P2 at the start.
	await _draw_at("6-1/edit/0", 380.0, "x+1", KEY_Q)
	# Onto the Graph (it starts 1 unit up at x 450), then up to its high end.
	_hold(KEY_RIGHT, true)
	_hold(KEY_UP, true)
	await _ticks(3)
	_hold(KEY_UP, false)
	await _wait(func() -> bool: return bool(_body(1).is_on_floor()) and _body(1).position.y < 600.0, "P1 lands on the x+1 Graph")
	_hold(KEY_RIGHT, false)
	await _walk_to(940.0)
	_check(_body(1).position.y < 150.0, "P1 stands high on the Graph's end before the jump (y %.0f)" % _body(1).position.y)
	_hold(KEY_RIGHT, true)
	_hold(KEY_UP, true)
	var furthest: Array[float] = [0.0]
	for step: int in range(120):
		await _ticks(1)
		furthest[0] = maxf(furthest[0], _body(1).position.x)
	_hold(KEY_UP, false)
	_hold(KEY_RIGHT, false)
	_check(furthest[0] < 1100.0 and not bool(transport.device_state["gates"][0]), "Jumping off a high simple Graph does not clear the closed gate (furthest x %.0f)" % furthest[0])
	await _wait(func() -> bool: return _at_spawn(1) or bool(_body(1).is_on_floor()), "P1 back on the ground")
	await _sync("w23-61")
	await _wait(func() -> bool: return bool((stage.get("towers") as Dictionary)["t2"]["powered"]) and bool(transport.device_state["gates"][0]), "The Client's wire opens gate 1 (arrows at its pencil)", 20000)
	await _sync("w23-wired")
	_check(transport.dev_jump(6, 2) == OK, "Developer jump to 6-2")
	await _wait(func() -> bool: return _zone_ready("6-2"), "6-2 loaded", 20000)
	transport.set_dev_mode(false)
	stage = _stage()
	_check(absf(_body(1).position.y - 625.0) < 3.0 and absf(_body(2).position.y - 625.0) < 3.0, "World 2 zones start on the floor, no drop (user feedback 2026-10-15; y %.0f / %.0f)" % [_body(1).position.y, _body(2).position.y])
	_check(bool(stage.get("fixed_view")) and (stage.get("towers") as Dictionary).size() == 4 and not bool(stage.call("_door_open")), "6-2: one fixed screen, power + three attack towers, the door shut")
	_check(_whole_zone_shown(), "6-2: the whole zone is shown from entry (T4-E6)")
	await _hop_to(1190.0) # Over P2 at the start, to the shut door.
	await _ticks(4)
	_check((stage.get("door_lock_note") as Label).visible and not transport.exited[1], "At the shut door: its note shows, nobody gets in")
	await _walk_to(820.0)
	await _sync("w23-62")
	await _draw_at("6-2/edit/2", 820.0, "x/2+1.5", KEY_W)
	await _wait(func() -> bool: return transport.edit_graphs.get("6-2/edit/1") == "-x/2+5.5", "The Client draws the middle wire", 20000)
	await _hop_to(220.0) # Over P2 at the middle pencil.
	await _draw_at("6-2/edit/0", 220.0, "x/2+1.5", KEY_W)
	var towers: Dictionary = stage.get("towers")
	await _wait(func() -> bool: return bool(towers["a1"]["powered"]) and bool(towers["a2"]["powered"]) and bool(towers["a3"]["powered"]), "The chain lights all three attack towers")
	_check(bool(stage.call("_door_open")), "All three lit: the door opens")
	await _capture("w23-circuit")
	await _sync("w23-lit")
	await _sync("w23-p2-in") # P2 went into the door first.
	await _walk_into_door()
	await _w23b_host()
	await _sync("w23-done")


func _w23_client() -> void:
	await _wait(func() -> bool: return _zone_ready("6-1"), "Client: 6-1", 20000)
	await _sync("w23-61")
	# User feedback 2026-10-15: a point holding a simple (Q) Graph — the Host's
	# x+1 — opens with Q, while our current role (W since 4-1) stays W.
	await _walk_to(380.0)
	await _key(KEY_G)
	await _wait(func() -> bool: return _window().visible, "Client opens the 6-1 wire point")
	_check(String(_stage().get("edit_role")) == "simple" and String(transport.local_edit_role) == "electric", "A drawn Q Graph opens with Q; the current role stays electric")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return not _window().visible, "Client closes the window")
	await _draw_at("6-1/edit/0", 380.0, "x/4+1.75", KEY_W)
	await _sync("w23-wired")
	await _wait(func() -> bool: return _zone_ready("6-2"), "Client: 6-2", 20000)
	await _sync("w23-62")
	await _walk_to(520.0)
	await _key(KEY_G)
	await _wait(func() -> bool: return _window().visible, "Client opens the empty 6-2 middle point")
	_check(String(_stage().get("edit_role")) == "electric", "An empty point opens with the current role (electric) in a new zone")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return not _window().visible, "Client closes the window")
	await _draw_at("6-2/edit/1", 520.0, "-x/2+5.5", KEY_W)
	await _sync("w23-lit")
	await _walk_into_door()
	await _wait(func() -> bool: return transport.exited[2], "Client: P2 in the 6-2 door")
	await _sync("w23-p2-in")
	await _w23b_client()
	await _sync("w23-done")


## W2-3b (2026-10-16): the 6-3 generator boss in the same yard. The 6-2
## circuit comes along; keys 1·2·3 send bolts while two or more towers are lit
## (the shield is down); a broken wire keeps the shield up until F ×8 at its
## pencil brings it back; an orb erases a lit wire (a new drawing mends it);
## a "back to 6-2" keeps the circuit; the generator falls, Stage 6 Clear.
const W23_PENCILS: Dictionary = {"0": 220.0, "1": 520.0, "2": 820.0}
const W23_TOWERS: Dictionary = {"0": 100.0, "1": 400.0, "2": 700.0} # Repairs under the tower each wire starts from.
const W23_ANSWERS: Dictionary = {"0": "x/2+1.5", "1": "-x/2+5.5", "2": "x/2+1.5"}


func _w23b_host() -> void:
	await _wait(func() -> bool: return _zone_ready("6-3"), "Both through the 6-2 door: 6-3 loads", 20000)
	_check(_whole_zone_shown(), "6-3 boss: the whole zone is shown from entry (T4-E6)")
	transport.set_dev_mode(true) # Arrows and shocks only flash; the boss mechanics are real.
	var stage: Control = _stage()
	var towers: Dictionary = stage.get("towers")
	await _ticks(4)
	_check(transport.edit_graphs.get("6-3/edit/0") == "x/2+1.5" and transport.edit_graphs.get("6-3/edit/1") == "-x/2+5.5" and transport.edit_roles.get("6-3/edit/2") == "electric", "The 6-2 circuit comes along into 6-3")
	_check(bool(towers["a3"]["powered"]) and bool(stage.call("_shield_down")) and transport.boss_state.get("state") == "fight" and String(stage.get("boss_kind")) == "generator", "The generator fights with its shield down (three towers lit)")
	await _capture("w23b-boss")
	# User feedback 2026-10-16: an EMP ring spreads slowly from the tower; it
	# hits only if it passes the boss (read its drift).
	var center: Vector2 = (towers["a1"]["terminal"] as Vector2)
	var ring_at_60: float = 170.0 # EMP_SPEED: one second of spreading.
	_check(bool(stage.call("_emp_hits", center, 60, center + Vector2(ring_at_60, 0))) and not bool(stage.call("_emp_hits", center, 10, center + Vector2(ring_at_60, 0))) and not bool(stage.call("_emp_hits", center, 200, center + Vector2(50, 0))), "An EMP ring hits only where it has spread to, and fades out")
	await _key(KEY_1)
	await _wait(func() -> bool: return (transport.boss_state["shots"] as Array).any(func(shot: Dictionary) -> bool: return int(shot["cannon"]) == 1) and int(transport.boss_state["ready"][0]) > transport.player_tick, "Key 1: an EMP ring leaves tower 1 (reloading)")
	await _capture("w23b-emp")
	_check(int(transport.boss_state["ready"][1]) > transport.player_tick and int(transport.boss_state["ready"][2]) > transport.player_tick, "6-3: tower keys 2·3 reload with key 1 (one shared reload)")
	transport.boss_state["ready"] = [0, 0, 0] # Test shortcut: the Client's key 2 next.
	transport.commit_boss()
	await _sync("w23b-p1-fired")
	await _wait(func() -> bool: return (transport.boss_state["shots"] as Array).any(func(shot: Dictionary) -> bool: return int(shot["cannon"]) == 2), "The Client's key 2 sends a ring from tower 2")
	# Two-PC follow-up 2026-10-16: a shield stops the orb like an arrow (judged
	# here in one synchronous call: P1 placed 30px below-right of the orb, W held).
	var attack: Dictionary = {"phase": 9, "sequence": 900, "index": 0, "begin": 0, "warn": 60, "kind": "laser"}
	var start: int = int(transport.boss_state["start"])
	var orb_from: Vector2 = BOSS.position(900 - start)
	var landing: Dictionary = stage.call("_orb_target", orb_from) # User 2026-10-18: the wire nearest the boss.
	var orb_at: Vector2 = orb_from.lerp(landing["at"], 0.5)
	var p1: CharacterBody2D = _body(1)
	var home: Vector2 = p1.position
	var masks: Dictionary = stage.get("defend_masks")
	p1.position = orb_at + Vector2(10, 30)
	masks[1] = 0
	stage.call("_step_orb", attack, 30, start)
	_check(transport.boss_state.get("orb_block", "") == "" and (stage.get("orb_node") as Node2D).visible, "No shield: the orb flies on")
	masks[1] = 1 << 1 # W: up-left of the defender.
	stage.call("_step_orb", attack, 30, start)
	var orb_hidden: bool = transport.boss_state.get("orb_block", "") == "9:900:0"
	stage.call("_step_orb", attack, 60, start) # Its landing tick: no erase.
	p1.position = home
	masks[1] = 0
	_check(orb_hidden and not (transport.boss_state["broken"] as Dictionary).has(String(landing["point"])), "A raised shield stops the orb: it is gone and its wire is not erased")
	await _sync("w23b-orb-block")
	await _hop_to(220.0) # Over P2 at the start, onto the hidden 6-3 pencil spot.
	await _key(KEY_G)
	await _ticks(6)
	_check(transport.edit_owners.is_empty() and not _window().visible, "6-3: G does nothing (no redrawing, user feedback 2026-10-16)")
	var hp_before: int = int(transport.boss_state["hp"])
	# User feedback 2026-10-16: a break between towers 2 and 3 leaves power → 1 →
	# 2 lit (only tower 3 dark; two lit: the shield stays down).
	transport.erase_circuit_wire("6-3/edit/2")
	await _ticks(3)
	_check(bool(towers["a1"]["powered"]) and bool(towers["a2"]["powered"]) and not bool(towers["a3"]["powered"]) and bool(stage.call("_shield_down")), "Wire 2→3 broken: power, tower 1 and tower 2 stay lit, only tower 3 goes dark")
	(transport.boss_state["broken"] as Dictionary).erase("6-3/edit/2") # Test shortcut: mended at once.
	transport.commit_boss()
	await _ticks(3)
	# A broken first wire darkens the whole chain: shield up, no bolt.
	transport.erase_circuit_wire("6-3/edit/0")
	await _ticks(3)
	_check(not bool(stage.call("_shield_down")) and (transport.boss_state["broken"] as Dictionary).has("6-3/edit/0"), "Wire 1 hit: the chain goes dark, the shield is up, the wire is marked broken")
	var hit_wire: GraphPlatform = (stage.get("edit_graphs") as Dictionary)["6-3/edit/0"]
	_check(hit_wire.visible and transport.edit_graphs.get("6-3/edit/0") == "x/2+1.5" and not ((stage.get("wires") as Dictionary)["6-3/edit/0"]["live"] as Array).has(true), "A broken wire stays drawn, dark (no power), not erased (user feedback 2026-10-16)")
	# User 2026-10-18 (was Codex review W2-3b): a ring already flying still hits
	# once the shield is back up (decided when it was fired); a downed player
	# repairs nothing.
	var boss_now: Vector2 = BOSS.position(transport.player_tick - int(transport.boss_state["start"]))
	var flight: int = roundi((towers["a2"]["terminal"] as Vector2).distance_to(boss_now) / 170.0 * 60.0)
	var hp_shielded: int = int(transport.boss_state["hp"])
	(transport.boss_state["shots"] as Array).append({"cannon": 2, "tick": transport.player_tick - flight, "shooter": 1, "cut": -1})
	await _ticks(4)
	await _wait(func() -> bool: return int(transport.boss_state["hp"]) < hp_shielded, "A ring already flying hits even after the shield came back")
	transport.boss_state["downed"] = [2]
	_check(transport.call("_restore_press", 2, "6-3/edit/0") == false and int(transport.boss_state["broken"]["6-3/edit/0"]) == 0, "A downed player's repair press is refused")
	transport.boss_state["downed"] = []
	transport.commit_boss()
	transport.boss_state["ready"] = [0, 0, 0]
	await _key(KEY_3)
	await _ticks(5)
	_check(not (transport.boss_state["shots"] as Array).any(func(shot: Dictionary) -> bool: return int(shot["cannon"]) == 3) and int(transport.boss_state["hp"]) <= hp_before, "With the shield up no ring leaves")
	await _walk_to(130.0) # Under the power tower, where wire 1 starts (P2 stands at 100).
	await _wait(func() -> bool: return ((stage.get("restore_hints") as Dictionary)["6-3/edit/0"] as Label).visible, "The repair note shows under the power tower")
	for press: int in range(transport.RESTORE_PRESSES):
		await _key(KEY_F)
		await _ticks(2)
	await _wait(func() -> bool: return transport.edit_graphs.get("6-3/edit/0") == "x/2+1.5" and not (transport.boss_state["broken"] as Dictionary).has("6-3/edit/0"), "F ×8 at its pencil brings the wire back")
	await _ticks(2)
	_check(bool(stage.call("_shield_down")), "The chain is lit again: shield down")
	# A real orb attack erases a lit wire; drawing it again mends it.
	await _wait(func() -> bool: return not (transport.boss_state["broken"] as Dictionary).is_empty(), "An insulating orb breaks a lit wire", 40000)
	var lost: String = String((transport.boss_state["broken"] as Dictionary).keys()[0]).get_slice("/", 2)
	_check((transport.boss_state["broken"] as Dictionary).has("6-3/edit/" + lost), "The erased wire is marked broken")
	await _capture("w23b-orb")
	await _walk_to(float(W23_TOWERS[lost]))
	for press: int in range(transport.RESTORE_PRESSES):
		await _key(KEY_F)
		await _ticks(2)
	await _wait(func() -> bool: return transport.edit_graphs.get("6-3/edit/" + lost) == W23_ANSWERS[lost] and not (transport.boss_state["broken"] as Dictionary).has("6-3/edit/" + lost), "F ×8 under its tower brings the orb-erased wire back")
	# T3-F2 (user 2026-10-22): both down in 6-3 restarts the fight at once, no choice window.
	var deaths_63: int = transport.adventure_deaths
	stage.set("_death_reason", "test")
	stage.set("_death_pending", true)
	await _wait(func() -> bool: return transport.adventure_deaths > deaths_63 and transport.boss_state.get("state") == "fight" and int(transport.boss_state["hp"]) == BOSS.HP, "T3-F2: both down in 6-3 → the fight starts over (full HP)")
	_check(stage.get("zone_id") == "6-3" and not (stage.get("boss_choice") as Control).visible and (stage.get("title_label") as Label).text == "6-3  다시 도전", "T3-F2: 6-3 shows \"6-3  다시 도전\", no choice window")
	await _ticks(4)
	# Both down → back to 6-2 (old Host API, kept): the circuit is still there; back into 6-3.
	transport.boss_state["state"] = "choice"
	transport.commit_boss()
	await _ticks(3)
	_check(transport.boss_retreat() == OK, "Host goes back to 6-2")
	await _wait(func() -> bool: return _zone_ready("6-2"), "6-2 after the boss-fight choice", 20000)
	_check(transport.edit_graphs.size() == 3 and bool(_stage().call("_door_open")), "Back in 6-2 the circuit is kept and the door is open")
	transport.call("_begin_zone_load", 3)
	await _wait(func() -> bool: return _zone_ready("6-3") and transport.boss_state.get("state") == "fight", "6-3 again", 20000)
	stage = _stage()
	await _ticks(4)
	await _hop_to(300.0) # Past P2 at the start.
	# Finish (test shortcut: the hits are applied directly).
	for attempt: int in range(BOSS.HP + 1):
		if transport.boss_state.get("state") == "defeated":
			break
		stage.call("_damage_boss", transport.player_tick)
		transport.commit_boss()
		await _ticks(3)
	await _wait(func() -> bool: return transport.boss_state.get("state") == "defeated" and (stage.get("door_area") as Area2D).visible, "The generator falls; the exit opens")
	# Codex review W2-3b: after the generator falls a live wire hurts no one.
	var deaths_before: int = transport.adventure_deaths
	stage.call("_respawn_slot", 1, Vector2(250, 466)) # Into wire 1 (x 4 → y 3.5).
	await _ticks(10)
	_check(transport.adventure_deaths == deaths_before and transport.boss_state.get("state") == "defeated", "After the fall a live wire is no joint death")
	await _sync("w23b-defeated")
	transport.set_dev_mode(false)
	await _walk_into_door()
	await _wait(func() -> bool: return transport.adventure_clear, "Both out of the exit: Stage 6 Clear", 20000)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Back on Stage Select", 10000)
	await _w30_host()


func _w23b_client() -> void:
	await _wait(func() -> bool: return _zone_ready("6-3"), "Client: 6-3", 20000)
	await _wait(func() -> bool: return transport.edit_graphs.get("6-3/edit/1") == "-x/2+5.5" and bool((_stage().get("towers") as Dictionary)["a3"]["powered"]), "Client: the circuit came along, towers lit")
	await _sync("w23b-p1-fired")
	await _key(KEY_2)
	await _wait(func() -> bool: return (transport.boss_state["shots"] as Array).any(func(shot: Dictionary) -> bool: return int(shot["cannon"]) == 2), "Client: its EMP ring leaves tower 2")
	await _sync("w23b-orb-block")
	await _wait(func() -> bool: return transport.boss_state.get("orb_block", "") == "9:900:0", "Client: the Host's shield block arrives in the boss state")
	await _wait(func() -> bool: return _zone_ready("6-2"), "Client: back in 6-2", 60000)
	await _wait(func() -> bool: return _zone_ready("6-3"), "Client: 6-3 again", 20000)
	await _sync("w23b-defeated")
	await _ticks(30) # P1 walks first.
	await _walk_into_door()
	await _wait(func() -> bool: return transport.adventure_clear, "Client: Stage 6 Clear", 20000)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Client back on Stage Select", 10000)
	await _w30_client()


## W3-0: 월드 → 스테이지 select, Stage 7 with 7-1 only, linked doors (F inside
## a door, Host-judged in the shared step, Client-predicted and replayed).
func _w30_host() -> void:
	var select: Control = _view("adventure_select")
	await _wait(func() -> bool: return select.visible and transport.adventure_world == 2 and transport.adventure_unlocked == 7, "After the Stage 6 Clear: 월드 2's Stage cards, Stage 7 open")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return transport.adventure_world == 0, "ESC → the world cards")
	_check((select.get("cards")[2] as Button).text.contains("0 / 3 클리어") and (select.get("cards")[1] as Button).text.contains("3 / 3 클리어"), "월드 3 is open, 월드 2 all cleared")
	await _key(KEY_RIGHT)
	await _wait(func() -> bool: return transport.selected_stage == 7, "→ 월드 3 (Stage 7)")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return transport.adventure_world == 3 and (select.get("cards") as Array).size() == 3, "Enter → 월드 3's Stage cards")
	var cards: Array = select.get("cards")
	_check((cards[0] as Button).text.contains("7-1 ~ 7-3") and (cards[1] as Button).text.contains("잠김") and (cards[2] as Button).text.contains("보스"), "Stage 7 (7-1 ~ 7-3), 8 locked, 9 the boss")
	await _capture("w30-select")
	await _sync("w30-select")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return _zone_ready("7-1"), "Enter → 7-1", 20000)
	var stage: Control = _stage()
	_check((stage.get("portals") as Dictionary).size() == 4 and (_body(1).get("door_hook") as Callable).is_valid() and (_body(2).get("door_hook") as Callable).is_valid(), "7-1: four linked doors; both bodies' shared step has the door rule")
	await _sync("w30-71")
	await _sync("w30-p2-at-b") # The Client walked past door A first.
	# Codex review W3-0: P2 stands right beside the A2 way out while P1 comes
	# through (touching: the Client's side attach must not draw P1 sliding or overshooting).
	stage.call("_respawn_slot", 2, Vector2(1720, 265))
	await _wait(func() -> bool: return absf(_body(2).position.x - 1720.0) < 20.0 and _body(2).is_on_floor(), "Test: P2 stands beside A2")
	await _sync("w30-p2-beside")
	await _walk_to(450.0)
	var hint: Label = stage.get("lever_hint")
	await _wait(func() -> bool: return hint.visible and hint.text == "F  연결 문", "Hint F 연결 문 in door A")
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(1).position.x > 1650.0 and _body(1).position.y < 300.0, "F in door A → out of A2 on the ledge")
	_check(int(_body(1).get("warp_count")) == 1, "One door passage counted")
	await _ticks(3)
	_check((stage.get("camera") as Camera2D).get_screen_center_position().x > 1400.0, "The camera jumps with the body (no slide across the zone)")
	await _wait(func() -> bool: return _body(1).is_on_floor(), "P1 lands on the ledge")
	await _capture("w30-ledge")
	await _sync("w30-p1-warped")
	stage.call("_respawn_slot", 2, Vector2(650, 625)) # Test: P2 back at door B.
	await _wait(func() -> bool: return absf(_body(2).position.x - 650.0) < 20.0 and _body(2).is_on_floor(), "Test: P2 back at door B")
	# A Host-only blocker in front of B2: the Client predicts its passage, the
	# Host refuses it (the way out is blocked) and the Client is corrected back.
	var blocker: StaticBody2D = StaticBody2D.new()
	var shape: CollisionShape2D = CollisionShape2D.new()
	var box: RectangleShape2D = RectangleShape2D.new()
	box.size = Vector2(120, 80)
	shape.shape = box
	blocker.add_child(shape)
	blocker.position = Vector2(1040, 600)
	(stage.get("world") as Node2D).add_child(blocker)
	await _ticks(2)
	await _sync("w30-blocked")
	await _sync("w30-refused")
	_check(_body(2).position.x < 800.0 and int(_body(2).get("warp_count")) == 0, "Host: the blocked way out kept P2 at door B")
	blocker.queue_free()
	await _ticks(2)
	await _sync("w30-unblocked")
	await _sync("w30-p2-warped")
	_check(_body(2).position.x > 950.0 and int(_body(2).get("warp_count")) == 1, "Host: P2 came out of B2")
	await _walk_to(1900.0)
	await _wait(func() -> bool: return bool(transport.device_state["plates"].get("p1", false)) and bool(transport.device_state["gates"][0]), "P1 on the plate opens the gate")
	await _sync("w30-plate")
	await _sync("w30-lever")
	await _walk_to(1640.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(1).position.x < 600.0 and _body(1).position.y > 600.0, "Back through A2 → out of A at the start")
	await _ticks(10)
	_check(bool(transport.device_state["gates"][0]), "The lever keeps the gate open with the plate empty")
	await _walk_to(650.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(1).position.x > 950.0 and _body(1).position.x < 1200.0, "Through B → out of B2")
	await _walk_into_door()
	await _wait(func() -> bool: return _zone_ready("7-2"), "Both through the 7-1 door → 7-2", 20000)
	await _w31_host()
	await _wait(func() -> bool: return transport.adventure_clear, "Both out of the 7-3 exit: Stage 7 Clear", 20000)
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.adventure_world == 3 and transport.adventure_unlocked == 8, "Back on 월드 3's cards, Stage 8 open", 10000)
	_check(((select.get("cards") as Array)[0] as Button).text.contains("클리어") and ((select.get("cards") as Array)[1] as Button).text.contains("열림"), "Stage 7 cleared; Stage 8 open (8-1 so far, W3-2a)")
	await _key(KEY_RIGHT)
	await _wait(func() -> bool: return transport.selected_stage == 8, "→ Stage 8")
	await _sync("w30-done")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return _zone_ready("8-1"), "Enter → 8-1", 20000)
	await _w32_host()
	await _wait(func() -> bool: return _zone_ready("8-2"), "Both through the 8-1 door → 8-2", 20000)
	await _w32b_host()
	await _wait(func() -> bool: return _zone_ready("8-3"), "Both through the 8-2 door → 8-3", 20000)
	await _w33_host()
	await _wait(func() -> bool: return transport.adventure_clear, "Both out of the 8-3 exit: Stage 8 Clear", 20000)
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.adventure_world == 3 and transport.adventure_unlocked == 9, "Back on 월드 3's cards, Stage 9 open", 10000)
	await _key(KEY_RIGHT)
	await _wait(func() -> bool: return transport.selected_stage == 9, "→ Stage 9")
	await _sync("w32-done")
	await _key(KEY_ENTER)
	await _wait(func() -> bool: return _zone_ready("9-1"), "Enter → 9-1", 20000)
	await _w34_host()
	await _wait(func() -> bool: return _zone_ready("9-3"), "Both through the 9-2 door → 9-3", 20000)
	await _w34b_host()
	await _wait(func() -> bool: return transport.adventure_clear, "Both out of the 9-3 exit: Stage 9 Clear, World 3 done", 20000)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Back on Stage Select after Stage 9", 10000)
	# T2-D1 (user report 2026-10-20): developer mode opens every Stage but the
	# cards show only real clears, Stage 9 too.
	_check(transport.adventure_unlocked == 10 and transport.set_dev_mode(true) == OK, "Stage 9 cleared is saved (10); developer mode on")
	await _wait(func() -> bool: return int(select.get("unlocked")) == 9 and int(select.get("cleared_below")) == 10, "T2-D1: developer mode opens every Stage; clears stay the saved ones")
	select.call("refresh", true, 9, false, 9, "", 3, 10) # Test: World 3's cards in developer mode.
	var w3_cards: Array = select.get("cards")
	_check((w3_cards[2] as Button).text.contains("클리어") and (w3_cards[0] as Button).text.contains("클리어"), "T2-D1: Stage 9 shows cleared in developer mode")
	select.call("refresh", true, 9, false, 9, "", 3, 7) # ...and on progress before World 3.
	_check(not (w3_cards[0] as Button).text.contains("클리어") and not (w3_cards[1] as Button).text.contains("잠김"), "T2-D1: an open but uncleared Stage is not shown cleared")
	transport.set_dev_mode(false)
	await _wait(func() -> bool: return int(select.get("unlocked")) == 10, "Developer mode off: the real progress again")
	await _sync("w34-done")


func _w30_client() -> void:
	var select: Control = _view("adventure_select")
	await _sync("w30-select")
	await _wait(func() -> bool: return transport.adventure_world == 3 and (select.get("title") as Label).text.contains("월드 3") and (select.get("notice") as Label).text.contains("호스트"), "Client mirrors 월드 3's Stage cards")
	await _wait(func() -> bool: return _zone_ready("7-1"), "Client: 7-1", 20000)
	await _sync("w30-71")
	await _walk_to(650.0)
	await _sync("w30-p2-at-b")
	await _sync("w30-p2-beside")
	# The remote P1 is drawn jumping through the door, never sliding over the
	# wall, nor past A2 while it touches our P2 there (Codex review W3-0).
	var between: int = 0
	var after: int = 0
	var farthest: float = 0.0
	var visual: Node2D = _body(1).get("visual")
	for step: int in range(600):
		var x: float = visual.global_position.x
		if x > 820.0 and x < 1600.0:
			between += 1
		farthest = maxf(farthest, x)
		if x > 1600.0:
			after += 1
			if after > 20:
				break
		await _ticks(1)
	_check(after > 20 and between == 0 and farthest < 1760.0, "Client: the remote P1 is drawn at A2 without sliding across or past it (between %d, farthest %.0f)" % [between, farthest])
	await _sync("w30-p1-warped")
	await _sync("w30-blocked")
	await _wait(func() -> bool: return absf(_body(2).position.x - 650.0) < 20.0 and _body(2).is_on_floor(), "Client: back at door B")
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(2).position.x > 950.0, "Client: F in door B moves its own body at once (prediction)")
	await _wait(func() -> bool: return _body(2).position.x < 800.0, "Client: the Host refused (blocked) → corrected back to door B")
	await _sync("w30-refused")
	await _sync("w30-unblocked")
	await _ticks(10)
	# Codex review W3-0: F while waiting for the Host (history full, ERR_BUSY)
	# is kept for the next sent input, not lost. Test-only placeholders that the
	# next acknowledgement removes.
	var record: Dictionary = {"sequence": transport.last_ack, "step": 1, "axis": 0.0, "jump": false, "held": false, "door": false}
	while transport.input_history.size() < 120:
		transport.input_history.push_front(record.duplicate())
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(2).position.x > 950.0 and _body(2).is_on_floor(), "Client: through B → out of B2")
	await _ticks(30)
	_check(_body(2).position.x > 950.0, "Client: no correction back (the Host agreed)")
	await _sync("w30-p2-warped")
	await _sync("w30-plate")
	await _draw_at("7-1/edit/0", 1440.0, "x/7", KEY_Q) # The role chosen last (electric in 6-3) carries over: pick simple.
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]), "Client: the gate is open")
	await _walk_to(2460.0)
	await _walk_to(2550.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return bool(transport.device_state["levers"].get("l1", false)), "Client: the lever behind the gate is on")
	await _sync("w30-lever")
	await _walk_into_door()
	await _wait(func() -> bool: return _zone_ready("7-2"), "Client: 7-2", 30000)
	await _w31_client()
	await _wait(func() -> bool: return transport.adventure_clear, "Client: Stage 7 Clear", 30000)
	await _wait(func() -> bool: return transport.phase == "stage_select" and transport.adventure_world == 3, "Client: back on 월드 3's cards", 10000)
	await _sync("w30-done")
	await _wait(func() -> bool: return _zone_ready("8-1"), "Client: 8-1", 20000)
	await _w32_client()
	await _wait(func() -> bool: return _zone_ready("8-2"), "Client: 8-2", 30000)
	await _w32b_client()
	await _wait(func() -> bool: return _zone_ready("8-3"), "Client: 8-3", 30000)
	await _w33_client()
	await _wait(func() -> bool: return transport.adventure_clear, "Client: Stage 8 Clear", 30000)
	await _sync("w32-done")
	await _wait(func() -> bool: return _zone_ready("9-1"), "Client: 9-1", 30000)
	await _w34_client()
	await _wait(func() -> bool: return _zone_ready("9-3"), "Client: 9-3", 30000)
	await _w34b_client()
	await _wait(func() -> bool: return transport.adventure_clear, "Client: Stage 9 Clear", 30000)
	await _sync("w34-done")


## Hold → until our body starts riding (an arrow held lets go of a wind),
## then let go and wait until it lands on the floor again.
func _ride_from_walk(text: String) -> void:
	var own: int = transport.local_slot()
	_hold(KEY_RIGHT, true)
	for step: int in range(600):
		if not (_body(own).get("ride") as Dictionary).is_empty():
			break
		await _ticks(1)
	_hold(KEY_RIGHT, false)
	_check(not (_body(own).get("ride") as Dictionary).is_empty(), text + ": boarded")


## A held arrow never boards a wind (single-player rule): walk to the pit
## edge beside the path start, let go, and the wind catches the body.
func _wind_from_edge(text: String) -> void:
	await _walk_to(985.0)
	await _wait(func() -> bool: return not (_body(transport.local_slot()).get("ride") as Dictionary).is_empty(), text + ": standing at the edge, the wind catches the body")


## W3-1: wind (7-2) and auto-move (7-3) rides in the shared step.
func _w31_host() -> void:
	var stage: Control = _stage()
	_check((_body(1).get("ride_rules") as Node) == stage and (_body(2).get("ride_rules") as Node) == stage, "World 3: both bodies' shared step has the ride rules")
	await _sync("w31-72")
	await _sync("w31-p2-at-pencil") # The Client walked past the plate first.
	await _walk_to(500.0)
	await _wait(func() -> bool: return bool(transport.device_state["plates"].get("p1", false)) and bool(transport.device_state["gates"][0]), "7-2: P1 on the plate opens the gate up on the ledge")
	await _sync("w31-plate")
	await _sync("w31-p2-edge") # The Client floated up, turned the lever and waits at the path end.
	await _wind_from_edge("7-2 P1")
	await _wait(func() -> bool: return _body(1).position.x > 1600.0 and _body(1).velocity.length() < 1.0, "P1 stops near the path end", 15000)
	await _ticks(30)
	var ride: Dictionary = _body(1).get("ride")
	_check(not ride.is_empty() and bool(ride.get("wind", false)) and _body(1).position.x < 1800.0 and _body(1).velocity.length() < 1.0, "A rider waits behind the other player at the path end (user decision 2026-10-16)")
	await _sync("w31-p1-waiting")
	await _wait(func() -> bool: return _body(1).position.x > 1800.0 and _body(1).position.y < 300.0 and _body(1).is_on_floor(), "The partner moved on: P1 floats on onto the ledge", 15000)
	await _walk_into_door()
	await _wait(func() -> bool: return _zone_ready("7-3"), "Both through the 7-2 door → 7-3", 20000)
	await _sync("w31-73")
	await _sync("w31-73-up") # The Client rode up first.
	await _walk_to(400.0)
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]), "7-3: the start plate opens the gate on the ledge")
	await _sync("w31-73-plate")
	await _sync("w31-73-lever")
	await _ride_from_walk("7-3 P1 onto the auto-move Graph")
	# Codex review W3-1 [P2]: jumping off a ride (jump held) gives the same
	# path whether run on from the live body or from a restored snapshot (as a
	# Client replay does). Run synchronously, then put P1 back at the start.
	var body: CharacterBody2D = _body(1)
	var start: Dictionary = body.call("physical_state", 0)
	var paths: Array[Vector2] = []
	for run: int in range(2):
		if run == 1:
			body.call("_restore_physics", start)
		for step: int in range(30):
			body.call("simulate", 1.0 / 60.0, 0.0, step == 3, step >= 3)
		paths.append(body.position)
	_check(paths[0].distance_to(paths[1]) < 0.5, "A jump off a ride runs the same from a restored snapshot (gap %.2f px)" % paths[0].distance_to(paths[1]))
	_stage().call("_respawn_slot", 1, Vector2(600, 625)) # 7-3's Stage (the 7-2 one is gone).
	await _wait(func() -> bool: return absf(_body(1).position.x - 600.0) < 20.0 and _body(1).is_on_floor(), "Test: P1 back at the start")
	await _ride_from_walk("7-3 P1 onto the auto-move Graph again")
	await _wait(func() -> bool: return _body(1).position.x > 1000.0 and _body(1).position.y < 360.0 and _body(1).is_on_floor() and (_body(1).get("ride") as Dictionary).is_empty(), "The auto-move Graph carries P1 up the steep slope; it hops off onto the ledge", 15000)
	await _walk_to(1420.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(1).position.x > 1700.0, "Door C → C2 past the wall")
	# Codex review W3-1 [P2]: a body still riding when it goes through a door
	# comes out of the pair door, not back on its path (a ride set by hand here).
	await _ticks(4)
	body.position = Vector2(1700, 625)
	body.set("ride", {"id": "7-3/edit/0", "u": 2.0, "dir": 1.0, "wind": false})
	body.call("simulate", 1.0 / 60.0, 0.0, false, false, true)
	_check(body.position.x > 1300.0 and body.position.x < 1420.0 and body.position.y < 360.0 and (body.get("ride") as Dictionary).is_empty(), "Riding through door C2: out of C on the ledge, the ride over (at %s)" % str(body.position))
	await _ticks(20)
	await _walk_to(1420.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(1).position.x > 1700.0, "Door C → C2 again")
	await _walk_into_door()


func _w31_client() -> void:
	var stage: Control = _stage()
	await _sync("w31-72")
	await _walk_to(930.0)
	await _sync("w31-p2-at-pencil")
	await _draw_at("7-2/edit/0", 930.0, "0.45x", KEY_R)
	await _sync("w31-plate")
	_check(transport.edit_roles.get("7-2/edit/0") == "wind" and (stage.get("wind_marks") as Dictionary).has("7-2/edit/0") and not (stage.get("edit_graphs")["7-2/edit/0"] as GraphPlatform).collision_active, "Ctrl+R: a wind path (no ground, flowing marks)")
	await _capture("w31-wind")
	var snaps: int = 0
	await _wind_from_edge("7-2 P2")
	for step: int in range(400):
		if str((_body(2).get("last_reconcile") as Dictionary).get("correction_mode", "")) == "snap":
			snaps += 1
		if _body(2).position.x > 1800.0 and _body(2).position.y < 300.0 and _body(2).is_on_floor():
			break
		await _ticks(1)
	_check(_body(2).position.x > 1800.0 and _body(2).position.y < 300.0, "Client: the wind carries P2 up onto the ledge")
	_check(snaps == 0, "Client: the predicted wind ride needs no snap correction (%d)" % snaps)
	await _walk_to(2450.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return bool(transport.device_state["levers"].get("l1", false)), "Client: the 7-2 lever is on")
	await _walk_to(1818.0) # Right at the wind's far end (18px from the ledge edge, still in the last spots' way): the Host's rider must wait.
	await _sync("w31-p2-edge")
	await _sync("w31-p1-waiting")
	await _walk_into_door()
	await _wait(func() -> bool: return _zone_ready("7-3"), "Client: 7-3", 30000)
	stage = _stage()
	await _sync("w31-73")
	await _draw_at("7-3/edit/0", 740.0, "1.5x")
	_check(transport.edit_roles.get("7-3/edit/0") == "simple" and (stage.get("edit_graphs")["7-3/edit/0"] as GraphPlatform).collision_active, "The auto-move point draws a solid Graph (role fixed)")
	await _capture("w31-auto")
	await _ride_from_walk("7-3 P2 onto the auto-move Graph")
	await _wait(func() -> bool: return _body(2).position.x > 1000.0 and _body(2).position.y < 360.0 and _body(2).is_on_floor() and (_body(2).get("ride") as Dictionary).is_empty(), "Client: carried up the 56° slope onto the ledge", 15000)
	await _sync("w31-73-up")
	await _sync("w31-73-plate")
	await _walk_to(1420.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(2).position.x > 1700.0, "Client: door C → C2")
	await _walk_to(2100.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return bool(transport.device_state["levers"].get("l1", false)), "Client: the 7-3 lever is on")
	await _sync("w31-73-lever")
	await _walk_into_door()


## One jump to the right: → held, ↑ tapped, → let go once past x (W3-2a).
func _jump_right_past(x: float, text: String) -> void:
	var own: int = transport.local_slot()
	_hold(KEY_RIGHT, true)
	_hold(KEY_UP, true)
	await _ticks(2)
	_hold(KEY_UP, false)
	for step: int in range(180):
		if _body(own).position.x >= x:
			break
		await _ticks(1)
	_hold(KEY_RIGHT, false)
	_check(_body(own).position.x >= x, text + ": past x %.0f" % x)
	await _wait(func() -> bool: return bool(_body(own).is_on_floor()), text + ": landed")


## W3-2a boxes in 8-1: Host rigid boxes, the holder's carry predicted.
func _w32_host() -> void:
	var stage: Control = _stage()
	var boxes: Array = stage.get("boxes")
	_check(boxes.size() == 2 and boxes[0]["rigid"] is RigidBody2D and (int(_body(1).get("player_mask")) & 8) != 0, "8-1: two Host rigid boxes; their solid tops stop and carry players")
	await _sync("w32-81")
	await _wait(func() -> bool: return int(boxes[0]["carrier"]) == 2, "Host: the Client holds box 1 overhead (F)", 15000)
	await _wait(func() -> bool: return int(boxes[0]["carrier"]) == 0 and bool(transport.device_state["plates"].get("p1", false)) and bool(transport.device_state["gates"][0]), "Box 1 put down on the plate keeps the gate open", 20000)
	await _sync("w32-plate")
	await _sync("w32-holding") # The Client holds box 2 by the ledge.
	await _hop_to(1000.0) # Over box 1 on the plate.
	await _walk_to(1620.0)
	await _jump_right_past(1722.0, "P1 jumps onto the box P2 holds")
	_check(absf(_body(1).position.y - 551.0) < 5.0, "P1 stands on the box P2 holds overhead (user decision 2026-10-16) at y %.1f" % _body(1).position.y)
	await _ticks(10)
	await _jump_right_past(1830.0, "From the held box onto the ledge")
	_check(_body(1).position.y < 470.0, "P1 is up on the ledge (160px: out of reach from the floor or a box on it)")
	await _sync("w32-p1-up")
	await _sync("w32-left") # The Client left the ramp's way.
	await _draw_at("8-1/edit/0", 1880.0, "0.64x", KEY_Q)
	await _sync("w32-ramp")
	await _wait(func() -> bool: return _body(2).position.x > 1820.0 and _body(2).position.y < 470.0 and int(boxes[1]["carrier"]) == 2, "P2 carried box 2 up the ramp", 30000)
	await _walk_into_door()


func _w32_client() -> void:
	await _sync("w32-81")
	await _walk_to(470.0)
	_hold(KEY_F, true)
	await _ticks(2)
	_check(int(_body(2).get("carry")) == 0, "Client: F takes box 1 overhead at once (predicted)")
	await _wait(func() -> bool: return transport.object_states.size() == 2 and int(transport.object_states[0][2]) == 2, "Client: the Host confirms the hold")
	var snaps: int = 0
	_hold(KEY_RIGHT, true)
	for step: int in range(400):
		if str((_body(2).get("last_reconcile") as Dictionary).get("correction_mode", "")) == "snap":
			snaps += 1
		if _body(2).position.x >= 858.0:
			break
		await _ticks(1)
	_hold(KEY_RIGHT, false)
	_check(snaps == 0 and int(_body(2).get("carry")) == 0, "Client: carrying needs no snap correction (%d)" % snaps)
	await _ticks(4)
	_hold(KEY_F, false)
	await _ticks(2)
	_check(int(_body(2).get("carry")) == -1, "Client: F up puts the box down at once")
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]) and int(transport.object_states[0][2]) == 0, "Client: on the plate, the gate opens")
	await _capture("w32-plate")
	await _sync("w32-plate")
	await _hop_to(1000.0)
	await _walk_to(1365.0)
	_hold(KEY_F, true)
	await _wait(func() -> bool: return int(_body(2).get("carry")) == 1 and int(transport.object_states[1][2]) == 2, "Client holds box 2")
	await _walk_to(1730.0)
	await _sync("w32-holding")
	await _sync("w32-p1-up")
	await _capture("w32-held")
	await _walk_to(1450.0) # Out from under where the ramp goes.
	await _sync("w32-left")
	await _sync("w32-ramp")
	_hold(KEY_RIGHT, true)
	await _wait(func() -> bool: return _body(2).position.x > 1620.0, "Client: onto the ramp with the box")
	var x0: float = _body(2).position.x
	await _ticks(30)
	var dx: float = _body(2).position.x - x0
	await _wait(func() -> bool: return _body(2).position.x > 1820.0 and _body(2).position.y < 470.0, "Client: up the ramp with box 2", 20000)
	_hold(KEY_RIGHT, false)
	_check(dx > 20.0 and dx < 75.0, "Client: an uphill carry is slower (%.1f px in 30 ticks, a free walk ~95)" % dx)
	_check(int(_body(2).get("carry")) == 1, "Client: still holding box 2")
	await _walk_into_door()
	_hold(KEY_F, false)


## `--only=w3`: Lobby → Adventure with Stages 1-6 cleared → the World 3 steps.
## D2: each World 1 zone (but 3-2 and the boss) has its section B and a flag;
## in 1-1 both bodies at the flag light it, and a joint death restarts both there.
func _w1_only_host() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Client joined", 30000)
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Lobby READY → mode window", 20000)
	_check(transport.select_mode("adventure") == OK and transport.set_dev_mode(true) == OK, "Adventure, developer mode")
	await _ticks(4)
	for zone: String in ["1-1", "1-2", "1-3", "2-1", "2-2", "2-3", "3-1", "4-1", "4-2", "4-3", "5-1", "5-2", "5-3", "6-1", "7-1", "7-2", "7-3", "8-1", "8-2", "8-3", "9-1", "9-2"]:
		var layout: Dictionary = RULES.zone_layout(zone)
		_check(layout.get("size") == Vector2(5600, 700) and (layout.get("flags", []) as Array).size() == 1 and (layout["door"]["position"] as Vector2).x > 5000.0, zone + ": section B joined (5600 wide, a flag, the door at the far end)")
	var pads: Array = []
	for pad: Dictionary in RULES.zone_layout("9-2")["bomb_launchers"]:
		pads.append(int(pad["id"]))
	pads.sort()
	_check(pads == [1, 2, 3], "9-2: launchers 1 and 3 moved to section B, 2 kept (%s)" % [pads])
	for zone: String in ["3-2", "3-3", "6-2", "6-3", "9-3"]:
		_check(not RULES.zone_layout(zone).has("flags"), zone + ": unchanged")
	_check(transport.dev_jump(1, 1) == OK, "Developer jump to 1-1")
	# ESC while the Stage fades in does nothing (user report 2026-10-19: it left for the Lobby).
	var seen: int = phases_seen.size()
	_check(transport.phase == "stage_fade_out", "Entry starts with the fade-out")
	await _key(KEY_ESCAPE)
	await _wait(func() -> bool: return _zone_ready("1-1"), "1-1 loaded", 20000)
	_check(not phases_seen.slice(seen).has("lobby"), "Host: ESC during the entry fade stays in the Stage (%s)" % [phases_seen.slice(seen)])
	await _sync("w1-11")
	var stage: Control = _stage()
	_check((stage.get("flag_points") as Array).size() == 1 and transport.adventure_flag == -1, "1-1: one flag, none lit yet")
	var flag: Vector2 = (stage.get("flag_points") as Array)[0]
	_body(1).position = flag + Vector2(-20, -15)
	await _ticks(10)
	_check(transport.adventure_flag == -1, "One body at the flag does not light it (both needed)")
	_body(2).position = flag + Vector2(20, -15)
	await _wait(func() -> bool: return transport.adventure_flag == 0, "Both at the flag: it lights")
	await _sync("w1-lit")
	stage.set("_death_reason", "test")
	stage.set("_death_pending", true)
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "A joint death")
	await _ticks(20)
	_check(_body(1).position.distance_to(flag) < 80.0 and _body(2).position.distance_to(flag) < 80.0 and transport.adventure_flag == 0, "Both restart at the flag (P1 %s, P2 %s)" % [_body(1).position, _body(2).position])
	await _sync("w1-respawn")
	# T3-A1 (user 2026-10-22): the Client walks off and presses Backspace twice
	# (question, then yes): the Host sends both back to the lit flag.
	await _wait(func() -> bool: return transport.adventure_deaths == 2, "T3-A1: the Client's Backspace restarts both", 20000)
	await _ticks(20)
	_check(_body(1).position.distance_to(flag) < 80.0 and _body(2).position.distance_to(flag) < 80.0, "T3-A1: both back at the flag (P1 %s, P2 %s)" % [_body(1).position, _body(2).position])
	await _sync("w1-a1")
	# Every joined zone loads on both peers (World 1 and 2, 6-2's repair practice).
	for target: Array in [[1, 2], [1, 3], [2, 1], [2, 2], [2, 3], [3, 1], [4, 1], [4, 2], [4, 3], [5, 1], [5, 2], [5, 3], [6, 1], [6, 2], [7, 1], [7, 2], [7, 3], [8, 1], [8, 2], [8, 3], [9, 1], [9, 2]]:
		var zone_name: String = "%d-%d" % target
		_check(transport.dev_jump(target[0], target[1]) == OK, "Developer jump to " + zone_name)
		await _wait(func() -> bool: return _zone_ready(zone_name), zone_name + " loaded", 20000)
		await _ticks(20)
		_check((_stage().get("flag_points") as Array).size() == (0 if zone_name == "6-2" else 1), zone_name + ": its flag")
		await _sync("w1-" + zone_name)


func _w1_only_client() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Joined", 30000)
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "edit_fade_in", "Client: the entry fade-in", 30000)
	var seen: int = phases_seen.size()
	await _key(KEY_ESCAPE) # Would ask the Host for the Lobby before the fix.
	await _wait(func() -> bool: return _zone_ready("1-1"), "Client: 1-1", 30000)
	_check(not phases_seen.slice(seen).has("lobby"), "Client: ESC during the fade-in stays in the Stage (%s)" % [phases_seen.slice(seen)])
	await _sync("w1-11")
	await _sync("w1-lit")
	await _wait(func() -> bool: return transport.adventure_flag == 0, "Client: the lit flag arrives")
	await _wait(func() -> bool: return transport.adventure_deaths == 1, "Client: the joint death")
	await _ticks(30)
	var flag: Vector2 = (_stage().get("flag_points") as Array)[0]
	_check(_body(2).position.distance_to(flag) < 80.0, "Client: our body restarts at the flag (%s)" % _body(2).position)
	await _sync("w1-respawn")
	await _walk_to(flag.x - 220.0)
	_check(_body(2).position.distance_to(flag) > 150.0, "T3-A1: Client walked away from the flag")
	await _key(KEY_BACKSPACE)
	await _ticks(2)
	_check((_stage().get("back_dialog") as Control).visible and transport.adventure_deaths == 1, "T3-A1: Backspace asks first (nothing happens yet)")
	await _key(KEY_BACKSPACE)
	await _wait(func() -> bool: return transport.adventure_deaths == 2 and not (_stage().get("back_dialog") as Control).visible, "T3-A1: Backspace again: the Host restarts both")
	await _ticks(30)
	_check(_body(2).position.distance_to(flag) < 80.0, "T3-A1: Client back at the flag (%s)" % _body(2).position)
	await _sync("w1-a1")
	for zone_name: String in ["1-2", "1-3", "2-1", "2-2", "2-3", "3-1", "4-1", "4-2", "4-3", "5-1", "5-2", "5-3", "6-1", "6-2", "7-1", "7-2", "7-3", "8-1", "8-2", "8-3", "9-1", "9-2"]:
		await _wait(func() -> bool: return _zone_ready(zone_name), "Client: " + zone_name, 30000)
		await _sync("w1-" + zone_name)


func _w3_only_host() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Client joined", 30000)
	transport.set_ready(true)
	await _wait(func() -> bool: return transport.phase == "stage_select", "Lobby READY → mode window", 20000)
	PROGRESS.record_clear(6, MARKS + "missing-progress.cfg") # Test progress: World 3 open.
	_check(transport.select_mode("adventure") == OK and transport.select_world(2) == OK and transport.select_stage(6) == OK, "Test start: 월드 2's cards, Stage 6 cleared")
	await _ticks(4)
	await _w30_host()


func _w3_only_client() -> void:
	await _wait(func() -> bool: return transport.player_names.size() == 2, "Joined", 30000)
	transport.set_ready(true)
	await _w30_client()


func _wire_live(stage: Control, id: String) -> bool:
	return (stage.get("wires")[id]["live"] as Array).has(true)


## W3-2b balls in 8-2: the Client lifts the ball (held overhead like a box,
## predicted), sets it down on the live wire; the wire stays dead while both cross.
func _w32b_host() -> void:
	var stage: Control = _stage()
	var balls: Array = stage.get("balls")
	_check(balls.size() == 1 and balls[0]["rigid"] is RigidBody2D, "8-2: one Host rigid ball")
	await _ticks(4)
	_check(_wire_live(stage, "8-2/wire"), "8-2: the floor wire is live")
	var deaths: int = transport.adventure_deaths
	await _sync("w32b-82")
	await _wait(func() -> bool: return int(balls[0]["holder"]) == 2, "Host: the Client holds the ball overhead", 15000)
	await _sync("w32b-left")
	await _wait(func() -> bool: return int(balls[0]["holder"]) == 0, "Host: the ball was let go")
	await _ticks(30)
	var ball_x: float = (balls[0]["rigid"] as RigidBody2D).position.x
	_check(not _wire_live(stage, "8-2/wire") and ball_x > 1290.0 and ball_x < 1900.0, "The ball set down on the wire keeps it dead (x %.0f)" % ball_x)
	await _sync("w32b-p2-up")
	await _walk_to(1840.0)
	# The lighter ball bounces off the step for a while (2026-10-17): jump once it rests.
	await _wait(func() -> bool: return (balls[0]["rigid"] as RigidBody2D).linear_velocity.length() < 5.0, "The ball rests before P1 jumps", 8000)
	await _jump_right_past(1930.0, "P1 over the ball onto the step")
	_check(transport.adventure_deaths == deaths, "Nobody touched a live wire (deaths %d → %d)" % [deaths, transport.adventure_deaths])
	await _walk_into_door()


func _w32b_client() -> void:
	var stage: Control = _stage()
	await _sync("w32b-82")
	await _walk_to(650.0) # Within reach, short of the kick (review 2026-10-17).
	_hold(KEY_F, true)
	await _ticks(2)
	_check(int(_body(2).get("hold_ball")) == 0, "Client: F lifts the ball at once (predicted)")
	await _walk_to(1270.0) # Held overhead it cuts nothing: stop before the wire.
	await _capture("w32b-ball")
	_hold(KEY_F, false)
	await _ticks(2)
	_check(int(_body(2).get("hold_ball")) == -1, "Client: F up sets it down at once")
	await _sync("w32b-left")
	await _ticks(30)
	_check(not _wire_live(stage, "8-2/wire"), "Client: the wire under the ball is shown dead")
	await _walk_to(1840.0) # Kicks the ball on along the wire; the high step sends it back.
	await _jump_right_past(1930.0, "Client: over the ball onto the step")
	await _sync("w32b-p2-up")
	await _walk_into_door()


func _tap(code: Key) -> void:
	_hold(code, true)
	await _ticks(2)
	_hold(code, false)
	await _ticks(1)


## W3-3 clones in 8-3: F at a button makes your clone, C trades places with it
## (predicted on the Client), a resting clone presses a plate.
func _w33_host() -> void:
	var stage: Control = _stage()
	var clones: Dictionary = stage.get("clones")
	await _sync("w33-83")
	await _sync("w33-p2-made") # The Client walked to the one button first and made its clone.
	_check(clones.has(2) and absf(clones[2].position.x - 420.0) < 10.0, "Host: the Client's clone stands in the one machine (2026-10-18)")
	_hold(KEY_SHIFT, true) # User report 2026-10-16: Shift stopped walking (only a cannon lever may).
	await _walk_to(250.0)
	_hold(KEY_SHIFT, false)
	_check(absf(_body(1).position.x - 250.0) < 8.0, "Walking with Shift held away from any cannon lever works")
	await _sync("w33-p2-placed") # The Client's clone rests on plate 2 and the Client left the button.
	await _walk_to(300.0)
	await _tap(KEY_F)
	await _wait(func() -> bool: return clones.has(1), "F at button 1 makes P1's clone")
	await _wait(func() -> bool: return clones[1].is_on_floor() and absf(clones[1].position.x - 420.0) < 10.0, "P1's clone lands in machine 1")
	await _wait(func() -> bool: return bool(transport.device_state["plates"].get("p2", false)) and not bool(transport.device_state["gates"][0]), "Host: the Client's clone presses plate 2; one plate keeps the gate shut")
	await _tap(KEY_C)
	await _wait(func() -> bool: return absf(_body(1).position.x - 420.0) < 10.0 and absf(clones[1].position.x - 300.0) < 10.0, "C: P1 now controls the body in machine 1")
	await _hop_to(1100.0) # Over P2 waiting by the machine.
	await _tap(KEY_C)
	await _wait(func() -> bool: return absf(_body(1).position.x - 300.0) < 10.0 and absf(clones[1].position.x - 1100.0) < 12.0, "C again: back at button 1, the clone stays on plate 1")
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]), "Both clones on the plates: the gate opens")
	await _sync("w33-open")
	await _sync("w33-p2-out") # The Client went into the exit first.
	await _hop_to(1500.0)
	await _walk_into_door()


func _w33_client() -> void:
	var stage: Control = _stage()
	var clones: Dictionary = stage.get("clones")
	await _sync("w33-83")
	await _walk_to(300.0) # 8-3 has one machine for both (user 2026-10-18).
	await _wait(func() -> bool: return (stage.get("lever_hint") as Label).visible and (stage.get("lever_hint") as Label).text == "F  분신 만들기", "Client: hint F 분신 만들기 at the button")
	await _tap(KEY_F)
	await _wait(func() -> bool: return clones.has(2), "Client: F at the button makes our clone (shown from the Host)")
	await _wait(func() -> bool: return absf(clones[2].position.x - 420.0) < 10.0 and absf(clones[2].position.y - 625.0) < 3.0, "Client: our clone rests in the machine")
	await _sync("w33-p2-made")
	# Codex review W3-3: two C presses before the Host confirms the first one
	# end where they began (each from the clone the one before left).
	_hold(KEY_C, true)
	await _ticks(1)
	_hold(KEY_C, false)
	await _ticks(1)
	_hold(KEY_C, true)
	await _ticks(1)
	_hold(KEY_C, false)
	var twice_snaps: int = 0
	for step: int in range(40):
		if str((_body(2).get("last_reconcile") as Dictionary).get("correction_mode", "")) == "snap":
			twice_snaps += 1
		await _ticks(1)
	_check(twice_snaps == 0 and absf(_body(2).position.x - 300.0) < 10.0 and absf(clones[2].position.x - 420.0) < 10.0 and absf(float(transport.clone_states[2]["position"][0]) - 420.0) < 10.0, "Client: C twice quickly → back where it began, as the Host (snaps %d, body %.0f, clone %.0f)" % [twice_snaps, _body(2).position.x, clones[2].position.x])
	await _tap(KEY_C)
	_check(absf(_body(2).position.x - 420.0) < 10.0, "Client: C trades places at once (predicted, at %.0f)" % _body(2).position.x)
	var snaps: int = 0
	for step: int in range(40):
		if str((_body(2).get("last_reconcile") as Dictionary).get("correction_mode", "")) == "snap":
			snaps += 1
		await _ticks(1)
	_check(snaps == 0 and absf(_body(2).position.x - 420.0) < 10.0 and absf(clones[2].position.x - 300.0) < 10.0, "Client: the Host agrees (no snap %d); the clone shows at our old spot (clone %s, Host clone %s, body %s)" % [snaps, str(clones[2].position), str(transport.clone_states.get(2, {}).get("position")), str(_body(2).position)])
	await _walk_to(1350.0)
	await _tap(KEY_C)
	await _wait(func() -> bool: return absf(_body(2).position.x - 300.0) < 10.0, "Client: C again, back at the button")
	await _wait(func() -> bool: return absf(clones[2].position.x - 1350.0) < 12.0, "Client: our clone stays on plate 2")
	# T2-D3: at the machine that made our clone the hint stays; at another
	# machine's button (two-machine zones, test: pretend ours came from one) F makes it anew.
	var guessed: Dictionary = stage.get("_clone_device")
	var hint: Label = stage.get("lever_hint")
	await _wait(func() -> bool: return hint.visible and hint.text == "분신이 이미 있음 · C로 바꾸기", "Client: at our clone's own machine the hint says C trades")
	_check(int(guessed.get(2, -1)) == 0, "T2-D3: the Client knows which machine made our clone")
	guessed[2] = 1
	await _wait(func() -> bool: return hint.text == "F  새로 분신 불러오기 · 있던 분신은 사라짐", "T2-D3: another machine's button offers a new clone there")
	guessed[2] = 0
	await _walk_to(600.0) # Off the button for P1.
	await _sync("w33-p2-placed")
	await _sync("w33-open")
	await _capture("w33-clones")
	await _hop_to(1500.0) # Over both clones on their plates.
	await _walk_into_door()
	await _sync("w33-p2-out")


## W3-4a: 9-1 (one clone machine for both, a clone's death, door A) and 9-2
## (a bomb carried into launcher 2 and fired with key 2 at the target).
func _w34_host() -> void:
	var stage: Control = _stage()
	var clones: Dictionary = stage.get("clones")
	await _sync("w34-91")
	await _sync("w34-c2") # The Client made its clone and stepped aside.
	await _walk_to(300.0)
	await _tap(KEY_F)
	await _wait(func() -> bool: return clones.has(1), "P1's clone from the same machine")
	_check(absf(clones[1].position.x - 484.0) < 6.0, "The machine still holds the Client's clone: P1's pops out beside it (at %.0f)" % clones[1].position.x)
	await _ticks(20)
	# A clone dying is a joint death (test shortcut: the resting body onto the spikes).
	var deaths: int = transport.adventure_deaths
	clones[1].position = Vector2(890, 625)
	await _wait(func() -> bool: return transport.adventure_deaths == deaths + 1 and clones.is_empty(), "A clone on the spikes: joint death, every clone gone")
	await _wait(func() -> bool: return _at_spawn(1) and _at_spawn(2), "Both back at the 9-1 start")
	await _sync("w34-dead")
	await _sync("w34-c2-again")
	await _walk_to(300.0)
	await _tap(KEY_F)
	await _wait(func() -> bool: return clones.has(1) and clones[1].is_on_floor(), "P1's clone again")
	await _tap(KEY_C)
	await _wait(func() -> bool: return _body(1).position.x > 470.0, "C: P1 takes the clone's place")
	await _walk_to(700.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(1).position.x > 1300.0, "Door A → A2 past the wall")
	await _walk_to(1600.0)
	await _tap(KEY_C)
	await _wait(func() -> bool: return _body(1).position.x < 400.0 and bool(transport.device_state["plates"].get("p1", false)), "C back: P1's clone holds plate 1")
	await _sync("w34-c1-placed")
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]), "Both clones on the plates: the gate opens", 20000)
	await _sync("w34-c2-placed")
	await _sync("w34-p2-out")
	await _walk_to(700.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(1).position.x > 1300.0, "P1 through A")
	await _hop_to(2000.0)
	await _walk_into_door()
	await _wait(func() -> bool: return _zone_ready("9-2"), "Both through the 9-1 door → 9-2", 20000)
	stage = _stage()
	var boxes: Array = stage.get("boxes")
	var pads: Dictionary = stage.get("bomb_launchers")
	await _sync("w34-92")
	await _sync("w34-p2-away")
	await _sync("w34-key1") # The Client pressed key 1 with nothing loaded.
	_check(int((stage.get("launch_ready") as Array)[0]) == 0, "Key 1 with an empty launcher fires nothing (no reload)")
	await _walk_to(285.0)
	_hold(KEY_F, true)
	await _wait(func() -> bool: return int(_body(1).get("carry")) == 0, "P1 holds the bomb overhead")
	await _walk_to(985.0)
	_hold(KEY_F, false)
	await _wait(func() -> bool: return int(pads[2]["loaded"]) == 0, "Put down inside launcher 2, the bomb loads it")
	await _sync("w34-loaded")
	await _wait(func() -> bool: return int(boxes[0]["carrier"]) == 4, "Key 2 (the Client) fires the bomb", 10000)
	_check(stage.call("_reachable_box", _body(1)) == -1 and (((boxes[0]["top"] as AnimatableBody2D).get_child(0) as CollisionShape2D).disabled), "A flying bomb is no one's to take and has no solid top (Codex review W3-4a)")
	await _wait(func() -> bool: return int(boxes[0]["carrier"]) == 3 and int((stage.get("launch_ready") as Array)[1]) > transport.player_tick, "The bomb goes off; launcher 2 reloads", 10000)
	_check(int((stage.get("launch_ready") as Array)[0]) <= transport.player_tick and int((stage.get("launch_ready") as Array)[2]) <= transport.player_tick, "Launchers 1 and 3 do not reload with it: each its own reload (user feedback 2026-10-17)")
	await _wait(func() -> bool: return bool((stage.get("bomb_targets") as Dictionary)["t1"]["broken"]) and bool(transport.device_state["gates"][0]), "The bomb broke the target: the gate opens")
	await _wait(func() -> bool: return int(boxes[0]["carrier"]) == 0 and (boxes[0]["rigid"] as RigidBody2D).position.distance_to(boxes[0]["home"]) < 30.0 and not (((boxes[0]["top"] as AnimatableBody2D).get_child(0) as CollisionShape2D).disabled), "The bomb comes back home, solid again", 5000)
	await _sync("w34-hit")
	await _walk_into_door()


func _w34_client() -> void:
	var stage: Control = _stage()
	var clones: Dictionary = stage.get("clones")
	await _sync("w34-91")
	await _walk_to(300.0)
	await _tap(KEY_F)
	await _wait(func() -> bool: return clones.has(2) and absf(clones[2].position.x - 450.0) < 6.0, "Client: our clone in the machine")
	await _walk_to(380.0)
	await _sync("w34-c2")
	await _wait(func() -> bool: return clones.is_empty() and _at_spawn(2), "Client: the joint death took every clone; back at the start", 20000)
	await _sync("w34-dead")
	await _walk_to(300.0)
	await _tap(KEY_F)
	await _wait(func() -> bool: return clones.has(2) and absf(clones[2].position.x - 450.0) < 6.0, "Client: our clone again (an old C wait never moves it)")
	await _walk_to(380.0)
	await _sync("w34-c2-again")
	await _sync("w34-c1-placed")
	await _tap(KEY_C)
	await _wait(func() -> bool: return _body(2).position.x > 440.0, "Client: C takes our clone's place")
	await _walk_to(700.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(2).position.x > 1300.0, "Client: door A → A2")
	await _hop_to(1800.0) # Over P1's clone on plate 1.
	await _tap(KEY_C)
	await _wait(func() -> bool: return _body(2).position.x < 420.0, "Client: C back; our clone holds plate 2")
	await _wait(func() -> bool: return bool(transport.device_state["gates"][0]), "Client: the gate opens")
	await _sync("w34-c2-placed")
	await _walk_to(700.0)
	await _key(KEY_F)
	await _wait(func() -> bool: return _body(2).position.x > 1300.0, "Client: through A again")
	await _hop_to(2000.0)
	await _walk_into_door()
	await _sync("w34-p2-out")
	await _wait(func() -> bool: return _zone_ready("9-2"), "Client: 9-2", 30000)
	stage = _stage()
	await _sync("w34-92")
	await _hop_to(1500.0) # Over the bomb, out of P1's way.
	await _sync("w34-p2-away")
	await _key(KEY_1)
	await _ticks(10)
	await _sync("w34-key1")
	await _sync("w34-loaded")
	await _wait(func() -> bool: return transport.launch_state.size() >= 6 and int(transport.launch_state[4]) == 1, "Client: launcher 2 shows loaded")
	await _capture("w34-loaded")
	await _key(KEY_2)
	await _wait(func() -> bool: return bool((stage.get("bomb_targets") as Dictionary)["t1"]["broken"]) and bool(transport.device_state["gates"][0]), "Client: its key 2 broke the target; the gate opens", 10000)
	_check(bool((stage.get("boxes") as Array)[0].get("seen_away", false)) or int(transport.object_states[0][2]) != 3, "Client: the explosion was shown (Codex review W3-4a)")
	await _sync("w34-hit")
	await _walk_into_door()


## W3-4b: the gatekeeper in 9-3 (developer mode: hits only flash). Rework
## (user 2026-10-18): fixed wall launchers with falling dotted arcs, a drawn
## Graph bounces the arcs once. T1-G (user 2026-10-20): each launcher loads its
## own bomb, 5 s after its last shot; one floor bomb to throw; no doors.
func _w34b_host() -> void:
	var stage: Control = _stage()
	transport.set_dev_mode(true)
	_check(String(stage.get("boss_kind")) == "gatekeeper" and int(transport.boss_state.get("hp", 0)) == BOSS.HP and (stage.get("bomb_launchers") as Dictionary).size() == 3 and (stage.get("boxes") as Array).size() == 4, "9-3: the gatekeeper (HP 6), three launchers, one floor bomb + three launcher bombs")
	var all_boxes: Array = stage.get("boxes")
	_check((stage.get("bomb_doors") as Dictionary).is_empty() and int(all_boxes[0].get("own", 0)) == 0 and int(all_boxes[1].get("own", 0)) == 1 and int(all_boxes[2].get("own", 0)) == 2 and int(all_boxes[3].get("own", 0)) == 3, "T1-G: no numbered doors; bombs 1..3 belong to launchers 1..3")
	var pads: Dictionary = stage.get("bomb_launchers")
	await _wait(func() -> bool: return int(pads[1]["loaded"]) == 1 and int(pads[2]["loaded"]) == 2 and int(pads[3]["loaded"]) == 3, "T1-G: every launcher loads its own bomb by itself")
	var p1_at: Vector2 = _body(1).position
	_body(1).position = stage.call("_launcher_mouth", 1) + Vector2(0, 30) # Test: right under launcher 1's bomb, same frame.
	_check(int(stage.call("_reachable_box", _body(1))) < 0, "T1-G: a launcher's bomb cannot be picked up")
	_body(1).position = p1_at
	await _sync("w34b-93")
	var arcs: Dictionary = stage.get("_arc_paths")
	await _wait(func() -> bool: return arcs.size() == 3, "Three dotted arcs")
	var falls: bool = true
	for id: int in arcs:
		var arc: PackedVector2Array = arcs[id]
		falls = falls and arc.size() > 20 and arc[arc.size() - 1].y > arc[0].y + 60.0
	_check(falls, "Each arc starts level and falls (gravity)")
	var homing: Dictionary = stage.get("homing")
	await _wait(func() -> bool: return not homing.is_empty(), "The gatekeeper shoots a homing arrow", 10000)
	var id: int = homing.keys()[0]
	var target: int = int(homing[id]["target"])
	var before: float = (homing[id]["position"] as Vector2).distance_to(_body(target).position)
	var dir_before: Vector2 = homing[id]["dir"]
	await _ticks(12)
	if homing.has(id):
		var to_target: Vector2 = _body(target).position - (homing[id]["position"] as Vector2)
		_check(absf((homing[id]["dir"] as Vector2).angle_to(to_target)) <= absf(dir_before.angle_to(to_target)) + 0.01 and to_target.length() < before, "The arrow turns toward its target and closes in")
	await _sync("w34b-p2-away")
	# A reflector: a level Graph 2 units up across the yard bounces arc 1 back up.
	await _draw_at("9-3/edit/0", 330.0, "2", KEY_Q)
	await _wait(func() -> bool: return _arc_bounces(arcs.get(1, PackedVector2Array())), "Arc 1 bounces off the drawn Graph (redrawn)")
	_body(2).position = Vector2(1000, 625) # Test: P2 well out of P1's way (Host authority).
	await _ticks(10)
	for attempt: int in range(6): # In reach of the first bomb (it may still be sliding).
		if int(stage.call("_reachable_box", _body(1))) >= 0:
			break
		await _walk_to((stage.call("_box_at", 0) as Vector2).x - 46.0)
		await _ticks(20)
	_hold(KEY_F, false) # A fresh press (no F left down from earlier steps).
	await _ticks(3)
	_hold(KEY_F, true)
	await _ticks(10)
	await _wait(func() -> bool: return int(_body(1).get("carry")) >= 0, "P1 holds a bomb")
	await _walk_to(190.0) # Left, away from the other bombs (walking pushes them).
	_hold(KEY_F, false) # Set down: no door takes it any more (T1-G).
	await _ticks(30)
	var boxes_now: Array = stage.get("boxes")
	_check(int(boxes_now[0]["carrier"]) == 0 and int(pads[1]["loaded"]) == 1 and int(pads[2]["loaded"]) == 2 and int(pads[3]["loaded"]) == 3, "T1-G: the floor bomb stays on the floor; launchers keep their own bombs")
	var angle_before: float = (pads[1]["dir"] as Vector2).angle()
	_check(bool(pads[1]["fixed"]) and is_equal_approx(angle_before, 0.0), "Launcher 1 is fixed level (no turning)")
	await _sync("w34b-loaded")
	var boxes: Array = stage.get("boxes")
	await _wait(func() -> bool: return boxes.any(func(box: Dictionary) -> bool: return int(box["carrier"]) == 4), "The Client's key fires the bomb", 10000)
	var flying: int = -1
	for index: int in range(boxes.size()):
		if int(boxes[index]["carrier"]) == 4:
			flying = index
	var fired: int = int(boxes[flying].get("own", 0))
	var ready_ticks: Array = stage.get("launch_ready")
	var wait_left: int = int(ready_ticks[fired - 1]) - transport.player_tick
	_check(fired > 0 and int(pads[fired]["loaded"]) < 0 and wait_left > 240 and wait_left <= 300, "T1-G: launcher %d fired its own bomb; next shot about 5 s later (%d ticks)" % [fired, wait_left])
	# T1-G2: the floor bomb parked in that launcher's mouth (test: frozen there) keeps its own bomb away.
	var floor_rigid: RigidBody2D = boxes[0]["rigid"]
	var floor_at: Vector2 = floor_rigid.position
	floor_rigid.freeze = true
	stage.call("_place_box", 0, stage.call("_launcher_mouth", fired), Vector2.ZERO)
	stage.call("_place_box", flying, (stage.get("boss") as Node2D).position, Vector2.ZERO) # Test shortcut: onto the boss.
	await _wait(func() -> bool: return int(transport.boss_state["hp"]) == BOSS.HP - 1, "A bomb hit costs the gatekeeper 1 HP")
	await _ticks(130) # Past its 90-tick way home.
	_check(int(boxes[flying]["carrier"]) == 3 and int(pads[fired]["loaded"]) < 0, "T1-G2: its bomb waits out of play while the mouth is taken")
	stage.call("_place_box", 0, floor_at, Vector2.ZERO)
	floor_rigid.freeze = false
	await _wait(func() -> bool: return int(pads[fired]["loaded"]) == flying, "T1-G: its bomb comes back and loads launcher %d again" % fired, 5000)
	_check(transport.player_tick < int((stage.get("launch_ready") as Array)[fired - 1]), "T1-G: back in, but still reloading until 5 s after the shot")
	# User feedback 2026-10-17: a thrown bomb hits too (test shortcut: a throw ends on the boss).
	await _wait(func() -> bool: return int(boxes[0]["carrier"]) == 0, "The floor bomb in play")
	boxes[0]["thrown"] = 60
	stage.call("_place_box", 0, (stage.get("boss") as Node2D).position, Vector2.ZERO)
	await _wait(func() -> bool: return int(transport.boss_state["hp"]) == BOSS.HP - 2, "A thrown bomb hitting the gatekeeper costs 1 HP too")
	# T3-F2 (user 2026-10-22): a downed player takes no bomb and still opens the
	# menu with Esc; both down = 9-3 starts over at once (no 9-2 choice).
	await _wait(func() -> bool: return int(boxes[0]["carrier"]) == 0, "The floor bomb back in play")
	var stand_at: Vector2 = _body(1).position
	transport.boss_state["downed"] = [1] # Test: P1 down, as after a hit.
	transport.commit_boss()
	await _ticks(2)
	_body(1).position = (stage.call("_box_at", 0) as Vector2) + Vector2(-40, 0) # Test: next to the floor bomb.
	_body(1).set("grab_prev", false)
	var reach: bool = int(stage.call("_reachable_box", _body(1))) == 0
	stage.call("carry_step", _body(1), true, 0.0)
	_check(reach and int(_body(1).get("carry")) < 0 and int(boxes[0]["carrier"]) == 0, "T3-F2: a downed player cannot pick up a bomb (in reach: %s)" % reach)
	_body(1).position = stand_at
	_tap_key(KEY_ESCAPE)
	await _ticks(2)
	_check((stage.get("menu") as Control).visible, "T3-F2: Esc opens the menu while downed")
	await _ticks(10)
	_check((stage.get("menu") as Control).visible, "T3-F2: the menu stays open while downed")
	_tap_key(KEY_ESCAPE)
	await _ticks(2)
	_check(not (stage.get("menu") as Control).visible, "T3-F2: Esc closes it again")
	var deaths_before: int = transport.adventure_deaths
	stage.set("_death_reason", "test") # Both down = this joint death (developer mode keeps stray hits out).
	stage.set("_death_pending", true)
	await _wait(func() -> bool: return transport.adventure_deaths > deaths_before and transport.boss_state.get("state") == "fight" and int(transport.boss_state["hp"]) == BOSS.HP and (transport.boss_state["downed"] as Array).is_empty(), "T3-F2: both down → 9-3 starts over at once (full HP, nobody down)")
	_check(stage.get("zone_id") == "9-3" and not (stage.get("boss_choice") as Control).visible and (stage.get("title_label") as Label).text.contains("다시 도전"), "T3-F2: no 9-2 choice, \"다시 도전\" shown")
	for attempt: int in range(BOSS.HP):
		if transport.boss_state.get("state") == "defeated":
			break
		stage.call("_damage_boss", transport.player_tick)
		transport.commit_boss()
		await _ticks(3)
	await _wait(func() -> bool: return transport.boss_state.get("state") == "defeated" and (stage.get("door_area") as Area2D).visible and (stage.get("homing") as Dictionary).is_empty(), "The gatekeeper falls: its arrows vanish, the exit opens")
	transport.set_dev_mode(false)
	await _sync("w34b-defeated")
	await _ticks(30)
	await _walk_into_door()


func _w34b_client() -> void:
	var stage: Control = _stage()
	await _sync("w34b-93")
	await _wait(func() -> bool: return not transport.homing_state.is_empty() and not (stage.get("homing") as Dictionary).is_empty(), "Client: the homing arrows arrive from the Host", 15000)
	await _walk_to(200.0) # Left of the bombs, out of P1's way (walking pushes them).
	await _sync("w34b-p2-away")
	await _sync("w34b-loaded")
	await _wait(func() -> bool: return transport.launch_state.size() >= 6 and (int(transport.launch_state[3]) == 1 or int(transport.launch_state[4]) == 1 or int(transport.launch_state[5]) == 1), "Client: a launcher shows loaded")
	_check((stage.get("_arc_paths") as Dictionary).size() == 3, "Client: the three dotted arcs")
	var key: int = 1
	for id: int in [1, 2, 3]:
		if int(transport.launch_state[2 + id]) == 1:
			key = id
	await _capture("w34b-boss")
	await _key([KEY_1, KEY_2, KEY_3][key - 1])
	await _sync("w34b-defeated")
	await _wait(func() -> bool: return (stage.get("door_area") as Area2D).visible, "Client: the exit is open")
	await _walk_into_door()


## T3-F7: cannon 1's dotted preview = the real path of `formula` at its angle.
func _preview_matches(formula: String) -> bool:
	var stage: Control = _stage()
	var line: Line2D = stage.get("_cannon_preview") as Line2D
	var want: PackedVector2Array = stage.call("cannon_path", {"fn": formula, "angle": float(transport.cannon_settings.get(1, {}).get("angle", 0.0))}, stage.call("cannon_muzzle", 1))
	return line != null and line.visible and want.size() > 1 and line.points == want


## The arc dips to a lowest point and climbs again (a bounce).
func _arc_bounces(arc: PackedVector2Array) -> bool:
	var lowest: int = 0
	for k: int in range(arc.size()):
		if arc[k].y > arc[lowest].y:
			lowest = k
	return arc.size() > 10 and lowest < arc.size() - 5 and arc[arc.size() - 1].y < arc[lowest].y - 20.0


func _launcher_at_hint(stage: Control) -> bool:
	var hint: Label = stage.get("lever_hint")
	return hint != null and hint.visible and hint.text.contains("Shift")
