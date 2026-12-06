class_name LocationTransitionController
extends CanvasLayer


@export_range(0.05, 3.0, 0.05)
var fade_to_black_duration: float = 0.7

@export_range(0.05, 3.0, 0.05)
var fade_from_black_duration: float = 0.8


@onready var black_overlay: ColorRect = $BlackOverlay

@onready var game_session: GameSession = (
	get_parent() as GameSession
)

@onready var player_control_lock: PlayerControlLock = (
	get_node("../Player/ControlLock") as PlayerControlLock
)


var is_transitioning: bool = false


func _ready() -> void:

	# Слой должен работать независимо от состояния паузы.
	process_mode = Node.PROCESS_MODE_ALWAYS

	# Размещаем затемнение поверх всех игровых слоёв.
	layer = 100

	black_overlay.set_anchors_and_offsets_preset(
		Control.PRESET_FULL_RECT
	)

	black_overlay.color = Color.BLACK

	# Изначально экран полностью прозрачен.
	black_overlay.modulate = Color(1, 1, 1, 0)

	black_overlay.visible = false

	# Экран блокирует ввод, пока переход активен.
	black_overlay.mouse_filter = Control.MOUSE_FILTER_STOP


# Главная функция перехода.
func transition_to(
	packed_scene: PackedScene,
	spawn_name: StringName
) -> bool:

	if is_transitioning:
		return false

	if packed_scene == null:
		push_error(
			"LocationTransition: сцена не назначена!"
		)
		return false

	if not is_instance_valid(game_session):
		push_error(
			"LocationTransition: GameSession не найдена!"
		)
		return false

	if not is_instance_valid(player_control_lock):
		push_error(
			"LocationTransition: PlayerControlLock не найден!"
		)
		return false

	# Переход не должен начинаться из меню паузы.
	# Сам переход никогда не ставит игру на паузу.
	if get_tree().paused:

		push_warning(
			"LocationTransition: игра находится на паузе!"
		)

		return false


	is_transitioning = true

	AudioManager.set_transition_ducked(true)

	# Сохраняем исходное состояние блокировки.
	var was_locked: bool = player_control_lock.is_locked

	# Блокируем управление игроком.
	player_control_lock.lock_controls()


	# ЭТАП 1.
	# Плавно затемняем экран.
	await _animate_overlay(
		1.0,
		fade_to_black_duration
	)


	# ЭТАП 2.
	# Вызываем существующую функцию GameSession.
	# Она создаёт новую локацию и перемещает игрока.
	var success: bool = game_session.change_location(
		packed_scene,
		spawn_name
	)


	# ЭТАП 3.
	# Плавно показываем новую локацию.
	await _animate_overlay(
		0.0,
		fade_from_black_duration
	)


	# Возвращаем управление, если оно не было
	# заблокировано до начала перехода.
	if not was_locked:

		player_control_lock.unlock_controls()

	AudioManager.set_transition_ducked(false)

	is_transitioning = false

	return success


# Анимация чёрного фона.
func _animate_overlay(
	target_alpha: float,
	duration: float
) -> void:

	black_overlay.visible = true

	var tween := create_tween()

	# Анимация продолжает работать при паузе дерева.
	tween.set_pause_mode(
		Tween.TWEEN_PAUSE_PROCESS
	)

	tween.tween_property(
		black_overlay,
		"modulate:a",
		target_alpha,
		duration
	).set_trans(
		Tween.TRANS_SINE
	).set_ease(
		Tween.EASE_IN_OUT
	)

	await tween.finished

	# Скрываем фон только после полного появления мира.
	if is_zero_approx(target_alpha):

		black_overlay.visible = false
