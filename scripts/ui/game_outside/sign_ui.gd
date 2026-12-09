extends Control


const MAX_HOURS: int = 4


@onready var time_label: Label = (
	$CenterContainer/Window/TimeLabel
)

@onready var left_arrow: Button = (
	$CenterContainer/Window/LeftArrow
)

@onready var right_arrow: Button = (
	$CenterContainer/Window/RightArrow
)

@onready var confirm_button: Button = (
	$CenterContainer/Window/ConfirmButton
)

@onready var cancel_button: Button = (
	$CenterContainer/Window/CancelButton
)


var time_manager: TimeManager

var selected_hours: int = 1

var max_available_hours: int = 0


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	# Подключаем кнопки.
	left_arrow.pressed.connect(
		_on_left_pressed
	)

	right_arrow.pressed.connect(
		_on_right_pressed
	)

	confirm_button.pressed.connect(
		_on_confirm_pressed
	)

	cancel_button.pressed.connect(
		_on_cancel_pressed
	)

	# Получаем TimeManager.
	time_manager = get_tree().get_first_node_in_group(
		"time_manager"
	) as TimeManager

	if time_manager == null:

		push_error(
			"[SignUI] TimeManager не найден!"
		)

		max_available_hours = 0

		_update_interface()

		return

	# Определяем, сколько часов осталось до 20:00.
	var remaining_minutes := (
		TimeManager.END_TIME - time_manager.current_minutes
	)

	max_available_hours = mini(
		MAX_HOURS,
		floori(float(remaining_minutes) / 60.0)
	)

	# Начинаем выбор с одного часа.
	if max_available_hours > 0:
		selected_hours = 1
	else:
		selected_hours = 0

	_update_interface()


# --------------------------------------------------
# СТРЕЛКА ВЛЕВО
# --------------------------------------------------

func _on_left_pressed() -> void:

	selected_hours = maxi(
		selected_hours - 1,
		1
	)

	_update_interface()


# --------------------------------------------------
# СТРЕЛКА ВПРАВО
# --------------------------------------------------

func _on_right_pressed() -> void:

	selected_hours = mini(
		selected_hours + 1,
		max_available_hours
	)

	_update_interface()


# --------------------------------------------------
# ОБНОВЛЕНИЕ ИНТЕРФЕЙСА
# --------------------------------------------------

func _update_interface() -> void:

	if max_available_hours <= 0:

		time_label.text = "Сегодня уже поздно"

	else:

		if selected_hours == 1:

			time_label.text = "1 час"

		else:

			time_label.text = "%d часа" % selected_hours

	# Ограничиваем стрелки.
	left_arrow.disabled = selected_hours <= 1

	right_arrow.disabled = (
		selected_hours >= max_available_hours
	)

	# Нельзя подтвердить поход без доступного времени.
	confirm_button.disabled = selected_hours <= 0


# --------------------------------------------------
# ПОДТВЕРЖДЕНИЕ
# --------------------------------------------------

func _on_confirm_pressed() -> void:

	if selected_hours <= 0:
		return

	var session := get_tree().get_first_node_in_group(
		"game_session"
	) as GameSession

	if session == null:

		push_error(
			"[SignUI] GameSession не найден!"
		)

		return

	# Передаём выбранное количество часов менеджеру.
	var started := session.scavenging_manager.start_expedition(
		selected_hours
	)

	if not started:

		push_warning(
			"[SignUI] Не удалось начать поход!"
		)


# --------------------------------------------------
# ОТМЕНА
# --------------------------------------------------

func _on_cancel_pressed() -> void:

	InterfaceManager.close_ui()


# --------------------------------------------------
# ESC
# --------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:

	if event.is_action_pressed("ui_cancel"):

		InterfaceManager.close_ui()

		get_viewport().set_input_as_handled()
