extends "res://scripts/online_transport_screen.gd"

var load_behavior: String = "normal"

func _load_coop_stage(session: String, attempt: int, token: int) -> void:
	while load_behavior == "hold" and transport.phase == "stage_loading" and transport.load_id == attempt:
		await get_tree().process_frame
	if transport.phase != "stage_loading" or transport.load_id != attempt or transport.session_id != session:
		return
	if load_behavior == "fail":
		transport.report_stage_loaded(session, attempt, token, false)
		return
	await super._load_coop_stage(session, attempt, token)
