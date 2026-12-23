extends Control

const LEVEL_BUTTON := preload("res://scenes/ui/level_button.tscn")
const LEVELS_PER_WORLD := 5
const LONG_NUMBER_FONT_SIZE := 60

## Mundo na tela, a partir de 0. Cada mundo reúne as fases seguidas de um mesmo cenário.
var _world := 0

@onready var _grid: Container = %Grid
@onready var _total_stars: Label = %TotalStars
@onready var _scenery: TextureRect = $Scenery
@onready var _world_name: Label = %WorldName
@onready var _page_label: Label = %PageLabel
@onready var _previous_button: BaseButton = %PreviousButton
@onready var _next_button: BaseButton = %NextButton


func _ready() -> void:
	Audio.play_menu_music()
	_total_stars.text = "%d/%d" % [Progress.total_stars(), Progress.LEVEL_COUNT * 3]
	var level := Level.selected if Level.selected else Progress.last_unlocked_level()
	_show_world((level - 1) / LEVELS_PER_WORLD)


func _show_world(world: int) -> void:
	_world = world
	var first := world * LEVELS_PER_WORLD + 1
	var last := mini(first + LEVELS_PER_WORLD - 1, Progress.LEVEL_COUNT)
	var data := LevelFiles.read(Level.data_path(first))
	_world_name.text = LevelData.BACKGROUNDS[data.background]
	_page_label.text = "Mundo %d" % (world + 1)
	_previous_button.visible = first > 1
	_next_button.visible = last < Progress.LEVEL_COUNT
	_scenery.texture = data.background_texture()
	for button in _grid.get_children():
		_grid.remove_child(button)
		button.queue_free()
	for number in range(first, last + 1):
		var button: BaseButton = LEVEL_BUTTON.instantiate()
		var label: Label = button.get_node("Number")
		label.text = str(number)
		if number >= 100:
			label.add_theme_font_size_override(&"font_size", LONG_NUMBER_FONT_SIZE)
		button.disabled = not Progress.is_level_unlocked(number)
		label.visible = not button.disabled
		button.get_node("Padlock").visible = button.disabled
		var stars: StarRow = button.get_node("Stars")
		stars.visible = not button.disabled
		stars.show_stars(Progress.stars(number))
		button.pressed.connect(func() -> void:
			get_tree().change_scene_to_file(Level.select(number)))
		_grid.add_child(button)


func _on_previous_pressed() -> void:
	_show_world(_world - 1)


func _on_next_pressed() -> void:
	_show_world(_world + 1)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/menu.tscn")


func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/shop.tscn")
