class_name Goal
extends Node2D

signal scored(ball: Ball)

const CONFETTI := preload("res://scenes/objects/confetti.tscn")

@export var goal_sound: AudioStream

@onready var _sprite: Sprite2D = $Sprite


## Balança a rede e solta confete.
func celebrate() -> void:
	Audio.play(goal_sound)
	var confetti: CPUParticles2D = CONFETTI.instantiate()
	confetti.position.y = -100.0
	confetti.emitting = true
	confetti.finished.connect(confetti.queue_free)
	add_child(confetti)
	var tween := create_tween().set_trans(Tween.TRANS_SINE)
	for sway: float in [0.12, -0.08, 0.05, -0.02, 0.0]:
		tween.tween_property(_sprite, "skew", sway, 0.12)


func _on_area_body_entered(body: Node2D) -> void:
	if body is Ball:
		scored.emit(body)
