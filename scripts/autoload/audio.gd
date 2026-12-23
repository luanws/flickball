extends Node
## Toca a música do menu ou do cenário da fase e os efeitos sonoros, sem parar na troca de cena.

## Quantos efeitos podem tocar juntos sem cortar o anterior.
const EFFECT_PLAYERS := 8
const MENU_TRACKS: Array[AudioStream] = [
	preload("res://assets/audio/bensound-cute.mp3"),
	preload("res://assets/audio/bensound-ukulele.mp3"),
]

## As músicas do menu são gravadas mais altas que as dos cenários.
const MENU_VOLUME_DB := -12.0
const SCENERY_VOLUME_DB := -7.0
const SILENCE_DB := -60.0
const FADE_TIME := 0.4

var _music := AudioStreamPlayer.new()
var _effects: Array[AudioStreamPlayer] = []
var _next_effect := 0
## Cenário da música atual. Vazio quando é a do menu.
var _scenery := ""
var _fade: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music)
	for i in EFFECT_PLAYERS:
		_effects.append(AudioStreamPlayer.new())
		add_child(_effects[i])
	_music.finished.connect(_play_menu_track)
	apply_sound_setting()
	_play_menu_track()


func play(stream: AudioStream, volume_db := 0.0, pitch := 1.0) -> void:
	var player := _effects[_next_effect]
	_next_effect = (_next_effect + 1) % EFFECT_PLAYERS
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## Volta às músicas do menu. Se uma delas já toca, continua.
func play_menu_music() -> void:
	if _scenery:
		_scenery = ""
		_fade_to(_play_menu_track)


## Toca a música do cenário em laço. Entre fases do mesmo cenário, ela continua de onde está.
func play_scenery_music(scenery: String) -> void:
	if _scenery != scenery:
		_scenery = scenery
		_fade_to(_play_track.bind(load(scenery_track_path(scenery)), SCENERY_VOLUME_DB))


static func scenery_track_path(scenery: String) -> String:
	return "res://assets/audio/sceneries/%s.ogg" % scenery


func apply_sound_setting() -> void:
	AudioServer.set_bus_mute(AudioServer.get_bus_index(&"Master"), not Progress.sound_enabled)


func _fade_to(start_next: Callable) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", SILENCE_DB, FADE_TIME)
	_fade.tween_callback(start_next)


func _play_menu_track() -> void:
	_play_track(MENU_TRACKS.pick_random(), MENU_VOLUME_DB)


func _play_track(track: AudioStream, volume_db: float) -> void:
	_music.stream = track
	_music.volume_db = volume_db
	_music.play()
