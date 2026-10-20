extends SceneTree
## T2-D2: a body that "jumps" every tick (wedged against a clone with the key
## held) plays the jump sound once, a replay never.

const COOP_PLAYER: PackedScene = preload("res://scenes/coop_player.tscn")

var failures: Array[String] = []


func _init() -> void:
	_run.call_deferred()


func _check(value: bool, message: String) -> void:
	if not value:
		failures.append(message)


func _run() -> void:
	await process_frame
	var body: CharacterBody2D = COOP_PLAYER.instantiate()
	root.add_child(body)
	body.call("_play_jump_sound")
	_check(int(body.get("_jump_sounds")) == 1, "The first jump plays its sound")
	for tick: int in range(30): # Held while wedged: a jump every tick for half a second.
		await physics_frame
		body.call("_play_jump_sound")
	_check(int(body.get("_jump_sounds")) == 1, "Jumps on back-to-back ticks stay silent (%d sounds)" % int(body.get("_jump_sounds")))
	for tick: int in range(4): # Stuck re-jumps a few ticks apart stay silent too.
		await physics_frame
	body.call("_play_jump_sound")
	_check(int(body.get("_jump_sounds")) == 1, "A re-jump 4 ticks later is still the same stuck hold")
	for tick: int in range(int(body.get("JUMP_SOUND_REPEAT_TICKS")) + 2):
		await physics_frame
	body.set("_replaying", true)
	body.call("_play_jump_sound")
	_check(int(body.get("_jump_sounds")) == 1, "A replayed jump is never heard")
	body.set("_replaying", false)
	body.call("_play_jump_sound")
	_check(int(body.get("_jump_sounds")) == 2, "A new jump after a pause is heard again")
	body.queue_free()
	if failures.is_empty():
		print("JUMP SOUND VALIDATION PASSED")
		quit(0)
	else:
		for failure: String in failures:
			push_error(failure)
		quit(1)
