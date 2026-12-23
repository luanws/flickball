extends Control
## Painel de configurações: volume geral, da música e dos efeitos.

## Toca ao soltar o controle de efeitos, para o jogador ouvir o volume escolhido.
const SAMPLE_SOUND := preload("res://assets/audio/kick.wav")

@onready var _sliders: Dictionary[StringName, HSlider] = {
	&"Master": %MasterSlider,
	&"Music": %MusicSlider,
	&"Effects": %EffectsSlider,
}
@onready var _values: Dictionary[StringName, Label] = {
	&"Master": %MasterValue,
	&"Music": %MusicValue,
	&"Effects": %EffectsValue,
}


func _ready() -> void:
	for bus in _sliders:
		var slider := _sliders[bus]
		slider.set_value_no_signal(Progress.volume(bus) * 100.0)
		_show_value(bus)
		slider.value_changed.connect(_on_volume_changed.bind(bus))
	%EffectsSlider.drag_ended.connect(func(_changed: bool) -> void: Audio.play(SAMPLE_SOUND))


## Mexer em um volume com o jogo no mudo também religa o som.
func _on_volume_changed(value: float, bus: StringName) -> void:
	Progress.set_volume(bus, value / 100.0)
	if not Progress.sound_enabled:
		Progress.sound_enabled = true
	Audio.apply_sound_setting()
	_show_value(bus)


func _show_value(bus: StringName) -> void:
	_values[bus].text = "%d%%" % roundi(_sliders[bus].value)
