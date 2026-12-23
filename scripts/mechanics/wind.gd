extends Mechanic
## Empurra a bola enquanto ela passa: corrente de ar, brisa, cachoeira, hidrante e gêiser.
## A coluna sai da posição do objeto e vai até `range`. A brisa fica centrada nele.

## Parte da largura da cachoeira ocupada pela coluna de água. O resto é a espuma da base.
const FALL_BODY := 0.688
## Velocidade da água que desce, em pixels por segundo.
const FALL_PACE := 420.0

var _area: Area2D
var _flow: Node2D
var _streaks: CPUParticles2D
var _water: Sprite2D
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
	if info.kind == "waterfall":
		_flow.add_child(_make_fall(width))
	elif info.has("flow_sprite"):
		var tall: bool = info.kind != "breeze"
		var image := add_sprite(info.flow_sprite, Vector2(width, reach) if tall else Vector2(reach * 0.8, width * 0.6), _flow)
		image.modulate.a = info.flow_alpha
		if tall:
			image.position.x = reach / 2.0
			image.rotation = PI / 2.0
	if info.has("sprite"):
		add_sprite(info.sprite, size)


## O topo e a espuma mantêm a proporção, e a água do meio se repete até completar o alcance.
func _make_fall(width: float) -> CanvasGroup:
	# O grupo aplica a transparência uma vez só, mesmo onde as peças se sobrepõem.
	var fall := CanvasGroup.new()
	fall.self_modulate.a = info.flow_alpha
	fall.rotation = -PI / 2.0
	var top := _fall_piece("waterfall_top", width)
	var base := _fall_piece("waterfall_base", width)
	_water = Sprite2D.new()
	_water.texture = load(SPRITES % "waterfall_body")
	_water.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_water.scale = Vector2.ONE * width * FALL_BODY / _water.texture.get_width()
	# A água começa logo abaixo da borda do topo e termina atrás da espuma.
	var from := top.y * 0.3
	var to := reach - base.y * 0.45
	_water.region_enabled = true
	_water.region_rect.size = Vector2(_water.texture.get_width(), maxf(to - from, 0.0) / _water.scale.y)
	_water.position.y = (from + to) / 2.0
	fall.add_child(_water)
	add_sprite("waterfall_top", top, fall, Vector2(0.0, top.y / 2.0))
	add_sprite("waterfall_base", base, fall, Vector2(0.0, reach - base.y / 2.0))
	return fall


## Tamanho de uma peça da cachoeira na largura pedida, sem mudar a proporção.
func _fall_piece(file: String, width: float) -> Vector2:
	var drawing := MechanicFrames.drawing_size(file)
	return drawing * width / drawing.x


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
	if _water:
		_water.region_rect.position.y = -fposmod(time * FALL_PACE / _water.scale.y, _water.texture.get_height())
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
