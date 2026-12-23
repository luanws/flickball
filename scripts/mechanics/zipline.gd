extends Mechanic
## Tirolesa: a bola engancha ao tocar no cabo e desliza por ele. O toque solta antes do fim.

const HINT := "Toque para soltar"
const PULLEY_SIZE := Vector2(72.0, 96.0)
const GRAB_DISTANCE := 66.0
## Do cabo até o centro da bola pendurada.
const HANG := 104.0
const MIN_PACE := 200.0
const ACCELERATION := 900.0
const FLOOR := 300.0
const DARK := Color(0.05, 0.05, 0.07)

var _pulley: Sprite2D
var _hint: Label
var _held: Ball
var _held_time := 0.0
var _entry := Vector2.ZERO
var _along := 0.0
var _pace := 0.0


func _build() -> void:
	for end: Vector2 in [Vector2.ZERO, direction * reach]:
		# Os postes descem até o chão, por trás do terreno.
		for layer: Array in [[38.0, DARK], [26.0, Color(0.56, 0.36, 0.19)], [8.0, Color(0.7, 0.48, 0.28)]]:
			var post := Line2D.new()
			post.points = [end, Vector2(end.x, maxf(FLOOR - position.y, end.y + 60.0))]
			post.width = layer[0]
			post.default_color = layer[1]
			put_behind_terrain(post)
			add_child(post)
	_pulley = add_sprite(info.sprite, PULLEY_SIZE, self, Vector2(0.0, 22.0))
	_hint = add_hint(HINT)


func _draw() -> void:
	draw_line(Vector2.ZERO, direction * reach, DARK, 15.0, true)
	draw_line(Vector2.ZERO, direction * reach, Color(0.78, 0.8, 0.85), 6.0, true)
	for end: Vector2 in [Vector2.ZERO, direction * reach]:
		draw_circle(end, 20.0, DARK, true, -1.0, true)
		draw_circle(end, 14.0, Color(0.95, 0.7, 0.17), true, -1.0, true)


func _on_new_ball() -> void:
	_forget()


func _step(delta: float, ball: Ball) -> void:
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_forget()
			return
		_held_time += delta
		_pace = minf(_pace + ACCELERATION * delta, speed)
		_along += _pace * delta
		var target := _hang_point()
		if not fits(target):
			# Bateu em uma parede.
			_let_go(-direction * 150.0)
		elif _along >= reach:
			_let_go(direction * _pace)
		else:
			_held.global_position = _entry.lerp(target, minf(_held_time / 0.12, 1.0))
	elif _lock <= 0.0 and ball and ball.holder == null:
		var cable := direction * reach
		var local := to_local(ball.global_position)
		var nearest := Geometry2D.get_closest_point_to_segment(local, Vector2.ZERO, cable)
		var along := nearest.dot(direction)
		if local.distance_to(nearest) <= GRAB_DISTANCE and along < reach - 60.0:
			_held = ball
			_held_time = 0.0
			_entry = ball.global_position
			_along = along
			_pace = clampf(ball.linear_velocity.dot(direction), MIN_PACE, speed)
			ball.hold(self)
			_hint.show()
			use(HIT_SOUND, 1.5)
	var rest := direction * _along if _held else Vector2.ZERO
	_pulley.position = _pulley.position.lerp(rest + Vector2(0.0, 22.0), 1.0 if _held else 0.06)
	_hint.position = _pulley.position + Vector2(-_hint.size.x / 2.0, -120.0)


func _hang_point() -> Vector2:
	return to_global(direction * _along + Vector2(0.0, HANG))


func _let_go(velocity: Vector2) -> void:
	var ball := _held
	_forget()
	_lock = 0.6
	ball.release(velocity)
	Audio.play(THROW_SOUND, -4.0, 1.2)


func _forget() -> void:
	_held = null
	_hint.hide()


func tapped() -> void:
	if _held:
		_let_go(direction * _pace)
