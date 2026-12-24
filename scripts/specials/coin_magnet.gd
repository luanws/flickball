class_name CoinMagnet
extends Special
## Ímã de moedas: puxa até a bola as moedas próximas que ainda não foram coletadas.

const REACH := 330.0
const PULL_SPEED := 900.0
const RETURN_TIME := 0.4
## Marca, em cada moeda puxada, o lugar para onde ela volta se a bola não a alcançar.
const HOME := &"home"


func _init() -> void:
	duration = 6.0
	color = Color(1.0, 0.8, 0.25)
	radius = 142.0


static func can_start(level: Level) -> bool:
	return not _free_coins(level).is_empty()


## As moedas que ainda não foram coletadas.
static func _free_coins(level: Level) -> Array[Node]:
	return level.get_children().filter(func(node: Node) -> bool: return node is Coin and node.monitoring)


func _physics_process(delta: float) -> void:
	super(delta)
	if is_queued_for_deletion():
		return
	for coin: Coin in _free_coins(level()):
		if coin.global_position.distance_to(ball.global_position) > REACH:
			continue
		if not coin.has_meta(HOME):
			coin.set_meta(HOME, coin.global_position)
		coin.global_position = coin.global_position.move_toward(ball.global_position, PULL_SPEED * delta)


func _end() -> void:
	for coin: Coin in _free_coins(level()):
		if coin.has_meta(HOME):
			coin.create_tween().tween_property(coin, "global_position", coin.get_meta(HOME), RETURN_TIME) \
					.set_trans(Tween.TRANS_SINE)


func _draw() -> void:
	if _has_ball():
		draw_circle(to_local(ball.global_position), REACH, Color(color, 0.1), true, -1.0, true)
	super()
