extends Mechanic
## Pisos e montes que mudam o jeito de a bola rolar: folhas, areia movediça, gelo e neve.
## A onda também mora aqui: avança e recua, arrastando a bola.

const SINK_TIME := 1.6
const ICE_PUSH := 700.0
const ICE_SPEED := 1300.0

var _area: Area2D
var _inside := 0.0
var _sprite: Sprite2D


func _build() -> void:
	if info.kind == "ice":
		add_solid(box(size), false, Vector2.ZERO, 0.0)
		_area = add_zone(box(size + Vector2(0.0, 30.0)), Vector2(0.0, -20.0))
	else:
		_area = add_zone(box(size * Vector2(0.92, 0.8)), Vector2(0.0, size.y * 0.1))
	_sprite = add_sprite(info.sprite, size)


func _on_new_ball() -> void:
	_inside = 0.0


func _step(delta: float, ball: Ball) -> void:
	var drift := 0.0
	if info.kind == "wave":
		var x := sway() * reach / 2.0
		drift = (x - _sprite.position.x) / delta
		_sprite.position.x = x
		_area.position.x = x
		_sprite.flip_h = drift < 0.0
	if not touches(_area, ball):
		_inside = 0.0
		return
	if _inside == 0.0:
		use()
		if info.kind == "leaves":
			ball.linear_velocity *= 0.45
	_inside += delta
	match info.kind:
		"wave":
			ball.linear_velocity.x = lerpf(ball.linear_velocity.x, drift * 1.5, 1.0 - exp(-6.0 * delta))
		"leaves":
			ball.linear_velocity *= exp(-2.5 * delta)
		"quicksand":
			ball.linear_velocity.x *= exp(-7.0 * delta)
			ball.linear_velocity.y = minf(ball.linear_velocity.y, 45.0) if ball.linear_velocity.y > 0.0 else ball.linear_velocity.y * exp(-4.0 * delta)
			if _inside > SINK_TIME:
				ball.die()
		"ice":
			if absf(ball.linear_velocity.x) < ICE_SPEED:
				ball.linear_velocity.x += signf(ball.linear_velocity.x) * ICE_PUSH * delta
		"snow":
			ball.grow(absf(ball.linear_velocity.x) * delta / 900.0)
