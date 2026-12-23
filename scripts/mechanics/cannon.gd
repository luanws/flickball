extends Mechanic
## Canhão: a bola entra, o cano balança de um lado para o outro e o toque na tela dispara.

const BARREL_SIZE := Vector2(192.0, 100.0)
## Do eixo do cano até a boca dele.
const MUZZLE := 122.0
const PIVOT := Vector2(0.0, -30.0)
## Quanto o cano gira para cada lado do ângulo escolhido.
const SWING := deg_to_rad(55.0)
const SWING_TIME := 4.0
const AIM_PREVIEW := preload("res://scripts/objects/aim_preview.gd")
const HINT := "Toque para disparar"

var _area: Area2D
var _barrel: Node2D
var _sprite: Sprite2D
var _hint: Label
var _preview: Node2D
var _held: Ball
var _held_time := 0.0
var _entry := Vector2.ZERO


func _build() -> void:
	_area = add_zone(circle(58.0), PIVOT)
	_barrel = Node2D.new()
	_barrel.position = PIVOT
	add_child(_barrel)
	_sprite = add_sprite(info.sprite, BARREL_SIZE, _barrel, Vector2(30.0, 0.0))
	add_sprite("cannon_base", Vector2(160.0, 100.0), self, Vector2(15.0, size.y / 2.0 - 50.0))
	_hint = add_hint(HINT)
	# Acima do cano mesmo quando ele aponta para cima.
	_hint.position.y -= 80.0
	_preview = AIM_PREVIEW.new()
	_preview.top_level = true
	_preview.z_index = 1
	add_child(_preview)
	_turn()


func _on_new_ball() -> void:
	_forget()


func _step(delta: float, ball: Ball) -> void:
	_turn()
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_forget()
			return
		_held_time += delta
		_held.global_position = _entry.lerp(_barrel.global_position, minf(_held_time / 0.1, 1.0))
		_held.visible = _held_time < 0.1
		_preview.show_path(_muzzle(), _aim() * speed, _held.gravity_scale)
		return
	if _lock <= 0.0 and touches(_area, ball):
		_held = ball
		_held_time = 0.0
		_entry = ball.global_position
		ball.hold(self)
		_hint.show()
		squash(_sprite, 0.12)
		use(HIT_SOUND, 0.6)


func _turn() -> void:
	_barrel.rotation = direction.angle() + sin(time * TAU / SWING_TIME) * SWING


func _aim() -> Vector2:
	return Vector2.from_angle(_barrel.global_rotation)


func _muzzle() -> Vector2:
	return _barrel.global_position + _aim() * MUZZLE


func _forget() -> void:
	_held = null
	_hint.hide()
	_preview.clear()


func tapped() -> bool:
	if _held == null:
		return false
	var ball := _held
	_forget()
	_lock = 0.7
	ball.show()
	ball.global_position = _muzzle()
	ball.release(_aim() * speed)
	squash(_sprite, 0.2)
	if level():
		level().shake(6.0)
	Audio.play(THROW_SOUND, 0.0, 0.6)
	return true
