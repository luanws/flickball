extends Node
## Toca a música do menu ou do cenário da fase e os efeitos sonoros, sem parar na troca de cena.

## Quantos efeitos podem tocar juntos sem cortar o anterior.
const EFFECT_PLAYERS := 8
const MENU_TRACK := preload("res://assets/audio/menu.ogg")
const MUSIC_VOLUME_DB := -7.0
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
	_music.bus = &"Music"
	add_child(_music)
	for i in EFFECT_PLAYERS:
		_effects.append(AudioStreamPlayer.new())
		_effects[i].bus = &"Effects"
		add_child(_effects[i])
	apply_sound_setting()
	_play_track(MENU_TRACK)


func play(stream: AudioStream, volume_db := 0.0, pitch := 1.0) -> void:
	var player := _effects[_next_effect]
	_next_effect = (_next_effect + 1) % EFFECT_PLAYERS
	player.stream = stream
	player.volume_db = volume_db
	player.pitch_scale = pitch
	player.play()


## Volta à música do menu. Se ela já toca, continua.
func play_menu_music() -> void:
	if _scenery:
		_scenery = ""
		_fade_to(_play_track.bind(MENU_TRACK))


## Toca a música do cenário em laço. Entre fases do mesmo cenário, ela continua de onde está.
func play_scenery_music(scenery: String) -> void:
	if _scenery != scenery:
		_scenery = scenery
		_fade_to(_play_track.bind(load(scenery_track_path(scenery))))


static func scenery_track_path(scenery: String) -> String:
	return "res://assets/audio/sceneries/%s.ogg" % scenery


## Aplica o mudo e os volumes salvos. Volume zero silencia o canal.
func apply_sound_setting() -> void:
	for bus in AudioServer.bus_count:
		var bus_name := AudioServer.get_bus_name(bus)
		var volume := Progress.volume(bus_name)
		var muted := bus_name == &"Master" and not Progress.sound_enabled
		AudioServer.set_bus_mute(bus, muted or is_zero_approx(volume))
		AudioServer.set_bus_volume_linear(bus, volume)


func _fade_to(start_next: Callable) -> void:
	if _fade:
		_fade.kill()
	_fade = create_tween()
	_fade.tween_property(_music, "volume_db", SILENCE_DB, FADE_TIME)
	_fade.tween_callback(start_next)


func _play_track(track: AudioStream) -> void:
	_music.stream = track
	_music.volume_db = MUSIC_VOLUME_DB
	_music.play()
