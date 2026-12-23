extends Mechanic
## Totem giratório: cada toque na tela gira a prancha 90 graus. A bola rebate nela.

const HINT := "Toque para girar"
const TURN_TIME := 0.18
const BOUNCE := 0.95
## Mesmo a bola lenta sai com esta velocidade, menos a que só encosta.
const MIN_SPEED := 1050.0
const MIN_IMPACT := 80.0

var _body: StaticBody2D
var _hint: Label
var _start := 0.0
var _turns := 0
var _tween: Tween


func _build() -> void:
	_start = direction.angle()
	_body = add_solid(box(size * Vector2(0.98, 0.9)), true)
	add_sprite(info.sprite, size, _body)
	_body.rotation = _start
	_hint = add_hint(HINT)
	_hint.position.y -= 80.0
	_hint.visible = level() != null


func _on_new_ball() -> void:
	if _turns == 0:
		return
	_turns = 0
	_turn(0.0)


func _pressed() -> void:
	_turns += 1
	_hint.hide()
	_turn(TURN_TIME)
	use(HIT_SOUND, 0.7)


func _turn(duration: float) -> void:
	if _tween:
		_tween.kill()
	var target := _start + _turns * PI / 2.0
	if duration == 0.0:
		_body.rotation = target
		return
	_tween = create_tween().set_process_mode(Tween.TWEEN_PROCESS_PHYSICS)
	_tween.tween_property(_body, "rotation", target, duration)


func ball_hit(ball: Ball, velocity: Vector2) -> void:
	var normal := box_normal(_body, size * Vector2(0.98, 0.9), ball.global_position)
	if -velocity.dot(normal) < MIN_IMPACT:
		return
	var bounced := reflect(velocity, normal, BOUNCE)
	ball.linear_velocity = bounced.normalized() * maxf(bounced.length(), MIN_SPEED)
	Audio.play(HIT_SOUND, -4.0, 0.9)
