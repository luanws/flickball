extends Mechanic
## Ampulheta: o tempo quase para e a bola pode ser chutada mais uma vez no ar.

const SLOW := 0.03
## Tempo real para dar o segundo chute.
const DURATION := 4.0
const HINT := "Chute de novo!"
const TINT := Color(1.0, 0.45, 0.7, 0.14)
const RING_COLOR := Color(1.0, 0.85, 0.2)
const RING_RADIUS := 78.0

var _area: Area2D
var _sprite: Sprite2D
var _hint: Label
var _ball: Ball
var _left := 0.0
var _taken := false


func _build() -> void:
	_area = add_zone(circle(60.0))
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)


func _on_new_ball() -> void:
	_finish()
	_taken = false
	_sprite.modulate.a = 1.0


func _step(delta: float, ball: Ball) -> void:
	_sprite.position.y = sin(time * 2.5) * 8.0
	if _ball:
		# O passo da física encolhe junto com o tempo.
		_left -= delta / SLOW
		if _left <= 0.0 or ball != _ball or ball.holder or level().finished:
			_finish()
			return
		_hint.global_position = ball.global_position + Vector2(-_hint.size.x / 2.0, -170.0)
		queue_redraw()
	elif not _taken and touches(_area, ball):
		_taken = true
		_ball = ball
		_left = DURATION
		_ball.can_rekick = true
		_ball.kicked_again.connect(_finish, CONNECT_ONE_SHOT)
		_sprite.modulate.a = 0.25
		_hint.show()
		Engine.time_scale = SLOW
		use(THROW_SOUND, 0.5)


## O tempo volta ao normal, com ou sem o segundo chute.
func _finish() -> void:
	if _left <= 0.0 and _ball == null:
		return
	if is_instance_valid(_ball):
		_ball.end_rekick()
		if _ball.kicked_again.is_connected(_finish):
			_ball.kicked_again.disconnect(_finish)
	_ball = null
	_left = 0.0
	_hint.hide()
	Engine.time_scale = 1.0
	queue_redraw()


func _notification(what: int) -> void:
	# O menu de pausa anima na velocidade normal.
	if _left <= 0.0:
		return
	match what:
		NOTIFICATION_PAUSED, NOTIFICATION_EXIT_TREE:
			Engine.time_scale = 1.0
		NOTIFICATION_UNPAUSED:
			Engine.time_scale = SLOW


func _draw() -> void:
	if not is_instance_valid(_ball):
		return
	draw_rect(Rect2(-9000.0, -5000.0, 18000.0, 10000.0), TINT)
	var center := to_local(_ball.global_position)
	draw_arc(center, RING_RADIUS, 0.0, TAU, 48, Color(0.0, 0.0, 0.0, 0.4), 14.0, true)
	draw_arc(center, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * _left / DURATION, 48, RING_COLOR, 9.0, true)
