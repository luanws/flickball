extends "res://scripts/mechanics/wind.gd"
## Gêiser sob comando: solta um jato curto a cada toque na tela.

const HINT := "Toque para soltar o jato"
const BURST := 0.45
## Tempo entre um jato e outro.
const REST := 0.9

var _hint: Label
var _burst := 0.0
var _rest := 0.0


func _build() -> void:
	super()
	_hint = add_hint(HINT)
	_hint.visible = level() != null


func _on_new_ball() -> void:
	_burst = 0.0
	_rest = 0.0


func is_blowing() -> bool:
	return _burst > 0.0


func _step(delta: float, ball: Ball) -> void:
	_burst -= delta
	_rest -= delta
	super(delta, ball)


func _pressed() -> void:
	if _rest > 0.0:
		return
	_burst = BURST
	_rest = REST
	_hint.hide()
	Audio.play(THROW_SOUND, 0.0, 0.5)


func _draw() -> void:
	# Onde o jato vai passar.
	for side: float in [-0.5, 0.5]:
		var edge: Vector2 = direction.orthogonal() * info.width * side
		draw_dashed_line(edge, edge + direction * reach, Color(info.color, 0.45), 5.0, 22.0)
