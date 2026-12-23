extends Area2D
## Empurra os corpos próximos para longe do centro e some no fim da animação.

@export var force := 20000.0
## Tempo de empurrão, mais curto que a animação.
@export var duration := 0.25
@export var shake := 28.0
@export var sound: AudioStream

@onready var _sprite: AnimatedSprite2D = $Sprite


func _ready() -> void:
	_sprite.animation_finished.connect(queue_free)
	get_tree().create_timer(duration, false, true).timeout.connect(set_physics_process.bind(false))
	get_tree().call_group(&"level", &"shake", shake)
	Audio.play(sound)


func _physics_process(_delta: float) -> void:
	for body in get_overlapping_bodies():
		if body is RigidBody2D:
			body.apply_central_force(global_position.direction_to(body.global_position) * force)
