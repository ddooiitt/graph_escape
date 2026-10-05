extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _fit(node: Node, bounds: Rect2) -> void:
	if node is Control and (node as Control).is_visible_in_tree():
		var control: Control = node as Control
		if control is Button or control is LineEdit or control is PanelContainer:
			_check(bounds.encloses(control.get_global_rect()), "%s fits %s: %s" % [control.get_path(), root.size, control.get_global_rect()])
	for child: Node in node.get_children():
		_fit(child, bounds)

func _capture(name: String) -> void:
	for index: int in range(4):
		await process_frame
	if "--render" in OS.get_cmdline_user_args():
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("res://.godot/warm-ui/%s-%dx%d.png" % [name, root.size.x, root.size.y])

func _run() -> void:
	root.content_scale_size = Vector2i.ZERO # Also test a genuinely narrow logical canvas.
	DirAccess.make_dir_recursive_absolute("res://.godot/warm-ui")
	for dimensions: Vector2i in [Vector2i(1280, 720), Vector2i(1900, 960)]:
		root.size = dimensions
		for scene_path: String in ["home", "online_transport"]:
			var scene: Control = load("res://scenes/" + scene_path + ".tscn").instantiate() as Control
			root.add_child(scene)
			await _capture(scene_path)
			_fit(scene, scene.get_global_rect())
			if scene_path == "online_transport":
				var transport: Node = scene.get_node("Transport")
				_check(transport.host_session("한글이름열두글자확인중") == OK, "Host Room action still creates a session")
				await _capture("hosting")
				_fit(scene, scene.get_global_rect())
				transport.close_session()
				await process_frame
				scene.call("_select_mode", "join")
				_check((scene.get("join_button") as Button).visible and not (scene.get("host_button") as Button).visible, "Join tab presents Join Room")
				await _capture("join")
				(scene.get("lobby_panel") as Control).hide()
				var select: Control = scene.get("stage_select_screen") as Control
				select.show()
				select.call("refresh", true, 1, true, 0)
				await _capture("stage-select")
				_check((select.get("cards") as Array).size() == 1, "One actual multiplayer Stage card")
				_fit(select, scene.get_global_rect())
			root.remove_child(scene)
			scene.free()
			await process_frame
	for failure: String in failures:
		push_error(failure)
	print("WARM UI VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED"))
	quit(0 if failures.is_empty() else 1)
