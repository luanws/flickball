class_name TintButton
extends TextureButton
## Botão de textura que escurece ao passar o ponteiro e ao pressionar.

@export var tint := Color.WHITE:
	set(value):
		tint = value
		queue_redraw()


func _draw() -> void:
	var shade := 1.0
	match get_draw_mode():
		DRAW_HOVER:
			shade = 0.93
		DRAW_PRESSED, DRAW_HOVER_PRESSED:
			shade = 0.78
	self_modulate = Color(tint.r * shade, tint.g * shade, tint.b * shade, tint.a)
