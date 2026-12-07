extends Node

const MAIN_MENU: PackedScene = preload(
	"res://scenes/main/Main_Menu.tscn"
)

const GAME_SESSION: PackedScene = preload(
	"res://scenes/game/Game_Session.tscn"
)

@export_group("Audio")

@export var music_config: LevelMusicConfig
@export var sounds_config: SoundsConfig

@onready var scene_container: Node = $SceneContainer

var is_mobile_platform := false


func _ready() -> void:

	is_mobile_platform = (
		OS.has_feature("mobile")
		or OS.has_feature("web_android")
		or OS.has_feature("web_ios")
		or OS.has_feature("linuxbsd")
	)

	AudioManager.set_music_config(music_config)
	AudioManager.set_sounds_config(sounds_config)

	show_main_menu()


func _show_scene(scene: PackedScene) -> void:

	for child in scene_container.get_children():
		scene_container.remove_child(child)
		child.queue_free()

	var instance := scene.instantiate()

	# Передаём информацию об устройстве
	# в игровую сессию.
	if instance is GameSession:
		(instance as GameSession).mobile_controls_enabled = is_mobile_platform

	scene_container.add_child(instance)


func show_main_menu() -> void:

	# Показываем курсор в главном меню.
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	AudioManager.play_main_menu_music()

	_show_scene(MAIN_MENU)


func start_game() -> void:

	# Захватываем мышь для игрового процесса.
	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

	_show_scene(GAME_SESSION)
