extends Node
## Toca músicas em ordem aleatória e efeitos sonoros, sem parar na troca de cena.

const TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/bensound-cute.mp3"),
	preload("res://assets/audio/bensound-ukulele.mp3"),
]

var _music := AudioStreamPlayer.new()
var _effects := AudioStreamPlayer.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music.volume_db = -12.0
	add_child(_music)
	add_child(_effects)
	_music.finished.connect(_play_random_track)
	apply_sound_setting()
	_play_random_track()


func play(stream: AudioStream) -> void:
	_effects.stream = stream
	_effects.play()


func apply_sound_setting() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), not Progress.sound_enabled)


func _play_random_track() -> void:
	_music.stream = TRACKS.pick_random()
	_music.play()
