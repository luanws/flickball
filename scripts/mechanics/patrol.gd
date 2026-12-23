extends Mechanic
## Perigos que fazem ronda, um para cada mundo: vão e voltam a partir da posição inicial e
## matam a bola ao encostar.
##
## `spin` gira o desenho, em graus por segundo. `faces` vira o bicho para o lado em que ele anda.
## `sway` balança de lado durante o percurso e `hop` faz quicar, os dois em pixels.
## Com `thread`, fica pendurado em um fio que desce do alto da tela.

const RADIUS := 46.0
const SWAY_TIME := 1.6
const HOP_TIME := 0.8
const THREAD_WIDTH := 4.0
const THREAD_TOP := LevelData.TOP_ROW * LevelData.CELL - 500.0

var _body: Hazard
var _sprite: Sprite2D


func _build() -> void:
	_body = add_hazard(circle(RADIUS))
	_sprite = add_sprite(info.sprite, size, _body)
	if info.get("faces", false):
		# Parado ou na vertical, olha para o lado de onde a bola costuma vir.
		_sprite.flip_h = true
	if info.get("thread", false):
		_body.draw.connect(_draw_thread)


func _step(delta: float, _ball: Ball) -> void:
	var travel := pingpong(time * speed / reach, 1.0) if reach > 0.0 else 0.0
	var side := Vector2(axis.y, axis.x) * sin(time * TAU / SWAY_TIME) * float(info.get("sway", 0.0))
	var jump := Vector2.UP * absf(sin(time * PI / HOP_TIME)) * float(info.get("hop", 0.0))
	_body.position = axis * reach * smoothstep(0.0, 1.0, travel) + side + jump
	_sprite.rotation_degrees = fmod(_sprite.rotation_degrees + float(info.get("spin", 0.0)) * delta, 360.0)
	if info.get("faces", false) and axis.x > 0.0 and reach > 0.0:
		_sprite.flip_h = fmod(time * speed / reach, 2.0) >= 1.0
	if info.get("thread", false):
		_body.queue_redraw()


func _draw_thread() -> void:
	var top := minf(THREAD_TOP - _body.global_position.y, 0.0) if level() else -size.y
	_body.draw_line(Vector2(0.0, top), Vector2.ZERO, Color(1.0, 1.0, 1.0, 0.8), THREAD_WIDTH)
