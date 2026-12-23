class_name Coin
extends Area2D

signal collected

@export var value := 100
@export var collect_sound: AudioStream


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Moeda já coletada em outra partida: fica só a marca, sem valer de novo.
func show_as_taken() -> void:
	set_deferred("monitoring", false)
	modulate.a = 0.25


func _on_body_entered(body: Node2D) -> void:
	if body is Ball and monitoring:
		set_deferred("monitoring", false)
		collected.emit()
		Audio.play(collect_sound)
		queue_free()
