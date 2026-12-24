class_name Special
extends Node2D
## Efeito que dura um tempo sobre a bola em jogo, com um anel que mostra quanto falta.
## Pode vir de um especial comprado na loja ou de uma mecânica da fase.
##
## Usado antes do chute, ele já age, mas o tempo só conta depois que a bola sai. Os que têm
## `tap_hint` esperam um toque na tela com a bola em voo, para o jogador escolher o momento.

const HINT_HEIGHT := 170.0

## Os que deixam o tempo mais lento agora. Entre vários, vale o mais lento.
static var _slowing: Array[Special] = []

var ball: Ball
var duration := 1.0
## Velocidade do tempo durante o efeito. Abaixo de 1, `duration` conta segundos reais.
var time_scale := 1.0
var color := Color.WHITE
var radius := 78.0
## Cor que cobre a fase durante o efeito.
var tint := Color.TRANSPARENT
var hint_text := ""
var tap_hint := ""

var _left := 0.0
var _acting := false
var _counting := false
var _hint: Label


## O efeito serviria para alguma coisa agora.
static func can_start(_level: Level) -> bool:
	return true


## Começa a agir sobre a bola.
func start(target: Ball) -> void:
	ball = target
	_left = duration
	ball.get_parent().add_child(self)


func finish() -> void:
	set_physics_process(false)
	_release_time()
	if _acting:
		_end()
	queue_free()


func level() -> Level:
	return get_parent() as Level


func _ready() -> void:
	_hint = Mechanic.hint_label(tap_hint)
	add_child(_hint)
	if ball.kicked or not tap_hint:
		_act()
	_follow_ball()


func _physics_process(delta: float) -> void:
	_counting = _counting or _is_counting()
	if _acting and _counting:
		# O passo da física encolhe junto com o tempo.
		_left -= delta / Engine.time_scale if time_scale < 1.0 else delta
	if _is_over():
		finish()
	else:
		_follow_ball()


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	if is_waiting_tap() and get_script().can_start(level()):
		# Um toque ativa um especial só, e nenhuma mecânica junto.
		get_viewport().set_input_as_handled()
		_act()
		Audio.play(Mechanic.THROW_SOUND, -4.0, 0.6)


func _exit_tree() -> void:
	_release_time()


func _notification(what: int) -> void:
	# O menu de pausa anima na velocidade normal.
	match what:
		NOTIFICATION_PAUSED:
			Engine.time_scale = 1.0
		NOTIFICATION_UNPAUSED:
			_update_time()


func _draw() -> void:
	if _acting and tint.a > 0.0:
		draw_rect(Rect2(-9000.0, -5000.0, 18000.0, 10000.0), tint)
	if not _has_ball():
		return
	var center := to_local(ball.global_position)
	draw_arc(center, radius, 0.0, TAU, 48, Color(0.0, 0.0, 0.0, 0.4), 13.0, true)
	draw_arc(center, radius, -PI / 2.0, -PI / 2.0 + TAU * maxf(_left / duration, 0.0), 48, color, 8.0, true)


## Guardado para um toque, com a bola já em voo. No segundo chute, o toque é para mirar.
func is_waiting_tap() -> bool:
	return not _acting and _has_ball() and ball.kicked and not ball.can_rekick and not level().finished


func _act() -> void:
	_acting = true
	_hint.text = hint_text
	if time_scale < 1.0:
		_slowing.append(self)
		_update_time()
	_begin()


## O efeito entrou em ação.
func _begin() -> void:
	pass


## Hora de desfazer o que o efeito mudou. A bola pode não existir mais.
func _end() -> void:
	pass


## O tempo começou a contar. Depois disso, ele não para mais.
func _is_counting() -> bool:
	return _has_ball() and ball.kicked


func _is_over() -> bool:
	return _left <= 0.0 or not _has_ball() or level().finished


func _has_ball() -> bool:
	return is_instance_valid(ball) and not ball.is_queued_for_deletion()


func _follow_ball() -> void:
	_hint.visible = _has_ball() and (_acting or _is_next_tap())
	if _has_ball():
		_hint.global_position = ball.global_position + Vector2(-_hint.size.x / 2.0, -HINT_HEIGHT)
	queue_redraw()


## O toque vai para o último especial guardado, então só a dica dele aparece.
func _is_next_tap() -> bool:
	var waiting := level().get_children().filter(func(node: Node) -> bool: return node is Special and node.is_waiting_tap())
	return not waiting.is_empty() and waiting.back() == self


func _release_time() -> void:
	if self in _slowing:
		_slowing.erase(self)
		_update_time()


static func _update_time() -> void:
	Engine.time_scale = _slowing.reduce(
			func(slowest: float, special: Special) -> float: return minf(slowest, special.time_scale), 1.0)
