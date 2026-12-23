extends Mechanic
## Segura a bola e depois a solta: teia, tronco oco, elefante, redemoinho, planta carnívora,
## macaco, catapulta, cacto e mão de zumbi.

## Quem passa mais rápido que isto escapa da mão de zumbi.
const ZOMBIE_SPEED := 650.0
const SUCTION := 4200.0
## Onde o cipó do macaco continua no quadro, em pixels a partir do centro dele.
const VINE_JOINT := Vector2(47.0, -163.0)

var _area: Area2D
var _suction: Area2D
var _sprite: Sprite2D
var _held: Ball
var _held_time := 0.0
var _incoming := Vector2.ZERO
var _entry := Vector2.ZERO
## Lado do tronco por onde a bola sai: 1 é a ponta para onde ele aponta.
var _exit_side := 1.0
var _spent := false
## Tempo desde que soltou a bola, para o gesto do arremesso.
var _since_throw := INF


func _build() -> void:
	match info.kind:
		"log":
			rotation = direction.angle()
			var shell := size - Vector2(20.0, 0.0)
			add_solid(box(shell))
			_area = add_zone(box(Vector2(24.0, size.y * 0.6)), Vector2(-size.x / 2.0, 0.0))
			add_shape(_area, box(Vector2(24.0, size.y * 0.6)), Vector2(size.x, 0.0))
		"elephant":
			_area = add_zone(circle(48.0), Vector2(-size.x * 0.42, -size.y * 0.1))
			_suction = add_zone(box(Vector2(220.0, 200.0)), Vector2(-size.x * 0.42 - 110.0, -size.y * 0.1))
		"cactus":
			_area = add_zone(circle(size.x * 0.45))
		_:
			_area = add_zone(circle(minf(size.x, size.y) * 0.36))
	_sprite = add_sprite(info.sprite, size)
	if info.kind == "catapult" and direction.x < 0.0:
		_sprite.flip_h = true
	if info.kind == "monkey":
		_sprite.flip_h = direction.x > 0.0
		_hang_vine()


## O cipó desce de fora da tela até a mão do macaco. É filho do sprite para acompanhar cada movimento.
func _hang_vine() -> void:
	var vine := Sprite2D.new()
	vine.texture = load(SPRITES % "monkey_vine")
	vine.flip_h = _sprite.flip_h
	var side := -1.0 if vine.flip_h else 1.0
	vine.position = Vector2(VINE_JOINT.x * side, VINE_JOINT.y - vine.texture.get_height() / 2.0)
	_sprite.add_child(vine)


func _on_new_ball() -> void:
	_held = null
	_spent = false


func _step(delta: float, ball: Ball) -> void:
	_since_throw += delta
	_pose(ball)
	if info.kind == "whirl":
		_sprite.rotation += delta * (12.0 if _held else 3.0)
	if info.kind == "monkey" and _held == null:
		var offset := axis * sway() * reach / 2.0
		_area.position = offset
		_sprite.position = offset
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_held = null
			return
		_held_time += delta
		_hold()
		return
	if _suction and _lock <= 0.0 and touches(_suction, ball):
		var pull := _area.global_position - ball.global_position
		ball.apply_central_force(pull.normalized() * SUCTION * ball.mass)
	if _lock > 0.0 or _spent or not touches(_area, ball):
		return
	if info.kind == "zombie" and ball.linear_velocity.length() > ZOMBIE_SPEED:
		return
	_grab(ball)


## Quadro de cada momento: esperando, segurando a bola e arremessando.
func _pose(ball: Ball) -> void:
	var idle := int(time * 3.0)
	var chewing := int(_held_time * 9.0) % 2
	match info.kind:
		"elephant":
			var sucking := _held != null or (_lock <= 0.0 and touches(_suction, ball))
			_sprite.frame = 3 if _since_throw < 0.4 else 2 if sucking else int(idle % 6 == 0)
		"plant":
			if _held:
				_sprite.frame = 1 if _held_time < 0.08 else 2 + chewing
			else:
				_sprite.frame = 1 if _since_throw < 0.1 or idle % 7 == 0 else 0
		"monkey":
			_sprite.frame = 2 if _held else 3 if _since_throw < 0.35 else idle % 2
		"zombie":
			_sprite.frame = (2 if _held_time < 0.1 else 3) if _held else idle % 2
		"catapult":
			# O braço sobe de uma vez, fica no alto e volta aos poucos.
			_sprite.frame = 0
			if _since_throw < 0.9:
				_sprite.frame = 3 if _since_throw < 0.5 else 2 if _since_throw < 0.7 else 1


func _grab(ball: Ball) -> void:
	_incoming = ball.linear_velocity
	_entry = ball.global_position
	if info.kind == "log":
		_exit_side = 1.0 if to_local(ball.global_position).x < 0.0 else -1.0
		ball.hide()
	use(HIT_SOUND, 0.8)
	squash(_sprite, 0.12)
	if info.kind == "cactus":
		# Uma vez por bola: ela fica presa e pode ser chutada de novo dali.
		_spent = true
		ball.stick()
		return
	_held = ball
	_held_time = 0.0
	ball.hold(self)


func _hold() -> void:
	var progress := clampf(_held_time / info.hold, 0.0, 1.0)
	var target := _area.global_position
	match info.kind:
		"log":
			target = global_position
		"whirl":
			target = global_position + Vector2.from_angle(progress * TAU * 2.0) * 60.0
		"zombie":
			target = _area.global_position + Vector2.DOWN * 70.0 * progress
		"catapult":
			# A concha fica do lado oposto ao do arremesso.
			target = global_position + Vector2(-0.4 * size.x * signf(direction.x), -0.3 * size.y)
		"plant":
			_held.visible = _held_time < 0.1
	_held.global_position = _entry.lerp(target, minf(_held_time / 0.12, 1.0))
	if _held_time >= info.hold:
		_let_go()


func _let_go() -> void:
	var ball := _held
	_held = null
	_since_throw = 0.0
	_lock = 0.7
	ball.show()
	var velocity := direction * speed
	match info.kind:
		"zombie":
			ball.die()
			return
		"web":
			velocity = Vector2.ZERO
		"plant":
			velocity = -_incoming.normalized() * maxf(_incoming.length(), 700.0)
		"log":
			velocity = direction * _exit_side * maxf(speed, _incoming.length() * 0.8)
			ball.global_position = to_global(Vector2(_exit_side * (size.x / 2.0 + Ball.RADIUS + 6.0), 0.0))
		"elephant":
			ball.global_position = _area.global_position + direction * 50.0
	ball.release(velocity)
	squash(_sprite, 0.2)
	Audio.play(THROW_SOUND, -4.0, 0.9)
