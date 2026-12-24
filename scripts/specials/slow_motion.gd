class_name SlowMotion
extends Special
## Câmera lenta: tudo fica mais devagar, para dar tempo de reagir.


func _init() -> void:
	duration = 5.0
	time_scale = 0.35
	color = Color(0.8, 0.65, 1.0)
	radius = 94.0
	tint = Color(0.5, 0.35, 1.0, 0.12)
