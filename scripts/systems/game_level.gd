class_name GameLevel
extends Node3D


enum MusicTrack {
	HOUSE_INSIDE,
	HOUSE_OUTSIDE
}


@export var player_size: float = 1.0

@export var level_id: StringName = &""

@export_group("Audio")

@export var music_track: MusicTrack = MusicTrack.HOUSE_INSIDE

@export var lantern_loop_enabled: bool = false


func _ready() -> void:

	if lantern_loop_enabled:
		if AudioManager.sounds_config != null:
			var stream: AudioStream = (
				AudioManager.sounds_config.lantern_loop
			)

			if stream != null:
				AudioManager.play_loop(&"lantern", stream)

func _exit_tree() -> void:

	if lantern_loop_enabled:
		AudioManager.stop_loop(&"lantern")
