extends Mechanic
## Leva a bola de um lugar a outro: caranguejo e carrinho de mina.
## O caranguejo anda sozinho em torno da posição. O carrinho espera a bola no começo do trilho.

const RAIL_COLOR := Color(0.25, 0.2, 0.2)

var _car: Node2D
var _area: Area2D
var _sprite: Sprite2D
var _held: Ball
var _offset := 0.0
var _heading := 1.0


func _build() -> void:
	_car = Node2D.new()
	add_child(_car)
	_sprite = add_sprite(info.sprite, size, _car)
	_area = add_zone(box(Vector2(size.x * 0.7, 50.0)))
	_area.reparent(_car, false)
	_area.position = Vector2(0.0, -size.y / 2.0)


func _draw() -> void:
	if info.kind != "mine_cart":
		return
	var y := size.y / 2.0
	for x in range(0, int(reach) + 1, 40):
		draw_line(Vector2(x, y - 4.0), Vector2(x, y + 8.0), Color(0.42, 0.26, 0.15), 12.0)
	draw_line(Vector2(-size.x / 2.0, y - 4.0), Vector2(reach + size.x / 2.0, y - 4.0), RAIL_COLOR, 8.0)


func _on_new_ball() -> void:
	_held = null


func _step(delta: float, ball: Ball) -> void:
	if _held and (not is_instance_valid(_held) or _held.holder != self):
		_held = null
	var limit := reach
	if info.kind == "crab":
		limit = reach / 2.0
		_offset += _heading * speed * delta
		_sprite.rotation = sin(time * 18.0) * 0.05
	else:
		# Vazio, o carrinho volta sozinho para esperar outra bola.
		_offset = move_toward(_offset, reach if _held else 0.0, speed * (1.0 if _held else 0.5) * delta)
	var arrived := false
	if info.kind == "crab" and absf(_offset) >= limit:
		_offset = signf(_offset) * limit
		arrived = true
	elif info.kind == "mine_cart":
		arrived = _held != null and _offset >= limit
	_car.position.x = _offset
	if _held:
		_held.global_position = _area.global_position + Vector2.UP * 24.0
		if arrived:
			var toss: Vector2 = direction * info.toss
			# O caranguejo joga para o lado em que andava.
			if info.kind == "crab":
				toss.x = absf(toss.x) * _heading
			var ball_free := _held
			_held = null
			_lock = 0.6
			ball_free.release(toss)
			Audio.play(THROW_SOUND, -4.0, 1.1)
	elif _lock <= 0.0 and touches(_area, ball) and (info.kind == "crab" or _offset < 1.0):
		_held = ball
		ball.hold(self)
		use()
	if arrived and info.kind == "crab":
		_heading = -signf(_offset)
