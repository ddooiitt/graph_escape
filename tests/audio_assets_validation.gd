extends SceneTree
## Audio assets (2026-10-19): every GameAudio sound and track loads, has length,
## and every adventure world/boss maps to a real track. Run headless.

var failures: Array[String] = []


func _init() -> void:
	await process_frame
	var audio: Node = root.get_node("GameAudio")
	for event: StringName in audio.SOUNDS:
		var stream: AudioStream = load(String(audio.SOUNDS[event][0])) as AudioStream
		_check(stream != null and stream.get_length() > 0.0, "Sound loads: " + String(event))
		_check(audio.sound_players.has(event), "Sound player exists: " + String(event))
	for track: StringName in audio.MUSIC:
		var music: AudioStreamOggVorbis = load(String(audio.MUSIC[track])) as AudioStreamOggVorbis
		_check(music != null and music.get_length() > 10.0, "Track loads: " + String(track))
	for world: int in [1, 2, 3]:
		_check(audio.MUSIC.has(audio.adventure_track(world, false)), "World track: %d" % world)
	_check(audio.adventure_track(2, true) == &"boss", "Boss zones use the boss track")
	for track: StringName in [&"tutorial", &"coop_puzzle", &"boss"]:
		audio.request_music(track)
		_check(audio.current_music == track and (audio.music_player.stream as AudioStreamOggVorbis).loop, "Track plays looped: " + String(track))
	_check(audio.play_sound(&"lever"), "A new sound is accepted")
	paused = true
	_check(audio.play_sound(&"ui_back") and not audio.play_sound(&"bomb"), "Paused: menu sounds only")
	paused = false
	if failures.is_empty():
		print("AUDIO ASSETS VALIDATION PASSED: %d sounds, %d tracks" % [audio.SOUNDS.size(), audio.MUSIC.size()])
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)


func _check(ok: bool, label: String) -> void:
	if not ok:
		failures.append(label)
