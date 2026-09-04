extends CharacterBody2D


const MOVE_SPEED: float = 250.0
const JUMP_SPEED: float = -450.0

# ==========================================
# 급경사
# ==========================================

const STEEP_ANGLE: float = 45.0
const STEEP_SLIDE_SPEED: float = 300.0
const STEEP_SLIDE_ACCEL: float = 900.0
const STEEP_CONTROL_SPEED: float = 60.0


@onready var visual: Polygon2D = $Polygon2D


var steep_sliding: bool = false
var steep_slide_direction: Vector2 = Vector2.ZERO
var steep_surface_normal: Vector2 = Vector2.UP

var coin_count: int = 0

# 처음에는 그래프 제작 단계이므로 움직이지 못함
var gameplay_enabled: bool = false

var start_global_position: Vector2 = Vector2.ZERO

@onready var graph_editor: Node = get_node("../GraphEditor")

@export var fall_death_y: float = 720.0

func _ready() -> void:
	add_to_group("player")

	floor_max_angle = deg_to_rad(STEEP_ANGLE)

	floor_stop_on_slope = true
	floor_block_on_wall = true
	floor_snap_length = 4.0
	start_global_position = global_position


func _physics_process(delta: float) -> void:

	# ======================================
	# R = 스테이지 재시작
	# ======================================

	if Input.is_action_just_pressed("restart"):
		if (
			gameplay_enabled
			and graph_editor.has_method("return_to_edit_mode")
		):
			graph_editor.call("return_to_edit_mode")

		return


	# ======================================
	# 그래프 제작 단계
	# ======================================

	if not gameplay_enabled:
		velocity = Vector2.ZERO
		return
	# ======================================
	# 낙사
	# ======================================

	if global_position.y > fall_death_y:
		die()
		return

	# ======================================
	# 중력
	# ======================================

	if not is_on_floor():
		velocity += get_gravity() * delta


	# ======================================
	# 좌우 입력
	# ======================================

	var direction: float = Input.get_axis(
		"move_left",
		"move_right"
	)


	# ======================================
	# 일반 이동
	# ======================================

	if not steep_sliding:

		velocity.x = direction * MOVE_SPEED


	# ======================================
	# 급경사 미끄러짐
	# ======================================

	else:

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


	# ======================================
	# 점프
	# ======================================

	if (
		Input.is_action_just_pressed("jump")
		and is_on_floor()
	):
		velocity.y = JUMP_SPEED


	# ======================================
	# 이동
	# ======================================

	move_and_slide()


	detect_steep_surface()

	update_visual_rotation(delta)


# ==========================================
# 게임 시작
# ==========================================

func set_gameplay_enabled(enabled: bool) -> void:
	gameplay_enabled = enabled
	velocity = Vector2.ZERO

func reset_to_start_position() -> void:
	global_position = start_global_position

	velocity = Vector2.ZERO

	steep_sliding = false
	steep_slide_direction = Vector2.ZERO
	steep_surface_normal = Vector2.UP

	visual.rotation = 0.0

# ==========================================
# 급경사 검사
# ==========================================

func detect_steep_surface() -> void:

	steep_sliding = false


	for i in range(get_slide_collision_count()):

		var collision: KinematicCollision2D = (
			get_slide_collision(i)
		)

		var normal: Vector2 = (
			collision.get_normal()
		)


		# 위쪽 표면만
		if normal.y >= -0.05:
			continue


		var surface_angle: float = absf(
			rad_to_deg(
				Vector2.UP.angle_to(normal)
			)
		)


		if surface_angle > STEEP_ANGLE:

			steep_sliding = true

			steep_surface_normal = normal


			var tangent: Vector2 = Vector2(
				-normal.y,
				normal.x
			).normalized()


			# 아래 방향으로 미끄러지게
			if tangent.y < 0.0:
				tangent = -tangent


			steep_slide_direction = tangent

			return

func die() -> void:
	if not gameplay_enabled:
		return

	if graph_editor.has_method("respawn_player"):
		graph_editor.call("respawn_player")
		
# ==========================================
# 네모 회전
# ==========================================

func update_visual_rotation(
	delta: float
) -> void:

	var target_rotation: float = 0.0


	if is_on_floor():

		var floor_normal: Vector2 = (
			get_floor_normal()
		)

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

	coin_count += amount

	print(
		"COIN : ",
		coin_count
	)
	
func reset_coin_count() -> void:
	coin_count = 0

	print(
		"COIN : ",
		coin_count
	)
