class_name Ghost
extends Special
## Fantasma: a bola atravessa o que é sólido por um instante. Os perigos continuam valendo.

const BALL_ALPHA := 0.45


func _init() -> void:
	duration = 0.9
	color = Color(0.5, 1.0, 0.85)
	radius = 68.0
	tap_hint = "Toque para atravessar"


static func can_start(level: Level) -> bool:
	return level.ball.holder == null and not level.ball.is_ghost()


func _begin() -> void:
	ball.collision_mask = 0
	ball.modulate = Color(color, BALL_ALPHA)
	ball.sleeping = false


func _end() -> void:
	if _has_ball():
		ball.collision_mask = Mechanic.WORLD_LAYER
		ball.modulate = Color.WHITE
		ball.sleeping = false


## Se o tempo acabar dentro de uma parede, a bola só volta ao normal do outro lado.
func _is_over() -> bool:
	return not _has_ball() or (not _acting and level().finished) \
			or (_left <= 0.0 and Mechanic.ball_fits(get_world_2d(), ball.global_position))
