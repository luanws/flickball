extends Control
## Loja de bolas: o primeiro toque pede a confirmação e o segundo compra. Bolas compradas são usadas no toque.

const CARD := preload("res://scenes/ui/shop_card.tscn")
const BALLS_PER_PAGE := 10

var _page := 0
var _confirming := ""

@onready var _grid: Container = %Grid
@onready var _page_label: Label = %PageLabel
@onready var _previous_button: BaseButton = %PreviousButton
@onready var _next_button: BaseButton = %NextButton


func _ready() -> void:
	Audio.play_menu_music()
	# Abre na página da bola em uso.
	_show_page(maxi(BallSkins.ALL.keys().find(Progress.ball), 0) / BALLS_PER_PAGE)


func _show_page(page: int) -> void:
	_page = page
	_confirming = ""
	var ids := BallSkins.ALL.keys()
	var first := page * BALLS_PER_PAGE
	var last := mini(first + BALLS_PER_PAGE, ids.size())
	_page_label.text = "%d a %d" % [first + 1, last]
	_previous_button.visible = first > 0
	_next_button.visible = last < ids.size()
	for card in _grid.get_children():
		_grid.remove_child(card)
		card.queue_free()
	for id: String in ids.slice(first, last):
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


func _on_previous_pressed() -> void:
	_show_page(_page - 1)


func _on_next_pressed() -> void:
	_show_page(_page + 1)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn")
