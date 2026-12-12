extends Control

@onready var continue_button: Button = \
	$CenterContainer/Window/ContinueButton

@onready var settings_button: Button = \
	$CenterContainer/Window/Settings

@onready var exit_button: Button = \
	$CenterContainer/Window/ExitButton

@onready var game_mode_label: Label = (
	get_node_or_null(
		"CenterContainer/Window/GameModeLabel"
	) as Label
)

const TUTORIAL_SCENE: PackedScene = preload(
	"res://scenes/ui/menu/Tutorial.tscn"
)

@onready var help_button: Button = (
	$CenterContainer/Window/HelpButton
)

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

	help_button.pressed.connect(
		_on_help_pressed
	)

	exit_button.pressed.connect(
		_on_exit_pressed
	)
	
	_update_game_mode_label()


# Продолжить игру.
func _on_continue_pressed() -> void:

	InterfaceManager.close_ui()


# настройки.
func _on_settings_pressed() -> void:

	var main := get_tree().get_first_node_in_group("main")

	if main != null and main.has_method("open_settings"):

		main.open_settings()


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
	if InterfaceManager.current_ui != self:
		return

	if event.is_action_pressed(&"ui_cancel"):

		InterfaceManager.close_ui()

		get_viewport().set_input_as_handled()


# --------------------------------------------------
# ОТОБРАЖЕНИЕ РЕЖИМА ИГРЫ
# --------------------------------------------------

func _update_game_mode_label() -> void:

	if game_mode_label == null:
		return

	var session := get_tree().get_first_node_in_group(
		"game_session"
	) as GameSession

	if session == null:
		game_mode_label.text = ""
		return

	game_mode_label.text = (
		session.get_mode_display_text()
	)


func _on_help_pressed() -> void:

	InterfaceManager.push_ui(
		TUTORIAL_SCENE
	)
