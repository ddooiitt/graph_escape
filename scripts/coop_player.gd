extends "res://scripts/player.gd"

const PALETTE: GDScript = preload("res://scripts/coop_palette.gd")
const PIXEL_BODY: GDScript = preload("res://scripts/pixel_body.gd") # UI-7.
# Body is 30px wide; at 250px/s, 30px is ~120ms of travel. Corrections up
# to one body width use a short visual offset; larger errors snap immediately.
const LARGE_CORRECTION_PX: float = 30.0
const VISUAL_SETTLE_SECONDS: float = 0.10
const REMOTE_DELAY_TICKS: float = 6.0 # 100ms / two 20Hz snapshot intervals.
const REMOTE_STALL_TICKS: float = 15.0 # Further behind than this (250ms) jumps.
const MAX_REMOTE_SNAPSHOTS: int = 8

var slot: int = 0
var authoritative: bool = false
var predicted: bool = false
var stage_active: bool = true
var respawn_generation: int = 0
var snapshot_grounded: bool = false
var correction_offset: Vector2 = Vector2.ZERO
var correction_rotation: float = 0.0
var simulation_rotation: float = 0.0
var last_host_tick: int = 0
var last_reconcile: Dictionary = {}
var remote_interp_from_tick: int = 0
var remote_interp_to_tick: int = 0
var _pending_snapshot: Dictionary = {}
var _remote_buffer: Array[Dictionary] = []
var _render_tick: float = -1.0
var _label: Label
# Presentation-only name tag offset chosen by the Stage when two tags overlap.
var label_nudge: Vector2 = Vector2.ZERO
var _restored_contact: bool = false
var _replaying: bool = false
# Physics frame from which a reset body takes part in collision queries again.
var _collision_resume_frame: int = -1
# Adventure (B3): players collide with each other (mask adds layer 2) and the
# Client keeps the remote body as a solid obstacle at its latest Host position.
# Defaults keep the legacy Co-op behaviour (no player-player collision).
var player_mask: int = 1
var remote_solid: bool = false
# Adventure: the other player. While it rests on this body's head, this body's
# own step ignores it so the lower player can walk out (decided per step, so
# Host steps and Client replay steps use the same rule).
var stack_partner: CharacterBody2D = null
# The partner on this head is the frozen editor: this body cannot jump into it
# (it may still walk out from under it). Set by the Stage before each step.
var partner_frozen: bool = false
# Presentation only: while riding the remote partner on the Client, follow its
# interpolated visual so the pair is drawn together.
var ride_offset: Vector2 = Vector2.ZERO
# Presentation only: the zone-entry slide out of the wall (B4).
var entry_offset: Vector2 = Vector2.ZERO
# Adventure (B4, user decision 2026-10-08): while walking, a terrain/Graph
# ledge up to this height (px) is climbed instead of blocking. 0 = off
# (puzzle mode and legacy Co-op). Runs inside simulate(), so Host steps and
# Client replay use the same rule. Assumes downward gravity (Stage 1).
var step_height: float = 0.0
# Adventure: this body is editing. It hangs where it is, without gravity, as a
# solid structure the partner can stand on (user decision 2026-10-08).
var edit_frozen: bool = false
# Adventure linked doors (W3-0): the Stage's door rule, called inside
# simulate() when the step's input pressed F, so the Host step, the Client
# prediction and its replay all move the body the same way. Returns true when
# the body went through. Unset = no doors (single player, puzzle).
var door_hook: Callable = Callable()
# Out of a door the horizontal speed is kept until landing or a wall (as in
# the single player): ← → only steer a little meanwhile. Simulation state.
var flight_vx: float = 0.0
const FLIGHT_CONTROL: float = 0.4
# Times this body went through a door (Host count, snapshot): the remote body
# is drawn jumping there, never sliding across the zone.
var warp_count: int = 0
# Adventure rides (W3-1, as in the single player): an auto-move Graph or a wind
# path carries the body. The Stage's rules (try_board / step_ride / end_ride /
# release_left / restore_ride) run inside simulate(); the ride is simulation
# state in the snapshot, so the Host step and the Client replay agree.
# Unset = no rides (single player, puzzle).
var ride_rules: Node = null
var ride: Dictionary = {} # {id, u, dir, wind}
var reboard_ticks: int = 0 # After leaving, no boarding for a moment.
var ride_left: String = "" # The Graph just left: no snag on its own end meanwhile.
var facing: float = 1.0
# Adventure boxes (W3-2a): the box held overhead (index, -1 none) is part of
# this body's simulation (snapshot), so the holder sees it move at once. The
# Stage's rules (carry_factor / carry_step / restore_carry / release_carry)
# pick it up on an F press, drop or throw it on release and slow an uphill
# carry; the box itself is a Host rigid body.
var carry: int = -1
var grab_prev: bool = false # F was down on the last step (a press = pick up).
var carry_air: Array = [1.0, 0.0, 1.0] # Take-off slope factor, its uphill side, its cos.
# W3-2b: the ball held beside (index, -1 none) and the side it is on.
var hold_ball: int = -1
var wind_lock: bool = false # Left a wind by input: no wind catches it again before the floor (user 2026-10-18).

func _ready() -> void:
	super._ready()
	remove_from_group("player")
	add_to_group("coop_players")
	visual.color = PALETTE.owner_color(slot)
	# Animated pixel body (UI-7, drawing only) over the hidden square; tints on
	# `visual` (clone, downed) still reach it.
	visual.add_child(PIXEL_BODY.make(slot))
	visual.self_modulate.a = 0.0
	_label = Label.new()
	_label.text = "P%d" % slot
	_label.add_theme_font_size_override("font_size", 16)
	_label.add_theme_color_override("font_color", PALETTE.TEXT)
	var tag: StyleBoxFlat = StyleBoxFlat.new()
	tag.bg_color = Color("fff3df")
	tag.border_color = PALETTE.owner_color(slot)
	tag.set_border_width_all(2)
	tag.set_corner_radius_all(9)
	tag.content_margin_left = 7
	tag.content_margin_right = 7
	tag.content_margin_top = 0
	tag.content_margin_bottom = 1
	_label.add_theme_stylebox_override("normal", tag)
	_label.resized.connect(_display_visual)
	add_child(_label)
	_display_visual()
	gameplay_enabled = authoritative or predicted
	player_shape.set_deferred("disabled", not (gameplay_enabled or remote_solid))
	set_deferred("collision_layer", 2 if gameplay_enabled or remote_solid else 0)
	set_deferred("collision_mask", player_mask if gameplay_enabled else 0)
	if player_mask & 2:
		platform_floor_layers = 1 # Standing on a player never carries (U23).


func _physics_process(delta: float) -> void:
	# Stage owns the fixed physics steps on both peers; no SP lifecycle.
	# The remote body's buffered display advances here, once per physics tick,
	# in step with the camera and the own body (W2-4: advancing it per rendered
	# frame shook it on screen whenever frames and ticks did not line up).
	if stage_active and not authoritative and not predicted and not _remote_buffer.is_empty():
		_interpolate_remote(delta)

func _movement_grounded() -> bool:
	return snapshot_grounded if _restored_contact else super._movement_grounded()

## T2-D2 (user report 2026-10-20): a body wedged against a clone keeps
## "jumping" every tick while the key is held; only the first of jumps on
## back-to-back physics ticks sounds (a real jump is ~30 ticks in the air;
## a stuck body re-jumps within a few ticks, review T2-D2).
const JUMP_SOUND_REPEAT_TICKS: int = 8
var _jump_frame: int = -100
var _jump_sounds: int = 0 # Heard jump sounds (tests).

func _play_jump_sound() -> void:
	if _replaying:
		return
	var frame: int = Engine.get_physics_frames()
	var repeat: bool = frame - _jump_frame <= JUMP_SOUND_REPEAT_TICKS
	_jump_frame = frame
	if not repeat:
		_jump_sounds += 1
		super._play_jump_sound()

## jump_requested = the press edge, jump_held = the key still down (both from
## the same input record on Host, prediction and replay).
func simulate(delta: float, axis: float, jump_requested: bool, jump_held: bool = false, door: bool = false, grab: bool = false, swap: bool = false) -> void:
	if gameplay_enabled:
		resume_collision()
		if edit_frozen:
			velocity = Vector2.ZERO
			_restored_contact = false
			_display_visual()
			return
		if door and door_hook.is_valid():
			door_hook.call(self)
		if swap and ride_rules != null:
			ride_rules.call("swap_step", self) # W3-3: C trades places with the own clone.
		var steering: bool = axis != 0.0 # An arrow held: lets go of a wind.
		if steering:
			facing = signf(axis)
		if ride_rules != null and not ride.is_empty():
			# User 2026-10-18: in a wind, an arrow or a jump lets go at once and the
			# body just falls (no jump), holding a box or ball too (F is not a move).
			# No wind catches it again before it lands.
			var wind: bool = bool(ride.get("wind", false))
			if wind and (steering or jump_requested):
				ride_rules.call("end_ride", self, Vector2.ZERO) # Walking and falling as usual.
				wind_lock = true
			else:
				ride_rules.call("step_ride", self, delta, jump_requested and not wind)
				ride_rules.call("carry_step", self, grab, axis, jump_requested)
				_tick_reboard()
				# No real contact during a ride: the "not grounded" set when it
				# ends must reach the next step on the Host and in a replay alike
				# (the stale contact cache differs between them, Codex review W3-1).
				_display_visual()
				return
		var aim: float = axis # The arrow as pressed (a throw's way).
		if flight_vx != 0.0:
			axis = flight_vx / MOVE_SPEED + axis * FLIGHT_CONTROL
		if ride_rules != null and axis != 0.0:
			axis *= float(ride_rules.call("carry_factor", self, axis))
		var before: Vector2 = velocity
		visual.rotation = simulation_rotation
		var stacked: bool = _partner_on_top()
		var under_editor: bool = stacked and partner_frozen
		if under_editor:
			# The editor on our head is a ceiling (U11): no jump at all, and a
			# pending buffer / coyote window is dropped, not kept for later (Codex review B8c).
			sp_jump_buffer_left = 0.0
			sp_coyote_left = 0.0
			velocity.y = maxf(velocity.y, 0.0)
		# Same jump feel as the puzzle mode (user decision 2026-10-11): held jump
		# repeats on landing, coyote and buffer 0.1 s; the timers are snapshot state.
		var jump_now: bool = false if under_editor else _sp_jump_now(delta, jump_requested, jump_held)
		if stacked:
			add_collision_exception_with(stack_partner)
		_step_movement(delta, axis, jump_now)
		if stacked:
			remove_collision_exception_with(stack_partner)
		_try_step_up(delta, axis)
		if flight_vx != 0.0 and (is_on_floor() or is_on_wall()):
			flight_vx = 0.0 # Landed or hit a wall: walking again.
		if wind_lock and is_on_floor():
			wind_lock = false # Landed: a wind may take it again.
		if ride_rules != null:
			ride_rules.call("try_board", self, before, steering)
			ride_rules.call("carry_step", self, grab, aim, jump_requested)
		_tick_reboard()
		simulation_rotation = visual.rotation
		_restored_contact = false # All subsequent contacts come from real physics.
		_display_visual()

func _tick_reboard() -> void:
	if reboard_ticks > 0:
		reboard_ticks -= 1
		if reboard_ticks == 0 and ride_rules != null:
			ride_rules.call("release_left", self)

## A small ledge blocked this walking step: lift onto it if the space above
## and ahead is free (never onto another player; a partner on the head blocks).
func _try_step_up(delta: float, axis: float) -> void:
	if step_height <= 0.0 or is_zero_approx(axis) or not is_on_floor():
		return
	var blocked: bool = false
	for index: int in range(get_slide_collision_count()):
		var contact: KinematicCollision2D = get_slide_collision(index)
		var normal: Vector2 = contact.get_normal()
		if not contact.get_collider() is CharacterBody2D and absf(normal.dot(up_direction)) < 0.3 and signf(normal.x) == -signf(axis):
			blocked = true
	if not blocked:
		return
	var lift: Vector2 = up_direction * (step_height + 0.5) # Margin: a ledge of exactly step_height passes.
	var ahead: Vector2 = Vector2(signf(axis) * maxf(MOVE_SPEED * absf(axis) * delta, 2.0), 0.0)
	if test_move(global_transform, lift) or test_move(global_transform.translated(lift), ahead):
		return # Too high, or something above / ahead.
	position += lift
	move_and_collide(ahead)
	move_and_collide(-lift) # Settle onto the ledge top.


## Re-enables collision one physics frame after a reset (see reset_for_respawn).
## The Adventure Client also calls it for the solid remote body, which never
## runs simulate().
func resume_collision() -> void:
	if _collision_resume_frame >= 0 and Engine.get_physics_frames() >= _collision_resume_frame:
		_collision_resume_frame = -1
		_set_collision_enabled(true)


## A reset body sits out Area checks until its collision is back: the Areas'
## overlap lists still hold the pre-reset spot until the next physics step.
func collision_pending() -> bool:
	return _collision_resume_frame >= 0


## Moves this body up with the player below it (blocked by ceilings).
func lift_by(dy: float, below: CharacterBody2D) -> void:
	add_collision_exception_with(below)
	move_and_collide(Vector2(0, dy))
	remove_collision_exception_with(below)
	_display_visual()


## True when the partner rests on this head (30px bodies, 2px margin, gravity down).
func _partner_on_top() -> bool:
	return stack_partner != null and absf(stack_partner.position.x - position.x) < 30.0 and absf(position.y - stack_partner.position.y - 30.0) < 2.0


func physical_state(sequence: int) -> Dictionary:
	var state: Dictionary = {"slot": slot, "generation": respawn_generation, "position": [position.x, position.y], "velocity": [velocity.x, velocity.y], "grounded": is_on_floor(), "rotation": simulation_rotation, "input_sequence": sequence,
		"wedged": wedged_support, "steep": steep_sliding, "steep_normal": [steep_surface_normal.x, steep_surface_normal.y], "steep_direction": [steep_slide_direction.x, steep_slide_direction.y],
		"coyote": sp_coyote_left, "buffer": sp_jump_buffer_left}
	# World 3 state only when it is not the default (every reader falls back
	# to the same default): the 20Hz snapshot stays under the MTU (1392 bytes;
	# user report 2026-10-17 from 9-3).
	if flight_vx != 0.0:
		state["flight"] = flight_vx
	if warp_count != 0:
		state["warp"] = warp_count
	if not ride.is_empty():
		state["ride"] = ride.duplicate()
	if reboard_ticks != 0:
		state["reboard"] = reboard_ticks
	if not ride_left.is_empty():
		state["left"] = ride_left
	if facing != 1.0:
		state["facing"] = facing
	if carry != -1:
		state["carry"] = carry
	if grab_prev:
		state["grab_prev"] = true
	if carry_air != [1.0, 0.0, 1.0]:
		state["carry_air"] = carry_air.duplicate()
	if hold_ball != -1:
		state["ball"] = hold_ball
	if wind_lock:
		state["wind_lock"] = true
	return state

func queue_snapshot(state: Dictionary, tick: int) -> void:
	if not stage_active or authoritative or tick <= last_host_tick or state.get("generation") != respawn_generation:
		return
	last_host_tick = tick
	if predicted:
		_pending_snapshot = state.duplicate(true)
		return
	# Remote P1 body has no Client collision/physics. Host position is applied
	# immediately; only Polygon/slot label are displayed at a buffered past tick.
	# The drawn body stays put until the next tick advances it (W2-4).
	var drawn: Vector2 = position + correction_offset
	var drawn_rotation: float = simulation_rotation + correction_rotation
	position = Vector2(state["position"][0], state["position"][1])
	velocity = Vector2(state["velocity"][0], state["velocity"][1])
	snapshot_grounded = state["grounded"]
	simulation_rotation = float(state["rotation"])
	if _render_tick >= 0:
		correction_offset = drawn - position
		correction_rotation = angle_difference(simulation_rotation, drawn_rotation)
		_display_visual()
	_remote_buffer.append({"tick": tick, "position": position, "rotation": simulation_rotation, "warp": int(state.get("warp", 0))})
	if _remote_buffer.size() > MAX_REMOTE_SNAPSHOTS:
		_remote_buffer.pop_front()
	if _render_tick < 0:
		_render_tick = float(tick) - REMOTE_DELAY_TICKS

func reconcile(transport: Node) -> void:
	if not stage_active or not predicted or _pending_snapshot.is_empty():
		return
	var state: Dictionary = _pending_snapshot
	_pending_snapshot = {}
	var before: Vector2 = position
	var displayed: Vector2 = position + correction_offset
	var displayed_rotation: float = simulation_rotation + correction_rotation
	var authoritative_position: Vector2 = Vector2(state["position"][0], state["position"][1])
	var position_error: float = before.distance_to(authoritative_position)
	transport.acknowledge_inputs(int(state["input_sequence"]))
	_restore_physics(state)
	_replaying = true
	var replay_count: int = 0
	for input: Dictionary in transport.input_history:
		# move_and_slide uses the engine physics delta. Run replay here, inside
		# the same fixed 60Hz callback as prediction, never in an RPC/_process.
		simulate(1.0 / float(Engine.physics_ticks_per_second), float(input["axis"]), bool(input["jump"]), bool(input.get("held", false)), bool(input.get("door", false)), bool(input.get("grab", false)), bool(input.get("swap", false)))
		replay_count += 1
	_replaying = false
	var correction: Vector2 = displayed - position
	var large: bool = correction.length() > LARGE_CORRECTION_PX
	correction_offset = Vector2.ZERO if large else correction
	correction_rotation = 0.0 if large else angle_difference(simulation_rotation, displayed_rotation)
	_display_visual()
	last_reconcile = {"input_seq": transport.get("_input_sequence"), "host_applied_seq": state["input_sequence"], "host_tick": last_host_tick, "predicted_position": str(before), "authoritative_position": str(authoritative_position), "position_error": position_error, "correction_error": correction.length(), "unacked_count": transport.input_history.size(), "replay_count": replay_count, "correction_mode": "snap" if large else "smooth"}
	transport.physics_trace("reconciliation", last_reconcile)

func _restore_physics(state: Dictionary) -> void:
	position = Vector2(state["position"][0], state["position"][1])
	# CharacterBody2D contact cache is private. Clear the previous location's
	# contacts with a zero-motion real collision query, then restore Host flags
	# for the first shared step; that step rebuilds floor/wedge/steep contacts.
	velocity = Vector2.ZERO
	move_and_slide()
	if state["grounded"]:
		apply_floor_snap()
	position = Vector2(state["position"][0], state["position"][1])
	velocity = Vector2(state["velocity"][0], state["velocity"][1])
	snapshot_grounded = state["grounded"]
	wedged_support = state["wedged"]
	steep_sliding = state["steep"]
	steep_surface_normal = Vector2(state["steep_normal"][0], state["steep_normal"][1])
	steep_slide_direction = Vector2(state["steep_direction"][0], state["steep_direction"][1])
	simulation_rotation = float(state["rotation"])
	# Jump timers are simulation state: a replay starts from the Host's values.
	sp_coyote_left = float(state.get("coyote", 0.0))
	sp_jump_buffer_left = float(state.get("buffer", 0.0))
	flight_vx = float(state.get("flight", 0.0))
	facing = float(state.get("facing", 1.0)) # Omitted = right, as physical_state leaves it out (Codex review W3-4b).
	wind_lock = bool(state.get("wind_lock", false))
	if ride_rules != null:
		ride_rules.call("restore_ride", self, state) # Ride, reboard wait, the Graph just left.
	_restored_contact = true

func _process(delta: float) -> void:
	if not stage_active:
		return
	if predicted:
		var weight: float = exp(-delta * 4.0 / VISUAL_SETTLE_SECONDS)
		correction_offset *= weight
		correction_rotation *= weight
		_display_visual()

func _interpolate_remote(delta: float) -> void:
	var newest: float = float(_remote_buffer.back()["tick"])
	# W2-4: arrival jitter of a tick or two used to freeze the clock at the
	# newest snapshot and then jump it forward. Now it eases 10% faster or slower
	# to stay 3..9 ticks behind; only a long stall still jumps. Never backward,
	# no remote extrapolation.
	var gap: float = newest - _render_tick
	var rate: float = 1.1 if gap > REMOTE_DELAY_TICKS + 3.0 else (0.9 if gap < 3.0 else 1.0)
	_render_tick = minf(_render_tick + rate * delta * float(Engine.physics_ticks_per_second), newest)
	_render_tick = maxf(_render_tick, newest - REMOTE_STALL_TICKS)
	while _remote_buffer.size() > 2 and float(_remote_buffer[1]["tick"]) <= _render_tick:
		_remote_buffer.pop_front()
	var first: Dictionary = _remote_buffer[0]
	var target: Dictionary = first
	for sample: Dictionary in _remote_buffer:
		if float(sample["tick"]) >= _render_tick:
			target = sample
			break
		first = sample
		target = sample
	var span: float = float(target["tick"]) - float(first["tick"])
	var weight: float = clampf((_render_tick - float(first["tick"])) / span, 0.0, 1.0) if span > 0 else 0.0
	if int(first.get("warp", 0)) != int(target.get("warp", 0)):
		weight = 1.0 if weight >= 1.0 else 0.0 # Through a door: jump there, no slide.
	var rendered_position: Vector2 = (first["position"] as Vector2).lerp(target["position"], weight)
	correction_offset = rendered_position - position
	var rendered_rotation: float = lerp_angle(float(first["rotation"]), float(target["rotation"]), weight)
	correction_rotation = angle_difference(simulation_rotation, rendered_rotation)
	remote_interp_from_tick = int(first["tick"])
	remote_interp_to_tick = int(target["tick"])
	_display_visual()

func _display_visual() -> void:
	visual.position = correction_offset + ride_offset + entry_offset
	visual.rotation = simulation_rotation + correction_rotation
	_label.position = label_anchor() - _label.size * Vector2(0.5, 1.0) + label_nudge

func reset_prediction() -> void:
	_pending_snapshot.clear()
	_remote_buffer.clear()
	_render_tick = -1.0
	last_host_tick = 0
	last_reconcile.clear()
	remote_interp_from_tick = 0
	remote_interp_to_tick = 0
	correction_offset = Vector2.ZERO
	correction_rotation = 0.0
	simulation_rotation = 0.0
	snapshot_grounded = false
	_restored_contact = false
	_replaying = false
	flight_vx = 0.0
	if ride_rules != null:
		ride_rules.call("release_left", self)
		ride_rules.call("release_carry", self)
	ride.clear()
	reboard_ticks = 0
	carry = -1
	grab_prev = false
	carry_air = [1.0, 0.0, 1.0]
	hold_ball = -1
	wind_lock = false
	_reset_movement_state()
	_display_visual()


func finish_exit() -> void:
	if not stage_active:
		return
	stage_active = false
	gameplay_enabled = false
	_collision_resume_frame = -1
	reset_prediction()
	velocity = Vector2.ZERO
	collision_layer = 0
	collision_mask = 0
	player_shape.set_deferred("disabled", true)
	set_physics_process(false)
	hide()


func set_display_name(value: String) -> void:
	_label.text = value


## Bottom-center of the name tag in body space, following the displayed visual.
func label_anchor() -> Vector2:
	return Vector2(0, -21) + correction_offset + ride_offset + entry_offset


func label_size() -> Vector2:
	return _label.size


func set_label_nudge(value: Vector2) -> void:
	if label_nudge != value:
		label_nudge = value
		_display_visual()


func reset_for_respawn(spawn: Vector2, generation: int, tick: int) -> void:
	# Stage invokes this in its physics callback, never from an RPC. Clear only
	# this body's real contact cache and presentation; do not run SP lifecycle.
	if not stage_active:
		_revive()
	# A kinematic teleport reaches the physics server's committed transform only
	# during the next step, after Area overlaps (Exit/Coin/Item/hazard) were
	# already tested there. Keep this body out of every query for that one step
	# so no Area sees the pre-reset location; simulate() restores it next tick.
	_set_collision_enabled(false)
	_collision_resume_frame = Engine.get_physics_frames() + 1
	reset_prediction()
	respawn_generation = generation
	position = spawn
	velocity = Vector2.ZERO
	move_and_slide()
	position = spawn
	velocity = Vector2.ZERO
	snapshot_grounded = false
	_restored_contact = true
	last_host_tick = tick
	_display_visual()


## Joint reset brings an already exited body back with its original role.
func _revive() -> void:
	stage_active = true
	gameplay_enabled = authoritative or predicted
	set_physics_process(true) # Collision returns through reset_for_respawn's delay.
	show()


## Direct (non-deferred) switch: callers run in the Stage physics callback.
func _set_collision_enabled(enabled: bool) -> void:
	var active: bool = enabled and gameplay_enabled
	var solid: bool = enabled and (gameplay_enabled or remote_solid)
	collision_layer = 2 if solid else 0
	collision_mask = player_mask if active else 0
	player_shape.disabled = not solid


## Shared gravity from the Host world state; the visual target follows it.
func apply_shared_gravity(direction: Vector2) -> void:
	if not gravity_direction.is_equal_approx(direction):
		set_gravity_direction(direction)
