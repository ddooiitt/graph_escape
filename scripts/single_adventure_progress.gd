extends RefCounted
## Single Adventure progress (SA0): cleared stages in its own file. Saved only
## when a stage is cleared; flag progress inside a stage is never saved
## (user decision 2026-10-13). Developer mode is session only.

const SAVE_PATH: String = "user://single_adventure_progress.cfg"
const SECTION: String = "single_adventure"

## Tests point this at a scratch file so real progress is never touched.
static var save_path: String = SAVE_PATH
static var dev_mode: bool = false
## Selection to show when coming back to the select screen (session only).
static var last_world: int = 1
static var last_stage: String = ""


static func cleared_stages() -> PackedStringArray:
	var config: ConfigFile = ConfigFile.new()
	if config.load(save_path) != OK:
		return PackedStringArray()
	var stored: Variant = config.get_value(SECTION, "cleared", PackedStringArray())
	return stored if stored is PackedStringArray else PackedStringArray()


static func mark_cleared(stage_id: String) -> Error:
	var cleared: PackedStringArray = cleared_stages()
	if stage_id.is_empty() or cleared.has(stage_id):
		return OK
	cleared.append(stage_id)
	var config: ConfigFile = ConfigFile.new()
	config.load(save_path) # Keep any other keys; a missing file is fine.
	config.set_value(SECTION, "cleared", cleared)
	return config.save(save_path)


static func use_save_path(path: String) -> void:
	save_path = path


static func set_dev_mode(on: bool) -> void:
	dev_mode = on


static func remember(world_id: int, stage_id: String) -> void:
	if world_id > 0:
		last_world = world_id
	last_stage = stage_id
