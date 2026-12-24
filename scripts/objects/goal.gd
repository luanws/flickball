class_name Goal
extends Node2D

signal scored(ball: Ball)

const LOCK := preload("res://assets/sprites/mechanics/goal_lock.webp")
## A imagem cobre a goleira inteira, com as correntes recortadas no contorno da rede.
const LOCK_WIDTH := 256.0
const CONFETTI := preload("res://scenes/objects/confetti.tscn")

@export var goal_sound: AudioStream

## Quem ainda mantém o gol trancado, como as chaves que faltam pegar.
var _lockers: Array[Node] = []
var _lock_sprite: Sprite2D
var _lock_body: StaticBody2D

@onready var _sprite: Sprite2D = $Sprite
@onready var _area: Area2D = $Area


## Tranca o gol: a bola bate nele e volta até todos os que trancaram abrirem.
func lock(by: Node) -> void:
	if by in _lockers:
		return
	_lockers.append(by)
	if _lock_body:
		return
	_lock_body = StaticBody2D.new()
	_lock_body.collision_mask = 2
	var shape := CollisionPolygon2D.new()
	shape.polygon = $Area/Shape.polygon
	_lock_body.add_child(shape)
	add_child(_lock_body)
	_lock_sprite = Sprite2D.new()
	_lock_sprite.texture = LOCK
	_lock_sprite.scale = Vector2.ONE * LOCK_WIDTH / LOCK.get_width()
	add_child(_lock_sprite)


func unlock(by: Node) -> void:
	if by not in _lockers:
		return
	_lockers.erase(by)
	if not _lockers.is_empty():
		return
	_lock_body.queue_free()
	_lock_body = null
	var sprite := _lock_sprite
	var tween := create_tween()
	tween.tween_interval(0.25)
	tween.tween_property(sprite, "scale", sprite.scale * 1.4, 0.2)
	tween.parallel().tween_property(sprite, "modulate:a", 0.0, 0.2)
	tween.tween_callback(sprite.queue_free)
	# A bola pode já estar encostada na hora em que ele abre.
	for body in _area.get_overlapping_bodies():
		_on_area_body_entered(body)


func is_locked() -> bool:
	return not _lockers.is_empty()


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
	if body is Ball and not is_locked():
		scored.emit(body)
