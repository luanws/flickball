extends CanvasLayer
## Barra superior e painéis de vitória, derrota e pausa de uma fase.

const PANEL_DROP := 572.0
const PANEL_TIME := 0.5
## Espera antes do painel final, para dar tempo de ver o gol ou a última bola.
const WIN_DELAY := 0.9
const LOSE_DELAY := 0.4
const POP_SCALE := 1.25
const POP_TIME := 0.35

var _panel_tween: Tween

@onready var _level: Level = owner
@onready var _attempts: Label = %Attempts
@onready var _ball: TextureRect = %Ball
@onready var _coin: TextureRect = %Coin
@onready var _pause_button: TextureButton = %PauseButton
@onready var _win_panel: Control = %WinPanel
@onready var _stars: StarRow = %Stars
@onready var _lose_panel: Control = %LosePanel
@onready var _pause_panel: Control = %PausePanel


func _ready() -> void:
	_attempts.text = str(_level.attempts)
	_ball.texture = BallSkins.texture(Progress.ball)
	_level.attempts_changed.connect(_on_attempts_changed)
	Progress.coins_changed.connect(_on_coins_changed)
	_level.won.connect(_finish.bind(_win_panel, WIN_DELAY))
	_level.lost.connect(_finish.bind(_lose_panel, LOSE_DELAY))


func _on_attempts_changed(attempts: int) -> void:
	_attempts.text = str(attempts)
	_pop(_ball)


func _on_coins_changed(_coins: int) -> void:
	_pop(_coin)


## O ícone cresce e volta ao tamanho normal, para chamar atenção para o número que mudou.
func _pop(icon: Control) -> void:
	icon.scale = Vector2.ONE * POP_SCALE
	create_tween().tween_property(icon, "scale", Vector2.ONE, POP_TIME) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _finish(panel: Control, delay: float) -> void:
	_pause_button.disabled = true
	await get_tree().create_timer(delay).timeout
	_open(panel)
	if panel == _win_panel:
		_stars.show_stars(_level.earned_stars, true)


func _open(panel: Control) -> void:
	var final_y := panel.position.y
	panel.position.y = final_y - PANEL_DROP
	panel.show()
	_panel_tween = create_tween()
	_panel_tween.tween_property(panel, "position:y", final_y, PANEL_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


func _on_pause_pressed() -> void:
	if get_tree().paused:
		return
	get_tree().paused = true
	_open(_pause_panel)


func _on_resume_pressed() -> void:
	# Termina a animação para o painel abrir da posição certa na próxima vez.
	_panel_tween.custom_step(PANEL_TIME)
	_pause_panel.hide()
	get_tree().paused = false


## Voltar abre a pausa, fecha a pausa ou, com a fase encerrada, sai para o menu.
func _on_back_requested() -> void:
	if get_tree().paused:
		_on_resume_pressed()
	elif _level.finished:
		_on_menu_pressed()
	else:
		_on_pause_pressed()


func _on_restart_pressed() -> void:
	_go_to(_level.restart_scene())


func _on_next_pressed() -> void:
	_go_to(_level.next_scene())


func _on_menu_pressed() -> void:
	_go_to(_level.menu_scene())


func _go_to(scene_path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)
