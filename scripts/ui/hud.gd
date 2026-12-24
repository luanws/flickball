extends CanvasLayer
## Barra superior e painéis de vitória, derrota e pausa de uma fase.

const PANEL_DROP := 572.0
const PANEL_TIME := 0.5
## Espera antes do painel final, para dar tempo de ver o gol ou a última bola.
const WIN_DELAY := 0.9
const LOSE_DELAY := 0.4
## Opacidade do botão de reiniciar a bola quando não há chute para desistir.
const DISABLED_ALPHA := 0.35
const SPECIAL_BUTTON := preload("res://scenes/ui/special_button.tscn")

var _panel_tween: Tween

@onready var _level: Level = owner
@onready var _attempts: Label = %Attempts
@onready var _ball: TextureRect = %Ball
@onready var _pause_button: TextureButton = %PauseButton
@onready var _reset_button: TextureButton = %ResetButton
@onready var _previous_level_button: TextureButton = %PreviousLevelButton
@onready var _next_level_button: TextureButton = %NextLevelButton
@onready var _specials: Container = %Specials
@onready var _win_panel: Control = %WinPanel
@onready var _prize: Control = %Prize
@onready var _stars: StarRow = %Stars
@onready var _lose_panel: Control = %LosePanel
@onready var _pause_panel: Control = %PausePanel
@onready var _edit_button: TextureButton = %EditButton


func _ready() -> void:
	_attempts.text = str(_level.attempts)
	_ball.texture = BallSkins.texture(Progress.ball)
	# Só ao rodar pelo Godot, onde dá para gravar em res://. No teste do editor, o menu já volta para ele.
	var debugging := OS.has_feature("editor") and not _level is CustomLevel
	_edit_button.visible = debugging
	_previous_level_button.visible = debugging and _level.number > 1
	_next_level_button.visible = debugging and _level.number < Progress.LEVEL_COUNT
	# A fase do editor não mexe no progresso, então também não gasta especiais.
	if not _level is CustomLevel:
		_add_special_buttons()
	_level.attempts_changed.connect(_on_attempts_changed)
	_level.won.connect(_finish.bind(_win_panel, WIN_DELAY))
	_level.lost.connect(_finish.bind(_lose_panel, LOSE_DELAY))


func _process(_delta: float) -> void:
	_reset_button.disabled = not _can_reset_ball()
	_reset_button.modulate.a = DISABLED_ALPHA if _reset_button.disabled else 1.0


func _add_special_buttons() -> void:
	for id: String in Specials.ALL:
		var button: SpecialButton = SPECIAL_BUTTON.instantiate()
		button.name = id
		button.special_id = id
		button.level = _level
		_specials.add_child(button)


## O botão direito do mouse é um atalho para reiniciar a bola, e as teclas de número, para os especiais.
func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo:
		# A tecla segue a ordem do que está na tela, e não a da tabela.
		var buttons := _specials.get_children().filter(func(special: SpecialButton) -> bool: return special.visible)
		var index := key.keycode - KEY_1
		if index >= 0 and index < buttons.size():
			buttons[index].use()
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_RIGHT and button.pressed:
		_on_reset_pressed()


## Só há o que reiniciar com a bola em jogo.
func _can_reset_ball() -> bool:
	return not get_tree().paused and not _level.finished \
			and is_instance_valid(_level.ball) and _level.ball.kicked


func _on_attempts_changed(attempts: int) -> void:
	_attempts.text = str(attempts)
	IconPop.play(_ball)


func _finish(panel: Control, delay: float) -> void:
	_pause_button.disabled = true
	await get_tree().create_timer(delay).timeout
	_open(panel)
	if panel == _win_panel:
		_stars.show_stars(_level.earned_stars, true)
		_prize.visible = _level.won_prize


func _open(panel: Control) -> void:
	var final_y := panel.position.y
	panel.position.y = final_y - PANEL_DROP
	panel.show()
	_panel_tween = create_tween()
	_panel_tween.tween_property(panel, "position:y", final_y, PANEL_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)


## Desiste do chute: gasta uma tentativa e a bola volta ao início.
func _on_reset_pressed() -> void:
	if _can_reset_ball():
		_level.ball.die()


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


## Abre no editor a fase do jogo. Salvar lá grava no arquivo dela.
func _on_edit_pressed() -> void:
	var path := Level.data_path(_level.number)
	EditorSession.open(LevelFiles.read(path), path)
	_go_to(CustomLevel.EDITOR_SCENE)


func _on_previous_level_pressed() -> void:
	_go_to(Level.select(_level.number - 1))


func _on_next_pressed() -> void:
	_go_to(_level.next_scene())


func _on_menu_pressed() -> void:
	_go_to(_level.menu_scene())


func _go_to(scene_path: String) -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(scene_path)
