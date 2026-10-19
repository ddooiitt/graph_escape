extends SceneTree
## Harness check (2026-10-19): load every script, scene and resource under res://
## once, nothing is instantiated or run. A script that fails to compile, or a
## scene/resource that fails to load, is a failure. Run headless through
## tools/godot_test.ps1 -Test parse_all.

const EXTENSIONS: PackedStringArray = ["gd", "tscn", "tres", "gdshader", "res", "scn"]
const SKIP_DIRS: PackedStringArray = [".godot", ".git", ".claude", "build", "UI_Imageset"]

var failures: Array[String] = []
var checked: int = 0


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var paths: Array[String] = []
	_collect("res://", paths)
	for path: String in paths:
		_check(path)
	for failure: String in failures:
		printerr("PARSE_ALL FAIL " + failure)
	print("PARSE_ALL %s: %d files, %d failures" % ["PASSED" if failures.is_empty() else "FAILED", checked, failures.size()])
	quit(0 if failures.is_empty() else 1)


func _collect(dir_path: String, paths: Array[String]) -> void:
	if FileAccess.file_exists(dir_path.path_join(".gdignore")):
		return
	var dir: DirAccess = DirAccess.open(dir_path)
	if dir == null:
		failures.append("%s: cannot open folder" % dir_path)
		return
	for sub: String in dir.get_directories():
		if sub in SKIP_DIRS:
			continue
		_collect(dir_path.path_join(sub), paths)
	for file: String in dir.get_files():
		if file.get_extension() in EXTENSIONS:
			paths.append(dir_path.path_join(file))


func _check(path: String) -> void:
	checked += 1
	var resource: Resource = ResourceLoader.load(path, "", ResourceLoader.CACHE_MODE_REUSE)
	if resource == null:
		failures.append("%s: load returned null" % path)
		return
	var script: Script = resource as Script
	if script != null and not script.can_instantiate() and not script.is_abstract():
		failures.append("%s: script does not compile" % path)
		return
	var scene: PackedScene = resource as PackedScene
	if scene != null and not scene.can_instantiate():
		failures.append("%s: scene state is empty" % path)
