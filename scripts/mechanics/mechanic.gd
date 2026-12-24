class_name Mechanic
extends Node2D
## Base das mecânicas dos mundos. Cada uma monta os próprios desenhos e colisões em `_build`
## e age em `_step`, que roda a cada passo da física.

## A bola usou a mecânica.
signal used

const SPRITES := "res://assets/sprites/mechanics/%s.webp"
const FRICTION := 0.4
const WORLD_LAYER := 1
const BALL_LAYER := 2
const MAX_BALL_SPEED := 2200.0
const HIT_SOUND := preload("res://assets/audio/bounce.wav")
const THROW_SOUND := preload("res://assets/audio/kick.wav")
## Obstáculos que o gongo consegue parar.
const MOVERS := &"movers"

## Entrada desta mecânica em Mechanics.ALL.
var info := {}
var size := Vector2.ZERO
var reach := 0.0
var speed := 0.0
var axis := Vector2.RIGHT
## Direção de quem empurra ou arremessa. 0 grau é para a direita e 90 é para cima.
var direction := Vector2.UP
var link := 1
var time := 0.0
## O dedo está na tela desde um toque dado com a bola em jogo.
var pressing := false
## Onde o dedo está, ou esteve por último, em pontos da fase.
var pointer := Vector2.ZERO

var _seen_ball: Ball
## Sprites que repetem os quadros sozinhos, com os quadros por segundo de cada um.
var _loops: Dictionary[Sprite2D, float] = {}
var _lock := 0.0


## Lê as opções do objeto da fase. Precisa vir antes de entrar na cena.
func setup(object: Dictionary, object_info: Dictionary) -> void:
	info = object_info
	size = info.size
	reach = object.get("range", 0.0)
	speed = object.get("speed", 0.0)
	axis = Vector2.DOWN if object.get("vertical", false) else Vector2.RIGHT
	direction = Vector2.from_angle(-deg_to_rad(object.get("angle", 90.0)))
	link = int(object.get("link", 1))
	name = String(object.type).to_pascal_case()


func _ready() -> void:
	if info.get("mover", false):
		add_to_group(MOVERS)
	_build()


func _physics_process(delta: float) -> void:
	time += delta
	for sprite in _loops:
		sprite.frame = int(time * _loops[sprite]) % sprite.hframes
	_lock = maxf(_lock - delta, 0.0)
	var ball := current_ball()
	if ball != _seen_ball:
		_seen_ball = ball
		pressing = false
		_on_new_ball()
	_step(delta, ball if ball and ball.kicked else null)


func _unhandled_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button == null or button.button_index != MOUSE_BUTTON_LEFT or not button.pressed:
		return
	var ball := current_ball()
	if ball and ball.kicked and not level().finished:
		pressing = true
		pointer = to_world(button.position)
		_pressed()


# O soltar precisa valer em qualquer lugar da tela, inclusive sobre a interface.
func _input(event: InputEvent) -> void:
	if not pressing or not event is InputEventMouse:
		return
	pointer = to_world((event as InputEventMouse).position)
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and not button.pressed:
		_lift()


func _notification(what: int) -> void:
	# Durante a pausa, o jogo não vê o dedo sair da tela.
	if what == NOTIFICATION_PAUSED and pressing:
		_lift()


func _lift() -> void:
	pressing = false
	_released()


## O jogador encostou o dedo na tela com a bola em jogo.
func _pressed() -> void:
	pass


## O jogador tirou o dedo da tela.
func _released() -> void:
	pass


## Monta desenhos e colisões.
func _build() -> void:
	pass


## Um passo da física. `ball` é null enquanto não há bola em jogo.
func _step(_delta: float, _ball: Ball) -> void:
	pass


## Surgiu outra bola: hora de esquecer o que valia só para a anterior.
func _on_new_ball() -> void:
	pass


## A bola bateu em um corpo desta mecânica. `velocity` é a velocidade de antes da batida.
func ball_hit(_ball: Ball, _velocity: Vector2) -> void:
	pass


## O jogador tocou na tela enquanto esta mecânica segurava a bola.
func tapped() -> void:
	pass


## Um botão com a mesma ligação foi apertado.
func open() -> void:
	pass


func level() -> Level:
	return get_parent() as Level


func goal() -> Goal:
	return level().get_node("Goal")


func current_ball() -> Ball:
	var parent := level()
	if parent and is_instance_valid(parent.ball) and not parent.ball.is_queued_for_deletion():
		return parent.ball
	return null


## As mecânicas da fase iguais a esta, com ela junto.
func same_kind() -> Array[Node]:
	return get_parent().get_children().filter(func(node: Node) -> bool:
		return node is Mechanic and node.info == info)


## Mecânica dona de um corpo, ou null.
static func of(body: Node) -> Mechanic:
	return body.get_meta(&"mechanic") if body.has_meta(&"mechanic") else null


#region Peças

func add_sprite(file: String, area: Vector2, parent: Node = self, at := Vector2.ZERO) -> Sprite2D:
	var sprite := Sprite2D.new()
	sprite.texture = load(SPRITES % file)
	sprite.scale = area / sprite.texture.get_size()
	if file in MechanicFrames.ALL:
		var frames: Dictionary = MechanicFrames.ALL[file]
		sprite.hframes = MechanicFrames.COUNT
		# `area` é o tamanho do desenho. O quadro tem sobra em volta para os movimentos.
		sprite.scale = area / MechanicFrames.drawing_size(file)
		if frames.has("fps"):
			_loops[sprite] = frames.fps
			# Percorrer o dicionário com um sprite já liberado trava o jogo em um loop infinito.
			sprite.tree_exiting.connect(func() -> void: _loops.erase(sprite))
	sprite.position = at
	parent.add_child(sprite)
	return sprite


## Pendura o sprite em uma corda ou cipó que desce de fora da tela. `joint` é onde a corda acaba,
## em pixels da imagem a partir do centro. Ela é filha do sprite para acompanhar cada movimento.
func hang(sprite: Sprite2D, file: String, joint: Vector2) -> void:
	var rope := Sprite2D.new()
	rope.texture = load(SPRITES % file)
	rope.flip_h = sprite.flip_h
	var side := -1.0 if sprite.flip_h else 1.0
	rope.position = Vector2(joint.x * side, joint.y - rope.texture.get_height() / 2.0)
	sprite.add_child(rope)


## Corpo sólido. Os que se mexem precisam ser `moving` para empurrarem a bola.
func add_solid(shape: Shape2D, moving := false, at := Vector2.ZERO, friction := FRICTION) -> StaticBody2D:
	# Parado no editor, um corpo animado perderia a posição e a rotação iniciais.
	var body: StaticBody2D = AnimatableBody2D.new() if moving and level() else StaticBody2D.new()
	body.collision_layer = WORLD_LAYER
	body.collision_mask = WORLD_LAYER | BALL_LAYER
	body.physics_material_override = PhysicsMaterial.new()
	body.physics_material_override.friction = friction
	body.position = at
	body.set_meta(&"mechanic", self)
	add_shape(body, shape)
	add_child(body)
	return body


## Texto curto sobre a mecânica, para as que pedem uma ação do jogador. Começa escondido.
func add_hint(text: String) -> Label:
	var hint := hint_label(text)
	hint.position = Vector2(-300.0, -size.y / 2.0 - 110.0)
	# No alto da fase, a dica ficaria atrás do placar.
	if position.y + hint.position.y < -370.0:
		hint.position.y = size.y / 2.0 + 50.0
	hint.hide()
	add_child(hint)
	return hint


static func hint_label(text: String) -> Label:
	var hint := Label.new()
	hint.text = text
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override(&"font_size", 40)
	hint.add_theme_constant_override(&"outline_size", 12)
	hint.add_theme_color_override(&"font_outline_color", Color(0.1, 0.15, 0.25))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint.size = Vector2(600.0, 60.0)
	hint.z_index = 4
	return hint


## Área que enxerga a bola e, se pedido, os outros corpos.
func add_zone(shape: Shape2D, at := Vector2.ZERO, mask := BALL_LAYER) -> Area2D:
	var area := Area2D.new()
	area.collision_layer = 0
	area.collision_mask = mask
	area.position = at
	add_shape(area, shape)
	add_child(area)
	return area


## Área que mata a bola.
func add_hazard(shape: Shape2D, at := Vector2.ZERO) -> Hazard:
	var hazard := Hazard.new()
	hazard.collision_layer = 0
	hazard.collision_mask = BALL_LAYER
	hazard.position = at
	add_shape(hazard, shape)
	add_child(hazard)
	return hazard


static func add_shape(owner_node: CollisionObject2D, shape: Shape2D, at := Vector2.ZERO) -> CollisionShape2D:
	var node := CollisionShape2D.new()
	node.shape = shape
	node.position = at
	owner_node.add_child(node)
	return node


static func set_solid(body: CollisionObject2D, enabled: bool) -> void:
	for child in body.get_children():
		if child is CollisionShape2D:
			child.set_deferred(&"disabled", not enabled)


static func box(area: Vector2) -> RectangleShape2D:
	var shape := RectangleShape2D.new()
	shape.size = area
	return shape


static func circle(radius: float) -> CircleShape2D:
	var shape := CircleShape2D.new()
	shape.radius = radius
	return shape

#endregion


#region Ajudas

## A bola está livre e dentro da área.
func touches(area: Area2D, ball: Ball) -> bool:
	return ball != null and ball.holder == null and area.overlaps_body(ball)


## A bola cabe neste ponto sem entrar em nada sólido.
func fits(at: Vector2) -> bool:
	return ball_fits(get_world_2d(), at)


static func ball_fits(world: World2D, at: Vector2) -> bool:
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = circle(Ball.RADIUS * 0.9)
	query.transform = Transform2D(0.0, at)
	query.collision_mask = WORLD_LAYER
	return world.direct_space_state.intersect_shape(query, 1).is_empty()


func to_world(screen_position: Vector2) -> Vector2:
	return get_canvas_transform().affine_inverse() * screen_position


func use(sound: AudioStream = HIT_SOUND, pitch := 1.0) -> void:
	used.emit()
	if sound:
		Audio.play(sound, -4.0, pitch)


## Vai e volta suave entre -1 e 1, na velocidade pedida para o percurso.
func sway(pace := speed) -> float:
	if reach <= 0.0:
		return 0.0
	return -cos(time * pace / reach * PI)


## Lado de uma caixa em que a bola está encostada, como direção para fora.
static func box_normal(body: Node2D, area: Vector2, point: Vector2) -> Vector2:
	var local := (point - body.global_position).rotated(-body.global_rotation)
	var outside := local.abs() - area / 2.0
	var normal := Vector2(signf(local.x), 0.0) if outside.x > outside.y else Vector2(0.0, signf(local.y))
	return normal.rotated(body.global_rotation)


## Rebate a velocidade e limita o resultado.
static func reflect(velocity: Vector2, normal: Vector2, strength: float) -> Vector2:
	if velocity.dot(normal) >= 0.0:
		return velocity
	return (velocity.bounce(normal) * strength).limit_length(MAX_BALL_SPEED)


## Esconde a peça atrás do chão durante o jogo. No editor ela continua à mostra.
func put_behind_terrain(node: CanvasItem) -> void:
	if level():
		node.z_index = -1


func squash(node: Node2D, amount := 0.25) -> void:
	var base: Vector2 = node.get_meta(&"base_scale", node.scale)
	node.set_meta(&"base_scale", base)
	node.scale = base * Vector2(1.0 + amount, 1.0 - amount)
	create_tween().tween_property(node, "scale", base, 0.4) \
			.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

#endregion
