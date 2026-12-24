class_name SecondKick
extends Special
## Segundo chute: o tempo quase para e a bola pode ser chutada mais uma vez no ar.


func _init() -> void:
	duration = 4.0
	time_scale = 0.03
	color = Color(1.0, 0.85, 0.2)
	tint = Color(1.0, 0.45, 0.7, 0.14)
	hint_text = "Chute de novo!"
	tap_hint = "Toque para o segundo chute"


static func can_start(level: Level) -> bool:
	return level.ball.holder == null and not level.ball.can_rekick


func _begin() -> void:
	ball.can_rekick = true
	ball.kicked_again.connect(finish, CONNECT_ONE_SHOT)


func _end() -> void:
	if _has_ball():
		ball.end_rekick()
		if ball.kicked_again.is_connected(finish):
			ball.kicked_again.disconnect(finish)


func _is_over() -> bool:
	return super() or (_acting and ball.holder != null)
