extends Hazard
## Serra que gira e sobe e desce suavemente a partir da posição inicial.

@export var spin_degrees_per_second := -200.0
@export var travel := Vector2(0.0, 247.31)
@export var period := 2.0

var _time := 0.0

@onready var _origin := position


func _ready() -> void:
	super()
	add_to_group(Mechanic.MOVERS)


func _physics_process(delta: float) -> void:
	_time += delta
	rotation_degrees = fmod(rotation_degrees + spin_degrees_per_second * delta, 360.0)
	var progress := pingpong(_time / (period / 2.0), 1.0)
	position = _origin + travel * smoothstep(0.0, 1.0, progress)
