extends Node

signal changed
signal message(text: String)
signal pong_received(peer_id: int, sequence: int, elapsed_ms: int)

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
		_end_later("Transport poll 실패: " + error_string(error))
		return
	var now: int = Time.get_ticks_msec()
	if role == "connecting" and now >= _deadline:
		_end_later("연결 실패: 시간 초과")
	for sequence: int in _pending.keys():
		if now - _pending[sequence] >= PING_TIMEOUT_MS:
			_pending.erase(sequence)
			message.emit("PING 시간 초과")
			changed.emit()


func host_session() -> Error:
	if role != "idle":
		return ERR_ALREADY_IN_USE
	var candidate: ENetMultiplayerPeer = ENetMultiplayerPeer.new()
	var error: Error = candidate.create_server(PORT, 1)
	if error != OK:
		return _creation_failed(candidate, error)
	_attach(candidate)
	role = "host"
	lobby[1] = false
	_confirm_lobby()
	message.emit("HOST: UDP %d / Player 1 / 참가 대기" % PORT)
	changed.emit()
	return OK


func join_session(address: String) -> Error:
	if role != "idle":
		return ERR_ALREADY_IN_USE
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
	message.emit("JOIN: %s:%d 연결 중" % [address, PORT])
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


func _peer_connected(id: int) -> void:
	if role == "host" and remote_id != 0:
		peer.disconnect_peer(id)
		return
	remote_id = id
	# ENet detects a process crash even when the other side cannot send a close.
	peer.get_peer(id).set_timeout(0, 1000, 3000)
	if role == "host":
		lobby[id] = false
		_confirm_lobby()
		message.emit("Client 연결 성공: %d" % id)
	changed.emit()


func _connected() -> void:
	role = "client"
	remote_id = 1
	message.emit("Host 연결 성공 / Player 2")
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
		_confirm_lobby()
		message.emit("Client 연결 해제 / 참가 대기")
		changed.emit()
	else:
		_end_later("Host 연결 종료")


func _connection_failed() -> void:
	_end_later("연결 실패")


func _server_disconnected() -> void:
	_end_later("Host 연결 종료")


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
	_end_later("Host 종료" if role == "host" else "연결 취소/해제")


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
		message.emit("PING → %d (#%d)" % [remote_id, _sequence])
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
		if role == "host" and lobby.has(id) and sequence <= 1:
			lobby[id] = sequence == 1
			_confirm_lobby()
	elif bytes[4] == 1:
		ping_count += 1
		_send(2, sequence)
		message.emit("PING ← %d / PONG → (#%d)" % [id, sequence])
		changed.emit()
	elif bytes[4] == 2 and _pending.has(sequence):
		var elapsed: int = Time.get_ticks_msec() - _pending[sequence]
		_pending.erase(sequence)
		pong_count += 1
		message.emit("PONG ← %d (#%d, %d ms)" % [id, sequence, elapsed])
		pong_received.emit(id, sequence, elapsed)
		changed.emit()


func set_ready(value: bool) -> Error:
	if _closing or role not in ["host", "client"]:
		return ERR_UNCONFIGURED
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
