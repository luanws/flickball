extends Mechanic
## Balão: leva a bola para cima, com um pouco do embalo dela, até o toque na tela estourá-lo.

const HINT := "Toque para estourar"
## Do centro da bola até o centro do balão que a carrega.
const ABOVE := Vector2(0.0, -118.0)
## Parte da velocidade de lado da bola que continua valendo no ar.
const DRIFT := 0.35
const MAX_DRIFT := 220.0

var _area: Area2D
var _sprite: Sprite2D
var _hint: Label
var _held: Ball
var _velocity := Vector2.ZERO
var _risen := 0.0
var _popped := false


func _build() -> void:
	_area = add_zone(circle(68.0), Vector2(0.0, -12.0))
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)


func _on_new_ball() -> void:
	_held = null
	_popped = false
	_hint.hide()
	_sprite.position = Vector2.ZERO
	_sprite.scale = size / _sprite.texture.get_size()
	_sprite.modulate.a = 1.0


func _step(delta: float, ball: Ball) -> void:
	if _popped:
		return
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_held = null
			return
		var next := _held.global_position + _velocity * delta
		_risen -= _velocity.y * delta
		if not fits(next):
			# Encostado em uma parede, ele sobe rente a ela.
			next.x = _held.global_position.x
		if _risen >= reach or not fits(next):
			_pop()
			return
		_held.global_position = next
		_sprite.position = _sprite.position.lerp(to_local(next + ABOVE), 0.15)
		_sprite.rotation = sin(time * 4.0) * 0.08
		_hint.global_position = next + Vector2(-_hint.size.x / 2.0, 60.0)
		return
	_sprite.position.y = sin(time * 2.0) * 10.0
	if touches(_area, ball):
		_held = ball
		_risen = 0.0
		_velocity = Vector2(clampf(ball.linear_velocity.x * DRIFT, -MAX_DRIFT, MAX_DRIFT), -speed)
		ball.hold(self)
		_hint.show()
		use(HIT_SOUND, 1.4)


func tapped() -> void:
	if _held:
		_pop()


func _pop() -> void:
	var ball := _held
	_held = null
	_popped = true
	_hint.hide()
	ball.release(_velocity * Vector2(1.0, 0.5))
	Audio.play(HIT_SOUND, 0.0, 2.2)
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", _sprite.scale * 1.5, 0.1)
	tween.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.1)
