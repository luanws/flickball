class_name ShopCard
extends TextureButton
## Cartão de uma bola na loja: preço, comprada ou em uso.

const PRICE_COLOR := Color(0.85, 0.45, 0.0)
const TOO_EXPENSIVE_COLOR := Color(0.7, 0.2, 0.2)
const OWNED_COLOR := Color(0.0, 0.5, 0.15)

var ball_id := BallSkins.DEFAULT

@onready var _ball: TextureRect = %Ball
@onready var _padlock: Control = %Padlock
@onready var _title: Label = %Title
@onready var _ok: Control = %Ok
@onready var _price: Label = %Price


func _ready() -> void:
	_ball.texture = BallSkins.texture(ball_id)
	_title.text = BallSkins.ALL[ball_id].name
	refresh(false)


func refresh(confirming: bool) -> void:
	var price: int = BallSkins.ALL[ball_id].price
	var is_owned := Progress.is_ball_owned(ball_id)
	var in_use := Progress.ball == ball_id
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
