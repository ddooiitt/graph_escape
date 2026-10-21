extends SceneTree
## Whole-map screenshots for the JXJI map document (S6, 2026-10-21).
## godot --path . -s res://tools/capture_maps.gd -- --cfg=<group>[;<ids>]
## Groups: puzzle, tutorial, multi_puzzle, adventure. PNGs go to res://.godot/maps/<group>/.
## Shows maps only: no progress or settings are saved.

const OUT: String = "res://.godot/maps/"
const STEPS: GDScript = preload("res://scripts/tutorial_steps.gd")
const SA_RULES: GDScript = preload("res://scripts/single_adventure_rules.gd")
const MA_RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const SA_PROGRESS: GDScript = preload("res://scripts/single_adventure_progress.gd")

var group: String = "puzzle"
var ids: PackedStringArray = PackedStringArray()


func _init() -> void:
	await process_frame
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--cfg="):
			var parts: PackedStringArray = arg.trim_prefix("--cfg=").split(";")
			group = parts[0]
			if parts.size() > 1 and not parts[1].is_empty():
				ids = parts[1].split(",")
	root.size = Vector2i(1900, 960)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT + group))
	match group:
		"puzzle":
			await _puzzle()
		"tutorial":
			await _tutorial()
		"multi_puzzle":
			await _multi_puzzle()
		"adventure":
			await _single_adventure()
		"multi_adventure":
			await _multi_adventure()
	quit(0)


func _frames(n: int) -> void:
	for i: int in n:
		await process_frame


func _save(name: String) -> void:
	await _frames(6)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OUT + group + "/" + name + ".png")
	print("PASS map ", group, "/", name)


func _editor_maps(scenes: Array[PackedScene], names: Array[String]) -> void:
	for index: int in range(names.size()):
		if not ids.is_empty() and not str(index + 1) in ids:
			continue
		var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
		var editor: Node = main.get_node("GraphEditor")
		if group == "tutorial":
			editor.set("stage_scenes", scenes)
		editor.set("initial_stage_index", index)
		root.add_child(main)
		current_scene = main
		(main.get_node("Player") as Node).set_physics_process(false)
		await _save(names[index])
		main.queue_free()
		await _frames(2)


func _puzzle() -> void:
	var names: Array[String] = []
	for i: int in 16:
		names.append("싱글퍼즐_%02d" % (i + 1))
	await _editor_maps([] as Array[PackedScene], names)


func _tutorial() -> void:
	var scenes: Array[PackedScene] = []
	var names: Array[String] = []
	for step: Dictionary in STEPS.STEPS:
		if step.has("scene") and bool(step["ready"]):
			scenes.append(load(String(step["scene"])) as PackedScene)
			names.append("튜토리얼_%02d" % scenes.size())
	await _editor_maps(scenes, names)


## Multi puzzle Stages alone (no Transport bound: EDIT view, nothing networked).
func _multi_puzzle() -> void:
	for stage: int in range(1, 7):
		if not ids.is_empty() and not str(stage) in ids:
			continue
		var page: Node = (load("res://scenes/coop_stage_%d.tscn" % stage) as PackedScene).instantiate()
		root.add_child(page)
		current_scene = page
		await _frames(2)
		# bind_transport normally sets the view bounds; set them here instead.
		var data: Resource = page.get("data")
		page.set("camera_bounds", (data.call("get_grid_bounds") as Rect2).grow(40.0))
		page.call("_layout_world")
		await _save("멀티퍼즐_%02d" % stage)
		page.queue_free()
		await _frames(2)


## Single adventure World 1: every zone of every stage in the whole-zone (edit) view.
## remember() only sets the stage to open (memory); nothing is written.
func _single_adventure() -> void:
	for stage_id: String in SA_RULES.world_stages(1):
		if not ids.is_empty() and not stage_id in ids:
			continue
		SA_PROGRESS.remember(0, stage_id)
		var page: Node = (load("res://scenes/single_adventure_stage.tscn") as PackedScene).instantiate()
		root.add_child(page)
		current_scene = page
		await _frames(4)
		for zone: int in range(SA_RULES.zone_count(stage_id)):
			page.call("load_zone", zone)
			await _frames(3)
			page.call("_set_overview", true)
			# Keep the backdrop and the world view (the first two children); hide the HUD.
			for index: int in range(2, page.get_child_count()):
				var hud: CanvasItem = page.get_child(index) as CanvasItem
				if hud != null:
					hud.hide()
			await _save("싱글모험_%s_구역%d" % [stage_id, zone + 1])
		page.queue_free()
		await _frames(2)


## Multi adventure Stages 1-9: each zone alone (no Transport), whole-zone view, HUD hidden.
func _multi_adventure() -> void:
	for stage: int in range(1, MA_RULES.STAGE_COUNT + 1):
		if not ids.is_empty() and not str(stage) in ids:
			continue
		for zone_id: String in MA_RULES.zone_ids(stage):
			var page: Node = (load("res://scenes/adventure_stage.tscn") as PackedScene).instantiate()
			page.set("zone_id", zone_id)
			root.add_child(page)
			current_scene = page
			await _frames(3)
			page.call("_set_overview", true)
			for index: int in range(2, page.get_child_count()):
				var hud: CanvasItem = page.get_child(index) as CanvasItem
				if hud != null:
					hud.hide()
			await _save("멀티모험_%s" % zone_id)
			page.queue_free()
			await _frames(2)
