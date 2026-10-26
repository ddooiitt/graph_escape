extends SceneTree
## T5-M8 thesis measurement (2026-10-27): Stage and zone counts read from the game's
## own lists (what the menus open), not from files on disk. Game code is not changed.
## godot_test.ps1 -Test tests/measure/m8_content_counts.gd -Full

const STEPS: GDScript = preload("res://scripts/tutorial_steps.gd")
const SA_RULES: GDScript = preload("res://scripts/single_adventure_rules.gd")
const MA_RULES: GDScript = preload("res://scripts/adventure_rules.gd")


func _init() -> void:
	_run.call_deferred()


func _run() -> void:
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var puzzle: Array = main.get_node("GraphEditor").get("stage_scenes")
	print("M8 COUNT | 싱글 퍼즐 스테이지 | ", puzzle.size())
	main.free()
	var tutorial: int = 0
	for step: Dictionary in STEPS.STEPS:
		if step.has("scene") and bool(step.get("ready", false)):
			tutorial += 1
	print("M8 COUNT | 튜토리얼 단계(전체 / 맵 있는 단계) | ", STEPS.STEPS.size(), " / ", tutorial)
	var sa_stages: int = 0
	var sa_zones: int = 0
	for world: Dictionary in SA_RULES.WORLDS:
		for stage_id: String in SA_RULES.world_stages(int(world["id"])):
			sa_stages += 1
			sa_zones += SA_RULES.zone_count(stage_id)
	print("M8 COUNT | 싱글 모험 스테이지 / 구역 | ", sa_stages, " / ", sa_zones)
	var ma_zones: int = 0
	var bosses: int = 0
	for stage: int in range(1, MA_RULES.STAGE_COUNT + 1):
		ma_zones += MA_RULES.zone_count(stage)
		bosses += int(MA_RULES.is_boss_stage(stage))
	print("M8 COUNT | 멀티 모험 월드 / 스테이지 / 구역 / 보스 스테이지 | ", MA_RULES.WORLD_COUNT, " / ", MA_RULES.STAGE_COUNT, " / ", ma_zones, " / ", bosses)
	var coop: int = 0
	while ResourceLoader.exists("res://scenes/coop_stage_%d.tscn" % (coop + 1)):
		coop += 1
	print("M8 COUNT | 멀티 퍼즐 스테이지 | ", coop)
	print("M8 COUNT DONE")
	quit(0)
