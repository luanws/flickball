extends Mechanic
## Botão e o que ele abre: portão e ponte levadiça. A ligação diz quem abre quem.

const LINK_COLORS: Array[Color] = [Color("ff4d4d"), Color("4da6ff"), Color("ffd24d"), Color("66d966"), Color("c77dff"),
		Color("ff944d"), Color("4de1e1"), Color("ff7ac6"), Color("ffffff")]

var _body: Node2D
var _area: Area2D
var _sprite: Sprite2D
var _open := false


func _build() -> void:
	match info.kind:
		"button":
			_area = add_zone(box(size * Vector2(0.8, 0.7)), Vector2.ZERO, WORLD_LAYER | BALL_LAYER)
			_sprite = add_sprite(info.sprite, size)
		"drawbridge":
			# Começa em pé e desce para a direita, girando na base.
			_body = add_solid(box(Vector2(info.length, size.x)), true, Vector2(0.0, size.y / 2.0))
			_body.get_child(0).position.x = info.length / 2.0
			_sprite = add_sprite(info.sprite, Vector2(info.length, size.x * 1.2), _body, Vector2(info.length / 2.0, 0.0))
			_body.rotation = -PI / 2.0
		"gate":
			_body = add_solid(box(size), true)
			_sprite = add_sprite(info.sprite, size, _body)


func _draw() -> void:
	var at := Vector2(0.0, size.y / 2.0 - 8.0) if info.kind == "button" else Vector2(0.0, -size.y / 2.0 - 22.0)
	draw_circle(at, 13.0, Color.BLACK, true, -1.0, true)
	draw_circle(at, 9.0, LINK_COLORS[(link - 1) % LINK_COLORS.size()], true, -1.0, true)


func _step(_delta: float, _ball: Ball) -> void:
	if info.kind != "button" or _open:
		return
	# Vale a bola ou qualquer coisa que se mova, como uma caixa.
	if _area.get_overlapping_bodies().any(func(body: Node2D) -> bool:
			return body is Ball and body.kicked or body is RigidBody2D and not body is Ball):
		_open = true
		_sprite.scale.y *= 0.6
		_sprite.position.y += size.y * 0.2
		use(THROW_SOUND, 0.7)
		for node in get_parent().get_children():
			if node is Mechanic and node != self and node.link == link:
				node.open()


func open() -> void:
	if _open or info.kind == "button":
		return
	_open = true
	used.emit()
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS).set_trans(Tween.TRANS_QUAD)
	if info.kind == "gate":
		tween.tween_property(_body, "position:y", -size.y, 0.45)
		tween.parallel().tween_property(_sprite, "modulate:a", 0.35, 0.45)
		tween.tween_callback(set_solid.bind(_body, false))
	else:
		tween.tween_property(_body, "rotation", 0.0, 0.6)
