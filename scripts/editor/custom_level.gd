class_name CustomLevel
extends Level
## Fase montada a partir dos dados do editor. Não dá moedas nem desbloqueia fases.

const EDITOR_SCENE := "res://scenes/editor/level_editor.tscn"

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
	terrain.show_cells(data.terrain)
	$BallSpawn.position = data.ball
	$Goal.position = data.goal
	for object in data.objects:
		add_child(data.instantiate_object(object))


func _setup_coins() -> void:
	for coin: Coin in find_children("*", "Coin", false, false):
		_missing_coins += 1
		coin.collected.connect(func() -> void: _missing_coins -= 1)


func _all_coins_taken() -> bool:
	return _missing_coins == 0


func _save_victory() -> void:
	pass
