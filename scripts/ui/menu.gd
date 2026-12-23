extends Control

const SOUND_ON := preload("res://assets/ui/sound_on.png")
const SOUND_OFF := preload("res://assets/ui/sound_off.png")
const FULLSCREEN_ON := preload("res://assets/ui/fullscreen_on.png")
const FULLSCREEN_OFF := preload("res://assets/ui/fullscreen_off.png")
const SOUND_ON_TINT := Color(0.4074, 0.7925, 0.4592)
const SOUND_OFF_TINT := Color(0.6, 0.6, 0.6)
const BALL_JUMP := 60.0
const BALL_JUMP_TIME := 0.5
const PANEL_TIME := 0.25

@onready var _info_panel: Control = %InfoPanel
@onready var _settings_panel: Control = %SettingsPanel
@onready var _ball: TextureRect = %Ball
@onready var _ball_shadow: Control = %BallShadow
@onready var _sound_button: TintButton = %SoundButton
@onready var _fullscreen_button: TintButton = %FullscreenButton


func _ready() -> void:
	Audio.play_menu_music()
	_update_sound_button()
	_fullscreen_button.visible = _can_toggle_fullscreen()
	Progress.sound_changed.connect(_update_sound_button)
	_ball.texture = BallSkins.texture(Progress.ball)
	_bounce_ball()


## A tela cheia também muda por fora do jogo, com Esc ou F11.
func _process(_delta: float) -> void:
	_fullscreen_button.texture_normal = FULLSCREEN_OFF if _is_fullscreen() else FULLSCREEN_ON


## A bola quica sem parar, e a sombra encolhe enquanto ela sobe.
func _bounce_ball() -> void:
	var ground := _ball.offset_top
	var move := func(height: float) -> void:
		_ball.offset_top = ground - height * BALL_JUMP
		_ball.offset_bottom = _ball.offset_top + _ball.pivot_offset.y * 2.0
		_ball_shadow.scale = Vector2.ONE * (1.0 - height * 0.35)
	var bounce := create_tween().set_loops()
	bounce.tween_method(move, 0.0, 1.0, BALL_JUMP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	bounce.tween_method(move, 1.0, 0.0, BALL_JUMP_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	create_tween().set_loops().tween_property(_ball, "rotation", TAU, 6.0).from(0.0)


func _open(panel: Control) -> void:
	panel.show()
	var box: Control = panel.get_node("Panel")
	box.pivot_offset = box.size / 2.0
	create_tween().tween_property(box, "scale", Vector2.ONE, PANEL_TIME).from(Vector2.ONE * 0.8) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_play_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/ui/level_select.tscn")


func _on_editor_pressed() -> void:
	get_tree().change_scene_to_file("res://scenes/editor/level_editor.tscn")


func _on_info_pressed() -> void:
	_open(_info_panel)


func _on_settings_pressed() -> void:
	_open(_settings_panel)


func _on_close_info_pressed() -> void:
	_info_panel.hide()


func _on_back_requested() -> void:
	if _info_panel.visible:
		_info_panel.hide()
	elif _settings_panel.visible:
		_settings_panel.hide()
	else:
		get_tree().quit()


func _on_sound_pressed() -> void:
	Progress.sound_enabled = not Progress.sound_enabled
	Audio.apply_sound_setting()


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
	_sound_button.tint = SOUND_ON_TINT if Progress.sound_enabled else SOUND_OFF_TINT
