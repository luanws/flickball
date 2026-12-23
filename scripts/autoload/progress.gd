extends Node
## Progresso salvo do jogador: moedas, fases desbloqueadas e som.

signal coins_changed(coins: int)

const LEVEL_COUNT := 5
const INITIAL_COINS := 100

var save_path := "user://progress.cfg"

var _config := ConfigFile.new()

var coins: int:
	get:
		return _config.get_value("player", "coins", INITIAL_COINS)
	set(value):
		_store("player", "coins", value)
		coins_changed.emit(value)

var sound_enabled: bool:
	get:
		return _config.get_value("settings", "sound", true)
	set(value):
		_store("settings", "sound", value)


func _ready() -> void:
	reload()


## Relê o arquivo de progresso. Sem arquivo, vale o progresso inicial.
func reload() -> void:
	_config = ConfigFile.new()
	var error := _config.load(save_path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Não foi possível ler o progresso: %s" % error_string(error))


func is_level_unlocked(number: int) -> bool:
	return number == 1 or _config.get_value("levels", str(number), false)


func unlock_level(number: int) -> void:
	if number <= LEVEL_COUNT:
		_store("levels", str(number), true)


func level_path(number: int) -> String:
	return "res://scenes/levels/level_%d.tscn" % number


func _store(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)
	var error := _config.save(save_path)
	if error != OK:
		push_warning("Não foi possível salvar o progresso: %s" % error_string(error))
