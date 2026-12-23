extends Mechanic
## Liana: a bola agarra a argola e balança sem parar. O toque na tela solta no embalo do momento.

const HINT := "Toque para soltar"
const GRAB_RADIUS := 66.0
const SWING_ANGLE := deg_to_rad(62.0)
## Tempo de ida e volta de uma liana com 350 pixels. As mais longas balançam mais devagar.
const SWING_TIME := 2.4
const BOOST := 1.15

var _pivot: Node2D
var _area: Area2D
var _hint: Label
var _held: Ball
var _held_time := 0.0
var _entry := Vector2.ZERO
var _side := 1.0


func _build() -> void:
	_pivot = Node2D.new()
	add_child(_pivot)
	add_sprite(info.sprite, Vector2(56.0, reach + 32.0), _pivot, Vector2(0.0, reach / 2.0 + 16.0))
	_area = add_zone(circle(GRAB_RADIUS))
	_area.reparent(_pivot, false)
	_area.position = Vector2(0.0, reach)
	_hint = add_hint(HINT)
	_hint.position.y = reach + 90.0


func _on_new_ball() -> void:
	_held = null
	_hint.hide()


func _step(delta: float, ball: Ball) -> void:
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_held = null
			_hint.hide()
			return
		_held_time += delta
		_pivot.rotation = _angle(_held_time)
		if not fits(_area.global_position):
			_let_go(Vector2.ZERO)
			return
		_held.global_position = _entry.lerp(_area.global_position, minf(_held_time / 0.1, 1.0))
		return
	_pivot.rotation = lerp_angle(_pivot.rotation, sin(time * 1.6) * 0.12, 0.05)
	if _lock <= 0.0 and touches(_area, ball):
		_held = ball
		_held_time = 0.0
		_entry = ball.global_position
		_side = 1.0 if ball.linear_velocity.x >= 0.0 else -1.0
		ball.hold(self)
		_hint.show()
		use()


func _pace() -> float:
	return TAU / (SWING_TIME * sqrt(reach / 350.0))


## Começa para o lado em que a bola vinha. Rotação negativa leva a ponta para a direita.
func _angle(at: float) -> float:
	return -_side * SWING_ANGLE * sin(at * _pace())


## Velocidade da ponta neste instante do balanço.
func _tip_velocity() -> Vector2:
	var turn := -_side * SWING_ANGLE * _pace() * cos(_held_time * _pace())
	return Vector2.LEFT.rotated(_pivot.rotation) * turn * reach * BOOST


func tapped() -> void:
	if _held:
		_let_go(_tip_velocity())


func _let_go(velocity: Vector2) -> void:
	var ball := _held
	_held = null
	_lock = 0.8
	_hint.hide()
	ball.release(velocity)
	Audio.play(THROW_SOUND, -4.0, 1.2)
