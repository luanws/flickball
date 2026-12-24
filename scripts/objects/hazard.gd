class_name Hazard
extends Area2D
## Área mortal: mata a bola ao encostar.


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Ball:
		body.hurt()
