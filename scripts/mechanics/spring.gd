extends Mechanic
## Mola: o jogador a arrasta pelo trilho antes do chute. Ela começa em uma ponta e lança a bola que cai em cima.

const HINT := "Arraste a mola"
const RAIL_COLOR := Color(0.1, 0.1, 0.15, 0.6)
const HANDLE_COLOR := Color(1.0, 0.85, 0.2)
## Folga em volta da mola para pegá-la com o dedo.
const GRAB_MARGIN := 30.0

var _body: Node2D
var _sprite: Sprite2D
var _hint: Label
var _dragging := false
## Distância entre o ponteiro e a mola na hora em que ela foi pega.
var _grab_offset := Vector2.ZERO


func _build() -> void:
	_body = add_solid(box(size * Vector2(0.96, 0.9)), false)
	_body.rotation = Vector2.UP.angle_to(direction)
	_sprite = add_sprite(info.sprite, size, _body)
	_hint = add_hint(HINT)
	_hint.visible = level() != null


func _draw() -> void:
	draw_line(Vector2.ZERO, axis * reach, RAIL_COLOR, 12.0, true)
	for end: float in [0.0, 1.0]:
		draw_circle(axis * reach * end, 13.0, HANDLE_COLOR, true, -1.0, true)


func _step(_delta: float, ball: Ball) -> void:
	if ball:
		_dragging = false
		_hint.hide()


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	var ball := current_ball()
	if ball == null or ball.kicked or ball.is_aiming():
		return
	var point := _to_world(button.position)
	var local := (point - _body.global_position).rotated(-_body.global_rotation).abs()
	if local.x <= size.x / 2.0 + GRAB_MARGIN and local.y <= size.y / 2.0 + GRAB_MARGIN:
		_dragging = true
		_grab_offset = _body.global_position - point
		get_viewport().set_input_as_handled()


# O soltar precisa valer em qualquer lugar da tela, inclusive sobre a interface.
func _input(event: InputEvent) -> void:
	if not _dragging or not event is InputEventMouse:
		return
	_move_to(_to_world((event as InputEventMouse).position) + _grab_offset)
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		_dragging = false


func _move_to(point: Vector2) -> void:
	var along := clampf((point - global_position).dot(axis), 0.0, reach)
	var ball := current_ball()
	# Não empurra a bola parada.
	if ball and ball.global_position.distance_to(global_position + axis * along) < Ball.RADIUS + size.x / 2.0:
		return
	_body.position = axis * along
	_hint.hide()


func _to_world(screen_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_position


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	if box_normal(_body, size * Vector2(0.96, 0.9), ball.global_position).dot(direction) < 0.7:
		return
	var along := velocity - direction * velocity.dot(direction)
	ball.linear_velocity = (along * 0.8 + direction * speed).limit_length(MAX_BALL_SPEED)
	squash(_sprite)
	use(HIT_SOUND, 1.2)
