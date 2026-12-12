extends Control

var action_text: String = "Действие"

var fire_duration_minutes: int = 40
var duration_seconds: float = 10.0
var minutes_to_advance: int = 0

var start_fire_after_action: bool = false
var action_started: bool = false

# Режим постепенного продвижения времени.
var advance_time_during_action: bool = false

# Продолжительность затемнения и возвращения экрана.
var fade_in_seconds: float = 1.2
var fade_out_seconds: float = 1.0

var action_time_manager: TimeManager
var applied_minutes: int = 0

var start_sound: StringName = &""

@onready var action_label: Label = get_node_or_null(
	"CenterContainer/Window/Label"
) as Label

@onready var time_label: Label = get_node_or_null(
	"CenterContainer/Window/TimeLabel"
) as Label

@onready var black_background: ColorRect = get_node_or_null(
	"BlackBackground"
) as ColorRect

var completion_callback: Callable = Callable()
var success_hint: String = ""
var failure_hint: String = ""


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_WHEN_PAUSED

	if action_label != null:
		action_label.text = action_text

	if time_label != null:
		time_label.text = ""

	# Чёрный фон изначально прозрачный.
	if black_background != null:
		black_background.modulate = Color(1, 1, 1, 0)


func setup(payload: Variant) -> void:

	if payload is Dictionary:

		action_text = str(
			payload.get("text", "")
		)

		duration_seconds = maxf(
			float(payload.get("duration", 5.0)),
			0.1
		)

		minutes_to_advance = maxi(
			int(payload.get("minutes_to_advance", 0)),
			0
		)

		advance_time_during_action = bool(
			payload.get("advance_time_during_action", false)
		)

		fade_in_seconds = maxf(
			float(payload.get("fade_in", 1.2)),
			0.01
		)

		fade_out_seconds = maxf(
			float(payload.get("fade_out", 1.0)),
			0.01
		)
		
		start_sound = StringName(
			payload.get("start_sound", "")
		)
		
		success_hint = str(
			payload.get("success_hint", "")
		)

		failure_hint = str(
			payload.get("failure_hint", "")
		)

		# В обычных действиях оставляем старый интерфейс.
		# В режиме сна показываем только часы.
		if time_label != null:

			if minutes_to_advance > 0 and not advance_time_during_action:

				time_label.text = "Затрачено: %s" % (
					TimeManager.format_duration(
						minutes_to_advance
					)
				)

			else:

				time_label.text = ""

		start_fire_after_action = bool(
			payload.get("start_fire_after_action", false)
		)

		fire_duration_minutes = maxi(
			int(payload.get("fire_duration_minutes", 40)),
			1
		)

		var callback_value: Variant = payload.get(
			"on_completed",
			Callable()
		)

		if callback_value is Callable:
			completion_callback = callback_value

	if action_label != null:
		action_label.text = action_text

	_start_action()


func _start_action() -> void:

	if action_started:
		return

	action_started = true

	if start_sound != &"":
		AudioManager.play_sound(start_sound)

	var blink_tween: Tween = null

	# Мигание оставляем только для обычных действий.
	# В ActionBlack заголовка нет.
	if action_label != null:

		blink_tween = create_tween()

		blink_tween.set_pause_mode(
			Tween.TWEEN_PAUSE_PROCESS
		)

		blink_tween.set_loops()

		blink_tween.tween_property(
			action_label,
			"modulate:a",
			0.3,
			1.2
		).set_trans(Tween.TRANS_SINE)

		blink_tween.tween_property(
			action_label,
			"modulate:a",
			1.0,
			1.2
		).set_trans(Tween.TRANS_SINE)

	# ПЛАВНОЕ ЗАТЕМНЕНИЕ.
	if black_background != null:

		var fade_in := create_tween()

		fade_in.set_pause_mode(
			Tween.TWEEN_PAUSE_PROCESS
		)

		fade_in.tween_property(
			black_background,
			"modulate",
			Color(1, 1, 1, 1),
			fade_in_seconds
		).set_trans(Tween.TRANS_SINE).set_ease(
			Tween.EASE_IN_OUT
		)

		await fade_in.finished

	# РЕЖИМ ПОСТЕПЕННОГО ИЗМЕНЕНИЯ ВРЕМЕНИ.
	if advance_time_during_action:

		action_time_manager = get_tree().get_first_node_in_group(
			"time_manager"
		) as TimeManager

		if action_time_manager != null:

			applied_minutes = 0

			# Показываем только текущее время.
			if time_label != null:

				time_label.text = (
					action_time_manager.get_time_string()
				)

				time_label.modulate = Color(1, 1, 1, 0)

				var clock_fade := create_tween()

				clock_fade.set_pause_mode(
					Tween.TWEEN_PAUSE_PROCESS
				)

				clock_fade.tween_property(
					time_label,
					"modulate",
					Color(1, 1, 1, 1),
					0.4
				)

				await clock_fade.finished

			# Постепенно изменяем игровое время.
			var time_tween := create_tween()

			time_tween.set_pause_mode(
				Tween.TWEEN_PAUSE_PROCESS
			)

			time_tween.tween_method(
				_apply_time_progress,
				0.0,
				float(minutes_to_advance),
				duration_seconds
			).set_trans(Tween.TRANS_LINEAR)

			await time_tween.finished

		else:

			push_warning("Action: TimeManager не найден!")

			await get_tree().create_timer(
				duration_seconds,
				true,
				false,
				true
			).timeout

	# ОБЫЧНЫЕ ДЕЙСТВИЯ.
	else:

		await get_tree().create_timer(
			duration_seconds,
			true,
			false,
			true
		).timeout

		if minutes_to_advance > 0:

			var time_manager := get_tree().get_first_node_in_group(
				"time_manager"
			) as TimeManager

			if time_manager != null:

				time_manager.advance_minutes(
					minutes_to_advance
				)

			else:

				push_warning("Action: TimeManager не найден!")

	# ПЛАВНОЕ ВОЗВРАЩЕНИЕ ИГРОВОГО МИРА.
	if black_background != null:

		var fade_out := create_tween()

		fade_out.set_pause_mode(
			Tween.TWEEN_PAUSE_PROCESS
		)

		fade_out.tween_property(
			black_background,
			"modulate",
			Color(1, 1, 1, 0),
			fade_out_seconds
		).set_trans(Tween.TRANS_SINE).set_ease(
			Tween.EASE_IN_OUT
		)

		# Одновременно убираем часы.
		if time_label != null:

			fade_out.parallel().tween_property(
				time_label,
				"modulate",
				Color(1, 1, 1, 0),
				fade_out_seconds
			)

		await fade_out.finished

	# Запуск печи, если это предусмотрено действием.
	if start_fire_after_action:

		FireplaceState.start_fire(
			fire_duration_minutes
		)

	var result_hint := (
			success_hint
			if start_fire_after_action
			else failure_hint
		)

	if completion_callback.is_valid():
		completion_callback.call()

	# Останавливаем мигание.
	if blink_tween != null:
		blink_tween.kill()

	# Закрываем сцену.
	if InterfaceManager.current_ui == self:

		InterfaceManager.close_ui()
		
	if not result_hint.is_empty():

		InterfaceManager.show_hint(
			result_hint,
			4.0
		)


# Постепенное продвижение игровых часов.
func _apply_time_progress(value: float) -> void:

	if action_time_manager == null:
		return

	var desired_minutes := clampi(
		floori(value),
		0,
		minutes_to_advance
	)

	var minutes_delta := desired_minutes - applied_minutes

	if minutes_delta <= 0:
		return

	var advanced := action_time_manager.advance_minutes(
		minutes_delta
	)

	applied_minutes += advanced

	if time_label != null:

		time_label.text = (
			action_time_manager.get_time_string()
		)


# Изменение сообщения во время действия.
func set_action_message(message: String) -> void:

	if action_label != null:

		action_label.text = message
