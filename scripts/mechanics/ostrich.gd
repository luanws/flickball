extends Mechanic
## Avestruz: a bola cai nas costas dela e corre junto. Cada toque na tela faz pular.
## No fim do percurso, ou ao bater em uma parede, ela joga a bola.

const HINT := "Toque para pular"
## Centro da bola em cima das costas.
const SEAT := Vector2(-14.0, -82.0)
const JUMP_SPEED := 1050.0
const GRAVITY := 2600.0
const RUN_FPS := 14.0
const THROW := Vector2(1.3, -650.0)

var _area: Area2D
var _sprite: Sprite2D
var _hint: Label
var _held: Ball
var _held_time := 0.0
var _entry := Vector2.ZERO
## Deslocamento desde o ponto de partida.
var _run := Vector2.ZERO
var _fall := 0.0
var _grounded := true
var _spent := false


func _build() -> void:
	_area = add_zone(box(Vector2(size.x * 0.75, size.y * 0.8)), Vector2(0.0, -10.0))
	_sprite = add_sprite(info.sprite, size)
	_sprite.frame = 1
	_hint = add_hint(HINT)


func _on_new_ball() -> void:
	_held = null
	_spent = false
	_run = Vector2.ZERO
	_fall = 0.0
	_grounded = true
	_hint.hide()
	_place()


func _step(delta: float, ball: Ball) -> void:
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_held = null
			_hint.hide()
			return
		_held_time += delta
		_move(delta)
		return
	if _spent and not _grounded:
		_drop(delta)
		_place()
	_sprite.frame = 1
	if not _spent and touches(_area, ball):
		_spent = true
		_held = ball
		_held_time = 0.0
		_entry = ball.global_position
		ball.hold(self)
		_hint.show()
		use(HIT_SOUND, 0.8)


func _move(delta: float) -> void:
	_drop(delta)
	var feet := global_position + _run + Vector2(0.0, size.y / 2.0)
	var wall := _ray(feet + Vector2(0.0, -35.0), feet + Vector2(65.0, -35.0))
	var blocked := not wall.is_empty() and absf(wall.normal.x) > 0.9
	if not blocked:
		_run.x += speed * delta
	_place()
	var seat := to_global(_run + SEAT)
	if blocked or not fits(seat):
		_throw(Vector2(-150.0, -350.0))
	elif _run.x >= reach:
		_throw(Vector2(speed * THROW.x, THROW.y))
	else:
		_held.global_position = _entry.lerp(seat, minf(_held_time / 0.12, 1.0))
		_sprite.frame = int(time * RUN_FPS) % _sprite.hframes if _grounded else 0
		_hint.position = _run + Vector2(-_hint.size.x / 2.0, -size.y / 2.0 - 160.0)


## Cai até encontrar chão embaixo dos pés, que pode ser mais alto ou mais baixo do que o de partida.
func _drop(delta: float) -> void:
	_fall += GRAVITY * delta
	var feet := global_position + _run + Vector2(0.0, size.y / 2.0)
	var step := _fall * delta
	var ground := _ray(feet + Vector2(0.0, -40.0), feet + Vector2(0.0, maxf(step, 0.0) + 4.0)) if _fall >= 0.0 else {}
	_grounded = not ground.is_empty()
	if _grounded:
		_fall = 0.0
		_run.y += ground.position.y - feet.y
	else:
		_run.y += step


func _ray(from: Vector2, to: Vector2) -> Dictionary:
	return get_world_2d().direct_space_state.intersect_ray(PhysicsRayQueryParameters2D.create(from, to, WORLD_LAYER))


func _place() -> void:
	_sprite.position = _run


func tapped() -> void:
	if _held and _grounded:
		_fall = -JUMP_SPEED
		_grounded = false
		_hint.hide()
		Audio.play(THROW_SOUND, -6.0, 1.5)


func _throw(velocity: Vector2) -> void:
	var ball := _held
	_held = null
	_hint.hide()
	ball.release(velocity)
	Audio.play(THROW_SOUND, -2.0, 1.0)
