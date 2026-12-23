extends Control
## Loja de bolas: o primeiro toque pede a confirmação e o segundo compra. Bolas compradas são usadas no toque.

const CARD := preload("res://scenes/ui/shop_card.tscn")

var _confirming := ""

@onready var _grid: Container = %Grid


func _ready() -> void:
	Audio.play_menu_music()
	for id: String in BallSkins.ALL:
		var card: ShopCard = CARD.instantiate()
		card.name = id
		card.ball_id = id
		card.pressed.connect(_on_card_pressed.bind(id))
		_grid.add_child(card)


func _on_card_pressed(id: String) -> void:
	if Progress.is_ball_owned(id):
		Progress.ball = id
		_confirming = ""
	elif _confirming == id:
		if Progress.buy_ball(id):
			Progress.ball = id
		_confirming = ""
	elif Progress.coins >= BallSkins.ALL[id].price:
		_confirming = id
	else:
		_confirming = ""
	for card: ShopCard in _grid.get_children():
		card.refresh(card.ball_id == _confirming)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn")
