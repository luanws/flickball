class_name SpecialInfo
extends Control
## Diálogo da loja que explica o que um especial faz. Fecha no botão ou com um toque fora dele.

const OPEN_TIME := 0.25

@onready var _panel: Control = %Panel
@onready var _icon: TextureRect = %Icon
@onready var _title: Label = %Title
@onready var _text: Label = %Text


func open(id: String) -> void:
	_icon.texture = Specials.icon(id)
	_title.text = Specials.ALL[id].name
	_text.text = Specials.ALL[id].details
	show()
	_panel.pivot_offset = _panel.size / 2.0
	create_tween().tween_property(_panel, "scale", Vector2.ONE, OPEN_TIME).from(Vector2.ONE * 0.8) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _on_shade_input(event: InputEvent) -> void:
	var button := event as InputEventMouseButton
	if button and button.button_index == MOUSE_BUTTON_LEFT and button.pressed:
		hide()
