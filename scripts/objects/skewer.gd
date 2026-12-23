extends Hazard
## Espeto que oscila em velocidade constante em torno da posição inicial.

@export var axis := Vector2.RIGHT
@export var reach := 100.0
@export var speed := 300.0

var _time := 0.0

@onready var _origin := position


func _ready() -> void:
	super()
	add_to_group(Mechanic.MOVERS)


func _physics_process(delta: float) -> void:
	_time += delta
	position = _origin + axis * (pingpong(_time * speed + reach, reach * 2.0) - reach)
