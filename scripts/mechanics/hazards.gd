extends Mechanic
## Perigos dos mundos: colmeia, estalactite e lava que sobe.

const BEES := 4
const BEE_SPEED := 330.0
const BEE_TIME := 4.0
const LAVA_WIDTH := 4200.0

var _body: Node2D
var _sprite: Sprite2D
var _sensor: Area2D
var _bees: Array[Hazard] = []
var _bee_time := 0.0
var _falling := false
var _fall_speed := 0.0
var _wait := 0.0


func _build() -> void:
	match info.kind:
		"beehive":
			_body = add_solid(circle(size.x * 0.44))
			_sprite = add_sprite(info.sprite, size, _body)
		"stalactite":
			_body = add_hazard(box(size * Vector2(0.45, 0.85)))
			_sprite = add_sprite(info.sprite, size, _body)
			_sensor = add_zone(box(Vector2(150.0, reach)), Vector2(0.0, size.y / 2.0 + reach / 2.0))
		"lava":
			if level() == null:
				add_sprite(info.sprite, size)
				return
			_body = add_hazard(box(Vector2(LAVA_WIDTH, 300.0)))
			for i in range(-6, 7):
				# Camadas intercaladas, com as de baixo na frente, preenchem o fundo.
				for layer in 3:
					var offset := Vector2(i * 320.0 + layer * 107.0, -86.0 + layer * 86.0)
					_sprite = add_sprite(info.sprite, Vector2(321.0, 128.0), _body, offset)
					_sprite.z_index = layer
			_body.z_index = 1
			_reset_lava()


func _on_new_ball() -> void:
	for bee in _bees:
		bee.queue_free()
	_bees.clear()
	if info.kind == "lava":
		_reset_lava()


## Começa logo abaixo da tela.
func _reset_lava() -> void:
	_body.position = Vector2(0.0, 500.0 + 160.0) - position


func _step(delta: float, ball: Ball) -> void:
	match info.kind:
		"beehive":
			_fly(delta, ball)
		"stalactite":
			_drip(delta, ball)
		"lava":
			if ball and not ball.immortal:
				var highest := 660.0 - reach
				_body.position.y = maxf(_body.position.y - speed * delta, highest - position.y)


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	if info.kind != "beehive":
		return
	ball.linear_velocity = reflect(velocity, (ball.global_position - global_position).normalized(), 0.6)
	squash(_sprite)
	if _bees:
		return
	use()
	_bee_time = 0.0
	for i in BEES:
		var bee := add_hazard(circle(16.0), Vector2.from_angle(i * TAU / BEES) * 40.0)
		add_sprite("bee", Vector2(46.0, 38.0), bee)
		# As abelhas saem do ninho antes de poderem ferroar.
		bee.monitoring = false
		_bees.append(bee)


func _fly(delta: float, ball: Ball) -> void:
	if _bees.is_empty():
		return
	_bee_time += delta
	for i in _bees.size():
		var bee := _bees[i]
		bee.monitoring = _bee_time > 0.6
		var target := global_position
		if ball and _bee_time < BEE_TIME:
			target = ball.global_position
		var wobble := Vector2.from_angle(_bee_time * 7.0 + i * 1.9) * 220.0
		var heading := bee.global_position.direction_to(target) * BEE_SPEED + wobble
		bee.global_position += heading * delta
		(bee.get_child(1) as Sprite2D).flip_h = heading.x > 0.0
	if _bee_time > BEE_TIME + 1.5:
		_on_new_ball()


func _drip(delta: float, ball: Ball) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_body.position = Vector2.ZERO
			(_body as Area2D).monitoring = true
			create_tween().tween_property(_body, "modulate:a", 1.0, 0.4)
		return
	if not _falling and touches(_sensor, ball):
		_falling = true
		_fall_speed = 0.0
		used.emit()
	if _falling:
		_fall_speed += 1900.0 * delta
		_body.position.y += _fall_speed * delta
		if _body.position.y >= reach:
			_falling = false
			_wait = 2.5
			_body.modulate.a = 0.0
			(_body as Area2D).monitoring = false
			Audio.play(HIT_SOUND, -8.0, 1.8)
