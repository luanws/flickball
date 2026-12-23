class_name ShopCard
extends TextureButton
## Cartão de uma bola ou de um rastro na loja: preço, comprado ou em uso.

const PRICE_COLOR := Color(0.85, 0.45, 0.0)
const TOO_EXPENSIVE_COLOR := Color(0.7, 0.2, 0.2)
const OWNED_COLOR := Color(0.0, 0.5, 0.15)
## Amostra do rastro: centro e tamanho da bola, a ponta da linha e a velocidade simulada em pixels por segundo.
const SAMPLE_HEAD := Vector2(212, 130)
const SAMPLE_TIP := Vector2(68, 208)
const SAMPLE_BALL_SIZE := 88.0
## Pontos da linha, que precisam ser vários para a ponta afinar suavemente.
const SAMPLE_POINTS := 17
const SAMPLE_SPEED := 160.0

## Uma chave de Progress.SHOP_ITEMS e o item dela.
var kind := &"ball"
var item_id := BallSkins.DEFAULT

var _travelled := 0.0

@onready var _ball: TextureRect = %Ball
@onready var _trail: Line2D = %Trail
@onready var _padlock: Control = %Padlock
@onready var _title: Label = %Title
@onready var _ok: Control = %Ok
@onready var _price: Label = %Price


func _ready() -> void:
	var is_trail := kind == &"trail"
	_ball.texture = BallSkins.texture(Progress.ball if is_trail else item_id)
	_title.text = Progress.SHOP_ITEMS[kind][item_id].name
	_trail.visible = is_trail
	set_process(is_trail)
	if is_trail:
		# O tamanho vem antes, porque mudá-lo também desloca a bola.
		_ball.size = Vector2.ONE * SAMPLE_BALL_SIZE
		_ball.position = SAMPLE_HEAD - _ball.size / 2.0
		BallTrails.apply(_trail, item_id)
		for i in SAMPLE_POINTS:
			_trail.add_point(SAMPLE_HEAD.lerp(SAMPLE_TIP, i / (SAMPLE_POINTS - 1.0)))
	refresh(false)


func _process(delta: float) -> void:
	_travelled += SAMPLE_SPEED * delta
	BallTrails.move(_trail, _travelled, SAMPLE_HEAD.distance_to(SAMPLE_TIP))


func refresh(confirming: bool) -> void:
	var price: int = Progress.SHOP_ITEMS[kind][item_id].price
	var is_owned := Progress.is_owned(kind, item_id)
	var in_use: bool = Progress.get(kind) == item_id
	_padlock.visible = not is_owned
	_ok.visible = in_use
	_price.visible = not in_use
	if is_owned:
		_price.text = "Usar"
		_price.add_theme_color_override(&"font_color", OWNED_COLOR)
	else:
		_price.text = "Comprar?" if confirming else str(price)
		_price.add_theme_color_override(&"font_color",
				PRICE_COLOR if Progress.coins >= price else TOO_EXPENSIVE_COLOR)
