extends Mechanic
## Chave: o gol fica trancado até a bola pegar todas as chaves da fase.

var _area: Area2D
var _sprite: Sprite2D
var _taken := false
var _flight: Tween


func _build() -> void:
	_area = add_zone(circle(62.0))
	_sprite = add_sprite(info.sprite, size)
	if level():
		goal().lock(self)


func _on_new_ball() -> void:
	_taken = false
	if _flight:
		_flight.kill()
	_sprite.position = Vector2.ZERO
	_sprite.modulate.a = 1.0
	goal().lock(self)


func _step(_delta: float, ball: Ball) -> void:
	if _taken:
		return
	_sprite.position.y = sin(time * 3.0) * 8.0
	_sprite.rotation = sin(time * 2.0) * 0.15
	if touches(_area, ball):
		_taken = true
		use(THROW_SOUND, 1.8)
		goal().unlock(self)
		# A chave voa até o cadeado.
		_flight = create_tween().set_trans(Tween.TRANS_QUAD)
		_flight.tween_property(_sprite, "global_position", goal().global_position, 0.3)
		_flight.tween_property(_sprite, "modulate:a", 0.0, 0.15)
