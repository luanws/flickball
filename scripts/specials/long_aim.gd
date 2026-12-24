class_name LongAim
extends Special
## Mira longa: a linha pontilhada mostra uma parte bem maior da trajetória, até o próximo chute.


func _init() -> void:
	color = Color(1.0, 0.45, 0.4)
	radius = 86.0


## Serve para quem ainda vai mirar, no primeiro ou no segundo chute.
static func can_start(level: Level) -> bool:
	return level.ball.can_aim() or level.ball.can_rekick


func _begin() -> void:
	ball.long_aim = true


func _end() -> void:
	if _has_ball():
		ball.long_aim = false


func _is_counting() -> bool:
	return false


func _is_over() -> bool:
	return super() or not can_start(level())
