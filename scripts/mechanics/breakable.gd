extends Mechanic
## Quebra ou muda ao ser atingido: ponte frágil, galho seco, porta de papel e rocha quente.

const FALL_DELAY := 0.35
const REGROW_TIME := 3.0
const BRANCH_ANGLE := deg_to_rad(32.0)
## Força mínima do impacto para rasgar o papel.
const TEAR_SPEED := 750.0

var _body: StaticBody2D
var _sprite: Sprite2D
var _broken := false
var _hits := 0


func _build() -> void:
	if info.kind == "branch":
		# Gira em torno da ponta esquerda, presa à árvore.
		_body = add_solid(box(size * Vector2(1.0, 0.6)), true, Vector2(-size.x / 2.0, 0.0))
		_body.get_child(0).position.x = size.x / 2.0
		_sprite = add_sprite(info.sprite, size, _body, Vector2(size.x / 2.0, 0.0))
	else:
		_body = add_solid(box(size))
		_sprite = add_sprite(info.sprite, size, _body)


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	if _broken:
		return
	match info.kind:
		"bridge":
			_broken = true
			use()
			_collapse()
		"branch":
			_broken = true
			use(HIT_SOUND, 0.6)
			create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS) \
					.tween_property(_body, "rotation", BRANCH_ANGLE, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		"paper":
			var normal := box_normal(_body, size, ball.global_position)
			if absf(velocity.dot(normal)) < TEAR_SPEED:
				squash(_sprite, 0.1)
				return
			_broken = true
			ball.linear_velocity = velocity * 0.9
			use(THROW_SOUND, 1.8)
			_vanish(0.2)
		"hot_rock":
			_hits += 1
			var normal := box_normal(_body, size, ball.global_position)
			ball.linear_velocity = reflect(velocity, normal, 0.75)
			use(HIT_SOUND, 0.7)
			if _hits == 1:
				_sprite.texture = load(SPRITES % "hot_rock_cracked")
				_sprite.scale = size / _sprite.texture.get_size()
			else:
				_broken = true
				_vanish(0.25)


func _vanish(duration: float) -> void:
	set_solid(_body, false)
	var tween := create_tween()
	tween.tween_property(_sprite, "modulate:a", 0.0, duration)
	tween.parallel().tween_property(_sprite, "scale", _sprite.scale * 1.3, duration)


## A ponte treme, cai e volta depois de um tempo, para a próxima tentativa ter chance.
func _collapse() -> void:
	var tween := create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	for shift: float in [6.0, -6.0, 5.0, -5.0, 0.0]:
		tween.tween_property(_sprite, "position:x", shift, FALL_DELAY / 5.0)
	tween.tween_callback(set_solid.bind(_body, false))
	tween.tween_property(_sprite, "position:y", 260.0, 0.5).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tween.parallel().tween_property(_sprite, "modulate:a", 0.0, 0.5)
	tween.tween_interval(REGROW_TIME)
	tween.tween_callback(func() -> void:
		_sprite.position = Vector2.ZERO
		set_solid(_body, true)
		_broken = false)
	tween.tween_property(_sprite, "modulate:a", 1.0, 0.3)
