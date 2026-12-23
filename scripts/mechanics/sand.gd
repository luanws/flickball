extends Mechanic
## Balde de areia: antes do chute, o jogador desenha com o dedo uma rampa por onde a bola passa.
## `range` é o comprimento que a areia do balde alcança.

const HINT := "Desenhe uma rampa"
const THICKNESS := 34.0
## Distância mínima entre dois pontos do desenho.
const POINT_GAP := 18.0
## Espaço livre em volta da bola e do gol.
const BALL_GAP := Ball.RADIUS + THICKNESS / 2.0 + 6.0
const GOAL_GAP := 150.0
const LAYERS := [
	[THICKNESS + 10.0, Color(0.28, 0.17, 0.08)],
	[THICKNESS, Color(0.96, 0.8, 0.45)],
	[THICKNESS * 0.35, Color(1.0, 0.91, 0.66)],
]

var _sprite: Sprite2D
var _hint: Label
var _pile: StaticBody2D
var _lines: Array[Line2D] = []
var _points: PackedVector2Array = []
var _left := 0.0
var _drawing := false


func _build() -> void:
	_left = reach
	_sprite = add_sprite(info.sprite, size)
	for layer: Array in LAYERS:
		var line := Line2D.new()
		line.width = layer[0]
		line.default_color = layer[1]
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.begin_cap_mode = Line2D.LINE_CAP_ROUND
		line.end_cap_mode = Line2D.LINE_CAP_ROUND
		line.antialiased = true
		add_child(line)
		_lines.append(line)
	_hint = add_hint(HINT)
	_hint.visible = level() != null


func _draw() -> void:
	# Quanto ainda resta no balde.
	var bar := Rect2(-size.x / 2.0, size.y / 2.0 + 12.0, size.x, 16.0)
	draw_rect(bar.grow(4.0), Color(0.05, 0.05, 0.07))
	draw_rect(bar, Color(0.35, 0.25, 0.15))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * _left / maxf(reach, 1.0), bar.size.y)), LAYERS[1][1])


func _step(_delta: float, ball: Ball) -> void:
	if ball:
		_drawing = false


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	var ball := current_ball()
	if ball == null or ball.kicked or ball.is_aiming() or not ball.can_aim():
		return
	# Cada desenho novo apaga o anterior e enche o balde.
	_clear()
	_drawing = true
	_add_point(to_world(button.position))
	get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	if not _drawing or not event is InputEventMouse:
		return
	_add_point(to_world((event as InputEventMouse).position))
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		_drawing = false


func _clear() -> void:
	if _pile:
		_pile.queue_free()
		_pile = null
	_points.clear()
	_left = reach
	_show_lines()


func _add_point(at: Vector2) -> void:
	var point := to_local(at)
	var from := point if _points.is_empty() else _points[-1]
	var length := minf(from.distance_to(point), _left)
	if not _points.is_empty() and length < POINT_GAP:
		return
	point = from + from.direction_to(point) * length
	if _too_close(from, point, current_ball().global_position, BALL_GAP) \
			or _too_close(from, point, goal().global_position, GOAL_GAP):
		return
	if _points.is_empty():
		_pile = add_solid(circle(THICKNESS / 2.0), false, point)
	else:
		var piece := CapsuleShape2D.new()
		piece.radius = THICKNESS / 2.0
		piece.height = length + THICKNESS
		add_shape(_pile, piece, (from + point) / 2.0 - _pile.position).rotation = Vector2.DOWN.angle_to(point - from)
		if _points.size() == 1:
			_hint.hide()
			use(HIT_SOUND, 0.7)
	_points.append(point)
	_left -= length
	_show_lines()


func _too_close(from: Vector2, to: Vector2, center: Vector2, gap: float) -> bool:
	return Geometry2D.get_closest_point_to_segment(to_local(center), from, to).distance_to(to_local(center)) < gap


func _show_lines() -> void:
	for line in _lines:
		line.points = _points
	queue_redraw()
