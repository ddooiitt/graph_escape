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
	for text: String in ["LOBBY", "PING", "연결 종료"]:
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
	actions[0].pressed.connect(func() -> void: lobby_requested.emit())
	actions[1].pressed.connect(func() -> void: ping_requested.emit())
	actions[2].pressed.connect(func() -> void: disconnect_requested.emit())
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
	title.text = "STAGE 1 / EDIT"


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
	var data: StageData = (world.get_node("CoordinateGrid") as Node2D).get("data") as StageData
	camera_bounds = data.get_grid_bounds()
	for child: Node in world.get_children():
		if child is Area2D and child.has_method("present_collected"):
			var coin_id: String = child.get("coin_id")
			assert(coin_id in transport.COOP_COIN_IDS and not coins.has(coin_id), "Co-op Coin ID must be unique and stable")
			coins[coin_id] = child as Area2D
			child.set("stage", self)
		elif child is Area2D and child.get_script() == preload("res://scripts/coop_exit.gd"):
			exits.append(child as Area2D)
			child.set("stage", self)
	assert(coins.size() == transport.COOP_COIN_IDS.size())
	assert(exits.size() == 1, "Co-op Stage 1 has exactly one shared Exit")
	_apply_objectives()
	_refresh_graphs()


func _input(event: InputEvent) -> void:
	if transport != null and transport.phase == "play" and event.is_action("restart"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("restart") and not event.is_echo():
			transport.toggle_edit_request()
		return
	if transport != null and transport.phase == "play" and event is InputEventKey and (event.is_action("move_left") or event.is_action("move_right") or event.is_action("jump") or event.is_action("ui_up")):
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
		edit_status_labels[slot].text = "● P%d %s%s\nGraph %s\n%s" % [slot, display_names.get(slot, ""), " (나)" if slot == owner_slot else "", "확정" if state["valid"] else "작성 중", "✓ READY" if state["ready"] else "NOT READY"]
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
	# Cross ownership: the local Graph is the partner's PLAY path.
	if _restore_draft_pending and not transport.graph_states[1]["ready"] and not transport.graph_states[2]["ready"]:
		formula_input.text = transport.graph_states[owner_slot]["formula"]
		_restore_draft_pending = false
	ready_label.text = "P%d 담당 Graph · x = %s ~ %s  ·  이 Graph 위를 P%d %s 플레이어가 달립니다" % [owner_slot, RULES.minimum(owner_slot), RULES.maximum(owner_slot), 3 - owner_slot, display_names.get(3 - owner_slot, "")]
	_update_preview()


func present_phase(value: String) -> void:
	var editing: bool = value == "edit"
	if editing and _presented_phase == "play":
		_restore_draft_pending = true
	_presented_phase = value
	title.text = "STAGE 1 / %s" % ["PLAY 준비" if value == "play_preparing" else value.to_upper()]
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
		if camera_target_slot != 0:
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
		# Locate an actual collision segment near the area's middle. This chooses
		# only a spawn above terrain; support is exclusively move_and_slide().
		var graph: GraphPlatform = confirmed_graphs[3 - slot]
		var target: float = (graph.domain_min + graph.domain_max) * 25.0
		var best: float = INF
		for child: Node in graph.collision_body.get_children():
			var shape: SegmentShape2D = (child as CollisionShape2D).shape as SegmentShape2D
			if shape == null or is_equal_approx(shape.a.x, shape.b.x):
				continue
			var x: float = clampf(target, minf(shape.a.x, shape.b.x), maxf(shape.a.x, shape.b.x))
			if absf(x - target) >= best:
				continue
			best = absf(x - target)
			var y: float = lerpf(shape.a.y, shape.b.y, (x - shape.a.x) / (shape.b.x - shape.a.x))
			spawn_positions[slot] = graph.to_global(Vector2(x, y - 105.0))
		if not spawn_positions.has(slot):
			return false
	present_phase("play_preparing")
	return true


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
	transport.begin_objectives()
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
	_apply_respawns()
	var axis: float = Input.get_axis("move_left", "move_right")
	var jump: bool = Input.is_action_just_pressed("jump") or Input.is_action_just_pressed("ui_up")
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
			_respawn_slot(slot)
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


func _process(_delta: float) -> void:
	_separate_name_tags()
	if camera_target_slot == 0 or transport == null or transport.phase != "play" or transport.coop_clear or transport.exited[camera_target_slot] or not players.has(camera_target_slot):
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


func _respawn_trace(event: String, slot: int) -> void:
	if "--respawn-trace" in OS.get_cmdline_user_args():
		print("RESPAWN_TRACE " + JSON.stringify({"event": event, "slot": slot, "death_reason": "stage_bounds", "respawn_generation": transport.respawn_generations[slot], "spawn_position": str(spawn_positions[slot]), "authoritative_position": str(players[slot].position), "input_sequence": transport.last_input_sequence if transport.role == "host" else transport.get("_input_sequence"), "unacked_history_count": transport.input_history.size(), "camera_target_slot": camera_target_slot, "camera_position": str(camera.position), "exited_state": transport.exited, "team_coin_count": transport.collected_coins.size(), "gameplay_revision": transport.gameplay_revision, "session": transport.session_id, "load": transport.load_id, "transition": transport.transition_id, "tick": transport.player_tick}))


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
	status_hud.hide()
	clear_label.hide()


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


func _freeze_camera() -> void:
	if camera != null and camera.position_smoothing_enabled:
		camera.position = camera.get_screen_center_position()
		camera.position_smoothing_enabled = false
		camera.reset_smoothing()
		camera.force_update_scroll()
