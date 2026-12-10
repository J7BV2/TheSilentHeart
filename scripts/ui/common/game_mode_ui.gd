extends Control


const MODE_ONE_DAY: StringName = &"one_day"
const MODE_ENDLESS: StringName = &"endless"


@onready var unlimited_button: Button = (
	$CenterContainer/Window/UnlimitedModeButton
)

@onready var one_day_button: Button = (
	$CenterContainer/Window/OnedayModeButton
)

@onready var tutorial_button: Button = (
	$CenterContainer/Window/TutorialButton
)

@onready var confirm_button: Button = (
	$CenterContainer/Window/ConfirmButton
)

@onready var cancel_button: Button = (
	$CenterContainer/Window/CancelButton
)


var selected_mode: StringName = MODE_ONE_DAY

var mode_button_group: ButtonGroup


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	# Создаём группу выбора режима.
	mode_button_group = ButtonGroup.new()
	mode_button_group.allow_unpress = false

	unlimited_button.toggle_mode = true
	one_day_button.toggle_mode = true

	unlimited_button.button_group = mode_button_group
	one_day_button.button_group = mode_button_group

	# Кнопка обучения работает как переключатель.
	tutorial_button.toggle_mode = true

	# По умолчанию обучение выключено.
	tutorial_button.button_pressed = false

	# По умолчанию выбран режим одного дня.
	one_day_button.button_pressed = true

	# Подключаем кнопки.
	unlimited_button.pressed.connect(
		_on_unlimited_pressed
	)

	one_day_button.pressed.connect(
		_on_one_day_pressed
	)

	confirm_button.pressed.connect(
		_on_confirm_pressed
	)

	cancel_button.pressed.connect(
		_on_cancel_pressed
	)


# --------------------------------------------------
# ВЫБОР БЕСКОНЕЧНОГО РЕЖИМА
# --------------------------------------------------

func _on_unlimited_pressed() -> void:

	selected_mode = MODE_ENDLESS


# --------------------------------------------------
# ВЫБОР ОДНОГО ДНЯ
# --------------------------------------------------

func _on_one_day_pressed() -> void:

	selected_mode = MODE_ONE_DAY


# --------------------------------------------------
# ПОДТВЕРЖДЕНИЕ
# --------------------------------------------------

func _on_confirm_pressed() -> void:

	var main := get_tree().current_scene

	if main == null:
		return

	if main.has_method("start_game"):

		main.start_game(
			selected_mode,
			tutorial_button.button_pressed
		)


# --------------------------------------------------
# ОТМЕНА
# --------------------------------------------------

func _on_cancel_pressed() -> void:

	InterfaceManager.close_ui(false)


func _unhandled_input(event: InputEvent) -> void:

	if event.is_action_pressed("ui_cancel"):

		InterfaceManager.close_ui(false)

		get_viewport().set_input_as_handled()
