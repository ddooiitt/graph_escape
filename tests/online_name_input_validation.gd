extends SceneTree

var failures: Array[String] = []

func _init() -> void:
	_run.call_deferred()

func _check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)

func _key(code: Key, unicode: int = 0) -> void:
	var event: InputEventKey = InputEventKey.new()
	event.pressed = true
	event.keycode = code
	event.physical_keycode = code
	event.unicode = unicode
	root.push_input(event, true)
	event = event.duplicate() as InputEventKey
	event.pressed = false
	root.push_input(event, true)

func _run() -> void:
	var screen: Control = load("res://scenes/online_transport.tscn").instantiate() as Control
	root.add_child(screen)
	await process_frame
	await process_frame
	var field: LineEdit = screen.get("player_name") as LineEdit
	var transport: Node = screen.get_node("Transport")
	_check(field.has_focus() and field.is_editing(), "Name begins in native editing mode")
	for value: String in ["Player123", "김남형", "민수123", "Player가나다", "가나다라마바사아자차카타"]:
		field.clear()
		field.grab_focus()
		await process_frame
		for index: int in range(value.length()):
			_key(KEY_NONE, value.unicode_at(index))
			_check(field.text == value.left(index + 1), "Earlier committed characters survive: " + value.left(index + 1))
		_check(transport.valid_name(field.text), "Existing Unicode name validation: " + value)
		_key(KEY_BACKSPACE)
		_check(field.text == value.left(-1), "Backspace removes one committed character")
		_key(KEY_ENTER)
		_check(field.has_focus() and field.is_editing(), "Enter keeps name editable")
		_key(KEY_NONE, "7".unicode_at(0))
		_check(field.text == value.left(-1) + "7", "Typing continues after Enter")
		var other: LineEdit = screen.get("address") as LineEdit
		other.grab_focus()
		await process_frame
		field.grab_focus()
		await process_frame
		_check(field.is_editing() and not field.has_selection(), "Focus return preserves native editing and caret")
		_key(KEY_NONE, "8".unicode_at(0))
		_check(field.text == value.left(-1) + "78", "Focus return does not replace earlier text")
		field.edit()
	field.text = "  김남형  "
	(screen.get("host_button") as Button).pressed.emit()
	_check(transport.role == "host" and transport.local_name == "김남형", "Real Host action reads full trimmed name")
	# Lobby ESC (user decision 2026-10-11): hosting stays; no room goes Home.
	_key(KEY_ESCAPE)
	await process_frame
	_check(transport.role == "host" and (screen.get("lobby_panel") as Control).visible, "Hosting: ESC never leaves the lobby")
	transport.close_session()
	await process_frame
	current_scene = screen
	_key(KEY_ESCAPE)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/home.tscn", "No room: ESC returns Home")
	if is_instance_valid(screen):
		screen.free()
	for failure: String in failures:
		push_error(failure)
	print("NAME INPUT VALIDATION " + ("PASSED" if failures.is_empty() else "FAILED") + "; committed Unicode/events, not Windows IME composition")
	quit(0 if failures.is_empty() else 1)
