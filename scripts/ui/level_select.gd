extends Control

const LEVEL_BUTTON := preload("res://scenes/ui/level_button.tscn")
const LEVELS_PER_PAGE := 10
const LONG_NUMBER_FONT_SIZE := 60

var _page := 0

@onready var _grid: Container = %Grid
@onready var _total_stars: Label = %TotalStars
@onready var _scenery: TextureRect = $Scenery
@onready var _page_label: Label = %PageLabel
@onready var _previous_button: BaseButton = %PreviousButton
@onready var _next_button: BaseButton = %NextButton


func _ready() -> void:
	Audio.play_menu_music()
	_total_stars.text = "%d/%d" % [Progress.total_stars(), Progress.LEVEL_COUNT * 3]
	var level := Level.selected if Level.selected else Progress.last_unlocked_level()
	_show_page((level - 1) / LEVELS_PER_PAGE)


func _show_page(page: int) -> void:
	_page = page
	var first := page * LEVELS_PER_PAGE + 1
	var last := mini(first + LEVELS_PER_PAGE - 1, Progress.LEVEL_COUNT)
	_page_label.text = "%d a %d" % [first, last]
	_previous_button.visible = first > 1
	_next_button.visible = last < Progress.LEVEL_COUNT
	_scenery.texture = LevelFiles.read(Level.data_path(first)).background_texture()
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
	_show_page(_page - 1)


func _on_next_pressed() -> void:
	_show_page(_page + 1)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/menu.tscn")


func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/shop.tscn")
