extends Node
## Avisa quando o jogador pede para voltar, com Esc ou com o botão voltar do Android.

signal requested


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		requested.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		requested.emit()
