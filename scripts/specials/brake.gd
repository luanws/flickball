class_name Brake
extends Special
## Freio: a bola para no ar e cai reta.


func _init() -> void:
	duration = 0.4
	color = Color(1.0, 0.35, 0.4)
	radius = 102.0
	tap_hint = "Toque para frear"


static func can_start(level: Level) -> bool:
	return level.ball.holder == null


func _begin() -> void:
	ball.linear_velocity = Vector2.ZERO
	ball.angular_velocity = 0.0
