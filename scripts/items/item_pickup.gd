class_name WorldItemPickup
extends Interactable

const INSPECTION_SCENE: PackedScene = preload(
	"res://scenes/ui/items/ItemInspection.tscn"
)

@export var item_data: ItemData
@export var unique_instance_id: StringName = &""

@onready var visual_root: Node3D = $VisualRoot

@export var current_durability: float = -1.0

func _ready() -> void:
	if item_data == null:
		return

	if item_data.model_scene == null:
		return

	var model := item_data.model_scene.instantiate() as Node3D

	if model == null:
		return

	visual_root.add_child(model)
	model.scale = (
	item_data.world_scale * _get_level_item_scale()
)


func get_prompt_text() -> String:
	if item_data == null:
		return "Предмет"

	return "Подобрать:\n" + item_data.display_name


func can_interact(actor: Node) -> bool:
	if item_data == null:
		return false

	if ItemRegistry.is_collected(unique_instance_id):
		return false

	var inventory := actor.get_node_or_null(
		"InventoryComponent"
	) as PlayerInventory

	return inventory != null and inventory.has_free_slot()


func interact(actor: Node) -> void:
	var inventory := actor.get_node_or_null(
		"InventoryComponent"
	) as PlayerInventory

	if inventory == null:
		return

	if not inventory.add_item(
		item_data,
		unique_instance_id,
		current_durability
	):
		return

	ItemRegistry.mark_collected(unique_instance_id)

	queue_free()

	InterfaceManager.open_ui(INSPECTION_SCENE, item_data)


# Устанавливаем положение выброшенного предмета
func set_dropped_pose(
	floor_position: Vector3,
	player_yaw: float
) -> void:

	# Устанавливаем положение предмета.
	global_position = floor_position

	# Поворачиваем только корневой объект
	# вокруг вертикальной оси.
	global_rotation = Vector3(
		0.0,
		player_yaw,
		0.0
	)


func _get_level_item_scale() -> float:

	# Ищем родительскую локацию.
	var current: Node = get_parent()

	while current != null:

		if current is GameLevel:

			var level := current as GameLevel

			# 0.9 — исходный масштаб игрока в доме.
			# Сохраняем исходный размер предметов там.
			const REFERENCE_PLAYER_SIZE := 0.9

			return level.player_size / REFERENCE_PLAYER_SIZE

		current = current.get_parent()

	return 1.0
