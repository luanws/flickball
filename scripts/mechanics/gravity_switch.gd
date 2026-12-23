extends Mechanic
## Inversor de gravidade: a cada toque na tela, a bola passa a cair para o outro lado.

const HINT := "Toque para inverter"
const TURN_TIME := 0.2
## Acima desta altura, caindo para cima, a bola já saiu do campo.
const LIMIT_TOP := -700.0

var _sprite: Sprite2D
var _hint: Label
var _flipped := false


func _build() -> void:
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)
	_hint.visible = level() != null


func _on_new_ball() -> void:
	_flipped = false
	_sprite.rotation = 0.0


func _step(_delta: float, ball: Ball) -> void:
	if ball and _flipped and ball.position.y < LIMIT_TOP:
		ball.die()


func _pressed() -> void:
	# Com dois inversores na fase, um toque ainda inverte uma vez só.
	if same_kind()[0] != self:
		return
	_flipped = not _flipped
	var ball := current_ball()
	ball.gravity_scale = -ball.gravity_scale
	ball.sleeping = false
	_hint.hide()
	create_tween().tween_property(_sprite, "rotation", PI if _flipped else 0.0, TURN_TIME)
	use(THROW_SOUND, 0.8 if _flipped else 1.2)
