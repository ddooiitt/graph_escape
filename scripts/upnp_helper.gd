extends Node
## Host only (user request 2026-10-18): asks the router over UPnP for this
## network's public IP and opens the game port (UDP) so a friend outside the
## home network can join. Runs on a thread (discovery takes a few seconds) and
## reports one result; the port mapping is removed again when the room closes.
## Every failure becomes a plain result the lobby explains (UPnP off, no
## router answer, carrier-shared IP, port not opened).

signal finished(result: Dictionary) # {state, ip, text}

const DISCOVER_MS: int = 2500
const MAPPING_NAME: String = "Graph Escape"

var _thread: Thread
var _upnp: UPNP
var _port: int = 0
var _mapped: bool = false # Only a mapping this run made itself is ever removed.
var busy: bool = false
var _generation: int = 0 # A released request's late result is dropped (Codex review QA-1).


func start(port: int) -> void:
	if busy:
		return
	var args: PackedStringArray = OS.get_cmdline_args()
	if args.has("--test-port") or OS.get_cmdline_user_args().has("--test-port") or args.has("--script") or args.has("-s"):
		finished.emit.call_deferred({"state": "no_upnp", "ip": "", "text": "검사 실행 중이라 공유기를 묻지 않아요."}) # Tests never touch the real router.
		return
	release()
	busy = true
	_port = port
	_thread = Thread.new()
	_thread.start(_work.bind(_generation))


## The room closed: take back the mapping we made (never someone else's) and
## forget any request still on its way.
func release() -> void:
	_generation += 1
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	busy = false
	if _mapped and _upnp != null:
		_upnp.delete_port_mapping(_port, "UDP")
	_mapped = false
	_upnp = null


func _exit_tree() -> void:
	release()


func _work(generation: int) -> void:
	var result: Dictionary = _discover()
	_done.call_deferred(result, generation)


func _done(result: Dictionary, generation: int) -> void:
	if generation != _generation:
		return # Released meanwhile: release() already joined the thread and undid the mapping.
	busy = false
	if _thread != null and _thread.is_started():
		_thread.wait_to_finish()
	_thread = null
	finished.emit(result)


func _discover() -> Dictionary:
	var upnp: UPNP = UPNP.new()
	var found: int = upnp.discover(DISCOVER_MS, 2, "InternetGatewayDevice")
	if found != UPNP.UPNP_RESULT_SUCCESS or upnp.get_device_count() == 0:
		return {"state": "no_upnp", "ip": "", "text": "공유기가 UPnP에 답하지 않아요(꺼져 있거나 지원하지 않음). 같은 공유기에서는 위 로컬 IP로 들어올 수 있어요. 다른 곳의 친구는 공유기 설정에서 UPnP를 켜거나 UDP %d 포트를 직접 열어야 해요." % _port}
	var gateway: UPNPDevice = upnp.get_gateway()
	if gateway == null or not gateway.is_valid_gateway():
		return {"state": "no_upnp", "ip": "", "text": "인터넷 공유기를 찾지 못했어요. 같은 공유기에서는 위 로컬 IP로 들어올 수 있어요."}
	var public_ip: String = upnp.query_external_address()
	if public_ip.is_empty() or not public_ip.is_valid_ip_address():
		return {"state": "no_ip", "ip": "", "text": "공유기가 공인 IP를 알려 주지 않았어요. 같은 공유기에서는 위 로컬 IP로 들어올 수 있어요."}
	if _shared_address(public_ip):
		return {"state": "shared", "ip": public_ip, "text": "공유기 바깥 주소(%s)가 통신사 공유 IP예요. 이 망에서는 인터넷 너머 친구가 들어오기 어려워요(같은 공유기·같은 망만)." % public_ip}
	var mapped: int = upnp.add_port_mapping(_port, _port, MAPPING_NAME, "UDP", 0)
	if mapped in [UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MECHANISM, UPNP.UPNP_RESULT_CONFLICT_WITH_OTHER_MAPPING, UPNP.UPNP_RESULT_SAME_PORT_VALUES_REQUIRED]:
		# User report 2026-10-18: a hand-made 7777 rule exists (maybe to another
		# PC). Not an error: shown as a note, the public IP can still be copied.
		return {"state": "manual", "ip": public_ip, "text": "공유기에 이미 %d 포트 규칙이 있어 자동 열기는 건너뛰었어요(오류 아님). 그 규칙이 이 PC(%s)만 가리키면 다른 곳 친구도 위 공인 IP로 들어와요. 다른 PC를 가리키는 %d 규칙이 함께 있으면(그 PC가 꺼져 있어도) 접속이 그쪽으로 가요. 같은 공유기 친구는 로컬 IP로 언제나 들어올 수 있어요." % [_port, _lan_ip(), _port]}
	if mapped != UPNP.UPNP_RESULT_SUCCESS:
		return {"state": "no_port", "ip": public_ip, "text": "공인 IP는 찾았지만 포트를 자동으로 열지 못했어요(공유기 응답 %d). 공유기 설정에서 UDP %d 포트를 이 PC(%s)로 열어 주세요." % [mapped, _port, _lan_ip()]}
	_upnp = upnp
	_mapped = true
	return {"state": "ok", "ip": public_ip, "text": "다른 곳의 친구는 이 공인 IP로 들어와요 (포트 %d 자동으로 열림)." % _port}


## Private, carrier-grade NAT (100.64/10) or empty: not reachable from the internet.
static func _shared_address(ip: String) -> bool:
	var parts: PackedStringArray = ip.split(".")
	if parts.size() != 4:
		return false
	var a: int = int(parts[0])
	var b: int = int(parts[1])
	return a == 10 or a == 0 or a == 127 or (a == 192 and b == 168) or (a == 172 and b >= 16 and b <= 31) or (a == 100 and b >= 64 and b <= 127)


## This PC's private address as the router sees it (the first one).
static func _lan_ip() -> String:
	for address: String in IP.get_local_addresses():
		if address.begins_with("192.168.") or address.begins_with("10.") or (address.begins_with("172.") and int(address.get_slice(".", 1)) >= 16 and int(address.get_slice(".", 1)) <= 31):
			return address
	return "이 PC"
