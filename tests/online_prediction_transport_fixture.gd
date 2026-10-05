extends "res://scripts/online_transport.gd"

# Test-only delivery scheduler. No OS/ENet settings or production clock changes.
var latency_ms: int = 0
var jitter: bool = false
var reorder: bool = false
var duplicate_jump: bool = false
var delayed: Array[Dictionary] = []
var _input_due: int = 0
var stale_snapshot_count: int = 0
var jump_packets: int = 0
var host_jump_steps: int = 0
var expiry_steps: int = 0

func configure() -> void:
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--rtt="):
			latency_ms = int(argument.trim_prefix("--rtt=")) / 2
	jitter = "--jitter" in OS.get_cmdline_user_args()
	reorder = "--reorder" in OS.get_cmdline_user_args()
	duplicate_jump = "--duplicate-jump" in OS.get_cmdline_user_args()
	print("SIMULATED LATENCY RTT=%dms jitter=%s reorder=%s" % [latency_ms * 2, jitter, reorder])

func _send_mp(data: Dictionary, mode: MultiplayerPeer.TransferMode = MultiplayerPeer.TRANSFER_MODE_RELIABLE, channel: int = 0) -> void:
	if data.get("kind") not in ["player_input", "players"]:
		super._send_mp(data, mode, channel)
		return
	var delay: int = latency_ms
	if data["kind"] == "players":
		if jitter:
			delay += [0, 20, -15, 35][int(data["tick"]) % 4]
		if reorder and int(data["tick"]) % 9 == 0:
			delay += 125
	var due: int = Time.get_ticks_msec() + maxi(0, delay)
	if data["kind"] == "player_input":
		# Reliable input delivery keeps order, including retransmitted jump edges.
		due = maxi(due, _input_due)
		_input_due = due
		if data["jump"]:
			jump_packets += 1
	delayed.append({"due": due, "session": session_id, "data": data.duplicate(true), "mode": mode, "channel": channel})
	if duplicate_jump and data["kind"] == "player_input" and data["jump"]:
		delayed.append({"due": due + 90, "session": session_id, "data": data.duplicate(true), "mode": mode, "channel": channel})

func _process(delta: float) -> void:
	super._process(delta)
	for index: int in range(delayed.size() - 1, -1, -1):
		if delayed[index]["session"] != session_id or delayed[index]["data"]["load"] != load_id or delayed[index]["data"]["transition"] != transition_id or phase != "play":
			delayed.remove_at(index)
	# Pop earliest due first, stable for equal timestamps (ordered inputs).
	while not delayed.is_empty():
		var next: int = 0
		for index: int in range(1, delayed.size()):
			if int(delayed[index]["due"]) < int(delayed[next]["due"]):
				next = index
		if int(delayed[next]["due"]) > Time.get_ticks_msec():
			break
		var packet: Dictionary = delayed.pop_at(next)
		super._send_mp(packet["data"], packet["mode"], packet["channel"])

func _receive_players(id: int, data: Dictionary) -> void:
	if role == "client" and data.get("kind") == "players" and int(data.get("tick", 0)) <= player_tick:
		stale_snapshot_count += 1
	super._receive_players(id, data)

func take_client_input() -> Dictionary:
	var intent: Dictionary = super.take_client_input()
	if intent["jump"]:
		host_jump_steps += 1
	if Time.get_ticks_msec() - _input_received_ms > 250:
		expiry_steps += 1
	return intent

func _reset_players() -> void:
	super._reset_players()
	delayed.clear()
	_input_due = 0
