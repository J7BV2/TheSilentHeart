class_name PlayerCameraController
extends Node


@export_group("Sensitivity")

@export var mouse_sensitivity: float = 0.002

@export var touch_sensitivity: float = 0.0025


@export_group("Camera Limits")

@export var min_pitch: float = -89.0

@export var max_pitch: float = 89.0


@export_group("Touch Settings")

# С какой части экрана начинается управление камерой.
@export_range(0.1, 0.9, 0.05)
var touch_look_start_x: float = 0.45

# Разрешить управление камерой мышью
# через нажатие и перетаскивание.
@export var allow_mouse_drag: bool = true


@onready var player: CharacterBody3D = (
	get_parent() as CharacterBody3D
)

@onready var camera: Camera3D = (
	$"../Camera3D"
)


# Текущий наклон камеры.
var camera_pitch: float = 0.0

# Индекс пальца, управляющего камерой.
var look_touch_index: int = -1

# Состояние перетаскивания мышью.
var mouse_look_pressed: bool = false

# Получали ли мы уже настоящие ScreenTouch.
# Нужно для предотвращения двойного поворота,
# если ОС дополнительно эмулирует мышь.
var screen_touch_detected: bool = false


func _ready() -> void:

	camera_pitch = camera.rotation.x

	# Сбрасываем состояние при открытии интерфейса.
	InterfaceManager.ui_opened.connect(
		_reset_input_state
	)

	InterfaceManager.ui_closed.connect(
		_reset_input_state
	)


# --------------------------------------------------
# ОСНОВНАЯ ОБРАБОТКА ВВОДА
# --------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:

	# Не вращаем камеру, если открыто окно.
	if is_instance_valid(InterfaceManager.current_ui):

		_reset_input_state()

		return


	# ==============================================
	# СЕНСОРНОЕ КАСАНИЕ
	# ==============================================

	if event is InputEventScreenTouch:

		screen_touch_detected = true

		_handle_screen_touch(event)

		return


	# ==============================================
	# ПЕРЕМЕЩЕНИЕ ПАЛЬЦА
	# ==============================================

	if event is InputEventScreenDrag:

		screen_touch_detected = true

		_handle_screen_drag(event)

		return


	# ==============================================
	# ЭМУЛЯЦИЯ СЕНСОРНОГО ВВОДА ЧЕРЕЗ МЫШЬ
	# ==============================================

	if event is InputEventMouseButton:

		_handle_mouse_button(event)

		return


	# ==============================================
	# ДВИЖЕНИЕ МЫШИ
	# ==============================================

	if event is InputEventMouseMotion:

		_handle_mouse_motion(event)

		return


# --------------------------------------------------
# ОБРАБОТКА НАЧАЛА И ОКОНЧАНИЯ КАСАНИЯ
# --------------------------------------------------

func _handle_screen_touch(
	event: InputEventScreenTouch
) -> void:

	if event.pressed:

		# Камера принимает только один палец.
		if look_touch_index != -1:
			return

		# Левая часть экрана предназначена для джойстика.
		if not _is_look_position(event.position):
			return

		look_touch_index = event.index

	else:

		# Отпустили именно тот палец,
		# которым управляли камерой.
		if event.index == look_touch_index:

			look_touch_index = -1


# --------------------------------------------------
# ОБРАБОТКА ПЕРЕМЕЩЕНИЯ ПАЛЬЦА
# --------------------------------------------------

func _handle_screen_drag(
	event: InputEventScreenDrag
) -> void:

	if event.index != look_touch_index:
		return

	# Основной вариант — screen_relative.
	var relative := event.screen_relative

	# Запасной вариант для драйверов,
	# которые не заполняют screen_relative.
	if relative.is_zero_approx():

		relative = event.relative

	_apply_look(
		relative,
		touch_sensitivity * SettingsManager.touch_sensitivity_multiplier
	)


# --------------------------------------------------
# ОБРАБОТКА КНОПОК МЫШИ
# --------------------------------------------------

func _handle_mouse_button(
	event: InputEventMouseButton
) -> void:

	# Используем ЛКМ.
	if event.button_index != MOUSE_BUTTON_LEFT:
		return

	# В режиме захваченного курсора мышь
	# работает без необходимости зажимать кнопку.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		return

	# Если сенсорные события уже приходят,
	# не используем их эмулированную копию.
	if screen_touch_detected:
		return

	if not allow_mouse_drag:
		return

	if event.pressed:

		mouse_look_pressed = _is_look_position(
			event.position
		)

	else:

		mouse_look_pressed = false


# --------------------------------------------------
# ДВИЖЕНИЕ МЫШИ
# --------------------------------------------------

func _handle_mouse_motion(
	event: InputEventMouseMotion
) -> void:

	# Обычный ПК с захваченной мышью.
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:

		_apply_look(
			event.relative,
			mouse_sensitivity * SettingsManager.mouse_sensitivity_multiplier
		)

		return

	# Сенсорный экран, который ОС
	# представляет как перетаскивание мыши.
	if mouse_look_pressed and not screen_touch_detected:

		_apply_look(
			event.relative,
			touch_sensitivity * SettingsManager.touch_sensitivity_multiplier
		)


# --------------------------------------------------
# ПРОВЕРКА ОБЛАСТИ УПРАВЛЕНИЯ
# --------------------------------------------------

func _is_look_position(
	position: Vector2
) -> bool:

	var viewport_width := (
		get_viewport().get_visible_rect().size.x
	)

	return position.x >= viewport_width * touch_look_start_x


# --------------------------------------------------
# ПОВОРОТ КАМЕРЫ
# --------------------------------------------------

func _apply_look(
	relative: Vector2,
	sensitivity: float
) -> void:

	if not is_instance_valid(player):
		return

	if not is_instance_valid(camera):
		return

	# Горизонтальный поворот игрока.
	player.rotate_y(
		-relative.x * sensitivity
	)

	# Вертикальный поворот камеры.
	camera_pitch -= (
		relative.y * sensitivity
	)

	camera_pitch = clampf(
		camera_pitch,
		deg_to_rad(min_pitch),
		deg_to_rad(max_pitch)
	)

	camera.rotation.x = camera_pitch


# --------------------------------------------------
# СБРОС СОСТОЯНИЯ
# --------------------------------------------------

func _reset_input_state() -> void:

	look_touch_index = -1

	mouse_look_pressed = false
