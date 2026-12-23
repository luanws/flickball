class_name CoinCollect
extends Node2D
## Moeda coletada: sobe girando depressa, solta brilhos e some.

const DURATION := 0.55
const RISE := 95.0
## Meias voltas dadas na subida.
const SPINS := 3

@onready var _sprite: Sprite2D = $Sprite
@onready var _sparks: CPUParticles2D = $Sparks


## Continua do ponto em que o desenho da moeda estava.
func copy_coin(coin: Sprite2D) -> void:
	var sprite: Sprite2D = $Sprite
	sprite.texture = coin.texture
	sprite.hframes = coin.hframes
	sprite.vframes = coin.vframes
	sprite.scale = coin.scale
	sprite.position = coin.position
	sprite.frame = coin.frame


func _ready() -> void:
	_sparks.finished.connect(queue_free)
	_sparks.emitting = true
	var first := _sprite.frame
	var frames := _sprite.hframes * _sprite.vframes
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tween.tween_method(func(turn: int) -> void: _sprite.frame = (first + turn) % frames,
			0, frames * SPINS, DURATION)
	tween.tween_property(_sprite, "position:y", _sprite.position.y - RISE, DURATION)
	tween.tween_property(_sprite, "scale", _sprite.scale * 1.2, DURATION)
	tween.tween_property(_sprite, "modulate:a", 0.0, DURATION * 0.4).set_delay(DURATION * 0.6)
