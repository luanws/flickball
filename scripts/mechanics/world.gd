extends Mechanic
## Mecânicas que mudam a fase em volta: gongo, escudo, miragem, trave móvel, escuridão,
## gravidade baixa e planeta.

const STOP_TIME := 3.0
const PLANET_PULL := 1.1e8
const LOW_GRAVITY := 0.25
const DARK_SHADER := preload("res://assets/shaders/darkness.gdshader")

var _area: Area2D
var _sprite: Sprite2D
var _dark: Polygon2D
var _goal: Goal
var _goal_origin := Vector2.ZERO
var _near := false


func _build() -> void:
	match info.kind:
		"gong":
			_area = add_zone(circle(size.x * 0.36))
		"shield":
			# A face azul para a bola. Pelo outro lado ela passa.
			rotation = direction.angle()
			var body := add_solid(box(Vector2(size.y, 24.0)))
			body.rotation = PI / 2.0
			(body.get_child(0) as CollisionShape2D).one_way_collision = true
			(body.get_child(0) as CollisionShape2D).one_way_collision_margin = 24.0
		"mirage":
			_area = add_zone(box(Vector2(180.0, 230.0)))
			_sprite = Sprite2D.new()
			_sprite.texture = load("res://assets/sprites/goal.png")
			_sprite.scale = size / _sprite.texture.get_size()
			add_child(_sprite)
			return
		"goal_rail":
			if level():
				_goal = level().get_node("Goal")
				_goal_origin = _goal.position
			return
		"darkness":
			if level():
				_make_dark()
				return
		"gravity", "planet":
			_area = add_zone(circle(reach / 2.0))
			if info.kind == "planet":
				add_solid(circle(size.x * 0.48))
	_sprite = add_sprite(info.sprite, size)
	if info.kind == "shield":
		_sprite.flip_h = true


func _make_dark() -> void:
	_dark = Polygon2D.new()
	_dark.polygon = [Vector2(-9000, -2000), Vector2(9000, -2000), Vector2(9000, 2000), Vector2(-9000, 2000)]
	_dark.z_index = 3
	var paint := ShaderMaterial.new()
	paint.shader = DARK_SHADER
	paint.set_shader_parameter(&"radius", reach)
	_dark.material = paint
	_dark.top_level = true
	add_child(_dark)


func _draw() -> void:
	match info.kind:
		"gravity":
			draw_circle(Vector2.ZERO, reach / 2.0, Color(0.35, 0.85, 1.0, 0.16), true, -1.0, true)
			draw_arc(Vector2.ZERO, reach / 2.0, 0.0, TAU, 64, Color(0.5, 0.95, 1.0, 0.7), 5.0, true)
		"planet":
			for ring in 3:
				draw_arc(Vector2.ZERO, lerpf(size.x / 2.0, reach / 2.0, (ring + 1) / 3.0), 0.0, TAU, 64,
						Color(0.8, 0.6, 1.0, 0.45 - ring * 0.13), 4.0, true)
		"goal_rail":
			draw_line(-axis * reach / 2.0, axis * reach / 2.0, Color(0.1, 0.1, 0.15, 0.7), 12.0, true)
			for end: float in [-0.5, 0.5]:
				draw_circle(axis * reach * end, 13.0, Color(1.0, 0.85, 0.2), true, -1.0, true)


func _step(delta: float, ball: Ball) -> void:
	match info.kind:
		"gong":
			if _lock <= 0.0 and touches(_area, ball):
				_lock = STOP_TIME
				level().stop_obstacles(STOP_TIME)
				squash(_sprite, 0.2)
				use(HIT_SOUND, 0.4)
		"mirage":
			_sprite.skew = sin(time * 2.2) * 0.06
			var fading := touches(_area, ball)
			if fading and not _near:
				use(THROW_SOUND, 2.0)
			_near = _near or fading
			_sprite.modulate.a = move_toward(_sprite.modulate.a, 0.12 if _near else 0.92, delta * 3.0)
		"goal_rail":
			# Parte do lugar do gol na fase e sobe, ou vem na direção da bola.
			_goal.position = _goal_origin - axis * (sway() + 1.0) * reach / 2.0
		"darkness":
			# A luz segue a bola, mesmo antes do chute.
			if current_ball():
				_dark.material.set_shader_parameter(&"center", current_ball().global_position)
		"gravity":
			var inside := current_ball() != null and _area.overlaps_body(current_ball())
			if inside and not _near:
				use(null)
			if inside != _near and current_ball():
				# O sinal é de quem inverteu a gravidade.
				current_ball().gravity_scale = signf(current_ball().gravity_scale) * (LOW_GRAVITY if inside else 1.0)
			_near = inside
		"planet":
			var pulling := touches(_area, ball)
			if pulling:
				var pull := global_position - ball.global_position
				ball.apply_central_force(pull.normalized() * minf(PLANET_PULL / pull.length_squared(), 4000.0) * ball.mass)
				if not _near:
					use(THROW_SOUND, 0.5)
			_near = pulling


func _on_new_ball() -> void:
	_near = false


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	# Rolando presa ao planeta, a bola perde e refaz o contato sem parar. Só batida de verdade conta.
	if (ball.linear_velocity - velocity).length() > Ball.MIN_IMPACT:
		use()
