extends CharacterBody3D

@onready var movement_controller: PlayerMovementController = $MovementController
@onready var interactor: PlayerInteractor = $Interactor

const ITEM_PICKUP_SCENE: PackedScene = preload(
	"res://scenes/items/ItemPickup.tscn"
)

const PAUSE_SCENE: PackedScene = preload(
	"res://scenes/ui/menu/Pause.tscn"
)

const MOBILE_OVERLAY_SCENE: PackedScene = preload(
	"res://scenes/ui/player/MobileOverlay.tscn"
)

const TUTORIAL_SCENE: PackedScene = preload(
	"res://scenes/ui/menu/Tutorial.tscn"
)

@onready var inventory: PlayerInventory = $InventoryComponent
@onready var inventory_hud: InventoryHUD = $CanvasLayer/Inventory
@onready var item_dropper: ItemDropper = $ItemDropper

@onready var health_component: PlayerHealth = $HealthComponent
@onready var health_points: Control = $CanvasLayer/HealthPoints

var mobile_overlay: MobileOverlay

func _ready() -> void:

	inventory_hud.setup(inventory)
	
	health_points.setup(health_component)
	
	health_component.freezing_started.connect(
		_on_freezing_started
	)

	health_component.cold_time_warning.connect(
		_on_cold_time_warning
	)

	inventory_hud.drop_requested.connect(
		item_dropper.drop_selected_item
	)

	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _physics_process(delta: float) -> void:

	movement_controller.physics_update(delta)


func _unhandled_input(event: InputEvent) -> void:

	# Открытие меню паузы по Escape.
	if event.is_action_pressed(&"ui_cancel"):

		_open_pause_menu()

		get_viewport().set_input_as_handled()
		return

	# Если открыто другое окно, не обрабатываем ввод игрока.
	if is_instance_valid(InterfaceManager.current_ui):
		return

	# Выбор слота.
	if event.is_action_pressed(&"inventory_slot_1"):
		inventory.select_slot(0)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"inventory_slot_2"):
		inventory.select_slot(1)
		get_viewport().set_input_as_handled()
		return

	if event.is_action_pressed(&"inventory_slot_3"):
		inventory.select_slot(2)
		get_viewport().set_input_as_handled()
		return

	# Выброс предмета.
	if event.is_action_pressed(&"drop_item"):
		item_dropper.drop_selected_item()
		get_viewport().set_input_as_handled()
		return

	# Взаимодействие.
	if event.is_action_pressed(&"interact"):

		# На телефоне взаимодействие только через кнопку интерфейса.
		if movement_controller.mobile_input_enabled:
			return

		if interactor.try_interact(self):
			get_viewport().set_input_as_handled()

		elif not DisplayServer.is_touchscreen_available():
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func enable_mobile_controls() -> void:

	# На мобильной платформе курсор должен оставаться свободным.
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	if is_instance_valid(mobile_overlay):
		return

	# Переключаем контроллер передвижения
	# на мобильный ввод.
	movement_controller.mobile_input_enabled = true

	# Создаём мобильный интерфейс.
	mobile_overlay = MOBILE_OVERLAY_SCENE.instantiate()

	$CanvasLayer.add_child(mobile_overlay)

	# Подключаем джойстик.
	mobile_overlay.move_vector_changed.connect(
		movement_controller.set_mobile_input
	)

	# Подключаем паузу.
	mobile_overlay.pause_pressed.connect(
		_open_pause_menu
	)

	mobile_overlay.tutorial_pressed.connect(
		_open_tutorial
	)

	# Подключаем взаимодействие.
	mobile_overlay.interact_pressed.connect(
		_on_mobile_interact_pressed
	)


func _open_pause_menu() -> void:

	if is_instance_valid(InterfaceManager.current_ui):
		return

	InterfaceManager.open_ui(PAUSE_SCENE)


func _on_mobile_interact_pressed() -> void:

	if is_instance_valid(InterfaceManager.current_ui):
		return

	interactor.try_interact(self)


func _open_tutorial() -> void:

	if is_instance_valid(InterfaceManager.current_ui):
		return

	InterfaceManager.push_ui(
		TUTORIAL_SCENE
	)


func _on_freezing_started() -> void:

	InterfaceManager.show_hint(
		"Вы замерзаете. Нужно найти тепло!",
		4.0
	)


func _on_cold_time_warning(minutes_left: int) -> void:

	var message := ""

	match minutes_left:

		15:
			message = "Без тепла мне осталось около 15 минут."

		10:
			message = "Больше 10 минут я не продержусь без тепла!"

		5:
			message = "Осталось около 5 минут. Нужно срочно согреться!"

	if not message.is_empty():

		InterfaceManager.show_hint(
			message,
			4.0
		)
