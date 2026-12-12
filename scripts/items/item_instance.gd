class_name ItemInstance
extends RefCounted

var item_data: ItemData
var current_durability: float = 0.0


func _init(
	data: ItemData,
	durability: float = -1.0
) -> void:

	item_data = data

	if item_data == null:
		current_durability = 0.0
		return

	if not item_data.has_durability:
		current_durability = 0.0
		return

	# Новый предмет получает полную прочность.
	if durability < 0.0:
		current_durability = item_data.max_durability
	else:
		current_durability = clampf(
			durability,
			0.0,
			item_data.max_durability
		)


func get_durability_ratio() -> float:

	if item_data == null or not item_data.has_durability:
		return 1.0

	if item_data.max_durability <= 0.0:
		return 0.0

	return clampf(
		current_durability / item_data.max_durability,
		0.0,
		1.0
	)


# Коэффициент эффективности инструмента.
func get_work_efficiency() -> float:

	if item_data == null or not item_data.has_durability:
		return 1.0

	return lerpf(
		item_data.min_work_efficiency,
		1.0,
		get_durability_ratio()
	)
