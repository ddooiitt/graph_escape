extends Node

signal sound_played(event: StringName)
signal music_changed(track: StringName)

const DEFAULTS: Dictionary = {"master": 80.0, "bgm": 50.0, "sfx": 80.0, "muted": false}
const MUSIC: Dictionary = {
	&"menu": "res://assets/audio/bgm/menu_loop.ogg",
	&"gameplay": "res://assets/audio/bgm/gameplay_loop.ogg",
}
const SOUNDS: Dictionary = {
	&"ui": ["res://assets/ui/kenney_ui/Sounds/click-a.ogg", -10.0],
	&"jump": ["res://assets/audio/sfx/jump.ogg", -8.0],
	&"coin": ["res://assets/audio/sfx/coin_pickup.ogg", -10.0],
	&"item_pickup": ["res://assets/ui/kenney_ui/Sounds/tap-b.ogg", -10.0],
	&"item_apply": ["res://assets/ui/kenney_ui/Sounds/switch-a.ogg", -8.0],
	&"death": ["res://assets/audio/sfx/death.ogg", -6.0],
	&"respawn": ["res://assets/audio/sfx/respawn.ogg", -10.0],
	&"clear": ["res://assets/audio/sfx/clear.ogg", -6.0],
}

var settings: Dictionary = DEFAULTS.duplicate()
var settings_path: String = "user://audio_settings.cfg"
var current_music: StringName = &""
var music_player: AudioStreamPlayer
var sound_players: Dictionary = {}
var last_frames: Dictionary = {}
var save_timer: Timer
var dirty: bool = false
var pending_respawn: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Tests opt into a separate cfg; ordinary launches never touch Progress.
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--audio-settings="):
			settings_path = argument.trim_prefix("--audio-settings=")
	load_settings()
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
	var stream: AudioStreamOggVorbis = load(String(MUSIC[track])) as AudioStreamOggVorbis
	stream.loop = true
	music_player.stream = stream
	current_music = track
	music_player.play()
	music_changed.emit(track)


func play_sound(event: StringName) -> bool:
	if not sound_players.has(event):
		return false
	if get_tree().paused and event not in [&"ui", &"item_apply"]:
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
	sound_played.emit(event)
	return true


func _death_finished() -> void:
	if pending_respawn:
		pending_respawn = false
		play_sound(&"respawn")


func stop_world_sounds() -> void:
	pending_respawn = false
	for event: StringName in sound_players:
		if event != &"ui":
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
