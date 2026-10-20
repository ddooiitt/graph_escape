extends Control
## Single Adventure select (SA0, 2026-10-13): world cards, then that world's
## stage cards. Developer mode (switch at the bottom) opens every stage and
## shows the hidden "개발자 스테이지" card. ← → (and ↑ ↓ in the stage grid) choose, Enter start, ESC back
## (stages → worlds → Home); cards also work with the mouse.

const RULES: GDScript = preload("res://scripts/single_adventure_rules.gd")
const PROGRESS: GDScript = preload("res://scripts/single_adventure_progress.gd")
const UI: GDScript = preload("res://scripts/ui_style.gd")
const HOME_SCENE_PATH: String = "res://scenes/home.tscn"
const STAGE_SCENE_PATH: String = "res://scenes/single_adventure_stage.tscn"
const DEV_COLOR: Color = Color("e6dcf7")

var title: Label
var subtitle: Label
var row: HBoxContainer
var list: GridContainer # R3-2 (user 2026-10-20): stages are slim rows, not big cards.
var notice: Label
var dev_switch: CheckButton
var steps: HBoxContainer # R3-2: 월드 › 스테이지 step chips over the cards.
var hints: Control # T1-B: rebuilt per step (the stage list also takes ↑ ↓).
var cards: Array[Button] = []
var card_ids: Array = [] # World ids (int) or stage ids (String) of the cards shown.
var selected: int = 0
var world_id: int = 0 # 0 = the world cards are shown.


func _ready() -> void:
	theme = UI.theme() # UI redesign 2026-10-17 (S10).
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("/root/GameAudio").request_music(&"menu")
	var background: ColorRect = ColorRect.new()
	background.color = UI.BG
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	UI.header(self, "싱글 모험", "", go_back)
	title = find_child("Title", true, false) as Label
	subtitle = find_child("Sub", true, false) as Label
	subtitle.show()
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE # The header's back button stays clickable (Codex review).
	add_child(center)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 24)
	center.add_child(box)
	steps = UI.step_chips(PackedStringArray(["월드", "스테이지"]))
	box.add_child(steps)
	row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 30)
	row.custom_minimum_size.y = 200
	box.add_child(row)
	list = GridContainer.new()
	list.name = "StageList"
	list.columns = 2
	list.add_theme_constant_override("h_separation", 20)
	list.add_theme_constant_override("v_separation", 14)
	box.add_child(list)
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.theme_type_variation = &"SubLabel"
	box.add_child(notice)
	dev_switch = CheckButton.new()
	dev_switch.name = "DevSwitch"
	dev_switch.text = "개발자 모드"
	dev_switch.focus_mode = Control.FOCUS_NONE
	dev_switch.button_pressed = PROGRESS.dev_mode
	dev_switch.add_theme_font_size_override("font_size", 20)
	UI.flat_check(dev_switch)
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		dev_switch.add_theme_color_override(state, UI.TEXT_SUB)
	dev_switch.toggled.connect(func(on: bool) -> void:
		PROGRESS.set_dev_mode(on)
		_show_cards())
	add_child(dev_switch)
	dev_switch.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	dev_switch.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	dev_switch.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dev_switch.offset_right = -64
	dev_switch.offset_bottom = -40
	# Back from a stage: open on its world and card.
	if not PROGRESS.last_stage.is_empty() and PROGRESS.last_stage != RULES.DEV_STAGE:
		world_id = PROGRESS.last_world
	_show_cards()
	if world_id != 0:
		_select(maxi(0, card_ids.find(PROGRESS.last_stage)))


func _show_cards() -> void:
	for card: Button in cards:
		card.get_parent().remove_child(card)
		card.queue_free()
	cards.clear()
	card_ids.clear()
	var cleared: PackedStringArray = PROGRESS.cleared_stages()
	UI.set_step(steps, 0 if world_id == 0 else 1)
	if hints != null:
		hints.queue_free()
	hints = UI.bottom_hints(self, [[["←", "→"] if world_id == 0 else ["↑", "↓", "←", "→"], "고르기"], [["Enter"], "선택"], [["Esc"], "뒤로"]])
	row.visible = world_id == 0
	list.visible = world_id != 0
	if world_id == 0:
		title.text = "싱글 모험"
		subtitle.text = "월드를 고르세요"
		for world: Dictionary in RULES.WORLDS:
			var stages: Array = world["stages"]
			var done: int = 0
			for stage: String in stages:
				done += 1 if cleared.has(stage) else 0
			_add_card(int(world["id"]), String(world["title"]), "스테이지 %d / %d 클리어" % [done, stages.size()] if not stages.is_empty() else "준비 중", not stages.is_empty(), false)
			_world_content(cards[-1], String(world["title"]), done, stages.size())
		if PROGRESS.dev_mode:
			_add_card(RULES.DEV_STAGE, RULES.stage_title(RULES.DEV_STAGE), "모든 장치 시험", true, true)
			_world_content(cards[-1], RULES.stage_title(RULES.DEV_STAGE), -1, 0)
	else:
		title.text = "월드 %d" % world_id
		subtitle.text = "스테이지를 고르세요 · 클리어하면 다음 스테이지가 열려요"
		for stage: String in RULES.world_stages(world_id):
			var open: bool = RULES.is_open(stage, cleared, PROGRESS.dev_mode)
			_add_card(stage, RULES.stage_title(stage), "클리어" if cleared.has(stage) else ("열림" if open else "잠김"), open, false)
			var mark: String = "check" if cleared.has(stage) else ("" if open else "lock")
			if not mark.is_empty():
				var icon: TextureRect = UI.icon_rect(mark, 32, UI.MINT_DARK if mark == "check" else UI.DISABLED_TEXT)
				icon.name = "StateIcon"
				cards[-1].add_child(icon)
				icon.position = Vector2(cards[-1].custom_minimum_size.x - 56, (cards[-1].custom_minimum_size.y - 32.0) * 0.5)
	row.add_theme_constant_override("separation", 30)
	_select(clampi(selected, 0, cards.size() - 1) if world_id == 0 else 0)


func _add_card(id: Variant, heading: String, state: String, open: bool, dev: bool) -> void:
	var card: Button = Button.new()
	card.name = "Card%d" % cards.size()
	card.text = heading + "\n\n" + state if world_id == 0 else "%s     %s" % [heading, state] # Stage rows: one line.
	card.custom_minimum_size = Vector2(520, 78) if world_id != 0 else Vector2(500, 230)
	card.focus_mode = Control.FOCUS_NONE
	card.alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.add_theme_font_size_override("font_size", 24)
	card.set_meta("open", open)
	card.set_meta("dev", dev)
	var index: int = cards.size()
	card.pressed.connect(func() -> void:
		if selected == index:
			activate()
		else:
			_select(index))
	(row if world_id == 0 else list).add_child(card)
	cards.append(card)
	card_ids.append(id)


## World card (S10): flag (or lock) + name, a progress bar and "스테이지 n / m".
## The button text stays for the record but is drawn by these labels.
func _world_content(card: Button, heading: String, done: int, total: int) -> void:
	var open: bool = bool(card.get_meta("open"))
	for state: String in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color"]:
		card.add_theme_color_override(state, Color(0, 0, 0, 0))
	var box: VBoxContainer = VBoxContainer.new()
	box.name = "CardContent"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 14)
	card.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	box.offset_left = 40
	box.offset_top = 32
	box.offset_right = -40
	box.offset_bottom = -36
	var top: HBoxContainer = HBoxContainer.new()
	top.add_theme_constant_override("separation", 18)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(top)
	var muted: Color = UI.DISABLED_TEXT
	var icon_name: String = "gear" if done < 0 else ("flag" if open else "lock")
	top.add_child(UI.icon_rect(icon_name, 64, UI.NAVY if done < 0 else muted))
	var name_label: Label = Label.new()
	name_label.text = heading
	name_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	name_label.add_theme_font_size_override("font_size", 40)
	name_label.add_theme_color_override("font_color", UI.NAVY if open else muted)
	top.add_child(name_label)
	if done < 0:
		var dev_note: Label = Label.new()
		dev_note.text = "모든 장치 시험"
		dev_note.theme_type_variation = &"SubLabel"
		box.add_child(dev_note)
		return
	if total == 0:
		var soon: Label = Label.new()
		soon.text = "준비 중이에요"
		soon.add_theme_color_override("font_color", muted)
		box.add_child(soon)
		return
	var bar: ProgressBar = ProgressBar.new()
	bar.show_percentage = false
	bar.max_value = total
	bar.value = done
	bar.custom_minimum_size.y = 26
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_theme_stylebox_override("background", UI.flat(Color.WHITE, UI.NAVY, 3, 3, 13))
	bar.add_theme_stylebox_override("fill", UI.flat(UI.MINT, UI.NAVY, 3, 3, 13))
	box.add_child(bar)
	var info: HBoxContainer = HBoxContainer.new()
	info.add_theme_constant_override("separation", 10)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(info)
	var count: Label = Label.new()
	count.text = "스테이지 %d / %d" % [done, total]
	info.add_child(count)
	if done == total:
		info.add_child(UI.icon_rect("check", 24, UI.MINT_DARK))
		var all_done: Label = Label.new()
		all_done.text = "모두 클리어"
		all_done.add_theme_color_override("font_color", UI.TITLE)
		all_done.add_theme_font_size_override("font_size", 20)
		info.add_child(all_done)


func _select(index: int) -> void:
	if cards.is_empty():
		return
	selected = clampi(index, 0, cards.size() - 1)
	for i: int in range(cards.size()):
		var open: bool = bool(cards[i].get_meta("open"))
		var chosen: bool = i == selected
		var fill: Color = Color.WHITE if chosen else (UI.SURFACE if open else UI.DISABLED)
		if bool(cards[i].get_meta("dev")) and not chosen:
			fill = DEV_COLOR
		var edge: Color = UI.YELLOW if chosen else (UI.NAVY if open else UI.DISABLED_TEXT)
		var style: StyleBoxFlat = UI.flat(fill, edge, 5 if chosen else 3, (10 if chosen else 7) if open else 3, 13)
		style.content_margin_left = 22.0
		style.content_margin_right = 22.0
		var hover: StyleBoxFlat = style.duplicate() as StyleBoxFlat
		if not chosen and open:
			hover.bg_color = UI.SURFACE_2
		cards[i].add_theme_stylebox_override("normal", style)
		cards[i].add_theme_stylebox_override("hover", hover)
		cards[i].add_theme_stylebox_override("pressed", style)
		if cards[i].get_node_or_null("CardContent") == null:
			cards[i].add_theme_color_override("font_color", UI.NAVY if open else UI.DISABLED_TEXT)
			cards[i].add_theme_color_override("font_hover_color", UI.NAVY if open else UI.DISABLED_TEXT)
	var open_now: bool = bool(cards[selected].get_meta("open"))
	notice.text = ("Enter 또는 다시 클릭하면 시작해요." if world_id != 0 or card_ids[selected] is String else "Enter 또는 다시 클릭하면 스테이지를 골라요.") if open_now else ("이전 스테이지를 클리어하면 열려요." if world_id != 0 else "준비 중인 월드예요.")


func activate() -> void:
	if cards.is_empty() or not bool(cards[selected].get_meta("open")):
		return
	get_node("/root/GameAudio").play_sound(&"ui")
	var id: Variant = card_ids[selected]
	if world_id == 0 and id is int:
		world_id = int(id)
		PROGRESS.remember(world_id, "")
		_show_cards()
		return
	start_stage(String(id))


func start_stage(stage_id: String) -> void:
	PROGRESS.remember(0, stage_id)
	get_tree().change_scene_to_file(STAGE_SCENE_PATH)


func go_back() -> void:
	get_node("/root/GameAudio").play_sound(&"ui_back")
	if world_id != 0:
		# R5-1: back on the world card just left (the stage row index is not a world card).
		var came_from: int = world_id
		world_id = 0
		for index: int in range(RULES.WORLDS.size()):
			if int(RULES.WORLDS[index]["id"]) == came_from:
				selected = index
		_show_cards()
	else:
		get_tree().change_scene_to_file(HOME_SCENE_PATH)


func _unhandled_input(event: InputEvent) -> void:
	if event is not InputEventKey or not event.pressed or event.echo:
		return
	var key: InputEventKey = event as InputEventKey
	if key.keycode in [KEY_LEFT, KEY_RIGHT]:
		get_viewport().set_input_as_handled()
		var before: int = selected
		_select(selected + (1 if key.keycode == KEY_RIGHT else -1))
		if selected != before:
			get_node("/root/GameAudio").play_sound(&"ui_move")
	elif key.keycode in [KEY_UP, KEY_DOWN] and world_id != 0:
		# T1-B (user 2026-10-20): the stage list is a grid; ↑ ↓ move a row.
		get_viewport().set_input_as_handled()
		var target: int = selected + (list.columns if key.keycode == KEY_DOWN else -list.columns)
		if target >= 0 and target < cards.size():
			_select(target)
			get_node("/root/GameAudio").play_sound(&"ui_move")
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		activate()
	elif key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		go_back()
