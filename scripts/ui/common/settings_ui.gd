extends Control


const RESOLUTIONS: Array[Vector2i] = [
	Vector2i(1280, 720),
	Vector2i(1600, 900),
	Vector2i(1920, 1080)
]


@onready var tabs: TabContainer = $CenterContainer/Window/ContentMargin/Layout/Tabs

@onready var audio_tab: Control = $CenterContainer/Window/ContentMargin/Layout/Tabs/AudioTab
@onready var display_tab: Control = $CenterContainer/Window/ContentMargin/Layout/Tabs/DisplayTab
@onready var pc_controls_tab: Control = $CenterContainer/Window/ContentMargin/Layout/Tabs/PCControlsTab
@onready var mobile_controls_tab: Control = $CenterContainer/Window/ContentMargin/Layout/Tabs/MobileControlsTab

@onready var ambient_volume_slider: HSlider = $CenterContainer/Window/ContentMargin/Layout/Tabs/AudioTab/AmbientVolumeSlider
@onready var ambient_muted_check: CheckButton = $CenterContainer/Window/ContentMargin/Layout/Tabs/AudioTab/AmbientMutedCheck
@onready var sounds_volume_slider: HSlider = $CenterContainer/Window/ContentMargin/Layout/Tabs/AudioTab/SoundsVolumeSlider
@onready var sounds_muted_check: CheckButton = $CenterContainer/Window/ContentMargin/Layout/Tabs/AudioTab/SoundsMutedCheck

@onready var vsync_check: CheckButton = $CenterContainer/Window/ContentMargin/Layout/Tabs/DisplayTab/VsyncCheck
@onready var fullscreen_check: CheckButton = $CenterContainer/Window/ContentMargin/Layout/Tabs/DisplayTab/FullscreenCheck
@onready var resolution_option: OptionButton = $CenterContainer/Window/ContentMargin/Layout/Tabs/DisplayTab/ResolutionRow/ResolutionOption
@onready var pc_show_fps_check: CheckButton = $CenterContainer/Window/ContentMargin/Layout/Tabs/DisplayTab/PCShowFpsCheck

@onready var mouse_sensitivity_slider: HSlider = $CenterContainer/Window/ContentMargin/Layout/Tabs/PCControlsTab/MouseSensitivitySlider

@onready var touch_sensitivity_slider: HSlider = $CenterContainer/Window/ContentMargin/Layout/Tabs/MobileControlsTab/TouchSensitivitySlider
@onready var buttons_opacity_slider: HSlider = $CenterContainer/Window/ContentMargin/Layout/Tabs/MobileControlsTab/ButtonsOpacitySlider
@onready var mobile_show_fps_check: CheckButton = $CenterContainer/Window/ContentMargin/Layout/Tabs/MobileControlsTab/MobileShowFpsCheck

@onready var close_button: Button = $CenterContainer/Window/ContentMargin/Layout/Header/CloseButton
@onready var reset_button: Button = $CenterContainer/Window/ContentMargin/Layout/Footer/ResetButton

var _is_mobile_platform: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	_is_mobile_platform = _detect_mobile_platform()
	_configure_platform_tabs()
	_populate_resolution_options()
	_refresh_controls()
	_connect_signals()


# ==================================================
# НАСТРОЙКА ВКЛАДОК
# ==================================================

func _detect_mobile_platform() -> bool:
	var main_node := get_tree().get_first_node_in_group("main")

	if main_node != null:
		return bool(main_node.get("is_mobile_platform"))

	return (
		OS.has_feature("mobile")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
		or OS.has_feature("linuxbsd")
	)


func _configure_platform_tabs() -> void:
	display_tab.visible = not _is_mobile_platform
	pc_controls_tab.visible = not _is_mobile_platform
	mobile_controls_tab.visible = _is_mobile_platform

	# Меняем только подписи вкладок; сами узлы уже находятся в сцене.
	_set_tab_title(audio_tab, "Звук")
	_set_tab_title(mobile_controls_tab, "Мобильное управление")

	if _is_mobile_platform:
		_set_tab_title(mobile_controls_tab, "Управление")
	else:
		_set_tab_title(display_tab, "Экран")
		_set_tab_title(pc_controls_tab, "Управление")


func _set_tab_title(tab: Control, title: String) -> void:
	var tab_index := tabs.get_tab_idx_from_control(tab)
	if tab_index >= 0:
		tabs.set_tab_title(tab_index, title)


func _populate_resolution_options() -> void:
	resolution_option.clear()

	for resolution in RESOLUTIONS:
		resolution_option.add_item(
			"%d × %d" % [resolution.x, resolution.y]
		)


# ==================================================
# ПРИВЯЗКА ЗНАЧЕНИЙ К SETTINGS MANAGER
# ==================================================

func _refresh_controls() -> void:
	_set_range_value(
		ambient_volume_slider,
		SettingsManager.ambient_volume * 100.0
	)
	_set_button_value(
		ambient_muted_check,
		SettingsManager.ambient_muted
	)

	_set_range_value(
		sounds_volume_slider,
		SettingsManager.sounds_volume * 100.0
	)
	_set_button_value(
		sounds_muted_check,
		SettingsManager.sounds_muted
	)

	_set_button_value(vsync_check, SettingsManager.vsync_enabled)
	_set_button_value(
		fullscreen_check,
		SettingsManager.fullscreen_enabled
	)
	_set_button_value(
		pc_show_fps_check,
		SettingsManager.pc_show_fps
	)

	_set_range_value(
		mouse_sensitivity_slider,
		SettingsManager.mouse_sensitivity_multiplier
	)

	_set_range_value(
		touch_sensitivity_slider,
		SettingsManager.touch_sensitivity_multiplier
	)
	_set_range_value(
		buttons_opacity_slider,
		SettingsManager.mobile_buttons_opacity
	)
	_set_button_value(
		mobile_show_fps_check,
		SettingsManager.mobile_show_fps
	)

	var selected_index := RESOLUTIONS.find(SettingsManager.resolution)
	if selected_index < 0:
		selected_index = 0

	resolution_option.set_block_signals(true)
	resolution_option.select(selected_index)
	resolution_option.set_block_signals(false)


func _set_range_value(slider: Range, value: float) -> void:
	slider.set_block_signals(true)
	slider.value = value
	slider.set_block_signals(false)


func _set_button_value(button: BaseButton, value: bool) -> void:
	button.set_block_signals(true)
	button.button_pressed = value
	button.set_block_signals(false)


func _connect_signals() -> void:
	close_button.pressed.connect(_on_close_pressed)
	reset_button.pressed.connect(_on_reset_pressed)

	ambient_volume_slider.value_changed.connect(
		_on_ambient_volume_changed
	)
	ambient_muted_check.toggled.connect(
		_on_ambient_muted_toggled
	)
	sounds_volume_slider.value_changed.connect(
		_on_sounds_volume_changed
	)
	sounds_muted_check.toggled.connect(
		_on_sounds_muted_toggled
	)

	vsync_check.toggled.connect(_on_vsync_toggled)
	fullscreen_check.toggled.connect(_on_fullscreen_toggled)
	resolution_option.item_selected.connect(
		_on_resolution_selected
	)
	pc_show_fps_check.toggled.connect(_on_pc_show_fps_toggled)

	mouse_sensitivity_slider.value_changed.connect(
		_on_mouse_sensitivity_changed
	)

	touch_sensitivity_slider.value_changed.connect(
		_on_touch_sensitivity_changed
	)
	buttons_opacity_slider.value_changed.connect(
		_on_buttons_opacity_changed
	)
	mobile_show_fps_check.toggled.connect(
		_on_mobile_show_fps_toggled
	)


# ==================================================
# ЗВУК
# ==================================================

func _on_ambient_volume_changed(value: float) -> void:
	SettingsManager.set_ambient_volume(value / 100.0)


func _on_ambient_muted_toggled(value: bool) -> void:
	SettingsManager.set_ambient_muted(value)


func _on_sounds_volume_changed(value: float) -> void:
	SettingsManager.set_sounds_volume(value / 100.0)


func _on_sounds_muted_toggled(value: bool) -> void:
	SettingsManager.set_sounds_muted(value)


# ==================================================
# ЭКРАН
# ==================================================

func _on_vsync_toggled(value: bool) -> void:
	SettingsManager.vsync_enabled = value
	SettingsManager.apply_display_settings()
	SettingsManager.save_settings()


func _on_fullscreen_toggled(value: bool) -> void:
	SettingsManager.fullscreen_enabled = value
	SettingsManager.apply_display_settings()
	SettingsManager.save_settings()


func _on_resolution_selected(index: int) -> void:
	if index < 0 or index >= RESOLUTIONS.size():
		return

	SettingsManager.resolution = RESOLUTIONS[index]
	SettingsManager.apply_display_settings()
	SettingsManager.save_settings()


func _on_pc_show_fps_toggled(value: bool) -> void:
	SettingsManager.pc_show_fps = value
	SettingsManager.save_settings()


# ==================================================
# УПРАВЛЕНИЕ НА ПК
# ==================================================

func _on_mouse_sensitivity_changed(value: float) -> void:
	SettingsManager.mouse_sensitivity_multiplier = value
	SettingsManager.save_settings()


# ==================================================
# УПРАВЛЕНИЕ НА МОБИЛЬНОМ УСТРОЙСТВЕ
# ==================================================

func _on_touch_sensitivity_changed(value: float) -> void:
	SettingsManager.touch_sensitivity_multiplier = value
	SettingsManager.save_settings()


func _on_buttons_opacity_changed(value: float) -> void:
	SettingsManager.mobile_buttons_opacity = value
	SettingsManager.save_settings()
	_apply_mobile_overlay_opacity()


func _on_mobile_show_fps_toggled(value: bool) -> void:
	SettingsManager.mobile_show_fps = value
	SettingsManager.save_settings()


func _apply_mobile_overlay_opacity() -> void:
	var overlay := get_tree().get_first_node_in_group(
		"mobile_overlay"
	) as MobileOverlay

	if overlay != null:
		overlay.apply_buttons_opacity()


# ==================================================
# ЗАКРЫТИЕ И СБРОС
# ==================================================

func _on_close_pressed() -> void:
	InterfaceManager.pop_ui()


func _on_reset_pressed() -> void:
	SettingsManager.reset_defaults()
	_apply_mobile_overlay_opacity()
	InterfaceManager.pop_ui()


func _unhandled_input(event: InputEvent) -> void:
	if InterfaceManager.current_ui != self:
		return

	if event.is_action_pressed("ui_cancel"):
		InterfaceManager.pop_ui()
		get_viewport().set_input_as_handled()
