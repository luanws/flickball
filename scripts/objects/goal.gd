class_name Goal
extends Node2D

signal scored(ball: Ball)


func _on_area_body_entered(body: Node2D) -> void:
	if body is Ball:
		scored.emit(body)
