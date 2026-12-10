extends Control


# Скорость вращения предмета при перетаскивании мышью.
const ROTATION_SENSITIVITY: float = 0.01
const MIN_VERTICAL_ROTATION: float = -1.3962634
const MAX_VERTICAL_ROTATION: float = 1.3962634


# --------------------------------------------------
# ССЫЛКИ НА УЗЛЫ СЦЕНЫ
# Пути соответствуют текущей структуре ItemInspection.tscn.
# --------------------------------------------------

@onready var title_label: Label = (
	$Panel/Margin/Content/ItemTitle
)

@onready var description_label: Label = (
	$Panel/Margin/Content/Description
)

@onready var preview_pivot: Node3D = (
	$Panel/Margin/Content/PreviewFrame/PreviewContainer/SubViewport/PreviewWorld/PreviewPivot
)


# Экземпляр модели, который сейчас отображается в окне осмотра.
var _preview_model: Node3D = null

var dragging: bool = false
var drag_moved: bool = false


func _ready() -> void:
	# Окно осмотра должно работать, пока игровое дерево на паузе.
	process_mode = Node.PROCESS_MODE_WHEN_PAUSED


# Вызывается InterfaceManager.open_ui(INSPECTION_SCENE, item_data).
func setup(data: ItemData) -> void:
	if data == null:
		push_warning("ItemInspection: не переданы данные предмета.")
		return

	title_label.text = data.display_name
	description_label.text = data.description

	# На случай повторного вызова setup() удаляем предыдущую модель.
	if is_instance_valid(_preview_model):
		_preview_model.queue_free()
		_preview_model = null

	if data.model_scene == null:
		push_warning(
			"ItemInspection: у предмета '%s' не назначена модель." % data.display_name
		)
		return

	var instance: Node = data.model_scene.instantiate()
	var model := instance as Node3D

	if model == null:
		instance.free()
		push_warning(
			"ItemInspection: корень модели '%s' должен быть Node3D." % data.display_name
		)
		return

	_preview_model = model
	preview_pivot.add_child(_preview_model)

	_preview_model.scale = data.preview_scale
	_preview_model.position = data.preview_offset
	model.rotation_degrees.x += 90.0

	# Каждый новый предмет начинает осмотр с исходного угла.
	preview_pivot.rotation = Vector3.ZERO


func _input(event: InputEvent) -> void:
	# Начало вращения или нажатия для закрытия.
	if event is InputEventMouseButton:
		if event.button_index != MOUSE_BUTTON_LEFT:
			return

		if event.pressed:
			dragging = true
			drag_moved = false
		else:
			if dragging and not drag_moved:
				InterfaceManager.close_ui()

			dragging = false
			get_viewport().set_input_as_handled()

	# Вращение 3D-модели.
	elif event is InputEventMouseMotion and dragging:
		if event.relative.length() > 1.0:
			drag_moved = true

			preview_pivot.rotate_y(
				-event.relative.x * ROTATION_SENSITIVITY
			)

			var rot := preview_pivot.rotation
			rot.x = clampf(
				rot.x - event.relative.y * ROTATION_SENSITIVITY,
				MIN_VERTICAL_ROTATION,
				MAX_VERTICAL_ROTATION
			)
			preview_pivot.rotation = rot

		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		InterfaceManager.close_ui()
		get_viewport().set_input_as_handled()
