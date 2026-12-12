extends Control

const ACTION_SCENE: PackedScene = preload(
	"res://scenes/ui/interactables/Action.tscn"
)

# Время заточки.
const GRIND_DURATION_SECONDS: float = 5.0
const GRIND_TIME_MINUTES: int = 10


@onready var cell: Button = \
	$CenterContainer/Window/Cell

@onready var confirm_button: Button = \
	$CenterContainer/Window/ConfirmButton

@onready var cancel_button: Button = \
	$CenterContainer/Window/CancelButton

@onready var prompt_label: Label = \
	$CenterContainer/Window/LabelPromt

@onready var time_label: Label = \
	$CenterContainer/Window/TimeLabel


var inventory: PlayerInventory


func _ready() -> void:

	confirm_button.pressed.connect(
		_on_confirm_pressed
	)

	cancel_button.pressed.connect(
		_on_cancel_pressed
	)

	cell.expand_icon = false

	cell.add_theme_constant_override(
		"icon_max_width",
		140
	)

	cell.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cell.vertical_icon_alignment = VERTICAL_ALIGNMENT_CENTER

	_refresh_state()


# Получаем инвентарь.
func setup(payload: Variant) -> void:

	inventory = payload as PlayerInventory

	if inventory == null:

		push_error(
			"AxeGrinder: PlayerInventory не передан!"
		)

		_refresh_state()
		return

	if not inventory.changed.is_connected(_refresh_state):
		inventory.changed.connect(_refresh_state)

	_refresh_state()


# Обновление интерфейса.
func _refresh_state() -> void:

	if not is_node_ready():
		return

	if inventory == null:

		cell.disabled = true
		cell.icon = null

		confirm_button.disabled = true

		prompt_label.text = "Инвентарь недоступен"
		time_label.text = ""

		return

	var axe := inventory.get_item_instance(&"axe")

	# Состояние 1: топора нет.
	if axe == null:

		cell.disabled = true
		cell.icon = null

		confirm_button.disabled = true

		prompt_label.text = "Не хватает: топор"
		time_label.text = ""

		return

	# Состояние 2: топор есть.
	cell.disabled = false
	cell.icon = axe.item_data.icon

	var current := axe.current_durability
	var maximum := axe.item_data.max_durability

	var is_full := current >= maximum

	if is_full:

		prompt_label.text = "Топор уже заточен"
		confirm_button.disabled = true
		time_label.text = ""

	else:

		prompt_label.text = "Прочность: %d%%" % roundi(
			axe.get_durability_ratio() * 100.0
		)

		confirm_button.disabled = false

		time_label.text = "Время заточки: %s" % (
			TimeManager.format_duration(
				GRIND_TIME_MINUTES
			)
		)


# Подтверждение заточки.
func _on_confirm_pressed() -> void:

	if inventory == null:
		return

	var axe := inventory.get_item_instance(&"axe")

	if axe == null:
		_refresh_state()
		return

	if axe.current_durability >= axe.item_data.max_durability:
		_refresh_state()
		return

	# Восстанавливаем топор после завершения действия.
	var repair_callback := inventory.repair_item.bind(&"axe")

	InterfaceManager.close_ui()

	InterfaceManager.open_ui(
		ACTION_SCENE,
		{
			"text": "Заточка топора",
			"duration": GRIND_DURATION_SECONDS,
			"minutes_to_advance": GRIND_TIME_MINUTES,
			"on_completed": repair_callback,
			"start_sound": &"axe_grinder_sound"
		}
	)


func _on_cancel_pressed() -> void:

	InterfaceManager.close_ui()
