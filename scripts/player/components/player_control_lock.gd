class_name PlayerControlLock
extends Node


@onready var player: CharacterBody3D = (
	get_parent() as CharacterBody3D
)

@onready var movement_controller: PlayerMovementController = (
	$"../MovementController"
)

@onready var camera_controller: PlayerCameraController = (
	$"../CameraController"
)


var is_locked: bool = false

# Сохраняем исходное состояние компонентов.
var _player_input_was_enabled: bool = true
var _camera_input_was_enabled: bool = true
var _movement_controls_were_enabled: bool = true

# Мобильный интерфейс.
var _mobile_overlay: MobileOverlay
var _mobile_overlay_was_visible: bool = false


func lock_controls() -> void:

	if is_locked:
		return

	is_locked = true

	# Запоминаем состояние до блокировки.
	_player_input_was_enabled = (
		player.is_processing_unhandled_input()
	)

	_camera_input_was_enabled = (
		camera_controller.is_processing_unhandled_input()
	)

	_movement_controls_were_enabled = (
		movement_controller.controls_enabled
	)

	# Отключаем обработку ввода игрока.
	player.set_process_unhandled_input(false)

	# Отключаем поворот камеры.
	camera_controller.set_process_unhandled_input(false)

	# Блокируем передвижение, но не физику.
	movement_controller.set_controls_enabled(false)

	# Дополнительно блокируем мобильное управление.
	var overlay_node := player.get_node_or_null(
		"CanvasLayer/MobileOverlay"
	)

	if overlay_node is MobileOverlay:

		_mobile_overlay = overlay_node as MobileOverlay

		_mobile_overlay_was_visible = (
			_mobile_overlay.visible
		)

		_mobile_overlay.set_transition_input_enabled(
			false
		)

		_mobile_overlay.hide()


func unlock_controls() -> void:

	if not is_locked:
		return

	is_locked = false

	# Восстанавливаем исходное состояние.
	player.set_process_unhandled_input(
		_player_input_was_enabled
	)

	camera_controller.set_process_unhandled_input(
		_camera_input_was_enabled
	)

	movement_controller.set_controls_enabled(
		_movement_controls_were_enabled
	)

	# Возвращаем мобильное управление.
	if is_instance_valid(_mobile_overlay):

		_mobile_overlay.set_transition_input_enabled(
			true
		)

		_mobile_overlay.visible = (
			_mobile_overlay_was_visible
		)

	_mobile_overlay = null
