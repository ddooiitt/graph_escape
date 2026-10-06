extends Control

signal lobby_requested
signal ping_requested
signal disconnect_requested

const EDITOR: GDScript = preload("res://scripts/graph_editor.gd")
const GRAPH: PackedScene = preload("res://scenes/graph_platform.tscn")
const RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")
const PLAYER: PackedScene = preload("res://scenes/coop_player.tscn")
const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
const EDIT_VIEW: Rect2 = Rect2(120, 110, 700, 500)
const COOP_ITEM: GDScript = preload("res://scripts/coop_math_item.gd")
const COOP_HAZARD: GDScript = preload("res://scripts/coop_hazard.gd")
const ITEM_LABELS: Dictionary = {"differentiate": "d/dx", "integrate": "∫", "gravity": "G"}
@export var stage_number: int = 1
var header: HBoxContainer
var _full_world: bool = false
var players: Dictionary[int, CharacterBody2D] = {}
var spawn_positions: Dictionary[int, Vector2] = {}
var host_start_label: Label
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
var play_hint_label: Label
var edit_status_labels: Dictionary[int, Label] = {}
var edit_status_rows: Dictionary[int, PanelContainer] = {}
var edit_status_panel: VBoxContainer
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
var coins: Dictionary[String, Area2D] = {}
var exits: Array[Area2D] = []
var status_hud: VBoxContainer
var status_rows: Dictionary[int, PanelContainer] = {}
var status_labels: Dictionary[int, Label] = {}
var edit_request_labels: Dictionary[int, Label] = {}
var _presented_phase: String = ""
var _restore_draft_pending: bool = false
var coin_label: Label
var clear_label: Label
var display_names: Dictionary[int, String] = {}
var camera_target_slot: int = 0
var camera_bounds: Rect2
var _pending_respawns: Dictionary[int, Dictionary] = {}
var _local_wait_release: bool = false
# Shared PLAY world presentation (Host-confirmed state lives in the Transport).
var items: Dictionary[String, Area2D] = {}
var hazards: Array[Area2D] = []
var preview_graphs: Dictionary[int, GraphPlatform] = {}
var spawn_markers: Dictionary[int, Node2D] = {}
var inventory_labels: Dictionary[int, Label] = {}
var _death_pending: bool = false
var _death_reason: String = ""
# Local Item use. The World keeps running; only this player's Camera zooms out.
var item_ui: PanelContainer
var item_title: Label
var item_targets: Array[Button] = []
var item_constant_row: HBoxContainer
var item_constant: LineEdit
var item_result_label: Label
var item_apply: Button
var gravity_ui: PanelContainer
var _item_kind: String = ""
var _item_target: int = 1
var _item_count_before: int = 0
var _overview: bool = false
var pause_overlay: ColorRect
var pause_resume: Button
var confirm_overlay: ColorRect
var confirm_label: Label
var confirm_ok: Button
var _confirm_action: Callable
var clear_actions: HBoxContainer
var clear_retry: Button
var clear_next: Button
var clear_select: Button

func _ready() -> void:
	theme = WARM_THEME
	# Reuse the existing panel builder without running SP lifecycle or Graph handlers.
	var builder: CanvasLayer = EDITOR.new() as CanvasLayer
	builder.call("create_editor_ui")
	editor_panel = builder.get("editor_panel") as PanelContainer
	editor_panel.offset_top = -360.0
	formula_input = builder.get("formula_input") as LineEdit
	domain_min_input = builder.get("domain_min_input") as LineEdit
	domain_max_input = builder.get("domain_max_input") as LineEdit
	(builder.get("editor_title") as Label).text = "FORMULA"
	(builder.get("domain_row") as Control).hide()
	domain_toggle = builder.get("domain_toggle") as CheckBox
	confirm_button = builder.get("save_button") as Button
	error_label = builder.get("formula_error") as Label
	domain_min_input.text = "0"
	domain_max_input.text = "28"
	confirm_button.text = "CONFIRM"
	ready_button = builder.get("editor_cancel_button") as Button
	ready_button.text = "READY"
	# Reuse the two existing buttons; keep Confirm before Ready.
	confirm_button.get_parent().move_child(confirm_button, 0)
	builder.remove_child(editor_panel)
	add_child(editor_panel)
	builder.free() # Disconnect SP callbacks; no Player, Save or stage lifecycle is instantiated.
	_prepare_editor_visuals()
	editor_panel.show()
	header = HBoxContainer.new()
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 24
	header.offset_right = -24
	header.offset_top = 14
	header.offset_bottom = 50
	header.add_theme_constant_override("separation", 8)
	add_child(header)
	title = Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override("font_size", 20)
	header.add_child(title)
	# Compact secondary network controls; same signals and ESC/Lobby flow.
	for text: String in ["STAGE SELECT", "PING", "방 나가기"]:
		var button: Button = Button.new()
		button.text = text
		button.custom_minimum_size = Vector2(96, 36)
		button.add_theme_font_size_override("font_size", 15)
		header.add_child(button)
		actions.append(button)
	play_button = Button.new()
	play_button.text = "PLAY"
	play_button.theme_type_variation = &"CoralButton"
	play_button.custom_minimum_size = Vector2(140, 48)
	confirm_button.get_parent().add_child(play_button)
	host_start_label = Label.new()
	host_start_label.text = "Host가 시작합니다"
	host_start_label.add_theme_font_size_override("font_size", 16)
	confirm_button.get_parent().add_child(host_start_label)
	play_hint_label = Label.new()
	play_hint_label.add_theme_font_size_override("font_size", 15)
	play_hint_label.add_theme_color_override("font_color", Color("6b6a64"))
	confirm_button.get_parent().add_child(play_hint_label)
	confirm_button.get_parent().move_child(play_hint_label, play_button.get_index())
	play_button.pressed.connect(func() -> void:
		if transport != null:
			transport.request_play()
	)
	# Back = shared Stage Select (connection kept); leaving the room is separate.
	actions[0].pressed.connect(func() -> void: _ask("진행을 포기하고 Stage Select로 돌아갈까요?", _flow.bind("stage_select")))
	actions[1].pressed.connect(func() -> void: ping_requested.emit())
	actions[2].pressed.connect(func() -> void: _ask("방을 나가 연결을 종료할까요?", func() -> void: disconnect_requested.emit()))
	ready_label = Label.new()
	ready_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	ready_label.offset_left = 24
	ready_label.offset_right = -24
	ready_label.offset_top = 58
	ready_label.offset_bottom = 82
	ready_label.add_theme_font_size_override("font_size", 16)
	ready_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(ready_label)
	formula_input.text_changed.connect(func(_text: String) -> void: _draft_changed())
	confirm_button.pressed.connect(_confirm)
	ready_button.pressed.connect(_toggle_ready)
	resized.connect(_layout_world)
	editor_panel.minimum_size_changed.connect(_layout_world)
	(get_node("WorldBackground") as ColorRect).color = PALETTE.WORLD
	set_edit_enabled(false)
	_build_status_hud()
	_build_item_ui()
	_build_pause_ui()
	_build_confirm_ui()


func _prepare_editor_visuals() -> void:
	# Overrides are removed only from this detached Co-op copy of the SP builder.
	editor_panel.theme = WARM_THEME
	_warm_controls(editor_panel)
	confirm_button.theme_type_variation = &"CoralButton"
	ready_button.theme_type_variation = &"PrimaryButton"
	var margin: MarginContainer = editor_panel.get_child(0) as MarginContainer
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 8)
	var box: VBoxContainer = formula_input.get_parent().get_parent() as VBoxContainer
	box.add_theme_constant_override("separation", 6)
	# The inherited example repeats input hints and adds unnecessary height.
	(box.get_child(box.get_child_count() - 2) as Control).hide()
	error_label.add_theme_font_size_override("font_size", 16)
	(box.get_child(0) as Label).add_theme_font_size_override("font_size", 18)
	# One wrapping row keeps the inactive Composer compact; it never inserts text.
	var composer: HFlowContainer = HFlowContainer.new()
	composer.add_theme_constant_override("h_separation", 5)
	composer.add_theme_constant_override("v_separation", 4)
	box.add_child(composer)
	box.move_child(composer, 2)
	var hint: Label = Label.new()
	hint.text = "FORMULA BUTTONS · 준비 중 (직접 입력)"
	hint.add_theme_font_size_override("font_size", 14)
	hint.add_theme_color_override("font_color", Color("6b6a64"))
	composer.add_child(hint)
	for tokens: PackedStringArray in [PackedStringArray(["1", "2", "3", "x", "+", "-", "*", "/", "^", "(", ")"]), PackedStringArray(["sin", "cos", "sqrt", "abs", "log", "pi", "e", "Backspace", "Clear"])]:
		for token: String in tokens:
			var button: Button = Button.new()
			button.text = token
			button.disabled = true
			button.focus_mode = Control.FOCUS_NONE
			button.tooltip_text = "Formula Composer 준비 중. 수식 입력창에 직접 입력하세요."
			button.custom_minimum_size = Vector2(38, 24)
			button.add_theme_font_size_override("font_size", 13)
			var style: StyleBoxFlat = WARM_THEME.get_stylebox("disabled", "Button").duplicate() as StyleBoxFlat
			style.content_margin_top = 3
			style.content_margin_bottom = 3
			style.content_margin_left = 8
			style.content_margin_right = 8
			button.add_theme_stylebox_override("disabled", style)
			composer.add_child(button)


func _warm_controls(node: Node) -> void:
	if node is Control:
		var control: Control = node as Control
		for style: StringName in [&"panel", &"normal", &"hover", &"pressed", &"disabled", &"focus"]:
			control.remove_theme_stylebox_override(style)
		if control is Label or control is LineEdit or control is Button:
			control.add_theme_color_override("font_color", Color("21384f"))
	for child: Node in node.get_children():
		_warm_controls(child)


func set_participants(host_name: String, client_name: String) -> void:
	display_names = {1: host_name, 2: client_name}
	_participant_names = "P1 %s · P2 %s" % [host_name, client_name]
	title.text = "STAGE %d / EDIT" % stage_number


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
		confirmed_graphs[slot] = _new_graph("P%d Graph" % slot, slot)
	preview = _new_graph("미리보기", owner_slot)
	for slot: int in [1, 2]:
		preview_graphs[slot] = _new_graph("P%d 미리보기" % slot, slot)
		spawn_markers[slot] = _new_spawn_marker(slot)
	# One small card per slot; the border is the persistent ownership color.
	edit_status_panel = VBoxContainer.new()
	edit_status_panel.add_theme_constant_override("separation", 10)
	add_child(edit_status_panel)
	for slot: int in [1, 2]:
		var card: PanelContainer = PanelContainer.new()
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("fae9d2")
		style.border_color = PALETTE.owner_color(slot)
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
		style.content_margin_left = 12
		style.content_margin_right = 12
		style.content_margin_top = 8
		style.content_margin_bottom = 8
		card.add_theme_stylebox_override("panel", style)
		edit_status_panel.add_child(card)
		edit_status_rows[slot] = card
		var label: Label = Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override("font_color", Color("21384f"))
		card.add_child(label)
		edit_status_labels[slot] = label
	transport.graphs_changed.connect(_refresh_graphs)
	transport.players_changed.connect(_apply_players)
	transport.objectives_changed.connect(_apply_objectives)
	transport.respawns_changed.connect(_queue_respawns)
	transport.edit_requests_changed.connect(_apply_edit_requests)
	transport.world_changed.connect(_apply_world)
	transport.attempt_reset.connect(_on_attempt_reset)
	var data: StageData = (world.get_node("CoordinateGrid") as Node2D).get("data") as StageData
	camera_bounds = data.get_grid_bounds()
	var coin_ids: Array[String] = []
	var item_ids: Dictionary[String, String] = {}
	for child: Node in world.get_children():
		if child is Area2D and child.has_method("present_collected"):
			var coin_id: String = child.get("coin_id")
			assert(not coin_id.is_empty() and not coins.has(coin_id), "Co-op Coin ID must be unique and stable")
			coins[coin_id] = child as Area2D
			coin_ids.append(coin_id)
			child.set("stage", self)
		elif child is Area2D and child.get_script() == preload("res://scripts/coop_exit.gd"):
			exits.append(child as Area2D)
			child.set("stage", self)
		elif child is Area2D and child.get_script() == COOP_ITEM:
			var key: String = child.get("item_key")
			assert(not key.is_empty() and not items.has(key), "Co-op Item key must be unique and stable")
			items[key] = child as Area2D
			item_ids[key] = String(child.get("item_id"))
			child.set("stage", self)
		elif child is Area2D and child.get_script() == COOP_HAZARD:
			hazards.append(child as Area2D)
			child.set("stage", self)
	assert(exits.size() == 1, "Each Co-op Stage has exactly one shared Exit")
	transport.register_stage(coin_ids, item_ids, data.default_gravity_direction)
	_apply_objectives()
	_refresh_graphs()


func _input(event: InputEvent) -> void:
	if transport == null:
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not event.is_echo() and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_escape()
		return
	if confirm_overlay.visible:
		return # Dialog buttons keep their own GUI activation.
	if transport.phase == "play" and _item_input(event):
		get_viewport().set_input_as_handled()
		return
	if transport.phase == "play" and event.is_action("restart"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("restart") and not event.is_echo():
			transport.toggle_edit_request()
		return
	if transport.phase == "play" and event is InputEventKey and (event.is_action("move_left") or event.is_action("move_right") or event.is_action("jump") or event.is_action("ui_up") or event.is_action("ui_down")):
		get_viewport().set_input_as_handled() # Gameplay Space cannot activate a focused network button.
		return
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


func _new_graph(label: String, slot: int) -> GraphPlatform:
	var graph: GraphPlatform = GRAPH.instantiate() as GraphPlatform
	graph.position = Vector2(120, 560)
	graph.x_min = RULES.X_MIN
	graph.x_max = RULES.X_MAX
	graph.graph_name = label
	graph.graph_color = PALETTE.owner_color(slot)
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
	play_button.visible = transport != null and transport.role == "host"
	host_start_label.visible = transport != null and transport.role == "client"
	play_hint_label.text = _play_block_reason() if play_button.visible and play_button.disabled else ""
	play_hint_label.visible = not play_hint_label.text.is_empty()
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
	# GraphPlatform already dims a draft to 0.35. Set the Co-op display alpha
	# directly instead of multiplying another alpha and losing ownership color.
	var draft_color: Color = PALETTE.owner_color(owner_slot)
	draft_color.a = PALETTE.PREVIEW_ALPHA
	preview.graph_line.default_color = draft_color
	for line: Line2D in preview.extra_lines:
		line.default_color = draft_color
	preview.graph_label.modulate = draft_color
	preview.visible = not _matches(state)
	error_label.text = "미리보기 · Enter로 확정"
	confirm_button.disabled = not _active or state.is_empty()


## Display-only explanation mirroring the Host's own PLAY conditions; the
## Transport still revalidates on request_play().
func _play_block_reason() -> String:
	if transport.phase != "edit":
		return ""
	if transport.remote_id == 0 or transport.player_names.size() != 2:
		return "상대 연결 대기"
	if transport.graph_states.size() != 2:
		return "Graph 상태 대기"
	var missing: Array[String] = []
	for slot: int in [1, 2]:
		if not transport.graph_states[slot].get("valid", false):
			missing.append("P%d Graph 확정" % slot)
		elif not transport.graph_states[slot].get("ready", false):
			missing.append("P%d READY" % slot)
	return "대기: " + ", ".join(missing) if not missing.is_empty() else ""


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
	for slot: int in [1, 2]:
		var state: Dictionary = transport.graph_states[slot]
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
	for slot: int in [1, 2]:
		var state: Dictionary = transport.graph_states[slot]
		var spawn: Vector2 = _compute_spawn(slot) if transport.phase == "edit" else Vector2.INF
		spawn_markers[slot].visible = spawn.is_finite()
		if spawn.is_finite():
			spawn_markers[slot].position = spawn
		edit_status_labels[slot].text = "● P%d %s%s\nGraph %s\n%s\n%s" % [slot, display_names.get(slot, ""), " (나)" if slot == owner_slot else "", "확정" if state["valid"] else "작성 중", "✓ READY" if state["ready"] else "NOT READY", "시작 위치 표시됨" if spawn.is_finite() else "시작 위치 미정"]
	# Cross ownership: the local Graph is the partner's PLAY path.
	if _restore_draft_pending and not transport.graph_states[1]["ready"] and not transport.graph_states[2]["ready"]:
		formula_input.text = transport.graph_states[owner_slot]["formula"]
		_restore_draft_pending = false
	ready_label.text = "P%d 담당 Graph · x = %s ~ %s  ·  이 Graph 위를 P%d %s 플레이어가 달립니다" % [owner_slot, RULES.minimum(owner_slot), RULES.maximum(owner_slot), 3 - owner_slot, display_names.get(3 - owner_slot, "")]
	var stage_hint: String = ((world.get_node("CoordinateGrid") as Node2D).get("data") as StageData).hint
	if not stage_hint.is_empty():
		ready_label.text += "\n" + stage_hint
	_update_preview()


func present_phase(value: String) -> void:
	var editing: bool = value == "edit"
	if editing and _presented_phase == "play":
		_restore_draft_pending = true
	_presented_phase = value
	title.text = "STAGE %d / %s" % [stage_number, "PLAY 준비" if value == "play_preparing" else value.to_upper()]
	if value != "play":
		_close_item_ui(false)
	for marker: Node2D in spawn_markers.values():
		marker.visible = marker.visible and editing
	set_edit_enabled(editing)
	editor_panel.visible = editing
	# Only canvas layout/visibility changes; World/body transforms never change.
	_full_world = value in ["play_preparing", "play"]
	header.visible = not _full_world
	ready_label.visible = not _full_world
	_layout_world()
	var grid: Node2D = get_node("WorldView/Viewport/World/CoordinateGrid") as Node2D
	grid.visible = editing
	if edit_status_panel != null:
		edit_status_panel.visible = editing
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
	if value == "play":
		_spawn_players()
		_start_follow_camera()
	else:
		_clear_players()
	_apply_objectives()
	_apply_world()


func _layout_world() -> void:
	var view: SubViewportContainer = get_node("WorldView") as SubViewportContainer
	var background: ColorRect = get_node("WorldBackground") as ColorRect
	var rectangle: Rect2 = Rect2(Vector2.ZERO, size)
	if not _full_world:
		# Size the workspace to its content, then give the Preview the rest at
		# the authored 700x500 aspect so Graph slopes are not distorted.
		editor_panel.offset_top = -editor_panel.get_combined_minimum_size().y - 16.0
		var status_width: float = 240.0
		var top: float = 92.0
		var available: Vector2 = Vector2(size.x - 48.0 - status_width - 16.0, size.y + editor_panel.offset_top - 16.0 - 12.0 - top)
		var height: float = maxf(100.0, minf(available.y, available.x * EDIT_VIEW.size.y / EDIT_VIEW.size.x))
		var width: float = height * EDIT_VIEW.size.x / EDIT_VIEW.size.y
		var left: float = floorf((size.x - width - 16.0 - status_width) * 0.5)
		rectangle = Rect2(left, top, width, height)
	if edit_status_panel != null:
		edit_status_panel.position = Vector2(rectangle.end.x + 16, rectangle.position.y)
		edit_status_panel.size = Vector2(240, 0)
	view.position = rectangle.position
	view.size = rectangle.size
	background.position = rectangle.position
	background.size = rectangle.size
	if camera != null:
		# Fit the existing 700x500 area view without cropping its vertical bounds.
		# Zoom affects rendering only, including when the window is resized.
		# Both phases use one uniform factor. In EDIT the pane already has the
		# 700x500 aspect, so it still shows exactly the owned x range.
		var zoom_factor: float = minf(rectangle.size.x / EDIT_VIEW.size.x, rectangle.size.y / EDIT_VIEW.size.y)
		camera.zoom = Vector2.ONE * zoom_factor
		if _overview:
			_apply_overview_view()
		elif camera_target_slot != 0:
			_align_camera()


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
	spawn_positions.clear()
	for slot: int in [1, 2]:
		var spawn: Vector2 = _compute_spawn(slot)
		if not spawn.is_finite():
			return false
		spawn_positions[slot] = spawn
	present_phase("play_preparing")
	return true


## The single Spawn rule for PLAY and the EDIT start marker: an actual collision
## segment of the partner-owned confirmed Graph near its area's middle. It only
## chooses a start above terrain; support is exclusively move_and_slide().
func _compute_spawn(slot: int) -> Vector2:
	var graph: GraphPlatform = confirmed_graphs.get(3 - slot)
	if graph == null or not graph.confirmed or not graph.visible:
		return Vector2.INF
	var target: float = (graph.domain_min + graph.domain_max) * 25.0
	var best: float = INF
	var spawn: Vector2 = Vector2.INF
	for child: Node in graph.collision_body.get_children():
		var shape: SegmentShape2D = (child as CollisionShape2D).shape as SegmentShape2D
		if shape == null or is_equal_approx(shape.a.x, shape.b.x):
			continue
		var x: float = clampf(target, minf(shape.a.x, shape.b.x), maxf(shape.a.x, shape.b.x))
		if absf(x - target) >= best:
			continue
		best = absf(x - target)
		var y: float = lerpf(shape.a.y, shape.b.y, (x - shape.a.x) / (shape.b.x - shape.a.x))
		spawn = graph.to_global(Vector2(x, y - 105.0))
	return spawn


func _spawn_players() -> void:
	if not players.is_empty():
		return
	if spawn_positions.size() != 2:
		transport.request_lobby_return()
		return
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()
	for slot: int in [1, 2]:
		var player: CharacterBody2D = PLAYER.instantiate() as CharacterBody2D
		player.name = "P%d" % slot
		player.set("slot", slot)
		player.set("authoritative", transport.role == "host")
		player.set("predicted", transport.role == "client" and slot == 2)
		var data: StageData = world.get_node("CoordinateGrid").get("data") as StageData
		player.set("play_bounds", data.get_play_bounds())
		player.set("death_margin_pixels", data.death_margin_units * data.pixels_per_unit)
		player.position = spawn_positions[slot]
		world.add_child(player)
		players[slot] = player
		player.call("set_display_name", display_names.get(slot, ""))
		player.call("apply_shared_gravity", transport.gravity)
	transport.begin_objectives()
	transport.begin_world()
	transport.physics_trace("spawn", {"positions": [str(spawn_positions[1]), str(spawn_positions[2])]})
	if not transport.player_states.is_empty():
		_apply_players()


func _clear_players() -> void:
	_pending_respawns.clear()
	_local_wait_release = false
	camera_target_slot = 0
	if camera != null:
		camera.position_smoothing_enabled = false
		camera.limit_left = -10000000
		camera.limit_top = -10000000
		camera.limit_right = 10000000
		camera.limit_bottom = 10000000
	for player: CharacterBody2D in players.values():
		player.call("reset_prediction")
		player.set_physics_process(false)
		player.collision_layer = 0
		player.collision_mask = 0
		world.remove_child(player)
		player.queue_free()
	players.clear()


func _apply_players() -> void:
	if transport.player_states.is_empty():
		_clear_players()
		return
	if transport.role == "client" and transport.phase == "play":
		for slot: int in players:
			if transport.player_states.has(slot):
				players[slot].call("queue_snapshot", transport.player_states[slot], transport.player_tick)


func _physics_process(delta: float) -> void:
	if transport == null or transport.phase != "play" or transport.get("_closing") or transport.remote_id == 0 or players.size() != 2:
		return
	if transport.coop_clear:
		return
	if transport.role == "host" and _death_pending:
		# One joint reset per tick, however many contacts/falls were reported.
		_death_pending = false
		_joint_reset(_death_reason)
	if transport.coop_paused:
		return
	_apply_respawns()
	var axis: float = Input.get_axis("move_left", "move_right")
	var jump: bool = Input.is_action_just_pressed("jump")
	if absf(transport.gravity.x) > 0.5:
		# Same mapping as SP: sideways gravity walks with Up/Down (A/D also work).
		axis = clampf(Input.get_axis("ui_up", "ui_down") + axis, -1.0, 1.0)
	else:
		jump = jump or Input.is_action_just_pressed("ui_up")
	if not _item_kind.is_empty() or confirm_overlay.visible:
		axis = 0.0 # Keys belong to the Item/dialog UI; the body still runs physics.
		jump = false
	if _local_wait_release:
		if is_zero_approx(axis) and not Input.is_action_pressed("jump") and not Input.is_action_pressed("ui_up"):
			_local_wait_release = false
		axis = 0.0
		jump = false
	if transport.role == "client":
		if transport.exited[2]:
			return
		players[2].call("reconcile", transport)
		if transport.get("_input_sequence") % 30 == 0:
			transport.physics_trace("remote_interpolation", {"remote_interp_from_tick": players[1].get("remote_interp_from_tick"), "remote_interp_to_tick": players[1].get("remote_interp_to_tick")})
		if transport.submit_player_input(axis, jump) == OK:
			players[2].call("simulate", delta, axis, jump)
		return
	var intent: Dictionary = transport.take_client_input()
	players[1].call("simulate", delta, axis, jump)
	players[2].call("simulate", delta, intent["axis"], intent["jump"])
	for slot: int in [1, 2]:
		if not transport.exited[slot] and not (players[slot].call("_expanded_play_bounds") as Rect2).has_point(players[slot].position):
			_death_pending = true # Joint reset on the next tick (outside this step).
			_death_reason = "fall"
	transport.publish_players([players[1].call("physical_state", transport.player_tick + 1), players[2].call("physical_state", transport.last_input_sequence)])


func _respawn_slot(slot: int) -> void:
	var generation: int = transport.respawn_generations[slot] + 1
	players[slot].call("reset_for_respawn", spawn_positions[slot], generation, transport.player_tick + 1)
	var state: Dictionary = players[slot].call("physical_state", 0 if slot == 2 else transport.player_tick + 1)
	# The reset is airborne, regardless of the old CharacterBody floor cache.
	state["grounded"] = false
	transport.publish_respawn(slot, state)
	if slot == owner_slot:
		_local_wait_release = _held_movement_input()
		_align_camera()
	_respawn_trace("host_respawn", slot)


func _queue_respawns() -> void:
	if transport.respawn_states.is_empty():
		_pending_respawns.clear()
		return
	if transport.role != "client":
		return
	for slot: int in transport.respawn_states:
		if players.has(slot) and int(players[slot].get("respawn_generation")) < transport.respawn_generations[slot]:
			_pending_respawns[slot] = transport.respawn_states[slot].duplicate(true)


func _apply_respawns() -> void:
	for slot: int in _pending_respawns:
		if transport.exited[slot] or not players.has(slot):
			continue
		var packet: Dictionary = _pending_respawns[slot]
		var state: Dictionary = packet["state"]
		var spawn: Vector2 = Vector2(state["position"][0], state["position"][1])
		players[slot].call("reset_for_respawn", spawn, int(packet["generation"]), int(packet["tick"]))
		if slot == owner_slot:
			_local_wait_release = _held_movement_input()
			_align_camera()
		_respawn_trace("client_respawn", slot)
	_pending_respawns.clear()


func _respawn_trace(event: String, slot: int) -> void:
	if "--respawn-trace" in OS.get_cmdline_user_args():
		print("RESPAWN_TRACE " + JSON.stringify({"event": event, "slot": slot, "death_reason": "stage_bounds", "respawn_generation": transport.respawn_generations[slot], "spawn_position": str(spawn_positions[slot]), "authoritative_position": str(players[slot].position), "input_sequence": transport.last_input_sequence if transport.role == "host" else transport.get("_input_sequence"), "unacked_history_count": transport.input_history.size(), "camera_target_slot": camera_target_slot, "camera_position": str(camera.position), "exited_state": transport.exited, "team_coin_count": transport.collected_coins.size(), "gameplay_revision": transport.gameplay_revision, "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "tick": transport.player_tick}))


func _held_movement_input() -> bool:
	return not is_zero_approx(Input.get_axis("move_left", "move_right")) or Input.is_action_pressed("jump") or Input.is_action_pressed("ui_up")


func _start_follow_camera() -> void:
	camera_target_slot = owner_slot
	camera.limit_left = roundi(camera_bounds.position.x)
	camera.limit_top = roundi(camera_bounds.position.y)
	camera.limit_right = roundi(camera_bounds.end.x)
	camera.limit_bottom = roundi(camera_bounds.end.y)
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 12.0
	_align_camera()


func _align_camera() -> void:
	if camera_target_slot == 0 or not players.has(camera_target_slot) or transport.exited[camera_target_slot]:
		return
	camera.position = players[camera_target_slot].position
	camera.reset_smoothing()
	camera.force_update_scroll()


func _freeze_camera() -> void:
	if camera != null and camera.position_smoothing_enabled:
		camera.position = camera.get_screen_center_position()
		camera.position_smoothing_enabled = false
		camera.reset_smoothing()
		camera.force_update_scroll()


func _process(_delta: float) -> void:
	_separate_name_tags()
	if _overview or camera_target_slot == 0 or transport == null or transport.phase != "play" or transport.coop_clear or transport.exited[camera_target_slot] or not players.has(camera_target_slot):
		return
	# Presentation only: never writes body/Graph/World position or velocity.
	camera.position = players[camera_target_slot].position


## Presentation only: when both visible name tags would overlap, push them
## apart sideways (then stack P2 higher) so each name stays readable.
func _separate_name_tags() -> void:
	if players.size() != 2:
		return
	var rects: Dictionary[int, Rect2] = {}
	for slot: int in [1, 2]:
		var player: CharacterBody2D = players[slot]
		var tag_size: Vector2 = player.call("label_size")
		var anchor: Vector2 = player.position + (player.call("label_anchor") as Vector2)
		rects[slot] = Rect2(anchor - tag_size * Vector2(0.5, 1.0), tag_size)
	var nudges: Dictionary[int, Vector2] = {1: Vector2.ZERO, 2: Vector2.ZERO}
	if players[1].visible and players[2].visible and rects[1].grow(2.0).intersects(rects[2]):
		var left_slot: int = 1 if rects[1].get_center().x <= rects[2].get_center().x else 2
		var needed: float = (rects[1].size.x + rects[2].size.x) * 0.5 + 4.0 - absf(rects[1].get_center().x - rects[2].get_center().x)
		var push: float = minf(needed * 0.5, 36.0)
		nudges[left_slot] = Vector2(-push, 0)
		nudges[3 - left_slot] = Vector2(push, 0)
		if push < needed * 0.5:
			nudges[2].y = -(rects[2].size.y + 2.0)
	for slot: int in [1, 2]:
		players[slot].call("set_label_nudge", nudges[slot])


func objective_contact(area: Area2D, body: Node2D, coin_id: String) -> void:
	if transport == null or transport.role != "host" or transport.phase != "play" or transport.coop_clear:
		return
	if not area.has_overlapping_bodies() or not area.overlaps_body(body):
		return
	var slot: int = 0
	for candidate: int in players:
		if players[candidate] == body:
			slot = candidate
	if slot == 0 or transport.exited[slot] or not body.get("stage_active"):
		return
	if (coin_id.is_empty() and area not in exits) or (not coin_id.is_empty() and coins.get(coin_id) != area):
		return
	transport.accept_objective_contact(coin_id, slot)


func _build_status_hud() -> void:
	status_hud = VBoxContainer.new()
	status_hud.position = Vector2(20, 20)
	status_hud.add_theme_constant_override("separation", 6)
	status_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(status_hud) # Above the WorldView; screen-space, independent of camera.
	for slot: int in [1, 2]:
		var panel: PanelContainer = PanelContainer.new()
		panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		status_hud.add_child(panel)
		status_rows[slot] = panel
		var row: HBoxContainer = HBoxContainer.new()
		var slot_box: VBoxContainer = VBoxContainer.new()
		panel.add_child(row)
		var marker: Label = Label.new()
		marker.text = "●"
		marker.add_theme_color_override("font_color", PALETTE.owner_color(slot))
		marker.add_theme_font_size_override("font_size", 16)
		row.add_child(marker)
		row.add_child(slot_box)
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", 17)
		label.add_theme_color_override("font_color", Color("21384f"))
		slot_box.add_child(label)
		status_labels[slot] = label
		var request_label: Label = Label.new()
		request_label.add_theme_font_size_override("font_size", 14)
		request_label.add_theme_color_override("font_color", PALETTE.owner_color(slot))
		slot_box.add_child(request_label)
		edit_request_labels[slot] = request_label
		var inventory_label: Label = Label.new()
		inventory_label.add_theme_font_size_override("font_size", 13)
		inventory_label.add_theme_color_override("font_color", Color("5f6b73"))
		slot_box.add_child(inventory_label)
		inventory_labels[slot] = inventory_label
	# Team Coin gets its own compact row with the Coin color as its marker.
	var coin_row: PanelContainer = PanelContainer.new()
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var coin_style: StyleBoxFlat = StyleBoxFlat.new()
	coin_style.bg_color = Color("fff3df")
	coin_style.border_color = Color("c9a24a")
	coin_style.set_border_width_all(2)
	coin_style.set_corner_radius_all(6)
	coin_style.content_margin_left = 10
	coin_style.content_margin_right = 10
	coin_style.content_margin_top = 4
	coin_style.content_margin_bottom = 4
	coin_row.add_theme_stylebox_override("panel", coin_style)
	status_hud.add_child(coin_row)
	var coin_box: HBoxContainer = HBoxContainer.new()
	coin_row.add_child(coin_box)
	var coin_marker: Label = Label.new()
	coin_marker.text = "●"
	coin_marker.add_theme_color_override("font_color", Color("edc76b"))
	coin_marker.add_theme_font_size_override("font_size", 16)
	coin_box.add_child(coin_marker)
	coin_label = Label.new()
	coin_label.add_theme_font_size_override("font_size", 17)
	coin_label.add_theme_color_override("font_color", Color("21384f"))
	coin_box.add_child(coin_label)
	clear_label = Label.new()
	clear_label.text = "STAGE CLEAR"
	clear_label.add_theme_font_size_override("font_size", 40)
	clear_label.add_theme_color_override("font_color", Color("21384f"))
	clear_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(clear_label)
	clear_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	clear_label.offset_top = 32
	clear_label.offset_bottom = 90
	# Host confirms; a Client button sends a request (same transport API).
	clear_actions = HBoxContainer.new()
	clear_actions.alignment = BoxContainer.ALIGNMENT_CENTER
	clear_actions.add_theme_constant_override("separation", 12)
	add_child(clear_actions)
	clear_actions.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	clear_actions.offset_top = 96
	clear_actions.offset_bottom = 144
	clear_retry = _hud_button(clear_actions, "RETRY", _flow.bind("retry"))
	clear_next = _hud_button(clear_actions, "NEXT STAGE", _flow.bind("next"))
	clear_next.theme_type_variation = &"CoralButton"
	clear_select = _hud_button(clear_actions, "STAGE SELECT", _flow.bind("stage_select"))
	status_hud.hide()
	clear_label.hide()
	clear_actions.hide()


func _apply_objectives() -> void:
	if transport == null:
		return
	var playing: bool = transport.phase == "play"
	var monitoring: bool = playing and transport.role == "host" and not transport.coop_clear
	for coin_id: String in coins:
		coins[coin_id].call("present_collected", transport.collected_coins.has(coin_id), monitoring)
	for area: Area2D in exits:
		area.set_deferred("monitoring", monitoring)
	status_hud.visible = playing
	clear_label.visible = playing and transport.coop_clear
	var show_clear: bool = playing and transport.coop_clear
	if show_clear and not clear_actions.visible:
		_close_item_ui(false)
		clear_retry.grab_focus.call_deferred()
	clear_actions.visible = show_clear
	clear_next.visible = RULES.valid_stage(stage_number + 1)
	coin_label.text = "TEAM COIN %d / %d" % [transport.collected_coins.size(), coins.size()]
	for slot: int in [1, 2]:
		var completed: bool = transport.exited[slot]
		status_labels[slot].text = "P%d %s%s · %s" % [slot, "✓ " if completed else "", display_names.get(slot, ""), "탈출 완료" if completed else "플레이 중"]
		var style: StyleBoxFlat = StyleBoxFlat.new()
		style.bg_color = Color("fff3df")
		style.border_color = Color("55AD70") if completed else PALETTE.owner_color(slot)
		style.set_border_width_all(2)
		style.set_corner_radius_all(6)
		style.content_margin_left = 10
		style.content_margin_right = 10
		style.content_margin_top = 4
		style.content_margin_bottom = 7
		status_rows[slot].add_theme_stylebox_override("panel", style)
		if completed and players.has(slot):
			players[slot].call("finish_exit")
			if slot == camera_target_slot:
				_freeze_camera()
	if transport.coop_clear:
		_freeze_camera()
		for graph: GraphPlatform in confirmed_graphs.values():
			graph.deactivate_collision()
	_apply_edit_requests()


func _apply_edit_requests() -> void:
	if transport == null:
		return
	for slot: int in edit_request_labels:
		edit_request_labels[slot].text = "↻ EDIT 요청 · R 취소" if transport.edit_requests[slot] else ""
		edit_request_labels[slot].visible = transport.phase == "play" and transport.edit_requests[slot] and not transport.coop_clear


# ==========================================
# Co-op rules: joint Death, shared world, Items, flow
# ==========================================

func _slot_of(body: Node2D) -> int:
	for candidate: int in players:
		if players[candidate] == body:
			return candidate
	return 0


## Host: a real hazard contact of an active Player kills the whole attempt.
func hazard_contact(area: Area2D, body: Node2D) -> void:
	if transport == null or transport.role != "host" or transport.phase != "play" or transport.coop_clear or transport.coop_paused:
		return
	if not area.overlaps_body(body):
		return
	var slot: int = _slot_of(body)
	if slot == 0 or transport.exited[slot] or not body.get("stage_active"):
		return
	_death_pending = true # Applied once at the next Host physics tick.
	_death_reason = "hazard"


## Host: a real field Item contact; the Transport confirms one taker.
func item_contact(area: Area2D, body: Node2D, item_key: String) -> void:
	if transport == null or transport.role != "host" or transport.phase != "play" or transport.coop_clear or transport.coop_paused:
		return
	if not area.overlaps_body(body) or items.get(item_key) != area:
		return
	var slot: int = _slot_of(body)
	if slot == 0 or transport.exited[slot] or not body.get("stage_active"):
		return
	transport.accept_item_contact(item_key, slot)


func _joint_reset(reason: String) -> void:
	if not transport.begin_joint_reset(reason):
		return
	# Terrain/gravity/items were already restored by world_changed. Both bodies
	# (an exited one included) return to this PLAY's Spawn with new generations.
	for slot: int in [1, 2]:
		_respawn_slot(slot)


func _on_attempt_reset() -> void:
	_close_item_ui(false)
	_death_pending = false
	for hazard: Area2D in hazards:
		hazard.call("reset_for_attempt")
	if transport.phase == "play" and not players.is_empty():
		_start_follow_camera()


func _apply_world() -> void:
	if transport == null or world == null:
		return
	var playing: bool = transport.phase == "play"
	var live: bool = playing and not transport.coop_clear and not transport.coop_paused
	for key: String in items:
		items[key].call("present_taken", transport.items_taken.has(key), live and transport.role == "host")
	for hazard: Area2D in hazards:
		hazard.set("gameplay_enabled", live)
		hazard.set_deferred("monitoring", live and transport.role == "host")
	if playing:
		for slot: int in [1, 2]:
			var formula: String = transport.terrain.get(slot, "")
			if not formula.is_empty() and confirmed_graphs.has(slot) and confirmed_graphs[slot].formula != formula:
				_set_terrain(slot, formula)
		for player: CharacterBody2D in players.values():
			player.call("apply_shared_gravity", transport.gravity)
	_draw_previews()
	_refresh_inventory_hud()
	pause_overlay.visible = playing and transport.coop_paused and not transport.coop_clear
	if pause_overlay.visible and not pause_resume.has_focus() and not confirm_overlay.visible:
		pause_resume.grab_focus.call_deferred()
	_sync_item_ui()


## Same owner/color/Domain; only the formula (and its real collision) changes.
func _set_terrain(slot: int, formula: String) -> void:
	var graph: GraphPlatform = confirmed_graphs[slot]
	if not graph.try_set_formula(formula):
		return
	graph.set_domain(true, RULES.minimum(slot), RULES.maximum(slot))
	graph.confirmed = true
	if transport.phase == "play":
		graph.activate_collision()
	graph.graph_label.visible = transport.phase == "edit"
	_visual_revisions.erase(slot)


## Both screens draw every open preview: requester color, half alpha, no collision.
func _draw_previews() -> void:
	for slot: int in [1, 2]:
		var graph: GraphPlatform = preview_graphs.get(slot)
		if graph == null:
			continue
		var preview: Dictionary = transport.previews.get(slot, {}) if transport.phase == "play" else {}
		var formula: String = String(preview.get("formula", ""))
		var owner: int = RULES.graph_owner(String(preview.get("target", "")))
		if formula.is_empty() or owner == 0:
			graph.hide()
			continue
		graph.graph_name = "P%d 미리보기 %s → P%d Graph" % [slot, ITEM_LABELS.get(preview.get("item"), ""), owner]
		graph.try_set_formula(formula)
		graph.set_domain(true, RULES.minimum(owner), RULES.maximum(owner))
		graph.set_preview_mode()
		var color: Color = PALETTE.owner_color(slot)
		color.a = 0.5
		graph.graph_line.default_color = color
		for line: Line2D in graph.extra_lines:
			line.default_color = color
		graph.graph_label.modulate = color
		graph.graph_label.visible = true
		graph.show()


func _local_item_kinds() -> Array[String]:
	var kinds: Array[String] = []
	var inventory: Dictionary = transport.inventories.get(owner_slot, {})
	for kind: String in RULES.ITEM_KINDS:
		if int(inventory.get(kind, 0)) > 0:
			kinds.append(kind)
	return kinds


func _refresh_inventory_hud() -> void:
	for slot: int in inventory_labels:
		var inventory: Dictionary = transport.inventories.get(slot, {}) if transport.phase == "play" else {}
		var parts: PackedStringArray = PackedStringArray()
		var key: int = 1
		for kind: String in RULES.ITEM_KINDS:
			var count: int = int(inventory.get(kind, 0))
			if count <= 0:
				continue
			parts.append(("[%d] %s×%d" % [key, ITEM_LABELS[kind], count]) if slot == owner_slot else ("%s×%d" % [ITEM_LABELS[kind], count]))
			key += 1
		inventory_labels[slot].text = "ITEM  " + "  ".join(parts)
		inventory_labels[slot].visible = not parts.is_empty()


# ---------- local Item UI ----------

func _hud_button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(170, 44)
	button.add_theme_font_size_override("font_size", 17)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func _build_item_ui() -> void:
	item_ui = PanelContainer.new()
	add_child(item_ui)
	item_ui.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	item_ui.offset_left = 20
	item_ui.offset_right = 640
	item_ui.offset_top = -250
	item_ui.offset_bottom = -20
	item_ui.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	item_ui.add_child(box)
	item_title = Label.new()
	item_title.add_theme_font_size_override("font_size", 16)
	box.add_child(item_title)
	var targets: HBoxContainer = HBoxContainer.new()
	targets.add_theme_constant_override("separation", 8)
	box.add_child(targets)
	for owner: int in [1, 2]:
		var button: Button = Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.clip_text = true
		button.custom_minimum_size = Vector2(290, 40)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_color_override("font_color", PALETTE.owner_color(owner).darkened(0.35))
		button.pressed.connect(_select_target.bind(owner))
		targets.add_child(button)
		item_targets.append(button)
	item_constant_row = HBoxContainer.new()
	box.add_child(item_constant_row)
	var c_label: Label = Label.new()
	c_label.text = "C ="
	item_constant_row.add_child(c_label)
	item_constant = LineEdit.new()
	item_constant.custom_minimum_size = Vector2(140, 36)
	item_constant.text_changed.connect(func(_text: String) -> void: _request_preview())
	item_constant_row.add_child(item_constant)
	item_result_label = Label.new()
	item_result_label.add_theme_font_size_override("font_size", 15)
	item_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(item_result_label)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(buttons)
	var cancel: Button = Button.new()
	cancel.text = "CANCEL [Esc]"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(_close_item_ui.bind(true))
	buttons.add_child(cancel)
	item_apply = Button.new()
	item_apply.text = "APPLY [Enter]"
	item_apply.focus_mode = Control.FOCUS_NONE
	item_apply.theme_type_variation = &"CoralButton"
	item_apply.pressed.connect(_apply_item)
	buttons.add_child(item_apply)
	item_ui.hide()
	gravity_ui = PanelContainer.new()
	add_child(gravity_ui)
	gravity_ui.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	gravity_ui.offset_left = 20
	gravity_ui.offset_right = 520
	gravity_ui.offset_top = -140
	gravity_ui.offset_bottom = -20
	gravity_ui.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var gravity_box: VBoxContainer = VBoxContainer.new()
	gravity_ui.add_child(gravity_box)
	var gravity_title: Label = Label.new()
	gravity_title.text = "중력 G · 두 플레이어 공통 적용 · 방향키 / 버튼 · Esc 취소"
	gravity_title.add_theme_font_size_override("font_size", 15)
	gravity_box.add_child(gravity_title)
	var arrows: HBoxContainer = HBoxContainer.new()
	arrows.add_theme_constant_override("separation", 8)
	gravity_box.add_child(arrows)
	for pair: Array in [["↑", Vector2.UP], ["↓", Vector2.DOWN], ["←", Vector2.LEFT], ["→", Vector2.RIGHT]]:
		var arrow: Button = Button.new()
		arrow.text = pair[0]
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.custom_minimum_size = Vector2(80, 44)
		arrow.pressed.connect(_apply_gravity.bind(pair[1]))
		arrows.add_child(arrow)
	gravity_ui.hide()


func _item_input(event: InputEvent) -> bool:
	if not event is InputEventKey or not (event as InputEventKey).pressed:
		return false
	var key: InputEventKey = event as InputEventKey
	if _item_kind == "gravity":
		var direction: Vector2 = {KEY_UP: Vector2.UP, KEY_W: Vector2.UP, KEY_DOWN: Vector2.DOWN, KEY_S: Vector2.DOWN, KEY_LEFT: Vector2.LEFT, KEY_A: Vector2.LEFT, KEY_RIGHT: Vector2.RIGHT, KEY_D: Vector2.RIGHT}.get(key.keycode, Vector2.ZERO)
		if direction != Vector2.ZERO and not key.echo:
			_apply_gravity(direction)
		return true
	if not _item_kind.is_empty():
		if item_constant.has_focus() and key.keycode not in [KEY_UP, KEY_DOWN, KEY_ENTER, KEY_KP_ENTER, KEY_TAB]:
			return false # Typing the integration constant C.
		if key.echo:
			return true
		match key.keycode:
			KEY_UP, KEY_DOWN, KEY_W, KEY_S:
				_select_target(3 - _item_target)
			KEY_LEFT, KEY_A:
				_select_target(1)
			KEY_RIGHT, KEY_D:
				_select_target(2)
			KEY_ENTER, KEY_KP_ENTER:
				_apply_item()
			KEY_TAB:
				if item_constant_row.visible:
					item_constant.grab_focus()
		return true # The open Item UI owns the keyboard; the body keeps running.
	if not key.echo and key.keycode >= KEY_1 and key.keycode <= KEY_9:
		_open_item(key.keycode - KEY_1)
		return true
	return false


func _open_item(index: int) -> void:
	if transport.phase != "play" or transport.coop_clear or transport.coop_paused or transport.exited[owner_slot] or players.is_empty():
		return
	var kinds: Array[String] = _local_item_kinds()
	if index < 0 or index >= kinds.size():
		return
	_close_item_ui(true)
	_item_kind = kinds[index]
	_item_count_before = int(transport.inventories[owner_slot].get(_item_kind, 0))
	if _item_kind == "gravity":
		gravity_ui.show()
		return
	item_title.text = "%s · 대상 Graph ←/→ · Enter 적용 · Esc 취소 · World는 계속 진행" % ("미분 d/dx" if _item_kind == "differentiate" else "적분 ∫ + C (Tab: C 입력)")
	item_constant_row.visible = _item_kind == "integrate"
	item_constant.text = "0"
	item_ui.show()
	_set_overview(true)
	_select_target(owner_slot)


func _select_target(owner: int) -> void:
	if _item_kind.is_empty() or _item_kind == "gravity":
		return
	_item_target = owner
	_request_preview()


func _item_constant_value() -> float:
	var text: String = item_constant.text.strip_edges()
	return text.to_float() if text.is_valid_float() else NAN


func _update_item_text() -> Dictionary:
	for owner: int in [1, 2]:
		var button: Button = item_targets[owner - 1]
		button.text = "P%d Graph  y = %s" % [owner, transport.terrain.get(owner, "")]
		button.theme_type_variation = &"SelectedStage" if owner == _item_target else &"StageTile"
	var base: String = transport.terrain.get(_item_target, "")
	var constant: float = _item_constant_value() if _item_kind == "integrate" else 0.0
	if _item_kind == "integrate" and not is_finite(constant):
		item_result_label.text = "C는 숫자 상수만 사용할 수 있습니다."
		item_apply.disabled = true
		return {}
	var result: Dictionary = RULES.item_result(_item_kind, base, _item_target, constant)
	item_result_label.text = "P%d Graph  y = %s\n→ %s" % [_item_target, base, result["formula"] if not String(result["formula"]).is_empty() else "적용 불가 · " + String(result["error"])]
	item_apply.disabled = String(result["formula"]).is_empty()
	return result


func _request_preview() -> void:
	if _item_kind not in ["differentiate", "integrate"]:
		return
	var result: Dictionary = _update_item_text()
	if result.is_empty():
		transport.request_item("cancel")
		return
	transport.request_item("preview", _item_kind, RULES.graph_id(_item_target), _item_constant_value() if _item_kind == "integrate" else 0.0)


func _apply_item() -> void:
	if _item_kind not in ["differentiate", "integrate"] or item_apply.disabled:
		return
	var constant: float = _item_constant_value() if _item_kind == "integrate" else 0.0
	transport.request_item("apply", _item_kind, RULES.graph_id(_item_target), constant, transport.terrain.get(_item_target, ""))


func _apply_gravity(direction: Vector2) -> void:
	if _item_kind != "gravity":
		return
	transport.request_item("gravity", "gravity", "", 0.0, "", direction)


func _close_item_ui(send_cancel: bool) -> void:
	var had_preview: bool = transport != null and not (transport.previews.get(owner_slot, {}) as Dictionary).is_empty()
	_item_kind = ""
	if item_ui != null:
		item_ui.hide()
		gravity_ui.hide()
		if item_constant.has_focus():
			item_constant.release_focus()
	_set_overview(false)
	if send_cancel and had_preview and transport.phase == "play":
		transport.request_item("cancel")


func _sync_item_ui() -> void:
	if _item_kind.is_empty():
		return
	if transport.phase != "play" or transport.coop_clear or transport.coop_paused or transport.exited[owner_slot]:
		_close_item_ui(false)
		return
	var count: int = int(transport.inventories[owner_slot].get(_item_kind, 0))
	if count < _item_count_before or count == 0:
		_close_item_ui(false) # Applied (consumed) or lost by a joint reset.
		return
	if _item_kind != "gravity":
		_update_item_text() # Terrain may have changed under an open preview.


# ---------- local Camera overview (presentation only) ----------

func _set_overview(enabled: bool) -> void:
	if _overview == enabled:
		return
	_overview = enabled
	if camera == null:
		return
	if enabled:
		camera.position_smoothing_enabled = false
		_apply_overview_view()
	else:
		_layout_world()
		if camera_target_slot != 0 and transport != null and transport.phase == "play" and not transport.coop_clear:
			camera.position_smoothing_enabled = true
			_align_camera()


## Uniform zoom-out to the whole Stage grid; World/Collision/slopes unchanged.
func _apply_overview_view() -> void:
	var view: Control = get_node("WorldView") as Control
	var factor: float = minf(view.size.x / camera_bounds.size.x, view.size.y / camera_bounds.size.y)
	camera.zoom = Vector2.ONE * factor
	camera.position = camera_bounds.get_center()
	camera.reset_smoothing()
	camera.force_update_scroll()


# ---------- pause / confirm / flow ----------

func _flow(action: String) -> void:
	if transport != null:
		transport.request_flow(action)


func _escape() -> void:
	if confirm_overlay.visible:
		_close_confirm()
		return
	match transport.phase:
		"play":
			if not _item_kind.is_empty():
				_close_item_ui(true)
			elif transport.coop_clear:
				return
			elif transport.coop_paused:
				_flow("resume")
			else:
				_flow("pause")
		"edit":
			_ask("진행을 포기하고 Stage Select로 돌아갈까요?", _flow.bind("stage_select"))


func _build_pause_ui() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.color = Color(0.99, 0.95, 0.87, 0.82)
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	pause_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var label: Label = Label.new()
	label.text = "PAUSED · 두 플레이어 공통"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", 24)
	box.add_child(label)
	pause_resume = _hud_button(box, "RESUME [Esc]", _flow.bind("resume"))
	pause_resume.theme_type_variation = &"PrimaryButton"
	_hud_button(box, "STAGE SELECT", func() -> void: _ask("진행을 포기하고 Stage Select로 돌아갈까요?", _flow.bind("stage_select")))
	_hud_button(box, "방 나가기", func() -> void: _ask("방을 나가 연결을 종료할까요?", func() -> void: disconnect_requested.emit()))
	pause_overlay.hide()


func _build_confirm_ui() -> void:
	confirm_overlay = ColorRect.new()
	confirm_overlay.color = Color(0.13, 0.22, 0.31, 0.35)
	confirm_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(confirm_overlay)
	confirm_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	confirm_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	panel.add_child(box)
	confirm_label = Label.new()
	confirm_label.add_theme_font_size_override("font_size", 20)
	box.add_child(confirm_label)
	var row: HBoxContainer = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	confirm_ok = _hud_button(row, "확인", func() -> void:
		var action: Callable = _confirm_action
		_close_confirm()
		if action.is_valid():
			action.call()
	)
	confirm_ok.theme_type_variation = &"CoralButton"
	var cancel: Button = _hud_button(row, "취소 [Esc]", _close_confirm)
	confirm_ok.focus_neighbor_right = confirm_ok.get_path_to(cancel)
	cancel.focus_neighbor_left = cancel.get_path_to(confirm_ok)
	confirm_overlay.hide()


## Confirm a progress-abandoning action; the safe choice (cancel) has focus.
func _ask(text: String, action: Callable) -> void:
	confirm_label.text = text
	_confirm_action = action
	confirm_overlay.show()
	(confirm_ok.get_parent().get_child(1) as Button).grab_focus()


func _close_confirm() -> void:
	confirm_overlay.hide()
	_confirm_action = Callable()


# ---------- EDIT start position marker ----------

func _new_spawn_marker(slot: int) -> Node2D:
	var marker: Node2D = Node2D.new()
	marker.name = "SpawnMarker%d" % slot
	marker.z_index = 3
	var color: Color = PALETTE.owner_color(slot)
	var box: Polygon2D = Polygon2D.new()
	box.polygon = PackedVector2Array([Vector2(-15, -15), Vector2(15, -15), Vector2(15, 15), Vector2(-15, 15)])
	box.color = Color(color, 0.45)
	marker.add_child(box)
	var outline: Line2D = Line2D.new()
	outline.points = PackedVector2Array([Vector2(-15, -15), Vector2(15, -15), Vector2(15, 15), Vector2(-15, 15), Vector2(-15, -15)])
	outline.width = 2.0
	outline.default_color = color
	marker.add_child(outline)
	var label: Label = Label.new()
	label.text = "P%d %s 시작" % [slot, display_names.get(slot, "")]
	label.position = Vector2(-40, -44)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", PALETTE.TEXT)
	marker.add_child(label)
	world.add_child(marker)
	marker.hide()
	return marker
