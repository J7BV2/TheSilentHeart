extends Control

const LOG_DATA: ItemData = preload(
	"res://resoursces/items/log.tres"
)

const CHOPPED_LOG_DATA: ItemData = preload(
	"res://resoursces/items/logs.tres"
)

const ACTION_SCENE: PackedScene = preload(
	"res://scenes/ui/interactables/Action.tscn"
)


@onready var cell: Button = $CenterContainer/Window/Cell

@onready var confirm_button: Button = \
	$CenterContainer/Window/ConfirmButton

@onready var cancel_button: Button = \
	$CenterContainer/Window/CancelButton

@onready var prompt_label: Label = \
	$CenterContainer/Window/LabelPromt

const BASE_CHOP_MINUTES: int = 20
const BASE_CHOP_SECONDS: float = 10.0

@onready var time_label: Label = \
	$CenterContainer/Window/TimeLabel

var inventory: PlayerInventory


func _ready() -> void:

	confirm_button.pressed.connect(_on_confirm_pressed)
	cancel_button.pressed.connect(_on_cancel_pressed)

	# Настраиваем иконку внутри Cell.
	cell.expand_icon = false

	cell.add_theme_constant_override(
		"icon_max_width",
		140
	)

	cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER

	_refresh_state()


# Получаем инвентарь от Interactable.
func setup(value: Variant) -> void:

	inventory = value as PlayerInventory

	if inventory == null:
		push_error("ChoppingLog: PlayerInventory не передан!")
		_refresh_state()
		return

	if not inventory.changed.is_connected(_refresh_state):
		inventory.changed.connect(_refresh_state)

	_refresh_state()


# Проверка возможности рубки.
func _can_chop() -> bool:

	if inventory == null:
		return false

	if CHOPPED_LOG_DATA == null:
		return false

	return (
		inventory.has_item(&"axe")
		and inventory.has_item(&"log")
	)


# Обновление двух состояний Cell.
func _refresh_state() -> void:

	if not is_node_ready():
		return

	if inventory == null:

		cell.disabled = true
		cell.icon = null

		confirm_button.disabled = true

		prompt_label.text = "Инвентарь недоступен"

		return

	var missing := PackedStringArray()

	# Проверяем топор.
	if not inventory.has_item(&"axe"):
		missing.append("топор")

	# Проверяем полено.
	if not inventory.has_item(&"log"):
		missing.append("полено")

	if CHOPPED_LOG_DATA == null:
		missing.append("ресурс дров")

	var can_chop := missing.is_empty()
	
	if can_chop:

		time_label.text = "Время: %s" % (
			TimeManager.format_duration(
				_get_chop_time_minutes()
			)
		)

	else:

		time_label.text = ""

	# Первое состояние: всё имеется.
	if can_chop:

		cell.disabled = false
		cell.icon = LOG_DATA.icon

		confirm_button.disabled = false

		prompt_label.text = ""

	# Второе состояние: чего-то не хватает.
	else:

		cell.disabled = true
		cell.icon = null

		confirm_button.disabled = true

		prompt_label.text = (
			"Не хватает: " + " и ".join(missing)
		)


# Подтверждение рубки.
func _on_confirm_pressed() -> void:

	if not _can_chop():
		_refresh_state()
		return

	var axe := inventory.get_item_instance(&"axe")

	if axe == null:
		_refresh_state()
		return

	# Запоминаем эффективность до износа.
	var efficiency := axe.get_work_efficiency()

	# Рассчитываем время рубки.
	var minutes_to_advance := ceili(
		float(BASE_CHOP_MINUTES) / efficiency
	)

	var action_duration := (
		BASE_CHOP_SECONDS / efficiency
	)

	# Заменяем полено дровами.
	if not inventory.replace_one_item(
		&"log",
		CHOPPED_LOG_DATA
	):
		_refresh_state()
		return

	# Топор теряет прочность после рубки.
	inventory.apply_item_wear(&"axe")

	InterfaceManager.close_ui()

	InterfaceManager.open_ui(
		ACTION_SCENE,
		{
			"text": "Рубка",
			"duration": action_duration,
			"minutes_to_advance": minutes_to_advance,
			"start_sound": &"chopping_sound"
		}
	)


# Отмена действия.
func _on_cancel_pressed() -> void:

	InterfaceManager.close_ui()


func _get_chop_efficiency() -> float:

	var axe := inventory.get_item_instance(&"axe")

	if axe == null:
		return 1.0

	return maxf(
		axe.get_work_efficiency(),
		0.05
	)


func _get_chop_time_minutes() -> int:

	var efficiency := _get_chop_efficiency()

	return ceili(
		float(BASE_CHOP_MINUTES) / efficiency
	)


func _get_chop_duration_seconds() -> float:

	var efficiency := _get_chop_efficiency()

	return BASE_CHOP_SECONDS / efficiency
