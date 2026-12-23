extends Control

const SOUND_ON := preload("res://assets/ui/sound_on.png")
const SOUND_OFF := preload("res://assets/ui/sound_off.png")
const FULLSCREEN_ON := preload("res://assets/ui/fullscreen_on.png")
const FULLSCREEN_OFF := preload("res://assets/ui/fullscreen_off.png")
const SOUND_ON_TINT := Color(0.4074, 0.7925, 0.4592)

@onready var _options: Control = %Options
@onready var _info_panel: Control = %InfoPanel
@onready var _sound_button: TintButton = %SoundButton
@onready var _fullscreen_button: TintButton = %FullscreenButton


func _ready() -> void:
	Audio.play_menu_music()
	_update_sound_button()
	_fullscreen_button.visible = _can_toggle_fullscreen()
	var final_y := _options.position.y
	_options.position.y = final_y + 340.0
	create_tween().tween_property(_options, "position:y", final_y, 0.5) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## A tela cheia também muda por fora do jogo, com Esc ou F11.
func _process(_delta: float) -> void:
	_fullscreen_button.texture_normal = FULLSCREEN_OFF if _is_fullscreen() else FULLSCREEN_ON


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


func _on_fullscreen_pressed() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if _is_fullscreen() \
			else DisplayServer.WINDOW_MODE_FULLSCREEN)


func _is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


## O aplicativo de celular já abre em tela cheia, e o navegador do iPhone não oferece o recurso.
func _can_toggle_fullscreen() -> bool:
	if OS.has_feature("web"):
		return bool(JavaScriptBridge.eval("Boolean(document.fullscreenEnabled || document.webkitFullscreenEnabled)"))
	return not OS.has_feature("mobile")


func _update_sound_button() -> void:
	_sound_button.texture_normal = SOUND_ON if Progress.sound_enabled else SOUND_OFF
	_sound_button.tint = SOUND_ON_TINT if Progress.sound_enabled else Color.WHITE
