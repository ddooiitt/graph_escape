extends Node

## Key settings per mode (user request 2026-10-17, PLAN.md Roadmap 5).
## Each mode keeps its own keys; a scene calls use_mode() on start, which puts
## that mode's keys into the InputMap actions (adv_left, jump, …) and makes
## code()/matches() answer for it. ↑ ↓, ESC, Enter and the like stay fixed.

const SETTINGS_PATH: String = "user://key_settings.cfg"
const SETTINGS_VERSION: int = 2 # 2: single puzzle items moved from A S D F to 1 2 3 4 (2026-10-18).
const OLD_ITEM_KEYS: Array[Key] = [KEY_A, KEY_S, KEY_D, KEY_F]
const MODES: Array[String] = ["puzzle", "single_adventure", "multi_puzzle", "multi_adventure"] # Tab order (user 2026-10-17).
const MODE_NAMES: Dictionary = {"puzzle": "싱글 퍼즐", "multi_puzzle": "멀티 퍼즐", "single_adventure": "싱글 모험", "multi_adventure": "멀티 모험"}
# [id, label, default key, when]: two keys clash only when they work at the same
# time — "play" and "edit" never do, "all" clashes with both.
const ACTIONS: Dictionary = {
	"puzzle": [
		["left", "왼쪽 이동", KEY_LEFT, "play"], ["right", "오른쪽 이동", KEY_RIGHT, "play"],
		["jump", "점프", KEY_SPACE, "all"], ["restart", "편집으로", KEY_R, "all"], # player.gd reads both while editing too.
		["item1", "아이템 1", KEY_1, "play"], ["item2", "아이템 2", KEY_2, "play"], # 1 2 3 4 like the multi puzzle (user 2026-10-18).
		["item3", "아이템 3", KEY_3, "play"], ["item4", "아이템 4", KEY_4, "play"],
		["start", "실행", KEY_P, "edit"], ["add", "그래프 추가", KEY_G, "edit"],
		["edit", "그래프 수정", KEY_E, "edit"], ["delete", "그래프 삭제", KEY_D, "edit"],
		["help", "키 설명", KEY_H, "all"]],
	"multi_puzzle": [
		["left", "왼쪽 이동", KEY_LEFT, "play"], ["right", "오른쪽 이동", KEY_RIGHT, "play"],
		["jump", "점프", KEY_SPACE, "play"], ["restart", "편집 요청", KEY_R, "play"],
		["start", "시작(호스트)", KEY_P, "edit"], ["add", "새 그래프", KEY_G, "edit"],
		["edit", "그래프 수정", KEY_E, "edit"], ["delete", "그래프 삭제", KEY_D, "edit"]],
	"single_adventure": [
		["left", "왼쪽 이동", KEY_LEFT, "play"], ["right", "오른쪽 이동", KEY_RIGHT, "play"],
		["jump", "점프", KEY_SPACE, "play"], ["interact", "잡기 · 장치", KEY_F, "play"],
		["edit", "편집점", KEY_G, "play"], ["clone", "분신과 바꾸기", KEY_C, "play"],
		["aim", "대포 각도", KEY_SHIFT, "play"],
		["defend1", "방어 1", KEY_Q, "play"], ["defend2", "방어 2", KEY_W, "play"],
		["defend3", "방어 3", KEY_E, "play"], ["defend4", "방어 4", KEY_R, "play"],
		["guide", "키 안내 펼치기 · 접기", KEY_K, "play"]], # R3-3 (user 2026-10-20).
	"multi_adventure": [
		["left", "왼쪽 이동", KEY_LEFT, "play"], ["right", "오른쪽 이동", KEY_RIGHT, "play"],
		["jump", "점프", KEY_SPACE, "play"], ["interact", "잡기 · 장치", KEY_F, "play"],
		["edit", "편집점", KEY_G, "play"], ["clone", "분신과 바꾸기", KEY_C, "play"],
		["aim", "대포 · 발사대 방향", KEY_SHIFT, "play"],
		["defend1", "방어 1", KEY_Q, "play"], ["defend2", "방어 2", KEY_W, "play"],
		["defend3", "방어 3", KEY_E, "play"], ["defend4", "방어 4", KEY_R, "play"],
		["show_keys", "방어 키 표시", KEY_H, "play"],
		["fire1", "공격 1", KEY_1, "play"], ["fire2", "공격 2", KEY_2, "play"], ["fire3", "공격 3", KEY_3, "play"],
		["guide", "키 안내 펼치기 · 접기", KEY_K, "play"]], # R3-3 (user 2026-10-20).
}
# Keys no setting may take in that mode (menus, ↑ jump and gravity, item numbers…).
const FIXED: Dictionary = {
	"puzzle": [KEY_UP, KEY_DOWN, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB],
	"multi_puzzle": [KEY_UP, KEY_DOWN, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_TAB, KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9],
	"single_adventure": [KEY_UP, KEY_DOWN, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_BACKSPACE, KEY_CTRL],
	"multi_adventure": [KEY_UP, KEY_DOWN, KEY_ESCAPE, KEY_ENTER, KEY_KP_ENTER, KEY_BACKSPACE, KEY_CTRL],
}
const FIXED_TEXT: Dictionary = {
	"puzzle": "고정: ↑ 점프 · ↑ ↓ 중력 · ESC 메뉴 · Enter 확정 · Tab",
	"multi_puzzle": "고정: ↑ 점프 · ↑ ↓ 중력 · 1~9 아이템 · ESC 메뉴 · Enter 확정·준비 · Tab",
	"single_adventure": "고정: ↑ 점프 · ↑ ↓ 장치 · ESC 메뉴 · Enter 확정 · Backspace 돌아가기 · Ctrl+Q W E R 역할",
	"multi_adventure": "고정: ↑ 점프 · ↑ ↓ 장치 · ESC 메뉴 · Enter 확정 · Backspace 둘 다 깃발로 · Ctrl+Q W R 역할",
}

signal changed

var keys: Dictionary = {} # mode -> {id: Key}
var screen_shake: bool = true # S2 (2026-10-17): the "화면" settings, kept in the same file.
# R3-1 (2026-10-20): window size picked in 설정 > 화면; "" = the project's own
# window (1900×960), never changed until the player picks one.
const WINDOW_SIZES: Array[String] = ["1280x720", "1600x900", "1920x1080", "fullscreen"]
var window_size: String = ""
var current: String = "puzzle"
var _bound: Array = [] # [WeakRef to a Label/Button, template]: shown keys follow a save


func _ready() -> void:
	get_tree().node_added.connect(_watch_text_box)
	keys = defaults()
	var config: ConfigFile = ConfigFile.new()
	if config.load(SETTINGS_PATH) == OK:
		screen_shake = bool(config.get_value("screen", "shake", true))
		var saved_window: Variant = config.get_value("screen", "window", "")
		window_size = saved_window if saved_window is String and WINDOW_SIZES.has(saved_window) else "" # A hand-edited value keeps the default window.
		var args: PackedStringArray = OS.get_cmdline_args()
		if not args.has("--script") and not args.has("-s"): # Test runs keep their own window (review R3-1).
			apply_window.call_deferred()
		var version: int = int(config.get_value("meta", "version", 1))
		for mode: String in MODES:
			for id: String in keys[mode]:
				var value: Variant = config.get_value(mode, id, keys[mode][id])
				if (value is int or value is float) and int(value) > 0:
					keys[mode][id] = int(value)
			if keys[mode].has("guide") and not config.has_section_key(mode, "guide"):
				# R3-3 review: an older save may already use K; the new guide key
				# takes the first free letter (the player's own keys stay).
				for candidate: Key in [KEY_K, KEY_J, KEY_L, KEY_I, KEY_O, KEY_P, KEY_U, KEY_Y]:
					var trial: Dictionary = (keys[mode] as Dictionary).duplicate()
					trial["guide"] = int(candidate)
					if not clashes(mode, trial).has("guide"):
						keys[mode] = trial
						break
			if not clashes(mode, keys[mode]).is_empty():
				keys[mode] = (defaults()[mode] as Dictionary).duplicate() # A hand-edited file never locks the window.
		if version < 2:
			# Old saves kept A S D F only as the then-defaults: move each to 1 2 3 4
			# unless that would clash with the player's own keys (it then stays;
			# Codex review QA-1: custom keys are never reset).
			for index: int in range(4):
				var id: String = "item%d" % (index + 1)
				if int(keys["puzzle"][id]) != OLD_ITEM_KEYS[index]:
					continue
				var moved: Dictionary = (keys["puzzle"] as Dictionary).duplicate()
				moved[id] = KEY_1 + index
				if not clashes("puzzle", moved).has(id):
					keys["puzzle"] = moved


func defaults() -> Dictionary:
	var result: Dictionary = {}
	for mode: String in MODES:
		result[mode] = {}
		for entry: Array in ACTIONS[mode]:
			result[mode][String(entry[0])] = int(entry[2])
	return result


func save(new_keys: Dictionary) -> void:
	keys = new_keys.duplicate(true)
	_write()
	use_mode(current)
	var kept: Array = []
	for entry: Array in _bound:
		var node: Object = (entry[0] as WeakRef).get_ref()
		if node != null:
			node.set("text", fmt(String(entry[1])))
			kept.append(entry)
	_bound = kept
	changed.emit()


func set_screen_shake(on: bool) -> void:
	screen_shake = on
	_write()


func set_window_size(value: String) -> void:
	if not WINDOW_SIZES.has(value):
		return
	window_size = value
	_write()
	apply_window()


## The saved window size: windowed sizes are centred on the screen (and kept
## inside a smaller one). Headless runs (tests) never touch the window.
func apply_window() -> void:
	if window_size.is_empty() or DisplayServer.get_name() == "headless":
		return
	var window: Window = get_window()
	if window_size == "fullscreen":
		window.mode = Window.MODE_FULLSCREEN
		return
	if window.mode != Window.MODE_WINDOWED:
		window.mode = Window.MODE_WINDOWED
	var parts: PackedStringArray = window_size.split("x")
	var screen: Rect2i = DisplayServer.screen_get_usable_rect(window.current_screen)
	# Size and position are the client area: the title bar and borders must fit
	# on the screen too (review R3-1: a full-height pick hid the title bar).
	var frame: Vector2i = (window.get_size_with_decorations() - window.size).max(Vector2i.ZERO)
	var wanted: Vector2i = Vector2i(int(parts[0]), int(parts[1])).min(screen.size - frame)
	window.size = wanted
	var outer: Vector2i = wanted + frame
	window.position = screen.position + (screen.size - outer) / 2 + Vector2i(frame.x / 2, frame.y - frame.x / 2)


func _write() -> void:
	var config: ConfigFile = ConfigFile.new()
	config.set_value("meta", "version", SETTINGS_VERSION)
	config.set_value("screen", "shake", screen_shake)
	config.set_value("screen", "window", window_size)
	for mode: String in MODES:
		for id: String in keys[mode]:
			config.set_value(mode, id, int(keys[mode][id]))
	config.save(SETTINGS_PATH)


## A fixed text with {id} keys, redrawn when the keys are saved mid-game.
func bind_text(node: Object, template: String) -> void:
	node.set("text", fmt(template))
	_bound = _bound.filter(func(entry: Array) -> bool:
		var bound: Object = (entry[0] as WeakRef).get_ref()
		return bound != null and bound != node)
	_bound.append([weakref(node), template])


## A scene of this mode starts: its keys drive the shared InputMap actions.
func use_mode(mode: String) -> void:
	if not keys.has(mode):
		return
	current = mode
	_set_action("adv_left", [code("left")])
	_set_action("adv_right", [code("right")])
	if mode in ["puzzle", "multi_puzzle"]:
		_set_action("jump", [code("jump")])
		_set_action("restart", [code("restart")])
	else:
		_set_action("adv_jump", [KEY_UP, code("jump")])
		_set_action("adv_interact", [code("interact")])
		_set_action("adv_edit", [code("edit")])


## The current mode's key for an action (its default when the mode lacks it).
func code(id: String) -> Key:
	var mode_keys: Dictionary = keys.get(current, {})
	if mode_keys.has(id):
		return int(mode_keys[id]) as Key
	for mode: String in MODES:
		if (keys[mode] as Dictionary).has(id):
			return int(keys[mode][id]) as Key
	return KEY_NONE


func matches(event: InputEvent, id: String) -> bool:
	if event is not InputEventKey:
		return false
	var wanted: Key = code(id)
	return wanted != KEY_NONE and ((event as InputEventKey).physical_keycode == wanted or (event as InputEventKey).keycode == wanted)


func held(id: String) -> bool:
	var wanted: Key = code(id)
	return wanted != KEY_NONE and (Input.is_physical_key_pressed(wanted) or Input.is_key_pressed(wanted))


## Index of the key in a numbered group ("item" → item1… = 0…), or -1.
func group_index(event: InputEvent, prefix: String, count: int) -> int:
	for index: int in range(count):
		if matches(event, "%s%d" % [prefix, index + 1]):
			return index
	return -1


func group_codes(prefix: String, count: int) -> Array[Key]:
	var result: Array[Key] = []
	for index: int in range(count):
		result.append(code("%s%d" % [prefix, index + 1]))
	return result


## A key as the hints show it: arrows as ← →, else Godot's name.
static func key_name(value: int) -> String:
	match value:
		KEY_LEFT:
			return "←"
		KEY_RIGHT:
			return "→"
		KEY_UP:
			return "↑"
		KEY_DOWN:
			return "↓"
	return OS.get_keycode_string(value as Key)


func name_of(id: String) -> String:
	return key_name(code(id))


## Hint text: each {id} becomes that action's key name, e.g. "{interact}  레버".
func fmt(text: String) -> String:
	var result: String = text
	var mode_keys: Dictionary = keys.get(current, {})
	for id: String in mode_keys:
		result = result.replace("{%s}" % id, key_name(int(mode_keys[id])))
	return result


## Ids of one mode's actions that clash (same key at the same time, or a fixed key).
static func clashes(mode: String, mode_keys: Dictionary) -> Dictionary:
	var bad: Dictionary = {}
	var entries: Array = ACTIONS[mode]
	for a: int in range(entries.size()):
		var id_a: String = entries[a][0]
		if int(mode_keys[id_a]) in FIXED[mode]:
			bad[id_a] = true
		for b: int in range(a + 1, entries.size()):
			var id_b: String = entries[b][0]
			if int(mode_keys[id_a]) != int(mode_keys[id_b]):
				continue
			var when_a: String = entries[a][3]
			var when_b: String = entries[b][3]
			if when_a == when_b or when_a == "all" or when_b == "all":
				bad[id_a] = true
				bad[id_b] = true
	return bad


func _set_action(action: String, codes: Array) -> void:
	if not InputMap.has_action(action):
		return
	InputMap.action_erase_events(action)
	for value: int in codes:
		var event: InputEventKey = InputEventKey.new()
		event.physical_keycode = value as Key
		InputMap.action_add_event(action, event)


## Every text box puts its caret after the text when it gets focus (user
## report 2026-10-18: the caret sat before "0", e.g. the integration C).
func _watch_text_box(node: Node) -> void:
	if node is LineEdit and not node.focus_entered.is_connected(_caret_to_end.bind(node)):
		node.focus_entered.connect(_caret_to_end.bind(node))


func _caret_to_end(box: LineEdit) -> void:
	_caret_after_focus.call_deferred(box.get_instance_id())


## Only a caret left at the start moves (a function button's caret inside "sin()"
## stays where it was put; Codex audit 2026-10-18 U09). By id: the box may be gone.
func _caret_after_focus(box_id: int) -> void:
	var box: LineEdit = instance_from_id(box_id) as LineEdit
	if box != null and box.caret_column == 0:
		box.caret_column = box.text.length()


## A key that types a formula character (x, sin, digits, operators): a help key
## set to one of these never steals typing from a formula box.
static func types_formula(key: InputEventKey) -> bool:
	return key.unicode > 0 and "sincotaqrbexplg0123456789+-*/^().,% ".contains(char(key.unicode).to_lower())
