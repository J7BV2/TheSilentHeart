extends Control


const BACKGROUND_PATH := "res://assets/ui/menu/Settings/Background.png"

const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080)
]


var tabs: TabContainer
var window: Control


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	_build_interface()


func _build_interface() -> void:

	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	window = Control.new()
	window.custom_minimum_size = Vector2(908, 520)
	center.add_child(window)


	# ФОН

	var background := TextureRect.new()
	background.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	background.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	background.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED

	if ResourceLoader.exists(BACKGROUND_PATH):
		background.texture = load(BACKGROUND_PATH)
	else:
		push_warning("Settings: Background.png не найден.")

	window.add_child(background)


	# КОНТЕНТ

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	margin.add_theme_constant_override("margin_left", 75)
	margin.add_theme_constant_override("margin_right", 75)
	margin.add_theme_constant_override("margin_top", 35)
	margin.add_theme_constant_override("margin_bottom", 30)

	window.add_child(margin)


	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 10)
	margin.add_child(layout)


	# ЗАГОЛОВОК

	var header := HBoxContainer.new()
	layout.add_child(header)

	var title := Label.new()
	title.text = "НАСТРОЙКИ"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 28)
	header.add_child(title)


	var close_button := Button.new()
	close_button.text = "X"
	close_button.pressed.connect(_on_close_pressed)
	header.add_child(close_button)


	# ВКЛАДКИ

	tabs = TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	layout.add_child(tabs)


	# ВКЛАДКА ЗВУКА

	var sound_tab := _create_tab("Звук")
	tabs.add_child(sound_tab)

	create_audio_settings(sound_tab)


	# ВКЛАДКА ЭКРАНА — ТОЛЬКО ПК

	var main := get_tree().get_first_node_in_group("main")
	var is_mobile := false

	if main != null:
		is_mobile = main.is_mobile_platform

	if not is_mobile:

		var screen_tab := _create_tab("Экран")
		tabs.add_child(screen_tab)

		_create_pc_screen_settings(screen_tab)


	# ВКЛАДКА УПРАВЛЕНИЯ

	var controls_tab := _create_tab("Управление")
	tabs.add_child(controls_tab)

	if is_mobile:
		_create_mobile_controls(controls_tab)
	else:
		_create_pc_controls(controls_tab)


	# СБРОС

	var footer := HBoxContainer.new()
	footer.alignment = BoxContainer.ALIGNMENT_CENTER
	layout.add_child(footer)

	var reset_button := Button.new()
	reset_button.text = "СБРОСИТЬ НАСТРОЙКИ"
	reset_button.pressed.connect(_on_reset_pressed)
	footer.add_child(reset_button)


func _create_tab(tab_name: String) -> VBoxContainer:

	var tab := VBoxContainer.new()
	tab.name = tab_name
	tab.add_theme_constant_override("separation", 12)

	return tab


# ==================================================
# ОБЩИЕ НАСТРОЙКИ ЗВУКА
# ==================================================

func create_audio_settings(parent: Control) -> void:

	_add_slider(
		parent,
		"Громкость музыки",
		0.0,
		100.0,
		SettingsManager.ambient_volume * 100.0,
		func(value: float):
			SettingsManager.set_ambient_volume(value / 100.0)
	)

	_add_check(
		parent,
		"Отключить музыку",
		SettingsManager.ambient_muted,
		func(value: bool):
			SettingsManager.set_ambient_muted(value)
	)
	_add_slider(
		parent,
		"Громкость звуков",
		0.0,
		100.0,
		SettingsManager.sounds_volume * 100.0,
		func(value: float):
			SettingsManager.set_sounds_volume(value / 100.0)
	)

	_add_check(
		parent,
		"Отключить звуковые эффекты",
		SettingsManager.sounds_muted,
		func(value: bool):
			SettingsManager.set_sounds_muted(value)
	)


# ==================================================
# НАСТРОЙКИ ЭКРАНА ПК
# ==================================================

func _create_pc_screen_settings(parent: Control) -> void:

	_add_check(
		parent,
		"Вертикальная синхронизация",
		SettingsManager.vsync_enabled,
		func(value: bool):
			SettingsManager.vsync_enabled = value
			SettingsManager.apply_display_settings()
			SettingsManager.save_settings()
	)


	_add_check(
		parent,
		"Полноэкранный режим",
		SettingsManager.fullscreen_enabled,
		func(value: bool):
			SettingsManager.fullscreen_enabled = value
			SettingsManager.apply_display_settings()
			SettingsManager.save_settings()
	)


	var resolution_row := HBoxContainer.new()
	parent.add_child(resolution_row)

	var resolution_label := Label.new()
	resolution_label.text = "Разрешение"
	resolution_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	resolution_row.add_child(resolution_label)

	var resolution_option := OptionButton.new()

	var selected_index := 0

	for i in range(RESOLUTIONS.size()):

		var resolution := RESOLUTIONS[i]

		resolution_option.add_item(
			"%d × %d" % [resolution.x, resolution.y]
		)

		if resolution == SettingsManager.resolution:
			selected_index = i

	resolution_option.select(selected_index)

	resolution_option.item_selected.connect(
		func(index: int):

			SettingsManager.resolution = RESOLUTIONS[index]

			SettingsManager.apply_display_settings()
			SettingsManager.save_settings()
	)

	resolution_row.add_child(resolution_option)


	_add_check(
		parent,
		"Показывать FPS",
		SettingsManager.pc_show_fps,
		func(value: bool):
			SettingsManager.pc_show_fps = value
			SettingsManager.save_settings()
	)


# ==================================================
# УПРАВЛЕНИЕ НА ПК
# ==================================================

func _create_pc_controls(parent: Control) -> void:

	_add_slider(
		parent,
		"Чувствительность мыши",
		0.5,
		2.0,
		SettingsManager.mouse_sensitivity_multiplier,
		func(value: float):
			SettingsManager.mouse_sensitivity_multiplier = value
			SettingsManager.save_settings()
	)

# ==================================================
# УПРАВЛЕНИЕ НА МОБИЛЬНОМ УСТРОЙСТВЕ
# ==================================================

func _create_mobile_controls(parent: Control) -> void:

	_add_slider(
		parent,
		"Чувствительность камеры",
		0.5,
		2.0,
		SettingsManager.touch_sensitivity_multiplier,
		func(value: float):
			SettingsManager.touch_sensitivity_multiplier = value
			SettingsManager.save_settings()
	)


	_add_slider(
		parent,
		"Прозрачность кнопок",
		0.1,
		1.0,
		SettingsManager.mobile_buttons_opacity,
		func(value: float):

			SettingsManager.mobile_buttons_opacity = value
			SettingsManager.save_settings()

			var overlay := get_tree().get_first_node_in_group(
				"mobile_overlay"
			) as MobileOverlay
			
			if overlay != null:
				overlay.apply_buttons_opacity()
	)


	_add_check(
		parent,
		"Показывать FPS",
		SettingsManager.mobile_show_fps,
		func(value: bool):
			SettingsManager.mobile_show_fps = value
			SettingsManager.save_settings()
	)


# ==================================================
# СОЗДАНИЕ ПОЛЗУНКА
# ==================================================

func _add_slider(
	parent: Control,
	title_text: String,
	minimum: float,
	maximum: float,
	initial_value: float,
	callback: Callable
) -> void:

	var row := VBoxContainer.new()
	parent.add_child(row)

	var label := Label.new()
	label.text = title_text
	row.add_child(label)

	var slider := HSlider.new()

	slider.min_value = minimum
	slider.max_value = maximum
	slider.step = 0.05
	slider.value = initial_value

	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL

	slider.value_changed.connect(callback)

	row.add_child(slider)


# ==================================================
# СОЗДАНИЕ ПЕРЕКЛЮЧАТЕЛЯ
# ==================================================

func _add_check(
	parent: Control,
	title_text: String,
	initial_value: bool,
	callback: Callable
) -> void:

	var check := CheckButton.new()

	check.text = title_text
	check.button_pressed = initial_value

	check.toggled.connect(callback)

	parent.add_child(check)


# ==================================================
# ЗАКРЫТИЕ ОКНА
# ==================================================

func _on_close_pressed() -> void:

	InterfaceManager.pop_ui()


func _on_reset_pressed() -> void:

	SettingsManager.reset_defaults()

	InterfaceManager.pop_ui()


func _unhandled_input(event: InputEvent) -> void:

	if InterfaceManager.current_ui != self:
		return

	if event.is_action_pressed("ui_cancel"):

		InterfaceManager.pop_ui()

		get_viewport().set_input_as_handled()
