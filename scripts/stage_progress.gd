extends RefCounted

const STAGE_COUNT: int = 16
const SAVE_PATH: String = "user://stage_progress.cfg"
const SAVE_SECTION: String = "progress"

## Stage last entered this session; Stage select opens on it (user request 2026-10-10).
static var last_played_stage: int = -1


static func remember_played_stage(stage_index: int) -> void:
	last_played_stage = stage_index


static func load_progress(save_path: String = SAVE_PATH) -> Dictionary:
	var highest_unlocked_stage: int = 0
	var cleared_stages: PackedInt32Array = PackedInt32Array()
	var best_coins_by_stage: PackedInt32Array = _empty_records()
	var best_score_by_stage: PackedInt32Array = _empty_records()
	var coin_totals_by_stage: PackedInt32Array = _empty_records()
	var best_stars_by_stage: PackedInt32Array = _empty_records()
	var config: ConfigFile = ConfigFile.new()
	var load_error: Error = config.load(save_path)

	if load_error == OK:
		highest_unlocked_stage = clampi(
			int(config.get_value(SAVE_SECTION, "highest_unlocked_stage", 0)),
			0,
			STAGE_COUNT - 1
		)
		var stored_cleared: Variant = config.get_value(
			SAVE_SECTION,
			"cleared_stages",
			PackedInt32Array()
		)
		if stored_cleared is PackedInt32Array or stored_cleared is Array: # R5-1: a hand-edited or older Array save.
			for value: Variant in stored_cleared:
				if not (value is int or value is float):
					continue
				var stage_index: int = int(value)
				if stage_index >= 0 and stage_index < STAGE_COUNT and not cleared_stages.has(stage_index):
					cleared_stages.append(stage_index)
		# Unlock new content after a cleared former final stage without losing records.
		for cleared_index: int in cleared_stages:
			highest_unlocked_stage = maxi(highest_unlocked_stage, mini(cleared_index + 1, STAGE_COUNT - 1))
		best_coins_by_stage = _load_records(config.get_value(
			SAVE_SECTION, "best_coins_by_stage", PackedInt32Array()))
		best_score_by_stage = _load_records(config.get_value(
			SAVE_SECTION, "best_score_by_stage", PackedInt32Array()))
		coin_totals_by_stage = _load_records(config.get_value(
			SAVE_SECTION, "coin_totals_by_stage", PackedInt32Array()))
		best_stars_by_stage = _load_records(config.get_value(
			SAVE_SECTION, "best_stars_by_stage", PackedInt32Array()))
	elif load_error != ERR_FILE_NOT_FOUND:
		push_warning("Stage progress could not be loaded: %s" % error_string(load_error))

	return {
		"highest_unlocked_stage": highest_unlocked_stage,
		"cleared_stages": cleared_stages,
		"best_coins_by_stage": best_coins_by_stage,
		"best_score_by_stage": best_score_by_stage,
		"coin_totals_by_stage": coin_totals_by_stage,
		"best_stars_by_stage": best_stars_by_stage,
	}


static func mark_stage_cleared(
	stage_index: int,
	coin_count: int = -1,
	coin_total: int = -1,
	score: int = -1,
	save_path: String = SAVE_PATH,
	stars: int = -1
) -> Error:
	if stage_index < 0 or stage_index >= STAGE_COUNT:
		return ERR_INVALID_PARAMETER

	_keep_broken_save(save_path)
	var progress: Dictionary = load_progress(save_path)
	var highest_unlocked_stage: int = int(progress["highest_unlocked_stage"])
	var cleared_stages: PackedInt32Array = progress["cleared_stages"] as PackedInt32Array
	var best_coins_by_stage: PackedInt32Array = progress["best_coins_by_stage"] as PackedInt32Array
	var best_score_by_stage: PackedInt32Array = progress["best_score_by_stage"] as PackedInt32Array
	var coin_totals_by_stage: PackedInt32Array = progress["coin_totals_by_stage"] as PackedInt32Array
	var best_stars_by_stage: PackedInt32Array = progress["best_stars_by_stage"] as PackedInt32Array
	if stars >= 0:
		# Older saves have no star record: keep what their records already earned.
		var earned: int = best_stars(progress, stage_index, maxi(coin_total, 0))
		best_stars_by_stage[stage_index] = maxi(earned, clampi(stars, 0, 3))

	if not cleared_stages.has(stage_index):
		cleared_stages.append(stage_index)
		cleared_stages.sort()

	if stage_index + 1 < STAGE_COUNT:
		highest_unlocked_stage = maxi(highest_unlocked_stage, stage_index + 1)
	if coin_count >= 0:
		best_coins_by_stage[stage_index] = maxi(best_coins_by_stage[stage_index], coin_count)
	if score >= 0:
		best_score_by_stage[stage_index] = maxi(best_score_by_stage[stage_index], score)
	if coin_total >= 0:
		coin_totals_by_stage[stage_index] = maxi(coin_totals_by_stage[stage_index], coin_total)

	var config: ConfigFile = ConfigFile.new()
	config.set_value(SAVE_SECTION, "highest_unlocked_stage", highest_unlocked_stage)
	config.set_value(SAVE_SECTION, "cleared_stages", cleared_stages)
	config.set_value(SAVE_SECTION, "best_coins_by_stage", best_coins_by_stage)
	config.set_value(SAVE_SECTION, "best_score_by_stage", best_score_by_stage)
	config.set_value(SAVE_SECTION, "coin_totals_by_stage", coin_totals_by_stage)
	config.set_value(SAVE_SECTION, "best_stars_by_stage", best_stars_by_stage)
	return config.save(save_path)


## R5-1: a save that exists but cannot be read is copied to "<file>.broken-<time>"
## before this clear writes a fresh one over it, so the old records are not lost.
static func _keep_broken_save(save_path: String) -> void:
	if not FileAccess.file_exists(save_path):
		return
	var config: ConfigFile = ConfigFile.new()
	if config.load(save_path) == OK:
		return
	var from: String = ProjectSettings.globalize_path(save_path)
	var copy_error: Error = DirAccess.copy_absolute(from, "%s.broken-%d" % [from, int(Time.get_unix_time_from_system())]) # An earlier copy stays.
	if copy_error != OK:
		push_warning("Broken stage progress could not be kept: %s" % error_string(copy_error))


## Stars (B9d): 1 Clear, 2 all Coins, 3 all Coins with the recommended Graph
## count (= score 100). Derived from the saved records, so the save format is unchanged.
static func stars_for(cleared: bool, coins: int, coin_total: int, score: int) -> int:
	if not cleared:
		return 0
	var all_coins: bool = coins >= coin_total
	return 1 + int(all_coins) + int(all_coins and score >= 100)


## Clear from the puzzle editor: records plus the stars this clear earned.
static func record_clear(stage_index: int, coin_count: int, coin_total: int, score: int, stars: int) -> Error:
	return mark_stage_cleared(stage_index, coin_count, coin_total, score, SAVE_PATH, stars)


## Best stars of a Stage: the saved star record (B9f, hint 3 caps a clear at 2),
## or, for saves made before it, the stars derived from the coin/score records.
static func best_stars(progress: Dictionary, stage_index: int, coin_total: int) -> int:
	var cleared: bool = (progress["cleared_stages"] as PackedInt32Array).has(stage_index)
	var saved: PackedInt32Array = progress.get("best_stars_by_stage", PackedInt32Array()) as PackedInt32Array
	if cleared and stage_index < saved.size() and saved[stage_index] > 0:
		return saved[stage_index]
	return stars_for(cleared, (progress["best_coins_by_stage"] as PackedInt32Array)[stage_index], coin_total,
		(progress["best_score_by_stage"] as PackedInt32Array)[stage_index])


static func star_text(stars: int) -> String:
	return "★".repeat(clampi(stars, 0, 3)) + "☆".repeat(3 - clampi(stars, 0, 3))


static func _empty_records() -> PackedInt32Array:
	var records: PackedInt32Array = PackedInt32Array()
	records.resize(STAGE_COUNT)
	records.fill(0)
	return records


static func _load_records(stored: Variant) -> PackedInt32Array:
	var records: PackedInt32Array = _empty_records()
	if stored is PackedInt32Array:
		var packed: PackedInt32Array = stored as PackedInt32Array
		for index: int in range(mini(packed.size(), STAGE_COUNT)):
			records[index] = maxi(0, packed[index])
	elif stored is Array:
		var values: Array = stored as Array
		for index: int in range(mini(values.size(), STAGE_COUNT)):
			records[index] = maxi(0, int(values[index]))
	return records
