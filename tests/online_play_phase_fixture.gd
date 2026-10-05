extends "res://tests/online_stage_load_fixture.gd"

var play_behavior: String = "normal"

func _prepare_play(session: String, attempt: int, token: int, snapshot: int, revisions: Array[int]) -> void:
	while play_behavior == "hold" and transport.phase == "play_preparing" and transport.transition_id == token:
		await get_tree().process_frame
	if transport.session_id != session or transport.load_id != attempt or transport.transition_id != token or transport.phase != "play_preparing":
		return
	if play_behavior == "fail":
		transport.report_play_prepared(session, attempt, token, snapshot, revisions, false)
		return
	await super._prepare_play(session, attempt, token, snapshot, revisions)
