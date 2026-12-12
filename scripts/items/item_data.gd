class_name ItemData
extends Resource

@export var item_id: StringName
@export var display_name: String
@export_multiline var description: String

@export var icon: Texture2D
@export var model_scene: PackedScene

@export var world_scale: Vector3 = Vector3.ONE
@export var preview_scale: Vector3 = Vector3.ONE
@export var preview_offset: Vector3 = Vector3.ZERO

# Варианты появления уникального экземпляра предмета
@export var possible_spawn_ids: PackedStringArray = []

@export_group("Прочность")

@export var has_durability: bool = false

@export_range(1.0, 1000.0, 1.0)
var max_durability: float = 100.0

@export_range(0.0, 100.0, 1.0)
var durability_loss_per_use: float = 25.0

@export var destroy_when_broken: bool = false

# Минимальная эффективность инструмента
# при нулевой прочности.
@export_range(0.05, 1.0, 0.05)
var min_work_efficiency: float = 1.0
