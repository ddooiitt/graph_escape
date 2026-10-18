extends RefCounted
## Host-side Adventure unlock progress (test policy: the Host's file decides).
## Separate file/section so it never touches the SP puzzle progress.

const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const SAVE_PATH: String = "user://adventure_progress.cfg"
const SAVE_SECTION: String = "adventure"

## Highest unlocked Stage (1-based). Stage 1 is always open.
static func load_unlocked(save_path: String = SAVE_PATH) -> int:
	var config: ConfigFile = ConfigFile.new()
	if config.load(save_path) != OK:
		return 1
	return clampi(int(config.get_value(SAVE_SECTION, "highest_unlocked_stage", 1)), 1, RULES.STAGE_COUNT + 1) # STAGE_COUNT + 1 = the last Stage cleared too (user report 2026-10-18).

## Clearing a Stage opens the next one; returns the stored value.
static func record_clear(stage: int, save_path: String = SAVE_PATH) -> int:
	var unlocked: int = load_unlocked(save_path)
	if not RULES.valid_stage(stage):
		return unlocked
	unlocked = maxi(unlocked, mini(stage + 1, RULES.STAGE_COUNT + 1))
	var config: ConfigFile = ConfigFile.new()
	config.load(save_path) # Keep any other keys; a missing file starts empty.
	config.set_value(SAVE_SECTION, "highest_unlocked_stage", unlocked)
	config.save(save_path)
	return unlocked
