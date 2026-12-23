extends Control

const SOUND_ON := preload("res://assets/ui/sound_on.png")
const SOUND_OFF := preload("res://assets/ui/sound_off.png")
const SOUND_ON_TINT := Color(0.4074, 0.7925, 0.4592)

@onready var _options: Control = %Options
@onready var _info_panel: Control = %InfoPanel
@onready var _sound_button: TintButton = %SoundButton


func _ready() -> void:
	Audio.play_menu_music()
	_update_sound_button()
	var final_y := _options.position.y
	_options.position.y = final_y + 229.5
	create_tween().tween_property(_options, "position:y", final_y, 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn")


func _on_editor_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/editor/level_editor.tscn")


func _on_info_pressed() -> void:
	_info_panel.show()


func _on_close_info_pressed() -> void:
	_info_panel.hide()


func _on_back_requested() -> void:
	if _info_panel.visible:
		_info_panel.hide()
	else:
		get_tree().quit()


func _on_sound_pressed() -> void:
	Progress.sound_enabled = not Progress.sound_enabled
	Audio.apply_sound_setting()
	_update_sound_button()


func _update_sound_button() -> void:
	_sound_button.texture_normal = SOUND_ON if Progress.sound_enabled else SOUND_OFF
	_sound_button.tint = SOUND_ON_TINT if Progress.sound_enabled else Color.WHITE
