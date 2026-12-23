extends Mechanic
## Tapete voador: leva a bola para onde o dedo apontar, até acabar a magia. `range` é quanto ele voa.

const HINT := "Guie com o dedo"
## Centro da bola em cima do tapete.
const SEAT := Vector2(0.0, -60.0)
## Quanto do percurso ele gasta por segundo, mesmo parado.
const IDLE_COST := 40.0

var _area: Area2D
var _sprite: Sprite2D
var _hint: Label
var _held: Ball
var _held_time := 0.0
var _velocity := Vector2.ZERO
var _left := 0.0
var _spent := false


func _build() -> void:
	_area = add_zone(box(Vector2(size.x * 0.9, 90.0)), Vector2(0.0, -20.0))
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)
	_left = reach


func _draw() -> void:
	if _held == null:
		return
	var bar := Rect2(_sprite.position + Vector2(-70.0, size.y / 2.0 + 12.0), Vector2(140.0, 12.0))
	draw_rect(bar.grow(4.0), Color(0.05, 0.05, 0.07))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _left / maxf(reach, 1.0), bar.size.y)), Color(0.8, 0.4, 1.0))


func _on_new_ball() -> void:
	_held = null
	_spent = false
	_left = reach
	_velocity = Vector2.ZERO
	_hint.hide()
	_sprite.position = Vector2.ZERO
	_sprite.modulate.a = 1.0
	queue_redraw()


func _step(delta: float, ball: Ball) -> void:
	_sprite.skew = sin(time * 4.0) * 0.08
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_held = null
			_hint.hide()
			queue_redraw()
			return
		_held_time += delta
		_fly(delta)
		queue_redraw()
	elif not _spent and touches(_area, ball):
		_spent = true
		_held = ball
		_held_time = 0.0
		pressing = false
		ball.hold(self)
		_hint.show()
		use(HIT_SOUND, 0.8)
	elif not _spent:
		_sprite.position.y = sin(time * 2.0) * 8.0


func _fly(delta: float) -> void:
	var here := _held.global_position
	var goal_velocity := Vector2.ZERO
	if pressing:
		# Perto do dedo ele freia, para não passar do ponto.
		goal_velocity = ((pointer - here) * 6.0).limit_length(speed)
	_velocity = _velocity.lerp(goal_velocity, 1.0 - exp(-7.0 * delta))
	# Encostado em uma parede, ele ainda desliza ao longo dela.
	for step: Vector2 in [_velocity * delta, Vector2(_velocity.x * delta, 0.0), Vector2(0.0, _velocity.y * delta)]:
		if fits(here + step):
			_held.global_position = here + step
			_left -= step.length()
			break
	_left -= IDLE_COST * delta
	_sprite.position = _sprite.position.lerp(to_local(_held.global_position - SEAT), minf(_held_time / 0.15, 1.0))
	_hint.position = _sprite.position + Vector2(-_hint.size.x / 2.0, -220.0)
	if _left <= 0.0:
		_left = 0.0
		var ball := _held
		_held = null
		_hint.hide()
		ball.release(_velocity)
		Audio.play(THROW_SOUND, -4.0, 0.9)
		create_tween().tween_property(_sprite, "modulate:a", 0.0, 0.4)


func _pressed() -> void:
	if _held:
		_hint.hide()
