extends Control

const LEVEL_BUTTON := preload("res://scenes/ui/level_button.tscn")

@onready var _grid: Container = %Grid


func _ready() -> void:
	for number in range(1, Progress.LEVEL_COUNT + 1):
		var button: BaseButton = LEVEL_BUTTON.instantiate()
		var label: Label = button.get_node("Number")
		label.text = str(number)
		button.disabled = not Progress.is_level_unlocked(number)
		label.visible = not button.disabled
		button.pressed.connect(func() -> void:
			get_tree().change_scene_to_file(Progress.level_path(number)))
		_grid.add_child(button)


func _on_shop_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/shop.tscn")
