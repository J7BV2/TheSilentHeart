class_name GameSession
extends Node3D

const HOUSE_SCENE: PackedScene = preload(
	"res://scenes/game/levels/Game_House.tscn"
)

const ITEM_PICKUP_SCENE: PackedScene = preload(
	"res://scenes/items/ItemPickup.tscn"
)

const RESULTS_SCENE: PackedScene = preload(
	"res://scenes/ui/menu/Results.tscn"
)

const TUTORIAL_SCENE: PackedScene = preload(
	"res://scenes/ui/menu/Tutorial.tscn"
)

@onready var scavenging_manager: ScavengingManager = (
	$ScavengingManager
)

@onready var location_transition: LocationTransitionController = (
	$LocationTransition
)

@onready var player_control_lock: PlayerControlLock = (
	$Player/ControlLock
)


# --------------------------------------------------
# РЕЖИМЫ ИГРЫ
# --------------------------------------------------

const MODE_ONE_DAY: StringName = &"one_day"
const MODE_ENDLESS: StringName = &"endless"

# Сколько часов горения необходимо для успешной ночи.
const REQUIRED_FIRE_MINUTES: int = 8 * 60


# Текущий режим игры.
var game_mode: StringName = MODE_ONE_DAY

# Номер текущего дня.
var day_number: int = 1

# Защита от повторного запуска перехода между днями.
var is_advancing_day: bool = false


@onready var player: CharacterBody3D = $Player
@onready var level_container: Node3D = $LevelContainer
@onready var time_manager: TimeManager = $TimeManager

var current_level: GameLevel
var result_shown: bool = false
var mobile_controls_enabled: bool = false
var show_tutorial_on_start: bool = false

func _ready() -> void:

	if game_mode != MODE_ONE_DAY and game_mode != MODE_ENDLESS:

		game_mode = MODE_ONE_DAY

	day_number = 1

	ItemRegistry.reset_for_new_game()

	add_to_group("game_session")

	# Сбрасываем печь при запуске новой игры.
	FireplaceState.reset_for_new_game()

	# Подключаем игровое время.
	FireplaceState.bind_time_manager(time_manager)

	if mobile_controls_enabled:
		player.call("enable_mobile_controls")
	
	# Следим за достижением 20:00.
	if not time_manager.day_finished.is_connected(
		_on_day_finished
	):
		time_manager.day_finished.connect(
			_on_day_finished
		)

	# Сбрасываем здоровье.
	player.health_component.reset_for_new_game()

	# Подключаем смерть игрока.
	if not player.health_component.died.is_connected(
		_on_player_died
	):
		player.health_component.died.connect(
			_on_player_died
		)

	change_location(HOUSE_SCENE, &"PlayerStart")

	# Открываем обучение после создания игровой сессии.
	if show_tutorial_on_start:

		call_deferred(
			"_open_initial_tutorial"
		)


func _on_player_died() -> void:

	_show_results(false)


func change_location(
	packed_scene: PackedScene,
	spawn_name: StringName
) -> bool:

	if packed_scene == null:
		push_error("Сцена локации не назначена!")
		return false

	var new_level := packed_scene.instantiate() as GameLevel

	if new_level == null:
		push_error("Не удалось создать локацию или отсутствует GameLevel!")
		return false

	level_container.add_child(new_level)

	var spawn_path := NodePath(
		"SpawnPoints/" + String(spawn_name)
	)

	var spawn := new_level.get_node_or_null(
		spawn_path
	) as Marker3D

	if spawn == null:
		level_container.remove_child(new_level)
		new_level.queue_free()

		push_error("Не найдена точка появления: " + String(spawn_name))
		return false

	if current_level:
		level_container.remove_child(current_level)
		current_level.queue_free()

	current_level = new_level

	# Сообщаем AudioManager, находится ли игрок внутри дома.
	AudioManager.set_fireplace_location_inside(
		new_level.music_track == GameLevel.MusicTrack.HOUSE_INSIDE
	)

	# Выбираем музыку текущей локации.
	match new_level.music_track:

		GameLevel.MusicTrack.HOUSE_INSIDE:
			AudioManager.play_inside_music()

		GameLevel.MusicTrack.HOUSE_OUTSIDE:
			AudioManager.play_outside_music()


	# Перемещаем игрока к точке появления
	player.global_transform = spawn.global_transform
	
	# Меняем размер игрока в зависимости от локации
	player.scale = Vector3.ONE * new_level.player_size

	player.velocity = Vector3.ZERO
	
	# Сбрасываем физическую интерполяцию после телепортации.
	player.reset_physics_interpolation()
	
	# Восстанавливаем предметы, которые были выброшены
	# именно в эту локацию.
	_restore_dropped_items(new_level)

	return true


func _restore_dropped_items(level: GameLevel) -> void:

	if level.level_id == &"":
		push_warning(
			"[GameSession] У локации не назначен level_id!"
		)
		return

	var saved_items := ItemRegistry.get_dropped_items_for_level(
		level.level_id
	)

	for item_state in saved_items:

		var data := item_state["item_data"] as ItemData


		if data == null:
			continue

		var pickup := ITEM_PICKUP_SCENE.instantiate() as WorldItemPickup

		if pickup == null:
			continue

		pickup.item_data = data
		pickup.unique_instance_id = item_state["unique_id"]
		pickup.current_durability = float(
			item_state.get("current_durability", -1.0)
		)

		# Добавляем предмет в нужную локацию.
		level.add_child(pickup)

		# Восстанавливаем положение и поворот.
		pickup.transform = item_state["level_transform"]

		# Восстанавливаем поворот визуальной модели.
		var visual_root := pickup.get_node("VisualRoot") as Node3D

		visual_root.transform = item_state["visual_transform"]

		print(
			"[GameSession] Восстановлен предмет: ",
			pickup.unique_instance_id,
			" в локации: ",
			level.level_id
		)


func _on_day_finished() -> void:

	if result_shown or is_advancing_day:
		return

	# Проверяем, хватает ли топлива на ночь.
	var has_enough_fire := (
		FireplaceState.is_burning
		and FireplaceState.remaining_burn_minutes
		>= REQUIRED_FIRE_MINUTES
	)

	# БЕСКОНЕЧНЫЙ РЕЖИМ.
	if game_mode == MODE_ENDLESS:

		if has_enough_fire:

			_advance_to_next_day()

		else:

			_show_results(false)

		return

	# РЕЖИМ ОДНОГО ДНЯ.
	_show_results(has_enough_fire)


# --------------------------------------------------
# ПЕРЕХОД НА СЛЕДУЮЩИЙ ДЕНЬ
# --------------------------------------------------

func _advance_to_next_day() -> void:

	if is_advancing_day or result_shown:
		return

	is_advancing_day = true

	print(
		"[GameSession] Переход на следующий день. День: ",
		day_number + 1
	)

	# Останавливаем игровые часы.
	time_manager.is_running = false

	# Замораживаем игрока на время перехода.
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)

	# Симулируем ночное горение.
	var night_consumed := FireplaceState.consume_burn_minutes(
		REQUIRED_FIRE_MINUTES
	)

	if not night_consumed:

		is_advancing_day = false
		_show_results(false)

		return

	# Возвращаем игрока домой.
	# ItemRegistry при этом НЕ сбрасывается.
	var moved_to_house := change_location(
		HOUSE_SCENE,
		&"PlayerStart"
	)

	if not moved_to_house:

		is_advancing_day = false
		_show_results(false)

		return

	# Восстанавливаем здоровье после ночи.
	player.health_component.reset_for_new_day()

	# Увеличиваем номер дня.
	day_number += 1

	# Возобновляем физику игрока.
	player.set_physics_process(true)

	# Устанавливаем 08:00 и запускаем время.
	time_manager.start_new_day()

	is_advancing_day = false

	print(
		"[GameSession] Начался день ",
		day_number
	)


func _show_results(won: bool) -> void:

	if result_shown:
		return

	result_shown = true

	print(
		"[GameSession] Завершение игры. Победа: ",
		won
	)

	# Завершаем поход, если он активен.
	if is_instance_valid(scavenging_manager):
		scavenging_manager.cancel_expedition()

	# Останавливаем время.
	time_manager.is_running = false

	# Останавливаем игрока.
	player.velocity = Vector3.ZERO
	player.set_physics_process(false)

	# Открываем результаты.
	call_deferred(
		"_open_results_ui",
		won
	)


func _open_results_ui(won: bool) -> void:

	print("[GameSession] Открываем Results")

	# Закрываем предыдущее окно.
	if is_instance_valid(InterfaceManager.current_ui):

		InterfaceManager.close_ui()

	# Открываем результаты.
	InterfaceManager.open_ui(
		RESULTS_SCENE,
		{
			"won": won,

			"game_mode": game_mode,

			"day_number": day_number
		}
	)

	# Проверяем, создался ли интерфейс.
	if not is_instance_valid(InterfaceManager.current_ui):

		push_error(
			"[GameSession] Не удалось открыть Results!"
		)

func _exit_tree() -> void:
	AudioManager.set_fireplace_location_inside(false)


# --------------------------------------------------
# ИНФОРМАЦИЯ О РЕЖИМЕ
# --------------------------------------------------

func get_mode_display_text() -> String:

	if game_mode == MODE_ENDLESS:

		return "БЕСКОНЕЧНЫЙ РЕЖИМ — ДЕНЬ %d" % day_number

	return "РЕЖИМ: ОДИН ДЕНЬ"


func _open_initial_tutorial() -> void:

	if not is_inside_tree():
		return

	InterfaceManager.push_ui(
		TUTORIAL_SCENE
	)
