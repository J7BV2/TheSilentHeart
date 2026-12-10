class_name MobileOverlay
extends Control


signal move_vector_changed(value: Vector2)
signal pause_pressed
signal interact_pressed
signal tutorial_pressed


const DEADZONE := 0.12
const JOYSTICK_RADIUS_FACTOR := 0.34


@onready var center_container: Control = $CenterContainer
@onready var window: Control = $CenterContainer/Window

@onready var joystick: TextureRect = \
	$CenterContainer/Window/Joystick

@onready var joystick_knob: TextureRect = \
	$CenterContainer/Window/Joystick/JoyTouch

@onready var pause_button: Button = \
	$CenterContainer2/RightWindow/PauseButton

@onready var interact_button: Button = \
	$CenterContainer2/RightWindow/InteractButton

@onready var right_container: Control = (
	$CenterContainer2
)

@onready var right_window: Control = (
	$CenterContainer2/RightWindow
)

@onready var left_container: Control = (
	$CenterContainer3
)

@onready var left_window: Control = (
	$CenterContainer3/LeftWindow
)

@onready var help_button: Button = (
	$CenterContainer3/LeftWindow/HelpButton
)

var joystick_touch_index := -1

# Состояние блокировки мобильного управления.
var _transition_input_locked: bool = false

var _input_was_processing_before_transition: bool = false
var _pause_was_disabled_before_transition: bool = false
var _interact_was_disabled_before_transition: bool = false


func _ready() -> void:
	add_to_group("mobile_overlay")

	set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	help_button.pressed.connect(
		_on_tutorial_pressed
	)

	# Все контейнеры должны пропускать касания.
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	center_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE

	right_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	right_window.mouse_filter = Control.MOUSE_FILTER_IGNORE

	left_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	left_window.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Сам джойстик тоже не должен блокировать касания.
	joystick.mouse_filter = Control.MOUSE_FILTER_IGNORE
	joystick_knob.mouse_filter = Control.MOUSE_FILTER_IGNORE

	# Подключаем кнопки.
	pause_button.pressed.connect(_on_pause_pressed)
	interact_button.pressed.connect(_on_interact_pressed)

	# Следим за открытием и закрытием интерфейсов.
	InterfaceManager.ui_opened.connect(_on_ui_opened)
	InterfaceManager.ui_closed.connect(_on_ui_closed)

	_reset_joystick()
	
	apply_buttons_opacity()


# Управление мобильным вводом во время перехода.
func set_transition_input_enabled(enabled: bool) -> void:

	if not enabled:

		if _transition_input_locked:
			return

		_transition_input_locked = true

		# Запоминаем исходное состояние.
		_input_was_processing_before_transition = (
			is_processing_input()
		)

		_pause_was_disabled_before_transition = (
			pause_button.disabled
		)

		_interact_was_disabled_before_transition = (
			interact_button.disabled
		)

		# Сбрасываем джойстик.
		_reset_joystick()

		# Блокируем обработку касаний.
		set_process_input(false)

		# Блокируем кнопки.
		pause_button.disabled = true
		interact_button.disabled = true

	else:

		if not _transition_input_locked:
			return

		# Возвращаем исходное состояние.
		set_process_input(
			_input_was_processing_before_transition
		)

		pause_button.disabled = (
			_pause_was_disabled_before_transition
		)

		interact_button.disabled = (
			_interact_was_disabled_before_transition
		)

		_transition_input_locked = false


func _input(event: InputEvent) -> void:

	# Начало касания.
	if event is InputEventScreenTouch:

		if event.pressed:

			if joystick_touch_index != -1:
				return

			var local_position := _to_joystick_local(
				event.position
			)

			var joystick_rect := Rect2(
				Vector2.ZERO,
				joystick.size
			)

			if joystick_rect.has_point(local_position):

				joystick_touch_index = event.index

				_update_joystick(local_position)

				get_viewport().set_input_as_handled()

		# Отпускание пальца.
		elif event.index == joystick_touch_index:

			_reset_joystick()

			get_viewport().set_input_as_handled()


	# Перемещение пальца.
	elif event is InputEventScreenDrag:

		if event.index == joystick_touch_index:

			var local_position := _to_joystick_local(
				event.position
			)

			_update_joystick(local_position)

			get_viewport().set_input_as_handled()


func _to_joystick_local(
	screen_position: Vector2
) -> Vector2:

	return (
		joystick.get_global_transform_with_canvas()
		.affine_inverse() * screen_position
	)


func _update_joystick(local_position: Vector2) -> void:

	var center := joystick.size * 0.5

	var max_radius := minf(
		joystick.size.x,
		joystick.size.y
	) * JOYSTICK_RADIUS_FACTOR

	var offset := (
		local_position - center
	).limit_length(max_radius)

	# Передвигаем изображение контроллера.
	joystick_knob.position = (
		center + offset - joystick_knob.size * 0.5
	)

	# Рассчитываем силу и направление движения.
	var strength := offset.length() / max_radius

	var direction := Vector2.ZERO

	if strength > DEADZONE:

		strength = (
			(strength - DEADZONE)
			/ (1.0 - DEADZONE)
		)

		direction = offset.normalized() * strength

	move_vector_changed.emit(direction)


func _reset_joystick() -> void:

	joystick_touch_index = -1

	joystick_knob.position = (
		joystick.size - joystick_knob.size
	) * 0.5

	move_vector_changed.emit(Vector2.ZERO)


func _on_pause_pressed() -> void:

	pause_pressed.emit()


func _on_interact_pressed() -> void:

	interact_pressed.emit()


func _on_ui_opened() -> void:

	_reset_joystick()
	hide()


func _on_ui_closed() -> void:

	if not _transition_input_locked:
		show()

func apply_buttons_opacity() -> void:

	var opacity := clampf(
		SettingsManager.mobile_buttons_opacity,
		0.0,
		1.0
	)

	joystick.modulate.a = opacity
	joystick_knob.modulate.a = opacity

	help_button.modulate.a = opacity
	pause_button.modulate.a = opacity
	interact_button.modulate.a = opacity


func _on_tutorial_pressed() -> void:

	tutorial_pressed.emit()
