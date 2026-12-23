extends Label


func _ready() -> void:
	_show_coins(Progress.coins)
	Progress.coins_changed.connect(_on_coins_changed)


func _show_coins(coins: int) -> void:
	text = str(coins)


func _on_coins_changed(coins: int) -> void:
	_show_coins(coins)
	IconPop.play($Icon)
