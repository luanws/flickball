extends Node
## Progresso salvo do jogador: moedas, bolas compradas, fases desbloqueadas e som.

signal coins_changed(coins: int)

const LEVEL_COUNT := 10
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


## Bola em uso, uma chave de BallSkins.ALL.
var ball: String:
	get:
		return _config.get_value("shop", "ball", BallSkins.DEFAULT)
	set(value):
		_store("shop", "ball", value)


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


func is_ball_owned(id: String) -> bool:
	return id == BallSkins.DEFAULT or id in _config.get_value("shop", "owned", [])


## Compra a bola e devolve se havia moedas para isso.
func buy_ball(id: String) -> bool:
	var price: int = BallSkins.ALL[id].price
	if is_ball_owned(id) or coins < price:
		return false
	_store("shop", "owned", _config.get_value("shop", "owned", []) + [id])
	coins -= price
	return true


func is_coin_taken(level: int, coin: String) -> bool:
	return coin in _config.get_value("level_coins", str(level), [])


## Cada moeda de uma fase vale uma única vez.
func take_coin(level: int, coin: String, value: int) -> void:
	if is_coin_taken(level, coin):
		return
	_store("level_coins", str(level), _config.get_value("level_coins", str(level), []) + [coin])
	coins += value


func level_path(number: int) -> String:
	return "res://scenes/levels/level_%d.tscn" % number


func _store(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)
	var error := _config.save(save_path)
	if error != OK:
		push_warning("Não foi possível salvar o progresso: %s" % error_string(error))
