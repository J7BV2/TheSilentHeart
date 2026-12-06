extends Node


var music_config: LevelMusicConfig
var sounds_config: SoundsConfig

var music_player_a: AudioStreamPlayer
var music_player_b: AudioStreamPlayer

var active_music_player: AudioStreamPlayer

var music_tween: Tween
var volume_tween: Tween

var current_music: AudioStream

var is_transition_ducked: bool = false
var was_paused: bool = false

# Внутренние параметры приглушения.
const DUCK_VOLUME_DB: float = -12.0
const DUCK_FADE_DURATION: float = 0.35

# Коэффициенты плавного перехода для двух плееров.
var music_player_a_gain: float = 0.0
var music_player_b_gain: float = 0.0

var duck_gain: float = 1.0

var loop_players: Dictionary = {}
var fireplace_audio_enabled: bool = false


func _ready() -> void:

	process_mode = Node.PROCESS_MODE_ALWAYS

	music_player_a = AudioStreamPlayer.new()
	music_player_a.name = "MusicPlayerA"
	music_player_a.bus = "Master"
	music_player_a.process_mode = Node.PROCESS_MODE_ALWAYS
	music_player_a.volume_db = -60.0
	add_child(music_player_a)

	music_player_b = AudioStreamPlayer.new()
	music_player_b.name = "MusicPlayerB"
	music_player_b.bus = "Master"
	music_player_b.process_mode = Node.PROCESS_MODE_ALWAYS
	music_player_b.volume_db = -60.0
	add_child(music_player_b)

	active_music_player = music_player_a

	if not FireplaceState.state_changed.is_connected(
		_on_fireplace_state_changed
	):
		FireplaceState.state_changed.connect(
			_on_fireplace_state_changed
		)

	_sync_fireplace_loop()


func _process(_delta: float) -> void:

	var paused := get_tree().paused

	if paused != was_paused:

		was_paused = paused
		_update_music_volume()


# --------------------------------------------------
# CONFIG
# --------------------------------------------------

func set_music_config(config: LevelMusicConfig) -> void:

	music_config = config

func set_sounds_config(config: SoundsConfig) -> void:
	sounds_config = config
	_sync_fireplace_loop()

func set_fireplace_location_inside(value: bool) -> void:
	fireplace_audio_enabled = value
	_sync_fireplace_loop()

# --------------------------------------------------
# MUSIC SELECTION
# --------------------------------------------------

func play_main_menu_music() -> void:

	if music_config == null:
		return

	play_music(music_config.main_menu_music)


func play_inside_music() -> void:

	if music_config == null:
		return

	play_music(music_config.house_inside_music)


func play_outside_music() -> void:

	if music_config == null:
		return

	play_music(music_config.house_outside_music)


# --------------------------------------------------
# MUSIC PLAYBACK
# --------------------------------------------------

func play_music(stream: AudioStream) -> void:

	if stream == null:
		return

	if current_music == stream and active_music_player.playing:
		return

	if music_tween and music_tween.is_running():
		music_tween.kill()

	var old_player := active_music_player

	var new_player := (
		music_player_b
		if active_music_player == music_player_a
		else music_player_a
	)

	new_player.stop()
	new_player.stream = stream

	_set_player_gain(0.0, new_player)

	new_player.play()

	active_music_player = new_player
	current_music = stream

	var duration := music_config.music_fade_duration

	music_tween = create_tween()
	music_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	music_tween.tween_method(
		_set_player_gain.bind(new_player),
		0.0,
		1.0,
		duration
	)

	if old_player.playing:

		music_tween.parallel().tween_method(
			_set_player_gain.bind(old_player),
			_get_player_gain(old_player),
			0.0,
			duration
		)

		music_tween.tween_callback(
			old_player.stop
		)


func stop_music() -> void:

	if music_tween and music_tween.is_running():
		music_tween.kill()

	music_player_a.stop()
	music_player_b.stop()

	_set_player_gain(0.0, music_player_a)
	_set_player_gain(0.0, music_player_b)

	current_music = null


# --------------------------------------------------
# INTERNAL MUSIC FADE
# --------------------------------------------------

func _set_player_gain(
	gain: float,
	player: AudioStreamPlayer
) -> void:

	if player == music_player_a:
		music_player_a_gain = gain
	else:
		music_player_b_gain = gain

	_apply_player_volume(player)


func _get_player_gain(player: AudioStreamPlayer) -> float:

	if player == music_player_a:
		return music_player_a_gain

	return music_player_b_gain


func _apply_player_volume(player: AudioStreamPlayer) -> void:

	var final_gain := _get_player_gain(player) * duck_gain

	if final_gain <= 0.0001:
		player.volume_db = -60.0
	else:
		player.volume_db = linear_to_db(final_gain)

# --------------------------------------------------
# MUSIC DUCKING
# --------------------------------------------------

func set_transition_ducked(value: bool) -> void:

	is_transition_ducked = value

	_update_music_volume()


func _update_music_volume() -> void:

	if volume_tween and volume_tween.is_running():
		volume_tween.kill()

	var is_ducked := (
		get_tree().paused
		or is_transition_ducked
	)

	var target_gain := (
		db_to_linear(DUCK_VOLUME_DB)
		if is_ducked
		else 1.0
	)

	volume_tween = create_tween()
	volume_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)

	volume_tween.tween_method(
		_set_duck_gain,
		duck_gain,
		target_gain,
		DUCK_FADE_DURATION
	).set_trans(Tween.TRANS_SINE).set_ease(
		Tween.EASE_IN_OUT
	)


func _set_duck_gain(value: float) -> void:

	duck_gain = value

	_apply_player_volume(music_player_a)
	_apply_player_volume(music_player_b)

# --------------------------------------------------
# SOUND EFFECTS
# --------------------------------------------------

func play_sound(sound_id: StringName) -> void:
	if sounds_config == null:
		push_warning("AudioManager: SoundsConfig не назначен.")
		return

	var stream: AudioStream = sounds_config.get(sound_id)

	if stream == null:
		push_warning(
			"AudioManager: звук не найден: " + String(sound_id)
		)
		return

	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.bus = "Master"
	player.process_mode = Node.PROCESS_MODE_ALWAYS

	add_child(player)

	player.finished.connect(player.queue_free)
	player.play()

# --------------------------------------------------
# LOOPING SOUNDS
# --------------------------------------------------

func play_loop(
	loop_id: StringName,
	stream: AudioStream
) -> void:

	if stream == null:
		return

	if loop_players.has(loop_id):
		var existing: AudioStreamPlayer = loop_players[loop_id]

		if existing.stream == stream and existing.playing:
			return

		existing.stop()
		existing.queue_free()
		loop_players.erase(loop_id)

	var player := AudioStreamPlayer.new()
	player.name = String(loop_id)
	player.stream = stream
	player.bus = "Master"
	player.process_mode = Node.PROCESS_MODE_ALWAYS

	add_child(player)

	loop_players[loop_id] = player
	player.play()


func stop_loop(loop_id: StringName) -> void:

	if not loop_players.has(loop_id):
		return

	var player: AudioStreamPlayer = loop_players[loop_id]

	player.stop()
	player.queue_free()

	loop_players.erase(loop_id)


func stop_all_loops() -> void:
	for loop_id in loop_players.keys():
		stop_loop(loop_id)

# --------------------------------------------------
# FIREPLACE LOOP
# --------------------------------------------------

func _on_fireplace_state_changed(
	_is_burning: bool,
	_remaining_minutes: int
) -> void:
	_sync_fireplace_loop()


func _sync_fireplace_loop() -> void:

	# Снаружи дома звук камина не воспроизводится.
	if not fireplace_audio_enabled:
		stop_loop(&"fireplace")
		return

	if sounds_config == null:
		stop_loop(&"fireplace")
		return

	# Если камин погас, останавливаем звук.
	if not FireplaceState.is_burning:
		stop_loop(&"fireplace")
		return

	var stream: AudioStream = sounds_config.fireplace_burning_sound

	if stream != null:
		play_loop(&"fireplace", stream)
	else:
		stop_loop(&"fireplace")
