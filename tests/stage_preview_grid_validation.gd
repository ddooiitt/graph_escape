extends SceneTree

var failures: Array[String] = []
var render: bool = false
var baseline: bool = false

func _init() -> void:
	render = OS.get_cmdline_user_args().has("--render")
	baseline = OS.get_cmdline_user_args().has("--baseline")
	_run.call_deferred()

func _check(value: bool, label: String) -> void:
	if not value: failures.append(label)

func _run() -> void:
	root.size = Vector2i(1280,720)
	var menu: Control = preload("res://scenes/stage_select.tscn").instantiate() as Control
	root.add_child(menu)
	current_scene = menu
	await process_frame
	await process_frame
	var fixture: Dictionary = preload("res://scripts/stage_progress.gd").load_progress("res://.godot/preview-missing.cfg")
	menu.call("_apply_progress_ui",fixture)
	var preview: Control = menu.get("map_preview") as Control
	var old_shapes: Dictionary = {}
	for number: int in range(1,17):
		(menu.get("stage_buttons") as Array[Button])[number-1].pressed.emit()
		await process_frame
		_check(int(menu.get("selected_stage_index"))==number-1,"Card selection %d"%number)
		var data: StageData = preview.get("data") as StageData
		var bounds: Rect2 = preview.get("bounds") as Rect2
		var shapes: Array = preview.get("shapes") as Array
		old_shapes[str(number)] = var_to_str(shapes)
		var scale_factor: float = minf((preview.size.x-20)/bounds.size.x,(preview.size.y-20)/bounds.size.y)
		var offset: Vector2 = (preview.size-bounds.size*scale_factor)*0.5
		var rect: Rect2 = Rect2(offset,bounds.size*scale_factor)
		_check(menu.get_global_rect().encloses(preview.get_global_rect()),"1280 Preview fits Stage %d"%number)
		if not baseline:
			var origin: Vector2 = offset+(data.graph_origin-bounds.position)*scale_factor
			var lines: PackedVector2Array = preview.call("_preview_grid_lines",rect,origin) as PackedVector2Array
			var previous_x: float = -INF
			var previous_y: float = -INF
			var columns: int = 0
			var rows: int = 0
			for index: int in range(0,lines.size(),2):
				var from: Vector2 = lines[index]
				var to: Vector2 = lines[index+1]
				_check(rect.grow(0.01).has_point(from) and rect.grow(0.01).has_point(to),"Grid clipped Stage %d"%number)
				if is_equal_approx(from.x,to.x):
					_check(is_equal_approx(from.y,rect.position.y) and is_equal_approx(to.y,rect.end.y),"Full height grid")
					if columns>0: _check(is_equal_approx(from.x-previous_x,16),"Square column spacing")
					previous_x=from.x
					columns+=1
				else:
					_check(is_equal_approx(from.x,rect.position.x) and is_equal_approx(to.x,rect.end.x),"Full width grid")
					if rows>0: _check(is_equal_approx(from.y-previous_y,16),"Square row spacing")
					previous_y=from.y
					rows+=1
			_check(columns<=ceili(rect.size.x/16)+1 and rows<=ceili(rect.size.y/16)+1,"Bounded grid count")
			print("GRID Stage ",number," bounds=",bounds," preview=",preview.size," spacing=16 columns=",columns," rows=",rows)
		else:
			print("BASELINE Stage ",number," origin=",data.graph_origin," ppu=",data.pixels_per_unit," bounds=",bounds," unit_spacing=",data.pixels_per_unit*scale_factor)
		var coins: int = 0
		var orbit_paths: int = 0
		var blink_points: int = 0
		for shape: Dictionary in shapes:
			if shape["kind"]=="coin": coins+=1
			if shape["kind"]=="orbit_path": orbit_paths+=1
			if shape["kind"]=="blink_point":
				_check(shape["label"]==String.chr(65+blink_points),"Blink A/B/C order")
				blink_points+=1
		var stage: EscapeStage=(load("res://stages/stage_%d.tscn"%number) as PackedScene).instantiate() as EscapeStage
		_check(coins==stage.get_node("Coins").get_child_count(),"All Coin markers")
		if number>=15: _check(orbit_paths==3,"Orbit complete guide")
		if number==16: _check(blink_points==3,"Blink all points")
		_check(not stage.is_inside_tree(),"Detached Stage")
		stage.free()
		if render:
			await RenderingServer.frame_post_draw
			var screenshot: Image=root.get_texture().get_image()
			_check(screenshot.get_size()==Vector2i(1280,720),"Screenshot physical resolution")
			_check(screenshot.save_png("res://.godot/preview-%s-%02d.png"%["before" if baseline else "after",number])==OK,"Screenshot save")
	if baseline:
		var file: FileAccess=FileAccess.open("res://.godot/preview-shapes-before.json",FileAccess.WRITE)
		file.store_string(JSON.stringify(old_shapes))
		file.close()
	else:
		if OS.get_cmdline_user_args().has("--compare-baseline"):
			var before: Dictionary=JSON.parse_string(FileAccess.get_file_as_string("res://.godot/preview-shapes-before.json")) as Dictionary
			_check(before==old_shapes,"All entity positions/extents/Orbit points/Blink labels identical to baseline")
		# A much smaller thumbnail and changed origin/range still use square screen spacing.
		var lines: PackedVector2Array=preview.call("_preview_grid_lines",Rect2(10,10,80,40),Vector2(-123,987)) as PackedVector2Array
		_check(lines.size()<=20,"Tiny preview line count")
	menu.free()
	if failures.is_empty():
		print("STAGE 1~16 PREVIEW GRID VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures:push_error(failure)
		quit(1)
