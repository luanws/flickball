extends Node
## Progresso salvo do jogador: moedas, bolas compradas, fases desbloqueadas e volumes.

signal coins_changed(coins: int)
signal sound_changed

const LEVEL_COUNT := 100
const INITIAL_COINS := 100
## Moedas ganhas por estrela nova.
const STAR_REWARD := 25

## Estrelas de uma fase, cada uma com a própria meta. Somadas, formam a máscara salva.
enum Star { GOAL = 1, FIRST_TRY = 2, ALL_COINS = 4 }

var save_path := "user://progress.cfg"
## Libera todas as fases ao rodar pela Godot, sem mexer no progresso salvo. No jogo exportado é falso.
var all_levels_unlocked := OS.has_feature("editor")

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
		sound_changed.emit()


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


## Volume de 0 a 1 de um canal de áudio: Master, Music ou Effects.
func volume(bus: StringName) -> float:
	return _config.get_value("volume", bus, 1.0)


func set_volume(bus: StringName, value: float) -> void:
	_store("volume", bus, value)


func is_level_unlocked(number: int) -> bool:
	return all_levels_unlocked or _is_level_earned(number)


## Última fase conquistada jogando, mesmo com todas liberadas.
func last_unlocked_level() -> int:
	return range(LEVEL_COUNT, 0, -1).filter(_is_level_earned).front()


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


func stars(level: int) -> int:
	return _config.get_value("stars", str(level), 0)


func star_count(level: int) -> int:
	var earned := stars(level)
	return [Star.GOAL, Star.FIRST_TRY, Star.ALL_COINS].filter(func(star: int) -> bool: return earned & star).size()


func total_stars() -> int:
	return range(1, LEVEL_COUNT + 1).map(star_count).reduce(func(a: int, b: int) -> int: return a + b)


## Soma as estrelas às que a fase já tem e paga as novas.
func earn_stars(level: int, earned: int) -> void:
	var before := star_count(level)
	_store("stars", str(level), stars(level) | earned)
	coins += (star_count(level) - before) * STAR_REWARD


func _is_level_earned(number: int) -> bool:
	return number == 1 or _config.get_value("levels", str(number), false)


func _store(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)
	var error := _config.save(save_path)
	if error != OK:
		push_warning("Não foi possível salvar o progresso: %s" % error_string(error))
