extends Control
## Adventure select (W3-0, user decision 2026-10-16: like the single-player
## select): world cards, then that world's Stage cards. The Host chooses with
## ← → / Enter / ESC or the mouse (click a card to select it, click it again
## to open it); the Client sees the same Host-confirmed view and selection.
## ESC: Stage cards → world cards → mode window. Nothing takes focus.

signal selection_requested(stage: int)
signal world_requested(world: int) # 0 = back to the world cards.
signal enter_requested
signal mode_requested(mode: String)
signal disconnect_requested
signal dev_mode_requested(on: bool)

const UI: GDScript = preload("res://scripts/ui_style.gd") # UI redesign 2026-10-17 (S14).
const RULES: GDScript = preload("res://scripts/adventure_rules.gd")
var title: Label
var subtitle: Label
var steps: HBoxContainer # R3-2: 월드 › 스테이지 step chips over the cards.
var row: HBoxContainer
var list: VBoxContainer # R3-2 (user 2026-10-20): stages are slim rows, not big cards.
var notice: Label
var back_button: Button
var close_button: Button
var dev_toggle: CheckButton
var cards: Array[Button] = []
var world_tabs: HBoxContainer # Stage view: one tab per world (UX-3 2026-10-18).
var hints_worlds: Control
var hints_stages: Control
var card_ids: Array[int] = [] # World ids on the world cards, else Stage numbers.
var selected: int = 1 # Host-confirmed Stage.
var unlocked: int = 1
var world_id: int = 0 # Host-confirmed view: 0 = the world cards.
var _host: bool = false
var _active: bool = false


func _ready() -> void:
	theme = UI.theme()
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back_button = UI.header(self, "멀티 모험", "", go_back)
	title = find_child("Title", true, false) as Label
	subtitle = find_child("Sub", true, false) as Label
	subtitle.show()
	var host_chip: PanelContainer = UI.chip("호스트만 고를 수 있어요", Color.WHITE, UI.NAVY, "person")
	host_chip.name = "HostOnly"
	add_child(host_chip)
	host_chip.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	host_chip.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	host_chip.offset_right = -64
	host_chip.offset_top = 58
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)
	steps = UI.step_chips(PackedStringArray(["월드", "스테이지"])) # R3-2: which level of the picker this is.
	box.add_child(steps)
	row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	row.custom_minimum_size.y = 230
	box.add_child(row)
	list = VBoxContainer.new()
	list.name = "StageList"
	list.add_theme_constant_override("separation", 14)
	box.add_child(list)
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.theme_type_variation = &"SubLabel"
	box.add_child(notice)
	var corner: HBoxContainer = HBoxContainer.new()
	corner.add_theme_constant_override("separation", 24)
	add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN
	corner.offset_right = -64
	corner.offset_bottom = -40
	# Developer mode: Host only, mouse (user decision 2026-10-09).
	dev_toggle = CheckButton.new()
	dev_toggle.text = "개발자 모드 (피격 무적)"
	dev_toggle.focus_mode = Control.FOCUS_NONE
	dev_toggle.add_theme_font_size_override("font_size", 20)
	UI.flat_check(dev_toggle)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		dev_toggle.add_theme_color_override(state, UI.TEXT_SUB)
	dev_toggle.toggled.connect(func(on: bool) -> void: dev_mode_requested.emit(on))
	corner.add_child(dev_toggle)
	close_button = _corner_button(corner, "연결 해제", func() -> void: disconnect_requested.emit())
	# World tabs over the Stage cards (UX-3): switch worlds without going back.
	world_tabs = HBoxContainer.new()
	world_tabs.name = "WorldTabs"
	world_tabs.add_theme_constant_override("separation", 14)
	world_tabs.position = Vector2(64, 150)
	add_child(world_tabs)
	hints_worlds = UI.bottom_hints(self, [[["←", "→"], "고르기"], [["Enter"], "선택"], [["Esc"], "뒤로"]])
	hints_stages = UI.bottom_hints(self, [[["↑", "↓"], "월드"], [["←", "→"], "스테이지"], [["Enter"], "시작"], [["Esc"], "월드 카드"]])
	refresh(false, 1, false, 1)


## Host-confirmed state from the Transport (every change on both peers).
func refresh(is_host: bool, stage: int, active: bool, unlocked_stage: int, error: String = "", world: int = 0) -> void:
	_host = is_host
	_active = active
	selected = stage
	unlocked = unlocked_stage
	if world != world_id or cards.is_empty():
		world_id = world
		_show_cards()
	_paint()
	back_button.disabled = not (active and is_host)
	close_button.disabled = not active
	close_button.text = "방 종료" if is_host else "연결 해제"
	if not is_host:
		notice.text = "호스트가 %s 고르고 있어요." % ("월드를" if world_id == 0 else "스테이지를")
	elif world_id == 0:
		notice.text = "Enter 또는 다시 클릭하면 스테이지를 골라요." if _world_open(RULES.world_of(selected)) else "준비 중인 월드예요."
	elif selected > unlocked:
		notice.text = "잠긴 스테이지예요. 앞 스테이지를 클리어하면 열려요."
	elif not RULES.has_content(selected):
		notice.text = "아직 준비 중인 스테이지예요."
	else:
		notice.text = "Enter 또는 다시 클릭하면 시작해요."
	if not error.is_empty():
		notice.text = error


func show_dev_mode(on: bool, is_host: bool) -> void:
	dev_toggle.set_pressed_no_signal(on)
	dev_toggle.disabled = not is_host


func can_enter(stage: int) -> bool:
	return RULES.valid_stage(stage) and stage <= unlocked and RULES.has_content(stage)


## A world opens with its first Stage; one without any built Stage waits.
func _world_open(world: int) -> bool:
	var stages: Array[int] = RULES.world_stages(world)
	if stages.is_empty() or stages[0] > unlocked:
		return false
	for stage: int in stages:
		if RULES.has_content(stage):
			return true
	return false


## Nothing takes keyboard focus here; clear any leftover focus.
func focus_default() -> void:
	var focused: Control = get_viewport().gui_get_focus_owner()
	if focused != null:
		focused.release_focus()


func _show_cards() -> void:
	for card: Button in cards:
		card.get_parent().remove_child(card)
		card.queue_free()
	cards.clear()
	card_ids.clear()
	row.visible = world_id == 0
	list.visible = world_id != 0
	if world_id == 0:
		title.text = "멀티 모험"
		UI.set_step(steps, 0)
		subtitle.text = "월드를 고르세요"
		for world: int in range(1, RULES.WORLD_COUNT + 1):
			_add_card(world)
	else:
		title.text = "멀티 모험 · 월드 %d" % world_id
		UI.set_step(steps, 1)
		subtitle.text = "스테이지를 고르세요 · 클리어하면 다음 스테이지가 열려요"
		for stage: int in RULES.world_stages(world_id):
			_add_card(stage)


func _add_card(id: int) -> void:
	var card: Button = Button.new()
	card.name = "Card%d" % cards.size()
	card.custom_minimum_size = Vector2(400, 240) if world_id == 0 else Vector2(680, 82)
	card.focus_mode = Control.FOCUS_NONE
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.add_theme_font_size_override("font_size", 26)
	card.pressed.connect(func() -> void: _clicked(id))
	(row if world_id == 0 else list).add_child(card)
	cards.append(card)
	card_ids.append(id)


## World tabs (UX-3): the shown world is navy, a locked or empty world is
## disabled, a fully cleared world has a check. Host only; the Client watches.
func _paint_tabs() -> void:
	world_tabs.visible = world_id != 0
	hints_worlds.visible = world_id == 0
	hints_stages.visible = world_id != 0
	if world_id == 0:
		return
	if world_tabs.get_child_count() != RULES.WORLD_COUNT:
		for child: Node in world_tabs.get_children():
			world_tabs.remove_child(child)
			child.queue_free()
		for world: int in range(1, RULES.WORLD_COUNT + 1):
			var tab: Button = Button.new()
			tab.name = "WorldTab%d" % world
			tab.text = "월드 %d" % world
			tab.theme_type_variation = &"TabButton"
			tab.toggle_mode = true
			tab.focus_mode = Control.FOCUS_NONE
			tab.custom_minimum_size = Vector2(170, 56)
			tab.add_theme_font_size_override("font_size", 24)
			tab.pressed.connect(_tab_pressed.bind(world))
			world_tabs.add_child(tab)
	for world: int in range(1, RULES.WORLD_COUNT + 1):
		var tab: Button = world_tabs.get_child(world - 1) as Button
		var open: bool = _world_open(world)
		tab.set_pressed_no_signal(world == world_id)
		tab.disabled = not open or not (_active and _host)
		var stages: Array[int] = RULES.world_stages(world)
		var cleared: bool = not stages.is_empty() and stages[-1] < unlocked
		tab.text = "월드 %d%s" % [world, "  ✓" if cleared else ("" if open else "  (잠김)")]
		if world == world_id:
			tab.disabled = false # The shown world stays readable even for the Client.


func _tab_pressed(world: int) -> void:
	(world_tabs.get_child(world - 1) as Button).set_pressed_no_signal(world == world_id)
	_switch_world(world)


## Host: show another open world's Stage cards (its first Stage selected).
func _switch_world(world: int) -> void:
	if not _active or not _host or world == world_id or not _world_open(world):
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	world_requested.emit(world)


## Card text, lock color and the coral selection frame.
func _paint() -> void:
	_paint_tabs()
	var current: int = RULES.world_of(selected) if world_id == 0 else selected
	for i: int in range(cards.size()):
		var id: int = card_ids[i]
		var open: bool
		if world_id == 0:
			var stages: Array[int] = RULES.world_stages(id)
			var done: int = 0
			for stage: int in stages:
				done += 1 if stage < unlocked else 0
			open = _world_open(id)
			cards[i].text = "월드 %d\n\n%s" % [id, "스테이지 %d / %d 클리어" % [done, stages.size()] if open else ("잠김" if stages[0] > unlocked else "준비 중")]
			_world_picture(cards[i], open)
		else:
			open = can_enter(id)
			var zones: Array[String] = RULES.zone_ids(id)
			var state: String = "잠김" if id > unlocked else ("클리어" if id < unlocked else ("열림" if RULES.has_content(id) else "준비 중"))
			cards[i].text = "스테이지 %d     %s%s     %s" % [id, "%s ~ %s" % [zones[0], zones[-1]] if zones.size() > 1 else zones[0], " · 보스" if RULES.is_boss_stage(id) else "", state] # One slim row.
		# UI redesign (S14): the chosen card is white with the yellow ring, a
		# locked one grey with a lock, a cleared Stage gets a check.
		var chosen: bool = id == current
		var fill: Color = Color.WHITE if chosen else (UI.SURFACE if open else UI.DISABLED)
		var edge: Color = UI.YELLOW if chosen else (UI.NAVY if open else UI.DISABLED_TEXT)
		var style: StyleBoxFlat = UI.flat(fill, edge, 5 if chosen else 3, (10 if chosen else 7) if open else 3, 13)
		style.content_margin_left = 120.0 if world_id == 0 else 28.0 # World cards: the picture on the left.
		style.content_margin_right = 28.0
		for state_name: String in ["normal", "hover", "pressed", "disabled"]:
			cards[i].add_theme_stylebox_override(state_name, style)
		cards[i].add_theme_color_override("font_color", UI.NAVY if open else UI.DISABLED_TEXT)
		cards[i].add_theme_color_override("font_hover_color", UI.NAVY if open else UI.DISABLED_TEXT)
		var mark: String = "" if world_id == 0 else ("lock" if not open else ("check" if id < unlocked else "")) # World cards: the big picture shows the lock.
		var old: Node = cards[i].get_node_or_null("StateIcon")
		if old != null and String(old.get_meta("mark", "")) != mark:
			cards[i].remove_child(old)
			old.queue_free()
			old = null
		if old == null and not mark.is_empty():
			var icon: TextureRect = UI.icon_rect(mark, 32, UI.MINT_DARK if mark == "check" else UI.DISABLED_TEXT)
			icon.name = "StateIcon"
			icon.set_meta("mark", mark)
			cards[i].add_child(icon)
			icon.position = Vector2(cards[i].custom_minimum_size.x - 54, 18 if world_id == 0 else (cards[i].custom_minimum_size.y - 32.0) * 0.5)


## A world card's big picture (R3-2): a flag, or a lock while it is shut.
func _world_picture(card: Button, open: bool) -> void:
	var mark: String = "flag" if open else "lock"
	var old: Node = card.get_node_or_null("WorldPicture")
	if old != null and String(old.get_meta("mark", "")) == mark:
		return
	if old != null:
		card.remove_child(old)
		old.queue_free()
	var picture: TextureRect = UI.icon_rect(mark, 64, UI.NAVY if open else UI.DISABLED_TEXT)
	picture.name = "WorldPicture"
	picture.set_meta("mark", mark)
	picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(picture)
	picture.position = Vector2(30, 36)


func _clicked(id: int) -> void:
	if not _active or not _host:
		return
	var current: int = RULES.world_of(selected) if world_id == 0 else selected
	if id == current:
		activate()
	else:
		_choose(id)


## Host: select a card (a world selects its first Stage, so the Client sees it).
func _choose(id: int) -> void:
	get_node("/root/GameAudio").play_sound(&"ui_move")
	selection_requested.emit(RULES.world_stages(id)[0] if world_id == 0 else id)


## Host: open the selected world, or enter the selected Stage.
func activate() -> void:
	if not _active or not _host:
		return
	if world_id == 0:
		var world: int = RULES.world_of(selected)
		if _world_open(world):
			get_node("/root/GameAudio").play_sound(&"ui")
			world_requested.emit(world)
	elif can_enter(selected):
		enter_requested.emit()


## Host: Stage cards → world cards → mode window.
func go_back() -> void:
	if not _active or not _host:
		return
	get_node("/root/GameAudio").play_sound(&"ui_back")
	if world_id != 0:
		world_requested.emit(0)
	else:
		mode_requested.emit("")


func _unhandled_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or event is not InputEventKey or not event.pressed or event.echo:
		return
	var key: InputEventKey = event as InputEventKey
	if key.keycode not in [KEY_LEFT, KEY_RIGHT, KEY_UP, KEY_DOWN, KEY_ENTER, KEY_KP_ENTER, KEY_ESCAPE]:
		return
	if key.keycode in [KEY_UP, KEY_DOWN] and world_id == 0:
		return # On the world cards ↑ ↓ do nothing (as before).
	get_viewport().set_input_as_handled()
	if not _active or not _host:
		return # The Client only watches.
	if key.keycode in [KEY_UP, KEY_DOWN]:
		# ↑ ↓ on the Stage cards: the previous / next open world (UX-3).
		var step: int = -1 if key.keycode == KEY_UP else 1
		var world: int = world_id + step
		while world >= 1 and world <= RULES.WORLD_COUNT and not _world_open(world):
			world += step
		if world >= 1 and world <= RULES.WORLD_COUNT:
			_switch_world(world)
	elif key.keycode in [KEY_LEFT, KEY_RIGHT]:
		var current: int = RULES.world_of(selected) if world_id == 0 else selected
		var index: int = card_ids.find(current) + (1 if key.keycode == KEY_RIGHT else -1)
		if index >= 0 and index < card_ids.size():
			_choose(card_ids[index])
	elif key.keycode == KEY_ESCAPE:
		go_back()
	else:
		activate()


## Leaving the room is a small corner action, never the default focus.
func _corner_button(parent: Node, text: String, action: Callable) -> Button:
	var corner: HBoxContainer = HBoxContainer.new()
	corner.alignment = BoxContainer.ALIGNMENT_END
	parent.add_child(corner)
	var button: Button = Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(150, 52)
	button.add_theme_font_size_override("font_size", 20)
	button.focus_mode = Control.FOCUS_NONE
	button.pressed.connect(action)
	corner.add_child(button)
	return button
