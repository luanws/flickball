extends Node
## Toca músicas em ordem aleatória e efeitos sonoros, sem parar na troca de cena.

## Quantos efeitos podem tocar juntos sem cortar o anterior.
const EFFECT_PLAYERS := 8
const TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/bensound-cute.mp3"),
	preload("res://assets/audio/bensound-ukulele.mp3"),
]

var _music := AudioStreamPlayer.new()
var _effects: Array[AudioStreamPlayer] = []
var _next_effect := 0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_music.volume_db = -12.0
	add_child(_music)
	for i in EFFECT_PLAYERS:
		_effects.append(AudioStreamPlayer.new())
		add_child(_effects[i])
	_music.finished.connect(_play_random_track)
	apply_sound_setting()
	_play_random_track()


func play(stream: AudioStream, volume_db := 0.0, pitch := 1.0) -> void:
	var player := _effects[_next_effect]
	_next_effect = (_next_effect + 1) % EFFECT_PLAYERS
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


func apply_sound_setting() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), not Progress.sound_enabled)


func _play_random_track() -> void:
	_music.stream = TRACKS.pick_random()
	_music.play()
