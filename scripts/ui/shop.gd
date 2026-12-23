extends Control
## Loja de bolas e rastros: o primeiro toque pede a confirmação e o segundo compra. O que já foi comprado é usado no toque.

const CARD := preload("res://scenes/ui/shop_card.tscn")
const ITEMS_PER_PAGE := 10
const SELECTED_TAB_COLOR := Color(0.1, 0.72, 0.25)
const TAB_COLOR := Color(0.1417, 0.6672, 0.8585)

## O que está à venda agora, uma chave de Progress.SHOP_ITEMS.
var _kind := &"ball"
var _page := 0
var _confirming := ""

@onready var _grid: Container = %Grid
@onready var _page_label: Label = %PageLabel
@onready var _previous_button: BaseButton = %PreviousButton
@onready var _next_button: BaseButton = %NextButton
@onready var _tabs := {&"ball": %BallsTab, &"trail": %TrailsTab}


func _ready() -> void:
	Audio.play_menu_music()
	_show_kind(_kind)


## Abre na página do item em uso.
func _show_kind(kind: StringName) -> void:
	_kind = kind
	for tab: StringName in _tabs:
		_tabs[tab].tint = SELECTED_TAB_COLOR if tab == kind else TAB_COLOR
	_show_page(maxi(Progress.SHOP_ITEMS[kind].keys().find(Progress.get(kind)), 0) / ITEMS_PER_PAGE)


func _show_page(page: int) -> void:
	_page = page
	_confirming = ""
	var ids: Array = Progress.SHOP_ITEMS[_kind].keys()
	var first := page * ITEMS_PER_PAGE
	var last := mini(first + ITEMS_PER_PAGE, ids.size())
	_page_label.text = "%d a %d" % [first + 1, last]
	_previous_button.visible = first > 0
	_next_button.visible = last < ids.size()
	for card in _grid.get_children():
		_grid.remove_child(card)
		card.queue_free()
	for id: String in ids.slice(first, last):
		var card: ShopCard = CARD.instantiate()
		card.name = id
		card.kind = _kind
		card.item_id = id
		card.pressed.connect(_on_card_pressed.bind(id))
		_grid.add_child(card)


func _on_card_pressed(id: String) -> void:
	if Progress.is_owned(_kind, id):
		Progress.set(_kind, id)
		_confirming = ""
	elif _confirming == id:
		if Progress.buy(_kind, id):
			Progress.set(_kind, id)
		_confirming = ""
	elif Progress.coins >= Progress.SHOP_ITEMS[_kind][id].price:
		_confirming = id
	else:
		_confirming = ""
	for card: ShopCard in _grid.get_children():
		card.refresh(card.item_id == _confirming)


func _on_previous_pressed() -> void:
	_show_page(_page - 1)


func _on_next_pressed() -> void:
	_show_page(_page + 1)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn")
