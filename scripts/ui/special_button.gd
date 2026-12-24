class_name SpecialButton
extends Button
## Botão de um especial na fase, com quantos o jogador ainda tem. Só aparece para quem chegou com algum.

const DISABLED_ALPHA := 0.45

## Uma chave de Specials.ALL.
var special_id := ""
var level: Level

@onready var _icon: TextureRect = %Icon
@onready var _count: Label = %Count


func _ready() -> void:
	_icon.texture = Specials.icon(special_id)
	visible = Progress.special_count(special_id) > 0
	_show_count()
	pressed.connect(use)


func _process(_delta: float) -> void:
	disabled = not level.can_use_special(special_id)
	modulate.a = DISABLED_ALPHA if disabled else 1.0


func use() -> void:
	if level.use_special(special_id):
		_show_count()
		IconPop.play(_icon)


func _show_count() -> void:
	_count.text = str(Progress.special_count(special_id))
