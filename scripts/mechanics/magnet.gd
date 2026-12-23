extends Mechanic
## Ímã: puxa a bola enquanto o jogador segura o dedo na tela. `range` é até onde ele alcança.

const HINT := "Segure para puxar"
const PULL := 3600.0
## Perto do centro o puxão enfraquece, e a bola para ali em vez de ficar em volta.
const SOFTNESS := 30.0
const DRAG := 2.2
## Freio a mais bem perto dele.
const HOLD_DISTANCE := 130.0
const HOLD_DRAG := 9.0
const RING_COLOR := Color(1.0, 0.4, 0.4)

var _sprite: Sprite2D
var _hint: Label
var _pulling := false


func _build() -> void:
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)
	_hint.visible = level() != null


func _on_new_ball() -> void:
	_pulling = false
	queue_redraw()


func _step(delta: float, ball: Ball) -> void:
	var was_pulling := _pulling
	_pulling = false
	if ball and ball.holder == null:
		var pull := global_position - ball.global_position
		if pull.length() <= reach:
			# As pontas acompanham a bola.
			_sprite.rotation = lerp_angle(_sprite.rotation, pull.angle() + PI / 2.0, 0.15)
			if pressing:
				_pulling = true
				ball.sleeping = false
				ball.apply_central_force((pull.normalized() * minf(PULL, pull.length() * SOFTNESS) \
						- ball.linear_velocity * (HOLD_DRAG if pull.length() < HOLD_DISTANCE else DRAG)) * ball.mass)
	if _pulling and not was_pulling:
		_hint.hide()
		use(HIT_SOUND, 0.5)
	if _pulling or was_pulling:
		queue_redraw()


func _draw() -> void:
	draw_arc(Vector2.ZERO, reach, 0.0, TAU, 72, Color(RING_COLOR, 0.35), 5.0, true)
	if not _pulling:
		return
	# Anéis que se fecham em direção ao ímã.
	for i in 3:
		var part := 1.0 - fposmod(time * 1.4 + i / 3.0, 1.0)
		draw_arc(Vector2.ZERO, reach * part, 0.0, TAU, 64, Color(RING_COLOR, 0.7 * (1.0 - part)), 7.0, true)
