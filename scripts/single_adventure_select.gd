extends Control
## Single Adventure select (SA0, 2026-10-13): world cards, then that world's
## stage cards. Developer mode (switch at the bottom) opens every stage and
## shows the hidden "개발자 스테이지" card. ← → choose, Enter start, ESC back
## (stages → worlds → Home); cards also work with the mouse.

const RULES: GDScript = preload("res://scripts/single_adventure_rules.gd")
const PROGRESS: GDScript = preload("res://scripts/single_adventure_progress.gd")
const WARM_THEME: Theme = preload("res://themes/coop_ui_theme.tres")
const HOME_SCENE_PATH: String = "res://scenes/home.tscn"
const STAGE_SCENE_PATH: String = "res://scenes/single_adventure_stage.tscn"
const NAVY: Color = Color("21384f")
const CORAL: Color = Color("e2725b")
const DEV_COLOR: Color = Color("e6dcf7")

var title: Label
var subtitle: Label
var row: HBoxContainer
var notice: Label
var dev_switch: CheckButton
var cards: Array[Button] = []
var card_ids: Array = [] # World ids (int) or stage ids (String) of the cards shown.
var selected: int = 0
var world_id: int = 0 # 0 = the world cards are shown.


func _ready() -> void:
	theme = WARM_THEME
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	get_node("/root/GameAudio").request_music(&"menu")
	var background: ColorRect = ColorRect.new()
	background.color = Color("fff3df")
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(background)
	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel: PanelContainer = PanelContainer.new()
	panel.custom_minimum_size = Vector2(1040, 0)
	center.add_child(panel)
	var margin: MarginContainer = MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 22)
	panel.add_child(margin)
	var box: VBoxContainer = VBoxContainer.new()
	box.add_theme_constant_override("separation", 16)
	margin.add_child(box)
	title = Label.new()
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 30)
	box.add_child(title)
	subtitle = Label.new()
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	box.add_child(subtitle)
	row = HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	row.custom_minimum_size.y = 190
	box.add_child(row)
	notice = Label.new()
	notice.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	notice.add_theme_font_size_override("font_size", 17)
	box.add_child(notice)
	var actions: HBoxContainer = HBoxContainer.new()
	actions.add_theme_constant_override("separation", 12)
	box.add_child(actions)
	var back: Button = Button.new()
	back.text = "뒤로"
	back.custom_minimum_size = Vector2(140, 48)
	back.focus_mode = Control.FOCUS_NONE
	back.pressed.connect(go_back)
	actions.add_child(back)
	dev_switch = CheckButton.new()
	dev_switch.name = "DevSwitch"
	dev_switch.text = "개발자 모드"
	dev_switch.focus_mode = Control.FOCUS_NONE
	dev_switch.button_pressed = PROGRESS.dev_mode
	dev_switch.toggled.connect(func(on: bool) -> void:
		PROGRESS.set_dev_mode(on)
		_show_cards())
	actions.add_child(dev_switch)
	var keys: Label = Label.new()
	keys.text = "← → 고르기  ·  Enter 시작  ·  ESC 뒤로"
	keys.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	keys.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	keys.add_theme_font_size_override("font_size", 15)
	keys.add_theme_color_override("font_color", Color(0.13, 0.22, 0.31, 0.7))
	actions.add_child(keys)
	# Back from a stage: open on its world and card.
	if not PROGRESS.last_stage.is_empty() and PROGRESS.last_stage != RULES.DEV_STAGE:
		world_id = PROGRESS.last_world
	_show_cards()
	if world_id != 0:
		_select(maxi(0, card_ids.find(PROGRESS.last_stage)))


func _show_cards() -> void:
	for card: Button in cards:
		row.remove_child(card)
		card.queue_free()
	cards.clear()
	card_ids.clear()
	var cleared: PackedStringArray = PROGRESS.cleared_stages()
	if world_id == 0:
		title.text = "싱글 모험"
		subtitle.text = "월드를 고르세요"
		for world: Dictionary in RULES.WORLDS:
			var stages: Array = world["stages"]
			var done: int = 0
			for stage: String in stages:
				done += 1 if cleared.has(stage) else 0
			_add_card(int(world["id"]), String(world["title"]), "스테이지 %d / %d 클리어" % [done, stages.size()] if not stages.is_empty() else "준비 중", not stages.is_empty(), false)
		if PROGRESS.dev_mode:
			_add_card(RULES.DEV_STAGE, RULES.stage_title(RULES.DEV_STAGE), "모든 장치 시험", true, true)
	else:
		title.text = "월드 %d" % world_id
		subtitle.text = "스테이지를 고르세요 · 클리어하면 다음 스테이지가 열립니다"
		for stage: String in RULES.world_stages(world_id):
			var open: bool = RULES.is_open(stage, cleared, PROGRESS.dev_mode)
			_add_card(stage, RULES.stage_title(stage), "클리어" if cleared.has(stage) else ("열림" if open else "잠김"), open, false)
	if cards.size() > 4: # Six stages of a world fit in one row (SA6).
		row.add_theme_constant_override("separation", 10)
		for card: Button in cards:
			card.custom_minimum_size = Vector2(158, 170)
			card.add_theme_font_size_override("font_size", 19)
	else:
		row.add_theme_constant_override("separation", 18)
	_select(clampi(selected, 0, cards.size() - 1) if world_id == 0 else 0)


func _add_card(id: Variant, heading: String, state: String, open: bool, dev: bool) -> void:
	var card: Button = Button.new()
	card.name = "Card%d" % cards.size()
	card.text = heading + "\n\n" + state
	card.custom_minimum_size = Vector2(240, 170)
	card.focus_mode = Control.FOCUS_NONE
	card.add_theme_font_size_override("font_size", 24)
	card.set_meta("open", open)
	card.set_meta("dev", dev)
	var index: int = cards.size()
	card.pressed.connect(func() -> void:
		if selected == index:
			activate()
		else:
			_select(index))
	row.add_child(card)
	cards.append(card)
	card_ids.append(id)


func _select(index: int) -> void:
	if cards.is_empty():
		return
	selected = clampi(index, 0, cards.size() - 1)
	for i: int in range(cards.size()):
		var style: StyleBoxFlat = StyleBoxFlat.new()
		var open: bool = bool(cards[i].get_meta("open"))
		style.bg_color = DEV_COLOR if bool(cards[i].get_meta("dev")) else (Color("f8ead5") if open else Color("ece3d3"))
		style.border_color = CORAL if i == selected else NAVY
		style.set_border_width_all(4 if i == selected else 2)
		style.set_corner_radius_all(12)
		for state: String in ["normal", "hover", "pressed"]:
			cards[i].add_theme_stylebox_override(state, style)
		cards[i].add_theme_color_override("font_color", NAVY if open else Color(0.13, 0.22, 0.31, 0.5))
		cards[i].add_theme_color_override("font_hover_color", NAVY)
	var open_now: bool = bool(cards[selected].get_meta("open"))
	notice.text = ("Enter 또는 다시 클릭하면 시작합니다." if world_id != 0 or card_ids[selected] is String else "Enter 또는 다시 클릭하면 스테이지를 고릅니다.") if open_now else ("이전 스테이지를 클리어하면 열립니다." if world_id != 0 else "준비 중인 월드입니다.")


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
	get_node("/root/GameAudio").play_sound(&"ui")
	if world_id != 0:
		world_id = 0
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
			get_node("/root/GameAudio").play_sound(&"ui")
	elif key.keycode in [KEY_ENTER, KEY_KP_ENTER]:
		get_viewport().set_input_as_handled()
		activate()
	elif key.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		go_back()
