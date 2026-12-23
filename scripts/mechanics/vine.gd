extends Mechanic
## Cipó: a bola agarra a ponta, balança e é solta do outro lado.

const GRAB_RADIUS := 62.0
const SWING_TIME := 0.75
const RELEASE_ANGLE := deg_to_rad(50.0)

var _pivot: Node2D
var _area: Area2D
var _held: Ball
var _held_time := 0.0
var _from := 0.0
var _side := 1.0


func _build() -> void:
	_pivot = Node2D.new()
	add_child(_pivot)
	add_sprite(info.sprite, Vector2(44.0, reach), _pivot, Vector2(0.0, reach / 2.0))
	_area = add_zone(circle(GRAB_RADIUS))
	_area.reparent(_pivot, false)
	_area.position = Vector2(0.0, reach)


func _on_new_ball() -> void:
	_held = null


func _step(delta: float, ball: Ball) -> void:
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_held = null
			return
		_held_time += delta
		var progress := minf(_held_time / SWING_TIME, 1.0)
		# O ângulo cresce para o lado em que a bola vinha. Rotação negativa leva a ponta para a direita.
		_pivot.rotation = lerpf(_from, -_side * RELEASE_ANGLE, ease(progress, 1.8))
		_held.global_position = _area.global_position
		if progress >= 1.0:
			var tangent := Vector2.RIGHT.rotated(_pivot.rotation) * _side
			var ball_free := _held
			_held = null
			_lock = 0.8
			ball_free.release(tangent * speed)
			Audio.play(THROW_SOUND, -4.0, 1.2)
		return
	_pivot.rotation = lerp_angle(_pivot.rotation, sin(time * 1.6) * 0.16, 0.05)
	if _lock <= 0.0 and touches(_area, ball):
		_held = ball
		_held_time = 0.0
		_from = _pivot.rotation
		_side = 1.0 if ball.linear_velocity.x >= 0.0 else -1.0
		ball.hold(self)
		use()
