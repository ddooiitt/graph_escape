extends "res://tests/stage_layout_validation.gd"

var audio: Node
var counts: Dictionary = {}
var render_audio: bool = false


func _run() -> void:
	audio = root.get_node("GameAudio")
	render_audio = "--render-audio" in OS.get_cmdline_user_args()
	audio.settings_path = "res://.godot/e-audio-settings.cfg"
	if "--restore-only" in OS.get_cmdline_user_args():
		audio.load_settings()
		var restored: bool = audio.settings == {"master": 42.0, "bgm": 0.0, "sfx": 37.0, "muted": true}
		print("AUDIO CROSS-PROCESS RESTORE: ", restored)
		quit(0 if restored else 1)
		return
	DirAccess.remove_absolute(ProjectSettings.globalize_path(audio.settings_path))
	audio.load_settings()
	audio.sound_played.connect(func(event: StringName) -> void: counts[event] = int(counts.get(event, 0)) + 1)
	_check(audio.settings == audio.DEFAULTS, "Missing cfg uses 80/50/80/unmuted")
	for bus_name: String in ["Master", "BGM", "SFX"]:
		_check(AudioServer.get_bus_index(bus_name) >= 0, "Bus exists: " + bus_name)
	_check(AudioServer.get_bus_send(AudioServer.get_bus_index("BGM")) == &"Master", "BGM routes to Master")
	_check(AudioServer.get_bus_send(AudioServer.get_bus_index("SFX")) == &"Master", "SFX routes to Master")
	await _settings_and_menu()
	await _states()
	# Existing physical Stage 10 witness produces all pickup/Apply/Jump/Clear events
	# (its integral item now plays its own "integral" sound, 2026-10-19).
	audio.set_muted(true)
	await _stage_ten(true)
	for event: StringName in [&"ui", &"jump", &"coin", &"item_pickup", &"integral", &"death", &"respawn", &"clear"]:
		_check(int(counts.get(event, 0)) > 0, "Real event observed: " + String(event))
	_check(int(counts.get(&"clear", 0)) == 1, "Physical Exit emits exactly one Clear")
	await process_frame
	var before: int = int(counts.get(&"coin", 0))
	_check(audio.play_sound(&"coin"), "First event accepted")
	_check(not audio.play_sound(&"coin") and int(counts.get(&"coin", 0)) == before + 1, "Same-frame duplicate suppressed")
	audio.stop_world_sounds()
	_check(not audio.pending_respawn, "Cleanup cancels queued Respawn")
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "master", "invalid")
	config.set_value("audio", "bgm", -50)
	config.set_value("audio", "sfx", 500)
	config.set_value("audio", "muted", "invalid")
	config.save(audio.settings_path)
	audio.load_settings()
	_check(audio.settings == {"master": 80.0, "bgm": 0.0, "sfx": 100.0, "muted": false}, "Malformed cfg falls back/clamps safely")
	audio.set_volume("master", 42.0)
	audio.set_volume("sfx", 37.0)
	audio.set_muted(true)
	print("AUDIO COUNTS: ", counts)
	if failures.is_empty():
		print("AUDIO VALIDATION PASSED: buses/settings/modal/input/scene/state and physical Stage 10 events")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _settings_and_menu() -> void:
	root.size = Vector2i(1280, 720)
	var home: Control = (load("res://scenes/home.tscn") as PackedScene).instantiate() as Control
	root.add_child(home)
	current_scene = home
	await process_frame
	await process_frame
	_check(audio.current_music == &"menu" and audio.music_player.playing, "Home menu BGM")
	var stream: AudioStream = audio.music_player.stream
	_check((stream as AudioStreamOggVorbis).loop, "Menu loops")
	var button: Button = home.get("settings_button") as Button
	button.grab_focus()
	await _gui_key(KEY_ENTER)
	var settings_panel: Control = home.get("audio_settings") as Control
	# Category window (S1 2026-10-17): it opens on a category tab; 음향 holds the volumes.
	_check(settings_panel.visible and (settings_panel.category_buttons[settings_panel.category] as Button).has_focus(), "Home keyboard opens Settings with its category tab focused")
	await _open_audio_page(settings_panel)
	await _gui_key(KEY_RIGHT)
	_check(float(audio.settings["master"]) == 81.0, "Keyboard Slider immediate value")
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(0), 0.81), "Immediate Master bus gain")
	var sfx: HSlider = settings_panel.sliders["sfx"] as HSlider
	await _gui_click(sfx.get_global_rect().get_center())
	_check(sfx.has_focus() and float(audio.settings["sfx"]) != 80.0, "Mouse Slider changes live gain and focus")
	audio.set_volume("bgm", 0.0)
	_check(AudioServer.is_bus_mute(AudioServer.get_bus_index("BGM")), "Zero mutes own Bus")
	audio.set_volume("bgm", 100.0)
	_check(is_equal_approx(AudioServer.get_bus_volume_linear(AudioServer.get_bus_index("BGM")), 1.0), "100 is unity gain")
	await _gui_click((settings_panel.mute_button as Button).get_global_rect().get_center())
	_check(bool(audio.settings["muted"]) and AudioServer.is_bus_mute(0), "MUTE immediately applies")
	audio.set_volume("master", 42.0)
	_check(AudioServer.is_bus_mute(0), "Slider under mute preserves mute")
	if render_audio:
		await _capture_audio("e-settings-home")
	_check(home.get_global_rect().encloses((settings_panel.panel as Control).get_global_rect()), "1280 Settings fits viewport")
	await _gui_key(KEY_ESCAPE)
	_check(not settings_panel.visible and button.has_focus(), "ESC restores Settings button focus")
	_check(not (home.get("quit_overlay") as Control).visible, "Settings ESC does not open quit dialog")
	var persisted: Dictionary = audio.settings.duplicate()
	audio.settings = audio.DEFAULTS.duplicate()
	audio.load_settings()
	_check(audio.settings == persisted, "Cfg reload restores all volumes and mute")
	var config: ConfigFile = ConfigFile.new()
	_check(config.load(audio.settings_path) == OK and not config.has_section("progress"), "Audio cfg has no Progress section")
	audio.set_muted(false)
	_check(not AudioServer.is_bus_mute(0) and float(audio.settings["master"]) == 42.0, "Unmute preserves adjusted gain")
	# Return to defaults without changing a real user's cfg.
	for key: String in ["master", "bgm", "sfx"]:
		audio.set_volume(key, float(audio.DEFAULTS[key]))
	audio.save_settings()
	(home.get("start_button") as Button).grab_focus()
	await _gui_key(KEY_ENTER)
	await process_frame
	await _gui_key(KEY_ENTER) # 싱글플레이 → 퍼즐 모드 (B1 mode window).
	await process_frame
	_check(current_scene.scene_file_path == "res://scenes/stage_select.tscn" and audio.music_player.stream == stream, "Home to Select keeps same BGM stream")
	var music_position: float = audio.music_player.get_playback_position()
	audio.request_music(&"menu")
	_check(audio.music_player.get_playback_position() >= music_position, "Same BGM request does not restart")
	await _gui_key(KEY_ESCAPE)
	await process_frame
	_check(current_scene.scene_file_path == "res://scenes/home.tscn" and audio.music_player.stream == stream, "Select to Home keeps BGM")
	var scene: Node = current_scene
	current_scene = null
	root.remove_child(scene)
	scene.free()


func _states() -> void:
	await _open(1, ["0"])
	_check(audio.current_music == &"gameplay" and audio.music_player.playing, "Gameplay switches to one playing BGM")
	var stream: AudioStream = audio.music_player.stream
	await _jump()
	editor.call("_toggle_pause")
	await process_frame
	_check(paused and audio.music_player.playing, "Pause keeps BGM playing")
	_check(not audio.play_sound(&"coin"), "World SFX rejected during Pause")
	var settings_button: Button = editor.get("pause_audio_button") as Button
	await _gui_click(settings_button.get_global_rect().get_center())
	var settings_panel: Control = editor.get("audio_settings") as Control
	_check(paused and settings_panel.visible, "Pause opens same Settings")
	await _open_audio_page(settings_panel)
	await _gui_key(KEY_DOWN)
	_check((settings_panel.sliders["bgm"] as HSlider).has_focus(), "Settings vertical keyboard focus")
	await _gui_key(KEY_TAB)
	_check((settings_panel.sliders["sfx"] as HSlider).has_focus(), "Settings Tab focus")
	if render_audio:
		await _capture_audio("e-settings-pause")
	await _gui_key(KEY_ESCAPE)
	_check(paused and not settings_panel.visible and (editor.get("pause_overlay") as Control).visible and settings_button.has_focus(), "Settings BACK keeps Pause, focus back on its button (Pause takes ↑ ↓ Enter since 2026-10-18)")
	await _gui_key(KEY_ESCAPE)
	_check(not paused, "Pause ESC resumes after Settings closed")
	await _ticks(3)
	player.call("die")
	await _ticks(5)
	_check(bool(editor.call("is_play_active")) and audio.music_player.stream == stream, "Death preserves PLAY/BGM")
	# Audio completion uses the output clock; allow the actual short Death tail.
	var deadline: int = Time.get_ticks_msec() + 2000
	while int(counts.get(&"respawn", 0)) == 0 and Time.get_ticks_msec() < deadline:
		await process_frame
	_check(int(counts.get(&"death", 0)) == 1 and int(counts.get(&"respawn", 0)) == 1, "Death then one Respawn completion")
	Input.action_press("restart")
	await _ticks(3)
	Input.action_release("restart")
	_check(not bool(editor.get("game_started")) and not audio.pending_respawn and audio.music_player.stream == stream, "Real R returns EDIT, cancels tail, keeps BGM")
	root.remove_child(main)
	main.free()
	await process_frame


## Keys only: ↓ to the 음향 tab, Enter shows it, → into the MASTER slider.
func _open_audio_page(settings_panel: Control) -> void:
	(settings_panel.category_buttons["keys"] as Button).grab_focus()
	await _gui_key(KEY_DOWN)
	_check((settings_panel.category_buttons["audio"] as Button).has_focus(), "↓ reaches the 음향 tab")
	await _gui_key(KEY_ENTER)
	_check((settings_panel.pages["audio"] as Control).visible and not (settings_panel.pages["keys"] as Control).visible, "음향 category shows the volume page")
	# UI list 19 (R3-1): → on a category tab goes into its page's first control.
	(settings_panel.category_buttons["screen"] as Button).grab_focus()
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_RIGHT)
	_check((settings_panel.shake_button as Control).has_focus() and (settings_panel.window_buttons as Dictionary).size() == 4, "화면 page: → from the tab reaches its first control; four window size buttons")
	(settings_panel.category_buttons["audio"] as Button).grab_focus()
	await _gui_key(KEY_ENTER)
	await _gui_key(KEY_RIGHT)
	_check((settings_panel.sliders["master"] as HSlider).has_focus(), "→ from the 음향 tab reaches the MASTER slider")
	(settings_panel.category_buttons["audio"] as Button).grab_focus()
	var tabs: int = 0
	while tabs < 3 and not (settings_panel.sliders["master"] as HSlider).has_focus():
		await _gui_key(KEY_TAB) # "Tab 다음 칸" in the window's key hints.
		tabs += 1
	_check((settings_panel.sliders["master"] as HSlider).has_focus(), "Tab from the tab reaches the MASTER slider (%d presses)" % tabs)
	print("AUDIO: Tab presses from the 음향 tab to MASTER: ", tabs)
	if not (settings_panel.sliders["master"] as HSlider).has_focus():
		(settings_panel.sliders["master"] as HSlider).grab_focus() # Keep the volume checks meaningful.
	await process_frame


func _gui_key(code: Key) -> void:
	var press: InputEventKey = InputEventKey.new()
	press.keycode = code
	press.physical_keycode = code
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	press.pressed = false
	root.push_input(press, true)
	await process_frame


func _gui_click(position: Vector2) -> void:
	var motion: InputEventMouseMotion = InputEventMouseMotion.new()
	motion.position = position
	root.push_input(motion, true)
	var press: InputEventMouseButton = InputEventMouseButton.new()
	press.position = position
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	root.push_input(press, true)
	await process_frame
	press.pressed = false
	root.push_input(press, true)
	await process_frame


func _capture_audio(filename: String) -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("res://.godot/" + filename + ".png")


func _finish(label: String, total: int) -> void:
	await _ticks(65)
	_check(int(editor.get("attempt_serial")) == start_serial, label + " has no death/reset")
	_check(int(player.get("coin_count")) == total and bool(editor.get("stage_cleared")), "Physical full Coin + Exit Clear")
	_check(int((editor.get("last_score") as Dictionary).get("total", -1)) == 100, "Physical Clear score unchanged")
	_check(bool(audio.settings["muted"]) and (editor.get("clear_details") as Label).text.contains("4 / 4"), "Muted gameplay retains visible Clear/Coin feedback")
	var stream: AudioStream = audio.music_player.stream
	var respawns: int = int(counts.get(&"respawn", 0))
	(editor.get("clear_retry_button") as Button).pressed.emit()
	await _ticks(4)
	_check(not bool(editor.get("game_started")) and not bool(editor.get("stage_cleared")) and int(player.get("coin_count")) == 0, "Clear Retry restores EDIT/attempt")
	_check(audio.music_player.stream == stream and int(counts.get(&"respawn", 0)) == respawns, "Retry keeps BGM and has no Respawn SFX")
	root.remove_child(main)
	main.free()
	await process_frame
