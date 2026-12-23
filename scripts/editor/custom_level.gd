class_name CustomLevel
extends Level
## Fase montada a partir dos dados do editor. Não dá moedas nem desbloqueia fases.

const EDITOR_SCENE := "res://scenes/editor/level_editor.tscn"
## Colunas a mais de cada lado, que só aparecem em telas largas.
const EDGE_COLUMNS := 8

var _missing_coins := 0


# Monta a fase antes de ela entrar na árvore, para os filhos já nascerem no lugar.
func _notification(what: int) -> void:
	if what == NOTIFICATION_SCENE_INSTANTIATED:
		_build(EditorSession.data if EditorSession.data else LevelData.create_empty())


func restart_scene() -> String:
	return scene_file_path


func next_scene() -> String:
	return EDITOR_SCENE


func menu_scene() -> String:
	return EDITOR_SCENE


func _build(data: LevelData) -> void:
	number = 0
	attempts = data.attempts
	limit_left = LevelData.LEFT
	limit_right = data.right()
	follow_ball = data.columns > LevelData.MIN_COLUMNS
	var backdrop: Backdrop = $Background
	backdrop.texture = load("res://assets/sprites/backgrounds/%s.webp" % data.background)
	backdrop.parallax = 0.7 if follow_ball else 0.0
	var terrain: Terrain = $Terrain
	terrain.show_cells(_with_edges(data))
	$BallSpawn.position = data.ball
	$Goal.position = data.goal
	for object in data.objects:
		add_child(data.instantiate_object(object))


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
		_missing_coins += 1
		coin.collected.connect(func() -> void: _missing_coins -= 1)


func _all_coins_taken() -> bool:
	return _missing_coins == 0


func _save_victory() -> void:
	pass
