extends Mechanic
## Poção fantasma: depois de pegá-la, um toque na tela deixa a bola atravessar o que é sólido por um instante.

const HINT := "Toque para atravessar"
const DURATION := 0.9
const RING_RADIUS := 68.0
const COLOR := Color(0.5, 1.0, 0.85)

var _area: Area2D
var _sprite: Sprite2D
var _hint: Label
var _ball: Ball
var _taken := false
var _charged := false
var _left := 0.0


func _build() -> void:
	_area = add_zone(circle(64.0))
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)


func _on_new_ball() -> void:
	_ball = null
	_taken = false
	_charged = false
	_left = 0.0
	_hint.hide()
	_sprite.modulate.a = 1.0
	queue_redraw()


func _step(delta: float, ball: Ball) -> void:
	_sprite.position.y = sin(time * 2.5) * 8.0
	if not _taken and touches(_area, ball):
		_taken = true
		_charged = true
		_ball = ball
		_sprite.modulate.a = 0.2
		_hint.show()
		use(THROW_SOUND, 1.7)
	if not is_instance_valid(_ball):
		return
	if is_active():
		_left -= delta
		# Se o tempo acabar dentro de uma parede, ela só volta ao normal do outro lado.
		if _left <= 0.0:
			if fits(_ball.global_position):
				_set_ghost(false)
			else:
				_left = 0.001
	if _charged:
		_hint.global_position = _ball.global_position + Vector2(-_hint.size.x / 2.0, -150.0)
	if _charged or is_active():
		queue_redraw()


func is_active() -> bool:
	return _left > 0.0


func _pressed() -> void:
	# Cada toque gasta uma poção só.
	var potions := same_kind()
	if not _charged or potions.any(func(other: Mechanic) -> bool: return other.is_active()) \
			or potions.filter(func(other: Mechanic) -> bool: return other._charged)[0] != self:
		return
	_charged = false
	_left = DURATION
	_hint.hide()
	_set_ghost(true)
	Audio.play(THROW_SOUND, -2.0, 2.0)


func _set_ghost(on: bool) -> void:
	_ball.collision_mask = 0 if on else WORLD_LAYER
	_ball.modulate = Color(COLOR, 0.45) if on else Color.WHITE
	_ball.sleeping = false
	queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_ball) or not (_charged or is_active()):
		return
	var center := to_local(_ball.global_position)
	var part := 1.0 if _charged else _left / DURATION
	draw_arc(center, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * part, 48, Color(0.0, 0.2, 0.2, 0.5), 13.0, true)
	draw_arc(center, RING_RADIUS, -PI / 2.0, -PI / 2.0 + TAU * part, 48, COLOR, 7.0, true)
