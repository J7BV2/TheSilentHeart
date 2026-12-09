extends Node


const SETTINGS_PATH := "user://settings.cfg"


# ==================================================
# НАСТРОЙКИ ЗВУКА
# ==================================================

var ambient_volume: float = 0.8
var ambient_muted: bool = false

var sounds_volume: float = 0.8
var sounds_muted: bool = false


# ==================================================
# НАСТРОЙКИ ПК
# ==================================================

var vsync_enabled: bool = false
var fullscreen_enabled: bool = false

var resolution: Vector2i = Vector2i(1920, 1080)

var pc_show_fps: bool = false

var mouse_sensitivity_multiplier: float = 1.0



# ==================================================
# НАСТРОЙКИ МОБИЛЬНОГО УСТРОЙСТВА
# ==================================================

var mobile_show_fps: bool = false

var touch_sensitivity_multiplier: float = 1.0

var mobile_buttons_opacity: float = 0.8


# ==================================================
# ЗАГРУЗКА И СОХРАНЕНИЕ
# ==================================================

func _ready() -> void:

	load_settings()
	apply_audio_settings()


func load_settings() -> void:

	var config := ConfigFile.new()

	var error := config.load(SETTINGS_PATH)

	if error != OK:
		return


 # ЗВУК

	ambient_volume = config.get_value(
		"audio",
		"ambient_volume",
		0.8
	)

	ambient_muted = config.get_value(
		"audio",
		"ambient_muted",
		false
	)

	sounds_volume = config.get_value(
		"audio",
		"sounds_volume",
		0.8
	)

	sounds_muted = config.get_value(
		"audio",
		"sounds_muted",
		false
	)


 # ПК

	vsync_enabled = config.get_value(
		"pc",
		"vsync_enabled",
		false
	)

	fullscreen_enabled = config.get_value(
		"pc",
		"fullscreen_enabled",
		false
	)

	resolution = config.get_value(
		"pc",
		"resolution",
		Vector2i(1920, 1080)
	)

	pc_show_fps = config.get_value(
		"pc",
		"show_fps",
		false
	)

	mouse_sensitivity_multiplier = config.get_value(
		"pc",
		"mouse_sensitivity",
		1.0
	)


 # МОБИЛЬНОЕ УСТРОЙСТВО

	mobile_show_fps = config.get_value(
		"mobile",
		"show_fps",
		false
	)

	touch_sensitivity_multiplier = config.get_value(
		"mobile",
		"touch_sensitivity",
		1.0
	)

	mobile_buttons_opacity = config.get_value(
		"mobile",
		"buttons_opacity",
		0.8
	)


func save_settings() -> void:

	var config := ConfigFile.new()


 # ЗВУК

	config.set_value(
		"audio",
		"ambient_volume",
		ambient_volume
	)

	config.set_value(
		"audio",
		"ambient_muted",
		ambient_muted
	)

	config.set_value(
		"audio",
		"sounds_volume",
		sounds_volume
	)

	config.set_value(
		"audio",
		"sounds_muted",
		sounds_muted
	)


 # ПК

	config.set_value(
		"pc",
		"vsync_enabled",
		vsync_enabled
	)

	config.set_value(
		"pc",
		"fullscreen_enabled",
		fullscreen_enabled
	)

	config.set_value(
		"pc",
		"resolution",
		resolution
	)

	config.set_value(
		"pc",
		"show_fps",
		pc_show_fps
	)

	config.set_value(
		"pc",
		"mouse_sensitivity",
		mouse_sensitivity_multiplier
	)


 # МОБИЛЬНОЕ УСТРОЙСТВО

	config.set_value(
		"mobile",
		"show_fps",
		mobile_show_fps
	)

	config.set_value(
		"mobile",
		"touch_sensitivity",
		touch_sensitivity_multiplier
	)

	config.set_value(
		"mobile",
		"buttons_opacity",
		mobile_buttons_opacity
	)


	var error := config.save(SETTINGS_PATH)

	if error != OK:
		push_error("SettingsManager: не удалось сохранить настройки.")


# ==================================================
# ПРИМЕНЕНИЕ ЗВУКА
# ==================================================

func apply_audio_settings() -> void:

	var ambient_bus := AudioServer.get_bus_index("Ambient")
	var sounds_bus := AudioServer.get_bus_index("SFX")

	if ambient_bus == -1:
		push_warning("SettingsManager: шина Ambient не найдена.")
	else:
		AudioServer.set_bus_volume_linear(
			ambient_bus,
			ambient_volume
		)

		AudioServer.set_bus_mute(
			ambient_bus,
			ambient_muted
		)
	if sounds_bus == -1:
		push_warning("SettingsManager: шина SFX не найдена.")
	else:
		AudioServer.set_bus_volume_linear(
			sounds_bus,
			sounds_volume
		)

		AudioServer.set_bus_mute(
			sounds_bus,
			sounds_muted
		)


func set_ambient_volume(value: float) -> void:

	ambient_volume = clampf(value, 0.0, 1.0)

	apply_audio_settings()
	save_settings()


func set_sounds_volume(value: float) -> void:

	sounds_volume = clampf(value, 0.0, 1.0)

	apply_audio_settings()
	save_settings()


func set_ambient_muted(value: bool) -> void:

	ambient_muted = value

	apply_audio_settings()
	save_settings()


func set_sounds_muted(value: bool) -> void:

	sounds_muted = value

	apply_audio_settings()
	save_settings()


# ==================================================
# ПРИМЕНЕНИЕ НАСТРОЕК ЭКРАНА
# ==================================================

func apply_display_settings() -> void:

	if vsync_enabled:
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_ENABLED
		)
	else:
		DisplayServer.window_set_vsync_mode(
			DisplayServer.VSYNC_DISABLED
		)


	if fullscreen_enabled:

		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_FULLSCREEN
		)

	else:

		DisplayServer.window_set_mode(
			DisplayServer.WINDOW_MODE_WINDOWED
		)

		DisplayServer.window_set_size(resolution)


# ==================================================
# СБРОС НАСТРОЕК
# ==================================================

func reset_defaults() -> void:

	ambient_volume = 0.8
	ambient_muted = false

	sounds_volume = 0.8
	sounds_muted = false

	vsync_enabled = false
	fullscreen_enabled = false

	resolution = Vector2i(1920, 1080)

	pc_show_fps = false
	mouse_sensitivity_multiplier = 1.0

	mobile_show_fps = false
	touch_sensitivity_multiplier = 1.0
	mobile_buttons_opacity = 0.8

	apply_audio_settings()

	var main := get_tree().get_first_node_in_group("main")

	if main != null and not main.is_mobile_platform:
		apply_display_settings()

	save_settings()
