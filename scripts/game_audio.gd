extends Node

signal sound_played(event: StringName)
signal music_changed(track: StringName)

const DEFAULTS: Dictionary = {"master": 80.0, "bgm": 50.0, "sfx": 80.0, "muted": false}
const MUSIC: Dictionary = {
	&"menu": "res://assets/audio/bgm/menu_loop.ogg",
	&"gameplay": "res://assets/audio/bgm/gameplay_loop.ogg",
	&"tutorial": "res://assets/audio/bgm/tutorial_loop.ogg",
	&"coop_puzzle": "res://assets/audio/bgm/coop_puzzle_loop.ogg",
	&"adventure_w1": "res://assets/audio/bgm/adventure_w1_loop.ogg",
	&"adventure_w2": "res://assets/audio/bgm/adventure_w2_loop.ogg",
	&"adventure_w3": "res://assets/audio/bgm/adventure_w3_loop.ogg",
	&"boss": "res://assets/audio/bgm/boss_loop.ogg",
}
const GEN: String = "res://assets/audio/sfx/gen/" # Made by tools/audio/generate_sfx.py.
const SOUNDS: Dictionary = {
	&"ui": ["res://assets/ui/kenney_ui/Sounds/click-a.ogg", -10.0],
	&"jump": ["res://assets/audio/sfx/jump.ogg", -8.0],
	&"coin": ["res://assets/audio/sfx/coin_pickup.ogg", -10.0],
	&"item_pickup": ["res://assets/ui/kenney_ui/Sounds/tap-b.ogg", -10.0],
	&"item_apply": ["res://assets/ui/kenney_ui/Sounds/switch-a.ogg", -8.0],
	&"death": ["res://assets/audio/sfx/death.ogg", -6.0],
	&"respawn": ["res://assets/audio/sfx/respawn.ogg", -10.0],
	&"clear": ["res://assets/audio/sfx/clear.ogg", -6.0],
	&"ui_move": [GEN + "ui_move.wav", -20.0],
	&"ui_back": [GEN + "ui_back.wav", -16.0],
	&"lever": [GEN + "lever.wav", -14.0],
	&"plate_press": [GEN + "plate_press.wav", -12.0],
	&"plate_release": [GEN + "plate_release.wav", -15.0],
	&"door_open": [GEN + "door_open.wav", -14.0],
	&"door_close": [GEN + "door_close.wav", -14.0],
	&"launcher": [GEN + "launcher.wav", -16.0],
	&"warning": [GEN + "warning.wav", -16.0],
	&"bomb": [GEN + "bomb.wav", -9.0],
	&"shield_block": [GEN + "shield_block.wav", -12.0],
	&"teleport": [GEN + "teleport.wav", -14.0],
	&"clone_spawn": [GEN + "clone_spawn.wav", -14.0],
	&"clone_pop": [GEN + "clone_pop.wav", -15.0],
	&"flag": [GEN + "flag.wav", -13.0],
	&"zone": [GEN + "zone.wav", -14.0],
	&"boss_hit": [GEN + "boss_hit.wav", -11.0],
	&"boss_defeat": [GEN + "boss_defeat.wav", -9.0],
	&"gravity": [GEN + "gravity.wav", -13.0],
	&"derivative": [GEN + "derivative.wav", -14.0],
	&"integral": [GEN + "integral.wav", -13.0],
	&"mate_death": [GEN + "mate_death.wav", -14.0],
	&"ready": [GEN + "ready.wav", -14.0],
	&"edit_open": [GEN + "edit_open.wav", -14.0],
	&"edit_confirm": [GEN + "edit_confirm.wav", -14.0],
	&"cannon": [GEN + "cannon.wav", -10.0],
	&"laser": [GEN + "laser.wav", -15.0],
	&"power_on": [GEN + "power_on.wav", -13.0],
	&"power_off": [GEN + "power_off.wav", -13.0],
	&"repair": [GEN + "repair.wav", -14.0],
	&"hurt": [GEN + "hurt.wav", -12.0],
	&"join": [GEN + "join.wav", -13.0],
	&"leave": [GEN + "leave.wav", -13.0],
}
## Menu sounds: allowed while paused and never cut by stop_world_sounds().
const MENU_SOUNDS: Array[StringName] = [&"ui", &"ui_move", &"ui_back"]
## Item results are confirmed inside paused item windows (single puzzle).
const PAUSED_ITEM_SOUNDS: Array[StringName] = [&"item_apply", &"derivative", &"integral", &"gravity"]

var settings: Dictionary = DEFAULTS.duplicate()
var settings_path: String = "user://audio_settings.cfg"
var current_music: StringName = &""
var music_player: AudioStreamPlayer
var sound_players: Dictionary = {}
var last_frames: Dictionary = {}
var save_timer: Timer
var dirty: bool = false
var pending_respawn: bool = false
var music_streams: Dictionary = {} # Loaded tracks, kept so a zone entry never reads the disk.
var log_events: bool = false # --audio-log: tests read which sounds were really requested.
var _nav_frame: int = -10 # Frame of the last arrow/Tab press (focus moves by key only).


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Tests opt into a separate cfg; ordinary launches never touch Progress.
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--audio-settings="):
			settings_path = argument.trim_prefix("--audio-settings=")
		log_events = log_events or argument == "--audio-log"
	load_settings()
	# Tracks load on a worker thread at launch: entering a Stage would otherwise
	# stall a frame (multiplayer bodies move several ticks after it).
	for track: StringName in MUSIC:
		ResourceLoader.load_threaded_request(String(MUSIC[track]))
	music_player = AudioStreamPlayer.new()
	music_player.bus = &"BGM"
	music_player.volume_db = -12.0
	add_child(music_player)
	for event: StringName in SOUNDS:
		var player: AudioStreamPlayer = AudioStreamPlayer.new()
		player.stream = load(String(SOUNDS[event][0])) as AudioStream
		player.bus = &"SFX"
		player.volume_db = float(SOUNDS[event][1])
		player.max_polyphony = 1
		add_child(player)
		sound_players[event] = player
	(sound_players[&"death"] as AudioStreamPlayer).finished.connect(_death_finished)
	get_viewport().gui_focus_changed.connect(_focus_changed)
	save_timer = Timer.new()
	save_timer.one_shot = true
	save_timer.wait_time = 0.25
	save_timer.timeout.connect(save_settings)
	add_child(save_timer)


func request_music(track: StringName) -> void:
	if not MUSIC.has(track) or (current_music == track and music_player.playing):
		return
	stop_world_sounds()
	music_player.stop()
	var stream: AudioStreamOggVorbis = _music_stream(track)
	stream.loop = true
	music_player.stream = stream
	current_music = track
	music_player.play()
	if log_events:
		print("AUDIO MUSIC: ", track)
	music_changed.emit(track)


func _music_stream(track: StringName) -> AudioStreamOggVorbis:
	if not music_streams.has(track):
		var path: String = String(MUSIC[track])
		var threaded: bool = ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		music_streams[track] = ResourceLoader.load_threaded_get(path) if threaded else load(path)
	return music_streams[track] as AudioStreamOggVorbis


## Adventure track for a world (1~3); boss zones share one battle track.
func adventure_track(world: int, boss: bool) -> StringName:
	if boss:
		return &"boss"
	return StringName("adventure_w%d" % clampi(world, 1, 3))


func play_sound(event: StringName) -> bool:
	if not sound_players.has(event):
		return false
	if get_tree().paused and event not in MENU_SOUNDS and event not in PAUSED_ITEM_SOUNDS:
		return false
	var frame: int = Engine.get_process_frames()
	if int(last_frames.get(event, -1)) == frame:
		return false
	last_frames[event] = frame
	if event in [&"death", &"clear"]:
		stop_world_sounds()
	if event == &"respawn" and (sound_players[&"death"] as AudioStreamPlayer).playing:
		pending_respawn = true
		return true
	var player: AudioStreamPlayer = sound_players[event] as AudioStreamPlayer
	player.stop()
	player.play()
	if log_events:
		print("AUDIO EVENT: ", event)
	sound_played.emit(event)
	return true


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed:
		for action: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
			if event.is_action(action):
				_nav_frame = Engine.get_process_frames()
				return


## A key moved the focus: one soft tick. Focus set by code (a menu opening) stays quiet.
func _focus_changed(control: Control) -> void:
	if Engine.get_process_frames() - _nav_frame <= 1 and (control is BaseButton or control is Range):
		play_sound(&"ui_move")


func _death_finished() -> void:
	if pending_respawn:
		pending_respawn = false
		play_sound(&"respawn")


func stop_world_sounds() -> void:
	pending_respawn = false
	for event: StringName in sound_players:
		if event not in MENU_SOUNDS:
			(sound_players[event] as AudioStreamPlayer).stop()


func load_settings() -> void:
	settings = DEFAULTS.duplicate()
	var config: ConfigFile = ConfigFile.new()
	if config.load(settings_path) == OK:
		for key: String in ["master", "bgm", "sfx"]:
			var value: Variant = config.get_value("audio", key, DEFAULTS[key])
			if (value is float or value is int) and is_finite(float(value)):
				settings[key] = clampf(float(value), 0.0, 100.0)
		var mute_value: Variant = config.get_value("audio", "muted", false)
		if mute_value is bool:
			settings["muted"] = mute_value
	apply_settings()


func apply_settings() -> void:
	for key: String in ["master", "bgm", "sfx"]:
		var bus: int = AudioServer.get_bus_index("Master" if key == "master" else key.to_upper())
		if bus < 0:
			continue
		var value: float = float(settings[key])
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(value / 100.0, 0.0001)))
		AudioServer.set_bus_mute(bus, value <= 0.0 or (key == "master" and bool(settings["muted"])))


func set_volume(key: String, value: float) -> void:
	if key not in ["master", "bgm", "sfx"] or not is_finite(value):
		return
	settings[key] = clampf(value, 0.0, 100.0)
	apply_settings()
	dirty = true
	save_timer.start()


func set_muted(value: bool) -> void:
	settings["muted"] = value
	apply_settings()
	dirty = true
	save_settings()


func save_settings() -> void:
	if not dirty:
		return
	var config: ConfigFile = ConfigFile.new()
	config.set_value("audio", "schema_version", 1)
	for key: String in settings:
		config.set_value("audio", key, settings[key])
	var error: Error = config.save(settings_path)
	if error == OK:
		dirty = false
	else:
		push_warning("Audio settings could not be saved: " + error_string(error))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		save_settings()


func _exit_tree() -> void:
	save_settings()
