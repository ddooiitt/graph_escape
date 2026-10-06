extends "res://tests/online_player_physics_validation.gd"

const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
var stage_identity: int
var world_identity: int

func _palette_checks(editing: bool) -> void:
	var stage: Control = _stage()
	var view: Control = stage.get_node("WorldView") as Control
	_check(stage.get_instance_id() == stage_identity and (stage.get("world") as Node).get_instance_id() == world_identity, "Same Stage/World instance through presentation and resize")
	_check((stage.get("world") as Node2D).transform == Transform2D.IDENTITY, "World transform unchanged")
	_check((stage.get_node("WorldBackground") as ColorRect).color == PALETTE.WORLD, "Ivory World background")
	_check((stage.get("header") as Control).visible == editing and (stage.get("ready_label") as Control).visible == editing, "PLAY hides complete network header and debug status")
	_check((stage.get("editor_panel") as Control).visible == editing, "Editor shown only in EDIT")
	_check((stage.get_node("WorldView/Viewport/World/CoordinateGrid") as Node2D).visible == editing, "Grid/axes/coordinates hidden together in PLAY")
	for action: Button in stage.get("actions"):
		_check(action.is_visible_in_tree() == editing, "Lobby/Ping/disconnect retained in EDIT, absent in PLAY")
	for slot: int in [1, 2]:
		var graph: GraphPlatform = stage.get("confirmed_graphs")[slot]
		_check(graph.graph_color == PALETTE.owner_color(slot) and graph.graph_line.default_color == PALETTE.owner_color(slot), "Confirmed Graph opaque color follows owner, not area")
		_check(graph.global_position == Vector2(120, 560) and graph.scale == Vector2.ONE and graph.domain_min == (14.0 if slot == 1 else 0.0) and graph.domain_max == (28.0 if slot == 1 else 14.0), "Cross-owner World transform and domains invariant")
		_check(graph.collision_active == not editing, "Presentation preserves real phase collision")
		if not editing:
			_check((_body(slot).get("visual") as Polygon2D).color == graph.graph_color, "Player and owned Graph share color on both peers")
	if editing:
		_check(view.position.y == 92.0 and view.position.x >= 24.0 and view.get_global_rect().end.y <= (stage.get("editor_panel") as Control).global_position.y, "EDIT Preview does not overlap formula workspace")
		_check(absf(view.size.x / view.size.y - 700.0 / 500.0) < 0.01 and is_equal_approx((stage.get("camera") as Camera2D).zoom.x, (stage.get("camera") as Camera2D).zoom.y), "EDIT Preview keeps 700x500 aspect with uniform zoom (no slope distortion)")
		_check((stage.get("edit_status_panel") as Control).get_global_rect().position.x >= view.get_global_rect().end.x and screen.get_global_rect().encloses((stage.get("edit_status_panel") as Control).get_global_rect()), "EDIT status cards beside Preview inside window")
		_check(screen.get_global_rect().encloses((stage.get("editor_panel") as Control).get_global_rect()), "EDIT panel and input fit window")
		var camera: Camera2D = stage.get("camera") as Camera2D
		var visible_world: Vector2 = view.size / camera.zoom
		var left_world: float = camera.position.x - visible_world.x * 0.5
		var right_world: float = camera.position.x + visible_world.x * 0.5
		_check(absf(left_world - (820.0 if transport.local_slot() == 1 else 120.0)) < 0.1 and absf(right_world - (1520.0 if transport.local_slot() == 1 else 820.0)) < 0.1, "EDIT shows exactly owned x14..28 / x0..14, no outside grid")
		_check(visible_world.is_equal_approx(Vector2(700, 500)), "EDIT fills pane with original authored range")
		var status_labels: Dictionary = stage.get("edit_status_labels")
		_check((status_labels[1] as Label).text.contains("VisualHost") and (status_labels[2] as Label).text.contains("VisualGuest"), "Small status panel shows real names")
		var preview: GraphPlatform = stage.get("preview")
		var expected_draft: Color = PALETTE.owner_color(transport.local_slot())
		expected_draft.a = PALETTE.PREVIEW_ALPHA
		_check(preview.visible and preview.graph_color == PALETTE.owner_color(transport.local_slot()) and preview.graph_line.default_color == expected_draft and preview.modulate.a == 1.0, "Local Preview same ownership color with explicit 0.5 alpha, no double dimming")
	else:
		_check(view.position == Vector2.ZERO and view.size.is_equal_approx(stage.size), "PLAY World fills complete available window, no panel margins")
		_check(not (stage.get("preview") as GraphPlatform).visible and not (stage.get("edit_status_panel") as Control).visible, "No draft or formula reference in PLAY")
		_check(stage.get("spawn_positions")[1] == Vector2(470, 355) and stage.get("spawn_positions")[2] == Vector2(1170, 355), "Camera resize never changes Spawn")
		_check(stage.get("camera_target_slot") == transport.local_slot() and (stage.get("camera") as Camera2D).position.distance_to(_body(transport.local_slot()).position) < 8, "Local follow Camera retains World/body transforms")
		var expected_zoom: float = minf(stage.size.x / 700.0, stage.size.y / 500.0)
		_check((stage.get("camera") as Camera2D).zoom.is_equal_approx(Vector2.ONE * expected_zoom), "Fit entire original area height with canvas-only zoom")

func _render_sizes(editing: bool) -> void:
	root.content_scale_size = Vector2i.ZERO # Test native logical layouts at both sizes.
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(1900, 960)]:
		root.size = dimensions
		for frame: int in range(5):
			await process_frame
		_palette_checks(editing)
		if "--render" in OS.get_cmdline_user_args():
			await RenderingServer.frame_post_draw
			var picture: Image = root.get_texture().get_image()
			_check(picture.get_size() == dimensions, "Rendered image has requested window resolution")
			picture.save_png("res://.godot/mp8b15/%s-%s-%dx%d.png" % ["edit" if editing else "play", transport.role, dimensions.x, dimensions.y])
		print("PRESENTATION %s %s %s world=%s zoom=%s" % [transport.role, "EDIT" if editing else "PLAY", dimensions, (_stage().get_node("WorldView") as Control).get_rect(), (_stage().get("camera") as Camera2D).zoom])
	root.size = Vector2i(1280, 720)
	await process_frame

func _presentation_edit() -> void:
	await _flat_edit()
	stage_identity = _stage().get_instance_id()
	world_identity = (_stage().get("world") as Node).get_instance_id()
	_type_formula("3") # Local draft only, both confirmed Graphs remain y=2/READY.
	await process_frame
	await process_frame
	await _render_sizes(true)
	_check(_state(transport.local_slot())["ready"] and _state(transport.local_slot())["formula"] == "2", "Draft/render changes preserve confirmed revision and READY")
	_type_formula("2")
	await process_frame

func _host() -> void:
	transport.host_session("VisualHost")
	await _presentation_edit()
	await _wait(func() -> bool: return _marked("visual-client-edit"), "Both EDIT renders completed")
	_click_play()
	await _wait(func() -> bool: return transport.phase == "play" and _stage().get("players").size() == 2, "Shared PLAY after unchanged barrier")
	_play_checks()
	await _wait(func() -> bool: return _grounded(1) and _grounded(2), "Both real Graph landings")
	await _render_sizes(false)
	_mark("visual-host-play")
	await _wait(func() -> bool: return _marked("visual-client-play"), "Both PLAY renders completed")
	_mark("visual-cross")
	_hold(KEY_D, true)
	await _ticks(105)
	_hold(KEY_D, false)
	await _wait(func() -> bool: return _marked("visual-client-crossed"), "Client crosses center with Host intent physics")
	_check(_body(1).position.x > 820 and _body(2).position.x < 820 and _grounded(1) and _grounded(2), "Both Players can meet/cross x14 with real segments and no boundary wall")
	print("CENTER CROSS Host authoritative P1=%s P2=%s" % [_body(1).position, _body(2).position])
	_mark("visual-cross-checked")
	await _wait(func() -> bool: return transport.remote_id == 0 and transport.phase == "lobby", "Hidden network controls do not remove disconnect cleanup")
	_check(screen.get("coop_stage") == null and transport.player_states.is_empty(), "PLAY presentation safely removed on disconnect")
	transport.close_session()
	print("MP8B1.5 PRESENTATION " + ("PASSED" if failures.is_empty() else "FAILED"))

func _client() -> void:
	transport.join_session("127.0.0.1", "VisualGuest")
	await _presentation_edit()
	_mark("visual-client-edit")
	await _wait(func() -> bool: return transport.phase == "play" and transport.player_states.size() == 2 and _stage().get("players").size() == 2, "Client same PLAY and authoritative bodies")
	_play_checks()
	await _wait(func() -> bool: return _grounded(1) and _grounded(2), "Replicated real Graph landings")
	await _render_sizes(false)
	_mark("visual-client-play")
	await _wait(func() -> bool: return _marked("visual-cross"), "Host begins center crossing")
	_hold(KEY_A, true)
	await _ticks(105)
	_hold(KEY_A, false)
	await _ticks(5)
	_mark("visual-client-crossed")
	await _wait(func() -> bool: return _marked("visual-cross-checked"), "Host confirms no center wall")
	_snapshot_checks()
	transport.close_session()
	await _wait(func() -> bool: return transport.role == "idle" and screen.get("coop_stage") == null, "Client normal cleanup from PLAY")
	print("MP8B1.5 PRESENTATION " + ("PASSED" if failures.is_empty() else "FAILED"))
