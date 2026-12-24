extends Mechanic
## Ampulheta: o tempo quase para e a bola pode ser chutada mais uma vez no ar.

var _area: Area2D
var _sprite: Sprite2D
var _taken := false


func _build() -> void:
	_area = add_zone(circle(60.0))
	_sprite = add_sprite(info.sprite, size)


func _on_new_ball() -> void:
	_taken = false
	_sprite.modulate.a = 1.0


func _step(_delta: float, ball: Ball) -> void:
	_sprite.position.y = sin(time * 2.5) * 8.0
	# Quem já está no segundo chute só gasta a ampulheta depois dele.
	if not _taken and touches(_area, ball) and SecondKick.can_start(level()):
		_taken = true
		_sprite.modulate.a = 0.25
		SecondKick.new().start(ball)
		use(THROW_SOUND, 0.5)
