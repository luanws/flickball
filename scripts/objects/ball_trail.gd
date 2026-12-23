class_name BallTrail
extends Line2D
## Rastro da bola, do tipo escolhido na loja, que cresce com a velocidade e solta faíscas.

const DURATION := 0.28
## Velocidades em que o rastro começa a aparecer e em que chega ao máximo.
const MIN_SPEED := 120.0
const FULL_SPEED := 1100.0
## Quanto a intensidade pode mudar por segundo, para o rastro não piscar nas batidas.
const FADE_SPEED := 6.0
## Distância mínima entre pontos, que evita dobras quando a bola quase para.
const MIN_STEP := 6.0

var intensity := 0.0

var _times: PackedFloat64Array = []
var _clock := 0.0
var _last_head := Vector2.INF
var _travelled := 0.0

@onready var _full_width := width
@onready var _sparks: CPUParticles2D = $Sparks


func _ready() -> void:
	modulate.a = 0.0
	BallTrails.apply(self, Progress.trail)
	BallTrails.apply_sparks(_sparks, Progress.trail)


## Leva a ponta do rastro até a bola. O tamanho acompanha o crescimento dela.
func follow(head: Vector2, size: float, delta: float) -> void:
	if delta <= 0.0:
		return
	_clock += delta
	if get_point_count() > 0:
		_travelled += head.distance_to(get_point_position(0))
	_add_head(head)
	while _times.size() > 1 and _clock - _times[-1] > DURATION:
		_times.remove_at(_times.size() - 1)
		remove_point(get_point_count() - 1)

	var length := _length()
	var speed := length / maxf(_clock - _times[-1], delta)
	intensity = move_toward(intensity, smoothstep(MIN_SPEED, FULL_SPEED, speed), FADE_SPEED * delta)
	modulate.a = minf(intensity * 1.6, 1.0)
	width = _full_width * size * lerpf(0.6, 1.0, intensity)
	BallTrails.move(self, _travelled, length)
	_sparks.position = head
	_sparks.emitting = intensity > 0.35


## Recomeça do zero, para não ligar os dois lados de um portal.
func clear() -> void:
	clear_points()
	_times.clear()
	_last_head = Vector2.INF


# O primeiro ponto está sempre na bola. Ele só vira um ponto fixo depois de andar MIN_STEP.
func _add_head(head: Vector2) -> void:
	if _times.size() > 1 and head.distance_to(_last_head) < MIN_STEP:
		set_point_position(0, head)
		_times[0] = _clock
		return
	if not _times.is_empty():
		_last_head = get_point_position(0)
	add_point(head, 0)
	_times.insert(0, _clock)


func _length() -> float:
	var total := 0.0
	for i in range(1, get_point_count()):
		total += get_point_position(i).distance_to(get_point_position(i - 1))
	return total
