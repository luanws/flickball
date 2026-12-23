extends Node2D
## Dica da primeira fase: uma mão mostra o puxão e o texto explica o chute.
## Some para quem já venceu a fase.

const PULL := Vector2(-140.0, 55.0)
const AIM_TEXT := "Puxe a bola para trás e solte para chutar"
const GIVE_UP_TEXT := "Use o botão ao lado da pausa para reiniciar a bola"

@onready var _level: Level = owner
@onready var _hand: Sprite2D = $Hand
@onready var _text: Label = $Text


func _ready() -> void:
	if _level.number != 1 or Progress.stars(1):
		queue_free()
		return
	position = _level.get_node("BallSpawn").position
	_level.won.connect(queue_free)
	_level.lost.connect(queue_free)
	var tween := create_tween().set_loops()
	tween.tween_property(_hand, "modulate:a", 1.0, 0.25).from(0.0)
	tween.tween_property(_hand, "position", PULL, 0.9).from(Vector2.ZERO) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_interval(0.35)
	tween.tween_property(_hand, "modulate:a", 0.0, 0.25)
	tween.tween_interval(0.4)


func _process(_delta: float) -> void:
	if not is_instance_valid(_level.ball):
		return
	_hand.visible = not _level.ball.kicked and not _level.ball.is_aiming()
	_text.text = GIVE_UP_TEXT if _level.ball.kicked else AIM_TEXT
