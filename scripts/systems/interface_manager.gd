extends CanvasLayer

const HINT_SCENE: PackedScene = preload(
	"res://scenes/ui/player/Hint.tscn"
)

var hint_view: HintToast

var pending_hints: Array[Dictionary] = []
var ui_stack: Array[Control] = []

var was_paused_before_ui: bool = false
var prompt_label: Label = null
var current_ui: Control = null

var blur_overlay: ColorRect

signal ui_opened
signal ui_closed


func _ready() -> void:

	# Менеджер должен работать даже во время паузы.
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Интерфейс будет поверх игрового изображения.
	layer = 20

	blur_overlay = ColorRect.new()
	blur_overlay.name = "BlurOverlay"

	blur_overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	blur_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	blur_overlay.process_mode = Node.PROCESS_MODE_ALWAYS

	var shader_material := ShaderMaterial.new()

	shader_material.shader = preload(
		"res://shaders/ui/bed_blur.gdshader"
	)

	blur_overlay.material = shader_material
	blur_overlay.visible = false

	add_child(blur_overlay)

	hint_view = HINT_SCENE.instantiate() as HintToast

	add_child(hint_view)

	ui_closed.connect(_flush_hint_queue)


func open_ui(scene: PackedScene, payload: Variant = null) -> void:

	if is_instance_valid(current_ui):
		return

	var ui := scene.instantiate() as Control

	if ui == null:

		push_error(
			"InterfaceManager: корень интерфейса должен быть Control!"
		)

		return

	was_paused_before_ui = get_tree().paused

	current_ui = ui
	ui.process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	blur_overlay.visible = true

	add_child(ui)

	if payload != null and ui.has_method("setup"):
		ui.setup(payload)

	get_tree().paused = true

	ui_opened.emit()

	hide_prompt()

	if not DisplayServer.is_touchscreen_available():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func close_ui(restore_mouse_capture: bool = true) -> void:

	ui_stack.clear()

	if is_instance_valid(current_ui):
		current_ui.queue_free()

	current_ui = null

	blur_overlay.visible = false

	# Восстанавливаем предыдущее состояние игры.
	get_tree().paused = was_paused_before_ui

	# Выбираем режим мыши в зависимости от места,
	# откуда закрывается интерфейс.
	if not DisplayServer.is_touchscreen_available():

		if restore_mouse_capture:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		else:
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

	ui_closed.emit()


func hide_prompt() -> void:

	if prompt_label:
		prompt_label.hide()

func push_ui(scene: PackedScene) -> void:

	if not is_instance_valid(current_ui):

		open_ui(scene)
		return


	# Сохраняем текущее окно.
	ui_stack.append(current_ui)

	# Прячем его, но не удаляем.
	current_ui.hide()


	var ui := scene.instantiate() as Control

	if ui == null:

		push_error(
			"InterfaceManager: корень интерфейса должен быть Control!"
		)

		current_ui.show()
		ui_stack.pop_back()
		return


	current_ui = ui

	ui.process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	add_child(ui)

	ui_opened.emit()

	hide_prompt()


## 7.3. Добавление pop_ui()

func pop_ui(
	restore_mouse_capture: bool = false
) -> void:

	if not is_instance_valid(current_ui):
		return


	# Удаляем текущее окно.
	current_ui.queue_free()


	# Если есть предыдущее окно — возвращаем его.
	if not ui_stack.is_empty():

		current_ui = ui_stack.pop_back()

		if is_instance_valid(current_ui):

			current_ui.show()

			ui_opened.emit()

			return


	# Если предыдущего окна нет,
	# полностью закрываем интерфейс.
	current_ui = null

	close_ui(restore_mouse_capture)


# --------------------------------------------------
# ПОКАЗ ПОДСКАЗКИ
# --------------------------------------------------

func show_hint(
	message: String,
	duration: float = 3.5
) -> void:

	if message.strip_edges().is_empty():
		return

	var request := {
		"message": message,
		"duration": duration
	}

	# Не показываем подсказки поверх игровых окон.
	# Сохраняем их до закрытия интерфейса.

	if is_instance_valid(current_ui):

		pending_hints.append(request)

		return

	hint_view.show_hint(message, duration)


# --------------------------------------------------
# ОЧЕРЕДЬ ПОДСКАЗОК
# --------------------------------------------------

func _flush_hint_queue() -> void:

	if is_instance_valid(current_ui):
		return

	for request in pending_hints:

		hint_view.show_hint(
			str(request["message"]),
			float(request["duration"])
		)

	pending_hints.clear()
