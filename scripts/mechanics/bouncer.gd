extends Mechanic
## Rebate a bola: cogumelo, pedra do eco, cristal, varal e morcegos.

var _body: Node2D
var _area: Area2D
var _sprite: Sprite2D
var _echo_ready := true


func _build() -> void:
	match info.kind:
		"mushroom":
			_body = add_solid(box(Vector2(size.x * 0.92, size.y * 0.8)), false, Vector2(0.0, size.y * 0.08))
			_sprite = add_sprite(info.sprite, size)
			rotation = Vector2.UP.angle_to(direction)
		"crystal":
			rotation = -direction.angle()
			_body = add_solid(box(size))
			_sprite = add_sprite(info.sprite, size)
		"echo":
			_body = add_solid(box(size))
			_sprite = add_sprite(info.sprite, size)
		"line":
			rotation = Vector2.UP.angle_to(direction)
			_area = add_zone(box(Vector2(size.x * 0.9, 26.0)), Vector2(0.0, -size.y * 0.3))
			_sprite = add_sprite(info.sprite, size)
		"bats":
			_area = add_zone(circle(60.0))
			for offset: Vector2 in [Vector2(-45, 10), Vector2(40, -25), Vector2(10, 40)]:
				_sprite = add_sprite(info.sprite, Vector2(100, 60), _area, offset)


func _step(_delta: float, ball: Ball) -> void:
	if info.kind == "bats":
		_area.position = axis * sway() * reach / 2.0
		for bat: Node in _area.get_children():
			if bat is Sprite2D:
				bat.offset.y = sin(time * 14.0 + bat.position.x) * 40.0
	if _area == null or _lock > 0.0 or not touches(_area, ball):
		return
	if info.kind == "line":
		var normal := direction if ball.linear_velocity.dot(direction) < 0.0 else -direction
		ball.linear_velocity = reflect(ball.linear_velocity, normal, 1.1)
		squash(_sprite, -0.35)
	else:
		# Os morcegos sempre desviam a bola para cima.
		var turn := -0.75 if ball.linear_velocity.x >= 0.0 else 0.75
		ball.linear_velocity = ball.linear_velocity.rotated(turn)
	_lock = 0.35
	use()


func _on_new_ball() -> void:
	_echo_ready = true
	if info.kind == "echo":
		_sprite.modulate = Color.WHITE


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	match info.kind:
		"mushroom":
			var normal := box_normal(_body, Vector2(size.x * 0.92, size.y * 0.8), ball.global_position)
			if normal.dot(direction) < 0.7:
				return
			var along := velocity - direction * velocity.dot(direction)
			ball.linear_velocity = (along * 0.8 + direction * speed).limit_length(MAX_BALL_SPEED)
			squash(_sprite)
		"echo":
			if not _echo_ready:
				return
			_echo_ready = false
			_sprite.modulate = Color(0.6, 0.6, 0.65)
			ball.linear_velocity = reflect(velocity, box_normal(_body, size, ball.global_position), 1.5)
			squash(_sprite, 0.12)
		"crystal":
			ball.linear_velocity = reflect(velocity, box_normal(_body, size, ball.global_position), 1.0)
			squash(_sprite, 0.08)
	use(HIT_SOUND, 1.4)
