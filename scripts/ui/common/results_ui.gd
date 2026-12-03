extends Control

@onready var you_label: Label = \
	$CenterContainer/Window/You

@onready var result_label: Label = \
	$CenterContainer/Window/ResultLabel

@onready var choice_button: Button = \
	$CenterContainer/Window/ChoiceButton


var background: ColorRect
var is_victory: bool = false


func _ready() -> void:

	# Экран работает даже при паузе игры.
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	# Растягиваем экран на всё окно.
	set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	# Создаём чёрный фон программно.
	background = ColorRect.new()
	background.name = "Background"

	background.color = Color(0, 0, 0, 0)

	background.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	background.mouse_filter = Control.MOUSE_FILTER_IGNORE

	add_child(background)
	move_child(background, 0)

	# Подготавливаем надписи.
	you_label.modulate.a = 0.0
	result_label.modulate.a = 0.0

	# Подготавливаем кнопку.
	choice_button.modulate.a = 0.0
	choice_button.disabled = true

	choice_button.pressed.connect(
		_on_choice_button_pressed
	)


# Получаем результат игры.
func setup(payload: Variant) -> void:

	if payload is Dictionary:

		is_victory = bool(
			payload.get("won", false)
		)

	# Первая надпись.
	you_label.text = "ВЫ"

	# Результат.
	if is_victory:

		result_label.text = "ВЫЖИЛИ"
		choice_button.text = "ЗАНОВО"

	else:

		result_label.text = "ЗАМЁРЗЛИ"
		choice_button.text = "ВЫЙТИ В МЕНЮ"

	# Запускаем последовательность появления.
	_play_intro()


# Последовательная анимация экрана.
func _play_intro() -> void:

	var tween := create_tween()

	# Анимация работает даже при остановленной игре.
	tween.set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)

	# 1. Появляется чёрный фон.
	tween.tween_property(
		background,
		"color:a",
		1.0,
		1.5
	)

	tween.tween_interval(0.4)

	# 2. Появляется YOU / ВЫ.
	tween.tween_property(
		you_label,
		"modulate:a",
		1.0,
		0.9
	)

	tween.tween_interval(0.5)

	# 3. Появляется результат.
	tween.tween_property(
		result_label,
		"modulate:a",
		1.0,
		1.0
	)

	tween.tween_interval(0.7)

	# 4. Последней появляется кнопка.
	tween.tween_property(
		choice_button,
		"modulate:a",
		1.0,
		0.9
	)

	await tween.finished

	# Разрешаем нажатие только после появления.
	choice_button.disabled = false


# Нажатие кнопки результата.
func _on_choice_button_pressed() -> void:

	var main := get_tree().current_scene

	# Закрываем экран результатов.
	InterfaceManager.close_ui()

	if main == null:
		return

	# Победа — новая игра.
	if is_victory:

		if main.has_method("start_game"):
			main.start_game()

	# Поражение — главное меню.
	else:

		if main.has_method("show_main_menu"):
			main.show_main_menu()
