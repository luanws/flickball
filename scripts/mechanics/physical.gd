extends Mechanic
## Peças soltas na física: pedra que rola quando atingida e gangorra.

const TILT := deg_to_rad(24.0)

var _body: RigidBody2D


func _build() -> void:
	_body = RigidBody2D.new()
	_body.collision_mask = WORLD_LAYER | BALL_LAYER
	_body.physics_material_override = PhysicsMaterial.new()
	_body.physics_material_override.friction = FRICTION
	_body.set_meta(&"mechanic", self)
	if info.kind == "rock":
		_body.mass = 0.8
		_body.freeze = true
		add_shape(_body, circle(size.x / 2.0))
		add_child(_body)
		add_sprite(info.sprite, size, _body)
		return
	var plank := Vector2(size.x, 30.0)
	_body.mass = 1.5
	_body.angular_damp = 1.5
	_body.position.y = -size.y / 2.0 + 15.0
	add_shape(_body, box(plank))
	add_child(_body)
	add_sprite(info.base_sprite, Vector2(110.0, size.y - 22.0), self, Vector2(0.0, 11.0))
	add_sprite(info.sprite, plank * Vector2(1.0, 1.2), _body)
	if level() == null:
		_body.freeze = true
		return
	var pin := PinJoint2D.new()
	pin.position = _body.position
	pin.angular_limit_enabled = true
	pin.angular_limit_lower = -TILT
	pin.angular_limit_upper = TILT
	var anchor := StaticBody2D.new()
	anchor.collision_layer = 0
	anchor.collision_mask = 0
	anchor.position = _body.position
	add_child(anchor)
	add_child(pin)
	pin.node_a = pin.get_path_to(anchor)
	pin.node_b = pin.get_path_to(_body)


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	use()
	if info.kind == "rock" and _body.freeze:
		# Parada até a primeira batida, que passa parte da força da bola para ela.
		_body.freeze = false
		var normal := (ball.global_position - _body.global_position).normalized()
		_body.linear_velocity = -normal * maxf(-velocity.dot(normal), 0.0) * 0.9
