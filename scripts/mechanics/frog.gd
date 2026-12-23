extends Mechanic
## Sapo: engole a bola. Segurar o dedo na tela enche e esvazia a força, e soltar cospe a bola.

const HINT := "Segure e solte"
const AIM_PREVIEW := preload("res://scripts/objects/aim_preview.gd")
const MOUTH := Vector2(0.0, -76.0)
## Tempo para a força ir de um extremo ao outro.
const CHARGE_TIME := 1.0
const MIN_CHARGE := 0.25
const RING_RADIUS := 100.0

var _area: Area2D
var _sprite: Sprite2D
var _hint: Label
var _preview: Node2D
var _held: Ball
var _held_time := 0.0
var _entry := Vector2.ZERO
var _charging := -1.0


func _build() -> void:
	_area = add_zone(box(Vector2(size.x * 0.7, size.y * 0.8)), Vector2(0.0, -14.0))
	_sprite = add_sprite(info.sprite, size)
	_hint = add_hint(HINT)
	_hint.position.y -= 40.0
	_preview = AIM_PREVIEW.new()
	_preview.top_level = true
	_preview.z_index = 1
	add_child(_preview)


func _draw() -> void:
	if _charging < 0.0:
		return
	draw_arc(Vector2.ZERO, RING_RADIUS, -PI, 0.0, 40, Color(0.05, 0.05, 0.07, 0.7), 22.0, true)
	draw_arc(Vector2.ZERO, RING_RADIUS, -PI, -PI + PI * charge(), 40, Color(1.0, 0.85, 0.2).lerp(Color(1.0, 0.25, 0.15), charge()), 14.0, true)


func _on_new_ball() -> void:
	_forget()


func _step(delta: float, ball: Ball) -> void:
	if _held:
		if not is_instance_valid(_held) or _held.holder != self:
			_forget()
			return
		_held_time += delta
		_held.global_position = _entry.lerp(global_position, minf(_held_time / 0.1, 1.0))
		_held.visible = _held_time < 0.1
		if _charging >= 0.0:
			_charging += delta
			_preview.show_path(to_global(MOUTH), _launch(), _held.gravity_scale)
		# A barriga incha com a bola e se abaixa com a força.
		var swell := 0.35 * charge() if _charging >= 0.0 else sin(time * 5.0) * 0.03
		_stretch(Vector2(1.12 + swell * 0.4, 1.0 - swell))
		queue_redraw()
		return
	_stretch(Vector2(1.0, 1.0 + sin(time * 3.0) * 0.03))
	if _lock <= 0.0 and touches(_area, ball):
		_held = ball
		_held_time = 0.0
		_entry = ball.global_position
		ball.hold(self)
		_hint.show()
		use(HIT_SOUND, 0.6)


## Força do cuspe, de MIN_CHARGE a 1. Sobe e desce enquanto o dedo fica na tela.
func charge() -> float:
	return lerpf(MIN_CHARGE, 1.0, pingpong(maxf(_charging, 0.0) / CHARGE_TIME, 1.0))


func _launch() -> Vector2:
	return direction * speed * charge()


## Estica o sapo sem tirar os pés dele do chão.
func _stretch(amount: Vector2) -> void:
	_sprite.scale = size / _sprite.texture.get_size() * amount
	_sprite.position.y = size.y * (1.0 - amount.y) / 2.0


func _pressed() -> void:
	if _held:
		_charging = 0.0


func _released() -> void:
	if _held == null or _charging < 0.0:
		return
	var ball := _held
	var velocity := _launch()
	_forget()
	_lock = 0.7
	ball.show()
	ball.global_position = to_global(MOUTH)
	ball.release(velocity)
	Audio.play(THROW_SOUND, 0.0, 0.8)


func _forget() -> void:
	_held = null
	_charging = -1.0
	_hint.hide()
	_preview.clear()
	queue_redraw()
