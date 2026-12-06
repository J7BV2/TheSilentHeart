class_name LevelMusicConfig
extends Resource


@export_group("Music Tracks")

@export var main_menu_music: AudioStream
@export var house_inside_music: AudioStream
@export var house_outside_music: AudioStream


@export_group("Volume")

@export_group("Fade")

@export_range(0.1, 10.0, 0.1)
var music_fade_duration: float = 2.0
