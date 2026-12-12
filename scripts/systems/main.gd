extends Node

const MAIN_MENU: PackedScene = preload(
	"res://scenes/main/Main_Menu.tscn"
)

const GAME_SESSION: PackedScene = preload(
	"res://scenes/game/Game_Session.tscn"
)

const GAME_MODE_SCENE: PackedScene = preload(
	"res://scenes/ui/menu/GameMode.tscn"
)

const AUTHORS_SCENE: PackedScene = preload(
	"res://scenes/ui/menu/Authors.tscn"
)

@export_group("Audio")

@export var music_config: LevelMusicConfig
@export var sounds_config: SoundsConfig

@onready var scene_container: Node = $SceneContainer

var is_mobile_platform := false


func _ready() -> void:
	add_to_group("main")

	is_mobile_platform = (
		OS.has_feature("mobile")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
		or OS.has_feature("linuxbsd")
	)

	AudioManager.set_music_config(music_config)
	AudioManager.set_sounds_config(sounds_config)
	
	if not is_mobile_platform:
		SettingsManager.apply_display_settings()

	show_main_menu()


func _show_scene(
	scene: PackedScene,
	selected_mode: StringName = &"one_day",
	show_tutorial_on_start: bool = false
) -> void:

	for child in scene_container.get_children():

		scene_container.remove_child(child)
		child.queue_free()

	var instance := scene.instantiate()

	# Передаём настройки игровой сессии ДО её добавления в дерево.
	if instance is GameSession:

		var session := instance as GameSession

		session.mobile_controls_enabled = is_mobile_platform
		session.game_mode = selected_mode

		session.show_tutorial_on_start = (
			show_tutorial_on_start
		)

	scene_container.add_child(instance)


func show_main_menu() -> void:

	if is_instance_valid(InterfaceManager.current_ui):
		InterfaceManager.close_ui()

	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	AudioManager.play_main_menu_music()

	_show_scene(MAIN_MENU)


# --------------------------------------------------
# ОТКРЫТИЕ ВЫБОРА РЕЖИМА
# --------------------------------------------------

func open_game_mode() -> void:

	if is_instance_valid(InterfaceManager.current_ui):
		return

	InterfaceManager.open_ui(
		GAME_MODE_SCENE
	)

func open_settings() -> void:
	if is_instance_valid(InterfaceManager.current_ui):
		
		InterfaceManager.push_ui(
			preload("res://scenes/ui/menu/Settings.tscn")
		)

	else:
		
		InterfaceManager.open_ui(
			preload("res://scenes/ui/menu/Settings.tscn")
		)


# --------------------------------------------------
# ОТКРЫТИЕ АВТОРОВ
# --------------------------------------------------

func open_authors() -> void:

	if is_instance_valid(InterfaceManager.current_ui):

		InterfaceManager.push_ui(
			AUTHORS_SCENE
		)

	else:

		InterfaceManager.open_ui(
			AUTHORS_SCENE
		)


func start_game(
	selected_mode: StringName = &"one_day",
	show_tutorial_on_start: bool = false
) -> void:

	if (
		selected_mode != &"one_day"
		and selected_mode != &"endless"
	):
		selected_mode = &"one_day"

	if is_instance_valid(InterfaceManager.current_ui):
		InterfaceManager.close_ui()

	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_show_scene(
		GAME_SESSION,
		selected_mode,
		show_tutorial_on_start
	)
