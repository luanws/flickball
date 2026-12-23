extends Control

const LEVEL_BUTTON := preload("res://scenes/ui/level_button.tscn")

@onready var _grid: Container = %Grid
@onready var _total_stars: Label = %TotalStars


func _ready() -> void:
	_total_stars.text = "%d/%d" % [Progress.total_stars(), Progress.LEVEL_COUNT * 3]
	for number in range(1, Progress.LEVEL_COUNT + 1):
		var button: BaseButton = LEVEL_BUTTON.instantiate()
		var label: Label = button.get_node("Number")
		label.text = str(number)
		button.disabled = not Progress.is_level_unlocked(number)
		label.visible = not button.disabled
		button.get_node("Padlock").visible = button.disabled
		var stars: StarRow = button.get_node("Stars")
		stars.visible = not button.disabled
		stars.show_stars(Progress.stars(number))
		button.pressed.connect(func() -> void:
			get_tree().change_scene_to_file(Progress.level_path(number)))
		_grid.add_child(button)


func _on_back_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/menu.tscn")


func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/shop.tscn")
