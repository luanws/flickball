class_name LightGravity
extends Special
## Gravidade leve: a bola cai mais devagar por alguns segundos.

const FACTOR := 0.45


func _init() -> void:
	duration = 5.0
	color = Color(0.3, 0.9, 1.0)
	radius = 126.0


func _begin() -> void:
	ball.gravity_factor = FACTOR


func _end() -> void:
	if _has_ball():
		ball.gravity_factor = 1.0
