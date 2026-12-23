extends Mechanic
## Obstáculos que se movem e rebatem a bola: toupeira, goleiro, barreira, elevador, carroça,
## moinho, girafa e a manada, que atropela.

const HOP_TIME := 0.7
const RUN_PAUSE := 0.7
## Onde as cordas do elevador continuam na imagem, em pixels a partir do centro dela.
const ROPE_JOINTS: Array[Vector2] = [Vector2(-187.0, -104.0), Vector2(187.0, -108.0)]

var _body: Node2D
var _sprite: Sprite2D
var _players: Array[Sprite2D] = []
var _herd: Array[Sprite2D] = []
var _going := false
var _wait := 0.0


func _build() -> void:
	match info.kind:
		"mole":
			_body = add_solid(box(size * Vector2(0.8, 0.95)), true)
			_sprite = add_sprite(info.sprite, size, _body)
			put_behind_terrain(_body)
			add_sprite("mole_hole", Vector2(170.0, 50.0), self, Vector2(0.0, size.y / 2.0 - 12.0))
		"barrier":
			_body = add_solid(box(size * Vector2(0.95, 0.96)), true)
			for i in 3:
				_sprite = add_sprite(info.sprite, Vector2(size.x / 3.0 + 14.0, size.y), _body, Vector2((i - 1) * size.x / 3.0, 0.0))
				_players.append(_sprite)
		"windmill":
			_body = add_solid(box(Vector2(size.x * 0.96, 34.0)), true)
			add_shape(_body as CollisionObject2D, box(Vector2(34.0, size.y * 0.96)))
			_sprite = add_sprite(info.sprite, size, _body)
		"giraffe":
			_body = add_solid(box(Vector2(270.0, 44.0)), true, Vector2(42.0, size.y / 2.0 - 188.0))
			_body.get_child(0).position.x = 125.0
			_sprite = add_sprite(info.sprite, Vector2(300.0, 78.0), _body, Vector2(130.0, 0.0))
			_sprite.flip_h = true
			_body.rotation = deg_to_rad(20.0)
			# O tronco fica na frente e esconde a base do pescoço.
			var torso := add_sprite("giraffe_body", Vector2(200.0, 210.0), self, Vector2(-20.0, size.y / 2.0 - 105.0))
			torso.flip_h = true
		"stampede":
			_body = add_hazard(box(Vector2(330.0, size.y * 0.75)), Vector2(0.0, size.y * 0.08))
			(_body as Hazard).body_entered.connect(func(_ball: Node2D) -> void: use())
			for i in 3:
				_sprite = add_sprite(info.sprite, Vector2(150.0, size.y), _body, Vector2((i - 1) * 120.0, -size.y * 0.08))
				_herd.append(_sprite)
		"elevator":
			# Só o piso é sólido. A grade fica atrás da bola.
			_body = add_solid(box(Vector2(size.x, 40.0)), true)
			_body.get_child(0).position.y = size.y / 2.0 - 24.0
			_sprite = add_sprite(info.sprite, size, _body)
			for joint in ROPE_JOINTS:
				hang(_sprite, "elevator_rope", joint)
		"cart":
			_body = add_solid(box(Vector2(size.x, size.y * 0.45)), true)
			_body.get_child(0).position.y = -size.y * 0.27
			_sprite = add_sprite(info.sprite, size, _body)
		_:
			_body = add_solid(box(size), true)
			_sprite = add_sprite(info.sprite, size, _body)


func _step(delta: float, _ball: Ball) -> void:
	match info.kind:
		"mole":
			# Fica fora do buraco metade do tempo, com subida e descida rápidas.
			var hidden := smoothstep(-0.25, 0.25, sin(time * TAU / 2.6))
			_body.position.y = hidden * (size.y + 20.0)
		"barrier":
			var beat := fmod(time, HOP_TIME * 2.0) / HOP_TIME
			_body.position.y = -sin(beat * PI) * reach if beat < 1.0 else 0.0
			# Agacha antes de pular e amortece na volta.
			var pose := 2 if beat < 0.92 else 3 if beat < 1.2 else 1 if beat > 1.8 else 0
			for player in _players:
				player.frame = pose
		"windmill":
			_body.rotation += deg_to_rad(speed) * delta
		"giraffe":
			_body.rotation = deg_to_rad(lerpf(20.0, -45.0, 0.5 - 0.5 * cos(time * TAU / 3.4)))
			# Come embaixo e sorri no alto, piscando de vez em quando.
			_sprite.frame = 1 if fmod(time, 2.3) < 0.15 else 2 if _body.rotation > 0.1 else 3 if _body.rotation < -0.55 else 0
		"stampede":
			# Corre até a ponta do percurso, descansa, vira e volta, sempre à vista.
			var run_time := reach / speed
			var lap := fmod(time, (run_time + RUN_PAUSE) * 2.0)
			var returning := lap >= run_time + RUN_PAUSE
			var beat := fmod(lap, run_time + RUN_PAUSE) - RUN_PAUSE
			var running := beat >= 0.0
			var side := -1.0 if returning else 1.0
			_body.position.x = side * (reach / 2.0 - maxf(beat, 0.0) * speed)
			_body.position.y = size.y * 0.08 - (absf(sin(time * 16.0)) * 10.0 if running else 0.0)
			for buffalo in _herd:
				buffalo.flip_h = returning
				if not running:
					# O quadro com mais patas no chão.
					buffalo.frame = 3
		"cart":
			_wait = maxf(_wait - delta, 0.0)
			var target := reach if _going else 0.0
			_body.position.x = move_toward(_body.position.x, target, speed * (1.0 if _going else 0.4) * delta)
			if _going and _body.position.x >= reach:
				_going = false
				_wait = 1.0
		_:
			_body.position = axis * sway() * reach / 2.0


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	match info.kind:
		"cart":
			if not _going and _body.position.x < 1.0:
				_going = true
				use()
			return
		"giraffe", "elevator":
			use(null)
			return
		"windmill":
			var arm := ball.global_position - global_position
			var surface := Vector2(-arm.y, arm.x) * deg_to_rad(speed)
			var normal := surface.normalized()
			if (velocity - surface).dot(normal) > 0.0:
				normal = -normal
			ball.linear_velocity = (reflect(velocity - surface, normal, 0.7) + surface).limit_length(MAX_BALL_SPEED)
		_:
			var normal := box_normal(_body, size, ball.global_position)
			ball.linear_velocity = reflect(velocity, normal, info.bounce)
	squash(_sprite, 0.15)
	use()
