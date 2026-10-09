extends RefCounted

# Save dependency for the UI integration test only; never used by shipping scenes.
static func mark_stage_cleared(index: int, coins: int, total: int, score: int) -> Error:
	return preload("res://scripts/stage_progress.gd").mark_stage_cleared(
		index, coins, total, score, "res://.godot/ui-progress-fixture.cfg"
	)


static func stars_for(cleared: bool, coins: int, coin_total: int, score: int) -> int:
	return preload("res://scripts/stage_progress.gd").stars_for(cleared, coins, coin_total, score)


static func star_text(stars: int) -> String:
	return preload("res://scripts/stage_progress.gd").star_text(stars)
