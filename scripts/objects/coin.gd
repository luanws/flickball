class_name Coin
extends Area2D

signal collected

const COLLECT_EFFECT := preload("res://scenes/objects/coin_collect.tscn")
## Quadros por segundo do giro. A tira cobre meia volta, já que os dois lados são iguais.
const SPIN_FPS := 24.0
const FLOAT_HEIGHT := 5.0
const FLOAT_SPEED := 2.6
## Atraso por pixel entre moedas vizinhas, para o giro correr como uma onda.
const WAVE_DELAY := 0.0015

@export var value := 100
@export var collect_sound: AudioStream

var _time := 0.0

@onready var _sprite: Sprite2D = $Sprite


func _ready() -> void:
	body_entered.connect(_on_body_entered)


## Só o desenho se mexe. A área de coleta fica parada.
func _process(delta: float) -> void:
	_time += delta
	var phase := _time - global_position.x * WAVE_DELAY
	_sprite.frame = posmod(floori(phase * SPIN_FPS), _sprite.hframes * _sprite.vframes)
	_sprite.position.y = sin(phase * FLOAT_SPEED) * FLOAT_HEIGHT


## Moeda já coletada em outra partida: fica só a marca parada, sem valer de novo.
func show_as_taken() -> void:
	set_deferred("monitoring", false)
	modulate.a = 0.25
	set_process(false)
	_sprite.frame = 0
	_sprite.position = Vector2.ZERO


func _on_body_entered(body: Node2D) -> void:
	if body is Ball and monitoring:
		set_deferred("monitoring", false)
		collected.emit()
		Audio.play(collect_sound)
		_show_collect_effect()
		queue_free()


func _show_collect_effect() -> void:
	var effect: CoinCollect = COLLECT_EFFECT.instantiate()
	effect.position = position
	effect.copy_coin(_sprite)
	add_sibling.call_deferred(effect)
