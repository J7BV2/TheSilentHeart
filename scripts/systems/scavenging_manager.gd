class_name ScavengingManager
extends Node


# Сцена затемнения.
const ACTION_BLACK_SCENE: PackedScene = preload(
	"res://scenes/ui/interactables/ActionBlack.tscn"
)

# Ресурсы предметов.
const AXE_DATA: ItemData = preload(
	"res://resoursces/items/axe.tres"
)

const MATCHES_DATA: ItemData = preload(
	"res://resoursces/items/boxOfMatches.tres"
)


# Максимальная продолжительность похода.
const MAX_EXPEDITION_HOURS: int = 4

# Каждые 30 секунд реального времени происходит поиск.
const SEARCH_INTERVAL_MINUTES: int = 30


@onready var game_session: Node = get_parent()

@onready var time_manager: TimeManager = (
	$"../TimeManager"
)

@onready var inventory: PlayerInventory = (
	$"../Player/InventoryComponent"
)

@onready var player_health: PlayerHealth = (
	$"../Player/HealthComponent"
)


# Активен ли сейчас поход.
var is_expedition_active: bool = false

# Накопленное реальное время.
var search_minutes_accumulator: int = 0

# Генератор случайных чисел.
var rng := RandomNumberGenerator.new()

# История найденных предметов.
var expedition_messages: Array[String] = []


func _ready() -> void:

	# Менеджер должен работать даже при паузе игры.
	# ActionBlack ставит SceneTree на паузу.
	process_mode = Node.PROCESS_MODE_ALWAYS

	rng.randomize()


# --------------------------------------------------
# ЗАПУСК ПОХОДА
# --------------------------------------------------

func start_expedition(hours: int) -> bool:

	if is_expedition_active:
		return false

	# Проверяем выбранное количество часов.
	if hours < 1 or hours > MAX_EXPEDITION_HOURS:
		return false

	if time_manager == null or inventory == null:
		push_error(
			"[ScavengingManager] Не найдены игровые системы!"
		)
		return false

	# Проверяем текущую локацию.
	var current_level := _get_current_level()

	if current_level == null:
		return false

	if current_level.level_id != &"game_outside":
		return false

	# Проверяем, хватает ли времени до 20:00.
	var remaining_minutes := (
		TimeManager.END_TIME - time_manager.current_minutes
	)

	var minutes_to_advance := hours * 60

	if minutes_to_advance > remaining_minutes:
		push_warning(
			"[ScavengingManager] Недостаточно времени до конца дня!"
		)
		return false

	# Проверяем наличие поленницы.
	if _get_woodshed() == null:
		push_error(
			"[ScavengingManager] Не найдена поленница!"
		)
		return false

	# Активируем поход.
	is_expedition_active = true

	search_minutes_accumulator = 0

	expedition_messages.clear()

# Подключаем отслеживание игрового времени.
	if not time_manager.minutes_advanced.is_connected(
		_on_minutes_advanced
	):
		time_manager.minutes_advanced.connect(
			_on_minutes_advanced
		)

	# Отключаем расход HP.
	player_health.set_expedition_protection(true)

	# Продолжительность затемнения:
	var action_duration := clampf(
		float(minutes_to_advance) * 0.15,
		3.0,
		12.0
	)

	# Закрываем окно выбора.
	InterfaceManager.close_ui()

	# Запускаем ActionBlack.
	InterfaceManager.open_ui(
		ACTION_BLACK_SCENE,
		{
			"text": "Ищем ресурсы...",

			"duration": action_duration,

			"minutes_to_advance": minutes_to_advance,

			"advance_time_during_action": true,

			"fade_in": 1.2,

			"fade_out": 1.0,

			"on_completed": Callable(
				self,
				"finish_expedition"
			)
		}
	)

	# Проверяем, действительно ли открылся ActionBlack.
	if not is_instance_valid(InterfaceManager.current_ui):

		cancel_expedition()

		return false

	return true


# --------------------------------------------------
# ОБРАБОТКА ИГРОВОГО ВРЕМЕНИ
# --------------------------------------------------

func _on_minutes_advanced(amount: int) -> void:

	if not is_expedition_active:
		return

	if amount <= 0:
		return

	search_minutes_accumulator += amount

	# Каждые 30 игровых минут проводим поиск.
	while search_minutes_accumulator >= SEARCH_INTERVAL_MINUTES:

		search_minutes_accumulator -= SEARCH_INTERVAL_MINUTES

		_roll_reward()


# --------------------------------------------------
# ГЕНЕРАЦИЯ НАХОДКИ
# --------------------------------------------------

func _roll_reward() -> void:

	var roll := rng.randi_range(1, 100)

	# 5% — топор.
	if roll <= 5:

		_find_axe()

	# 10% — спички.
	elif roll <= 15:

		_find_matches()

	# 40% — поленья.
	elif roll <= 55:

		_find_logs()

	# 45% — ничего.
	else:

		_show_message("Ничего не найдено.")


# --------------------------------------------------
# ПОИСК ТОПОРА
# --------------------------------------------------

func _find_axe() -> void:

	if inventory.add_item(AXE_DATA):

		_show_message("Найден топор!")

	else:

		_show_message(
			"Найден топор, но инвентарь заполнен!"
		)


# --------------------------------------------------
# ПОИСК СПИЧЕК
# --------------------------------------------------

func _find_matches() -> void:

	if inventory.add_item(MATCHES_DATA):

		_show_message("Найдены спички!")

	else:

		_show_message(
			"Найдены спички, но инвентарь заполнен!"
		)


# --------------------------------------------------
# ПОИСК ПОЛЕНЬЕВ
# --------------------------------------------------

func _find_logs() -> void:

	var woodshed := _get_woodshed()

	if woodshed == null:
		return

	# За один поиск находим 2 или 3 полена.
	var found_amount := rng.randi_range(2, 3)

	# Пытаемся положить их в поленницу.
	var added_amount := woodshed.deposit_logs(
		found_amount
	)

	# Поленница полностью заполнена.
	if added_amount == 0:

		_show_message(
			"Поленница заполнена! Максимум — 27 поленьев."
		)

	# Все поленья поместились.
	elif added_amount == found_amount:

		_show_message(
			"Найдено %d полена. Поленница пополнена!" %
			added_amount
		)

	# Поместилась только часть.
	else:

		_show_message(
			"Найдено %d полена, добавлено %d. " %
			[found_amount, added_amount]
			+ "Поленница почти заполнена."
		)


# --------------------------------------------------
# ПОЛУЧЕНИЕ ПОЛЕННИЦЫ
# --------------------------------------------------

func _get_woodshed() -> Woodshed:

	var current_level := _get_current_level()

	if current_level == null:
		return null

	return current_level.get_node_or_null(
		"Interactables/Woodshed"
	) as Woodshed


# --------------------------------------------------
# ПОЛУЧЕНИЕ ТЕКУЩЕЙ ЛОКАЦИИ
# --------------------------------------------------

func _get_current_level() -> GameLevel:

	if game_session == null:
		return null

	return game_session.get(
		"current_level"
	) as GameLevel


# --------------------------------------------------
# СООБЩЕНИЕ ВО ВРЕМЯ ЗАТЕМНЕНИЯ
# --------------------------------------------------

func _show_message(message: String) -> void:

	expedition_messages.append(message)

	var current_ui := InterfaceManager.current_ui

	if not is_instance_valid(current_ui):
		return

	if current_ui.has_method("set_action_message"):

		current_ui.set_action_message(message)


# --------------------------------------------------
# ЗАВЕРШЕНИЕ ПОХОДА
# --------------------------------------------------

func finish_expedition() -> void:

	if not is_expedition_active:
		return

	print("[ScavengingManager] Поход завершён.")

	var summary := _build_expedition_summary()

	cancel_expedition()

	InterfaceManager.show_hint(
		summary,
		6.0
	)


# --------------------------------------------------
# ОТМЕНА / ОЧИСТКА СОСТОЯНИЯ
# --------------------------------------------------

func cancel_expedition() -> void:

	is_expedition_active = false

	search_minutes_accumulator = 0

	# Отключаем отслеживание времени.
	if is_instance_valid(time_manager):

		if time_manager.minutes_advanced.is_connected(
			_on_minutes_advanced
		):
			time_manager.minutes_advanced.disconnect(
				_on_minutes_advanced
			)

	# Возвращаем обычную обработку HP.
	if is_instance_valid(player_health):

		player_health.set_expedition_protection(false)


func _exit_tree() -> void:

	cancel_expedition()


func _build_expedition_summary() -> String:

	var found_messages: Array[String] = []

	for message in expedition_messages:

		if message == "Ничего не найдено.":
			continue

		found_messages.append(message)

	if found_messages.is_empty():

		return "За эту ходку ничего не найдено."

	return (
		"Результаты похода:\n"
		+ "\n".join(found_messages)
	)
