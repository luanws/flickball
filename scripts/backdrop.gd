class_name Backdrop
extends Sprite2D
## Fundo que cobre telas de qualquer proporção: espelha a imagem para os lados
## e para cima, e estica a borda de baixo.

const COPIES := 3
const EDGE := 2000.0

## 0 deixa o fundo preso à fase e 1 faz com que ele acompanhe a câmera por completo.
@export_range(0.0, 1.0) var parallax := 0.0

@onready var _origin := position.x


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera:
		position.x = _origin + camera.position.x * parallax


func _draw() -> void:
	var size := texture.get_size()
	for copy in range(-COPIES, COPIES + 1):
		var flip := -1.0 if copy % 2 else 1.0
		draw_set_transform(Vector2(copy * size.x, -size.y), 0.0, Vector2(flip, -1.0))
		draw_texture(texture, -size / 2.0)
		draw_set_transform(Vector2(copy * size.x, 0.0), 0.0, Vector2(flip, 1.0))
		if copy != 0:
			draw_texture(texture, -size / 2.0)
		draw_texture_rect_region(texture, Rect2(-size.x / 2.0, size.y / 2.0, size.x, EDGE),
				Rect2(0.0, size.y - 1.0, size.x, 1.0))
