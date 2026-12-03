extends Control

@onready var continue_button: Button = \
	$CenterContainer/Window/ContinueButton

@onready var settings_button: Button = \
	$CenterContainer/Window/Settings

@onready var exit_button: Button = \
	$CenterContainer/Window/ExitButton


func _ready() -> void:

	# Меню работает во время паузы.
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	# Названия кнопок.
	continue_button.text = "ПРОДОЛЖИТЬ"
	settings_button.text = "НАСТРОЙКИ"
	exit_button.text = "ВЫЙТИ В МЕНЮ"

	# Подключаем кнопки.
	continue_button.pressed.connect(
		_on_continue_pressed
	)

	settings_button.pressed.connect(
		_on_settings_pressed
	)

	exit_button.pressed.connect(
		_on_exit_pressed
	)


# Продолжить игру.
func _on_continue_pressed() -> void:

	InterfaceManager.close_ui()


# Заглушка настроек.
func _on_settings_pressed() -> void:

	print("Настройки пока не реализованы")


# Возврат в главное меню.
func _on_exit_pressed() -> void:

	var main := get_tree().current_scene

	# Закрываем паузу и снимаем остановку игры.
	InterfaceManager.close_ui()

	if main != null and main.has_method("show_main_menu"):

		main.show_main_menu()

	else:

		push_error(
			"Pause: не удалось найти Main или show_main_menu()"
		)


# Повторное нажатие Escape закрывает паузу.
func _unhandled_input(event: InputEvent) -> void:

	if event.is_action_pressed(&"ui_cancel"):

		InterfaceManager.close_ui()

		get_viewport().set_input_as_handled()
