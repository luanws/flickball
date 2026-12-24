extends Mechanic
## Poção fantasma: depois de pegá-la, um toque na tela deixa a bola atravessar o que é sólido por um instante.

const HINT := "Toque para atravessar"
const RING_RADIUS := 68.0
const COLOR := Color(0.5, 1.0, 0.85)

var _area: Area2D
var _sprite: Sprite2D
var _hint: Label
var _ball: Ball
var _taken := false
var _charged := false


func _build() -> void:
	_area = add_zone(circle(64.0))
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)


func _on_new_ball() -> void:
	_ball = null
	_taken = false
	_charged = false
	_hint.hide()
	_sprite.modulate.a = 1.0
	queue_redraw()


func _step(_delta: float, ball: Ball) -> void:
	_sprite.position.y = sin(time * 2.5) * 8.0
	if not _taken and touches(_area, ball):
		_taken = true
		_charged = true
		_ball = ball
		_sprite.modulate.a = 0.2
		_hint.show()
		use(THROW_SOUND, 1.7)
	if _charged and is_instance_valid(_ball):
		_hint.global_position = _ball.global_position + Vector2(-_hint.size.x / 2.0, -150.0)
		queue_redraw()


func _pressed() -> void:
	# Cada toque gasta uma poção só.
	if not _charged or _ball.is_ghost() \
			or same_kind().filter(func(other: Mechanic) -> bool: return other._charged)[0] != self:
		return
	_charged = false
	_hint.hide()
	queue_redraw()
	Ghost.new().start(_ball)
	Audio.play(THROW_SOUND, -2.0, 2.0)


func _draw() -> void:
	if not is_instance_valid(_ball) or not _charged:
		return
	var center := to_local(_ball.global_position)
	draw_arc(center, RING_RADIUS, 0.0, TAU, 48, Color(0.0, 0.2, 0.2, 0.5), 13.0, true)
	draw_arc(center, RING_RADIUS, 0.0, TAU, 48, COLOR, 7.0, true)
