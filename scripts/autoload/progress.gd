extends Node
## Progresso salvo do jogador: moedas, bolas, rastros e especiais comprados, fases desbloqueadas e volumes.

signal coins_changed(coins: int)
signal sound_changed

const LEVEL_COUNT := 200
const LEVELS_PER_WORLD := 10
## Fases por mundo no progresso salvo antes de os mundos dobrarem de tamanho.
const OLD_LEVELS_PER_WORLD := 5
const INITIAL_COINS := 100
## Moedas ganhas pela primeira, segunda e terceira estrela de cada fase.
const STAR_REWARDS: Array[int] = [75, 125, 175]
## Quanto cada estrela pagava antes de existirem os rastros. Depois disso, o valor pago fica no progresso salvo.
const OLD_STAR_REWARD := 25
## Moedas de quem consegue todas as estrelas do jogo, uma única vez.
const ALL_STARS_PRIZE := 1_000_000
## O que a loja vende. Nas bolas e nos rastros, a chave é também o nome da propriedade com o item em uso.
const SHOP_ITEMS := {&"ball": BallSkins.ALL, &"trail": BallTrails.ALL, &"special": Specials.ALL}
## Onde ficam salvos os itens comprados de cada tipo.
const OWNED_KEYS := {&"ball": "owned", &"trail": "owned_trails"}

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

## Rastro em uso, uma chave de BallTrails.ALL.
var trail: String:
	get:
		return _config.get_value("shop", "trail", BallTrails.DEFAULT)
	set(value):
		_store("shop", "trail", value)


func _ready() -> void:
	reload()


## Relê o arquivo de progresso. Sem arquivo, vale o progresso inicial.
func reload() -> void:
	_config = ConfigFile.new()
	var error := _config.load(save_path)
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("Não foi possível ler o progresso: %s" % error_string(error))
	_move_old_levels()
	_pay_old_stars()
	_pay_prize()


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


## O primeiro item de cada tipo já vem com o jogador. Os especiais se gastam, então sempre dá para comprar mais.
func is_owned(kind: StringName, id: String) -> bool:
	if kind == &"special":
		return false
	return id == SHOP_ITEMS[kind].keys()[0] or id in _config.get_value("shop", OWNED_KEYS[kind], [])


## Compra o item e devolve se havia moedas para isso.
func buy(kind: StringName, id: String) -> bool:
	var price: int = SHOP_ITEMS[kind][id].price
	if is_owned(kind, id) or coins < price:
		return false
	if kind == &"special":
		_store("specials", id, special_count(id) + 1)
	else:
		_store("shop", OWNED_KEYS[kind], _config.get_value("shop", OWNED_KEYS[kind], []) + [id])
	coins -= price
	return true


## Quantos deste especial o jogador ainda tem.
func special_count(id: String) -> int:
	return _config.get_value("specials", id, 0)


func spend_special(id: String) -> void:
	_store("specials", id, maxi(special_count(id) - 1, 0))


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


## Quanto uma fase paga, ao todo, por essa quantidade de estrelas.
func stars_value(count: int) -> int:
	var total := 0
	for reward in STAR_REWARDS.slice(0, count):
		total += reward
	return total


## Soma as estrelas às que a fase já tem e paga as novas.
func earn_stars(level: int, earned: int) -> void:
	var before := star_count(level)
	_store("stars", str(level), stars(level) | earned)
	_store("player", "star_reward", STAR_REWARDS)
	coins += stars_value(star_count(level)) - stars_value(before)
	_pay_prize()


## O prêmio por todas as estrelas já foi pago.
func has_prize() -> bool:
	return _config.get_value("player", "all_stars_prize", false)


## Também paga, ao abrir o jogo, quem já tinha todas as estrelas.
func _pay_prize() -> void:
	if has_prize() or total_stars() < LEVEL_COUNT * Star.size():
		return
	_store("player", "all_stars_prize", true)
	coins += ALL_STARS_PRIZE


## Paga a diferença das estrelas ganhas quando valiam menos, uma única vez.
func _pay_old_stars() -> void:
	# Um número é o valor único que todas as estrelas tinham. Uma lista já é o valor por estrela.
	var paid: Variant = _config.get_value("player", "star_reward", OLD_STAR_REWARD)
	if paid is Array or total_stars() == 0:
		return
	var difference := 0
	for level in range(1, LEVEL_COUNT + 1):
		difference += stars_value(star_count(level)) - star_count(level) * int(paid)
	_store("player", "star_reward", STAR_REWARDS)
	coins += difference


## Leva o progresso de quando cada mundo tinha menos fases para os números que elas têm hoje.
func _move_old_levels() -> void:
	if _config.get_value("player", "levels_per_world", OLD_LEVELS_PER_WORLD) == LEVELS_PER_WORLD:
		return
	# Sem salvar ainda: quem está começando grava junto com o primeiro progresso.
	_config.set_value("player", "levels_per_world", LEVELS_PER_WORLD)
	var had_progress := false
	for section: String in ["levels", "stars", "level_coins"]:
		if not _config.has_section(section):
			continue
		had_progress = true
		var moved := {}
		for key in _config.get_section_keys(section):
			var index := int(key) - 1
			var world := index / OLD_LEVELS_PER_WORLD
			moved[world * LEVELS_PER_WORLD + index % OLD_LEVELS_PER_WORLD + 1] = _config.get_value(section, key)
		_config.erase_section(section)
		for number: int in moved:
			_config.set_value(section, str(number), moved[number])
	if not had_progress:
		return
	# Quem já venceu a antiga última fase de um mundo, e por isso abriu o seguinte, recebe a primeira das novas.
	for last in range(OLD_LEVELS_PER_WORLD, LEVEL_COUNT + 1, LEVELS_PER_WORLD):
		if stars(last) & Star.GOAL or _config.get_value("levels", str(last + OLD_LEVELS_PER_WORLD + 1), false):
			_config.set_value("levels", str(last + 1), true)
	_store("player", "levels_per_world", LEVELS_PER_WORLD)


func _is_level_earned(number: int) -> bool:
	return number == 1 or _config.get_value("levels", str(number), false)


func _store(section: String, key: String, value: Variant) -> void:
	_config.set_value(section, key, value)
	var error := _config.save(save_path)
	if error != OK:
		push_warning("Não foi possível salvar o progresso: %s" % error_string(error))
