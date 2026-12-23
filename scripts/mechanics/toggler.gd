extends Mechanic
## Obstáculos que aparecem e somem em ciclos: guarda-sol, fantasma, semáforo, castor e a
## plataforma dos vaga-lumes, que está sempre lá e só às vezes é vista.

const BEAVER_BLOCK := 76.0
const LAMPS := {true: Color(0.3, 1.0, 0.35), false: Color(1.0, 0.2, 0.15)}

var _body: StaticBody2D
var _sprite: Sprite2D
var _closed_sprite: Sprite2D
var _blocks: Array[Node2D] = []
var _flies: Array[Node2D] = []
var _solid := true
var _guard: Area2D


func _build() -> void:
	match info.kind:
		"parasol":
			var dome := ConvexPolygonShape2D.new()
			var half := size.x / 2.0
			var top := -size.y / 2.0
			dome.points = [Vector2(-half, top + 90.0), Vector2(-half * 0.6, top + 28.0), Vector2(0.0, top + 6.0),
					Vector2(half * 0.6, top + 28.0), Vector2(half, top + 90.0)]
			_body = add_solid(dome)
			_guard = add_zone(dome)
			_sprite = add_sprite(info.sprite, size)
			_closed_sprite = add_sprite("parasol_closed", Vector2(46.0, size.y))
			_closed_sprite.visible = false
		"traffic":
			_body = add_solid(box(size))
			_guard = add_zone(box(size))
			_sprite = add_sprite(info.sprite, size)
			_closed_sprite = add_sprite("traffic_light", Vector2(64.0, 150.0), self, Vector2(0.0, -size.y / 2.0 - 70.0))
		"beaver":
			for i in 3:
				var body := add_solid(box(Vector2.ONE * BEAVER_BLOCK), false, Vector2(50.0, size.y / 2.0 - BEAVER_BLOCK * (i + 0.5)))
				add_sprite("wood_block", Vector2.ONE * BEAVER_BLOCK, body)
				_blocks.append(body)
			_sprite = add_sprite(info.sprite, Vector2(90.0, 110.0), self, Vector2(-45.0, size.y / 2.0 - 55.0))
			_guard = add_zone(box(Vector2(BEAVER_BLOCK, BEAVER_BLOCK * 3.0)), Vector2(50.0, size.y / 2.0 - BEAVER_BLOCK * 1.5))
		"fireflies":
			_body = add_solid(box(size))
			_sprite = add_sprite(info.sprite, size)
			for i in 4:
				_flies.append(add_sprite("firefly", Vector2.ONE * 34.0))
		_:
			_body = add_solid(box(size * 0.92))
			_guard = add_zone(box(size * 0.92))
			_sprite = add_sprite(info.sprite, size)


func _draw() -> void:
	if info.kind == "traffic" and _closed_sprite:
		var lamp := Vector2(0.0, -34.0 if _solid else 18.0)
		draw_circle(_closed_sprite.position + lamp, 15.0, LAMPS[not _solid], true, -1.0, true)


func _step(_delta: float, ball: Ball) -> void:
	match info.kind:
		"beaver":
			_build_wall(ball)
			return
		"fireflies":
			# Um clarão curto a cada ciclo e um rastro quase apagado no resto do tempo.
			var glow := smoothstep(0.35, 0.8, sin(time * TAU / 2.4))
			_sprite.modulate.a = lerpf(0.04, 1.0, glow)
			for i in _flies.size():
				var turn := time * 1.7 + i * TAU / _flies.size()
				_flies[i].position = Vector2(cos(turn) * size.x * 0.55, sin(turn * 2.0) * 45.0)
			return
	var wanted: bool = fmod(time, info.on + info.off) < info.on
	if wanted == _solid:
		return
	# Nunca se fecha em cima da bola.
	if wanted and ball and _guard.overlaps_body(ball):
		return
	_solid = wanted
	set_solid(_body, wanted)
	queue_redraw()
	if info.kind == "parasol":
		_sprite.visible = wanted
		_closed_sprite.visible = not wanted
		squash(_sprite)
		return
	var tween := create_tween()
	match info.kind:
		"traffic":
			tween.tween_property(_sprite, "scale:y", (size.y if wanted else 24.0) / _sprite.texture.get_height(), 0.15)
			tween.parallel().tween_property(_sprite, "position:y", 0.0 if wanted else -size.y / 2.0 + 12.0, 0.15)
		_:
			tween.tween_property(_sprite, "modulate:a", 1.0 if wanted else 0.15, 0.2)


## Um bloco por vez até três, uma pausa e tudo vem abaixo.
func _build_wall(ball: Ball) -> void:
	var beat := fmod(time, 5.0)
	_sprite.rotation = sin(time * 16.0) * 0.06 if beat < 2.4 else 0.0
	for i in _blocks.size():
		var standing := beat > 0.6 * (i + 1) and beat < 4.0
		if standing == _blocks[i].visible or (standing and ball and _guard.overlaps_body(ball)):
			continue
		_blocks[i].visible = standing
		set_solid(_blocks[i], standing)


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	if info.kind == "parasol":
		# A lona empurra sempre para cima e para fora.
		var normal := (ball.global_position - global_position - Vector2(0.0, size.y * 0.3)).normalized()
		ball.linear_velocity = reflect(velocity, normal, 0.75)
	elif info.kind == "ghost":
		ball.linear_velocity = reflect(velocity, box_normal(_body, size * 0.92, ball.global_position), 0.6)
	use()
