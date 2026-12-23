extends Mechanic
## Folha planadora: vai junto com a bola que a pegar. Segurar o dedo na tela faz a bola planar.

const HINT := "Segure para planar"
## Tempo total de voo de cada folha.
const DURATION := 2.5
const FALL_SPEED := 70.0
const ABOVE := Vector2(0.0, -88.0)
const RING_RADIUS := 70.0
const RING_COLOR := Color(1.0, 0.7, 0.2)

var _area: Area2D
var _sprite: Sprite2D
var _hint: Label
var _taken := false
var _left := 0.0


func _build() -> void:
	_area = add_zone(circle(66.0))
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)


func _on_new_ball() -> void:
	_taken = false
	_left = 0.0
	_hint.hide()
	_sprite.position = Vector2.ZERO
	_sprite.modulate.a = 1.0
	queue_redraw()


func _step(delta: float, ball: Ball) -> void:
	if not _taken:
		_sprite.position.y = sin(time * 2.2) * 10.0
		_sprite.rotation = sin(time * 1.6) * 0.18
		if touches(_area, ball):
			_taken = true
			_left = DURATION
			_hint.show()
			use(THROW_SOUND, 1.6)
		return
	if _left <= 0.0 or ball == null:
		return
	var gliding := is_gliding() and ball.holder == null
	if gliding:
		_left -= delta
		_hint.hide()
		ball.linear_velocity.y = minf(ball.linear_velocity.y, FALL_SPEED)
	# Fechada, a folha espera de lado, menor.
	var above := ball.global_position + ABOVE
	_sprite.global_position = _sprite.global_position.lerp(above, 0.5)
	_sprite.rotation = sin(time * 5.0) * 0.1 if gliding else 0.9
	_sprite.scale = size / _sprite.texture.get_size() * (1.0 if gliding else 0.6)
	_hint.global_position = above + Vector2(-_hint.size.x / 2.0, -120.0)
	if _left <= 0.0:
		create_tween().tween_property(_sprite, "modulate:a", 0.0, 0.3)
	queue_redraw()


func is_gliding() -> bool:
	return _taken and pressing and _left > 0.0


func _draw() -> void:
	var ball := current_ball()
	if not _taken or _left <= 0.0 or ball == null:
		return
	var center := to_local(ball.global_position)
	draw_arc(center, RING_RADIUS, 0.0, TAU, 48, Color(0.0, 0.0, 0.0, 0.4), 13.0, true)
	draw_arc(center, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * _left / DURATION, 48, RING_COLOR, 8.0, true)
