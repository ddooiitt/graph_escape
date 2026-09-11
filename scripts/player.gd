extends CharacterBody2D

signal coin_count_changed(current: int)


# ==========================================
# 이동
# ==========================================

const MOVE_SPEED: float = 250.0
const JUMP_SPEED: float = -450.0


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


# ==========================================
# 노드 참조
# ==========================================

@onready var visual: Polygon2D = $Polygon2D
@onready var player_shape: CollisionShape2D = $CollisionShape2D
@onready var graph_editor: Node = get_node("../GraphEditor")


# ==========================================
# 플레이 상태
# ==========================================

var gameplay_enabled: bool = false
var start_global_position: Vector2 = Vector2.ZERO

var coin_count: int = 0

var steep_sliding: bool = false
var steep_slide_direction: Vector2 = Vector2.ZERO
var steep_surface_normal: Vector2 = Vector2.UP


func _ready() -> void:
	add_to_group("player")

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
	if global_position.y > fall_death_y:
		die()
		return

	# 중력
	if not is_on_floor():
		velocity += get_gravity() * delta

	var direction: float = Input.get_axis(
		"move_left",
		"move_right"
	)

	_apply_horizontal_movement(
		direction,
		delta
	)

	# 점프
	if (
		Input.is_action_just_pressed("jump")
		and is_on_floor()
	):
		velocity.y = JUMP_SPEED

	move_and_slide()

	detect_steep_surface()
	update_visual_rotation(delta)


# ==========================================
# 게임 상태
# ==========================================

func set_gameplay_enabled(enabled: bool) -> void:
	gameplay_enabled = enabled
	velocity = Vector2.ZERO
	player_shape.set_deferred("disabled", not enabled)
	set_deferred("collision_layer", 1 if enabled else 0)
	set_deferred("collision_mask", 1 if enabled else 0)


func reset_to_start_position() -> void:
	global_position = start_global_position
	_reset_movement_state()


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

	steep_sliding = false
	steep_slide_direction = Vector2.ZERO
	steep_surface_normal = Vector2.UP

	visual.rotation = 0.0


# ==========================================
# 이동 / 급경사
# ==========================================

func _apply_horizontal_movement(
	direction: float,
	delta: float
) -> void:
	if not steep_sliding:
		velocity.x = direction * MOVE_SPEED
		return

	var target_velocity: Vector2 = (
		steep_slide_direction
		* STEEP_SLIDE_SPEED
	)

	target_velocity.x += (
		direction
		* STEEP_CONTROL_SPEED
	)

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

		# 위쪽 표면만 검사
		if normal.y >= -0.05:
			continue

		var surface_angle: float = absf(
			rad_to_deg(
				Vector2.UP.angle_to(normal)
			)
		)

		if surface_angle <= STEEP_ANGLE:
			continue

		steep_sliding = true
		steep_surface_normal = normal

		var tangent: Vector2 = Vector2(
			-normal.y,
			normal.x
		).normalized()

		# 항상 경사의 아래 방향으로 미끄러짐
		if tangent.y < 0.0:
			tangent = -tangent

		steep_slide_direction = tangent
		return


# ==========================================
# 네모 회전
# ==========================================

func update_visual_rotation(delta: float) -> void:
	var target_rotation: float = 0.0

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
