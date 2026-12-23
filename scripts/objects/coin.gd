class_name Coin
extends Area2D

@export var value := 100
@export var collect_sound: AudioStream


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is Ball:
		Progress.coins += value
		Audio.play(collect_sound)
		queue_free()
