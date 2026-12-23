extends Mechanic
## Portais em par: lápides gêmeas mantêm a direção da bola e o buraco de minhoca a inverte.

var _area: Area2D
var _sprite: Sprite2D


func _build() -> void:
	_area = add_zone(circle(minf(size.x, size.y) * 0.3))
	_sprite = add_sprite(info.sprite, size)


func _step(delta: float, ball: Ball) -> void:
	if info.kind == "wormhole":
		_sprite.rotation += delta * 2.5
	if _lock > 0.0 or not touches(_area, ball):
		return
	var exit := _partner()
	if exit == null:
		return
	exit._lock = 0.6
	_lock = 0.6
	var velocity := ball.linear_velocity * (-1.0 if info.kind == "wormhole" else 1.0)
	ball.teleport(exit.global_position, velocity)
	squash(_sprite)
	squash(exit._sprite)
	use(THROW_SOUND, 1.5)


func _partner() -> Mechanic:
	for node in get_parent().get_children():
		if node is Mechanic and node != self and node.info == info and node.link == link:
			return node
	return null
