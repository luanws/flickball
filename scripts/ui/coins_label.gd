extends Label


func _ready() -> void:
	_show_coins(Progress.coins)
	Progress.coins_changed.connect(_show_coins)


func _show_coins(coins: int) -> void:
	text = str(coins)
