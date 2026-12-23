extends Area2D
## Empurra os corpos próximos para longe do centro enquanto durar.

@export var force := 20000.0
@export var duration := 0.25


func _ready() -> void:
	get_tree().create_timer(duration, false, true).timeout.connect(queue_free)


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is RigidBody2D:
			body.apply_central_force(global_position.direction_to(body.global_position) * force)
