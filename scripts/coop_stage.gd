extends Control

signal lobby_requested
signal ping_requested
signal disconnect_requested

const EDITOR: GDScript = preload("res://scripts/graph_editor.gd")
const GRAPH: PackedScene = preload("res://scenes/graph_platform.tscn")
const RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")
var transport: Node
var owner_slot: int = 0
var view_area: int = 0
var preview: GraphPlatform
var confirmed_graphs: Dictionary[int, GraphPlatform] = {}
var _visual_revisions: Dictionary[int, int] = {}
var domain_toggle: CheckBox
var confirm_button: Button
var error_label: Label
var ready_label: Label
var reference_label: Label
var _active: bool = false
var play_button: Button
var ready_button: Button
var world: Node2D
var camera: Camera2D
var editor_panel: PanelContainer
var formula_input: LineEdit
var domain_min_input: LineEdit
var domain_max_input: LineEdit
var title: Label
var _participant_names: String = ""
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
	(builder.get("domain_row") as Control).hide()
	domain_toggle = builder.get("domain_toggle") as CheckBox
	confirm_button = builder.get("save_button") as Button
	error_label = builder.get("formula_error") as Label
	domain_min_input.text = "0"
	domain_max_input.text = "28"
	confirm_button.text = "GRAPH CONFIRM"
	ready_button = builder.get("editor_cancel_button") as Button
	ready_button.text = "READY"
	# Reuse the two existing buttons; keep Confirm before Ready.
	confirm_button.get_parent().move_child(confirm_button, 0)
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
	play_button = Button.new()
	play_button.text = "PLAY"
	play_button.custom_minimum_size = Vector2(140, 48)
	header.add_child(play_button)
	play_button.pressed.connect(func() -> void:
		if transport != null:
			transport.request_play()
	)
	actions[0].pressed.connect(func() -> void: lobby_requested.emit())
	actions[1].pressed.connect(func() -> void: ping_requested.emit())
	actions[2].pressed.connect(func() -> void: disconnect_requested.emit())
	ready_label = Label.new()
	ready_label.position = Vector2(120, 78)
	ready_label.size = Vector2(1400, 32)
	add_child(ready_label)
	formula_input.text_changed.connect(func(_text: String) -> void: _draft_changed())
	confirm_button.pressed.connect(_confirm)
	ready_button.pressed.connect(_toggle_ready)
	set_edit_enabled(false)


func set_participants(host_name: String, client_name: String) -> void:
	_participant_names = "P1 %s · P2 %s" % [host_name, client_name]
	title.text = "CO-OP STAGE 1 / EDIT · " + _participant_names


func set_edit_enabled(enabled: bool) -> void:
	_active = enabled
	formula_input.editable = enabled
	domain_min_input.editable = false
	domain_max_input.editable = false
	domain_toggle.disabled = true
	for button: Button in actions:
		button.disabled = not enabled
	_update_preview()


func bind_transport(value: Node) -> void:
	transport = value
	owner_slot = transport.local_slot()
	view_area = 3 - owner_slot
	world = get_node("WorldView/Viewport/World") as Node2D
	camera = get_node("WorldView/Viewport/Camera") as Camera2D
	# Camera changes the view only. Both peers retain exactly the same World
	# origin, graph transforms, samples and fixed domains.
	camera.position = Vector2(120 + (RULES.minimum(owner_slot) + RULES.maximum(owner_slot)) * 25, 360)
	domain_min_input.text = str(RULES.minimum(owner_slot))
	domain_max_input.text = str(RULES.maximum(owner_slot))
	for slot: int in [1, 2]:
		confirmed_graphs[slot] = _new_graph("P%d Graph → P%d 영역" % [slot, 3 - slot])
	preview = _new_graph("P%d 로컬 DRAFT → P%d 영역" % [owner_slot, view_area])
	preview.modulate.a = 0.5
	reference_label = Label.new()
	reference_label.position = Vector2(870, 150)
	reference_label.size = Vector2(670, 190)
	reference_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(reference_label)
	transport.graphs_changed.connect(_refresh_graphs)
	_refresh_graphs()


func _input(event: InputEvent) -> void:
	if not _active or not event is InputEventKey:
		return
	var key: InputEventKey = event as InputEventKey
	if not key.pressed or key.keycode not in [KEY_ENTER, KEY_KP_ENTER]:
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	# Focused Ready/header buttons keep their own GUI activation; all other
	# Enter events are consumed once before LineEdit's text_submitted handler.
	if focused == ready_button or focused == play_button or (focused is Button and focused in actions):
		return
	get_viewport().set_input_as_handled()
	if not key.echo:
		_confirm()


func _new_graph(label: String) -> GraphPlatform:
	var graph: GraphPlatform = GRAPH.instantiate() as GraphPlatform
	graph.position = Vector2(120, 560)
	graph.x_min = RULES.X_MIN
	graph.x_max = RULES.X_MAX
	graph.graph_name = label
	graph.graph_color = Color("68dbc3")
	world.add_child(graph)
	graph.deactivate_collision()
	graph.hide()
	return graph


func _draft() -> Dictionary:
	var minimum: float = RULES.minimum(owner_slot)
	var maximum: float = RULES.maximum(owner_slot)
	var error: String = RULES.validate_stage1(owner_slot, formula_input.text, true, minimum, maximum)
	if not error.is_empty():
		error_label.text = error
		return {}
	return {"formula": formula_input.text.strip_edges(), "domain": true, "min": minimum, "max": maximum}


func _matches(state: Dictionary) -> bool:
	return state.get("valid", false) and formula_input.text.strip_edges() == state["formula"]


func _draft_changed() -> void:
	if transport != null:
		transport.graph_trace("text_input", {"text": formula_input.text, "state": transport.graph_states.get(owner_slot, {}).duplicate()})
	# Native deferred input and programmatic refresh may arrive after Confirm.
	# DRAFT never sends a packet or changes confirmed/READY state.
	_update_preview()


func _update_preview() -> void:
	confirm_button.disabled = true
	ready_button.disabled = true
	play_button.disabled = transport == null or not transport.can_start_play()
	play_button.text = "HOST PLAY" if transport != null and transport.role == "client" else "PLAY"
	if preview == null:
		return
	if not _active:
		preview.hide()
		return
	if transport != null:
		transport.graph_trace("preview_update", {"text": formula_input.text})
	var state: Dictionary = transport.graph_states.get(owner_slot, {})
	if not state.is_empty():
		ready_button.disabled = not _active or not state["valid"]
		ready_button.text = "NOT READY" if state["ready"] else "READY"
	var draft: Dictionary = _draft()
	if draft.is_empty():
		preview.hide()
		return
	preview.try_set_formula(draft["formula"])
	preview.set_domain(true, draft["min"], draft["max"])
	preview.deactivate_collision()
	preview.visible = not _matches(state)
	error_label.text = "로컬 DRAFT · P%d Graph → P%d 영역 · 고정 x ∈ [%s, %s] · Enter = GRAPH CONFIRM" % [owner_slot, view_area, draft["min"], draft["max"]]
	confirm_button.disabled = not _active or state.is_empty()


func _confirm() -> void:
	# Read current text directly, even if its deferred text_changed hasn't run.
	if not _active or transport == null or not transport.graph_states.has(owner_slot):
		return
	var draft: Dictionary = _draft()
	if draft.is_empty():
		transport.graph_trace("confirm_rejected_local", {"reason": "invalid_draft"})
		return
	transport.request_graph("confirm", owner_slot, transport.graph_states[owner_slot]["revision"], draft["formula"], true, draft["min"], draft["max"])


func _toggle_ready() -> void:
	if ready_button.disabled or transport == null or not transport.graph_states.has(owner_slot):
		return
	var state: Dictionary = transport.graph_states[owner_slot]
	transport.request_graph("ready", owner_slot, state["revision"], "", true, state["min"], state["max"], not state["ready"])


func _refresh_graphs() -> void:
	if transport == null:
		return
	# Empty is expected while Client awaits the first EDIT snapshot, or during
	# loading/disconnect/reset. It must not be silently accepted in live EDIT.
	if transport.graph_states.size() != 2:
		if transport.phase == "edit" and transport.graph_revision > 0:
			push_error("Missing Graph slots in active Co-op EDIT snapshot")
		ready_label.text = "Graph 상태 대기 / 세션 정리"
		for graph: GraphPlatform in confirmed_graphs.values():
			graph.hide()
		_visual_revisions.clear()
		_update_preview()
		return
	var states: Array[String] = []
	var references: Array[String] = []
	for slot: int in [1, 2]:
		var state: Dictionary = transport.graph_states[slot]
		states.append("P%d GRAPH %s / %s · rev %d" % [slot, "CONFIRMED" if state["valid"] else "NOT CONFIRMED", "READY" if state["ready"] else "EDITING", state["revision"]])
		references.append("P%d → P%d 영역 · y = %s · x ∈ [%s, %s]" % [slot, 3 - slot, state["formula"] if state["valid"] else "미확정", state["min"], state["max"]])
		if _visual_revisions.get(slot, -1) == int(state["revision"]):
			continue
		_visual_revisions[slot] = int(state["revision"])
		var graph: GraphPlatform = confirmed_graphs[slot]
		if not state["valid"]:
			graph.hide()
			continue
		graph.try_set_formula(state["formula"])
		graph.set_domain(true, state["min"], state["max"])
		graph.confirmed = true
		graph.deactivate_collision()
		graph.show()
	reference_label.text = "공유 World 확정 Graph\n" + "\n".join(references) + "\n상대 영역을 보는 Camera · Graph 좌표는 양쪽 동일"
	ready_label.text = "EDIT: P%d 영역 · " % view_area + " / ".join(states) + (" · PLAY_CAPABLE ON · Host PLAY" if transport.play_available else " · PLAY_CAPABLE OFF")
	_update_preview()


func present_phase(value: String) -> void:
	var editing: bool = value == "edit"
	title.text = "CO-OP STAGE 1 / %s · %s" % ["PLAY 준비" if value == "play_preparing" else value.to_upper(), _participant_names]
	set_edit_enabled(editing)
	editor_panel.visible = editing
	var grid: Node2D = get_node("WorldView/Viewport/World/CoordinateGrid") as Node2D
	grid.visible = editing
	if reference_label != null:
		reference_label.visible = editing
	if not editing and preview != null:
		preview.hide()
		if formula_input.has_focus():
			formula_input.release_focus()
	for button: Button in actions:
		button.disabled = value not in ["edit", "play_preparing", "play"]
	if transport == null or camera == null:
		return
	view_area = 3 - owner_slot if editing else owner_slot
	var graph_slot: int = 3 - view_area
	camera.position = Vector2(120 + (RULES.minimum(graph_slot) + RULES.maximum(graph_slot)) * 25, 360)
	for slot: int in confirmed_graphs:
		var graph: GraphPlatform = confirmed_graphs[slot]
		graph.graph_label.visible = editing
		if value == "play" and graph.confirmed:
			graph.activate_collision()
		else:
			graph.deactivate_collision()
	if value in ["play_preparing", "play"]:
		ready_label.text = "%s · P%d 영역 · P1/P2 CONFIRMED Graph 유지" % ["PLAY 준비 / 양쪽 ACK 대기" if value == "play_preparing" else "PLAY", view_area]
	else:
		_refresh_graphs()


func prepare_play() -> bool:
	if transport == null or not transport.play_state_matches():
		return false
	for slot: int in [1, 2]:
		if not confirmed_graphs.has(slot):
			return false
		var graph: GraphPlatform = confirmed_graphs[slot]
		var state: Dictionary = transport.graph_states[slot]
		if not graph.confirmed or graph.formula != state["formula"] or not graph.domain_enabled or graph.domain_min != state["min"] or graph.domain_max != state["max"] or graph.collision_body.get_child_count() == 0:
			return false
	present_phase("play_preparing")
	return true
