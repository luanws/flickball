class_name Tnt
extends RigidBody2D
## Barril que explode ao encostar em qualquer corpo que não seja o chão.

@export var explosion_scene: PackedScene

var _exploded := false


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node) -> void:
	if _exploded or body.is_in_group("ground"):
		return
	_exploded = true
	var explosion: Node2D = explosion_scene.instantiate()
	explosion.position = position
	add_sibling.call_deferred(explosion)
	queue_free()
