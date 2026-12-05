class_name PlayerCameraController
extends Node

@export var mouse_sensitivity: float = 0.002
@export var touch_sensitivity: float = 0.0025

@export var min_pitch: float = -89.0
@export var max_pitch: float = 89.0

@onready var player: CharacterBody3D = get_parent() as CharacterBody3D
@onready var camera: Camera3D = $"../Camera3D"

var camera_pitch: float = 0.0

# Индекс пальца, управляющего камерой.
var look_touch_index := -1


func _unhandled_input(event: InputEvent) -> void:

	# Управление мышью на ПК.
	if event is InputEventMouseMotion:

		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			return

		_apply_look(
			event.relative,
			mouse_sensitivity
		)

		return

	# Начало касания экрана.
	if event is InputEventScreenTouch:

		if event.pressed:

			var viewport_width := get_viewport().get_visible_rect().size.x

			# Обзор доступен преимущественно
			# в правой части экрана.
			if event.position.x >= viewport_width * 0.45:

				look_touch_index = event.index

		elif event.index == look_touch_index:

			look_touch_index = -1

		return

	# Движение пальца.
	if event is InputEventScreenDrag:

		if event.index == look_touch_index:

			_apply_look(
				event.screen_relative,
				touch_sensitivity
			)


func _apply_look(relative: Vector2, sensitivity: float) -> void:

	# Горизонтальный поворот игрока.
	player.rotate_y(
		-relative.x * sensitivity
	)

	# Вертикальный поворот камеры.
	camera_pitch -= relative.y * sensitivity

	camera_pitch = clampf(
		camera_pitch,
		deg_to_rad(min_pitch),
		deg_to_rad(max_pitch)
	)

	camera.rotation.x = camera_pitch
