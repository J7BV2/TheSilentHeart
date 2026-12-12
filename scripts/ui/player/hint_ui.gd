class_name HintToast
extends Control


const FADE_IN_TIME := 0.25
const FADE_OUT_TIME := 0.4
const DEFAULT_DURATION := 3.5


@onready var hint_label: Label = \
	$CenterContainer/Window/Label


var message_queue: Array[Dictionary] = []
var is_showing: bool = false


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	mouse_filter = Control.MOUSE_FILTER_IGNORE

	modulate.a = 0.0
	hide()


# --------------------------------------------------
# ДОБАВЛЕНИЕ СООБЩЕНИЯ
# --------------------------------------------------

func show_hint(
	message: String,
	duration: float = DEFAULT_DURATION
) -> void:

	if message.strip_edges().is_empty():
		return

	message_queue.append({
		"message": message,
		"duration": maxf(duration, 0.1)
	})

	if not is_showing:
		_show_next()


# --------------------------------------------------
# ПОКАЗ СООБЩЕНИЯ
# --------------------------------------------------

func _show_next() -> void:

	if message_queue.is_empty():

		is_showing = false

		hide()
		modulate.a = 0.0

		return

	is_showing = true

	var data: Dictionary = message_queue.pop_front()

	hint_label.text = str(data["message"])

	var duration: float = float(data["duration"])

	show()
	modulate.a = 0.0

	var tween := create_tween()

	tween.set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)

	# Появление.
	tween.tween_property(
		self,
		"modulate:a",
		1.0,
		FADE_IN_TIME
	).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_OUT
	)

	# Ожидание.
	tween.tween_interval(duration)

	# Исчезновение.
	tween.tween_property(
		self,
		"modulate:a",
		0.0,
		FADE_OUT_TIME
	).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN
	)

	# Следующее сообщение.
	tween.tween_callback(_show_next)
