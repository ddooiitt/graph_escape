extends RefCounted
## Styles the shared Gameplay controls without changing Stage scenes or world visuals.

const THEME: Theme = preload("res://themes/prototype_ui_theme.tres")
const TITLE_FONT: Font = preload("res://assets/ui/kenney_ui/Font/Kenney Future.ttf")
const ENTITY_VISUAL: GDScript = preload("res://scripts/stage_13_entity_visual.gd")
const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17.
# Semantic Mint stays for Graph-count/state; Warm UI text uses Navy/Teal on cream.
const PRIMARY: Color = Color("#73e0cc")
const TEXT: Color = Color("#21384f")
const MUTED: Color = Color("#5f6b73")
const ACCENT_TEXT: Color = Color("#247b72")
const PAGE: Color = Color("#fcf1de")
const NAVY: Color = Color("#21384f")
const LINE: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Grey/Double/button_rectangle_line.png")
const BORDER: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Grey/Double/button_rectangle_border.png")
const SLOT: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Grey/Double/button_square_border.png")
const INPUT: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Extra/Double/input_outline_rectangle.png")
const NEXT: Texture2D = preload("res://assets/sprites/ui/arrow_right.png")
const PREVIOUS: Texture2D = preload("res://assets/sprites/ui/arrow_left.png")
const CROSS: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Grey/Double/icon_cross.png")
const CHECK: Texture2D = preload("res://assets/sprites/ui/check.png")
const UNCHECKED: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Grey/Default/check_square_grey.png")
const CHECKED: Texture2D = preload("res://assets/ui/kenney_ui/PNG/Grey/Default/check_square_grey_checkmark.png")

var active: bool = false
var originals: Array[Dictionary] = []
var backdrop: ColorRect
var skin_theme: Theme
var watches: Array[Dictionary] = []
var empty_slots: Array[Control] = []
var original_add_parent: Node
var original_add_index: int
var original_graph_index: int
var layout_pending: bool = false


func configure(editor: Node, enabled: bool) -> void:
	if enabled == active:
		return
	if enabled:
		originals.clear()
		skin_theme = _build_theme()
		var top_bar: Control = editor.get("inventory_box").get_parent().get_parent().get_parent() as Control
		for control: Control in [
			top_bar, editor.get("mini_hud") as Control,
			editor.get("bottom_panel") as Control, editor.get("editor_panel") as Control,
			editor.get("item_panel") as Control, editor.get("integration_panel") as Control,
			editor.get("gravity_panel") as Control,
		]:
			_capture(control)
			_style_tree(control)
		_capture(editor.get("map_host") as Control)
		(editor.get("map_host") as ColorRect).color = Color("#f4efe3") # Ivory coordinate space, as Co-op.
		backdrop = ColorRect.new()
		backdrop.name = "Stage13Backdrop"
		backdrop.z_index = -101
		backdrop.top_level = true
		backdrop.color = PAGE # Page behind chrome; the World board (map_host) stays dark.
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		editor.get("map_host").add_child(backdrop)
		backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		# Oversized so the PLAY World display offset never uncovers the window edge.
		backdrop.offset_left = -2000.0
		backdrop.offset_top = -2000.0
		backdrop.offset_right = 2000.0
		backdrop.offset_bottom = 2000.0
		_primary(editor.get("start_button") as Button)
		_primary(editor.get("save_button") as Button)
		_primary(editor.get("integration_apply_button") as Button)
		var top_style: StyleBoxFlat = StyleBoxFlat.new()
		top_style.bg_color = UI.SURFACE
		top_style.border_width_bottom = 3
		top_style.border_color = NAVY
		top_style.content_margin_left = 20.0
		top_style.content_margin_right = 20.0
		top_style.content_margin_top = 4.0
		top_style.content_margin_bottom = 4.0
		top_bar.add_theme_stylebox_override("panel", top_style)
		top_bar.offset_top = 8.0
		top_bar.offset_bottom = 72.0
		for node: Node in top_bar.find_children("*", "MarginContainer", true, false):
			(node as Control).add_theme_constant_override("margin_top", 2)
			(node as Control).add_theme_constant_override("margin_bottom", 2)
		var inventory: HBoxContainer = editor.get("inventory_box") as HBoxContainer
		inventory.custom_minimum_size.x = 0.0
		inventory.alignment = BoxContainer.ALIGNMENT_CENTER
		(editor.get("top_stage_label") as Control).custom_minimum_size.x = 230.0
		(editor.get("coin_hud_label") as Control).custom_minimum_size.x = 230.0
		(editor.get("item_message") as Control).hide()
		_compact_workspace(editor.get("bottom_panel") as PanelContainer)
		_compact_workspace(editor.get("editor_panel") as PanelContainer)
		_compact_graph_bar(editor)
		var formula_panel: PanelContainer = editor.get("editor_panel") as PanelContainer
		formula_panel.offset_right = -352.0
		formula_panel.offset_top = -268.0 # Room for the keypad (B9b), still below the map.
		(editor.get("save_button") as Button).text = "확정"
		_icon(editor.get("save_button") as Button, CHECK)
		_icon(editor.get("start_button") as Button, NEXT)
		var cancel: Button = editor.get("editor_cancel_button") as Button
		cancel.text = "취소"
		_icon(cancel, CROSS)
		(editor.get("domain_toggle") as CheckBox).text = "x 범위"
		var delete: Button = editor.get("context_delete_button") as Button
		_icon(delete, CROSS)
		delete.text = "삭제"
		delete.custom_minimum_size = Vector2(72, 34)
		delete.tooltip_text = "그래프 삭제"
		for pair: Array in [["context_move_left_button", PREVIOUS], ["context_move_right_button", NEXT]]:
			var button: Button = editor.get(pair[0]) as Button
			button.text = ""
			_icon(button, pair[1] as Texture2D)
			button.custom_minimum_size = Vector2(40, 34)
		var context: VBoxContainer = editor.get("context_normal_box") as VBoxContainer
		context.offset_left = 4.0
		context.offset_right = -4.0
		context.offset_top = 4.0
		context.offset_bottom = -4.0
		(editor.get("context_graph_label") as Control).size_flags_vertical = Control.SIZE_FILL
		var help: Control = editor.get("help_panel") as Control
		help.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		for child: Node in help.get_children():
			if child is MarginContainer:
				(child as Control).add_theme_constant_override("margin_left", 8)
				(child as Control).add_theme_constant_override("margin_right", 8)
		active = true
		for control: Control in [formula_panel, help, editor.get("item_panel") as Control, editor.get("integration_panel") as Control]:
			_watch(control.visibility_changed, update.bind(editor))
		for input: LineEdit in [editor.get("formula_input"), editor.get("domain_min_input"), editor.get("domain_max_input")]:
			_watch(input.text_changed, _input_changed.bind(editor))
		_watch((editor.get("domain_toggle") as CheckBox).toggled, _input_changed.bind(editor))
		_watch(context.minimum_size_changed, _schedule_layout.bind(editor))
		_watch(help.minimum_size_changed, _schedule_layout.bind(editor))
		_watch((editor.get("start_button") as Button).pressed, update.bind(editor))
		_watch((editor.get("add_button") as Button).pressed, update.bind(editor))
		update(editor)
	else:
		for watch: Dictionary in watches:
			(watch["signal"] as Signal).disconnect(watch["callable"] as Callable)
		watches.clear()
		_clear_empty_slots()
		var add: Control = editor.get("add_button") as Control
		add.reparent(original_add_parent)
		original_add_parent.move_child(add, original_add_index)
		original_add_parent.move_child(editor.get("graph_list"), original_graph_index)
		_restore()
		if is_instance_valid(backdrop):
			backdrop.get_parent().remove_child(backdrop)
			backdrop.queue_free()
		(editor as Node).get_viewport().canvas_transform = Transform2D.IDENTITY
		active = false
		layout_pending = false


func _capture(control: Control) -> void:
	var values: Dictionary = {}
	for property: Dictionary in control.get_property_list():
		var key: String = String(property["name"])
		if key.begins_with("theme_override_") or key in [
			"theme", "theme_type_variation", "custom_minimum_size", "visible",
			"offset_left", "offset_top", "offset_right", "offset_bottom",
			"anchor_left", "anchor_top", "anchor_right", "anchor_bottom",
			"color", "modulate", "autowrap_mode", "clip_text", "text", "icon",
			"size_flags_horizontal", "size_flags_vertical", "alignment", "tooltip_text",
			"expand_icon", "icon_alignment", "icon_max_width",
		]:
			values[key] = control.get(key)
	originals.append({"control": control, "values": values})
	for child: Node in control.get_children():
		if child is Control:
			_capture(child as Control)


func _restore() -> void:
	for record: Dictionary in originals:
		if not is_instance_valid(record["control"]):
			continue
		var control: Control = record["control"] as Control
		var values: Dictionary = record["values"]
		for property: Dictionary in control.get_property_list():
			var key: String = String(property["name"])
			if key.begins_with("theme_override_") and not values.has(key):
				_remove_override(control, key)
		for key: String in values:
			control.set(key, values[key])
	originals.clear()


func _remove_override(control: Control, key: String) -> void:
	var category: String = key.get_slice("/", 0).trim_prefix("theme_override_")
	var item: StringName = StringName(key.get_slice("/", 1))
	match category:
		"colors": control.remove_theme_color_override(item)
		"constants": control.remove_theme_constant_override(item)
		"font_sizes": control.remove_theme_font_size_override(item)
		"fonts": control.remove_theme_font_override(item)
		"styles": control.remove_theme_stylebox_override(item)


func _style_tree(control: Control) -> void:
	control.theme = skin_theme
	if control is PanelContainer:
		control.add_theme_stylebox_override("panel", skin_theme.get_stylebox("panel", "PanelContainer"))
	if control is Button:
		for state: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled"]:
			control.remove_theme_stylebox_override(state)
		control.add_theme_font_size_override("font_size", 20)
		control.add_theme_color_override("font_color", TEXT)
		control.add_theme_color_override("font_hover_color", TEXT)
		control.add_theme_color_override("font_focus_color", TEXT)
		control.add_theme_color_override("font_pressed_color", TEXT)
		_compact_button(control as Button)
	if control is LineEdit:
		for state: StringName in [&"normal", &"focus"]:
			var input_style: StyleBox = skin_theme.get_stylebox(state, "LineEdit").duplicate() as StyleBox
			input_style.content_margin_top = 8.0
			input_style.content_margin_bottom = 8.0
			control.add_theme_stylebox_override(state, input_style)
	if control is Label:
		control.add_theme_color_override("font_color", MUTED)
		if not control.has_theme_font_size_override("font_size"):
			control.add_theme_font_size_override("font_size", 20) # 20 is the smallest text (UI rules).
	for child: Node in control.get_children():
		if child is Control:
			_style_tree(child as Control)


func _primary(button: Button) -> void:
	# Warm UI: Coral marks the main action (PLAY / APPLY), as in Co-op.
	button.theme_type_variation = &"CoralButton"
	for state: StringName in [&"font_color", &"font_hover_color", &"font_pressed_color", &"font_focus_color"]:
		button.add_theme_color_override(state, Color("#0a1f29"))
	_compact_button(button, &"CoralButton")


func _compact_button(button: Button, variation: StringName = &"Button", vertical: float = 6.0) -> void:
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var style_type: StringName = variation
		if not skin_theme.has_stylebox(state, style_type):
			style_type = &"StageTile" if variation == &"SelectedStage" and skin_theme.has_stylebox(state, &"StageTile") else &"Button"
		var style: StyleBox = skin_theme.get_stylebox(state, style_type).duplicate() as StyleBox
		style.content_margin_top = vertical
		style.content_margin_bottom = vertical
		style.content_margin_left = 16.0
		style.content_margin_right = 16.0
		button.add_theme_stylebox_override(state, style)


func _compact_workspace(panel: PanelContainer) -> void:
	var style: StyleBox = skin_theme.get_stylebox("panel", "PanelContainer").duplicate() as StyleBox
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	panel.add_theme_stylebox_override("panel", style)
	for node: Node in panel.find_children("*", "MarginContainer", true, false):
		(node as Control).add_theme_constant_override("margin_top", 8)
		(node as Control).add_theme_constant_override("margin_bottom", 8)
	for node: Node in panel.find_children("*", "VBoxContainer", true, false):
		(node as Control).add_theme_constant_override("separation", 6)
	for node: Node in panel.find_children("*", "Label", true, false):
		var label: Label = node as Label
		if label.text.begins_with("예: "):
			label.hide()


func update(editor: Node) -> void:
	if not active:
		return
	var playing: bool = bool(editor.get("game_started"))
	_update_help(editor, playing)
	var top_stage: Label = editor.get("top_stage_label") as Label
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var data: StageData = stage.data
	top_stage.remove_theme_font_override("font") # Body font: the logo font has no Korean and its digits read as letters ("7" like ㄱ) — R3-7.
	top_stage.add_theme_font_size_override("font_size", 26)
	top_stage.add_theme_color_override("font_color", ACCENT_TEXT)
	top_stage.tooltip_text = "%s\n%s" % [data.stage_title, data.hint]
	var coin_label: Label = editor.get("coin_hud_label") as Label
	coin_label.text = "코인  %d / %d" % [int(editor.get("player").get("coin_count")), int(editor.get("total_coins"))]
	coin_label.add_theme_font_size_override("font_size", 22)
	coin_label.add_theme_color_override("font_color", Color("#edc76b"))
	_chip(coin_label, true) # Keep Coin Yellow readable on the cream top bar.
	# Pixel coin in front of the count (UX 2026-10-17), as on the World.
	var chip_style: StyleBox = coin_label.get_theme_stylebox("normal")
	if chip_style != null and chip_style.content_margin_left < 48.0:
		var roomy: StyleBox = chip_style.duplicate() as StyleBox
		roomy.content_margin_left = 50.0
		coin_label.add_theme_stylebox_override("normal", roomy)
	if coin_label.get_node_or_null("CoinIcon") == null:
		var coin_icon: TextureRect = UI.icon_rect("coin_single", 28)
		coin_icon.name = "CoinIcon"
		coin_label.add_child(coin_icon)
		coin_icon.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		coin_icon.offset_left = 14.0
		coin_icon.offset_right = 42.0
		coin_icon.offset_top = -14.0
		coin_icon.offset_bottom = 14.0
	coin_label.visible = not data.is_tutorial() # Tutorial practice has no coins (T2).
	var mode: Label = editor.get("context_mode_label") as Label
	mode.add_theme_font_size_override("font_size", 20)
	mode.add_theme_color_override("font_color", ACCENT_TEXT)
	mode.visible = playing
	mode.text = "현재 상태"
	(editor.get("stage_title_label") as Label).hide()
	var hint: Label = editor.get("stage_hint_label") as Label
	hint.visible = false # Status only; keys are in the key guide (B9g).
	hint.text = ""
	hint.add_theme_font_size_override("font_size", 18)
	hint.add_theme_color_override("font_color", TEXT)
	var rules: Label = editor.get("stage_rules_label") as Label
	rules.visible = playing
	rules.text = rules.text.replace("\n\n", "\n")
	rules.add_theme_font_size_override("font_size", 21)
	rules.add_theme_constant_override("line_spacing", 6)
	rules.add_theme_color_override("font_color", TEXT)
	var graph_label: Label = editor.get("context_graph_label") as Label
	graph_label.add_theme_font_size_override("font_size", 21)
	graph_label.add_theme_color_override("font_color", TEXT)
	var box: VBoxContainer = editor.get("context_normal_box") as VBoxContainer
	box.add_theme_constant_override("separation", 12)
	var controls: Label = editor.get("context_status_label") as Label
	controls.add_theme_font_size_override("font_size", 20)
	var graph_count: int = (editor.get("graphs") as Array).size()
	var full_score_count: int = maxi(1, data.recommended_graph_count)
	controls.add_theme_color_override("font_color", MUTED if playing else (
		PRIMARY if graph_count <= full_score_count else Color("#edc76b")))
	controls.text = "" if playing else "그래프 %d / %d" % [graph_count, full_score_count]
	_chip(controls, not playing) # Mint/Coin Yellow count semantics need a dark chip on cream.
	controls.tooltip_text = "" if playing else "코인을 모두 모았을 때 그래프 효율 만점 기준입니다. 최대 %d개까지 추가할 수 있습니다." % data.max_graph_count
	controls.visible = not playing # PLAY keys moved to the key guide (B9g).
	(editor.get("add_button") as Button).text = "+  그래프 추가  G"
	(editor.get("context_edit_button") as Button).text = "수정"
	var actions: Control = (editor.get("context_edit_button") as Control).get_parent()
	actions.visible = not playing and int(editor.get("selected_graph_index")) >= 0
	var help_button: Button = box.get_child(box.get_child_count() - 1) as Button
	help_button.text = "도움말  H"
	help_button.visible = false # H toggles the key guide now (B9g).
	help_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	help_button.add_theme_font_size_override("font_size", 14)
	for state: StringName in [&"normal", &"disabled"]:
		help_button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	var graph_buttons: Array[Node] = editor.get("graph_list").get_children()
	var graphs: Array[GraphPlatform] = editor.get("graphs") as Array[GraphPlatform]
	for index: int in range(graph_buttons.size()):
		if graph_buttons[index] is Control and (graph_buttons[index] as Control).theme != skin_theme:
			_style_tree(graph_buttons[index] as Control)
		if graph_buttons[index] is Button and index < graphs.size():
			var graph_button: Button = graph_buttons[index] as Button
			graph_button.modulate = Color.WHITE
			graph_button.theme_type_variation = &"SelectedStage" if index == int(editor.get("selected_graph_index")) else &"StageTile"
			graph_button.text = "%s   y = %s" % [graphs[index].graph_name.trim_prefix("그래프 "), graphs[index].formula]
			graph_button.custom_minimum_size = Vector2(220, 44)
			graph_button.add_theme_color_override("font_color", graphs[index].graph_color)
			graph_button.add_theme_font_size_override("font_size", 20)
			_compact_button(graph_button, graph_button.theme_type_variation, 4.0)
			graph_button.alignment = HORIZONTAL_ALIGNMENT_LEFT
			graph_button.add_theme_constant_override("h_separation", 8)
			graph_button.icon = CHECK if index == int(editor.get("selected_graph_index")) else null
			graph_button.add_theme_color_override("icon_normal_color", NAVY)
			graph_button.expand_icon = true
			graph_button.add_theme_constant_override("icon_max_width", 14)
		elif graph_buttons[index] is Button: # Empty Graph slot (B9b).
			var slot: Button = graph_buttons[index] as Button
			slot.theme_type_variation = &"StageTile"
			slot.text = "%s   + 빈 칸" % String(editor.call("get_graph_name", index)).trim_prefix("그래프 ")
			slot.custom_minimum_size = Vector2(150, 44)
			slot.add_theme_font_size_override("font_size", 20)
			_compact_button(slot, slot.theme_type_variation, 4.0)
			slot.alignment = HORIZONTAL_ALIGNMENT_LEFT
		elif graph_buttons[index] is Label:
			(graph_buttons[index] as Label).text = "그래프 없음"
			(graph_buttons[index] as Label).add_theme_font_size_override("font_size", 20)
	(editor.get("editor_title") as Label).add_theme_color_override("font_color", ACCENT_TEXT)
	(editor.get("editor_title") as Label).add_theme_font_size_override("font_size", 21)
	(editor.get("formula_input") as LineEdit).add_theme_font_size_override("font_size", 26)
	var inventory: Control = editor.get("inventory_box") as Control
	inventory.tooltip_text = (editor.get("item_message") as Label).text
	_clear_empty_slots()
	for button: Node in inventory.get_children():
		if button is Button:
			var slot: Button = button as Button
			var item_id: StringName = button.get_meta("item_id", &"") as StringName
			var accent: Color = ENTITY_VISUAL.item_accent(item_id)
			slot.text = slot.text.replace("Gravity", "↓")
			slot.icon = null
			slot.add_theme_color_override("font_color", accent)
			slot.custom_minimum_size = Vector2(124, 48)
			slot.add_theme_font_size_override("font_size", 20)
			for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
				var slot_style: StyleBoxFlat = UI.padded(UI.flat(Color.WHITE if state != &"hover" else UI.MINT.lightened(0.5), NAVY, 3, 5, 6), 8, 4)
				slot_style.content_margin_left = 48.0 # Room for the item badge.
				slot.add_theme_stylebox_override(state, slot_style)
			var badge: TextureRect = slot.get_node_or_null("ItemBadge") as TextureRect
			if badge == null: # Same pixel PNG as the World item and the Item Workspace.
				badge = UI.icon_rect("item_derivative", 32)
				badge.name = "ItemBadge"
				slot.add_child(badge)
				badge.set_anchors_preset(Control.PRESET_CENTER_LEFT)
				badge.position = Vector2(10, -16)
			badge.texture = ENTITY_VISUAL.item_icon(item_id)
	for index: int in range(maxi(0, mini(3, data.allowed_items.size()) - inventory.get_child_count())):
		var slot: TextureRect = TextureRect.new()
		slot.texture = SLOT
		slot.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		slot.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		slot.custom_minimum_size = Vector2(48, 48)
		slot.modulate = UI.DISABLED_TEXT
		slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inventory.add_child(slot)
		empty_slots.append(slot)
	_layout(editor, playing)
	_schedule_layout(editor)


func style_item_workspace(editor: Node) -> void:
	if not active: return
	for key: String in ["item_panel", "integration_panel"]:
		var panel: Control = editor.get(key) as Control
		_style_tree(panel)
		(panel.get_child(0).get_child(0) as Label).add_theme_color_override("font_color", TEXT) # Navy title, as Adventure (B9c).
	if editor.get("calculus_apply_button") != null:
		_primary(editor.get("calculus_apply_button") as Button)
	_primary(editor.get("integration_apply_button") as Button)
	for key: String in ["item_panel", "integration_panel"]:
		var panel: Control = editor.get(key) as Control
		panel.offset_top = -maxf(-panel.offset_top, panel.get_combined_minimum_size().y + 16.0)
	_settle_item_workspace(editor)


func _settle_item_workspace(editor: Node) -> void:
	var lifetime: RefCounted = self
	await editor.get_tree().process_frame
	if not is_instance_valid(lifetime) or not active or not is_instance_valid(editor): return
	for key: String in ["item_panel", "integration_panel"]:
		var panel: Control = editor.get(key) as Control
		if not panel.visible: continue
		panel.offset_top = -maxf(-panel.offset_top, panel.get_combined_minimum_size().y + 16.0)
		panel.offset_bottom = -16.0
	_layout(editor, bool(editor.get("game_started")))


func _build_theme() -> Theme:
	var theme: Theme = THEME.duplicate(true) as Theme
	theme.merge_with(UI.theme()) # UI redesign 2026-10-17: flat + thick bottom edge, yellow focus.
	# Graph slots: white tiles; the chosen Graph is mint (same 12/8 margins as before).
	for state: StringName in [&"normal", &"hover", &"pressed", &"disabled"]:
		var fill: Color = Color.WHITE if state != &"hover" else UI.SURFACE_2
		if state == &"disabled": fill = UI.DISABLED
		theme.set_stylebox(state, &"StageTile", _flat(fill, NAVY if state != &"disabled" else UI.DISABLED_TEXT, 3, 8))
		theme.set_stylebox(state, &"SelectedStage", _flat(UI.MINT, NAVY, 3, 8))
	theme.set_stylebox(&"focus", &"StageTile", UI.focus_ring())
	theme.set_stylebox(&"read_only", &"LineEdit", _flat(UI.DISABLED, UI.DISABLED_TEXT, 3, 8))
	theme.set_stylebox(&"panel", &"PanelContainer", _flat(UI.SURFACE, NAVY, 3, 13))
	theme.set_color(&"font_color", &"LineEdit", TEXT)
	theme.set_color(&"font_uneditable_color", &"LineEdit", MUTED)
	theme.set_icon(&"unchecked", &"CheckBox", UNCHECKED)
	theme.set_icon(&"checked", &"CheckBox", CHECKED)
	return theme


func _flat(fill: Color, edge: Color, width: int, radius: int) -> StyleBoxFlat:
	var style: StyleBoxFlat = StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = edge
	style.set_border_width_all(width)
	style.border_width_bottom = width + 3 if width > 1 else width # Pixel "shadow" edge.
	style.set_corner_radius_all(radius)
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


## Dark Navy pill behind a label whose semantic color (Mint/Coin Yellow) needs contrast.
func _chip(label: Label, enabled: bool) -> void:
	if not enabled:
		label.remove_theme_stylebox_override("normal")
		return
	var chip: StyleBoxFlat = StyleBoxFlat.new()
	chip.bg_color = NAVY
	chip.set_corner_radius_all(20)
	chip.content_margin_left = 10.0
	chip.content_margin_right = 10.0
	chip.content_margin_top = 2.0
	chip.content_margin_bottom = 2.0
	label.add_theme_stylebox_override("normal", chip)


func _texture(texture: Texture2D, tint: Color) -> StyleBoxTexture:
	var style: StyleBoxTexture = StyleBoxTexture.new()
	style.texture = texture
	# Keep the asset's narrow inner outline, not its heavy outer rim, for HUD frames.
	if texture == LINE:
		style.region_rect = Rect2(8, 8, texture.get_width() - 16, texture.get_height() - 16)
	style.modulate_color = tint
	style.texture_margin_left = 12.0
	style.texture_margin_right = 12.0
	style.texture_margin_top = 12.0
	style.texture_margin_bottom = 12.0
	style.content_margin_left = 12.0
	style.content_margin_right = 12.0
	style.content_margin_top = 8.0
	style.content_margin_bottom = 8.0
	return style


func _icon(button: Button, texture: Texture2D) -> void:
	button.icon = texture
	button.expand_icon = true
	button.add_theme_constant_override("icon_max_width", 16)
	button.add_theme_constant_override("h_separation", 8)
	for state: StringName in [&"icon_normal_color", &"icon_hover_color", &"icon_pressed_color", &"icon_focus_color", &"icon_hover_pressed_color"]:
		button.add_theme_color_override(state, NAVY) # White pixel icons take the text color.


func _compact_graph_bar(editor: Node) -> void:
	var panel: PanelContainer = editor.get("bottom_panel") as PanelContainer
	panel.offset_right = -352.0
	panel.offset_top = -132.0
	var graph_list: HBoxContainer = editor.get("graph_list") as HBoxContainer
	var box: VBoxContainer = graph_list.get_parent() as VBoxContainer
	var header: HBoxContainer = box.get_child(0) as HBoxContainer
	(header.get_child(0) as Control).hide()
	var add: Button = editor.get("add_button") as Button
	original_add_parent = add.get_parent()
	original_add_index = add.get_index()
	original_graph_index = graph_list.get_index()
	add.reparent(header)
	header.move_child(add, 1)
	add.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add.alignment = HORIZONTAL_ALIGNMENT_LEFT
	add.custom_minimum_size = Vector2(0, 38)
	box.move_child(graph_list, 0)
	graph_list.custom_minimum_size.y = 42.0
	(editor.get("start_button") as Button).custom_minimum_size = Vector2(160, 38)
	(editor.get("status_label") as Label).hide()
	for node: Node in panel.find_children("*", "MarginContainer", true, false):
		(node as Control).add_theme_constant_override("margin_top", 0)
		(node as Control).add_theme_constant_override("margin_bottom", 0)


func _layout(editor: Node, playing: bool) -> void:
	var formula: Control = editor.get("editor_panel") as Control
	var status: Label = editor.get("status_label") as Label
	status.visible = not playing and (
		status.text.begins_with("최대") or status.text.begins_with("현재")
		or status.text.begins_with("그래프를 하나 이상") or status.text.begins_with("통과 점")
	)
	var map: Control = editor.get("map_host") as Control
	map.offset_top = 80.0
	map.offset_bottom = 944.0 if playing else (704.0 if formula.visible else 820.0)
	_present_world(editor, map, playing)
	var hud: Control = editor.get("mini_hud") as Control
	hud.offset_left = -320.0
	hud.offset_top = 88.0
	var content: Control = editor.get("help_panel") if (editor.get("help_panel") as Control).visible else editor.get("context_normal_box")
	hud.offset_bottom = 88.0 + content.get_combined_minimum_size().y + 40.0
	# Key guide in the right column under this panel (UX 2026-10-17): it no
	# longer covers the map's axis numbers at the top-left.
	var guide: Control = editor.get("key_guide") as Control
	if guide != null:
		guide.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		guide.offset_left = hud.offset_left
		guide.offset_right = hud.offset_right
		guide.offset_top = hud.offset_bottom + 12.0
		guide.offset_bottom = guide.offset_top
		var guide_label: Label = editor.get("key_guide_label") as Label
		if guide_label != null and guide_label.autowrap_mode == TextServer.AUTOWRAP_OFF:
			guide_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	(editor.get("formula_error") as Label).visible = not bool(editor.get("formula_valid"))
	(editor.get("domain_error") as Label).visible = not bool(editor.get("domain_valid"))


## Display only. PLAY centers the Stage content in the map area via the root
## canvas offset and hides the coordinate grid; EDIT restores both. Node
## positions, Graph collision, spawn and physics are never moved.
func _present_world(editor: Node, map: Control, playing: bool) -> void:
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var constants: Dictionary = (editor.get_script() as GDScript).get_script_constant_map()
	var left: float = float(constants.get("MAP_HOST_LEFT", 0.0))
	var right: float = float(constants.get("MAP_HOST_RIGHT", 1560.0))
	var shift: Vector2 = Vector2.ZERO
	if stage != null:
		if bool(stage.get("show_coordinate_grid")) == playing:
			stage.set("show_coordinate_grid", not playing)
			stage.queue_redraw()
		if playing:
			var area: Rect2 = Rect2(left, map.offset_top, right - left, map.offset_bottom - map.offset_top)
			# An open Item Workspace covers the lower map; center above it instead.
			for key: String in ["item_panel", "integration_panel"]:
				var panel: Control = editor.get(key) as Control
				if panel != null and panel.is_visible_in_tree():
					area.end.y = minf(area.end.y, panel.get_global_rect().position.y - 16.0)
			shift = (area.get_center() - _content_rect(stage).get_center()).round()
	# The map backdrop stays put on screen while the World canvas shifts.
	map.offset_left = left - shift.x
	map.offset_right = right - shift.x
	map.offset_top -= shift.y
	map.offset_bottom -= shift.y
	editor.get_viewport().canvas_transform = Transform2D(0.0, shift)


func _content_rect(stage: EscapeStage) -> Rect2:
	var grid: Rect2 = stage.data.get_grid_bounds()
	var content: Rect2 = Rect2(stage.global_transform * grid.position, stage.global_transform.basis_xform(grid.size)).abs()
	for body: Node in stage.find_children("*", "StaticBody2D", true, false):
		var shape_node: CollisionShape2D = (body as Node).get_node_or_null("CollisionShape2D") as CollisionShape2D
		if shape_node == null or not shape_node.shape is RectangleShape2D:
			continue
		var half: Vector2 = (shape_node.shape as RectangleShape2D).size * 0.5
		var xf: Transform2D = shape_node.global_transform
		for corner: Vector2 in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(-half.x, half.y), half]:
			content = content.expand(xf * corner)
	return content


func _update_help(editor: Node, playing: bool) -> void:
	var labels: Array[Node] = (editor.get("help_panel") as Control).find_children("*", "Label", true, false)
	(labels[0] as Label).text = "실행 도움말" if playing else "수식 도움말"
	var stage: EscapeStage = editor.get("current_stage") as EscapeStage
	var data: StageData = stage.data
	var lines: PackedStringArray = PackedStringArray()
	if playing:
		lines.append_array(PackedStringArray(["이동  {left} {right}", "점프  ↑ / {jump}", "{restart}  편집으로 · {help}  도움말", "ESC  메뉴"]))
		if not data.allowed_items.is_empty():
			lines.append("\n아이템  {item1} {item2} {item3} {item4}")
			if data.allowed_items.has("differentiate"): lines.append("↻  d/dx  미분")
			if data.allowed_items.has("integrate"): lines.append("□  ∫  적분 + C")
			if data.allowed_items.has("gravity"): lines.append("↓  중력  ↑ ↓ ← →")
			lines.append("\n그래프 고르기 → 미리보기 → 적용(클릭)")
			lines.append("ESC  취소")
	else:
		lines.append_array(PackedStringArray(["버튼은 마우스로 누릅니다", "{start}  실행 · {help}  도움말", "Enter  수식 확정 · ESC  닫기", "", "연산  + - * / % ^", "곱셈 생략  2x · 3(x+1)", "\n함수", "sin · cos · tan · sqrt", "abs · exp · log"]))
		lines.append("상수  pi · e")
		lines.append("x 범위  선택: 최소 ~ 최대")
	editor.get_node("/root/KeyBindings").bind_text(labels[1], "\n".join(lines)) # Key settings (review 2026-10-17).


func _clear_empty_slots() -> void:
	for slot: Control in empty_slots:
		if is_instance_valid(slot):
			if slot.get_parent() != null:
				slot.get_parent().remove_child(slot)
			slot.queue_free()
	empty_slots.clear()


func _watch(signal_value: Signal, callback: Callable) -> void:
	signal_value.connect(callback)
	watches.append({"signal": signal_value, "callable": callback})


func _input_changed(_value: Variant, editor: Node) -> void:
	update(editor)


func _schedule_layout(editor: Node) -> void:
	if not active or layout_pending:
		return
	layout_pending = true
	_settle_layout(editor)


func _settle_layout(editor: Node) -> void:
	var lifetime: RefCounted = self
	await editor.get_tree().process_frame
	if is_instance_valid(lifetime) and active and is_instance_valid(editor):
		_layout(editor, bool(editor.get("game_started")))
	layout_pending = false
