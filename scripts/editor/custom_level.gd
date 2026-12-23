class_name CustomLevel
extends Level
## Teste da fase aberta no editor. Não dá moedas nem desbloqueia fases.

const EDITOR_SCENE := "res://scenes/editor/level_editor.tscn"

var _missing_coins := 0


func next_scene() -> String:
	return EDITOR_SCENE


func menu_scene() -> String:
	return EDITOR_SCENE


func _level_number() -> int:
	return 0


func _read_data() -> LevelData:
	return EditorSession.data if EditorSession.data else LevelData.create_empty()


func _setup_coins() -> void:
	for coin: Coin in find_children("*", "Coin", false, false):
		_missing_coins += 1
		coin.collected.connect(func() -> void: _missing_coins -= 1)


func _all_coins_taken() -> bool:
	return _missing_coins == 0


func _save_victory() -> void:
	pass
