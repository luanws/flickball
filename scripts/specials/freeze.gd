class_name Freeze
extends Special
## Congelar: serras, espetos e mecânicas que se movem param por alguns segundos.


func _init() -> void:
	duration = 5.0
	color = Color(0.55, 0.9, 1.0)
	radius = 110.0
	tint = Color(0.35, 0.75, 1.0, 0.16)


static func can_start(level: Level) -> bool:
	return level.has_moving_obstacles()


func _begin() -> void:
	level().hold_obstacles(true)


func _end() -> void:
	level().hold_obstacles(false)


## Vale também para a próxima bola, se esta se perder antes.
func _is_over() -> bool:
	if not _has_ball():
		ball = level().ball
	return _left <= 0.0 or level().finished
