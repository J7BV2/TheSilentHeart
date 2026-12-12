extends Control


const TOPICS: Dictionary = {
	&"introduction": preload(
		"res://assets/ui/menu/Tutorial/IntroWords.png"
	),
	&"survival": preload(
		"res://assets/ui/menu/Tutorial/SurvivalWords.png"
	),
	&"control": preload(
		"res://assets/ui/menu/Tutorial/ControlWords.png"
	),
	&"hud": preload(
		"res://assets/ui/menu/Tutorial/HudWords.png"
	),
	&"possibilities": preload(
		"res://assets/ui/menu/Tutorial/PossibilitiesWords.png"
	),
	&"unlimited": preload(
		"res://assets/ui/menu/Tutorial/UnlimitedModeWords.png"
	)
}


@onready var window: Control = (
	$CenterContainer/Window
)

@onready var introduction_button: Button = (
	$CenterContainer/Window/SectionList/IntroductionButton
)

@onready var survival_button: Button = (
	$CenterContainer/Window/SectionList/SurvivalButton
)

@onready var control_button: Button = (
	$CenterContainer/Window/SectionList/ControlButton
)

@onready var hud_button: Button = (
	$CenterContainer/Window/SectionList/HudButton
)

@onready var possibilities_button: Button = (
	$CenterContainer/Window/SectionList/PossibilitiesButton
)

@onready var unlimited_button: Button = (
	$CenterContainer/Window/SectionList/UnlimitedModeButton
)

@onready var scroll_container: ScrollContainer = (
	$CenterContainer/Window/WordsScroll
)

@onready var words_texture: TextureRect = (
	$CenterContainer/Window/WordsScroll/WordsTexture
)

@onready var cancel_button: Button = (
	$CenterContainer/Window/CancelButton
)


var _closing := false


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	# Подключаем разделы.

	introduction_button.pressed.connect(
		_show_topic.bind(&"introduction")
	)

	survival_button.pressed.connect(
		_show_topic.bind(&"survival")
	)

	control_button.pressed.connect(
		_show_topic.bind(&"control")
	)

	hud_button.pressed.connect(
		_show_topic.bind(&"hud")
	)

	possibilities_button.pressed.connect(
		_show_topic.bind(&"possibilities")
	)

	unlimited_button.pressed.connect(
		_show_topic.bind(&"unlimited")
	)

	cancel_button.pressed.connect(
		_close_tutorial
	)

	# Настраиваем прокрутку.

	scroll_container.horizontal_scroll_mode = (
		ScrollContainer.SCROLL_MODE_DISABLED
	)

	scroll_container.vertical_scroll_mode = (
		ScrollContainer.SCROLL_MODE_AUTO
	)

	words_texture.expand_mode = (
		TextureRect.EXPAND_IGNORE_SIZE
	)

	words_texture.stretch_mode = (
		TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	)

	words_texture.size_flags_horizontal = (
		Control.SIZE_EXPAND_FILL
	)

	words_texture.size_flags_vertical = (
		Control.SIZE_SHRINK_BEGIN
	)

	words_texture.mouse_filter = (
		Control.MOUSE_FILTER_IGNORE
	)

	scroll_container.resized.connect(
		_fit_words_texture
	)

	# Первоначально показываем введение.

	_show_topic(&"introduction")


# --------------------------------------------------
# ОТОБРАЖЕНИЕ РАЗДЕЛА
# --------------------------------------------------

func _show_topic(topic_id: StringName) -> void:

	var topic_texture := (
		TOPICS.get(topic_id) as Texture2D
	)

	if topic_texture == null:
		push_warning(
			"Tutorial: неизвестный раздел " + String(topic_id)
		)
		return

	words_texture.texture = topic_texture

	# Пересчитываем размеры изображения.
	call_deferred("_fit_words_texture")

	# Возвращаем прокрутку наверх.
	scroll_container.scroll_vertical = 0


# --------------------------------------------------
# АВТОМАТИЧЕСКОЕ МАСШТАБИРОВАНИЕ
# --------------------------------------------------

func _fit_words_texture() -> void:

	var texture := words_texture.texture

	if texture == null:
		return

	var available_width := (
		scroll_container.size.x
		- scroll_container.get_v_scroll_bar()
		.get_combined_minimum_size().x
	)

	if available_width <= 0.0:
		return

	var aspect_ratio := (
		float(texture.get_height())
		/ float(texture.get_width())
	)

	var calculated_height := (
		available_width * aspect_ratio
	)

	words_texture.custom_minimum_size = Vector2(
		available_width,
		calculated_height
	)


# --------------------------------------------------
# ЗАКРЫТИЕ
# --------------------------------------------------

func _close_tutorial() -> void:

	if _closing:
		return

	_closing = true

	InterfaceManager.pop_ui(true)


func _unhandled_input(event: InputEvent) -> void:

	if event.is_action_pressed(&"ui_cancel"):

		_close_tutorial()

		get_viewport().set_input_as_handled()
