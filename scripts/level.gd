class_name Level
extends Node2D
## Monta uma fase a partir dos dados dela e controla tentativas, bola, câmera, vitória e derrota.

signal attempts_changed(attempts: int)
signal won
signal lost

const SCENE := "res://scenes/levels/level.tscn"
const BALL_SCENE := preload("res://scenes/objects/ball.tscn")
const SPLASH_SCENE := preload("res://scenes/objects/death_splash.tscn")
## Altura visível do cenário (10 unidades do projeto original, 100 px cada).
const VIEW_HEIGHT := 1000.0
const CAMERA_RETURN_SPEED := 6.0
const SHAKE_FADE := 9.0
const DEATH_SHAKE := 10.0
## Cair abaixo desta altura também custa uma tentativa.
const LIMIT_BOTTOM := 700.0
## Colunas a mais de cada lado, que só aparecem em telas largas.
const EDGE_COLUMNS := 12

## Última fase escolhida. 0 enquanto nenhuma foi aberta.
static var selected := 0

var number := 1
var attempts := 3
var limit_left := LevelData.LEFT
var limit_right := -LevelData.LEFT
var follow_ball := false

var ball: Ball
var finished := false
## Máscara de Progress.Star a mostrar no painel de vitória.
var earned_stars := 0
## Esta vitória completou todas as estrelas do jogo.
var won_prize := false

var _camera_offset := 0.0
var _first_attempts := 0
var _shake := 0.0
## Quantos efeitos mantêm os obstáculos parados agora.
var _holds := 0
var _coins: Array[String] = []

@onready var _spawn: Marker2D = $BallSpawn
@onready var _camera: Camera2D = $Camera
@onready var _goal: Goal = $Goal


# Monta a fase antes de os filhos ficarem prontos, para eles já nascerem no lugar.
func _enter_tree() -> void:
	number = _level_number()
	_build(_read_data())


func _ready() -> void:
	add_to_group(&"level")
	_first_attempts = attempts
	get_viewport().size_changed.connect(_update_view)
	_update_view()
	_goal.scored.connect(_on_goal_scored)
	_setup_coins()
	_spawn_ball()
	_camera_offset = 0.0


func _process(delta: float) -> void:
	_shake *= exp(-SHAKE_FADE * delta)
	_camera.offset = Vector2(randf_range(-_shake, _shake), randf_range(-_shake, _shake)) if _shake > 0.5 else Vector2.ZERO
	if follow_ball and is_instance_valid(ball):
		_camera_offset *= exp(-CAMERA_RETURN_SPEED * delta)
		_camera.position.x = _camera_target() + _camera_offset


func _physics_process(_delta: float) -> void:
	if is_instance_valid(ball) and _is_outside(ball.position):
		ball.die()


## Escolhe a fase e devolve a cena que a abre.
static func select(level_number: int) -> String:
	selected = level_number
	return SCENE


static func data_path(level_number: int) -> String:
	return "res://levels/level_%03d.json" % level_number


## Cenas abertas pelos botões da interface.
func restart_scene() -> String:
	return scene_file_path


func next_scene() -> String:
	return select(number + 1) if number < Progress.LEVEL_COUNT else "res://scenes/ui/level_select.tscn"


func menu_scene() -> String:
	return "res://scenes/ui/menu.tscn"


## Treme a câmera por um instante. A força é o deslocamento máximo em pixels.
func shake(strength: float) -> void:
	_shake = maxf(_shake, strength)


## Congela serras, espetos e mecânicas que se movem por um tempo.
func stop_obstacles(duration: float) -> void:
	hold_obstacles(true)
	await get_tree().create_timer(duration, false, true).timeout
	hold_obstacles(false)


## Para os obstáculos ou desfaz uma parada. Eles só voltam quando a última acaba.
func hold_obstacles(held: bool) -> void:
	_holds += 1 if held else -1
	_set_obstacles_running(_holds == 0)


func has_moving_obstacles() -> bool:
	return get_children().any(func(node: Node) -> bool: return node.is_in_group(Mechanic.MOVERS))


## Os especiais valem antes ou depois do chute, e o mesmo não se acumula.
func can_use_special(id: String) -> bool:
	if finished or get_tree().paused or not is_instance_valid(ball) or ball.is_queued_for_deletion() \
			or not (ball.kicked or ball.can_aim()):
		return false
	var effect: GDScript = Specials.ALL[id].effect
	return Progress.special_count(id) > 0 and not _is_special_running(effect) and effect.can_start(self)


## Gasta um especial do estoque e devolve se deu para usar.
func use_special(id: String) -> bool:
	if not can_use_special(id):
		return false
	Progress.spend_special(id)
	var special: Special = Specials.ALL[id].effect.new()
	special.start(ball)
	Audio.play(Mechanic.THROW_SOUND, -4.0, 0.6)
	return true


func _is_special_running(effect: GDScript) -> bool:
	return get_children().any(func(node: Node) -> bool: return node.get_script() == effect)


func _set_obstacles_running(running: bool) -> void:
	for node in get_children():
		if node.is_in_group(Mechanic.MOVERS):
			node.set_physics_process(running)


func _level_number() -> int:
	return maxi(selected, 1)


func _read_data() -> LevelData:
	return LevelFiles.read(data_path(number))


func _build(data: LevelData) -> void:
	attempts = data.attempts
	limit_right = data.right()
	follow_ball = data.columns > LevelData.MIN_COLUMNS
	var backdrop: Backdrop = $Background
	backdrop.texture = data.background_texture()
	Audio.play_scenery_music(data.background)
	backdrop.parallax = 0.7 if follow_ball else 0.0
	var terrain: Terrain = $Terrain
	terrain.show_cells(_with_edges(data), data.ground_id())
	$BallSpawn.position = data.ball
	$Goal.position = data.goal
	for object in data.objects:
		add_child(data.instantiate_object(object), true)


## Repete os blocos das bordas para fora do campo, para o chão não acabar no meio da tela.
func _with_edges(data: LevelData) -> Dictionary:
	var cells := data.terrain.duplicate()
	var first := roundi(LevelData.LEFT / LevelData.CELL)
	var last := first + data.columns - 1
	for cell: Vector2i in data.terrain:
		if data.terrain[cell] != Terrain.BLOCK:
			continue
		for i in range(1, EDGE_COLUMNS + 1):
			if cell.x == first:
				cells[cell + Vector2i.LEFT * i] = Terrain.BLOCK
			if cell.x == last:
				cells[cell + Vector2i.RIGHT * i] = Terrain.BLOCK
	return cells


func _setup_coins() -> void:
	for coin: Coin in find_children("*", "Coin", false, false):
		_coins.append(String(coin.name))
		if Progress.is_coin_taken(number, coin.name):
			coin.show_as_taken()
		else:
			coin.collected.connect(Progress.take_coin.bind(number, String(coin.name), coin.value))


func _spawn_ball() -> void:
	ball = BALL_SCENE.instantiate()
	ball.position = _spawn.position
	ball.died.connect(_on_ball_died)
	add_child(ball)
	# A câmera volta suavemente até a bola nova em vez de saltar.
	_camera_offset = _camera.position.x - _camera_target()


func _on_ball_died() -> void:
	var splash: Node2D = SPLASH_SCENE.instantiate()
	splash.position = ball.position
	add_child.call_deferred(splash)
	shake(DEATH_SHAKE)
	ball.queue_free()
	attempts -= 1
	attempts_changed.emit(attempts)
	if attempts > 0:
		_spawn_ball.call_deferred()
	else:
		finished = true
		lost.emit()


func _on_goal_scored(scorer: Ball) -> void:
	if finished or scorer.is_queued_for_deletion():
		return
	finished = true
	scorer.immortal = true
	earned_stars = _stars_of_this_run()
	_save_victory()
	_goal.celebrate()
	won.emit()


func _is_outside(point: Vector2) -> bool:
	return point.x < limit_left or point.x > limit_right or point.y > LIMIT_BOTTOM


func _save_victory() -> void:
	Progress.unlock_level(number + 1)
	var had_prize := Progress.has_prize()
	Progress.earn_stars(number, earned_stars)
	won_prize = Progress.has_prize() and not had_prize
	earned_stars = Progress.stars(number)


func _all_coins_taken() -> bool:
	return _coins.all(func(coin: String) -> bool: return Progress.is_coin_taken(number, coin))


func _stars_of_this_run() -> int:
	var earned: int = Progress.Star.GOAL
	if attempts == _first_attempts:
		earned |= Progress.Star.FIRST_TRY
	if _all_coins_taken():
		earned |= Progress.Star.ALL_COINS
	return earned


func _update_view() -> void:
	var screen := get_viewport_rect().size
	var zoom := screen.y / VIEW_HEIGHT
	if not follow_ball:
		# Em telas estreitas, afasta a câmera até a fase caber inteira e mantém o chão no rodapé.
		zoom = minf(zoom, screen.x / (2.0 * maxf(-limit_left, limit_right)))
	_camera.zoom = Vector2.ONE * zoom
	_camera.position.y = (VIEW_HEIGHT - screen.y / zoom) / 2.0


func _camera_target() -> float:
	var half_width := get_viewport_rect().size.x / _camera.zoom.x / 2.0
	var left := limit_left + half_width
	return clampf(ball.position.x, left, maxf(left, limit_right - half_width))
