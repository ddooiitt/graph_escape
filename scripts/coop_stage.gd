extends Control

signal lobby_requested
signal ping_requested
signal disconnect_requested

const EDITOR: GDScript = preload("res://scripts/graph_editor.gd")
var editor_panel: PanelContainer
var formula_input: LineEdit
var domain_min_input: LineEdit
var domain_max_input: LineEdit
var title: Label
var actions: Array[Button] = []

func _ready() -> void:
	# Reuse the existing panel builder without running SP lifecycle or Graph handlers.
	var builder: CanvasLayer = EDITOR.new() as CanvasLayer
	builder.call("create_editor_ui")
	editor_panel = builder.get("editor_panel") as PanelContainer
	editor_panel.offset_top = -360.0 # Fit the existing panel's minimum content height at 1280x720.
	formula_input = builder.get("formula_input") as LineEdit
	domain_min_input = builder.get("domain_min_input") as LineEdit
	domain_max_input = builder.get("domain_max_input") as LineEdit
	(builder.get("editor_title") as Label).text = "ONLINE CO-OP / EDIT"
	(builder.get("domain_row") as Control).show()
	(builder.get("domain_toggle") as CheckBox).disabled = true
	(builder.get("save_button") as Button).disabled = true
	(builder.get("editor_cancel_button") as Button).disabled = true
	(builder.get("formula_error") as Label).text = "수식 입력은 로컬 draft만 표시합니다. Graph 생성/확정/동기화는 MP7 범위입니다."
	builder.remove_child(editor_panel)
	add_child(editor_panel)
	builder.free() # Disconnect SP callbacks; no Player, Save or stage lifecycle is instantiated.
	editor_panel.show()
	var header: HBoxContainer = HBoxContainer.new()
	header.position = Vector2(24, 20)
	header.size = Vector2(1500, 56)
	add_child(header)
	title = Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	for text: String in ["LOBBY", "PING", "연결 종료"]:
		var button: Button = Button.new()
		button.text = text
		button.custom_minimum_size = Vector2(140, 48)
		header.add_child(button)
		actions.append(button)
	actions[0].pressed.connect(func() -> void: lobby_requested.emit())
	actions[1].pressed.connect(func() -> void: ping_requested.emit())
	actions[2].pressed.connect(func() -> void: disconnect_requested.emit())
	set_edit_enabled(false)


func set_participants(host_name: String, client_name: String) -> void:
	title.text = "CO-OP STAGE 1 / EDIT · P1 %s · P2 %s" % [host_name, client_name]


func set_edit_enabled(enabled: bool) -> void:
	for field: LineEdit in [formula_input, domain_min_input, domain_max_input]:
		field.editable = enabled
	for button: Button in actions:
		button.disabled = not enabled
