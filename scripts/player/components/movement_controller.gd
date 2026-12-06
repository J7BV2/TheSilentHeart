class_name PlayerMovementController
extends Node


@export var walk_speed: float = 3.0
@export var run_speed: float = 5.0
@export var gravity: float = 9.8


var player: CharacterBody3D

var mobile_input_enabled: bool = false
var mobile_input_vector: Vector2 = Vector2.ZERO

# Разрешено ли принимать команды движения.
var controls_enabled: bool = true


func _ready() -> void:

	player = get_parent() as CharacterBody3D


# Включение и отключение управления.
func set_controls_enabled(enabled: bool) -> void:

	controls_enabled = enabled

	if not enabled:

		mobile_input_vector = Vector2.ZERO

		if is_instance_valid(player):

			player.velocity.x = 0.0
			player.velocity.z = 0.0


# Получение мобильного ввода.
func set_mobile_input(value: Vector2) -> void:

	if not controls_enabled:

		mobile_input_vector = Vector2.ZERO
		return

	mobile_input_vector = value.limit_length(1.0)


# Основная физика движения.
func physics_update(delta: float) -> void:

	if player == null:
		return

	# Гравитация работает даже при блокировке управления.
	if not player.is_on_floor():

		player.velocity.y -= gravity * delta

	else:

		player.velocity.y = 0.0


	# Получаем направление движения.
	var input_dir := Vector2.ZERO

	if controls_enabled:

		input_dir = (
			mobile_input_vector
			if mobile_input_enabled
			else Input.get_vector(
				&"move_left",
				&"move_right",
				&"move_forward",
				&"move_back"
			)
		)


	# Переводим направление в мировые координаты игрока.
	var direction := player.global_transform.basis * Vector3(
		input_dir.x,
		0.0,
		input_dir.y
	)

	direction.y = 0.0
	direction = direction.normalized()


	# Выбор скорости.
	var speed := walk_speed

	if (
		controls_enabled
		and not mobile_input_enabled
		and Input.is_action_pressed(&"run")
	):

		speed = run_speed


	# Передвижение.
	if direction.length_squared() > 0.0:

		player.velocity.x = direction.x * speed
		player.velocity.z = direction.z * speed

	else:

		player.velocity.x = move_toward(
			player.velocity.x,
			0.0,
			walk_speed * 8.0 * delta
		)

		player.velocity.z = move_toward(
			player.velocity.z,
			0.0,
			walk_speed * 8.0 * delta
		)


	# Физика персонажа всегда продолжает работать.
	player.move_and_slide()
