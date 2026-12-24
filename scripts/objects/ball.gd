class_name Ball
extends RigidBody2D
## Bola do jogador. Pressione sobre ela, puxe para trás e solte para chutar.

signal died
## Levou o segundo chute, já em voo.
signal kicked_again
## O escudo segurou a batida em um perigo.
signal shield_hit

const RADIUS := 49.38
const SPAWN_TIME := 0.5
## Distância do ponteiro até a bola que corresponde à força máxima.
const FULL_POWER_DISTANCE := 200.0
## Abaixo desta fração da força máxima o chute é cancelado.
const MIN_POWER := 0.1
## Em voo é mais difícil acertar a bola, então vale tocar perto dela.
const REKICK_RADIUS := RADIUS * 2.0
const MAX_GROWTH := 1.5
## Pontos da linha da mira.
const AIM_DOTS := 9
const LONG_AIM_DOTS := 40
## Mudança de velocidade a partir da qual a batida faz som e a que toca no volume máximo.
const MIN_IMPACT := 120.0
const LOUD_IMPACT := 1200.0

@export var max_kick_speed := 2000.0
@export var kick_sound: AudioStream
@export var bounce_sound: AudioStream
@export var death_sound: AudioStream

var kicked := false
## Quando verdadeiro, a bola em voo aceita mais um chute.
var can_rekick := false
## Quando verdadeiro, a bola já fez o gol e não pode mais morrer.
var immortal := false
## Quando verdadeiro, encostar em um perigo não mata a bola.
var shielded := false
## Quando verdadeiro, a mira mostra bem mais da trajetória.
var long_aim := false
## Quanto da gravidade vale para a bola. Fica fora de `gravity_scale`, que é das mecânicas da fase.
var gravity_factor := 1.0
var power := 0.0
var aim_angle := 0.0
## Quem segura a bola agora, como a teia ou o carrinho, ou null.
var holder: Node2D

var _spawned := false
var _aiming := false
var _dead := false
var _pointer := Vector2.ZERO
var _last_velocity := Vector2.ZERO
## Batidas em mecânicas, resolvidas no passo seguinte da física: [mecânica, velocidade antes da batida].
var _hits: Array[Array] = []
var _growth := 1.0
## Destino e velocidade de um salto por portal ainda não feito.
var _jump := []

@onready var _sprite: Sprite2D = $Sprite
@onready var _arrow: Node2D = $Arrow
@onready var _arrow_fill: Sprite2D = $Arrow/Fill
@onready var _preview: Node2D = $AimPreview
@onready var _trail: BallTrail = $Trail


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	_arrow.hide()
	_sprite.texture = BallSkins.texture(Progress.ball)
	_sprite.scale = Vector2.ONE * RADIUS * 2.0 / _sprite.texture.get_width()
	freeze = true
	var final_scale := _sprite.scale
	_sprite.scale = Vector2.ZERO
	var tween := create_tween()
	tween.tween_property(_sprite, "scale", final_scale, SPAWN_TIME) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		freeze = false
		_spawned = true)


func _process(delta: float) -> void:
	if _aiming:
		_update_aim()
	_trail.follow(global_position, _growth, delta)


func _physics_process(_delta: float) -> void:
	for hit in _hits:
		if is_instance_valid(hit[0]) and holder == null:
			hit[0].ball_hit(self, hit[1])
	_hits.clear()
	_last_velocity = linear_velocity
	if gravity_factor != 1.0:
		apply_central_force(get_gravity() * gravity_scale * mass * (gravity_factor - 1.0))


# O pressionar só chega aqui quando nenhum botão da interface o consumiu.
func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	if can_rekick:
		if _to_world(button.position).distance_to(global_position) <= REKICK_RADIUS:
			_pointer = button.position
			_start_aim()
	elif kicked:
		var mechanic := holder as Mechanic
		if mechanic:
			mechanic.tapped()
	elif _spawned and _to_world(button.position).distance_to(global_position) <= RADIUS:
		_pointer = button.position
		_start_aim()


# O soltar precisa valer em qualquer lugar da tela, inclusive sobre a interface.
func _input(event: InputEvent) -> void:
	if not _aiming or not event is InputEventMouse:
		return
	_pointer = (event as InputEventMouse).position
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		_release_aim()


## Encostou em um perigo.
func hurt() -> void:
	if shielded:
		shield_hit.emit()
	else:
		die()


func die() -> void:
	if _dead or immortal:
		return
	_dead = true
	Audio.play(death_sound)
	died.emit()


## Para a bola nas mãos de uma mecânica, que passa a movê-la.
func hold(by: Node2D) -> void:
	holder = by
	freeze = true
	linear_velocity = Vector2.ZERO
	angular_velocity = 0.0
	_hits.clear()


func release(velocity: Vector2) -> void:
	holder = null
	freeze = false
	linear_velocity = velocity
	_last_velocity = velocity


## Prende a bola onde ela está, pronta para outro chute.
func stick() -> void:
	hold(null)
	kicked = false


## Leva a bola a outro ponto no próximo passo da física, que é quando o motor aceita a mudança.
func teleport(target: Vector2, velocity: Vector2) -> void:
	_jump = [target, velocity]
	sleeping = false
	_hits.clear()


func _integrate_forces(state: PhysicsDirectBodyState2D) -> void:
	if _jump.is_empty():
		return
	state.transform.origin = _jump[0]
	state.linear_velocity = _jump[1]
	_last_velocity = _jump[1]
	_jump = []
	_trail.clear()


## Cresce e pesa mais, até um limite, enquanto rola na neve.
func grow(amount: float) -> void:
	var before := _growth
	_growth = minf(_growth + amount, MAX_GROWTH)
	if _growth == before:
		return
	_sprite.scale *= _growth / before
	var shape: CollisionShape2D = $Shape
	if before == 1.0:
		shape.shape = shape.shape.duplicate()
	shape.shape.radius = RADIUS * _growth
	mass = _growth * _growth
	_sprite.modulate = Color.WHITE.lerp(Color(1.5, 1.6, 1.8), (_growth - 1.0) / (MAX_GROWTH - 1.0))


## Acabou o tempo do segundo chute.
func end_rekick() -> void:
	can_rekick = false
	if _aiming:
		_stop_aim()


## Está no lugar, esperando o jogador puxá-la.
func can_aim() -> bool:
	return _spawned and not kicked


func is_aiming() -> bool:
	return _aiming


## Gravidade que a bola sente, para prever a trajetória.
func fall_scale() -> float:
	return gravity_scale * gravity_factor


## Está atravessando o que é sólido.
func is_ghost() -> bool:
	return collision_mask == 0


func _start_aim() -> void:
	_aiming = true
	# No segundo chute, a bola continua o voo enquanto o jogador mira.
	if not kicked:
		linear_velocity = Vector2.ZERO
		angular_velocity = 0.0
	_update_aim()
	_arrow.show()


func _update_aim() -> void:
	var pull := global_position - _to_world(_pointer)
	power = clampf(pull.length() / FULL_POWER_DISTANCE, 0.0, 1.0)
	if not pull.is_zero_approx():
		aim_angle = pull.angle()
	_arrow.global_rotation = aim_angle
	var texture_size := _arrow_fill.texture.get_size()
	_arrow_fill.region_rect = Rect2(0.0, 0.0, texture_size.x * power, texture_size.y)
	if power > MIN_POWER:
		_preview.show_path(global_position, _kick_velocity(), fall_scale(), LONG_AIM_DOTS if long_aim else AIM_DOTS)
	else:
		_preview.clear()


func _release_aim() -> void:
	_update_aim()
	_stop_aim()
	if power > MIN_POWER:
		_kick()


func _stop_aim() -> void:
	_aiming = false
	_arrow.hide()
	_preview.clear()


func _kick() -> void:
	var again := kicked
	kicked = true
	freeze = false
	if again:
		linear_velocity = Vector2.ZERO
	apply_central_impulse(_kick_velocity() * mass)
	Audio.play(kick_sound)
	if again:
		can_rekick = false
		kicked_again.emit()


func _kick_velocity() -> Vector2:
	return Vector2.from_angle(aim_angle) * power * max_kick_speed


func _on_body_entered(body: Node) -> void:
	var mechanic := Mechanic.of(body)
	if kicked and mechanic:
		_hits.append([mechanic, _last_velocity])
	var impact := (linear_velocity - _last_velocity).length()
	if kicked and impact > MIN_IMPACT:
		Audio.play(bounce_sound, linear_to_db(minf(impact / LOUD_IMPACT, 1.0)), randf_range(0.92, 1.08))


func _to_world(screen_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_position
