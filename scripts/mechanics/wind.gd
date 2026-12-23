extends Mechanic
## Empurra a bola enquanto ela passa: corrente de ar, brisa, cachoeira, hidrante e gêiser.
## A coluna sai da posição do objeto e vai até `range`. A brisa fica centrada nele.

var _area: Area2D
var _flow: Node2D
var _streaks: CPUParticles2D
var _was_inside := false


func _build() -> void:
	var width: float = info.width
	var pushing := direction
	_flow = Node2D.new()
	add_child(_flow)
	if info.kind == "breeze":
		_area = add_zone(box(Vector2(reach, width)))
		pushing = Vector2.RIGHT
		_flow.add_child(_make_streaks(Vector2(reach, width), true))
	else:
		_area = add_zone(box(Vector2(reach, width)), direction * reach / 2.0)
		_area.rotation = direction.angle()
		_flow.rotation = direction.angle()
		_flow.add_child(_make_streaks(Vector2(reach, width), false))
	if info.has("flow_sprite"):
		var tall: bool = info.kind != "breeze"
		var image := add_sprite(info.flow_sprite, Vector2(width, reach) if tall else Vector2(reach * 0.8, width * 0.6), _flow)
		image.modulate.a = info.flow_alpha
		if tall:
			image.position.x = reach / 2.0
			image.rotation = PI / 2.0 if not info.get("falls", false) else -PI / 2.0
	if info.has("sprite"):
		add_sprite(info.sprite, size)


func _make_streaks(area: Vector2, centered: bool) -> CPUParticles2D:
	_streaks = CPUParticles2D.new()
	_streaks.amount = 26
	_streaks.lifetime = 0.7
	_streaks.preprocess = 0.7
	_streaks.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_streaks.emission_rect_extents = Vector2(area.x * (0.4 if centered else 0.1), area.y * 0.42)
	_streaks.position.x = 0.0 if centered else area.x * 0.1
	_streaks.direction = Vector2.RIGHT
	_streaks.spread = 3.0
	_streaks.gravity = Vector2.ZERO
	var pace := area.x * (0.5 if centered else 0.85) / _streaks.lifetime
	_streaks.initial_velocity_min = pace * 0.8
	_streaks.initial_velocity_max = pace * 1.1
	_streaks.scale_amount_min = 5.0
	_streaks.scale_amount_max = 11.0
	_streaks.color = info.color
	return _streaks


## Os intermitentes ligam e desligam em ciclos. Os outros sopram sempre.
func is_blowing() -> bool:
	return not info.has("on") or fmod(time, info.on + info.off) >= info.off


func _step(delta: float, ball: Ball) -> void:
	var push := direction
	if info.kind == "breeze":
		push = Vector2.RIGHT if fmod(time, 2.0 * info.turn) < info.turn else Vector2.LEFT
		_flow.scale.x = push.x
	var blowing := is_blowing()
	_streaks.emitting = blowing
	var inside := blowing and touches(_area, ball)
	if inside:
		if info.kind == "geyser":
			# O jato leva a bola na velocidade dele, sem importar como ela chegou.
			var along := ball.linear_velocity.dot(push)
			if along < speed:
				ball.linear_velocity += push * minf(speed - along, info.force * delta)
		else:
			ball.apply_central_force(push * info.force * ball.mass)
		if not _was_inside:
			use(THROW_SOUND, 1.6)
	_was_inside = inside
