extends Node2D
## Linha pontilhada com o começo da trajetória do chute.

const DEFAULT_DOTS := 9
const DOT_INTERVAL := 0.055
const MAX_RADIUS := 10.0
const MIN_RADIUS := 4.0
const WORLD_LAYER := 1

var _dots: PackedVector2Array = []
## Quantos pontos a linha teria sem nada no caminho.
var _length := DEFAULT_DOTS


## Calcula os pontos para um chute que sai de `start` com a velocidade e a gravidade dadas.
func show_path(start: Vector2, velocity: Vector2, gravity_scale := 1.0, length := DEFAULT_DOTS) -> void:
	_length = length
	global_transform = Transform2D.IDENTITY
	_dots.clear()
	var gravity: Vector2 = ProjectSettings.get_setting("physics/2d/default_gravity_vector") \
			* ProjectSettings.get_setting("physics/2d/default_gravity") * gravity_scale
	var space := get_world_2d().direct_space_state
	var previous := start
	for i in range(1, length + 1):
		var time := i * DOT_INTERVAL
		var point := start + velocity * time + gravity * time * time / 2.0
		if space.intersect_ray(PhysicsRayQueryParameters2D.create(previous, point, WORLD_LAYER)):
			break
		previous = point
		_dots.append(point)
	queue_redraw()


func clear() -> void:
	_dots.clear()
	queue_redraw()


func _draw() -> void:
	for i in _dots.size():
		var fade := 1.0 - float(i) / _length
		var radius := lerpf(MIN_RADIUS, MAX_RADIUS, fade)
		draw_circle(_dots[i], radius + 3.0, Color(0.0, 0.0, 0.0, 0.45 * fade), true, -1.0, true)
		draw_circle(_dots[i], radius, Color(1.0, 1.0, 1.0, 0.35 + 0.65 * fade), true, -1.0, true)
