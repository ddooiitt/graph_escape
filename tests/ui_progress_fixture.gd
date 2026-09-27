extends RefCounted

# Save dependency for the UI integration test only; never used by shipping scenes.
static func mark_stage_cleared(index: int, coins: int, total: int, score: int) -> Error:
	return preload("res://scripts/stage_progress.gd").mark_stage_cleared(
		index, coins, total, score, "res://.godot/ui-progress-fixture.cfg"
	)
