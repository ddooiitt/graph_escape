extends RefCounted
## Tutorial progress (T2, 2026-10-11): which practice steps were cleared, in its
## own file so the puzzle Stage records never change. Every step stays open.

const SAVE_PATH: String = "user://tutorial_progress.cfg"
const SECTION: String = "tutorial"

## Tests point this at a scratch file so real progress is never touched.
static var save_path: String = SAVE_PATH
## Step card to show when coming back from a practice step (session only).
static var last_step: int = -1


static func cleared_steps() -> PackedStringArray:
	var config: ConfigFile = ConfigFile.new()
	if config.load(save_path) != OK:
		return PackedStringArray()
	var stored: Variant = config.get_value(SECTION, "cleared", PackedStringArray())
	return stored if stored is PackedStringArray else PackedStringArray()


static func mark_cleared(step_id: String) -> Error:
	var cleared: PackedStringArray = cleared_steps()
	if step_id.is_empty() or cleared.has(step_id):
		return OK
	cleared.append(step_id)
	var config: ConfigFile = ConfigFile.new()
	config.load(save_path) # Keep any other keys; a missing file is fine.
	config.set_value(SECTION, "cleared", cleared)
	return config.save(save_path)


static func remember_step(index: int) -> void:
	last_step = index


static func use_save_path(path: String) -> void:
	save_path = path
