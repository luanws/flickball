class_name Shield
extends Special
## Escudo: a bola sobrevive a uma batida em perigo. Sair do campo ou ser engolida ainda custa a tentativa.

var _broken := false


## Depois da batida, a duração é o tempo para a bola se afastar do perigo.
func _init() -> void:
	duration = 0.8
	color = Color(0.45, 0.95, 0.55)
	radius = 60.0


func _begin() -> void:
	ball.shielded = true
	ball.shield_hit.connect(_on_shield_hit)


func _end() -> void:
	if _has_ball():
		ball.shielded = false
		ball.shield_hit.disconnect(_on_shield_hit)


func _is_counting() -> bool:
	return _broken


func _draw() -> void:
	super()
	if _has_ball():
		draw_circle(to_local(ball.global_position), radius, Color(color, 0.12 if _broken else 0.28), true, -1.0, true)


func _on_shield_hit() -> void:
	if not _broken:
		_broken = true
		Audio.play(Mechanic.HIT_SOUND, 0.0, 0.5)
