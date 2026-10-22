extends Control
## Multiplayer puzzle Stage (MPZ-0, 2026-10-16), rebuilt on the legacy Co-op
## flow (`coop-legacy` tag): EDIT together → both READY → the Host starts PLAY.
## Each player owns up to `max_graph_count` Graphs; only its owner stands on a
## Graph (the partner's is drawn faint and passed through). Coins and exits
## belong to one player; the coin score is shared. R from both players, or the
## ESC menu, goes back to EDIT; a death restarts the attempt for both (like the
## single puzzle). Movement keys and the formula keypad are the single puzzle's.

signal lobby_requested
signal ping_requested
signal disconnect_requested

const GRAPH: PackedScene = preload("res://scenes/graph_platform.tscn")
const RULES: GDScript = preload("res://scripts/coop_graph_rules.gd")
const PLAYER: PackedScene = preload("res://scenes/coop_player.tscn")
const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S16).
const ART: GDScript = preload("res://scripts/adventure_art.gd") # R4-12D death picture.
const EDIT_VIEW: Rect2 = Rect2(120, 110, 700, 500)
const COOP_ITEM: GDScript = preload("res://scripts/coop_math_item.gd")
const COOP_HAZARD: GDScript = preload("res://scripts/coop_hazard.gd")
const COOP_EXIT: GDScript = preload("res://scripts/coop_exit.gd")
const ITEM_LABELS: Dictionary = {"differentiate": "d/dx", "integrate": "∫", "gravity": "G"}
const PARTNER_ALPHA: float = 0.35 # The partner's Graphs: faint, never stood on.
const EDITOR_SCRIPT: GDScript = preload("res://scripts/graph_editor.gd") # FORMULA_KEYS only.
var keypad_target: LineEdit # Formula line, or the x range box last clicked.
@export var stage_number: int = 1
var header: HBoxContainer
var _full_world: bool = false
var _bar_height: float = 96.0 # EDIT top bar: header + rule lines (UI redesign 2026-10-17).
var players: Dictionary[int, CharacterBody2D] = {}
var spawn_positions: Dictionary[int, Vector2] = {}
var transport: Node
var owner_slot: int = 0
var data: StageData
var limits: Dictionary = {}
var preview: GraphPlatform
# Graph id ("slot:index") -> its node; every slot has max_graphs nodes.
var graph_nodes: Dictionary[String, GraphPlatform] = {}
var _visual_revisions: Dictionary[int, int] = {}
var edit_index: int = 0 # Which own Graph the editor shows.
var _editor_revision: int = -1 # Own list revision the editor last loaded.
var _active: bool = false
var _shown_ready: bool = false # Own READY as the editor last showed it.
# Editor panel
var editor_panel: PanelContainer
var graph_tabs: HBoxContainer
var tab_buttons: Array[Button] = []
var formula_input: LineEdit
var domain_toggle: CheckBox
var domain_min_input: LineEdit
var domain_max_input: LineEdit
var error_label: Label
var confirm_button: Button
var remove_button: Button
var ready_button: Button
var play_button: Button
var host_start_label: Label
var play_hint_label: Label
var edit_status_labels: Dictionary[int, Label] = {}
var edit_status_panel: VBoxContainer
var ready_label: Label
var world: Node2D
var camera: Camera2D
var title: Label
var actions: Array[Button] = []
var coins: Dictionary[String, Area2D] = {}
var exits: Dictionary[int, Area2D] = {}
var status_hud: VBoxContainer
var status_rows: Dictionary[int, PanelContainer] = {}
var status_labels: Dictionary[int, Label] = {}
var edit_request_labels: Dictionary[int, Label] = {}
var _presented_phase: String = ""
var coin_label: Label
var coin_row: PanelContainer # Team coins chip: the item windows open below it.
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
var item_bar: PanelContainer # Our own items as buttons, like the single puzzle (user 2026-10-18).
var item_bar_row: HBoxContainer
var _item_bar_shown: String = ""
var _death_pending: bool = false
# Sounds come from state both peers apply; these are the last values heard.
var _quiet_until: int = 0 # msec after PLAY starts: the first world sync is not a player action.
var _heard_attempt: int = 0
var _heard_coins: int = 0
var _heard_items: int = 0
var _heard_gravity: Vector2 = Vector2.ZERO
var _death_reason: String = ""
# Local Item use. The World keeps running; only this player's Camera zooms out.
var item_ui: PanelContainer
var item_title: Label
var item_targets_box: HFlowContainer
var item_targets: Dictionary[String, Button] = {}
var item_constant_row: HBoxContainer
var item_constant: LineEdit
var item_result_label: Label
var item_apply: Button
var gravity_ui: PanelContainer
var _item_kind: String = ""
var _item_target: String = ""
var _item_count_before: int = 0
var _overview: bool = false
var pause_overlay: ColorRect
var pause_resume: Button
var settings_panel: Control # Settings from the pause window (user request 2026-10-17).
var confirm_overlay: ColorRect
var confirm_label: Label
var confirm_ok: Button
var _confirm_action: Callable
var clear_actions: HBoxContainer
var clear_retry: Button
var clear_next: Button
var clear_select: Button
@onready var kb: Node = get_node("/root/KeyBindings") # Key settings (user request 2026-10-17).

func _ready() -> void:
	kb.use_mode("multi_puzzle")
	get_node("/root/GameAudio").request_music(&"coop_puzzle")
	theme = _stage_theme()
	world = get_node("WorldView/Viewport/World") as Node2D
	camera = get_node("WorldView/Viewport/Camera") as Camera2D
	data = (world.get_node("CoordinateGrid") as Node2D).get("data") as StageData
	limits = RULES.rules(data.max_graph_count, data.graph_x_min, data.graph_x_max)
	_build_editor()
	header = HBoxContainer.new()
	header.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	header.offset_left = 24
	header.offset_right = -24
	header.offset_top = 8
	header.offset_bottom = 52
	header.add_theme_constant_override("separation", 12)
	add_child(header)
	# Top bar behind the header and the rule line (S16): surface, navy bottom edge.
	header.draw.connect(func() -> void:
		var bar: Rect2 = Rect2(-header.position.x, -header.position.y, size.x, _bar_height)
		header.draw_rect(bar, UI.SURFACE)
		header.draw_rect(Rect2(bar.position.x, bar.end.y - 3.0, bar.size.x, 3.0), UI.NAVY))
	header.resized.connect(header.queue_redraw)
	title = Label.new()
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.clip_text = true
	title.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	title.add_theme_font_size_override("font_size", 30)
	header.add_child(title)
	for text: String in ["스테이지 선택", "방 나가기"]:
		var button: Button = Button.new()
		button.text = text
		button.custom_minimum_size = Vector2(150, 44)
		button.add_theme_font_size_override("font_size", 20)
		_compact(button)
		button.focus_mode = Control.FOCUS_NONE
		header.add_child(button)
		actions.append(button)
	actions[0].pressed.connect(func() -> void: _ask("진행을 그만두고 스테이지 선택으로 돌아갈까요?", _flow.bind("stage_select")))
	_add_dev_controls(header)
	actions[1].pressed.connect(func() -> void: _ask("방을 나가 연결을 끊을까요?", func() -> void: disconnect_requested.emit()))
	ready_label = Label.new()
	ready_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	ready_label.offset_left = 24
	ready_label.offset_right = -24
	ready_label.offset_top = 56
	ready_label.offset_bottom = 88
	ready_label.add_theme_font_size_override("font_size", 20)
	ready_label.add_theme_color_override("font_color", UI.TEXT_SUB)
	ready_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(ready_label)
	resized.connect(_layout_world)
	editor_panel.minimum_size_changed.connect(_layout_world)
	ready_label.resized.connect(_layout_world) # A wrapped hint moves the map down (UI redesign).
	(get_node("WorldBackground") as ColorRect).color = PALETTE.WORLD
	set_edit_enabled(false)
	_build_status_hud()
	_build_item_ui()
	_build_pause_ui()
	_build_confirm_ui()


## The puzzle editor: own Graph tabs, y = formula, x range, Confirm / Remove /
## Ready (and the Host's Start). Built here; the single-player builder is not reused.
func _build_editor() -> void:
	editor_panel = PanelContainer.new()
	editor_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	editor_panel.offset_left = 24
	editor_panel.offset_right = -24
	editor_panel.offset_bottom = -16
	editor_panel.offset_top = -170
	editor_panel.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.SURFACE, UI.NAVY, 3, 8, 13), 22, 14))
	add_child(editor_panel)
	var margin: MarginContainer = MarginContainer.new()
	editor_panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)
	graph_tabs = HBoxContainer.new()
	graph_tabs.add_theme_constant_override("separation", 6)
	box.add_child(graph_tabs)
	for index: int in range(RULES.MAX_GRAPHS):
		var tab: Button = Button.new()
		tab.custom_minimum_size = Vector2(130, 40)
		tab.focus_mode = Control.FOCUS_NONE
		tab.add_theme_font_size_override("font_size", 20)
		tab.pressed.connect(_select_graph.bind(index))
		graph_tabs.add_child(tab)
		tab_buttons.append(tab)
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	box.add_child(row)
	var y_label: Label = Label.new()
	y_label.text = "y ="
	y_label.add_theme_font_size_override("font_size", 26)
	y_label.add_theme_color_override("font_color", UI.TEXT_SUB)
	row.add_child(y_label)
	formula_input = LineEdit.new()
	formula_input.max_length = 4096
	formula_input.custom_minimum_size = Vector2(0, 48)
	formula_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	formula_input.placeholder_text = "예: 0.5*x + 1"
	formula_input.text_changed.connect(func(_text: String) -> void: _update_preview())
	row.add_child(formula_input)
	domain_toggle = CheckBox.new()
	domain_toggle.text = "x 범위"
	domain_toggle.focus_mode = Control.FOCUS_NONE
	domain_toggle.add_theme_font_size_override("font_size", 20)
	domain_toggle.toggled.connect(func(_on: bool) -> void: _update_preview())
	row.add_child(domain_toggle)
	domain_min_input = LineEdit.new()
	domain_min_input.custom_minimum_size = Vector2(90, 48)
	domain_min_input.text_changed.connect(func(_text: String) -> void: _update_preview())
	row.add_child(domain_min_input)
	var to: Label = Label.new()
	to.text = "~"
	row.add_child(to)
	domain_max_input = LineEdit.new()
	domain_max_input.custom_minimum_size = Vector2(90, 48)
	domain_max_input.text_changed.connect(func(_text: String) -> void: _update_preview())
	row.add_child(domain_max_input)
	# The single puzzle's mouse keypad (user feedback 2026-10-16): buttons never
	# take focus, so typing keeps going to the line.
	var keypad: GridContainer = GridContainer.new()
	keypad.columns = 14
	keypad.add_theme_constant_override("h_separation", 5)
	keypad.add_theme_constant_override("v_separation", 5)
	box.add_child(keypad)
	for entry: Array in EDITOR_SCRIPT.FORMULA_KEYS:
		var key_button: Button = Button.new()
		key_button.text = entry[0]
		key_button.custom_minimum_size = Vector2(48, 40)
		key_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		key_button.add_theme_font_size_override("font_size", 20)
		key_button.theme_type_variation = &"KeyButton" # White key caps (S16).
		key_button.focus_mode = Control.FOCUS_NONE
		key_button.pressed.connect(_insert_token.bind(String(entry[1])))
		keypad.add_child(key_button)
	keypad_target = formula_input
	for line: LineEdit in [formula_input, domain_min_input, domain_max_input]:
		line.focus_entered.connect(func() -> void: keypad_target = line)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	error_label = Label.new()
	error_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	error_label.add_theme_font_size_override("font_size", 20)
	error_label.add_theme_color_override("font_color", UI.RED)
	error_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	buttons.add_child(error_label)
	confirm_button = _panel_button(buttons, "확정", _confirm)
	confirm_button.theme_type_variation = &"MintButton" # Mint = confirm; coral is kept for 시작.
	remove_button = _panel_button(buttons, "삭제 (D)", _remove)
	ready_button = _panel_button(buttons, "준비 (Enter)", _toggle_ready)
	ready_button.theme_type_variation = &"PrimaryButton"
	play_hint_label = Label.new()
	play_hint_label.add_theme_font_size_override("font_size", 20)
	play_hint_label.add_theme_color_override("font_color", UI.TEXT_SUB)
	buttons.add_child(play_hint_label)
	play_button = _panel_button(buttons, kb.fmt("시작 ({start})"), func() -> void:
		if transport != null:
			transport.request_play()
	)
	play_button.theme_type_variation = &"CoralButton"
	for compact: Button in [confirm_button, remove_button, ready_button, play_button]:
		_compact(compact) # After the variation: the copy keeps each button's colour.
	kb.bind_text(play_button, "시작 ({start})")
	host_start_label = Label.new()
	host_start_label.text = "호스트가 시작합니다"
	host_start_label.add_theme_font_size_override("font_size", 20)
	host_start_label.add_theme_color_override("font_color", UI.TEXT_SUB)
	buttons.add_child(host_start_label)


## Keypad token into the formula line (or numbers into an x range box), like
## the single puzzle's editor.
func _insert_token(token: String) -> void:
	if not _active:
		return
	var target: LineEdit = keypad_target if keypad_target != null and keypad_target.editable else formula_input
	if target != formula_input and token not in EDITOR_SCRIPT.DOMAIN_KEY_TOKENS:
		return # x range boxes take numbers only.
	var text: String = target.text
	var caret: int = target.caret_column
	if target.has_selection():
		var from: int = target.get_selection_from_column()
		var to: int = target.get_selection_to_column()
		target.deselect()
		text = text.left(from) + text.substr(to)
		caret = from
		if token == "back":
			token = ""
	if token.is_empty():
		pass
	elif token == "clear":
		text = ""
		caret = 0
	elif token == "back":
		if caret > 0:
			text = text.left(caret - 1) + text.substr(caret)
			caret -= 1
	elif token == ")" and text.substr(caret, 1) == ")":
		caret += 1
	else:
		var inner: bool = token.ends_with("()")
		var insert: String = token.trim_suffix(")") if inner else token
		text = text.left(caret) + insert + (")" if inner else "") + text.substr(caret)
		caret += insert.length()
	target.text = text
	target.caret_column = caret
	if not target.has_focus():
		target.grab_focus()
	_update_preview()


func _panel_button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(130, 52)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


func set_participants(host_name: String, client_name: String) -> void:
	display_names = {1: host_name, 2: client_name}
	title.text = "퍼즐 %d · 편집" % stage_number


func set_edit_enabled(enabled: bool) -> void:
	_active = enabled
	for line: LineEdit in [formula_input, domain_min_input, domain_max_input]:
		line.editable = enabled
	domain_toggle.disabled = not enabled
	for button: Button in actions:
		button.disabled = not enabled
	_update_preview()


func bind_transport(value: Node) -> void:
	transport = value
	owner_slot = transport.local_slot()
	for slot: int in [1, 2]:
		for index: int in range(RULES.MAX_GRAPHS):
			graph_nodes[RULES.graph_id(slot, index)] = _new_graph("P%d-%d" % [slot, index + 1], slot)
	preview = _new_graph("미리보기", owner_slot)
	for slot: int in [1, 2]:
		preview_graphs[slot] = _new_graph("P%d 미리보기" % slot, slot)
		var spawn: Node2D = world.get_node_or_null("Spawn%d" % slot) as Node2D
		assert(spawn != null, "Each puzzle Stage has Spawn1 and Spawn2")
		spawn_positions[slot] = spawn.position
		spawn_markers[slot] = _new_spawn_marker(slot)
		spawn_markers[slot].position = spawn.position
	# One small card per slot; the border is the persistent ownership color.
	edit_status_panel = VBoxContainer.new()
	edit_status_panel.add_theme_constant_override("separation", 10)
	add_child(edit_status_panel)
	for slot: int in [1, 2]:
		var card: PanelContainer = PanelContainer.new()
		# Player card (S16): white, the owner colour as a thick edge.
		card.add_theme_stylebox_override("panel", UI.padded(UI.flat(Color.WHITE, PALETTE.owner_color(slot), 4, 7, 11), 16, 10))
		edit_status_panel.add_child(card)
		var label: Label = Label.new()
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.add_theme_font_size_override("font_size", 20)
		label.add_theme_color_override("font_color", UI.NAVY)
		card.add_child(label)
		edit_status_labels[slot] = label
	transport.graphs_changed.connect(_refresh_graphs)
	transport.players_changed.connect(_apply_players)
	transport.objectives_changed.connect(_apply_objectives)
	transport.respawns_changed.connect(_queue_respawns)
	transport.edit_requests_changed.connect(_apply_edit_requests)
	transport.world_changed.connect(_apply_world)
	transport.attempt_reset.connect(_on_attempt_reset)
	camera_bounds = data.get_grid_bounds().grow(40.0)
	var coin_ids: Array[String] = []
	var coin_owners: Dictionary[String, int] = {}
	var item_ids: Dictionary[String, String] = {}
	for child: Node in world.get_children():
		if child is Area2D and child.has_method("present_collected"):
			var coin_id: String = child.get("coin_id")
			assert(not coin_id.is_empty() and not coins.has(coin_id), "Puzzle Coin ID must be unique and stable")
			coins[coin_id] = child as Area2D
			coin_ids.append(coin_id)
			coin_owners[coin_id] = int(child.get("owner_slot"))
			child.set("stage", self)
		elif child is Area2D and child.get_script() == COOP_EXIT:
			var slot: int = int(child.get("owner_slot"))
			assert(not exits.has(slot), "One exit per player")
			exits[slot] = child as Area2D
			child.set("stage", self)
		elif child is Area2D and child.get_script() == COOP_ITEM:
			var key: String = child.get("item_key")
			assert(not key.is_empty() and not items.has(key), "Puzzle Item key must be unique and stable")
			items[key] = child as Area2D
			item_ids[key] = String(child.get("item_id"))
			child.set("stage", self)
		elif child is Area2D and child.has_method("sync_time"): # Moving, orbit and blink hazards (2026-10-18).
			hazards.append(child as Area2D)
			child.set("stage", self)
	assert(exits.size() == 2, "Each puzzle Stage has one exit per player")
	transport.register_stage(coin_ids, item_ids, data.default_gravity_direction, coin_owners, limits)
	_apply_objectives()
	_refresh_graphs()


func _input(event: InputEvent) -> void:
	if transport == null:
		return
	if settings_panel != null and settings_panel.visible:
		settings_panel.call("handle_modal_input", event) # The settings window owns the keys (2026-10-17).
		return
	if event is InputEventKey and (event as InputEventKey).pressed and not event.is_echo() and (event as InputEventKey).keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		_escape()
		return
	if confirm_overlay.visible:
		return # Dialog buttons keep their own GUI activation.
	if transport.phase == "play" and _menu_input(event):
		get_viewport().set_input_as_handled()
		return
	if transport.phase == "play" and _item_input(event):
		get_viewport().set_input_as_handled()
		return
	if transport.phase == "play" and event.is_action("restart"):
		get_viewport().set_input_as_handled()
		if event.is_action_pressed("restart") and not event.is_echo():
			transport.toggle_edit_request()
		return
	if item_constant.has_focus():
		return # Typing C: arrows move the caret (user feedback 2026-10-16).
	if transport.phase == "play" and event is InputEventKey and (event.is_action("adv_left") or event.is_action("adv_right") or event.is_action("jump") or event.is_action("ui_up") or event.is_action("ui_down")):
		get_viewport().set_input_as_handled() # Gameplay Space cannot activate a focused network button.
		return
	if not _active or not event is InputEventKey:
		return
	var key: InputEventKey = event as InputEventKey
	if key.pressed and not key.echo and _edit_shortcut(key):
		get_viewport().set_input_as_handled()
		return
	if not key.pressed or key.keycode not in [KEY_ENTER, KEY_KP_ENTER]:
		return
	get_viewport().set_input_as_handled()
	if key.echo:
		return
	if not confirm_button.disabled:
		_confirm()
	elif not ready_button.disabled:
		_toggle_ready() # Enter on a confirmed Graph: READY / not READY (user feedback 2026-10-16).


## Single puzzle shortcuts (user feedback 2026-10-16), only while no text box
## has focus: P start (Host, both ready), G new Graph, E edit, D delete. READY is
## Enter, so no key does two things (user feedback 2026-10-16).
func _edit_shortcut(key: InputEventKey) -> bool:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused is LineEdit:
		return false
	if kb.matches(key, "start"):
		if transport.role == "host" and transport.can_start_play():
			transport.request_play()
	elif kb.matches(key, "add"):
		var count: int = _own_graphs().size()
		if count < int(limits["max_graphs"]):
			_select_graph(count)
			formula_input.grab_focus()
	elif kb.matches(key, "edit"):
		formula_input.grab_focus()
		formula_input.caret_column = formula_input.text.length()
	elif kb.matches(key, "delete"):
		_remove()
	else:
		return false
	return true


func _new_graph(label: String, slot: int) -> GraphPlatform:
	var graph: GraphPlatform = GRAPH.instantiate() as GraphPlatform
	graph.position = data.graph_origin
	graph.x_min = data.graph_x_min
	graph.x_max = data.graph_x_max
	graph.pixels_per_unit = data.pixels_per_unit
	graph.graph_name = label
	graph.graph_color = PALETTE.owner_color(slot)
	graph.active_layer = RULES.GRAPH_LAYERS[slot] # Only its owner stands on it.
	graph.display_alpha = 1.0 if slot == owner_slot else PARTNER_ALPHA
	world.add_child(graph)
	graph.deactivate_collision()
	graph.hide()
	return graph


func _own_graphs() -> Array:
	return (transport.graph_states.get(owner_slot, {}) as Dictionary).get("graphs", []) if transport != null else []


## The editor's current entry, or {} with the reason in the error label.
func _draft() -> Dictionary:
	var entry: Dictionary = {"formula": formula_input.text.strip_edges(), "domain": domain_toggle.button_pressed, "min": float(limits["x_min"]), "max": float(limits["x_max"])}
	if domain_toggle.button_pressed:
		if not domain_min_input.text.strip_edges().is_valid_float() or not domain_max_input.text.strip_edges().is_valid_float():
			error_label.text = "x 범위에 숫자를 넣어 주세요."
			return {}
		entry["min"] = domain_min_input.text.strip_edges().to_float()
		entry["max"] = domain_max_input.text.strip_edges().to_float()
	var error: String = RULES.validate_graph(entry, limits)
	if not error.is_empty():
		error_label.text = error
		return {}
	return RULES.clean_graph(entry)


## Show own Graph `index` (or an empty new one) in the editor.
func _select_graph(index: int) -> void:
	var graphs: Array = _own_graphs()
	edit_index = clampi(index, 0, mini(graphs.size(), int(limits["max_graphs"]) - 1))
	var entry: Dictionary = graphs[edit_index] if edit_index < graphs.size() else {}
	formula_input.text = String(entry.get("formula", ""))
	domain_toggle.set_pressed_no_signal(bool(entry.get("domain", false)))
	domain_min_input.text = str(entry.get("min", limits["x_min"]))
	domain_max_input.text = str(entry.get("max", limits["x_max"]))
	_update_preview()


func _update_preview() -> void:
	if transport == null or preview == null:
		return
	var state: Dictionary = transport.graph_states.get(owner_slot, {})
	var graphs: Array = state.get("graphs", [])
	var max_graphs: int = int(limits.get("max_graphs", 1))
	for index: int in range(tab_buttons.size()):
		var tab: Button = tab_buttons[index]
		tab.visible = index < max_graphs and index <= graphs.size()
		tab.text = (kb.fmt("그래프 %d ({edit})") % (index + 1) if index == edit_index else "그래프 %d" % (index + 1)) if index < graphs.size() else kb.fmt("+ 새 그래프 ({add})")
		tab.theme_type_variation = &"SelectedStage" if index == edit_index else &"StageTile"
		tab.disabled = not _active
	play_button.visible = transport.role == "host"
	play_button.disabled = not transport.can_start_play()
	host_start_label.visible = transport.role == "client"
	play_hint_label.text = _play_block_reason() if play_button.visible and play_button.disabled else ""
	play_hint_label.visible = not play_hint_label.text.is_empty()
	var ready: bool = bool(state.get("ready", false))
	if ready != _shown_ready and _active:
		_shown_ready = ready
		if ready:
			for line: LineEdit in [formula_input, domain_min_input, domain_max_input]:
				if line.has_focus():
					line.release_focus() # READY: P (start) and the shortcuts work (also from an x range box, Codex review).
		elif not ready:
			formula_input.grab_focus() # Not READY: back to typing (user feedback 2026-10-16).
	ready_button.text = "준비 취소 (Enter)" if ready else "준비 (Enter)"
	ready_button.disabled = not _active or graphs.is_empty()
	remove_button.disabled = not _active or edit_index >= graphs.size()
	domain_min_input.editable = _active and domain_toggle.button_pressed
	domain_max_input.editable = _active and domain_toggle.button_pressed
	confirm_button.disabled = true
	if not _active:
		preview.hide()
		return
	var draft: Dictionary = _draft()
	if draft.is_empty():
		preview.hide()
		if formula_input.text.strip_edges().is_empty():
			error_label.text = kb.fmt("식을 입력하고 Enter로 확정 · 한 번 더 Enter면 준비 → 호스트가 {start}로 시작 · {add} 새 그래프 · {edit} 편집 · {delete} 삭제")
		return
	var unchanged: bool = edit_index < graphs.size() and graphs[edit_index] == draft
	preview.try_set_formula(draft["formula"])
	preview.set_domain(draft["domain"], draft["min"], draft["max"])
	preview.set_preview_mode()
	preview.visible = not unchanged
	confirm_button.disabled = unchanged
	error_label.text = ("확정된 그래프 · 준비 완료 · Enter로 취소" if ready else "확정된 그래프 · Enter로 준비") if unchanged else "미리보기 · Enter로 확정"


## Display-only explanation mirroring the Host's own PLAY conditions; the
## Transport still revalidates on request_play().
func _play_block_reason() -> String:
	if transport.phase != "edit":
		return ""
	if transport.remote_id == 0 or transport.player_names.size() != 2:
		return "상대 연결 대기"
	if transport.graph_states.size() != 2:
		return "그래프 상태 대기"
	var missing: Array[String] = []
	for slot: int in [1, 2]:
		var state: Dictionary = transport.graph_states[slot]
		if (state.get("graphs", []) as Array).is_empty():
			missing.append("P%d 그래프" % slot)
		elif not state.get("ready", false):
			missing.append("P%d 준비" % slot)
	return "대기: " + ", ".join(missing) if not missing.is_empty() else ""


func _confirm() -> void:
	if not _active or transport == null or not transport.graph_states.has(owner_slot) or confirm_button.disabled:
		return
	var draft: Dictionary = _draft()
	if draft.is_empty():
		return
	transport.request_graph("set", int(transport.graph_states[owner_slot]["revision"]), edit_index, draft)
	if formula_input.has_focus():
		formula_input.release_focus() # Shortcuts (P G E D) work right away.


func _remove() -> void:
	if not _active or remove_button.disabled:
		return
	var index: int = edit_index
	edit_index = maxi(0, edit_index - 1) # Before the request: the Host's own confirm refreshes at once.
	_editor_revision = -1
	transport.request_graph("remove", int(transport.graph_states[owner_slot]["revision"]), index)


func _toggle_ready() -> void:
	if ready_button.disabled or transport == null or not transport.graph_states.has(owner_slot):
		return
	var state: Dictionary = transport.graph_states[owner_slot]
	get_node("/root/GameAudio").play_sound(&"ready")
	transport.request_graph("ready", int(state["revision"]), -1, {}, not bool(state["ready"]))


func _refresh_graphs() -> void:
	if transport == null:
		return
	# Empty is expected while Client awaits the first EDIT snapshot, or during
	# loading/disconnect/reset. It must not be silently accepted in live EDIT.
	if transport.graph_states.size() != 2:
		ready_label.text = "그래프 상태 대기"
		for graph: GraphPlatform in graph_nodes.values():
			graph.hide()
		_visual_revisions.clear()
		_update_preview()
		return
	for slot: int in [1, 2]:
		var state: Dictionary = transport.graph_states[slot]
		if _visual_revisions.get(slot, -1) == int(state["revision"]) and transport.phase == "edit":
			continue
		_visual_revisions[slot] = int(state["revision"])
		var graphs: Array = state["graphs"]
		for index: int in range(RULES.MAX_GRAPHS):
			var graph: GraphPlatform = graph_nodes[RULES.graph_id(slot, index)]
			if index >= graphs.size():
				graph.confirmed = false
				graph.deactivate_collision()
				graph.hide()
				continue
			_show_graph(graph, graphs[index], String(graphs[index]["formula"]))
	for slot: int in [1, 2]:
		var state: Dictionary = transport.graph_states[slot]
		var count: int = (state["graphs"] as Array).size()
		edit_status_labels[slot].text = "● P%d %s%s\n그래프 %d / %d\n%s" % [slot, display_names.get(slot, ""), " (나)" if slot == owner_slot else "", count, int(limits["max_graphs"]), "✓ 준비" if state["ready"] else "준비 안 됨"]
	# After a confirm/remove, keep the editor on the same (or the new) Graph.
	var own_revision: int = int(transport.graph_states[owner_slot]["revision"])
	if own_revision != _editor_revision:
		_editor_revision = own_revision
		_select_graph(edit_index)
	ready_label.text = "내 색(%s) 그래프는 나만 밟습니다 · 상대 그래프는 흐리게 보이고 통과 · 코인은 각자 자기 색 · 출구도 각자" % ("파랑" if owner_slot == 1 else "주황")
	if not data.hint.is_empty():
		ready_label.text += "\n" + data.hint
	_update_preview()


func _show_graph(graph: GraphPlatform, entry: Dictionary, formula: String) -> void:
	graph.try_set_formula(formula)
	graph.set_domain(bool(entry["domain"]), float(entry["min"]), float(entry["max"]))
	graph.confirmed = true
	graph.graph_label.visible = transport.phase == "edit"
	if transport.phase == "play":
		graph.activate_collision()
	else:
		graph.deactivate_collision()
	graph.show()


func present_phase(value: String) -> void:
	var editing: bool = value == "edit"
	_presented_phase = value
	title.text = "퍼즐 %d · %s" % [stage_number, {"edit": "편집", "play_preparing": "실행 준비", "play": "실행"}.get(value, value)]
	if value != "play":
		_close_item_ui(false)
	for marker: Node2D in spawn_markers.values():
		marker.visible = editing
	if editing:
		for hazard: Area2D in hazards:
			hazard.call("reset_for_attempt") # Back to EDIT (R, retry, menu): the next PLAY starts the hazards over (AGENTS R rule, R1 audit).
	set_edit_enabled(editing)
	editor_panel.visible = editing
	# Only canvas layout/visibility changes; World/body transforms never change.
	_full_world = value in ["play_preparing", "play"]
	header.visible = not _full_world
	ready_label.visible = not _full_world
	if edit_status_panel != null:
		edit_status_panel.visible = editing
	_layout_world()
	(world.get_node("CoordinateGrid") as Node2D).visible = editing
	if not editing and preview != null:
		preview.hide()
		if formula_input.has_focus():
			formula_input.release_focus()
	for button: Button in actions:
		button.disabled = value not in ["edit", "play_preparing", "play"]
	if transport == null or camera == null:
		return
	_visual_revisions.clear()
	if value in ["play_preparing", "play"]:
		_apply_play_graphs()
	else:
		_refresh_graphs()
	if value == "play":
		_quiet_until = Time.get_ticks_msec() + 400
		_spawn_players()
		_start_follow_camera()
	else:
		_clear_players()
	_apply_objectives()
	_apply_world()


## PLAY uses the confirmed start lists; each owner's Graphs on its own layer.
func _apply_play_graphs() -> void:
	for slot: int in [1, 2]:
		var graphs: Array = (transport.graph_states.get(slot, {}) as Dictionary).get("graphs", [])
		for index: int in range(RULES.MAX_GRAPHS):
			var graph: GraphPlatform = graph_nodes[RULES.graph_id(slot, index)]
			if index < graphs.size():
				_show_graph(graph, graphs[index], String(transport.terrain.get(RULES.graph_id(slot, index), graphs[index]["formula"])))
			else:
				graph.deactivate_collision()
				graph.hide()


func _layout_world() -> void:
	var view: SubViewportContainer = get_node("WorldView") as SubViewportContainer
	var background: ColorRect = get_node("WorldBackground") as ColorRect
	# PLAY: the whole Stage, fixed like the single puzzle (user feedback 2026-10-16);
	# the HUD takes the right column so nothing covers the bodies.
	var rectangle: Rect2 = Rect2(24.0, 24.0, maxf(100.0, size.x - 48.0 - 300.0 - 16.0), maxf(100.0, size.y - 48.0))
	if status_hud != null:
		status_hud.position = Vector2(rectangle.end.x + 16.0, 24.0)
		status_hud.size = Vector2(300.0, 0.0)
		for panel: Control in [item_ui, gravity_ui]:
			if panel != null:
				panel.position = Vector2(rectangle.end.x + 16.0, 200.0)
				panel.size = Vector2(300.0, 0.0)
				panel.custom_minimum_size = Vector2(300.0, 0.0)
		_place_item_panels()
	if not _full_world:
		editor_panel.offset_top = -editor_panel.get_combined_minimum_size().y - 16.0
		var status_width: float = 240.0
		# Below the top bar; a long rule/hint line pushes the map down instead of under it.
		var top: float = maxf(100.0, ready_label.offset_top + ready_label.get_combined_minimum_size().y + 16.0)
		_bar_height = top - 4.0
		header.queue_redraw()
		rectangle = Rect2(24.0, top, maxf(100.0, size.x - 48.0 - status_width - 16.0), maxf(100.0, size.y + editor_panel.offset_top - 12.0 - top))
	if edit_status_panel != null:
		edit_status_panel.position = Vector2(rectangle.end.x + 16, rectangle.position.y)
		edit_status_panel.size = Vector2(240, 0)
	view.position = rectangle.position
	view.size = rectangle.size
	background.position = rectangle.position
	background.size = rectangle.size
	if camera == null:
		return
	_apply_overview_view() # EDIT and PLAY both show the whole Stage grid, uniformly scaled.


func prepare_play() -> bool:
	if transport == null or not transport.play_state_matches():
		return false
	present_phase("play_preparing")
	for slot: int in [1, 2]:
		var graphs: Array = transport.graph_states[slot]["graphs"]
		for index: int in range(graphs.size()):
			var graph: GraphPlatform = graph_nodes[RULES.graph_id(slot, index)]
			if not graph.confirmed or graph.formula != graphs[index]["formula"] or graph.collision_body.get_child_count() == 0:
				return false
	return true


func _spawn_players() -> void:
	if not players.is_empty():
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
		player.set("player_mask", 1 | int(RULES.GRAPH_LAYERS[slot])) # Terrain + its own Graphs.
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
		var host_clock: Variant = (transport.player_states.get(1, {}) as Dictionary).get("hazard_time")
		if (host_clock is float or host_clock is int) and is_finite(float(host_clock)):
			for hazard: Area2D in hazards:
				if bool(hazard.get("gameplay_enabled")):
					hazard.call("sync_time", float(host_clock))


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
		if transport.role == "client":
			transport.cancel_busy_jump() # A jump kept while waiting never fires after the menu (Codex MPZ-0).
		return
	_apply_respawns()
	# The single puzzle's keys (player.gd, user feedback 2026-10-16): arrows walk,
	# Space / ↑ jump, a held jump jumps again on landing; sideways gravity walks
	# with ↑ ↓.
	var axis: float = Input.get_axis("adv_left", "adv_right")
	var vertical: bool = absf(transport.gravity.y) > 0.5
	if not vertical:
		axis = clampf(Input.get_axis("ui_up", "ui_down") + axis, -1.0, 1.0)
	var jump: bool = Input.is_action_just_pressed("jump") or (vertical and Input.is_action_just_pressed("ui_up"))
	var held: bool = Input.is_action_pressed("jump") or (vertical and Input.is_action_pressed("ui_up"))
	var blocked: bool = not _item_kind.is_empty() or confirm_overlay.visible
	if blocked:
		axis = 0.0 # Keys belong to the Item/dialog UI; the body still runs physics.
		jump = false
		held = false
	if _local_wait_release:
		if is_zero_approx(axis) and not held:
			_local_wait_release = false
		axis = 0.0
		jump = false
		held = false
		blocked = true
	if transport.role == "client":
		if transport.exited[2]:
			return
		if blocked:
			transport.cancel_busy_jump()
		players[2].call("reconcile", transport)
		if transport.submit_player_input(axis, jump, 0, 0, held) == OK:
			players[2].call("simulate", delta, axis, bool(transport.input_history.back()["jump"]), held)
		return
	players[1].call("simulate", delta, axis, jump, held)
	for intent: Dictionary in transport.take_client_inputs():
		if int(intent["step"]) == 1:
			players[2].call("simulate", delta, intent["axis"], intent["jump"], bool(intent.get("held", false)))
	for slot: int in [1, 2]:
		if not transport.exited[slot] and not (players[slot].call("_expanded_play_bounds") as Rect2).has_point(players[slot].position):
			_death_pending = true # Joint reset on the next tick (outside this step).
			_death_reason = "fall"
	var states: Array = [players[1].call("physical_state", transport.player_tick + 1), players[2].call("physical_state", transport.last_input_sequence)]
	if not hazards.is_empty():
		states[0]["hazard_time"] = snappedf(float(hazards[0].get("clock")), 0.001) # Shared hazard clock (Codex audit A01).
	transport.publish_players(states)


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
	_pending_respawns.clear()


func _held_movement_input() -> bool:
	return not is_zero_approx(Input.get_axis("adv_left", "adv_right")) or Input.is_action_pressed("jump") or Input.is_action_pressed("ui_up")


## No camera follow for now (user feedback 2026-10-16): the whole Stage stays in view.
func _start_follow_camera() -> void:
	camera_target_slot = 0
	camera.position_smoothing_enabled = false
	_layout_world()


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


## Host: a coin or an exit touched by a body; each belongs to one player.
func objective_contact(area: Area2D, body: Node2D, coin_id: String) -> void:
	if transport == null or transport.role != "host" or transport.phase != "play" or transport.coop_clear:
		return
	if not area.has_overlapping_bodies() or not area.overlaps_body(body):
		return
	var slot: int = _slot_of(body)
	if slot == 0 or transport.exited[slot] or not body.get("stage_active"):
		return
	if coin_id.is_empty():
		if exits.get(slot) != area:
			return # The partner's exit: walked past.
	elif coins.get(coin_id) != area or int(area.get("owner_slot")) != slot:
		return # The partner's coin stays for its owner.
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
		marker.add_theme_font_size_override("font_size", 20)
		row.add_child(marker)
		row.add_child(slot_box)
		var label: Label = Label.new()
		label.add_theme_font_size_override("font_size", 20)
		label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		label.custom_minimum_size.x = 240
		label.add_theme_color_override("font_color", UI.NAVY)
		slot_box.add_child(label)
		status_labels[slot] = label
		var request_label: Label = Label.new()
		request_label.add_theme_font_size_override("font_size", 20)
		request_label.add_theme_color_override("font_color", PALETTE.owner_color(slot))
		slot_box.add_child(request_label)
		edit_request_labels[slot] = request_label
		var inventory_label: Label = Label.new()
		inventory_label.add_theme_font_size_override("font_size", 20)
		inventory_label.add_theme_color_override("font_color", UI.TEXT_SUB)
		slot_box.add_child(inventory_label)
		inventory_labels[slot] = inventory_label
	coin_row = PanelContainer.new()
	coin_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	coin_row.add_theme_stylebox_override("panel", UI.chip_style()) # Team coins: navy chip, yellow text (S16).
	status_hud.add_child(coin_row)
	var coin_box: HBoxContainer = HBoxContainer.new()
	coin_row.add_child(coin_box)
	var coin_marker: Label = Label.new()
	coin_marker.text = "●"
	coin_marker.add_theme_color_override("font_color", Color("edc76b"))
	coin_marker.add_theme_font_size_override("font_size", 20)
	coin_box.add_child(coin_marker)
	coin_label = Label.new()
	coin_label.add_theme_font_size_override("font_size", 20)
	coin_label.add_theme_color_override("font_color", UI.YELLOW)
	coin_box.add_child(coin_label)
	var keys: Label = Label.new()
	kb.bind_text(keys, "{restart} 편집 요청(둘 다 누르면 편집으로) · 1~3 아이템 · ESC 메뉴")
	keys.add_theme_font_size_override("font_size", 20)
	keys.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	keys.custom_minimum_size.x = 280
	keys.add_theme_color_override("font_color", UI.TEXT_SUB)
	status_hud.add_child(keys)
	clear_label = Label.new()
	clear_label.text = "스테이지 클리어"
	clear_label.add_theme_font_size_override("font_size", 44)
	clear_label.add_theme_color_override("font_color", UI.TITLE)
	clear_label.add_theme_color_override("font_outline_color", UI.BG)
	clear_label.add_theme_constant_override("outline_size", 12)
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
	clear_retry = _hud_button(clear_actions, "다시 하기", _flow.bind("retry"))
	clear_next = _hud_button(clear_actions, "다음 스테이지", _flow.bind("next"))
	clear_next.theme_type_variation = &"CoralButton"
	clear_select = _hud_button(clear_actions, "스테이지 선택", _flow.bind("stage_select"))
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
	if playing and transport.collected_coins.size() > _heard_coins and is_inside_tree():
		get_node("/root/GameAudio").play_sound(&"coin")
	_heard_coins = transport.collected_coins.size()
	for area: Area2D in exits.values():
		area.set_deferred("monitoring", monitoring)
	status_hud.visible = playing
	clear_label.visible = playing and transport.coop_clear
	var show_clear: bool = playing and transport.coop_clear
	if show_clear and not clear_actions.visible:
		_close_item_ui(false)
		if is_inside_tree():
			get_node("/root/GameAudio").play_sound(&"clear")
	clear_actions.visible = show_clear
	var last_stage: bool = not RULES.valid_stage(stage_number + 1)
	clear_next.visible = not last_stage
	var focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null # Built before it joins the tree.
	if show_clear and is_inside_tree() and (focus == null or not clear_actions.is_ancestor_of(focus)):
		(clear_retry if last_stage else clear_next).grab_focus.call_deferred() # T1-B: ← → and Enter.
	coin_label.text = "함께 모은 코인 %d / %d" % [transport.collected_coins.size(), coins.size()]
	if show_clear:
		# Score like the single puzzle (coins 70 + Graph economy 30), both players together.
		var used: int = 0
		for slot: int in [1, 2]:
			used += (transport.graph_states.get(slot, {}).get("graphs", []) as Array).size()
		var score: Dictionary = data.calculate_score(transport.collected_coins.size(), coins.size(), used)
		clear_label.text = "%s · %d점  (코인 %d/%d · 그래프 %d개)" % ["모든 스테이지 클리어!" if last_stage else "스테이지 클리어", int(score["total"]), transport.collected_coins.size(), coins.size(), used]
	for slot: int in [1, 2]:
		var completed: bool = transport.exited[slot]
		var own: int = 0
		var total: int = 0
		for coin_id: String in coins:
			if int(coins[coin_id].get("owner_slot")) == slot:
				total += 1
				own += int(transport.collected_coins.has(coin_id))
		status_labels[slot].text = "P%d %s%s · 코인 %d/%d · %s" % [slot, "✓ " if completed else "", display_names.get(slot, ""), own, total, "탈출 완료" if completed else "플레이 중"]
		var style: StyleBoxFlat = UI.padded(UI.flat(Color.WHITE, UI.MINT_DARK if completed else PALETTE.owner_color(slot), 4, 6, 11), 14, 8)
		status_rows[slot].add_theme_stylebox_override("panel", style)
		if completed and players.has(slot):
			if bool(players[slot].get("stage_active")) and is_inside_tree():
				get_node("/root/GameAudio").play_sound(&"ready") # This player is out.
			players[slot].call("finish_exit")
			if slot == camera_target_slot:
				_freeze_camera()
	if transport.coop_clear:
		_freeze_camera()
		for graph: GraphPlatform in graph_nodes.values():
			graph.deactivate_collision()
	_apply_edit_requests()


func _apply_edit_requests() -> void:
	if transport == null:
		return
	_refresh_dev_controls()
	for slot: int in edit_request_labels:
		edit_request_labels[slot].text = kb.fmt("↻ 편집 요청 · {restart} 취소") if transport.edit_requests[slot] else ""
		edit_request_labels[slot].visible = transport.phase == "play" and transport.edit_requests[slot] and not transport.coop_clear


# ==========================================
# Puzzle rules: joint Death, shared world, Items, flow
# ==========================================

func _slot_of(body: Node2D) -> int:
	for candidate: int in players:
		if players[candidate] == body:
			return candidate
	return 0


## Host: a real hazard contact of an active Player restarts the attempt for both.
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


## Host: a real field Item contact; the Transport confirms one taker (the only
## one who can use it, on any Graph — user decision).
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
	# (an exited one included) return to their spawns with new generations.
	for slot: int in [1, 2]:
		_respawn_slot(slot)


func _on_attempt_reset() -> void:
	if is_inside_tree():
		var audio: Node = get_node("/root/GameAudio")
		audio.play_sound(&"death") # Every death is a joint reset.
		audio.play_sound(&"respawn") # Waits for the death sound to end.
		# R4-12D: both bodies break where they stood (the reset carries no death
		# kind, so spikes); on both screens before the respawns move them.
		for slot: int in players:
			var body: CharacterBody2D = players[slot]
			if is_instance_valid(body) and body.is_visible_in_tree():
				ART.death_burst(body.get_parent(), body.position, "spike", slot, 34.0 / 16.0)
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
		if bool(hazard.get("gameplay_enabled")) != live:
			hazard.call("set_gameplay_enabled", live) # Also arms the orbit/blink shapes (R1 audit: a bare set left stage 5's orbit harmless).
		hazard.set_deferred("monitoring", live and transport.role == "host")
	# A reset restores terrain, gravity and items: no item sounds for that.
	var heard: bool = playing and transport.attempt_id == _heard_attempt and Time.get_ticks_msec() >= _quiet_until and is_inside_tree()
	_heard_attempt = transport.attempt_id
	if heard and transport.items_taken.size() > _heard_items:
		get_node("/root/GameAudio").play_sound(&"item_pickup")
	_heard_items = transport.items_taken.size()
	if playing:
		var changed: bool = false
		for id: String in transport.terrain:
			var graph: GraphPlatform = graph_nodes.get(id)
			var formula: String = transport.terrain[id]
			if graph != null and graph.formula != formula:
				_set_terrain(id, formula)
				changed = true
		if changed and heard:
			get_node("/root/GameAudio").play_sound(&"item_apply")
		if heard and transport.gravity != _heard_gravity:
			get_node("/root/GameAudio").play_sound(&"gravity")
		_heard_gravity = transport.gravity
		for player: CharacterBody2D in players.values():
			player.call("apply_shared_gravity", transport.gravity)
	_draw_previews()
	_refresh_inventory_hud()
	pause_overlay.visible = playing and transport.coop_paused and not transport.coop_clear
	if not pause_overlay.visible and settings_panel != null and settings_panel.visible:
		settings_panel.call("close_panel") # The partner resumed: the game runs again.
	var focus: Control = get_viewport().gui_get_focus_owner() if is_inside_tree() else null # Built before it joins the tree.
	if pause_overlay.visible and is_inside_tree() and (focus == null or not pause_overlay.is_ancestor_of(focus)) and not confirm_overlay.visible and not settings_panel.visible:
		pause_resume.grab_focus.call_deferred() # Only when the menu has no focus: ↑ ↓ keep their choice (T1-B).
	_sync_item_ui()


## Same owner/color/Domain; only the formula (and its real collision) changes.
func _set_terrain(id: String, formula: String) -> void:
	var entry: Dictionary = transport.play_graph(id)
	if entry.is_empty():
		return
	_show_graph(graph_nodes[id], entry, formula)


## Both screens draw every open preview: the target Graph owner's color (T1-C,
## user 2026-10-20: a change to the partner's Graph shows in the partner's color), half alpha, no collision.
func _draw_previews() -> void:
	for slot: int in [1, 2]:
		var graph: GraphPlatform = preview_graphs.get(slot)
		if graph == null:
			continue
		var item_preview: Dictionary = transport.previews.get(slot, {}) if transport.phase == "play" else {}
		var formula: String = String(item_preview.get("formula", ""))
		var target: String = String(item_preview.get("target", ""))
		var entry: Dictionary = transport.play_graph(target) if not target.is_empty() else {}
		if formula.is_empty() or entry.is_empty():
			graph.hide()
			continue
		graph.graph_name = "P%d 미리보기 %s → %s" % [slot, ITEM_LABELS.get(item_preview.get("item"), ""), _graph_name(target)]
		graph.try_set_formula(formula)
		graph.set_domain(bool(entry["domain"]), float(entry["min"]), float(entry["max"]))
		graph.set_preview_mode()
		var color: Color = PALETTE.owner_color(RULES.graph_owner(target))
		color.a = 0.5
		graph.graph_line.default_color = color
		for line: Line2D in graph.extra_lines:
			line.default_color = color
		graph.graph_label.modulate = color
		graph.graph_label.visible = true
		graph.show()


func _graph_name(id: String) -> String:
	return "P%d-%d" % [RULES.graph_owner(id), RULES.graph_index(id) + 1]


func _local_item_kinds() -> Array[String]:
	var kinds: Array[String] = []
	var inventory: Dictionary = transport.inventories.get(owner_slot, {})
	for kind: String in RULES.ITEM_KINDS:
		if int(inventory.get(kind, 0)) > 0:
			kinds.append(kind)
	return kinds


func _refresh_inventory_hud() -> void:
	_refresh_item_bar()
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
		inventory_labels[slot].text = "아이템  " + "  ".join(parts)
		inventory_labels[slot].visible = false # Shown only to its picker, in the item bar (user 2026-10-18).


# ---------- local Item UI ----------

const ITEM_PICTURES: Dictionary = {"differentiate": "item_derivative", "integrate": "item_integral", "gravity": "item_gravity"}
const ITEM_NAMES_KO: Dictionary = {"differentiate": "미분", "integrate": "적분", "gravity": "중력"}


## Bottom bar with our own items only (the partner never sees it): number key,
## picture, name and count, clickable like the single puzzle's item buttons.
func _refresh_item_bar() -> void:
	if item_bar == null:
		item_bar = PanelContainer.new()
		item_bar.name = "ItemBar"
		item_bar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		item_bar.grow_horizontal = Control.GROW_DIRECTION_BOTH
		item_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
		item_bar.offset_bottom = -18
		item_bar.add_theme_stylebox_override("panel", UI.chip_style())
		item_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(item_bar)
		item_bar_row = HBoxContainer.new()
		item_bar_row.add_theme_constant_override("separation", 10)
		item_bar.add_child(item_bar_row)
	var inventory: Dictionary = transport.inventories.get(owner_slot, {}) if transport.phase == "play" else {}
	var kinds: Array[String] = []
	if transport.phase == "play":
		kinds = _local_item_kinds() # Typed array: a plain [] cannot be assigned (Codex review QA-1).
	var shown: String = ""
	for kind: String in kinds:
		shown += "%s%d," % [kind, int(inventory.get(kind, 0))]
	item_bar.visible = not kinds.is_empty()
	if shown == _item_bar_shown:
		return
	_item_bar_shown = shown
	for child: Node in item_bar_row.get_children():
		child.queue_free()
	var title: Label = Label.new()
	title.text = "내 아이템"
	title.add_theme_font_size_override("font_size", 20) # UI list 5: no text under 20.
	title.add_theme_color_override("font_color", Color("ffd84a"))
	item_bar_row.add_child(title)
	for index: int in range(kinds.size()):
		var kind: String = kinds[index]
		var button: Button = Button.new()
		var count: int = int(inventory.get(kind, 0))
		button.text = "%d · %s%s" % [index + 1, ITEM_NAMES_KO.get(kind, kind), (" ×%d" % count) if count > 1 else ""]
		button.focus_mode = Control.FOCUS_NONE
		button.custom_minimum_size = Vector2(170, 60)
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_constant_override("icon_max_width", 32) # UI list 11: the 16 px item at 2× (was drawn at the text height).
		button.icon = load("res://assets/sprites/world/%s.png" % ITEM_PICTURES.get(kind, "item_derivative")) as Texture2D
		button.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		button.expand_icon = true # The 16 px pixel item drawn at the button height.
		button.pressed.connect(_open_item.bind(index))
		item_bar_row.add_child(button)

func _hud_button(parent: Node, text: String, action: Callable) -> Button:
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(200, 56)
	button.add_theme_font_size_override("font_size", 22)
	button.pressed.connect(action)
	parent.add_child(button)
	return button


static var _theme_cache: Theme


## The shared redesign Theme plus the Graph / item target tabs (StageTile =
## neutral, SelectedStage = navy with white text), tighter than menu buttons.
func _stage_theme() -> Theme:
	if _theme_cache == null:
		_theme_cache = UI.theme().duplicate() as Theme
		UI.set_button_styles(_theme_cache, "StageTile", UI.SURFACE_2, UI.NAVY, 14, 6)
		UI.set_button_styles(_theme_cache, "SelectedStage", UI.NAVY, Color.WHITE, 14, 6)
	return _theme_cache


## Smaller side padding for buttons in tight rows (the theme pads 32).
func _compact(button: Button) -> void:
	var type: String = "Button" if button.theme_type_variation.is_empty() else String(button.theme_type_variation)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		var style: StyleBoxFlat = (UI.theme().get_stylebox(state, type) as StyleBoxFlat).duplicate() as StyleBoxFlat
		style.content_margin_left = 14.0
		style.content_margin_right = 14.0
		style.content_margin_top = minf(style.content_margin_top, 8.0)
		button.add_theme_stylebox_override(state, style)


## The item windows sit under the team coins chip, never over it (UI list 2,
## 2026-10-19): its bottom is known once the HUD has been laid out.
func _place_item_panels() -> void:
	if status_hud == null or coin_row == null:
		return
	var top: float = maxf(200.0, status_hud.position.y + coin_row.position.y + coin_row.size.y + 12.0)
	for panel: Control in [item_ui, gravity_ui]:
		if panel != null:
			# Many target Graphs: rather over the coins than buttons off the screen.
			panel.position.y = maxf(24.0, minf(top, size.y - panel.get_combined_minimum_size().y - 16.0))


func _build_item_ui() -> void:
	# In the right column under the HUD, never over the map (user feedback 2026-10-16).
	item_ui = PanelContainer.new()
	item_ui.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.SURFACE, UI.NAVY, 3, 8, 13), 18, 14))
	add_child(item_ui)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	item_ui.add_child(box)
	item_title = Label.new()
	item_title.add_theme_font_size_override("font_size", 20)
	item_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(item_title)
	item_targets_box = HFlowContainer.new()
	item_targets_box.add_theme_constant_override("h_separation", 8)
	item_targets_box.add_theme_constant_override("v_separation", 6)
	box.add_child(item_targets_box)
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
	item_result_label.add_theme_font_size_override("font_size", 20)
	item_result_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(item_result_label)
	var buttons: HBoxContainer = HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_END
	box.add_child(buttons)
	var cancel: Button = Button.new()
	cancel.text = "취소"
	cancel.focus_mode = Control.FOCUS_NONE
	cancel.pressed.connect(_close_item_ui.bind(true))
	buttons.add_child(cancel)
	item_apply = Button.new()
	item_apply.text = "적용"
	item_apply.focus_mode = Control.FOCUS_NONE
	item_apply.theme_type_variation = &"CoralButton"
	item_apply.pressed.connect(_apply_item)
	buttons.add_child(item_apply)
	item_ui.hide()
	item_ui.minimum_size_changed.connect(_place_item_panels) # Target buttons sort a frame late: place again once the height is known (R1-3 re-review).
	gravity_ui = PanelContainer.new()
	gravity_ui.add_theme_stylebox_override("panel", UI.padded(UI.flat(UI.SURFACE, UI.NAVY, 3, 8, 13), 18, 14))
	add_child(gravity_ui)
	var gravity_box: VBoxContainer = VBoxContainer.new()
	gravity_ui.add_child(gravity_box)
	var gravity_title: Label = Label.new()
	gravity_title.text = "중력 G · 두 플레이어 모두 적용 · 방향키 / 버튼 · ESC 취소"
	gravity_title.add_theme_font_size_override("font_size", 20)
	gravity_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gravity_box.add_child(gravity_title)
	var arrows: HBoxContainer = HBoxContainer.new()
	arrows.add_theme_constant_override("separation", 8)
	gravity_box.add_child(arrows)
	for pair: Array in [["↑", Vector2.UP], ["↓", Vector2.DOWN], ["←", Vector2.LEFT], ["→", Vector2.RIGHT]]:
		var arrow: Button = Button.new()
		arrow.text = pair[0]
		arrow.focus_mode = Control.FOCUS_NONE
		arrow.custom_minimum_size = Vector2(60, 52)
		_compact(arrow)
		arrow.pressed.connect(_apply_gravity.bind(pair[1]))
		arrows.add_child(arrow)
	gravity_ui.hide()


## Item targets: every Graph of both players (user decision).
func _target_ids() -> Array[String]:
	var ids: Array[String] = []
	for slot: int in [1, 2]:
		for index: int in range(RULES.MAX_GRAPHS):
			var id: String = RULES.graph_id(slot, index)
			if transport.terrain.has(id):
				ids.append(id)
	return ids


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
		var ids: Array[String] = _target_ids()
		var at: int = maxi(0, ids.find(_item_target))
		match key.keycode:
			KEY_LEFT, KEY_A, KEY_UP, KEY_W:
				_select_target(ids[posmod(at - 1, ids.size())])
			KEY_RIGHT, KEY_D, KEY_DOWN, KEY_S:
				_select_target(ids[posmod(at + 1, ids.size())])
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
		_place_item_panels()
		gravity_ui.show()
		_set_overview(true) # Only the user's view zooms out to the whole Stage (user feedback 2026-10-16).
		return
	item_title.text = "미분 d/dx · 대상 그래프 ←/→ · Enter 적용 · ESC 취소 · 게임은 계속 진행" if _item_kind == "differentiate" else "적분 ∫ + C · C를 바로 입력 · 대상 그래프 ↑/↓ · Enter 적용 · ESC 취소"
	item_constant_row.visible = _item_kind == "integrate"
	item_constant.text = "0"
	for child: Node in item_targets_box.get_children():
		child.queue_free()
	item_targets.clear()
	for id: String in _target_ids():
		var button: Button = Button.new()
		button.focus_mode = Control.FOCUS_NONE
		button.clip_text = true
		button.custom_minimum_size = Vector2(280, 34)
		button.add_theme_font_size_override("font_size", 14)
		button.add_theme_color_override("font_color", PALETTE.owner_color(RULES.graph_owner(id)).darkened(0.35))
		button.pressed.connect(_select_target.bind(id))
		item_targets_box.add_child(button)
		item_targets[id] = button
	_place_item_panels()
	item_ui.show()
	_set_overview(true)
	if _item_kind == "integrate":
		item_constant.grab_focus() # C is typed at once, the caret after "0" (user report 2026-10-18); ↑ ↓ still pick the Graph.
		item_constant.caret_column = item_constant.text.length()
	var own: Array[String] = _target_ids().filter(func(id: String) -> bool: return RULES.graph_owner(id) == owner_slot)
	_select_target(own[0] if not own.is_empty() else _target_ids()[0])


func _select_target(id: String) -> void:
	if _item_kind.is_empty() or _item_kind == "gravity" or not transport.terrain.has(id):
		return
	_item_target = id
	_request_preview()


func _item_constant_value() -> float:
	var text: String = item_constant.text.strip_edges()
	return text.to_float() if text.is_valid_float() else NAN


func _update_item_text() -> Dictionary:
	for id: String in item_targets:
		var button: Button = item_targets[id]
		button.text = "%s  y = %s" % [_graph_name(id), transport.terrain.get(id, "")]
		button.theme_type_variation = &"SelectedStage" if id == _item_target else &"StageTile"
	var base: Dictionary = transport.play_graph(_item_target)
	if base.is_empty():
		item_apply.disabled = true
		return {}
	base["formula"] = transport.terrain.get(_item_target, "")
	var constant: float = _item_constant_value() if _item_kind == "integrate" else 0.0
	if _item_kind == "integrate" and not is_finite(constant):
		item_result_label.text = "C는 숫자 상수만 쓸 수 있습니다."
		item_apply.disabled = true
		return {}
	var result: Dictionary = RULES.item_result(_item_kind, base, constant, limits)
	item_result_label.text = "%s  y = %s\n→ %s" % [_graph_name(_item_target), base["formula"], result["formula"] if not String(result["formula"]).is_empty() else "적용 불가 · " + String(result["error"])]
	item_apply.disabled = String(result["formula"]).is_empty()
	return result


func _request_preview() -> void:
	if _item_kind not in ["differentiate", "integrate"]:
		return
	var result: Dictionary = _update_item_text()
	if result.is_empty():
		transport.request_item("cancel")
		return
	transport.request_item("preview", _item_kind, _item_target, _item_constant_value() if _item_kind == "integrate" else 0.0)


func _apply_item() -> void:
	if _item_kind not in ["differentiate", "integrate"] or item_apply.disabled:
		return
	var constant: float = _item_constant_value() if _item_kind == "integrate" else 0.0
	transport.request_item("apply", _item_kind, _item_target, constant, transport.terrain.get(_item_target, ""))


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
	# The grid helps read the Graph an item will change (only in this view).
	(world.get_node("CoordinateGrid") as Node2D).visible = enabled or (transport != null and transport.phase == "edit")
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
			_ask("진행을 그만두고 스테이지 선택으로 돌아갈까요?", _flow.bind("stage_select"))


## T1-B (user 2026-10-20): the pause menu and the clear buttons take the arrows
## (gameplay keeps them otherwise) and Enter. True when the key was used here.
func _menu_input(event: InputEvent) -> bool:
	var holder: Control = pause_overlay if pause_overlay.visible else (clear_actions if clear_actions.visible else null)
	if holder == null or not event is InputEventKey or not (event as InputEventKey).pressed:
		return false
	var key: InputEventKey = event as InputEventKey
	var step: int = -1 if key.keycode in [KEY_UP, KEY_LEFT] else (1 if key.keycode in [KEY_DOWN, KEY_RIGHT] else 0)
	if step == 0 and key.keycode not in [KEY_ENTER, KEY_KP_ENTER]:
		return false
	var buttons: Array[Button] = []
	for node: Node in holder.find_children("*", "Button", true, false):
		var button: Button = node as Button
		if button.is_visible_in_tree() and not button.disabled and button.focus_mode != Control.FOCUS_NONE:
			buttons.append(button)
	if buttons.is_empty() or key.echo and step == 0:
		return true
	var at: int = buttons.find(get_viewport().gui_get_focus_owner())
	if step == 0:
		if at >= 0:
			buttons[at].pressed.emit()
		return true
	var target: int = 0 if at < 0 else clampi(at + step, 0, buttons.size() - 1)
	if target != at:
		buttons[target].grab_focus()
		get_node("/root/GameAudio").play_sound(&"ui_move")
	return true


func _build_pause_ui() -> void:
	pause_overlay = ColorRect.new()
	pause_overlay.color = UI.DIM
	pause_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(pause_overlay)
	pause_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center: CenterContainer = CenterContainer.new()
	pause_overlay.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var panel: PanelContainer = PanelContainer.new()
	center.add_child(panel)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)
	box.add_child(UI.window_title("일시정지", "pause"))
	var label: Label = Label.new()
	label.text = "두 플레이어 함께 멈춰요"
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.theme_type_variation = &"SubLabel"
	box.add_child(label)
	pause_resume = _hud_button(box, "계속하기", _flow.bind("resume"))
	pause_resume.theme_type_variation = &"MintButton"
	_hud_button(box, "편집으로", _flow.bind("edit")).name = "MenuEdit" # Both back to EDIT at once (user feedback 2026-10-16).
	var settings: Button = _hud_button(box, "설정", func() -> void: settings_panel.call("open_panel", pause_resume, true))
	settings.name = "MenuSettings"
	settings_panel = preload("res://scenes/audio_settings.tscn").instantiate() as Control
	add_child(settings_panel)
	_add_dev_controls(box)
	_hud_button(box, "스테이지 선택", func() -> void: _ask("진행을 그만두고 스테이지 선택으로 돌아갈까요?", _flow.bind("stage_select")))
	_hud_button(box, "방 나가기", func() -> void: _ask("방을 나가 연결을 끊을까요?", func() -> void: disconnect_requested.emit()))
	for item: Node in box.get_children():
		if item is Button:
			(item as Button).custom_minimum_size = Vector2(420, 60)
			(item as Button).add_theme_font_size_override("font_size", 24)
	pause_overlay.hide()


func _build_confirm_ui() -> void:
	confirm_overlay = ColorRect.new()
	confirm_overlay.color = UI.DIM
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
	confirm_label.add_theme_font_size_override("font_size", 26)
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
	var cancel: Button = _hud_button(row, "취소", _close_confirm)
	confirm_ok.focus_neighbor_right = confirm_ok.get_path_to(cancel)
	cancel.focus_neighbor_left = cancel.get_path_to(confirm_ok)
	confirm_overlay.hide()


var _confirm_return: Control


## Confirm a progress-abandoning action; the safe choice (cancel) has focus.
func _ask(text: String, action: Callable) -> void:
	confirm_label.text = text
	_confirm_action = action
	_confirm_return = get_viewport().gui_get_focus_owner() # Back to this menu button after (T1-B review).
	confirm_overlay.show()
	(confirm_ok.get_parent().get_child(1) as Button).grab_focus()


func _close_confirm() -> void:
	confirm_overlay.hide()
	_confirm_action = Callable()
	if is_instance_valid(_confirm_return) and _confirm_return.is_visible_in_tree():
		_confirm_return.grab_focus()
	_confirm_return = null


# ---------- developer mode (Host): jump between Stages ----------

var dev_toggles: Array[CheckButton] = []
var dev_rows: Array[Control] = []


func _add_dev_controls(parent: Container) -> void:
	var row: HBoxContainer = HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	parent.add_child(row)
	if parent == header:
		parent.move_child(row, 1)
	var toggle: CheckButton = CheckButton.new()
	toggle.text = "개발자 모드"
	toggle.focus_mode = Control.FOCUS_NONE
	toggle.add_theme_font_size_override("font_size", 20)
	UI.flat_check(toggle)
	toggle.toggled.connect(func(on: bool) -> void:
		if transport != null:
			transport.set_dev_mode(on)
	)
	row.add_child(toggle)
	dev_toggles.append(toggle)
	var jumps: HBoxContainer = HBoxContainer.new()
	row.add_child(jumps)
	dev_rows.append(jumps)
	for pair: Array in [["◀ 이전", -1], ["다음 ▶", 1]]:
		var button: Button = Button.new()
		button.text = pair[0]
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 20)
		_compact(button)
		button.pressed.connect(func() -> void:
			if transport != null:
				transport.request_flow("goto", stage_number + int(pair[1]))
		)
		jumps.add_child(button)


## Called on every Transport refresh through present_phase / objectives.
func _refresh_dev_controls() -> void:
	if transport == null:
		return
	for toggle: CheckButton in dev_toggles:
		toggle.set_pressed_no_signal(transport.dev_mode)
		toggle.visible = transport.role == "host"
	for jumps: Control in dev_rows:
		jumps.visible = transport.dev_mode and transport.role == "host"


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
	label.text = "P%d" % slot
	label.position = Vector2(-10, -40)
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", PALETTE.TEXT)
	marker.add_child(label)
	world.add_child(marker)
	marker.hide()
	return marker
