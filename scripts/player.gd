extends CharacterBody2D

signal coin_count_changed(current: int)


# ==========================================
# 이동
# ==========================================

const MOVE_SPEED: float = 250.0
const JUMP_SPEED: float = 450.0


# ==========================================
# 급경사
# ==========================================

const STEEP_ANGLE: float = 45.0
const STEEP_SLIDE_SPEED: float = 300.0
const STEEP_SLIDE_ACCEL: float = 900.0
const STEEP_CONTROL_SPEED: float = 60.0


# ==========================================
# 스테이지 설정
# ==========================================

@export var fall_death_y: float = 720.0
@export var play_bounds: Rect2 = Rect2(-120.0, -220.0, 1840.0, 940.0)
var death_margin_pixels: float = 150.0


# ==========================================
# 노드 참조
# ==========================================

@onready var visual: Polygon2D = $Polygon2D
@onready var player_shape: CollisionShape2D = $CollisionShape2D
@onready var graph_editor: Node = get_node_or_null("../GraphEditor")


# ==========================================
# 플레이 상태
# ==========================================

var gameplay_enabled: bool = false
var start_global_position: Vector2 = Vector2.ZERO

var coin_count: int = 0

var steep_sliding: bool = false
var steep_slide_direction: Vector2 = Vector2.ZERO
var steep_surface_normal: Vector2 = Vector2.UP
var gravity_direction: Vector2 = Vector2.DOWN
var gravity_strength: float = 980.0
var wedged_support: bool = false


func _ready() -> void:
	add_to_group("player")
	gravity_strength = float(ProjectSettings.get_setting("physics/2d/default_gravity", 980.0))
	set_gravity_direction(gravity_direction)

	floor_max_angle = deg_to_rad(STEEP_ANGLE)
	floor_stop_on_slope = true
	floor_block_on_wall = true
	floor_snap_length = 4.0

	start_global_position = global_position
	set_gameplay_enabled(false)


func _physics_process(delta: float) -> void:
	# R = 현재 그래프를 유지한 채 편집 상태로 복귀
	if Input.is_action_just_pressed("restart"):
		_request_return_to_edit_mode()
		return

	# 그래프 제작 단계에서는 Player 정지
	if not gameplay_enabled:
		velocity = Vector2.ZERO
		return

	# 낙사
	if not _expanded_play_bounds().has_point(global_position):
		die()
		return

	# Arrows only, like Adventure (user decision 2026-10-09: A S D F are items).
	var direction: float = Input.get_axis(
		"adv_left",
		"adv_right"
	)
	if absf(gravity_direction.x) > 0.5:
		# Sideways gravity: Up/Down follow the vertical floor; ← → stay available.
		direction = clampf(Input.get_axis("ui_up", "ui_down") + Input.get_axis("adv_left", "adv_right"), -1.0, 1.0)
	_step_movement(delta, direction, Input.is_action_just_pressed("jump") or (absf(gravity_direction.y) > 0.5 and Input.is_action_just_pressed("ui_up")))


# Shared physical step only. SP retains its R/death/input lifecycle above;
# Co-op supplies Host-validated intents without running that lifecycle.
func _step_movement(delta: float, direction: float, jump_requested: bool) -> void:
	if not _movement_grounded():
		velocity += gravity_direction * gravity_strength * delta

	_apply_horizontal_movement(
		direction,
		delta
	)

	# 점프
	if (
		jump_requested
		and (_movement_grounded() or wedged_support)
	):
		if wedged_support and not _movement_grounded():
			# A blocked body can retain accumulated fall/slide velocity despite no motion.
			# Rescue must launch at the existing jump speed, not merely subtract from it.
			velocity = up_direction * JUMP_SPEED
		else:
			velocity += up_direction * JUMP_SPEED
		wedged_support = false
		_play_jump_sound()

	move_and_slide()
	wedged_support = _has_wedged_support()

	detect_steep_surface()
	update_visual_rotation(delta)


# Co-op may restore the Host contact flag for the first replay step. SP always
# reads the actual CharacterBody2D contact; subsequent replay contacts do too.
func _movement_grounded() -> bool:
	return is_on_floor()


func _play_jump_sound() -> void:
	get_node("/root/GameAudio").play_sound(&"jump")


# ==========================================
# 게임 상태
# ==========================================

func set_gameplay_enabled(enabled: bool) -> void:
	gameplay_enabled = enabled
	velocity = Vector2.ZERO
	wedged_support = false
	player_shape.set_deferred("disabled", not enabled)
	set_deferred("collision_layer", 1 if enabled else 0)
	set_deferred("collision_mask", 1 if enabled else 0)


func reset_to_start_position() -> void:
	global_position = start_global_position
	_reset_movement_state()


func set_gravity_direction(direction: Vector2) -> void:
	if direction.is_zero_approx():
		direction = Vector2.DOWN
	gravity_direction = direction.normalized()
	up_direction = -gravity_direction
	_reset_movement_state()


func get_gravity_direction() -> Vector2:
	return gravity_direction


func get_movement_axis() -> Vector2:
	return Vector2(absf(gravity_direction.y), absf(gravity_direction.x))


func _expanded_play_bounds() -> Rect2:
	var half_extents: Vector2 = Vector2(15.0, 15.0)
	if player_shape != null and player_shape.shape is RectangleShape2D:
		var rectangle: RectangleShape2D = player_shape.shape as RectangleShape2D
		half_extents = rectangle.size * 0.5
	half_extents += Vector2.ONE * maxf(0.0, death_margin_pixels)
	return Rect2(
		play_bounds.position - half_extents,
		play_bounds.size + half_extents * 2.0
	)


func _request_return_to_edit_mode() -> void:
	if graph_editor.has_method("return_to_edit_mode"):
		graph_editor.call("return_to_edit_mode")


func die() -> void:
	if not gameplay_enabled:
		return

	if graph_editor.has_method("respawn_player"):
		graph_editor.call("respawn_player")


func _reset_movement_state() -> void:
	velocity = Vector2.ZERO
	wedged_support = false

	steep_sliding = false
	steep_slide_direction = Vector2.ZERO
	steep_surface_normal = up_direction

	visual.rotation = gravity_direction.angle() - PI / 2.0


# ==========================================
# 이동 / 급경사
# ==========================================

func _apply_horizontal_movement(
	direction: float,
	delta: float
) -> void:
	var movement_axis: Vector2 = get_movement_axis()
	if not steep_sliding:
		var gravity_velocity: Vector2 = gravity_direction * velocity.dot(gravity_direction)
		velocity = gravity_velocity + movement_axis * direction * MOVE_SPEED
		return

	var target_velocity: Vector2 = (
		steep_slide_direction
		* STEEP_SLIDE_SPEED
	)

	target_velocity += movement_axis * direction * STEEP_CONTROL_SPEED

	velocity = velocity.move_toward(
		target_velocity,
		STEEP_SLIDE_ACCEL * delta
	)


func detect_steep_surface() -> void:
	steep_sliding = false

	for i in range(get_slide_collision_count()):
		var collision: KinematicCollision2D = (
			get_slide_collision(i)
		)

		var normal: Vector2 = collision.get_normal()

		# 현재 중력의 반대쪽을 향하는 표면만 검사
		if normal.dot(up_direction) <= 0.05:
			continue

		var surface_angle: float = absf(
			rad_to_deg(
				up_direction.angle_to(normal)
			)
		)

		if surface_angle <= STEEP_ANGLE:
			continue

		steep_sliding = true
		steep_surface_normal = normal

		steep_slide_direction = gravity_direction.slide(normal).normalized()
		return


func _has_wedged_support() -> bool:
	# Only current move_and_slide contacts may rescue a blocked player.
	# Opposing vertical walls have no upward support and cannot grant wall jumps.
	if velocity.dot(up_direction) > 0.5:
		return false
	var side: Vector2 = up_direction.orthogonal()
	var normals: Array[Vector2] = []
	for index: int in range(get_slide_collision_count()):
		var normal: Vector2 = get_slide_collision(index).get_normal()
		if normal.dot(up_direction) <= 0.05 or absf(normal.dot(side)) < 0.25:
			continue
		for other: Vector2 in normals:
			if normal.dot(side) * other.dot(side) < -0.0625 and normal.dot(other) < 0.5:
				return true
		normals.append(normal)
	return false


# ==========================================
# 네모 회전
# ==========================================

func update_visual_rotation(delta: float) -> void:
	var target_rotation: float = gravity_direction.angle() - PI / 2.0

	if is_on_floor():
		var floor_normal: Vector2 = get_floor_normal()

		target_rotation = (
			floor_normal.angle()
			+ PI / 2.0
		)

	elif steep_sliding:
		target_rotation = (
			steep_surface_normal.angle()
			+ PI / 2.0
		)

	visual.rotation = lerp_angle(
		visual.rotation,
		target_rotation,
		12.0 * delta
	)


# ==========================================
# 코인
# ==========================================

func add_coin(amount: int = 1) -> void:
	if not gameplay_enabled:
		return
	coin_count += amount
	coin_count_changed.emit(coin_count)


func reset_coin_count() -> void:
	coin_count = 0
	coin_count_changed.emit(coin_count)


func is_gameplay_active() -> bool:
	return gameplay_enabled


func add_math_item(item_id: StringName) -> bool:
	if not gameplay_enabled:
		return false
	return bool(graph_editor.call("collect_math_item", item_id))


func reach_exit() -> void:
	if gameplay_enabled:
		graph_editor.call("clear_stage")
