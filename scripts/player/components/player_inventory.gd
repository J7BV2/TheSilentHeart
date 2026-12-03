class_name PlayerInventory
extends Node

signal changed

const SLOT_COUNT := 3

var slots: Array[ItemInstance] = [
	null, null, null
]

var unique_instance_ids: Array[StringName] = [
	&"", &"", &""
]

var selected_slot: int = 0


func has_free_slot() -> bool:

	for item in slots:
		if item == null:
			return true

	return false


func add_item(
	data: ItemData,
	unique_id: StringName = &"",
	current_durability: float = -1.0
) -> bool:

	if data == null:
		return false

	if unique_id != &"":
		for i in range(SLOT_COUNT):
			if unique_instance_ids[i] == unique_id:
				return false

	for i in range(SLOT_COUNT):

		if slots[i] == null:

			slots[i] = ItemInstance.new(
				data,
				current_durability
			)

			unique_instance_ids[i] = unique_id

			changed.emit()
			return true

	return false


func select_slot(index: int) -> void:

	if index < 0 or index >= SLOT_COUNT:
		return

	selected_slot = index
	changed.emit()


func get_item_instance(
	item_id: StringName
) -> ItemInstance:

	for instance in slots:

		if instance == null:
			continue

		if instance.item_data == null:
			continue

		if instance.item_data.item_id == item_id:
			return instance

	return null


func has_item(item_id: StringName) -> bool:

	return get_item_instance(item_id) != null


func take_selected() -> Dictionary:

	var instance := slots[selected_slot]

	if instance == null:
		return {}

	var unique_id := unique_instance_ids[selected_slot]

	var durability := instance.current_durability

	slots[selected_slot] = null
	unique_instance_ids[selected_slot] = &""

	changed.emit()

	return {
		"item_data": instance.item_data,
		"unique_id": unique_id,
		"current_durability": durability
	}


func replace_one_item(
	old_item_id: StringName,
	new_data: ItemData
) -> bool:

	if new_data == null:
		return false

	for i in range(SLOT_COUNT):

		var instance := slots[i]

		if instance == null:
			continue

		if instance.item_data.item_id == old_item_id:

			slots[i] = ItemInstance.new(new_data)

			unique_instance_ids[i] = &""

			changed.emit()
			return true

	return false


func consume_items_by_id(
	item_ids: Array[StringName]
) -> bool:

	var slots_to_clear: Array[int] = []

	for item_id in item_ids:

		var found_index := -1

		for i in range(SLOT_COUNT):

			if slots_to_clear.has(i):
				continue

			var instance := slots[i]

			if instance == null:
				continue

			if instance.item_data.item_id == item_id:

				found_index = i
				break

		if found_index == -1:
			return false

		slots_to_clear.append(found_index)

	for index in slots_to_clear:

		slots[index] = null
		unique_instance_ids[index] = &""

	changed.emit()

	return true


# Уменьшение прочности предмета.
func apply_item_wear(
	item_id: StringName
) -> bool:

	for i in range(SLOT_COUNT):

		var instance := slots[i]

		if instance == null:
			continue

		var data := instance.item_data

		if data.item_id != item_id:
			continue

		if not data.has_durability:
			return false

		instance.current_durability = maxf(
			instance.current_durability
			- data.durability_loss_per_use,
			0.0
		)

		# Уничтожаем предмет, если это разрешено.
		if (
			instance.current_durability <= 0.0
			and data.destroy_when_broken
		):

			slots[i] = null
			unique_instance_ids[i] = &""

		changed.emit()

		return true

	return false


# Полное восстановление прочности.
func repair_item(item_id: StringName) -> bool:

	var instance := get_item_instance(item_id)

	if instance == null:
		return false

	var data := instance.item_data

	if not data.has_durability:
		return false

	if is_equal_approx(
		instance.current_durability,
		data.max_durability
	):
		return false

	instance.current_durability = data.max_durability

	changed.emit()

	return true
