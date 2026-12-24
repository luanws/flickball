class_name Backdrop
extends Sprite2D
## Fundo que cobre telas de qualquer proporção: espelha a imagem para os lados
## e para cima, e estica a borda de baixo.

const COPIES := 3
## Cópias acima da fase, para telas em pé não ficarem com um vazio no topo.
const ROWS_ABOVE := 3
## Área que a imagem ocupa na fase, seja qual for a resolução do arquivo.
const AREA := Vector2(1920.0, 1080.0)
const EDGE := 3000.0

## 0 deixa o fundo preso à fase e 1 faz com que ele acompanhe a câmera por completo.
@export_range(0.0, 1.0) var parallax := 0.0

@onready var _origin := position.x


func _ready() -> void:
	texture_changed.connect(_fit)
	_fit()


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_2d()
	if camera:
		position.x = _origin + camera.position.x * parallax


func _fit() -> void:
	if texture:
		scale = AREA / texture.get_size()


func _draw() -> void:
	if not texture:
		return
	var size := texture.get_size()
	for copy in range(-COPIES, COPIES + 1):
		var flip := -1.0 if copy % 2 else 1.0
		for row in ROWS_ABOVE + 1:
			if copy == 0 and row == 0:
				continue
			draw_set_transform(Vector2(copy * size.x, -row * size.y), 0.0, Vector2(flip, -1.0 if row % 2 else 1.0))
			draw_texture(texture, -size / 2.0)
		draw_set_transform(Vector2(copy * size.x, 0.0), 0.0, Vector2(flip, 1.0))
		draw_texture_rect_region(texture, Rect2(-size.x / 2.0, size.y / 2.0, size.x, EDGE / scale.y),
				Rect2(0.0, size.y - 1.0, size.x, 1.0))
