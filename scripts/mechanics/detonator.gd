extends Mechanic
## Dinamite com detonador: o toque na tela explode uma por vez, na ordem da ligação, e empurra a bola.
## `range` é até onde a explosão alcança.

const HINT := "Toque para explodir"
const EXPLOSION := preload("res://scenes/objects/explosion.tscn")
## Parte da força que chega na borda do alcance.
const EDGE_FORCE := 0.5
const RING_COLOR := Color(1.0, 0.55, 0.2, 0.55)
const DASHES := 24

var _sprite: Sprite2D
var _hint: Label
var _exploded := false
var _exploded_frame := -1


func _build() -> void:
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)
	_hint.visible = level() != null and link == 1


func _draw() -> void:
	if _exploded:
		return
	for i in DASHES:
		draw_arc(Vector2.ZERO, reach, TAU * i / DASHES, TAU * (i + 0.55) / DASHES, 6, RING_COLOR, 6.0, true)


func _on_new_ball() -> void:
	_exploded = false
	_exploded_frame = -1
	_sprite.show()
	queue_redraw()


func _step(_delta: float, _ball: Ball) -> void:
	_sprite.rotation = sin(time * 14.0) * 0.03


func _pressed() -> void:
	if _exploded or same_kind().any(func(other: Mechanic) -> bool: return other.link < link and other.is_pending()):
		return
	_exploded = true
	_exploded_frame = Engine.get_process_frames()
	_hint.hide()
	_sprite.hide()
	queue_redraw()
	used.emit()
	var explosion: Area2D = EXPLOSION.instantiate()
	explosion.position = position
	# Ela só empurra as caixas. A bola recebe o empurrão abaixo, sempre igual.
	explosion.collision_mask = WORLD_LAYER
	add_sibling(explosion)
	var ball := current_ball()
	var away := ball.global_position - global_position
	if ball.holder or away.length() > reach:
		return
	var push := Vector2.UP if away.is_zero_approx() else away.normalized()
	ball.sleeping = false
	ball.linear_velocity = (ball.linear_velocity * 0.3 \
			+ push * speed * lerpf(1.0, EDGE_FORCE, away.length() / reach)).limit_length(MAX_BALL_SPEED)


## Ainda não explodiu, ou explodiu neste mesmo toque.
func is_pending() -> bool:
	return not _exploded or _exploded_frame == Engine.get_process_frames()
