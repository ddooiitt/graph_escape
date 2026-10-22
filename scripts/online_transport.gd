extends Node

signal changed
signal message(text: String)
signal pong_received(peer_id: int, sequence: int, elapsed_ms: int)
signal stage_enter_requested(stage: int)
signal graphs_changed
signal players_changed
signal objectives_changed
signal respawns_changed
signal edit_requests_changed
signal world_changed
signal attempt_reset
signal adventure_edit_changed
signal adventure_zone_changed
signal arrow_blocked(id: int)
signal adventure_cannons_changed
signal adventure_boss_changed
signal adventure_restart_requested # T3-A1: Backspace, both back to the last flag (Host acts).
signal boss_fire_requested(slot: int, cannon: int)
signal adventure_devices_changed
var edit_requests: Dictionary[int, bool] = {1: false, 2: false}
var _edit_sequences: Dictionary[int, int] = {1: 0, 2: 0}
var _edit_sequence: int = 0
var _edit_desired: bool = false
var _edit_revision: int = 0
var respawn_generations: Dictionary[int, int] = {1: 0, 2: 0}
var respawn_states: Dictionary[int, Dictionary] = {}
# Objects of the loaded Stage Scene, registered identically by both peers.
var stage_coin_ids: Array[String] = []
# Multiplayer puzzle (MPZ-0): coin id -> the only slot that collects it, and the
# Stage's Graph limits (max Graphs per player, grid x range).
var stage_coin_owners: Dictionary[String, int] = {}
var puzzle_limits: Dictionary = GRAPH_RULES.rules(1, 0.0, 20.0)
var stage_item_ids: Dictionary[String, String] = {} # stable item key -> kind
var default_gravity: Vector2 = Vector2.DOWN
# Host-confirmed shared PLAY world. attempt increments on every joint reset.
var attempt_id: int = 0
var world_revision: int = 0
var gravity: Vector2 = Vector2.DOWN
var terrain: Dictionary[String, String] = {} # Graph id ("slot:index") -> live formula
var items_taken: Dictionary[String, int] = {}
var inventories: Dictionary[int, Dictionary] = {1: {}, 2: {}}
var previews: Dictionary[int, Dictionary] = {1: {}, 2: {}}
var coop_paused: bool = false
var collected_coins: Dictionary[String, int] = {}
var exited: Dictionary[int, bool] = {1: false, 2: false}
var coop_clear: bool = false
var gameplay_revision: int = 0
var coin_revision: int = 0
var player_states: Dictionary[int, Dictionary] = {}
var player_tick: int = 0
var last_input_sequence: int = 0
var _input_sequence: int = 0
var _input_axis: float = 0.0
var _input_defend: int = 0 # Adventure defense mask held by the Client (B5).
var _input_turn: int = 0 # Adventure cannon turn (-1, 0, 1) held by the Client (B6).
var _input_held: bool = false # Client's jump key still down (held-jump repeat, 2026-10-11).
var _input_grab: bool = false # Client's F still down (W3-2a: a box stays held while it is).
# W3-2a boxes: Host rigid bodies; [[x, y, carrier slot or 0], ...] in the 20Hz
# player snapshot (the Client draws them and stands on them, never simulates).
var object_states: Array = []
const MAX_OBJECTS: int = 16
# W3-3 clones: each player's resting body (Host-simulated), slot -> its
# physical state in the 20Hz snapshot (empty = no clone).
var clone_states: Dictionary[int, Dictionary] = {}
# W3-4a launchers: [reload tick, loaded 1·2·3 (0/1), broken targets (0/1)...].
var launch_state: Array = []
# W3-4b: the gatekeeper's homing arrows, [[id, x, y, angle], ...] (Host-moved).
var homing_state: Array = []
# Reliable ordered fixed-step inputs; ACK advances only on actual consumption.
const MAX_INPUT_HISTORY: int = 120 # Two seconds at 60Hz; bounded on both peers.
var input_history: Array[Dictionary] = []
var _busy_jump: bool = false
# Host: past this many queued Client inputs (a Host that fell behind), take
# two per tick until caught up, or the delay would stay (Codex W2-4b).
const INPUT_DRAIN_AT: int = 6
var _host_inputs: Array[Dictionary] = []
var _received_input_sequence: int = 0
var last_ack: int = 0
var _input_received_ms: int = 0
const GRAPH_RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")
var graph_states: Dictionary[int, Dictionary] = {}
var graph_revision: int = 0
var play_available: bool = false
var play_snapshot: int = 0
var play_revisions: Array[int] = []
var _play_graphs: Dictionary = {}
var _play_session: String = ""
var _play_load: int = 0
var _play_local_ready: bool = false

const MP5_MAGIC: int = 0x47453535
const COOP_STAGE_PATH: String = "res://scenes/coop_stage_1.tscn"
var session_id: String = ""
var load_id: int = 0
var loaded: Dictionary[int, bool] = {}
var load_error: String = ""
var player_names: Dictionary[int, String] = {}
var local_name: String = ""
var phase: String = "lobby"
var selected_stage: int = 1
const ADVENTURE_RULES: GDScript = preload("res://scripts/adventure_rules.gd")
const ADVENTURE_PROGRESS: GDScript = preload("res://scripts/adventure_progress.gd")
const ADVENTURE_DEFENSE: GDScript = preload("res://scripts/adventure_defense.gd")
# "puzzle" = the multiplayer puzzle mode (MPZ-0), rebuilt on the legacy Co-op
# flow (EDIT -> READY -> PLAY, archived in the `coop-legacy` tag).
const GAME_MODES: Array[String] = ["", "puzzle", "adventure"]
# Host-chosen mode of the shared Stage Select ("" = the mode window).
var game_mode: String = ""
# Highest Adventure Stage unlocked by the Host's progress file.
var adventure_unlocked: int = 1
# Adventure select view (W3-0, like the single-player select): 0 = the world
# cards, else that world's Stage cards. The Host picks; the Client mirrors.
var adventure_world: int = 0
# Host: mode applied automatically when Stage Select opens (checks/debug only).
var preset_mode: String = ""
var adventure_progress_path: String = ADVENTURE_PROGRESS.SAVE_PATH
# MPZ-2: the multiplayer puzzle's own unlock file. `adventure_unlocked` holds the
# chosen mode's highest open Stage (sent to the Client in the same field).
const PUZZLE_PROGRESS: GDScript = preload("res://scripts/puzzle_progress.gd")
var puzzle_progress_path: String = PUZZLE_PROGRESS.SAVE_PATH
var enter_count: int = 0
var transition_id: int = 0
var _mp_revision: int = 0
var _barrier: Dictionary[int, bool] = {}
var _transition_deadline: int = 0

const PORT: int = 7777
const CONNECT_TIMEOUT_MS: int = 5000
const PING_TIMEOUT_MS: int = 5000
var role: String = "idle"
var remote_id: int = 0
var ping_count: int = 0
var pong_count: int = 0
var last_error: Error = OK
var lobby: Dictionary[int, bool] = {}
var lobby_revision: int = 0
var api: SceneMultiplayer
var peer: ENetMultiplayerPeer
var _deadline: int = 0
var _sequence: int = 0
var _pending: Dictionary[int, int] = {}
var _closing: bool = false


func _process(_delta: float) -> void:
	if api == null or _closing:
		return
	var error: Error = api.poll()
	if error != OK:
		_end_later("연결 처리 실패: " + error_string(error))
		return
	if role == "host" and phase == "play_preparing" and not play_state_matches():
		if _play_session != session_id:
			close_session()
		else:
			_cancel_play("PLAY 준비 중 Graph/session 상태 변경")
		return
	var now: int = Time.get_ticks_msec()
	if role == "host" and _adventure_clear_deadline > 0 and now >= _adventure_clear_deadline:
		_adventure_clear_deadline = 0
		if phase == "play" and adventure_clear:
			_return_to_stage_select() # Stage Clear shown; both return together.
			return
	if role == "host" and _transition_deadline > 0 and now >= _transition_deadline:
		if phase == "play_preparing":
			_cancel_play("PLAY 준비 ACK 시간 초과")
			return
		if phase in ["stage_fade_out", "stage_loading", "edit_fade_in"]:
			_abort_stage("로드/전환 확인 시간 초과")
			return
		message.emit("화면 전환 확인 시간 초과 / 방 종료")
		close_session()
		return
	if role == "connecting" and now >= _deadline:
		_end_later("연결 실패: 시간 초과")
	for sequence: int in _pending.keys():
		if now - _pending[sequence] >= PING_TIMEOUT_MS:
			_pending.erase(sequence)
			message.emit("연결 확인 시간 초과")
			changed.emit()


func host_session(display_name: String = "Player 1") -> Error:
	if role != "idle":
		return ERR_ALREADY_IN_USE
	local_name = display_name.strip_edges()
	if not valid_name(local_name):
		message.emit("이름은 공백 제외 1~12자입니다.")
		return ERR_INVALID_PARAMETER
	var candidate: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = candidate.create_server(PORT, 1)
	if error != OK:
		return _creation_failed(candidate, error)
	_attach(candidate)
	role = "host"
	session_id = Crypto.new().generate_random_bytes(16).hex_encode()
	lobby[1] = false
	player_names[1] = local_name
	_confirm_lobby()
	message.emit("호스트: UDP %d / 참가자 대기" % PORT)
	changed.emit()
	return OK


func join_session(address: String, display_name: String = "Player 2") -> Error:
	if role != "idle":
		return ERR_ALREADY_IN_USE
	local_name = display_name.strip_edges()
	if not valid_name(local_name):
		message.emit("이름은 공백 제외 1~12자입니다.")
		return ERR_INVALID_PARAMETER
	address = address.strip_edges()
	if not address.is_valid_ip_address():
		last_error = ERR_INVALID_PARAMETER
		message.emit("유효한 IP 주소를 입력하세요.")
		return last_error
	var candidate: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = candidate.create_client(address, PORT)
	if error != OK:
		return _creation_failed(candidate, error)
	_attach(candidate)
	role = "connecting"
	_deadline = Time.get_ticks_msec() + CONNECT_TIMEOUT_MS
	message.emit("참가: %s:%d 연결 중" % [address, PORT])
	changed.emit()
	return OK


func _creation_failed(candidate: ENetMultiplayerPeer, error: Error) -> Error:
	candidate.close()
	last_error = error
	message.emit("생성 실패: " + error_string(error))
	changed.emit()
	return error


func _attach(candidate: ENetMultiplayerPeer) -> void:
	peer = candidate
	api = SceneMultiplayer.new()
	api.root_path = get_path()
	api.server_relay = false
	api.peer_connected.connect(_peer_connected)
	api.peer_disconnected.connect(_peer_disconnected)
	api.connected_to_server.connect(_connected)
	api.connection_failed.connect(_connection_failed)
	api.server_disconnected.connect(_server_disconnected)
	api.peer_packet.connect(_packet)
	api.multiplayer_peer = peer
	last_error = OK
	ping_count = 0
	pong_count = 0
	_sequence = 0
	_pending.clear()
	_closing = false
	lobby.clear()
	lobby_revision = 0
	_reset_selection()


func _peer_connected(id: int) -> void:
	if role == "host" and remote_id != 0:
		peer.disconnect_peer(id)
		return
	remote_id = id
	# ENet detects a process crash even when the other side cannot send a close.
	# 10~15 s, not 1~3 s: a window busy in the background can stall for a few
	# seconds and must not drop the partner (W2-4 two-PC report).
	peer.get_peer(id).set_timeout(0, 10000, 15000)
	if role == "host":
		lobby[id] = false
		_confirm_lobby()
		message.emit("참가자 연결 성공: %d" % id)
	changed.emit()


func _connected() -> void:
	role = "client"
	remote_id = 1
	_send_mp({"kind": "name", "name": local_name})
	message.emit("호스트 연결 성공")
	changed.emit()


func _peer_disconnected(id: int) -> void:
	if id != remote_id:
		return
	remote_id = 0
	_pending.clear()
	ping_count = 0
	pong_count = 0
	if role == "host":
		lobby.erase(id)
		player_names.erase(id)
		game_mode = "" # A new partner starts again from the mode window.
		adventure_zone = 1
		adventure_world = 0
		if phase != "lobby":
			_reset_graphs()
			load_id += 1
			loaded.clear()
			phase = "lobby"
			selected_stage = 1
			enter_count = 0
			lobby[1] = false
			_barrier.clear()
			_transition_deadline = 0
		_confirm_lobby()
		message.emit("참가자 연결 해제 / 참가 대기")
		changed.emit()
	else:
		_end_later("호스트 연결 종료")


func _connection_failed() -> void:
	_end_later("연결 실패")


func _server_disconnected() -> void:
	_end_later("호스트 연결 종료")


func _end_later(reason: String) -> void:
	if _closing:
		return
	_closing = true
	_finish_close.call_deferred(reason)


func close_session() -> void:
	if role == "idle" or _closing:
		return
	# Graceful ENet disconnect sends the remote notification before close releases UDP.
	if remote_id != 0:
		peer.disconnect_peer(remote_id)
		peer.get_host().flush()
	_end_later("호스트 종료" if role == "host" else "연결 취소/해제")


func _finish_close(reason: String) -> void:
	if peer != null:
		peer.close()
	api = null
	peer = null
	role = "idle"
	remote_id = 0
	_deadline = 0
	_pending.clear()
	ping_count = 0
	pong_count = 0
	_closing = false
	lobby.clear()
	lobby_revision = 0
	_reset_selection()
	message.emit(reason)
	changed.emit()


func send_ping() -> Error:
	if remote_id == 0 or role not in ["host", "client"] or _closing:
		return ERR_UNCONFIGURED
	if not _pending.is_empty():
		return ERR_BUSY
	_sequence += 1
	var error: Error = _send(1, _sequence)
	if error == OK:
		_pending[_sequence] = Time.get_ticks_msec()
		message.emit("연결 확인 → %d (#%d)" % [remote_id, _sequence])
		changed.emit()
	return error


func _send(kind: int, sequence: int) -> Error:
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(9)
	bytes.encode_u32(0, 0x47454d31) # GEM1: transport probe only.
	bytes[4] = kind
	bytes.encode_u32(5, sequence)
	return api.send_bytes(bytes, remote_id, MultiplayerPeer.TRANSFER_MODE_RELIABLE)


func _packet(id: int, bytes: PackedByteArray) -> void:
	if _closing or id != remote_id:
		return
	if bytes.size() >= 4 and bytes.decode_u32(0) == MP5_MAGIC:
		_receive_mp(id, bytes)
		return
	if bytes.size() == 13:
		_receive_lobby(id, bytes)
		return
	if bytes.size() != 9:
		return
	if bytes.decode_u32(0) != 0x47454d31:
		return
	var sequence: int = bytes.decode_u32(5)
	if bytes[4] == 3:
		# Only the connected Client may request its own Ready, never Host's.
		if role == "host" and phase == "lobby" and player_names.has(id) and lobby.has(id) and sequence <= 1:
			lobby[id] = sequence == 1
			_confirm_lobby()
	elif bytes[4] == 1:
		ping_count += 1
		_send(2, sequence)
		message.emit("연결 확인 ← %d / 응답 → (#%d)" % [id, sequence])
		changed.emit()
	elif bytes[4] == 2 and _pending.has(sequence):
		var elapsed: int = Time.get_ticks_msec() - _pending[sequence]
		_pending.erase(sequence)
		pong_count += 1
		message.emit("응답 ← %d (#%d, %d ms)" % [id, sequence, elapsed])
		pong_received.emit(id, sequence, elapsed)
		changed.emit()


func set_ready(value: bool) -> Error:
	if _closing or role not in ["host", "client"]:
		return ERR_UNCONFIGURED
	if phase != "lobby":
		return ERR_BUSY
	var local_id: int = api.get_unique_id()
	if not lobby.has(local_id):
		return ERR_UNCONFIGURED
	if role == "host":
		lobby[1] = value
		_confirm_lobby()
		return OK
	# Client UI keeps the last confirmed snapshot until the Host responds.
	return _send(3, 1 if value else 0)


func _confirm_lobby() -> void:
	lobby_revision += 1
	if remote_id != 0:
		var bytes: PackedByteArray = PackedByteArray()
		bytes.resize(13)
		bytes.encode_u32(0, 0x47454c32) # GEL2: Host-confirmed Lobby snapshot.
		bytes.encode_u32(4, lobby_revision)
		bytes.encode_u32(8, remote_id)
		bytes[12] = (1 if lobby[1] else 0) | (2 if lobby.get(remote_id, false) else 0)
		api.send_bytes(bytes, remote_id, MultiplayerPeer.TRANSFER_MODE_RELIABLE)
	if phase == "lobby" and lobby.size() == 2 and player_names.size() == 2 and lobby[1] and lobby.get(remote_id, false):
		transition_id += 1
		_set_phase("fade_out")
	else:
		_confirm_mp()
	changed.emit()


func _receive_lobby(id: int, bytes: PackedByteArray) -> void:
	if role != "client" or id != 1 or bytes.decode_u32(0) != 0x47454c32:
		return
	var revision: int = bytes.decode_u32(4)
	var client_id: int = bytes.decode_u32(8)
	var flags: int = bytes[12]
	if revision <= lobby_revision or client_id != api.get_unique_id() or flags > 3:
		return
	lobby = {1: (flags & 1) != 0, client_id: (flags & 2) != 0}
	lobby_revision = revision
	changed.emit()


func _exit_tree() -> void:
	if peer != null:
		if remote_id != 0:
			peer.disconnect_peer(remote_id)
			peer.get_host().flush()
		peer.close()


static func valid_name(value: String) -> bool:
	# String.length counts Unicode characters, including Korean, not UTF-8 bytes.
	return value.length() >= 1 and value.length() <= 12 and value == value.strip_edges()


var _version_warned: bool = false


func _reset_selection() -> void:
	_version_warned = false
	_reset_graphs()
	session_id = ""
	load_id = 0
	loaded.clear()
	load_error = ""
	player_names.clear()
	phase = "lobby"
	selected_stage = 1
	game_mode = ""
	adventure_unlocked = 1
	adventure_zone = 1
	adventure_world = 0
	dev_mode = false # A new room starts with developer mode off.
	cannon_revision = 0
	_reset_cannons()
	boss_revision = 0 # A new room never rejects its first boss states (Codex review).
	boss_state = {}
	enter_count = 0
	transition_id = 0
	_mp_revision = 0
	_barrier.clear()
	_transition_deadline = 0


func _send_mp(data: Dictionary, mode: MultiplayerPeer.TransferMode = MultiplayerPeer.TRANSFER_MODE_RELIABLE, channel: int = 0) -> void:
	if remote_id == 0 or api == null or _closing:
		return
	var bytes: PackedByteArray = PackedByteArray()
	bytes.resize(4)
	bytes.encode_u32(0, MP5_MAGIC)
	var packet: Dictionary = data.duplicate()
	packet["session"] = session_id
	bytes.append_array(JSON.stringify(packet).to_utf8_buffer())
	api.send_bytes(bytes, remote_id, mode, channel)


func _confirm_mp() -> void:
	if role != "host":
		return
	_mp_revision += 1
	_send_mp({"kind": "state", "revision": _mp_revision, "transition": transition_id,
		"load": load_id, "error": load_error,
		"phase": phase, "stage": selected_stage, "enter": enter_count,
		"mode": game_mode, "unlocked": adventure_unlocked, "zone": adventure_zone, "world": adventure_world, "dev": dev_mode,
		"play_snapshot": play_snapshot, "play_revisions": play_revisions,
		"host_name": player_names.get(1, ""), "client_name": player_names.get(remote_id, "")})
	changed.emit()


func _set_phase(value: String) -> void:
	phase = value
	_barrier.clear()
	_transition_deadline = 0 if phase in ["stage_select", "edit", "play"] else Time.get_ticks_msec() + 10000
	_confirm_mp()
	if value == "edit":
		_confirm_graphs()


func acknowledge_phase(value: String, token: int) -> void:
	if value != phase or token != transition_id or phase not in ["fade_out", "select_loading", "fade_in", "stage_fade_out", "edit_fade_in"]:
		return
	if role == "client":
		_send_mp({"kind": "ack", "phase": phase, "transition": token})
	elif role == "host":
		_barrier[1] = true
		_advance_barrier()


func _advance_barrier() -> void:
	if not _barrier.get(1, false) or not _barrier.get(remote_id, false):
		return
	var next: String = {"fade_out": "select_loading", "select_loading": "fade_in", "fade_in": "stage_select", "stage_fade_out": "stage_loading", "edit_fade_in": "edit"}.get(phase, "")
	if next == "stage_select" and game_mode.is_empty() and not preset_mode.is_empty() and preset_mode in GAME_MODES:
		_apply_mode(preset_mode)
	if next == "edit" and game_mode == "adventure":
		# Adventure has no EDIT phase: both loaded scenes start PLAY directly.
		_reset_play()
		next = "play"
	if not next.is_empty():
		_set_phase(next)
	if next == "play" and game_mode == "adventure":
		_commit_cannons() # The Client's zone starts with the current cannons.


## Host only: pick Adventure / legacy Co-op, or return to the mode window ("").
func select_mode(value: String) -> Error:
	if role != "host" or phase != "stage_select" or _closing or value not in GAME_MODES:
		return ERR_UNAUTHORIZED
	_apply_mode(value)
	_confirm_mp()
	return OK


func _apply_mode(value: String) -> void:
	game_mode = value
	selected_stage = 1
	adventure_world = 0 # Adventure opens on the world cards.
	load_error = ""
	if value == "adventure":
		adventure_unlocked = ADVENTURE_PROGRESS.load_unlocked(adventure_progress_path)
	elif value == "puzzle":
		adventure_unlocked = PUZZLE_PROGRESS.load_unlocked(puzzle_progress_path)


func mode_valid_stage(stage: int, mode: String = game_mode) -> bool:
	return ADVENTURE_RULES.valid_stage(stage) if mode == "adventure" else GRAPH_RULES.valid_stage(stage)


func select_stage(value: int) -> Error:
	if role != "host" or phase != "stage_select" or game_mode.is_empty() or not mode_valid_stage(value) or _closing:
		return ERR_UNAUTHORIZED
	selected_stage = value
	_confirm_mp()
	return OK


## Host, Adventure select (W3-0): open a world's Stage cards (1..3) or go back
## to the world cards (0). The selection moves to that world's first Stage
## unless it is already in it.
func select_world(value: int) -> Error:
	if role != "host" or phase != "stage_select" or game_mode != "adventure" or _closing or value < 0 or value > ADVENTURE_RULES.WORLD_COUNT:
		return ERR_UNAUTHORIZED
	adventure_world = value
	if value > 0 and ADVENTURE_RULES.world_of(selected_stage) != value:
		selected_stage = ADVENTURE_RULES.world_stages(value)[0]
	_confirm_mp()
	return OK


func request_stage_enter() -> Error:
	if role != "host" or phase != "stage_select" or _closing:
		return ERR_UNAUTHORIZED
	if game_mode.is_empty() or not mode_valid_stage(selected_stage):
		return ERR_UNAVAILABLE
	if game_mode == "adventure" and ((selected_stage > adventure_unlocked and not dev_mode) or not ADVENTURE_RULES.has_content(selected_stage)):
		return ERR_UNAVAILABLE # Locked, or no playable content in this build.
	if game_mode == "puzzle" and selected_stage > adventure_unlocked and not dev_mode:
		return ERR_UNAVAILABLE # A puzzle Stage opens when the one before is cleared.
	_begin_stage_load()
	return OK


## Host: load selected_stage into a fresh EDIT (Stage Select enter or Clear NEXT).
## `zone` > 1 only for a developer-mode jump.
func _begin_stage_load(zone: int = 1) -> void:
	enter_count += 1
	_reset_graphs()
	adventure_zone = zone # Every entry starts at the Stage's first checkpoint (U03).
	_reset_cannons()
	if game_mode != "adventure":
		graph_states = {1: GRAPH_RULES.initial(1), 2: GRAPH_RULES.initial(2)}
	load_id += 1
	transition_id += 1
	loaded.clear()
	load_error = ""
	_set_phase("stage_fade_out")
	stage_enter_requested.emit(selected_stage)


## Host: leave EDIT/PLAY for the shared Stage Select; the connection stays.
func _return_to_stage_select() -> void:
	_reset_graphs()
	adventure_zone = 1 # Leaving resets the checkpoint (U03).
	if game_mode == "adventure":
		adventure_world = ADVENTURE_RULES.world_of(selected_stage) # Back on that world's cards.
	_reset_cannons()
	_adventure_clear_deadline = 0
	load_id += 1
	transition_id += 1
	loaded.clear()
	load_error = ""
	_set_phase("stage_select")


## Local flow intent. The Host validates and executes; a Client only requests.
## Actions: select(stage), enter, lobby, stage_select, retry, next, pause, resume.
func request_flow(action: String, stage: int = 0) -> Error:
	if role not in ["host", "client"] or _closing or remote_id == 0:
		return ERR_UNAUTHORIZED
	if role == "client":
		_send_mp({"kind": "flow", "action": action, "stage": stage, "transition": transition_id, "load": load_id})
		return OK
	return _accept_flow(action, stage)


func _accept_flow(action: String, stage: int) -> Error:
	if role != "host" or _closing:
		return ERR_UNAUTHORIZED
	match action:
		"select":
			return select_stage(stage)
		"enter":
			return request_stage_enter()
		"lobby":
			return request_lobby_return()
		"stage_select":
			if phase not in ["edit", "play_preparing", "play"]:
				return ERR_UNAUTHORIZED
			_return_to_stage_select()
		"retry":
			if phase != "play" or not coop_clear:
				return ERR_UNAUTHORIZED
			_restore_edit("clear_retry")
		"goto":
			# Developer mode (puzzle): the Host jumps both to another Stage.
			if game_mode != "puzzle" or not dev_mode or phase not in ["edit", "play_preparing", "play"] or not GRAPH_RULES.valid_stage(stage):
				return ERR_UNAUTHORIZED
			selected_stage = stage
			_begin_stage_load()
		"edit":
			# Puzzle ESC menu "편집으로": both back to EDIT at once (user decision 2026-10-16).
			if phase != "play" or coop_clear or game_mode != "puzzle":
				return ERR_UNAUTHORIZED
			_restore_edit("menu_edit")
		"next":
			if phase != "play" or not coop_clear or not GRAPH_RULES.valid_stage(selected_stage + 1):
				return ERR_UNAUTHORIZED
			selected_stage += 1
			_begin_stage_load()
		"pause", "resume":
			# Adventure has only a local menu; no shared pause stops one player.
			if phase != "play" or coop_clear or game_mode == "adventure":
				return ERR_UNAUTHORIZED
			coop_paused = action == "pause"
			if coop_paused:
				previews = {1: {}, 2: {}} # Open Item UIs close; nothing is consumed.
			_commit_world()
		_:
			return ERR_INVALID_PARAMETER
	return OK


func request_lobby_return() -> Error:
	if phase not in ["stage_select", "stage_fade_out", "stage_loading", "edit_fade_in", "edit", "play_preparing", "play"] or role not in ["host", "client"] or _closing:
		return ERR_UNAUTHORIZED
	if role == "client":
		_send_mp({"kind": "lobby_return", "transition": transition_id})
		return OK
	phase = "lobby"
	_reset_graphs()
	load_id += 1
	loaded.clear()
	load_error = ""
	selected_stage = 1
	game_mode = ""
	adventure_zone = 1
	_adventure_clear_deadline = 0
	enter_count = 0
	_barrier.clear()
	_transition_deadline = 0
	for id: int in lobby:
		lobby[id] = false
	_confirm_lobby()
	return OK


func report_stage_loaded(session: String, attempt: int, token: int, success: bool) -> void:
	if session != session_id or attempt != load_id or token != transition_id or phase != "stage_loading" or _closing:
		return
	if role == "client":
		_send_mp({"kind": "loaded", "load": attempt, "transition": token, "stage": selected_stage, "ok": success})
	elif role == "host":
		_accept_loaded(1, success)


func _accept_loaded(id: int, success: bool) -> void:
	if not success:
		_abort_stage("스테이지 로드 실패")
		return
	loaded[id] = true
	if loaded.get(1, false) and loaded.get(remote_id, false):
		_set_phase("edit_fade_in") # Both scenes ready; input remains locked until both fades finish.


func _abort_stage(reason: String) -> void:
	_reset_graphs()
	load_id += 1 # Invalidate in-flight load completion callbacks/packets.
	transition_id += 1
	loaded.clear()
	load_error = reason
	message.emit(reason + " / 스테이지 선택으로 복귀")
	_set_phase("stage_select")


func _receive_mp(id: int, bytes: PackedByteArray) -> void:
	if bytes.size() > 32768:
		return
	var parsed: Variant = JSON.parse_string(bytes.slice(4).get_string_from_utf8())
	if not parsed is Dictionary:
		return
	var data: Dictionary = parsed
	if data.get("kind") in ["edit_request", "edit_requests"]:
		if bytes.size() <= 1024:
			_receive_edit_request(id, data)
		return
	if data.get("kind") == "world":
		_receive_world(id, data)
		return
	if data.get("kind") == "adv_zone":
		if bytes.size() <= 1024:
			_receive_adventure_zone(id, data)
		return
	if data.get("kind") == "adv_cannon":
		if bytes.size() <= 1024:
			_receive_cannons(id, data)
		return
	if data.get("kind") in ["adv_boss", "adv_fire", "adv_boss_choice", "adv_restore"]:
		if bytes.size() <= 8192:
			_receive_boss(id, data)
		return
	if data.get("kind") == "adv_restart":
		if bytes.size() <= 512:
			_receive_adventure_restart(id, data)
		return
	if data.get("kind") == "adv_block":
		if bytes.size() <= 512:
			_receive_arrow_block(id, data)
		return
	if data.get("kind") in ["adv_devices", "adv_lever", "adv_device"]:
		if bytes.size() <= 4096:
			_receive_devices(id, data)
		return
	if data.get("kind") in ["adv_edit", "adv_edit_state"]:
		if bytes.size() <= 4096:
			_receive_adventure_edit(id, data)
		return
	if data.get("kind") == "item_request":
		if bytes.size() <= 2048:
			_receive_item_request(id, data)
		return
	if data.get("kind") == "flow":
		if role == "host" and id == remote_id and data.get("session") == session_id and data.get("transition") == transition_id and data.get("load") == load_id and data.get("action") is String and (data.get("stage") is int or data.get("stage") is float):
			if game_mode == "adventure" and data["action"] in ["select", "enter"]:
				return # Adventure mode and map are decided by the Host only.
			if data["action"] == "goto":
				return # The developer Stage jump is the Host's own (Codex MPZ review).
			_accept_flow(data["action"], int(data["stage"]))
		return
	if data.get("kind") == "respawn":
		_receive_respawn(id, data)
		return
	if data.get("kind") == "objectives":
		_receive_objectives(id, data)
		return
	if data.get("kind") in ["player_input", "players"]:
		if bytes.size() <= 2048:
			_receive_players(id, data)
		return
	if data.get("kind") in ["graph_request", "graphs"]:
		_receive_graphs(id, data)
		return
	if bytes.size() > 1024:
		return
	if role == "host":
		if data.get("kind") != "name" and data.get("session") != session_id:
			if data.get("kind") == "play_ready":
				play_trace("ack_ignored", {"reason": "session"})
			return
		if data.get("kind") == "play_ready":
			if id == remote_id and data.get("load") == load_id and data.get("transition") == transition_id and data.get("graph_snapshot") == play_snapshot and _play_revisions_match(data.get("graph_revisions")) and data.get("ok") is bool:
				_accept_play_ready(id, data["ok"])
			else:
				play_trace("ack_ignored", {"reason": "load_transition_revision", "packet": data})
			return
		if data.get("kind") == "loaded":
			if id == remote_id and phase == "stage_loading" and data.get("load") == load_id and data.get("transition") == transition_id and data.get("stage") == selected_stage and data.get("ok") is bool:
				_accept_loaded(id, data["ok"])
			return
		if data.get("kind") == "lobby_return" and id == remote_id and data.get("transition") == transition_id:
			request_lobby_return()
			return
		if data.get("kind") == "name" and phase == "lobby" and not player_names.has(id):
			var value: Variant = data.get("name")
			if value is String and valid_name(value):
				player_names[id] = value
				_confirm_lobby()
			else:
				peer.disconnect_peer(id)
		elif data.get("kind") == "ack" and phase in ["fade_out", "select_loading", "fade_in", "stage_fade_out", "edit_fade_in"] and data.get("phase") == phase and data.get("transition") == transition_id:
			_barrier[id] = true
			_advance_barrier()
		return
	if role != "client" or id != 1 or data.get("kind") != "state":
		return
	var session: Variant = data.get("session")
	if not session is String or session.length() != 32 or (not session_id.is_empty() and session != session_id):
		return
	for field: String in ["revision", "transition", "stage", "enter", "load"]:
		if not data.get(field) is float and not data.get(field) is int:
			return
	var revision: int = int(data["revision"])
	var new_phase: Variant = data.get("phase")
	var host_name: Variant = data.get("host_name")
	var client_name: Variant = data.get("client_name")
	if revision <= _mp_revision or new_phase not in ["lobby", "fade_out", "select_loading", "fade_in", "stage_select", "stage_fade_out", "stage_loading", "edit_fade_in", "edit", "play_preparing", "play"]:
		return
	if not data.has("mode"):
		# A Host from before B1 sends no mode: say so instead of a silent Lobby.
		if not _version_warned:
			_version_warned = true
			message.emit("호스트와 게임 버전이 다릅니다. 두 PC를 같은 버전으로 맞춰 주세요.")
		return
	var incoming_mode: Variant = data.get("mode")
	if not incoming_mode is String or incoming_mode not in GAME_MODES or not _whole_number(data.get("unlocked")) or int(data["unlocked"]) < 1 or int(data["unlocked"]) > ADVENTURE_RULES.STAGE_COUNT + 1:
		return
	var adventure: bool = incoming_mode == "adventure"
	var incoming_zone: Variant = data.get("zone", 1)
	if not _whole_number(incoming_zone) or int(incoming_zone) < 1 or int(incoming_zone) > ADVENTURE_RULES.ZONES_PER_STAGE:
		return
	var incoming_world: Variant = data.get("world", 0)
	if not _whole_number(incoming_world) or int(incoming_world) < 0 or int(incoming_world) > ADVENTURE_RULES.WORLD_COUNT:
		return
	if not mode_valid_stage(int(data["stage"]), incoming_mode) or int(data["transition"]) < 0 or int(data["enter"]) < 0:
		return
	if int(data["load"]) < load_id or not data.get("error") is String:
		return
	if not host_name is String or not valid_name(host_name) or not client_name is String:
		return
	if not client_name.is_empty() and not valid_name(client_name):
		return
	if not data.get("play_snapshot") is float and not data.get("play_snapshot") is int or not data.get("play_revisions") is Array:
		return
	var incoming_play_snapshot: int = int(data["play_snapshot"])
	var incoming_play_revisions: Array[int] = []
	for value: Variant in data["play_revisions"]:
		if not value is int and not value is float:
			return
		if float(value) != floorf(float(value)) or value <= 0:
			return
		incoming_play_revisions.append(int(value))
	if not adventure and new_phase in ["play_preparing", "play"] and (incoming_play_snapshot <= 0 or incoming_play_revisions.size() != 2):
		return
	if adventure and new_phase == "play_preparing":
		return
	if adventure and new_phase == "play" and (phase not in ["edit_fade_in", "play"] or int(data["transition"]) != transition_id):
		play_trace("play_commit_rejected", {"reason": "adventure_unloaded"})
		close_session()
		return
	if not adventure and new_phase == "play" and (phase not in ["play_preparing", "play"] or int(data["transition"]) != transition_id or incoming_play_snapshot != play_snapshot or incoming_play_revisions != play_revisions or not _play_local_ready or not play_state_matches()):
		play_trace("play_commit_rejected", {"reason": "unprepared_or_changed_state"})
		close_session()
		return
	if new_phase == "play_preparing" and (phase != "play_preparing" or int(data["transition"]) != transition_id):
		_reset_play()
		_play_graphs = graph_states.duplicate(true)
		_play_session = session
		_play_load = int(data["load"])
	play_snapshot = incoming_play_snapshot
	play_revisions = incoming_play_revisions
	if new_phase not in ["play_preparing", "play"]:
		_reset_play()
	if new_phase in ["lobby", "stage_select"]:
		_reset_cannons() # Same as the Host's Stage Select return; zone loads keep them.
	_mp_revision = revision
	if load_id != int(data["load"]) or new_phase == "lobby":
		_reset_graphs()
	session_id = session
	load_id = int(data["load"])
	load_error = data["error"]
	player_names[1] = host_name
	if not client_name.is_empty():
		player_names[api.get_unique_id()] = client_name
	phase = new_phase
	transition_id = int(data["transition"])
	selected_stage = int(data["stage"])
	game_mode = incoming_mode
	adventure_unlocked = int(data["unlocked"])
	adventure_zone = int(incoming_zone)
	adventure_world = int(incoming_world)
	dev_mode = data.get("dev", false) == true # The Host decides.
	enter_count = int(data["enter"])
	play_trace("phase_received", {"phase": phase})
	changed.emit()


func local_slot() -> int:
	return 1 if role == "host" else (2 if role == "client" else 0)


func graph_trace(event: String, details: Dictionary = {}) -> void:
	if "--graph-trace" in OS.get_cmdline_user_args():
		print("GRAPH_TRACE " + JSON.stringify({"ms": Time.get_ticks_msec(), "role": role, "load": load_id, "event": event, "details": details}))


func _reset_graphs() -> void:
	_reset_play()
	graph_states.clear()
	graph_revision = 0
	play_available = false


## Local EDIT intent for one's own Graphs: "set" (index = an existing one, or the
## next free index to add), "remove" (index), or "ready" (on/off). The Host
## validates against the Stage limits and confirms both players' lists.
func request_graph(action: String, revision: int, index: int = -1, entry: Dictionary = {}, ready: bool = false) -> Error:
	var owner: int = local_slot()
	graph_trace("graph_request", {"action": action, "owner": owner, "revision": revision, "index": index, "ready": ready})
	if phase != "edit" or _closing or not graph_states.has(owner) or revision != int(graph_states[owner]["revision"]) or action not in ["set", "remove", "ready"]:
		return ERR_UNAUTHORIZED
	var graphs: Array = graph_states[owner]["graphs"]
	if action == "set" and (index < 0 or index > graphs.size() or index >= int(puzzle_limits["max_graphs"]) or not GRAPH_RULES.validate_graph(entry, puzzle_limits).is_empty()):
		return ERR_INVALID_PARAMETER
	if action == "remove" and (index < 0 or index >= graphs.size()):
		return ERR_INVALID_PARAMETER
	if action == "ready" and ready and graphs.is_empty():
		return ERR_UNCONFIGURED
	var data: Dictionary = {"kind": "graph_request", "load": load_id, "transition": transition_id, "action": action, "owner": owner, "revision": revision, "index": index, "entry": GRAPH_RULES.clean_graph(entry) if action == "set" else {}, "ready": ready}
	if role == "host":
		_accept_graph(1, data)
	else:
		_send_mp(data)
	return OK


func _accept_graph(slot: int, data: Dictionary) -> void:
	if phase != "edit" or role != "host" or _closing:
		return
	graph_trace("host_validation", {"slot": slot, "request": data, "before": graph_states.get(slot, {}).duplicate(true)})
	if not _whole_number(data.get("owner")) or not _whole_number(data.get("revision")) or not (data.get("index") is int or data.get("index") is float) or not is_finite(float(data["index"])):
		return
	if not graph_states.has(slot) or int(data["owner"]) != slot or int(data["revision"]) != int(graph_states[slot]["revision"]):
		graph_trace("request_rejected", {"reason": "owner_or_stale_revision"})
		return
	var state: Dictionary = graph_states[slot]
	var graphs: Array = state["graphs"]
	var index: int = int(data["index"])
	match data.get("action"):
		"ready":
			if not data.get("ready") is bool or (data["ready"] and graphs.is_empty()):
				return
			state["ready"] = data["ready"] # Explicit desired state: duplicates are idempotent.
		"set":
			if index < 0 or index > graphs.size() or index >= int(puzzle_limits["max_graphs"]) or not GRAPH_RULES.validate_graph(data.get("entry"), puzzle_limits).is_empty():
				graph_trace("request_rejected", {"reason": "formula_or_range"})
				return
			var entry: Dictionary = GRAPH_RULES.clean_graph(data["entry"])
			if index < graphs.size() and graphs[index] == entry:
				_confirm_graphs()
				return # Nothing changed: READY stays.
			if index == graphs.size():
				graphs.append(entry)
			else:
				graphs[index] = entry
			state["ready"] = false # A changed list needs READY again.
			state["revision"] = int(state["revision"]) + 1
		"remove":
			if index < 0 or index >= graphs.size():
				return
			graphs.remove_at(index)
			state["ready"] = false
			state["revision"] = int(state["revision"]) + 1
		_:
			return
	graph_trace("confirmed_revision", state.duplicate(true))
	_confirm_graphs()


func _confirm_graphs() -> void:
	if role != "host" or phase != "edit":
		return
	# Host always initializes both slots before entering EDIT. An empty EDIT state
	# on Host is an invariant failure, never a successful empty snapshot.
	if graph_states.size() != 2:
		push_error("Puzzle EDIT requires two initialized Graph slots")
		_abort_stage("Graph state initialization failed")
		return
	graph_revision += 1 # Snapshot ordering; distinct from each player's list revision.
	play_available = _both_ready(graph_states)
	graph_trace("play_capable", {"available": play_available, "snapshot": graph_revision})
	_send_mp({"kind": "graphs", "load": load_id, "transition": transition_id, "revision": graph_revision, "p1": graph_states[1], "p2": graph_states[2], "play_available": play_available})
	graphs_changed.emit()


func _both_ready(states: Dictionary) -> bool:
	for slot: int in [1, 2]:
		if not states.has(slot) or not states[slot]["ready"] or (states[slot]["graphs"] as Array).is_empty():
			return false
	return true


func _receive_graphs(id: int, data: Dictionary) -> void:
	if phase != "edit" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		graph_trace("packet_ignored", {"reason": "session_load_phase"})
		return
	if role == "host" and id == remote_id and data.get("kind") == "graph_request":
		_accept_graph(2, data)
	elif role == "client" and id == 1 and data.get("kind") == "graphs":
		if not _whole_number(data.get("revision")) or not data.get("play_available") is bool:
			return
		if int(data["revision"]) <= graph_revision or not GRAPH_RULES.valid_state(data.get("p1"), 1, puzzle_limits) or not GRAPH_RULES.valid_state(data.get("p2"), 2, puzzle_limits):
			graph_trace("packet_ignored", {"reason": "stale_or_invalid_snapshot", "snapshot": data.get("revision")})
			return
		for slot: int in [1, 2]:
			if graph_states.has(slot) and int(data["p%d" % slot]["revision"]) < int(graph_states[slot]["revision"]):
				return
		var incoming: Dictionary[int, Dictionary] = {1: _clean_state(data["p1"]), 2: _clean_state(data["p2"])}
		if data["play_available"] != _both_ready(incoming):
			return
		graph_revision = int(data["revision"])
		graph_states = incoming
		graph_trace("snapshot_apply", {"snapshot": graph_revision, "p1": incoming[1], "p2": incoming[2]})
		play_available = data["play_available"]
		graphs_changed.emit()


## A validated snapshot slot with plain types (JSON numbers arrive as floats).
func _clean_state(state: Dictionary) -> Dictionary:
	var graphs: Array = []
	for entry: Dictionary in state["graphs"]:
		graphs.append(GRAPH_RULES.clean_graph(entry))
	return {"owner": int(state["owner"]), "graphs": graphs, "revision": int(state["revision"]), "ready": bool(state["ready"])}


func play_trace(event: String, details: Dictionary = {}) -> void:
	if "--play-trace" in OS.get_cmdline_user_args():
		print("PLAY_TRACE " + JSON.stringify({"ms": Time.get_ticks_msec(), "role": role, "session": session_id, "load": load_id, "transition": transition_id, "phase": phase, "state_revision": _mp_revision, "graph_snapshot": play_snapshot, "graph_revisions": play_revisions, "acks": _barrier, "event": event, "details": details}))


func _reset_play() -> void:
	_reset_adventure_edit()
	_reset_adventure_zone()
	_reset_devices()
	_reset_edit_requests()
	_reset_world()
	_reset_players()
	play_snapshot = 0
	play_revisions.clear()
	_play_graphs.clear()
	_play_session = ""
	_play_load = 0
	_play_local_ready = false


func _reset_edit_requests() -> void:
	edit_requests = {1: false, 2: false}
	_edit_sequences = {1: 0, 2: 0}
	_edit_sequence = 0
	_edit_desired = false
	_edit_revision = 0
	edit_requests_changed.emit()


func _play_revisions_match(value: Variant) -> bool:
	# JSON numbers become floats; compare validated integer values, not Array
	# element types. Fractional revisions and wrong-length ACKs remain invalid.
	if not value is Array or value.size() != 2 or play_revisions.size() != 2:
		return false
	for index: int in range(2):
		if not value[index] is int and not value[index] is float:
			return false
		if not is_finite(float(value[index])) or value[index] != play_revisions[index]:
			return false
	return true


func _graphs_play_valid() -> bool:
	if _closing or remote_id == 0 or peer == null or peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED or player_names.size() != 2 or graph_states.size() != 2:
		return false
	for slot: int in [1, 2]:
		if not GRAPH_RULES.valid_state(graph_states[slot], slot, puzzle_limits):
			return false
	return _both_ready(graph_states)


func can_start_play() -> bool:
	return role == "host" and phase == "edit" and _graphs_play_valid()


func play_state_matches() -> bool:
	return _graphs_play_valid() and _play_session == session_id and _play_load == load_id and play_snapshot == graph_revision and play_revisions.size() == 2 and graph_states == _play_graphs and play_revisions == [int(graph_states[1]["revision"]), int(graph_states[2]["revision"])]


func request_play() -> Error:
	play_trace("play_request")
	# Revalidate current authoritative data rather than trusting the enabled UI.
	if not can_start_play():
		return ERR_UNAUTHORIZED
	_reset_play()
	play_snapshot = graph_revision
	play_revisions.assign([int(graph_states[1]["revision"]), int(graph_states[2]["revision"])])
	_play_graphs = graph_states.duplicate(true)
	_play_session = session_id
	_play_load = load_id
	transition_id += 1
	play_trace("transition_start")
	_set_phase("play_preparing")
	return OK


func report_play_prepared(session: String, attempt: int, token: int, snapshot: int, revisions: Array[int], success: bool) -> void:
	if phase != "play_preparing" or session != session_id or attempt != load_id or token != transition_id or snapshot != play_snapshot or revisions != play_revisions or _closing:
		play_trace("local_ack_ignored", {"reason": "stale_context"})
		return
	_play_local_ready = success and play_state_matches()
	play_trace("local_prepared", {"ok": _play_local_ready})
	if role == "client":
		_send_mp({"kind": "play_ready", "load": attempt, "transition": token, "graph_snapshot": snapshot, "graph_revisions": revisions, "ok": _play_local_ready})
	elif role == "host":
		_accept_play_ready(1, _play_local_ready)


func _accept_play_ready(id: int, success: bool) -> void:
	if role != "host" or phase != "play_preparing" or id not in [1, remote_id] or _closing:
		return
	if not success or not play_state_matches():
		_cancel_play("PLAY 화면 준비 실패 또는 확정 상태 변경")
		return
	_barrier[id] = true
	play_trace("ack_accepted", {"peer": id})
	if _barrier.get(1, false) and _barrier.get(remote_id, false):
		play_trace("play_commit")
		_set_phase("play")


func _cancel_play(reason: String) -> void:
	play_trace("transition_cancelled", {"reason": reason})
	_reset_play()
	transition_id += 1 # Old ACKs cannot complete a later retry.
	message.emit(reason + " / EDIT 유지")
	_set_phase("edit")


func toggle_edit_request() -> Error:
	if phase != "play" or role not in ["host", "client"] or _closing or remote_id == 0 or coop_clear:
		return ERR_UNAUTHORIZED
	# Desired local intent is distinct from the Host-confirmed HUD state. Multiple
	# quick R presses remain ON/OFF even before the previous confirmation arrives.
	_edit_desired = not _edit_desired
	_edit_sequence += 1
	var data: Dictionary = {"kind": "edit_request", "session": session_id, "load": load_id, "transition": transition_id, "phase": "play", "slot": local_slot(), "sequence": _edit_sequence, "requested": _edit_desired}
	if role == "host":
		_accept_edit_request(1, data)
	else:
		_send_mp(data)
	return OK


func _receive_edit_request(id: int, data: Dictionary) -> void:
	if phase != "play" or _closing or remote_id == 0 or coop_clear or data.get("phase") != "play" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if role == "host" and id == remote_id and data.get("kind") == "edit_request" and data.get("slot") == 2:
		_accept_edit_request(2, data)
	elif role == "client" and id == 1 and data.get("kind") == "edit_requests":
		if not _whole_number(data.get("revision")) or data["revision"] <= _edit_revision or not data.get("p1") is bool or not data.get("p2") is bool:
			return
		_edit_revision = int(data["revision"])
		edit_requests = {1: data["p1"], 2: data["p2"]}
		edit_requests_changed.emit()


func _accept_edit_request(slot: int, data: Dictionary) -> void:
	if role != "host" or phase != "play" or coop_clear or _closing or remote_id == 0 or data.get("slot") != slot or not _whole_number(data.get("sequence")) or data["sequence"] <= _edit_sequences[slot] or not data.get("requested") is bool:
		return
	_edit_sequences[slot] = int(data["sequence"])
	edit_requests[slot] = data["requested"]
	_edit_revision += 1
	_send_mp({"kind": "edit_requests", "load": load_id, "transition": transition_id, "phase": "play", "revision": _edit_revision, "p1": edit_requests[1], "p2": edit_requests[2]})
	edit_requests_changed.emit()
	play_trace("edit_request_confirmed", {"slot": slot, "sequence": _edit_sequences[slot], "requests": edit_requests.duplicate()})
	if edit_requests[1] and edit_requests[2]:
		_return_to_edit() # R from both (user decision 2026-10-16; the ESC menu goes at once).


func _return_to_edit() -> void:
	if role != "host" or phase != "play" or coop_clear or not edit_requests[1] or not edit_requests[2] or _play_graphs.size() != 2:
		return
	_restore_edit("joint_edit_commit")


## Host: back to this Stage's EDIT with the PLAY start formulas CONFIRMED and
## both READY off (joint R request or Clear RETRY).
func _restore_edit(reason: String) -> void:
	if role != "host" or phase != "play" or _play_graphs.size() != 2:
		return
	var restored: Dictionary[int, Dictionary] = {}
	for slot: int in [1, 2]:
		var state: Dictionary = _play_graphs[slot].duplicate(true)
		state["revision"] = maxi(int(state["revision"]), int(graph_states[slot]["revision"])) + 1
		state["ready"] = false
		restored[slot] = state
	graph_states = restored
	transition_id += 1 # Invalidates previous PLAY requests/input/snapshots/Respawn.
	_reset_play() # Existing Coin/Exit/Clear/physics/ACK/history reset lifecycle.
	play_trace(reason)
	_set_phase("edit") # Existing presentation disables terrain and removes bodies.


func physics_trace(event: String, details: Dictionary = {}) -> void:
	if "--physics-trace" in OS.get_cmdline_user_args():
		print("PHYSICS_TRACE " + JSON.stringify({"ms": Time.get_ticks_msec(), "role": role, "session": session_id, "load": load_id, "transition": transition_id, "phase": phase, "tick": player_tick, "input_sequence": last_input_sequence, "event": event, "details": details}))


func _reset_players() -> void:
	respawn_generations = {1: 0, 2: 0}
	respawn_states.clear()
	respawns_changed.emit()
	collected_coins.clear()
	exited = {1: false, 2: false}
	coop_clear = false
	gameplay_revision = 0
	coin_revision = 0
	objectives_changed.emit()
	player_states.clear()
	player_tick = 0
	last_input_sequence = 0
	_input_sequence = 0
	_input_axis = 0.0
	_input_held = false
	_input_grab = false
	input_history.clear()
	_busy_jump = false
	_host_inputs.clear()
	_received_input_sequence = 0
	last_ack = 0
	_input_received_ms = 0
	players_changed.emit()


# Full reliable state on control channel 0; movement remains 20Hz/channel 2.
func objective_snapshot() -> Dictionary:
	return {"kind": "objectives", "session": session_id, "load": load_id, "transition": transition_id, "phase": phase, "attempt": attempt_id,
		"revision": gameplay_revision, "coin_revision": coin_revision, "coins": collected_coins.duplicate(),
		"team_coin_count": collected_coins.size(), "p1_exited": exited[1], "p2_exited": exited[2], "clear": coop_clear}


func begin_objectives() -> void:
	if role != "host" or phase != "play" or gameplay_revision != 0:
		return
	_commit_objectives("begin")


func _commit_objectives(event: String, details: Dictionary = {}) -> void:
	gameplay_revision += 1
	_send_mp(objective_snapshot())
	objective_trace(event, details)
	objectives_changed.emit()


# The Stage submits only contacts from its authoritative real Area2D overlap.
# There is deliberately no Client collection/exit request protocol.
func accept_objective_contact(coin_id: String, slot: int) -> bool:
	if role != "host" or phase != "play" or _closing or remote_id == 0 or gameplay_revision == 0 or slot not in [1, 2] or exited[slot] or coop_clear:
		return false
	if coin_id.is_empty():
		exited[slot] = true
		if slot == 2:
			_host_inputs.clear()
			_input_axis = 0.0
			_input_held = false
			_input_grab = false
		coop_clear = exited[1] and exited[2]
		if coop_clear and game_mode == "puzzle":
			adventure_unlocked = PUZZLE_PROGRESS.record_clear(selected_stage, puzzle_progress_path)
			_confirm_mp.call_deferred() # The Client's Stage Select shows it; not inside the physics contact.
		_commit_objectives("exit", {"exit_slot": slot})
	else:
		if coin_id not in stage_coin_ids or collected_coins.has(coin_id) or stage_coin_owners.get(coin_id, 0) != slot:
			return false # Each player collects only coins of its own color.
		collected_coins[coin_id] = slot # Set before emitting/sending; same-frame race is idempotent.
		coin_revision += 1
		_commit_objectives("coin", {"coin_id": coin_id, "coin_collected_by_slot": slot})
	return true


func _receive_objectives(id: int, data: Dictionary) -> void:
	if role != "client" or id != 1 or _closing or phase != "play" or data.get("phase") != phase or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id or data.get("attempt") != attempt_id:
		return
	if not _whole_number(data.get("revision")) or data["revision"] <= gameplay_revision or not _whole_number(data.get("coin_revision")) or data["coin_revision"] < coin_revision or not data.get("coins") is Dictionary or not data.get("p1_exited") is bool or not data.get("p2_exited") is bool or not data.get("clear") is bool:
		return
	var coins: Dictionary = data["coins"]
	if coins.size() > stage_coin_ids.size() or data.get("team_coin_count") != coins.size() or data["coin_revision"] != coins.size() or data["clear"] != (data["p1_exited"] and data["p2_exited"]) or data["revision"] != 1 + coins.size() + int(data["p1_exited"]) + int(data["p2_exited"]):
		return
	for coin_id: Variant in coins:
		if coin_id not in stage_coin_ids or not _whole_number(coins[coin_id]) or int(coins[coin_id]) != stage_coin_owners.get(coin_id, 0):
			return
	for coin_id: String in collected_coins:
		if coins.get(coin_id) != collected_coins[coin_id]:
			return # Even a newer malformed snapshot cannot undo collection/ownership.
	if (exited[1] and not data["p1_exited"]) or (exited[2] and not data["p2_exited"]):
		return
	collected_coins.clear()
	for coin_id: String in coins:
		collected_coins[coin_id] = int(coins[coin_id])
	exited = {1: data["p1_exited"], 2: data["p2_exited"]}
	coop_clear = data["clear"]
	coin_revision = int(data["coin_revision"])
	gameplay_revision = int(data["revision"])
	if exited[2]:
		input_history.clear()
		_busy_jump = false
	objective_trace("snapshot")
	objectives_changed.emit()


func objective_trace(event: String, details: Dictionary = {}) -> void:
	if "--objective-trace" in OS.get_cmdline_user_args():
		var state: Dictionary = objective_snapshot()
		state["event"] = event
		state["details"] = details
		state["player_active"] = [not exited[1] and not coop_clear, not exited[2] and not coop_clear]
		print("OBJECTIVE_TRACE " + JSON.stringify(state))


## `door` = F pressed this tick inside a linked door (W3-0): the shared step
## puts the body out of the pair door on the Host, in the prediction and in
## its replay alike (the Host checks the body really stands in the door).
func submit_player_input(axis: float, jump: bool, defend: int = 0, turn: int = 0, held: bool = false, door: bool = false, grab: bool = false, swap: bool = false) -> Error:
	if role != "client" or phase != "play" or _closing or remote_id != 1 or exited[2] or coop_clear or coop_paused:
		return ERR_UNAUTHORIZED
	if not is_finite(axis) or absf(axis) > 1.0 or not ADVENTURE_DEFENSE.valid_mask(defend) or turn not in [-1, 0, 1]:
		return ERR_INVALID_PARAMETER
	# Never discard an unacknowledged jump to make room. Two seconds without ACK
	# (a Host window throttled in the background, W2-4 two-PC report) holds the
	# own body still until the Host catches up instead of ending the session; a
	# really lost peer still ends it through ENet's disconnect.
	if input_history.size() >= MAX_INPUT_HISTORY:
		_busy_jump = _busy_jump or jump # A jump pressed while waiting goes out with the next input (Codex W2-4b).
		return ERR_BUSY
	jump = jump or _busy_jump
	_busy_jump = false
	if _input_sequence >= 2147483647:
		close_session()
		return ERR_OUT_OF_MEMORY
	_input_sequence += 1
	input_history.append({"sequence": _input_sequence, "step": 1, "axis": axis, "jump": jump, "held": held, "door": door, "grab": grab, "swap": swap})
	_send_mp({"kind": "player_input", "load": load_id, "transition": transition_id, "phase": phase, "slot": 2, "generation": respawn_generations[2], "sequence": _input_sequence, "axis": axis, "jump": jump, "held": held, "door": door, "grab": grab, "swap": swap, "defend": defend, "turn": turn}, MultiplayerPeer.TRANSFER_MODE_RELIABLE, 1)
	if jump or _input_sequence % 30 == 0:
		physics_trace("input_sent", {"input_seq": _input_sequence, "axis": axis, "jump": jump, "unacked_count": input_history.size()})
	return OK


func acknowledge_inputs(sequence: int) -> void:
	last_ack = sequence
	while not input_history.is_empty() and int(input_history[0]["sequence"]) <= sequence:
		input_history.pop_front()


## Client: input is blocked (menu, device, editor, downed, cannon): drop a
## jump kept while waiting for the Host.
func cancel_busy_jump() -> void:
	_busy_jump = false


## Host: this tick's Client inputs, one per tick, or two while more than
## INPUT_DRAIN_AT wait (each still one simulated step, as the Client predicted).
func take_client_inputs() -> Array[Dictionary]:
	var taken: Array[Dictionary] = [take_client_input()]
	if _host_inputs.size() > INPUT_DRAIN_AT:
		taken.append(take_client_input())
	return taken


func take_client_input() -> Dictionary:
	if exited[2] or coop_clear or coop_paused:
		_input_defend = 0
		_input_turn = 0
		return {"axis": 0.0, "jump": false, "step": 0}
	if Time.get_ticks_msec() - _input_received_ms > 250:
		_input_axis = 0.0
		_input_held = false
		_input_grab = false
		_input_defend = 0 # A silent sender holds no shield.
		_input_turn = 0
		# Preserve each reliable edge for recovery, but do not run queued movement
		# while the sender is silent. ACK never claims these steps were simulated.
		return {"axis": 0.0, "jump": false, "step": 0}
	if not _host_inputs.is_empty():
		var input: Dictionary = _host_inputs.pop_front()
		last_input_sequence = int(input["sequence"])
		_input_axis = float(input["axis"])
		_input_defend = int(input["defend"])
		_input_turn = int(input["turn"])
		_input_held = bool(input["held"])
		_input_grab = bool(input.get("grab", false))
		return {"axis": _input_axis, "jump": input["jump"], "held": _input_held, "door": bool(input.get("door", false)), "grab": _input_grab, "swap": bool(input.get("swap", false)), "step": 1}
	# No numbered input means no body step (including gravity or braking).
	# Adventure's held shield/turn/grab survive short gaps, as before; axis is
	# zero so the Stage cannot push a body or object with stale movement either.
	return {"axis": 0.0, "jump": false, "grab": _input_grab, "step": 0}


## Host: the Client's held Adventure defense mask, as of the last
## take_client_input() (kept out of its legacy return shape).
func client_defend() -> int:
	return _input_defend


## Host: the Client's held cannon turn (-1, 0, 1), same timing as client_defend().
func client_turn() -> int:
	return _input_turn


func publish_players(states: Array, objects: Array = [], clones: Array = [{}, {}], launch: Array = [], homing: Array = []) -> Error:
	if role != "host" or phase != "play" or _closing or remote_id == 0 or states.size() != 2:
		return ERR_UNAUTHORIZED
	player_tick += 1
	player_states = {1: states[0].duplicate(true), 2: states[1].duplicate(true)}
	object_states = objects.duplicate(true)
	clone_states = {1: (clones[0] as Dictionary).duplicate(true), 2: (clones[1] as Dictionary).duplicate(true)}
	launch_state = launch.duplicate()
	homing_state = homing.duplicate(true)
	if player_tick == 1 or player_tick % 3 == 0: # 20Hz at the existing 60Hz physics rate.
		_send_mp({"kind": "players", "load": load_id, "transition": transition_id, "phase": phase, "tick": player_tick, "states": states, "objects": objects, "clones": clones, "launch": launch, "homing": homing}, MultiplayerPeer.TRANSFER_MODE_UNRELIABLE_ORDERED, 2)
		if player_tick % 30 == 0:
			physics_trace("authoritative_step", {"states": states})
	return OK


func _whole_number(value: Variant) -> bool:
	return (value is int or value is float) and is_finite(float(value)) and value >= 0 and value <= 2147483647 and float(value) == floorf(float(value))


func _finite_pair(value: Variant) -> bool:
	if not value is Array or value.size() != 2:
		return false
	for element: Variant in value:
		if not element is int and not element is float or not is_finite(float(element)):
			return false
	return true


func _receive_players(id: int, data: Dictionary) -> void:
	if phase != "play" or _closing or data.get("phase") != "play" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		physics_trace("packet_ignored", {"reason": "session_phase_load_transition"})
		return
	if role == "host":
		# Clients submit only P2 input intents, never authoritative transforms.
		if exited[2] or coop_clear:
			return
		if data.get("generation") != respawn_generations[2]:
			return
		if id != remote_id or data.get("kind") != "player_input" or data.get("slot") != 2 or not _whole_number(data.get("sequence")) or int(data["sequence"]) != _received_input_sequence + 1:
			physics_trace("packet_ignored", {"reason": "input_sender_slot_sequence_authority"})
			return
		if data.has("position") or data.has("velocity") or data.has("grounded") or not data.get("axis") is float and not data.get("axis") is int or not is_finite(float(data["axis"])) or absf(float(data["axis"])) > 1.0 or not data.get("jump") is bool or not data.get("held", false) is bool or not data.get("door", false) is bool or not data.get("grab", false) is bool or not data.get("swap", false) is bool or not ADVENTURE_DEFENSE.valid_mask(data.get("defend", 0)) or data.get("turn", 0) not in [-1, 0, 1, -1.0, 0.0, 1.0]:
			physics_trace("packet_ignored", {"reason": "input_shape"})
			return
		if _host_inputs.size() >= MAX_INPUT_HISTORY:
			physics_trace("packet_ignored", {"reason": "input_queue_limit"})
			return
		_received_input_sequence = int(data["sequence"])
		_host_inputs.append({"sequence": _received_input_sequence, "axis": float(data["axis"]), "jump": data["jump"], "held": bool(data.get("held", false)), "door": bool(data.get("door", false)), "grab": bool(data.get("grab", false)), "swap": bool(data.get("swap", false)), "defend": int(data.get("defend", 0)), "turn": int(data.get("turn", 0))})
		_input_received_ms = Time.get_ticks_msec()
		if data["jump"] or _received_input_sequence % 30 == 0:
			physics_trace("input_accepted", {"input_seq": _received_input_sequence, "host_applied_seq": last_input_sequence})
		return
	if role != "client" or id != 1 or data.get("kind") != "players" or not _whole_number(data.get("tick")) or data["tick"] <= player_tick or not data.get("states") is Array or data["states"].size() != 2:
		physics_trace("packet_ignored", {"reason": "snapshot_sender_tick_authority"})
		return
	var incoming: Dictionary[int, Dictionary] = {}
	for state: Variant in data["states"]:
		if not state is Dictionary or not _whole_number(state.get("slot")) or int(state["slot"]) not in [1, 2] or not _finite_pair(state.get("position")) or not _finite_pair(state.get("velocity")) or not state.get("grounded") is bool or not _whole_number(state.get("input_sequence")) or not state.get("rotation") is float and not state.get("rotation") is int or not is_finite(float(state["rotation"])):
			physics_trace("packet_ignored", {"reason": "snapshot_shape", "state": state})
			return
		if not state.get("wedged") is bool or not state.get("steep") is bool or not _finite_pair(state.get("steep_normal")) or not _finite_pair(state.get("steep_direction")):
			return
		for timer: String in ["coyote", "buffer"]: # Jump timers (seconds), optional for older states.
			var value: Variant = state.get(timer, 0.0)
			if not (value is float or value is int) or not is_finite(float(value)) or float(value) < 0.0 or float(value) > 1.0:
				physics_trace("packet_ignored", {"reason": "snapshot_jump_timer"})
				return
		# W3-0 linked doors: the kept horizontal speed out of a door and the
		# passage count (optional for older states).
		var flight: Variant = state.get("flight", 0.0)
		if not (flight is float or flight is int) or not is_finite(float(flight)) or absf(float(flight)) > 5000.0 or not _whole_number(state.get("warp", 0)) or int(state.get("warp", 0)) < 0:
			physics_trace("packet_ignored", {"reason": "snapshot_door"})
			return
		if not _valid_ride(state):
			physics_trace("packet_ignored", {"reason": "snapshot_ride"})
			return
		var slot: int = int(state["slot"])
		if state.get("generation") != respawn_generations[slot] or (respawn_states.has(slot) and int(data["tick"]) < int(respawn_states[slot]["tick"])):
			return
		if slot == 2 and (int(state["input_sequence"]) < last_ack or int(state["input_sequence"]) > _input_sequence):
			return
		if incoming.has(slot):
			return
		incoming[slot] = state.duplicate(true)
	var objects: Variant = data.get("objects", [])
	if not objects is Array or (objects as Array).size() > MAX_OBJECTS:
		return
	for entry: Variant in objects:
		if not entry is Array or (entry as Array).size() not in [3, 4] or not _finite_pair([entry[0], entry[1]]) or not _whole_number(entry[2]) or int(entry[2]) > 4 or ((entry as Array).size() == 4 and not _finite_pair([entry[3], 0.0])):
			physics_trace("packet_ignored", {"reason": "snapshot_objects"})
			return
	var clones: Variant = data.get("clones", [{}, {}])
	if not clones is Array or (clones as Array).size() != 2:
		return
	for clone: Variant in clones:
		if not clone is Dictionary or (not (clone as Dictionary).is_empty() and (not _finite_pair(clone.get("position")) or not _finite_pair(clone.get("velocity")) or not clone.get("grounded") is bool or not _whole_number(clone.get("warp", 0)))):
			physics_trace("packet_ignored", {"reason": "snapshot_clones"})
			return
	var launch: Variant = data.get("launch", [])
	if not launch is Array or (launch as Array).size() > 16:
		return
	for value: Variant in launch:
		if not _whole_number(value):
			physics_trace("packet_ignored", {"reason": "snapshot_launch"})
			return
	var homing: Variant = data.get("homing", [])
	if not homing is Array or (homing as Array).size() > 12:
		return
	for entry: Variant in homing:
		if not entry is Array or (entry as Array).size() != 4 or not _whole_number(entry[0]) or not _finite_pair([entry[1], entry[2]]) or not _finite_pair([entry[3], 0.0]):
			physics_trace("packet_ignored", {"reason": "snapshot_homing"})
			return
	player_tick = int(data["tick"])
	launch_state = (launch as Array).duplicate()
	homing_state = (homing as Array).duplicate(true)
	object_states = (objects as Array).duplicate(true)
	clone_states = {1: (clones[0] as Dictionary).duplicate(true), 2: (clones[1] as Dictionary).duplicate(true)}
	player_states = incoming
	physics_trace("snapshot_applied", {"states": data["states"]})
	players_changed.emit()


## W3-1 ride state in a snapshot (optional for older states): {} or
## {id, u, dir ±1, wind}, the reboard wait (ticks) and the Graph just left.
func _valid_ride(state: Dictionary) -> bool:
	var ride: Variant = state.get("ride", {})
	if not ride is Dictionary or not state.get("left", "") is String or not _whole_number(state.get("reboard", 0)) or int(state.get("reboard", 0)) < 0 or int(state.get("reboard", 0)) > 60:
		return false
	var facing: Variant = state.get("facing", 1.0)
	if not (facing is float or facing is int) or absf(float(facing)) != 1.0:
		return false
	var data: Dictionary = ride
	if data.is_empty():
		return true
	var u: Variant = data.get("u")
	var direction: Variant = data.get("dir")
	return data.get("id") is String and edit_graphs.has(String(data["id"])) and (u is float or u is int) and is_finite(float(u)) and (direction is float or direction is int) and absf(float(direction)) == 1.0 and data.get("wind") is bool


func _reset_p2_inputs() -> void:
	input_history.clear()
	_busy_jump = false
	_host_inputs.clear()
	_input_axis = 0.0
	_input_held = false
	_input_grab = false
	_input_defend = 0
	_input_sequence = 0
	_received_input_sequence = 0
	last_input_sequence = 0
	last_ack = 0
	_input_received_ms = 0


func publish_respawn(slot: int, state: Dictionary) -> Error:
	if role != "host" or phase != "play" or _closing or remote_id == 0 or slot not in [1, 2] or exited[slot] or coop_clear:
		return ERR_UNAUTHORIZED
	if state.get("slot") != slot or state.get("generation") != respawn_generations[slot] + 1:
		return ERR_INVALID_PARAMETER
	respawn_generations[slot] += 1
	if slot == 2:
		_reset_p2_inputs()
	var packet: Dictionary = {"kind": "respawn", "load": load_id, "transition": transition_id, "phase": phase,
		"slot": slot, "generation": respawn_generations[slot], "tick": player_tick + 1, "state": state.duplicate(true)}
	respawn_states[slot] = packet
	_send_mp(packet) # Reliable channel0; movement remains 20Hz/channel2.
	return OK


func _receive_respawn(id: int, data: Dictionary) -> void:
	if role != "client" or id != 1 or _closing or phase != "play" or data.get("phase") != phase or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id or coop_clear:
		return
	if not _whole_number(data.get("slot")) or int(data["slot"]) not in [1, 2] or not _whole_number(data.get("generation")) or not _whole_number(data.get("tick")) or not data.get("state") is Dictionary:
		return
	var slot: int = int(data["slot"])
	var state: Dictionary = data["state"]
	if exited[slot] or data["generation"] <= respawn_generations[slot] or state.get("slot") != slot or state.get("generation") != data["generation"] or not _finite_pair(state.get("position")) or not _finite_pair(state.get("velocity")) or state.get("grounded") != false or (slot == 2 and state.get("input_sequence") != 0):
		return
	# JSON decodes numbers as floats; validate values rather than Array types.
	if float(state["velocity"][0]) != 0.0 or float(state["velocity"][1]) != 0.0:
		return
	if respawn_states.has(slot) and data["tick"] <= respawn_states[slot]["tick"]:
		return
	respawn_generations[slot] = int(data["generation"])
	respawn_states[slot] = data.duplicate(true)
	if slot == 2:
		_reset_p2_inputs()
	# Drop the old slot's transport state without disrupting the other player.
	player_states.erase(slot)
	respawns_changed.emit()

# ==========================================
# Shared PLAY world: items, terrain, gravity, previews, pause, joint reset
# ==========================================

## Both peers register the loaded Stage Scene's stable objects before PLAY.
func register_stage(coin_ids: Array[String], item_ids: Dictionary[String, String], stage_gravity: Vector2, coin_owners: Dictionary[String, int] = {}, limits: Dictionary = {}) -> void:
	stage_coin_ids = coin_ids.duplicate()
	stage_coin_owners = coin_owners.duplicate()
	if not limits.is_empty():
		puzzle_limits = limits.duplicate()
	stage_item_ids = item_ids.duplicate()
	default_gravity = stage_gravity if stage_gravity in GRAPH_RULES.GRAVITY_DIRECTIONS else Vector2.DOWN
	_reset_world()


func _reset_world() -> void:
	attempt_id = 0
	world_revision = 0
	gravity = default_gravity
	terrain.clear()
	items_taken.clear()
	inventories = {1: {}, 2: {}}
	previews = {1: {}, 2: {}}
	coop_paused = false
	world_changed.emit()


func _play_terrain() -> Dictionary[String, String]:
	var formulas: Dictionary[String, String] = {}
	for slot: int in [1, 2]:
		var graphs: Array = (_play_graphs.get(slot, {}) as Dictionary).get("graphs", [])
		for index: int in range(graphs.size()):
			formulas[GRAPH_RULES.graph_id(slot, index)] = String(graphs[index]["formula"])
	return formulas


## The PLAY start entry (Domain included) of one Graph id, or {}.
func play_graph(id: String) -> Dictionary:
	var owner: int = GRAPH_RULES.graph_owner(id)
	var graphs: Array = (_play_graphs.get(owner, {}) as Dictionary).get("graphs", []) if owner != 0 else []
	var index: int = GRAPH_RULES.graph_index(id)
	return (graphs[index] as Dictionary).duplicate() if index >= 0 and index < graphs.size() else {}


## Item base: a Graph's live formula with its PLAY Domain.
func _item_base(id: String) -> Dictionary:
	var entry: Dictionary = play_graph(id)
	if not entry.is_empty():
		entry["formula"] = terrain.get(id, "")
	return entry


## Host, once per PLAY after both bodies exist.
func begin_world() -> void:
	if role != "host" or phase != "play" or world_revision != 0:
		return
	terrain = _play_terrain()
	_commit_world()


func world_snapshot() -> Dictionary:
	var item_state: Dictionary = {}
	for key: String in items_taken:
		item_state[key] = items_taken[key]
	return {"kind": "world", "session": session_id, "load": load_id, "transition": transition_id, "phase": phase,
		"revision": world_revision, "attempt": attempt_id, "gravity": [gravity.x, gravity.y],
		"terrain": terrain.duplicate(), "items": item_state,
		"inventories": {"1": inventories[1].duplicate(), "2": inventories[2].duplicate()},
		"previews": {"1": previews[1].duplicate(), "2": previews[2].duplicate()}, "paused": coop_paused}


func _commit_world() -> void:
	world_revision += 1
	_send_mp(world_snapshot())
	world_changed.emit()


func _receive_world(id: int, data: Dictionary) -> void:
	if role != "client" or id != 1 or _closing or phase != "play" or data.get("phase") != phase or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if not _whole_number(data.get("revision")) or data["revision"] <= world_revision or not _whole_number(data.get("attempt")) or data["attempt"] < attempt_id:
		return
	if not _finite_pair(data.get("gravity")) or not data.get("paused") is bool or not data.get("terrain") is Dictionary or not data.get("items") is Dictionary or not data.get("inventories") is Dictionary or not data.get("previews") is Dictionary:
		return
	var new_gravity: Vector2 = Vector2(float(data["gravity"][0]), float(data["gravity"][1]))
	if new_gravity not in GRAPH_RULES.GRAVITY_DIRECTIONS:
		return
	var new_terrain: Dictionary[String, String] = {}
	var new_inventories: Dictionary[int, Dictionary] = {}
	var new_previews: Dictionary[int, Dictionary] = {}
	if (data["terrain"] as Dictionary).size() != _play_terrain().size():
		return
	for graph: Variant in data["terrain"]:
		var entry: Dictionary = play_graph(String(graph)) if graph is String else {}
		var formula: Variant = data["terrain"][graph]
		if entry.is_empty() or not formula is String:
			return
		entry["formula"] = formula
		if not GRAPH_RULES.validate_graph(entry, puzzle_limits).is_empty():
			return
		new_terrain[graph] = formula
	for slot: int in [1, 2]:
		var inventory: Variant = data["inventories"].get(str(slot))
		if not inventory is Dictionary:
			return
		var clean: Dictionary = {}
		for kind: Variant in inventory:
			if not kind is String or kind not in GRAPH_RULES.ITEM_KINDS or not _whole_number(inventory[kind]) or int(inventory[kind]) < 1 or int(inventory[kind]) > 9:
				return
			clean[kind] = int(inventory[kind])
		new_inventories[slot] = clean
		var preview: Variant = data["previews"].get(str(slot))
		if not preview is Dictionary or not _valid_preview(preview):
			return
		new_previews[slot] = preview
	var new_items: Dictionary[String, int] = {}
	for key: Variant in data["items"]:
		if not key is String or not stage_item_ids.has(key) or not _whole_number(data["items"][key]) or int(data["items"][key]) not in [1, 2]:
			return
		new_items[key] = int(data["items"][key])
	if int(data["attempt"]) > attempt_id:
		# Joint reset: drop this attempt's objectives/requests before newer packets.
		attempt_id = int(data["attempt"])
		collected_coins.clear()
		exited = {1: false, 2: false}
		coop_clear = false
		gameplay_revision = 0
		coin_revision = 0
		_edit_desired = false
		edit_requests = {1: false, 2: false}
		edit_requests_changed.emit()
		objectives_changed.emit()
		attempt_reset.emit()
	world_revision = int(data["revision"])
	gravity = new_gravity
	terrain = new_terrain
	items_taken = new_items
	inventories = new_inventories
	previews = new_previews
	coop_paused = data["paused"]
	world_changed.emit()


func _valid_preview(preview: Dictionary) -> bool:
	if preview.is_empty():
		return true
	return preview.get("item") in ["differentiate", "integrate"] and preview.get("target") is String and not play_graph(preview["target"]).is_empty() and preview.get("formula") is String and preview.get("error") is String and (preview.get("constant") is float or preview.get("constant") is int) and is_finite(float(preview["constant"]))


## Host: a real Area2D contact from the Host World picks up a field Item.
func accept_item_contact(item_key: String, slot: int) -> bool:
	if role != "host" or phase != "play" or _closing or remote_id == 0 or world_revision == 0 or slot not in [1, 2] or exited[slot] or coop_clear:
		return false
	if not stage_item_ids.has(item_key) or items_taken.has(item_key):
		return false
	items_taken[item_key] = slot # Set before sending; a same-frame second contact is ignored.
	var kind: String = stage_item_ids[item_key]
	inventories[slot][kind] = int(inventories[slot].get(kind, 0)) + 1
	_commit_world()
	return true


## Local Item intent: preview / cancel / apply (calculus) and gravity.
func request_item(action: String, item: String = "", target: String = "", constant: float = 0.0, base: String = "", direction: Vector2 = Vector2.ZERO) -> Error:
	if role not in ["host", "client"] or phase != "play" or _closing or remote_id == 0:
		return ERR_UNAUTHORIZED
	var data: Dictionary = {"kind": "item_request", "load": load_id, "transition": transition_id, "attempt": attempt_id, "action": action, "item": item, "target": target, "constant": constant, "base": base, "direction": [direction.x, direction.y]}
	if role == "host":
		return _accept_item_request(1, data)
	_send_mp(data)
	return OK


func _receive_item_request(id: int, data: Dictionary) -> void:
	if role != "host" or id != remote_id or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	_accept_item_request(2, data)


func _accept_item_request(slot: int, data: Dictionary) -> Error:
	if role != "host" or phase != "play" or coop_clear or coop_paused or exited[slot] or world_revision == 0:
		return ERR_UNAUTHORIZED
	if data.get("attempt") != attempt_id or not data.get("action") is String or not data.get("item") is String or not data.get("target") is String or not (data.get("constant") is float or data.get("constant") is int) or not data.get("base") is String or not _finite_pair(data.get("direction")):
		return ERR_INVALID_PARAMETER
	var action: String = data["action"]
	var item: String = data["item"]
	if action == "cancel":
		if not previews[slot].is_empty():
			previews[slot] = {}
			_commit_world()
		return OK
	if int(inventories[slot].get(item, 0)) <= 0:
		return ERR_UNAVAILABLE
	if action == "gravity":
		var direction: Vector2 = Vector2(float(data["direction"][0]), float(data["direction"][1]))
		if item != "gravity" or direction not in GRAPH_RULES.GRAVITY_DIRECTIONS:
			return ERR_INVALID_PARAMETER
		gravity = direction
		_consume(slot, item)
		_commit_world()
		return OK
	var target: String = data["target"]
	if item not in ["differentiate", "integrate"] or not terrain.has(target):
		return ERR_INVALID_PARAMETER
	var constant: float = float(data["constant"]) if item == "integrate" else 0.0
	var result: Dictionary = GRAPH_RULES.item_result(item, _item_base(target), constant, puzzle_limits)
	if action == "preview":
		previews[slot] = {"item": item, "target": data["target"], "constant": constant, "formula": result["formula"], "error": result["error"]}
		_commit_world()
		return OK
	if action != "apply":
		return ERR_INVALID_PARAMETER
	# The applier saw a specific base; a Graph changed meanwhile is stale.
	if data["base"] != terrain[target] or String(result["formula"]).is_empty():
		_commit_world() # Republish so the requester refreshes its preview.
		return ERR_INVALID_DATA
	terrain[target] = result["formula"]
	_consume(slot, item)
	previews[slot] = {}
	_refresh_previews()
	_commit_world()
	return OK


func _consume(slot: int, item: String) -> void:
	var count: int = int(inventories[slot].get(item, 0)) - 1
	if count > 0:
		inventories[slot][item] = count
	else:
		inventories[slot].erase(item)


## Keep other open previews consistent with the current terrain.
func _refresh_previews() -> void:
	for slot: int in [1, 2]:
		var preview: Dictionary = previews[slot]
		if preview.is_empty():
			continue
		var result: Dictionary = GRAPH_RULES.item_result(preview["item"], _item_base(preview["target"]), float(preview["constant"]), puzzle_limits)
		preview["formula"] = result["formula"]
		preview["error"] = result["error"]


## Host joint Death: one reset for both players regardless of who died.
func begin_joint_reset(reason: String) -> bool:
	if role != "host" or phase != "play" or _closing or coop_clear or world_revision == 0:
		return false
	attempt_id += 1
	terrain = _play_terrain()
	gravity = default_gravity
	items_taken.clear()
	inventories = {1: {}, 2: {}}
	previews = {1: {}, 2: {}}
	coop_paused = false
	collected_coins.clear()
	exited = {1: false, 2: false}
	coop_clear = false
	coin_revision = 0
	gameplay_revision = 0
	_commit_world() # The attempt reaches the Client before objectives/respawns.
	edit_requests = {1: false, 2: false}
	_edit_revision += 1
	_send_mp({"kind": "edit_requests", "load": load_id, "transition": transition_id, "phase": "play", "revision": _edit_revision, "p1": false, "p2": false})
	edit_requests_changed.emit()
	_commit_objectives("joint_reset", {"reason": reason})
	play_trace("joint_reset", {"attempt": attempt_id, "reason": reason})
	attempt_reset.emit()
	return true

# ==========================================
# Multiplayer Adventure edit points (B2): one Graph per point, Host-confirmed
# ==========================================

# Point IDs of the loaded zone, registered identically by both peers.
var edit_point_ids: Array[String] = []
# Host: Callable(slot: int, point: String) -> bool, a real Area contact check.
var edit_contact: Callable
# One editor per point; both players may edit different points at once (B4,
# user decision 2026-10-08). point -> editing slot / its latest complete draft.
var edit_owners: Dictionary[String, int] = {}
var edit_drafts: Dictionary[String, String] = {}
var edit_graphs: Dictionary[String, String] = {} # point -> confirmed formula
# W2-1: the confirmed Graph's role (Ctrl+Q simple / Ctrl+W electric wire).
const EDIT_ROLES: Array[String] = ["simple", "electric", "wind"] # Wind: World 3 only (W3-1).
var edit_roles: Dictionary[String, String] = {} # point -> role of the confirmed Graph
# Our own current role (Ctrl+Q / Ctrl+W), kept across zones; local only, never sent
# (user feedback 2026-10-15).
var local_edit_role: String = "simple"
var edit_revision: int = 0
var _edit_action_sequence: int = 0
var _edit_received_sequence: int = 0


func register_edit_points(ids: Array[String]) -> void:
	edit_point_ids = ids.duplicate()
	_reset_adventure_edit()


# W2-3b: the boss circuit (6-2 ↔ 6-3, layout "circuit") by edit point index,
# for this Stage run. Both peers keep it the same way, so a circuit zone starts
# with the same Graphs on both without a message. A zone without "circuit"
# (another Stage, or its start) forgets it.
var circuit_memory: Dictionary = {} # "index" -> {formula, role}
const RESTORE_PRESSES: int = 8 # F presses at a broken wire's pencil bring it back.
# Host: Callable(slot: int, point: String) -> bool, at the spot under the tower.
var restore_contact: Callable


func _circuit_index(point: String) -> String:
	return point.get_slice("/", 2)


func _load_circuit() -> void:
	if not ADVENTURE_RULES.zone_layout(adventure_zone_id()).get("circuit", false):
		circuit_memory.clear()
		return
	for point: String in edit_point_ids:
		var memory: Dictionary = circuit_memory.get(_circuit_index(point), {})
		if not memory.is_empty():
			edit_graphs[point] = String(memory["formula"])
			edit_roles[point] = String(memory["role"])
	adventure_edit_changed.emit()


func _remember_circuit(_point: String = "") -> void:
	if not ADVENTURE_RULES.zone_layout(adventure_zone_id()).get("circuit", false):
		return
	for point: String in edit_point_ids: # Host commits and Client states alike.
		if edit_graphs.has(point):
			circuit_memory[_circuit_index(point)] = {"formula": edit_graphs[point], "role": edit_roles.get(point, "simple")}
		else:
			circuit_memory.erase(_circuit_index(point))


## Host: an insulating orb hit this wire. The Graph stays (drawn dark, no
## power, user feedback 2026-10-16) but is marked broken in the boss state;
## F presses under the tower it fed mend it (no redrawing in 6-3).
func erase_circuit_wire(point: String) -> void:
	if role != "host" or not edit_graphs.has(point) or not boss_state.has("broken"):
		return
	boss_state["broken"][point] = 0
	commit_boss()


var _practiced: Dictionary = {} # Points whose practice break already happened (this zone).


## Host, 6-2 (user 2026-10-18): a point marked "practice_break" breaks once
## when first confirmed as a wire. A fight-less boss state (state "defeated")
## carries the broken list, so the 6-3 repair code works unchanged.
func _practice_break(point: String) -> bool:
	if role != "host" or _practiced.has(point) or ADVENTURE_RULES.section_a_only:
		return false # Older steps (section A only) keep the 6-2 they were written for.
	for entry: Dictionary in ADVENTURE_RULES.zone_layout(adventure_zone_id()).get("edit_points", []):
		if String(entry.get("id", "")) == point and bool(entry.get("practice_break", false)):
			_practiced[point] = true
			if boss_state.is_empty():
				boss_state = {"state": "defeated", "start": 0, "hp": 0, "phase2": 0, "ready": [0, 0, 0], "shots": [], "arrows": [], "downed": [], "hit": [0, 0], "broken": {}}
			boss_state["broken"][point] = 0
			return true
	return false


## T3-A1 (user 2026-10-22): Backspace sends both players back to the last lit
## flag (else the zone start). The Client only asks; the Host runs it as a
## joint death (objects and the flag snapshot reset the same way).
func request_adventure_restart() -> Error:
	if role not in ["host", "client"] or _closing or remote_id == 0 or phase != "play" or game_mode != "adventure" or adventure_clear:
		return ERR_UNAUTHORIZED
	if role == "client":
		_send_mp({"kind": "adv_restart", "load": load_id, "transition": transition_id, "deaths": adventure_deaths})
	else:
		adventure_restart_requested.emit()
	return OK


func _receive_adventure_restart(id: int, data: Dictionary) -> void:
	if role != "host" or id != remote_id or _closing or phase != "play" or game_mode != "adventure" or adventure_clear:
		return
	if data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if not _whole_number(data.get("deaths")) or int(data["deaths"]) != adventure_deaths:
		return # A request from before a joint death/restart cannot reset the new attempt.
	adventure_restart_requested.emit()


## F at a broken wire's pencil (the Client asks; the Host checks the contact).
func request_restore(point: String) -> Error:
	if role not in ["host", "client"] or _closing or remote_id == 0 or phase != "play" or game_mode != "adventure":
		return ERR_UNAUTHORIZED
	if role == "client":
		_send_mp({"kind": "adv_restore", "load": load_id, "transition": transition_id, "point": point})
		return OK
	return OK if _restore_press(1, point) else ERR_BUSY


func _restore_press(slot: int, point: Variant) -> bool:
	if role != "host" or not point is String or not (boss_state.get("broken", {}) as Dictionary).has(point):
		return false
	if not restore_contact.is_valid() or not restore_contact.call(slot, point):
		return false
	var presses: int = int(boss_state["broken"][point]) + 1
	if presses < RESTORE_PRESSES:
		boss_state["broken"][point] = presses
		commit_boss()
		return true
	(boss_state["broken"] as Dictionary).erase(point)
	commit_boss()
	return true


func _reset_adventure_edit() -> void:
	edit_owners.clear()
	edit_drafts.clear()
	edit_graphs.clear()
	edit_roles.clear()
	edit_revision = 0
	_edit_action_sequence = 0
	_edit_received_sequence = 0
	_load_circuit() # A circuit zone starts with the remembered Graphs (any reset, W2-3b).
	adventure_edit_changed.emit()


## The point this slot is editing, or "" (a player edits one point at a time).
func editing_point(slot: int) -> String:
	for point: String in edit_owners:
		if edit_owners[point] == slot:
			return point
	return ""


func is_editing(slot: int) -> bool:
	return not editing_point(slot).is_empty()


## Local intent: open / draft / confirm / cancel. The Host validates and decides.
func request_adventure_edit(action: String, point: String, formula: String = "", edit_role: String = "simple") -> Error:
	if role not in ["host", "client"] or _closing or remote_id == 0 or phase != "play" or game_mode != "adventure":
		return ERR_UNAUTHORIZED
	_edit_action_sequence += 1
	var data: Dictionary = {"kind": "adv_edit", "load": load_id, "transition": transition_id, "sequence": _edit_action_sequence, "action": action, "point": point, "formula": formula, "role": edit_role}
	if role == "client":
		_send_mp(data)
		return OK
	return _accept_adventure_edit(1, data)


func _accept_adventure_edit(slot: int, data: Dictionary) -> Error:
	if role != "host" or phase != "play" or game_mode != "adventure" or _closing:
		return ERR_UNAUTHORIZED
	var point: Variant = data.get("point")
	var formula: Variant = data.get("formula")
	if not point is String or point not in edit_point_ids or not formula is String:
		return ERR_INVALID_PARAMETER
	var mine: bool = edit_owners.get(point, 0) == slot
	match data.get("action"):
		"open":
			if edit_owners.has(point) or is_editing(slot) or not edit_contact.is_valid() or not edit_contact.call(slot, point):
				return ERR_BUSY # Point in use, already editing, or not on the point.
			edit_owners[point] = slot
			edit_drafts[point] = edit_graphs.get(point, "")
		"draft":
			if not mine or (not formula.is_empty() and not ADVENTURE_RULES.validate_formula(formula).is_empty()):
				return ERR_UNAUTHORIZED
			if edit_drafts.get(point, "") == formula:
				return OK
			edit_drafts[point] = formula
		"confirm":
			if not mine or not ADVENTURE_RULES.validate_formula(formula).is_empty():
				return ERR_UNAUTHORIZED # Incomplete formulas never close the editor.
			var new_role: Variant = data.get("role", "simple")
			if new_role not in EDIT_ROLES or (new_role == "wind" and ADVENTURE_RULES.world_of(selected_stage) < 3):
				return ERR_INVALID_PARAMETER
			if point.contains("/cannon/"):
				if formula not in ADVENTURE_RULES.cannon_formulas():
					return ERR_UNAUTHORIZED # Cannons take only their button functions.
				cannon_settings[int(point.get_slice("/", 2))]["fn"] = formula
				_commit_cannons()
				new_role = "simple"
			edit_graphs[point] = formula.strip_edges()
			edit_roles[point] = new_role
			_remember_circuit(point)
			if (boss_state.get("broken", {}) as Dictionary).has(point):
				(boss_state["broken"] as Dictionary).erase(point) # Drawn anew (6-2): no longer broken.
				commit_boss()
			if new_role == "electric" and _practice_break(point):
				commit_boss() # 6-2: the faulty tower breaks it once (repair practice).
			edit_owners.erase(point)
			edit_drafts.erase(point)
		"cancel":
			if not mine:
				return ERR_UNAUTHORIZED
			edit_owners.erase(point) # Only the draft is discarded; the confirmed Graph stays.
			edit_drafts.erase(point)
		_:
			return ERR_INVALID_PARAMETER
	_commit_adventure_edit()
	return OK


func _commit_adventure_edit() -> void:
	_remember_circuit()
	edit_revision += 1
	_send_mp({"kind": "adv_edit_state", "load": load_id, "transition": transition_id, "revision": edit_revision, "owners": edit_owners.duplicate(), "drafts": edit_drafts.duplicate(), "graphs": edit_graphs.duplicate(), "roles": edit_roles.duplicate()})
	play_trace("adventure_edit", {"owners": edit_owners.duplicate(), "drafts": edit_drafts.duplicate(), "graphs": edit_graphs.duplicate(), "roles": edit_roles.duplicate()})
	adventure_edit_changed.emit()


func _receive_adventure_edit(id: int, data: Dictionary) -> void:
	if _closing or phase != "play" or game_mode != "adventure" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if role == "host":
		if id != remote_id or data.get("kind") != "adv_edit" or not _whole_number(data.get("sequence")) or int(data["sequence"]) <= _edit_received_sequence:
			return
		_edit_received_sequence = int(data["sequence"])
		_accept_adventure_edit(2, data)
		return
	if role != "client" or id != 1 or data.get("kind") != "adv_edit_state":
		return
	if not _whole_number(data.get("revision")) or int(data["revision"]) <= edit_revision:
		return
	if not data.get("owners") is Dictionary or not data.get("drafts") is Dictionary or not data.get("graphs") is Dictionary or not data.get("roles") is Dictionary:
		return
	var owners: Dictionary[String, int] = {}
	var slots: Array[int] = []
	for key: Variant in data["owners"]:
		var value: Variant = data["owners"][key]
		if not key is String or key not in edit_point_ids or not _whole_number(value) or int(value) not in [1, 2] or int(value) in slots:
			return # Unknown point, bad slot, or one player on two points.
		slots.append(int(value))
		owners[key] = int(value)
	var drafts: Dictionary[String, String] = {}
	for key: Variant in data["drafts"]:
		var value: Variant = data["drafts"][key]
		if not key is String or not owners.has(key) or not value is String or (not value.is_empty() and not ADVENTURE_RULES.validate_formula(value).is_empty()):
			return
		drafts[key] = value
	var graphs: Dictionary[String, String] = {}
	for key: Variant in data["graphs"]:
		var value: Variant = data["graphs"][key]
		if not key is String or key not in edit_point_ids or not value is String or not ADVENTURE_RULES.validate_formula(value).is_empty():
			return
		graphs[key] = value
	var roles: Dictionary[String, String] = {}
	for key: Variant in data["roles"]:
		var value: Variant = data["roles"][key]
		if not key is String or not graphs.has(key) or value not in EDIT_ROLES:
			return # A role only for a confirmed Graph.
		roles[key] = value
	edit_revision = int(data["revision"])
	edit_owners = owners
	edit_drafts = drafts
	edit_graphs = graphs
	edit_roles = roles
	_remember_circuit()
	adventure_edit_changed.emit()

# ==========================================
# Multiplayer Adventure zones (B4): doors, checkpoint deaths, Stage Clear
# ==========================================

const ADVENTURE_CLEAR_MS: int = 3000 # Stage Clear banner before Stage Select.
# Developer mode (user decision 2026-10-09): the Host alone turns it on/off;
# hits (arrows, lasers) never kill, falls and spikes still do. Not saved.
var dev_mode: bool = false


func set_dev_mode(value: bool) -> Error:
	if role != "host" or _closing:
		return ERR_UNAUTHORIZED
	if dev_mode != value:
		dev_mode = value
		_confirm_mp()
	return OK


## Developer mode (user decision 2026-10-09): the Host jumps both players to
## any zone with content as a fresh Stage entry. A boss zone needs the cannons
## set in the zone before it, so it cannot be a jump target.
func can_dev_jump(stage: int, zone: int) -> bool:
	return role == "host" and dev_mode and not _closing and game_mode == "adventure" and phase in ["play", "stage_select"] and ADVENTURE_RULES.has_content(stage) and zone >= 1 and zone <= ADVENTURE_RULES.zone_count(stage) and not (zone == ADVENTURE_RULES.ZONES_PER_STAGE and ADVENTURE_RULES.is_boss_stage(stage) and stage != 9) # 9-3 needs nothing from 9-2 (user request 2026-10-18).


func dev_jump(stage: int, zone: int) -> Error:
	if not can_dev_jump(stage, zone):
		return ERR_UNAUTHORIZED
	selected_stage = stage
	_begin_stage_load(zone)
	return OK
var adventure_zone: int = 1 # Checkpoint zone of selected_stage (1..3).
var adventure_deaths: int = 0 # Joint checkpoint respawns in this zone.
var adventure_flag: int = -1 # Last flag both reached in this zone (-1 = the zone start; D2 2026-10-18).
var adventure_clear: bool = false
var adventure_zone_revision: int = 0
var _adventure_clear_deadline: int = 0


func adventure_zone_id() -> String:
	return "%d-%d" % [selected_stage, adventure_zone]


func _reset_adventure_zone() -> void:
	clone_states.clear() # W3-3: a new zone starts without clones (and W3-2 objects).
	object_states.clear()
	launch_state.clear()
	homing_state.clear()
	adventure_deaths = 0
	adventure_flag = -1
	adventure_clear = false
	adventure_zone_revision = 0
	_adventure_clear_deadline = 0
	boss_state = {} # Every zone load starts without a fight (the 3-3 Stage starts it).
	_practiced.clear()
	adventure_zone_changed.emit()
	adventure_boss_changed.emit()


## Host: a body really entered the door Area. It waits inside; when both are
## in (U03), the next zone loads behind a fade, or x-3 clears the Stage.
func accept_adventure_exit(slot: int) -> bool:
	if role != "host" or phase != "play" or game_mode != "adventure" or _closing or remote_id == 0 or slot not in [1, 2] or exited[slot] or adventure_clear:
		return false
	exited[slot] = true
	var both: bool = exited[1] and exited[2]
	if both and adventure_zone >= ADVENTURE_RULES.zone_count(selected_stage):
		adventure_clear = true
		adventure_unlocked = ADVENTURE_PROGRESS.record_clear(selected_stage, adventure_progress_path)
		_adventure_clear_deadline = Time.get_ticks_msec() + ADVENTURE_CLEAR_MS
	_commit_adventure_zone("exit")
	if both and not adventure_clear:
		_begin_zone_load(adventure_zone + 1)
	return true


## Host joint death (fall / trap): both restart at this zone's start, the one
## waiting in the door too (U04). Confirmed Graphs stay; an open edit closes
## (its draft is discarded like a cancel). The Stage then publishes respawns.
func begin_adventure_death(reason: String) -> bool:
	if role != "host" or phase != "play" or game_mode != "adventure" or _closing or remote_id == 0 or adventure_clear:
		return false
	exited = {1: false, 2: false}
	adventure_deaths += 1
	drop_device_holds() # W2-2: a held preview is dropped; applied values stay.
	if not edit_owners.is_empty():
		edit_owners.clear() # Open edits close; drafts are discarded like a cancel.
		edit_drafts.clear()
		_commit_adventure_edit()
	_commit_adventure_zone(reason) # Reaches the Client before the respawns.
	return true


## Host: next checkpoint zone through the same fade/load barrier as entry.
func _begin_zone_load(zone: int) -> void:
	adventure_zone = zone
	load_id += 1
	transition_id += 1
	loaded.clear()
	load_error = ""
	_set_phase("stage_fade_out")


## Host: both bodies reached flag `index` (D2, user decision 2026-10-18): a joint
## death now restarts both there. Flags only move forward within a zone.
func set_adventure_flag(index: int) -> bool:
	if role != "host" or phase != "play" or game_mode != "adventure" or _closing or index <= adventure_flag or adventure_clear:
		return false
	adventure_flag = index
	_commit_adventure_zone("flag")
	return true


## Host: the levers as they were when the flag was reached (a joint death there).
func restore_levers(levers: Dictionary) -> void:
	if role != "host" or levers.is_empty():
		return
	device_state["levers"] = levers.duplicate(true)
	_commit_devices()


func _commit_adventure_zone(event: String) -> void:
	adventure_zone_revision += 1
	_send_mp({"kind": "adv_zone", "load": load_id, "transition": transition_id, "revision": adventure_zone_revision, "zone": adventure_zone,
		"p1_exited": exited[1], "p2_exited": exited[2], "deaths": adventure_deaths, "clear": adventure_clear, "flag": adventure_flag})
	play_trace("adventure_zone", {"event": event, "zone": adventure_zone, "exited": exited.duplicate(), "deaths": adventure_deaths, "clear": adventure_clear, "flag": adventure_flag})
	adventure_zone_changed.emit()


func _receive_adventure_zone(id: int, data: Dictionary) -> void:
	if role != "client" or id != 1 or _closing or phase != "play" or game_mode != "adventure" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if not _whole_number(data.get("revision")) or int(data["revision"]) <= adventure_zone_revision or not _whole_number(data.get("zone")) or int(data["zone"]) != adventure_zone:
		return
	if not data.get("p1_exited") is bool or not data.get("p2_exited") is bool or not data.get("clear") is bool or not _whole_number(data.get("deaths")) or int(data["deaths"]) < adventure_deaths:
		return
	var died: bool = int(data["deaths"]) > adventure_deaths
	# Exits only end through a death; Clear needs both inside the last zone.
	if not died and ((exited[1] and not data["p1_exited"]) or (exited[2] and not data["p2_exited"])):
		return
	if data["clear"] != (data["p1_exited"] and data["p2_exited"] and adventure_zone >= ADVENTURE_RULES.zone_count(selected_stage)) or (adventure_clear and not data["clear"]):
		return
	var flag: Variant = data.get("flag", -1)
	if not (flag is int or flag is float) or float(flag) != floorf(float(flag)) or int(flag) < -1 or int(flag) > 16:
		return # -1 = no flag yet (_whole_number takes no negatives).
	adventure_zone_revision = int(data["revision"])
	adventure_deaths = int(data["deaths"])
	adventure_flag = int(flag)
	exited = {1: data["p1_exited"], 2: data["p2_exited"]}
	adventure_clear = data["clear"]
	adventure_zone_changed.emit()


# ==========================================
# Multiplayer Adventure arrows (B5): Host-decided shield blocks
# ==========================================

## Host: a defender's shield stopped this arrow. Arrows themselves follow the
## shared Host-tick timetable on both peers; only blocks need a message (hits
## arrive as a joint death through adv_zone + respawn).
func publish_arrow_block(arrow_id: int) -> void:
	if role != "host" or phase != "play" or game_mode != "adventure" or _closing or remote_id == 0:
		return
	_send_mp({"kind": "adv_block", "load": load_id, "transition": transition_id, "id": arrow_id})
	arrow_blocked.emit(arrow_id)


func _receive_arrow_block(id: int, data: Dictionary) -> void:
	if role != "client" or id != 1 or _closing or phase != "play" or game_mode != "adventure" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if not _whole_number(data.get("id")):
		return
	arrow_blocked.emit(int(data["id"]))

# ==========================================
# Multiplayer Adventure devices (W2-0, docs/multi_adventure_world2.md): levers,
# pressure plates and gates. The Host decides everything (a lever toggles on a
# real contact, a plate is on while a body stands on it, a gate opens by its
# rule and waits to close while a body is inside) and broadcasts the whole
# state when it changes. Levers survive a joint death (user decision
# 2026-10-14); a zone load starts all off.
# ==========================================

var device_levers: Array[String] = [] # Lever / plate ids of the loaded zone,
var device_plates: Array[String] = [] # registered identically by both peers.
var device_gate_count: int = 0
# W2-2: dials {id: {value, min, max, step}}, repairs {id: {f, v}} (v = the
# broken coefficient), A/B Graph count. "pending" = a held device's preview
# {id: {slot, value | f, v}}, shown on both screens (user decision 2026-10-14).
var device_dials: Dictionary = {}
var device_repairs: Dictionary = {}
var device_phase_count: int = 0
var device_state: Dictionary = {"levers": {}, "plates": {}, "gates": [], "dials": {}, "repairs": {}, "phases": [], "pending": {}}
var device_revision: int = 0
# Host: Callable(slot: int, lever: String) -> bool, a real Area contact check.
var lever_contact: Callable
# Host: Callable(slot: int, device: String) -> bool for dials and repairs.
var device_contact: Callable


func register_devices(levers: Array[String], plates: Array[String], gate_count: int, dials: Dictionary = {}, repairs: Dictionary = {}, phase_count: int = 0) -> void:
	device_levers = levers.duplicate()
	device_plates = plates.duplicate()
	device_gate_count = gate_count
	device_dials = dials.duplicate(true)
	device_repairs = repairs.duplicate(true)
	device_phase_count = phase_count
	_reset_devices()


func _reset_devices() -> void:
	var lever_state: Dictionary = {}
	for id: String in device_levers:
		lever_state[id] = false
	var plate_state: Dictionary = {}
	for id: String in device_plates:
		plate_state[id] = false
	var gate_state: Array = []
	gate_state.resize(device_gate_count)
	gate_state.fill(false)
	var dial_state: Dictionary = {}
	for id: String in device_dials:
		dial_state[id] = float(device_dials[id]["value"])
	var repair_state: Dictionary = {}
	for id: String in device_repairs:
		repair_state[id] = {"f": String(device_repairs[id]["f"]), "v": float(device_repairs[id]["v"])}
	var phase_state: Array = []
	phase_state.resize(device_phase_count)
	phase_state.fill(false)
	device_state = {"levers": lever_state, "plates": plate_state, "gates": gate_state, "dials": dial_state, "repairs": repair_state, "phases": phase_state, "pending": {}}
	device_revision = 0
	adventure_devices_changed.emit()


## F held at a dial / repair device: "hold" sends the preview (on change),
## "release" applies it, "cancel" drops it. The Host checks the contact and
## the value; one holder per device.
func request_device(device: String, action: String, value: float = 0.0, f: String = "") -> Error:
	if role not in ["host", "client"] or _closing or remote_id == 0 or phase != "play" or game_mode != "adventure":
		return ERR_UNAUTHORIZED
	var data: Dictionary = {"kind": "adv_device", "load": load_id, "transition": transition_id, "device": device, "action": action, "value": value, "f": f}
	if role == "client":
		_send_mp(data)
		return OK
	return OK if _adjust_device(1, data) else ERR_BUSY


func _adjust_device(slot: int, data: Dictionary) -> bool:
	var id: Variant = data.get("device")
	var action: Variant = data.get("action")
	var value: Variant = data.get("value")
	if role != "host" or phase != "play" or not id is String or not (device_dials.has(id) or device_repairs.has(id)) or action not in ["hold", "release", "cancel"]:
		return false
	if not (value is float or value is int) or not is_finite(float(value)):
		return false
	var pending: Dictionary = device_state["pending"]
	var owner: int = int(pending.get(id, {}).get("slot", 0))
	if action == "cancel":
		if owner != slot:
			return false
		pending.erase(id)
		_commit_devices()
		return true
	if owner != 0 and owner != slot:
		return false # Someone else holds it.
	if action == "release" and owner != slot:
		return false
	if not device_contact.is_valid() or not device_contact.call(slot, id):
		if action == "release":
			pending.erase(id) # Pushed off the device (Codex review W2-2): dropped, never applied.
			_commit_devices()
		return false
	var entry: Dictionary = {"slot": slot}
	if device_dials.has(id):
		var dial: Dictionary = device_dials[id]
		var steps: float = (float(value) - float(dial["min"])) / float(dial["step"])
		if float(value) < float(dial["min"]) - 0.001 or float(value) > float(dial["max"]) + 0.001 or absf(steps - roundf(steps)) > 0.01:
			return false
		entry["value"] = float(value)
	else:
		if data.get("f") not in ADVENTURE_RULES.REPAIR_FUNCS or absf(float(value)) > ADVENTURE_RULES.REPAIR_LIMIT:
			return false
		entry["f"] = String(data["f"])
		entry["v"] = float(value)
	if action == "hold":
		pending[id] = entry
	else:
		pending.erase(id)
		if device_dials.has(id):
			device_state["dials"][id] = entry["value"]
		else:
			device_state["repairs"][id] = {"f": entry["f"], "v": entry["v"]}
	_commit_devices()
	return true


## Host on a joint death: held previews are dropped (applied values stay).
func drop_device_holds() -> void:
	if role == "host" and not (device_state["pending"] as Dictionary).is_empty():
		device_state["pending"] = {}
		_commit_devices()


## F at a lever: the Client asks, the Host checks the contact and toggles it.
func request_lever(lever: String) -> Error:
	if role not in ["host", "client"] or _closing or remote_id == 0 or phase != "play" or game_mode != "adventure" or lever not in device_levers:
		return ERR_UNAUTHORIZED
	if role == "client":
		_send_mp({"kind": "adv_lever", "load": load_id, "transition": transition_id, "lever": lever})
		return OK
	return OK if _toggle_lever(1, lever) else ERR_BUSY


func _toggle_lever(slot: int, lever: String) -> bool:
	if role != "host" or phase != "play" or lever not in device_levers or not lever_contact.is_valid() or not lever_contact.call(slot, lever):
		return false
	device_state["levers"][lever] = not bool(device_state["levers"][lever])
	_commit_devices()
	return true


## Host, every step: plate, gate and A/B states from the Stage; sent only on change.
func set_device_inputs(plates: Dictionary, gates: Array, phases: Array = []) -> void:
	if role != "host" or phase != "play":
		return
	if plates == device_state["plates"] and gates == device_state["gates"] and phases == device_state["phases"]:
		return
	device_state["plates"] = plates.duplicate()
	device_state["gates"] = gates.duplicate()
	device_state["phases"] = phases.duplicate()
	_commit_devices()


func _commit_devices() -> void:
	device_revision += 1
	_send_mp({"kind": "adv_devices", "load": load_id, "transition": transition_id, "revision": device_revision, "devices": device_state.duplicate(true)})
	play_trace("adventure_devices", device_state.duplicate(true))
	adventure_devices_changed.emit()


func _valid_repair(value: Variant) -> bool:
	return value is Dictionary and value.get("f") in ADVENTURE_RULES.REPAIR_FUNCS and (value.get("v") is float or value.get("v") is int) and is_finite(float(value["v"])) and absf(float(value["v"])) <= ADVENTURE_RULES.REPAIR_LIMIT


func _receive_devices(id: int, data: Dictionary) -> void:
	if _closing or phase != "play" or game_mode != "adventure" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if data.get("kind") == "adv_lever":
		if role == "host" and id == remote_id and data.get("lever") is String:
			_toggle_lever(2, data["lever"])
		return
	if data.get("kind") == "adv_device":
		if role == "host" and id == remote_id:
			_adjust_device(2, data)
		return
	if role != "client" or id != 1 or data.get("kind") != "adv_devices" or not _whole_number(data.get("revision")) or int(data["revision"]) <= device_revision:
		return
	var raw: Variant = data.get("devices")
	if not raw is Dictionary or not raw.get("levers") is Dictionary or not raw.get("plates") is Dictionary or not raw.get("gates") is Array:
		return
	if not raw.get("dials") is Dictionary or not raw.get("repairs") is Dictionary or not raw.get("phases") is Array or not raw.get("pending") is Dictionary:
		return
	var next: Dictionary = {"levers": {}, "plates": {}, "gates": [], "dials": {}, "repairs": {}, "phases": [], "pending": {}}
	for group: String in ["levers", "plates"]:
		var ids: Array[String] = device_levers if group == "levers" else device_plates
		if (raw[group] as Dictionary).size() != ids.size():
			return
		for key: Variant in raw[group]:
			if not key is String or key not in ids or not raw[group][key] is bool:
				return
			next[group][key] = raw[group][key]
	if (raw["gates"] as Array).size() != device_gate_count:
		return
	for value: Variant in raw["gates"]:
		if not value is bool:
			return
		next["gates"].append(value)
	if (raw["dials"] as Dictionary).size() != device_dials.size() or (raw["repairs"] as Dictionary).size() != device_repairs.size() or (raw["phases"] as Array).size() != device_phase_count:
		return
	for key: Variant in raw["dials"]:
		var value: Variant = raw["dials"][key]
		if not key is String or not device_dials.has(key) or not (value is float or value is int) or not is_finite(float(value)):
			return
		next["dials"][key] = float(value)
	for key: Variant in raw["repairs"]:
		var value: Variant = raw["repairs"][key]
		if not key is String or not device_repairs.has(key) or not _valid_repair(value):
			return
		next["repairs"][key] = {"f": String(value["f"]), "v": float(value["v"])}
	for value: Variant in raw["phases"]:
		if not value is bool:
			return
		next["phases"].append(value)
	for key: Variant in raw["pending"]:
		var value: Variant = raw["pending"][key]
		if not key is String or not value is Dictionary or not _whole_number(value.get("slot")) or int(value["slot"]) not in [1, 2]:
			return
		if device_dials.has(key) and (value.get("value") is float or value.get("value") is int) and is_finite(float(value["value"])):
			next["pending"][key] = {"slot": int(value["slot"]), "value": float(value["value"])}
		elif device_repairs.has(key) and _valid_repair(value):
			next["pending"][key] = {"slot": int(value["slot"]), "f": String(value["f"]), "v": float(value["v"])}
		else:
			return
	device_revision = int(data["revision"])
	device_state = next
	adventure_devices_changed.emit()

# ==========================================
# Multiplayer Adventure cannons (B6): function + angle per cannon, kept from
# 3-2 into 3-3 for the whole Stage run; the Host decides and broadcasts.
# ==========================================

# Cannons hang under the 3-2 catwalk and start aiming straight down (270°).
const CANNON_START_ANGLE: float = 270.0
var cannon_settings: Dictionary[int, Dictionary] = {1: {"fn": "", "angle": CANNON_START_ANGLE}, 2: {"fn": "", "angle": CANNON_START_ANGLE}, 3: {"fn": "", "angle": CANNON_START_ANGLE}}
var cannon_revision: int = 0


func _reset_cannons() -> void:
	for cannon: int in [1, 2, 3]:
		cannon_settings[cannon] = {"fn": "", "angle": CANNON_START_ANGLE}
	adventure_cannons_changed.emit()


## Host: rotate a cannon (degrees, math direction). Only with a function set
## and while nobody edits it (U32); the Stage checks the lever contact.
func turn_cannon(cannon: int, degrees: float) -> bool:
	if role != "host" or phase != "play" or game_mode != "adventure" or not cannon_settings.has(cannon) or str(cannon_settings[cannon]["fn"]).is_empty():
		return false
	for point: String in edit_owners:
		if point.ends_with("/cannon/%d" % cannon):
			return false
	cannon_settings[cannon]["angle"] = fposmod(float(cannon_settings[cannon]["angle"]) + degrees, 360.0)
	adventure_cannons_changed.emit()
	return true


func _commit_cannons() -> void:
	if role != "host":
		return
	cannon_revision += 1
	var settings: Array = []
	for cannon: int in [1, 2, 3]:
		settings.append({"fn": cannon_settings[cannon]["fn"], "angle": cannon_settings[cannon]["angle"]})
	_send_mp({"kind": "adv_cannon", "load": load_id, "transition": transition_id, "revision": cannon_revision, "settings": settings})
	adventure_cannons_changed.emit()


## Host: send the angles while a lever is turned (the Stage calls it at 20 Hz).
func commit_cannons() -> void:
	_commit_cannons()


func _receive_cannons(id: int, data: Dictionary) -> void:
	if role != "client" or id != 1 or _closing or phase != "play" or game_mode != "adventure" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if not _whole_number(data.get("revision")) or int(data["revision"]) <= cannon_revision or not data.get("settings") is Array or data["settings"].size() != 3:
		return
	var next: Dictionary[int, Dictionary] = {}
	for index: int in range(3):
		var entry: Variant = data["settings"][index]
		if not entry is Dictionary or not entry.get("fn") is String or not (entry.get("angle") is float or entry.get("angle") is int) or not is_finite(float(entry["angle"])):
			return
		if not str(entry["fn"]).is_empty() and entry["fn"] not in ADVENTURE_RULES.cannon_formulas():
			return
		next[index + 1] = {"fn": entry["fn"], "angle": fposmod(float(entry["angle"]), 360.0)}
	cannon_revision = int(data["revision"])
	cannon_settings = next
	adventure_cannons_changed.emit()

# ==========================================
# Multiplayer Adventure boss (B6b, 3-3): the Host decides aimed arrows, cannon
# shots, HP and the death choice; the timetable itself follows the Host tick.
# boss_state = {state: fight/choice/defeated, start, hp, phase2 (tick the boss
# entered phase 2, 0 = not yet), ready[3] (tick each cannon can fire again),
# shots[] (cut = boss-hit path index or -1), arrows[], downed[] (slots lying
# as hard X-marked bodies until the boss falls), hit[2] (last hit tick per
# slot, for the hit flash)}
# ==========================================

const ADVENTURE_BOSS: GDScript = preload("res://scripts/adventure_boss.gd")
var boss_state: Dictionary = {}
var boss_revision: int = 0


## Host: a fresh fight (entry or "continue here" after a death): full HP,
## loaded cannons, the grace time again from `start`.
func reset_boss(start: int) -> void:
	if role != "host":
		return
	var broken: Dictionary = (boss_state.get("broken", {}) as Dictionary).duplicate() # W2-3b: wires stay broken.
	boss_state = {"state": "fight", "start": start, "hp": ADVENTURE_BOSS.HP, "phase2": 0, "ready": [0, 0, 0], "shots": [], "arrows": [], "downed": [], "hit": [0, 0], "broken": broken}
	commit_boss()


func commit_boss() -> void:
	if role != "host":
		return
	boss_revision += 1
	_send_mp({"kind": "adv_boss", "load": load_id, "transition": transition_id, "revision": boss_revision, "boss": boss_state})
	adventure_boss_changed.emit()


## Keys 1·2·3 (U34): the Host alone checks the reload and fires.
func request_fire(cannon: int) -> Error:
	if phase != "play" or game_mode != "adventure" or _closing or cannon not in [1, 2, 3] or (not boss_state.is_empty() and boss_state.get("state") != "fight"):
		return ERR_UNAVAILABLE # No boss here: the Stage decides (W3-4a launchers).
	if role == "host":
		boss_fire_requested.emit(1, cannon)
	else:
		_send_mp({"kind": "adv_fire", "load": load_id, "transition": transition_id, "cannon": cannon})
	return OK


## Host after a boss-fight death: back to 3-2 (cannons kept, U34).
func boss_retreat() -> Error:
	if role != "host" or phase != "play" or game_mode != "adventure" or _closing or adventure_zone != ADVENTURE_RULES.ZONES_PER_STAGE or boss_state.get("state") != "choice":
		return ERR_UNAUTHORIZED
	_begin_zone_load(adventure_zone - 1)
	return OK


func _receive_boss(id: int, data: Dictionary) -> void:
	if _closing or phase != "play" or game_mode != "adventure" or data.get("session") != session_id or data.get("load") != load_id or data.get("transition") != transition_id:
		return
	if data.get("kind") == "adv_fire":
		if role == "host" and id == remote_id and _whole_number(data.get("cannon")) and int(data["cannon"]) in [1, 2, 3]:
			boss_fire_requested.emit(2, int(data["cannon"]))
		return
	if data.get("kind") == "adv_restore":
		if role == "host" and id == remote_id:
			_restore_press(2, data.get("point"))
		return
	if role != "client" or id != 1 or data.get("kind") != "adv_boss" or not _whole_number(data.get("revision")) or int(data["revision"]) <= boss_revision:
		return
	var next: Variant = _valid_boss(data.get("boss"))
	if next == null:
		return
	boss_revision = int(data["revision"])
	boss_state = next
	adventure_boss_changed.emit()


## Client: a well-formed Host boss state (numbers as ints, vectors as arrays).
func _valid_boss(value: Variant) -> Variant:
	if not value is Dictionary:
		return null
	var raw: Dictionary = value
	if raw.get("state") not in ["fight", "choice", "defeated"] or not _whole_number(raw.get("start")) or not _whole_number(raw.get("hp")) or int(raw["hp"]) < 0 or int(raw["hp"]) > ADVENTURE_BOSS.HP:
		return null
	if not raw.get("ready") is Array or raw["ready"].size() != 3 or not raw.get("shots") is Array or raw["shots"].size() > 16 or not raw.get("arrows") is Array or raw["arrows"].size() > 24:
		return null
	if not _whole_number(raw.get("phase2")) or not raw.get("downed") is Array or raw["downed"].size() > 2 or not raw.get("hit") is Array or raw["hit"].size() != 2:
		return null
	var downed: Array = []
	for slot: Variant in raw["downed"]:
		if not _whole_number(slot) or int(slot) not in [1, 2] or int(slot) in downed:
			return null
		downed.append(int(slot))
	var hit: Array = []
	for tick: Variant in raw["hit"]:
		if not _whole_number(tick):
			return null
		hit.append(int(tick))
	var ready: Array = []
	for tick: Variant in raw["ready"]:
		if not _whole_number(tick):
			return null
		ready.append(int(tick))
	var shots: Array = []
	for shot: Variant in raw["shots"]:
		if not shot is Dictionary or not _whole_number(shot.get("cannon")) or int(shot["cannon"]) not in [1, 2, 3] or not _whole_number(shot.get("tick")) or not _whole_number(shot.get("shooter")) or int(shot["shooter"]) not in [1, 2] or not (shot.get("cut") == -1 or _whole_number(shot.get("cut"))):
			return null
		shots.append({"cannon": int(shot["cannon"]), "tick": int(shot["tick"]), "shooter": int(shot["shooter"]), "cut": int(shot["cut"])})
	var arrows: Array = []
	for arrow: Variant in raw["arrows"]:
		if not arrow is Dictionary or not _whole_number(arrow.get("id")) or not _whole_number(arrow.get("tick")) or not _finite_pair(arrow.get("origin")) or not _finite_pair(arrow.get("direction")):
			return null
		arrows.append({"id": int(arrow["id"]), "tick": int(arrow["tick"]), "origin": [float(arrow["origin"][0]), float(arrow["origin"][1])], "direction": [float(arrow["direction"][0]), float(arrow["direction"][1])]})
	var broken: Dictionary = {}
	if raw.has("broken"):
		if not raw["broken"] is Dictionary or (raw["broken"] as Dictionary).size() > 8:
			return null
		for point: Variant in raw["broken"]:
			if not point is String or point not in edit_point_ids or not _whole_number(raw["broken"][point]) or int(raw["broken"][point]) < 0 or int(raw["broken"][point]) >= RESTORE_PRESSES:
				return null
			broken[point] = int(raw["broken"][point])
	# Insulating covers (user 2026-10-18): point -> start tick, point -> ready tick.
	var cover: Dictionary = {}
	var cover_ready: Dictionary = {}
	for key: String in ["cover", "cover_ready"]:
		if not raw.has(key):
			continue
		if not raw[key] is Dictionary or (raw[key] as Dictionary).size() > 8:
			return null
		for point: Variant in raw[key]:
			if not point is String or point not in edit_point_ids or not _whole_number(raw[key][point]):
				return null
			(cover if key == "cover" else cover_ready)[point] = int(raw[key][point])
	var orb_block: Variant = raw.get("orb_block", "") # The last orb a shield stopped ("phase:sequence:index").
	if not orb_block is String or (orb_block as String).length() > 40:
		return null
	return {"state": raw["state"], "start": int(raw["start"]), "hp": int(raw["hp"]), "phase2": int(raw["phase2"]), "ready": ready, "shots": shots, "arrows": arrows, "downed": downed, "hit": hit, "broken": broken, "orb_block": orb_block, "cover": cover, "cover_ready": cover_ready}
